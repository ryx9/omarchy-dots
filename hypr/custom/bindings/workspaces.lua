for workspace = 1, 10 do
	local key = "code:" .. tostring(workspace + 9)
	hl.unbind("SUPER + SHIFT + ALT + " .. key)
	hl.unbind("SUPER + ALT + " .. key)
	o.bind(
		"SUPER + ALT + " .. key,
		"Move window silently to workspace " .. workspace,
		o.workspaces.move_window(workspace, false)
	)
end

o.rebind("SUPER + P", "Display modes", "bash ~/.config/hypr/display-modes")
