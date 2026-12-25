-- Window rules for specific applications on designated workspaces.

-- T3 opens on workspace 1; Zen and Larper open silently on their assigned workspaces
-- so startup and background activations never yank focus away.
o.window("^com\\.t3tools\\.T3Code$", {
	workspace = "1",
})
o.window("^zen$", {
	workspace = "2 silent",
})

-- Larper always opens silently on workspace 4.
o.window("^org\\.omarchy\\.larper$", {
	workspace = "4 silent",
})

-- YouTube Music always opens in the scratchpad workspace.
o.window("^com\\.github\\.th-ch\\.youtube-music$", {
	workspace = "special:scratchpad silent",
})

-- Yazi opens these GUI apps from a floating terminal. Keep them in the
-- floating layer too, or Hyprland draws them behind the terminal.
o.window(
	"^(org\\.gnome\\.Papers|papers|ONLYOFFICE|onlyoffice-desktopeditors|org\\.kde\\.haruna|haruna|Haruna|mpv|omaview|libreoffice-writer)$",
	{
		float = true,
		focus_on_activate = true,
	}
)

-- GTK file chooser (browser upload/download portal): replace Omarchy's fixed
-- 875x600 floating-window tag with proportional sizing for scaled displays.
o.window("^xdg-desktop-portal-gtk$", {
	tag = "-floating-window",
	float = true,
	center = true,
	size = { "monitor_w * 0.68", "monitor_h * 0.72" },
})
