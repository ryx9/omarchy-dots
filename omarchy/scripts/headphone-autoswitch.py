#!/usr/bin/env python3
"""Auto-route all audio to headphones / headsets / handsfree when inserted or connected.

Watches `pactl subscribe` for card/sink changes and:
- Switches the active sink port to any newly available headphone/headset/handsfree port.
- Prefers newly connected Bluetooth (`bluez_output.*`) or USB (`alsa_output.usb-*`) sinks.
- Unmutes the target sink and moves all currently playing sink-inputs onto it.
"""

import json
import re
import subprocess
import sys

HEADPHONE_RE = re.compile(r"headphone|headset|handsfree|handset", re.IGNORECASE)


def run(*args: str) -> str:
    try:
        res = subprocess.run(args, capture_output=True, text=True, timeout=5, check=False)
        return res.stdout
    except Exception:
        return ""


def move_all_streams_to(sink_name: str) -> None:
    run("pactl", "set-default-sink", sink_name)
    run("pactl", "set-sink-mute", sink_name, "0")
    inputs_raw = run("pactl", "-f", "json", "list", "sink-inputs")
    try:
        inputs = json.loads(inputs_raw) if inputs_raw.strip() else []
    except json.JSONDecodeError:
        return
    for inp in inputs:
        idx = inp.get("index")
        if idx is not None:
            run("pactl", "move-sink-input", str(idx), sink_name)


def pick_and_route(last_state: dict) -> None:
    sinks_raw = run("pactl", "-f", "json", "list", "sinks")
    try:
        sinks = json.loads(sinks_raw) if sinks_raw.strip() else []
    except json.JSONDecodeError:
        return

    current_ext_sinks = set()
    available_hp_ports = set()

    for sink in sinks:
        name = sink.get("name", "")
        if not name:
            continue

        # External Bluetooth / USB headphone or handsfree sink
        if name.startswith("bluez_output.") or name.startswith("alsa_output.usb-"):
            current_ext_sinks.add(name)
            if name not in last_state["ext_sinks"]:
                move_all_streams_to(name)

        # Analog jack headphone/headset/handsfree port availability check
        active_port = sink.get("active_port") or ""
        for port in sink.get("ports") or []:
            pname = port.get("name", "")
            avail = str(port.get("availability", "")).lower()
            pdesc = f"{pname} {port.get('description', '')} {port.get('type', '')}"
            if HEADPHONE_RE.search(pdesc) and avail != "not available":
                key = (name, pname)
                available_hp_ports.add(key)
                if key not in last_state["hp_ports"] or active_port != pname:
                    # Only switch if newly plugged in or not already active
                    if key not in last_state["hp_ports"]:
                        run("pactl", "set-sink-port", name, pname)
                        move_all_streams_to(name)

    last_state["ext_sinks"] = current_ext_sinks
    last_state["hp_ports"] = available_hp_ports


def main() -> int:
    state = {"ext_sinks": set(), "hp_ports": set()}
    # Seed initial state; if headphones are already plugged in at start, route to them.
    sinks_raw = run("pactl", "-f", "json", "list", "sinks")
    try:
        sinks = json.loads(sinks_raw) if sinks_raw.strip() else []
    except json.JSONDecodeError:
        sinks = []
    for sink in sinks:
        name = sink.get("name", "")
        if name.startswith("bluez_output.") or name.startswith("alsa_output.usb-"):
            state["ext_sinks"].add(name)
        for port in sink.get("ports") or []:
            pname = port.get("name", "")
            avail = str(port.get("availability", "")).lower()
            pdesc = f"{pname} {port.get('description', '')} {port.get('type', '')}"
            if HEADPHONE_RE.search(pdesc) and avail != "not available":
                state["hp_ports"].add((name, pname))
                if sink.get("active_port") != pname:
                    run("pactl", "set-sink-port", name, pname)
                    move_all_streams_to(name)

    proc = subprocess.Popen(
        ["pactl", "subscribe"],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        bufsize=1,
    )
    assert proc.stdout is not None
    try:
        for line in proc.stdout:
            if any(k in line for k in ("on card", "on sink ")):
                if "Event 'change'" in line or "Event 'new'" in line:
                    pick_and_route(state)
    except KeyboardInterrupt:
        pass
    finally:
        proc.terminate()
    return 0


if __name__ == "__main__":
    sys.exit(main())
