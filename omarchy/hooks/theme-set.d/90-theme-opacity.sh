#!/bin/bash
# Set terminal opacity to 0.7 on all dark themes and 1.0 (opaque) on all light themes.
# Leaves browsers and all other non-terminal apps untouched (always opaque).
# Reads the staged Omarchy theme colors.toml (source of truth).

set -u

COLORS_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/current/theme/colors.toml"
[[ -f "$COLORS_FILE" ]] || exit 0

OPACITY=$(python3 - "$COLORS_FILE" <<'PY'
import re, sys

try:
    text = open(sys.argv[1], "r", encoding="utf-8").read()
except OSError:
    print("0.7")
    sys.exit(0)

m_mode = re.search(r'^[ \t]*mode[ \t]*=[ \t]*["\']?(light|dark)["\']?', text, re.M | re.I)
if m_mode:
    mode = m_mode.group(1).lower()
else:
    m_bg = re.search(r'^[ \t]*background[ \t]*=[ \t]*["\']?#?([0-9a-fA-F]{6})', text, re.M)
    if m_bg:
        hx = m_bg.group(1)
        r = int(hx[0:2], 16) / 255.0
        g = int(hx[2:4], 16) / 255.0
        b = int(hx[4:6], 16) / 255.0
        lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
        mode = "light" if lum > 0.5 else "dark"
    else:
        mode = "dark"

print("1.0" if mode == "light" else "0.7")
PY
)

python3 - "$OPACITY" <<'PY'
import os, re, sys

opacity = sys.argv[1]
home = os.path.expanduser("~")

def update_file(path, fn):
    if not os.path.isfile(path):
        return
    with open(path, "r", encoding="utf-8") as f:
        old = f.read()
    new = fn(old)
    if new != old:
        with open(path, "w", encoding="utf-8") as f:
            f.write(new)

def set_kv_after_include(text, key_re, line, after_re=None):
    pat = re.compile(key_re, re.M)
    if pat.search(text):
        return pat.sub(line, text, count=1)
    if after_re:
        m = re.search(after_re, text, re.M)
        if m:
            pos = m.end()
            return text[:pos] + "\n" + line + text[pos:]
    sep = "" if (not text or text.endswith("\n")) else "\n"
    return text + sep + line + "\n"

def set_ini_key(text, section, key_re, line):
    header_re = re.compile(rf'^\[{re.escape(section)}\][ \t]*(?:#.*)?$', re.M)
    m = header_re.search(text)
    if not m:
        sep = "" if (not text or text.endswith("\n")) else ("\n\n" if not text.endswith("\n\n") else "")
        return text + f"{sep}[{section}]\n{line}\n"
    start = m.end()
    next_sec = re.search(r'^\[[^\]]+\]', text[start:], re.M)
    end = start + next_sec.start() if next_sec else len(text)
    body = text[start:end]
    pat = re.compile(key_re, re.M)
    if pat.search(body):
        new_body = pat.sub(line, body, count=1)
    else:
        ins = "\n" + line
        if body.endswith("\n\n"):
            new_body = body[:-1] + line + "\n\n"
        elif body.endswith("\n"):
            new_body = body + line + "\n"
        else:
            new_body = body + ins + "\n"
    return text[:start] + new_body + text[end:]

# Kitty (live-reloaded via SIGUSR1; theme sets dynamic_background_opacity yes)
update_file(
    os.path.join(home, ".config/kitty/kitty.conf"),
    lambda t: set_kv_after_include(
        t,
        r'^[ \t]*background_opacity[ \t]+.*$',
        f'background_opacity {opacity}',
        r'^[ \t]*include[ \t]+.*$',
    ),
)

# Alacritty (TOML; avoid duplicate [window] table)
update_file(
    os.path.join(home, ".config/alacritty/alacritty.toml"),
    lambda t: set_ini_key(
        t,
        "window",
        r'^[ \t]*opacity[ \t]*=.*$',
        f'opacity = {opacity}',
    ),
)

# Foot (theme uses [colors-dark])
update_file(
    os.path.join(home, ".config/foot/foot.ini"),
    lambda t: set_ini_key(
        t,
        "colors-dark",
        r'^[ \t]*alpha[ \t]*=.*$',
        f'alpha={opacity}',
    ),
)

# Ghostty
update_file(
    os.path.join(home, ".config/ghostty/config"),
    lambda t: set_kv_after_include(
        t,
        r'^[ \t]*background-opacity[ \t]*=.*$',
        f'background-opacity = {opacity}',
        r'^[ \t]*config-file[ \t]*=.*$',
    ),
)
PY

# Live-reload running Kitty instances
pkill -SIGUSR1 -x kitty >/dev/null 2>&1 || true

# Reload Hyprland so hypr/glass.lua re-evaluates dark/light mode
if command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
fi
