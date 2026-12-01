-- Workspace layout policy.
-- Dwindle is the default; workspace 3 is the only scrolling workspace.
o.workspace_mode({ default = "dwindle" })

for workspace = 1, 10 do
	o.workspace_mode({
		workspace = tostring(workspace),
		mode = workspace == 3 and "scrolling" or "dwindle",
	})
end

hl.config({
	layout = {
		-- Let a lone tiled window use the full workspace instead of a centered square.
		single_window_aspect_ratio = { 0, 0 },
	},
	dwindle = {
		-- New windows split to the right; let Dwindle collapse empty splits.
		force_split = 2,
		preserve_split = false,
	},
	scrolling = {
		-- Keep even a single column half-width instead of expanding to fullscreen.
		fullscreen_on_one_column = false,
		column_width = 0.50,
	},
})
