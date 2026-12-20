-- Extra autostart processes.
-- o.launch_on_start("my-service")
o.launch_on_start("hyprctl setcursor Bibata-Modern-Classic 24")
o.launch_on_start("/home/rixx/.local/share/t3code/T3-Code.AppImage")
o.launch_on_start("zen-browser")
o.launch_on_start("omarchy-launch-tui --app-id=org.omarchy.ytm --title=ytm ytm tui")
o.exec_on_start(
	"sh -c 'cd \"$HOME/Projects/Personal/larper\" && exec omarchy-launch-tui --app-id=org.omarchy.larper --title=larper uv run main.py'"
)
o.launch_on_start("sh -c '[ -f $HOME/.local/share/hyprglass/hyprglass.so ] && hyprctl plugin load $HOME/.local/share/hyprglass/hyprglass.so'")




-- BEGIN KOTODAMA CLIPHIST WATCHER
o.launch_on_start("wl-paste --watch cliphist store")
-- END KOTODAMA CLIPHIST WATCHER
