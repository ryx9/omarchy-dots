-- Extra autostart processes.
-- Load lightweight compositor plugins & daemons immediately, then stagger heavy
-- GUI/Electron apps so login stays responsive without CPU/NVMe contention.

local function sh_quote(s)
	return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

local function launch_delayed(delay_sec, check_cmd, launch_cmd, nice_level)
	local prefix = nice_level and ("nice -n " .. tostring(nice_level) .. " ") or ""
	local body = string.format(
		"sleep %s; %s && exit 0; exec %s%s",
		tostring(delay_sec),
		check_cmd,
		prefix,
		launch_cmd
	)
	o.exec_on_start("sh -c " .. sh_quote(body))
end

-- Immediate (t=0): cursor, liquid-glass & dynamic-cursor plugins, and Kotodama watcher.
o.launch_on_start("hyprctl setcursor Omarchy-Sculpt 32")
o.exec_on_start(
	"sh -c '[ -f \"$HOME/.local/share/hyprglass/hyprglass.so\" ] && ! hyprctl plugin list 2>/dev/null | grep -q hyprglass && hyprctl plugin load \"$HOME/.local/share/hyprglass/hyprglass.so\"'"
)
o.exec_on_start(
	"sh -c '[ -f \"$HOME/.local/share/hypr-dynamic-cursors/dynamic-cursors.so\" ] && ! hyprctl plugin list 2>/dev/null | grep -q dynamic-cursors && hyprctl plugin load \"$HOME/.local/share/hypr-dynamic-cursors/dynamic-cursors.so\"'"
)

-- BEGIN KOTODAMA CLIPHIST WATCHER
o.launch_on_start("wl-paste --watch cliphist store")
-- END KOTODAMA CLIPHIST WATCHER

-- Stage 1 (t=0.4s): Primary workspace 1 app.
launch_delayed(
	0.4,
	"pgrep -x t3code >/dev/null 2>&1",
	"uwsm-app -- /home/rixx/.local/share/t3code/T3-Code.AppImage"
)

-- Stage 2 (t=2.5s): Browser silently on workspace 2 after shell/boot intro settle.
launch_delayed(2.5, "pgrep -x zen-bin >/dev/null 2>&1", "uwsm-app -- zen-browser")

-- Stage 3 (t=4.5s): Larper TUI silently on workspace 4.
launch_delayed(
	4.5,
	"hyprctl clients -j 2>/dev/null | jq -e 'any(.[]; .class == \"org.omarchy.larper\")' >/dev/null 2>&1",
	"sh -c 'cd \"$HOME/Projects/Personal/larper\" && exec omarchy-launch-tui --app-id=org.omarchy.larper --title=larper uv run main.py'",
	5
)

-- Stage 4 (t=6.5s): YouTube Music silently in scratchpad at lower CPU priority.
launch_delayed(6.5, "pgrep -x youtube-music >/dev/null 2>&1", "uwsm-app -- youtube-music", 5)
