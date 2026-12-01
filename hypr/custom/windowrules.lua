-- Window rules for specific applications on designated workspaces.

-- T3 and Zen always open on their assigned workspaces.
o.window("^com\\.t3tools\\.T3Code$", {
	workspace = "1",
})
o.window("^zen$", {
	workspace = "2",
})

-- App windows launched from the floating Yazi should request focus.
hl.window_rule({
	match = { class = "^org\\.gnome\\.Papers$" },
	focus_on_activate = true,
})
hl.window_rule({
	match = { class = "^(Haruna|mpv|OnlyOffice|onlyoffice-desktopeditors)$" },
	focus_on_activate = true,
})
