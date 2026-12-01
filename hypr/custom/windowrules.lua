-- Window rules for specific applications on designated workspaces.

-- T3-Code always opens on workspace 1
o.window("^T3-Code$", {
	workspace = "1",
})

-- Zen Browser always opens on workspace 2
o.window("^zen$", {
	workspace = "2",
})