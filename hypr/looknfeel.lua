-- Change the default Omarchy look'n'feel.

pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/omacale.bar/omacale.lua")
-- https://wiki.hypr.land/Configuring/Basics/Variables/#general
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.config({
	general = {
		-- No gaps between windows or borders.
		gaps_in = 5,
		gaps_out = 20,
		border_size = 2,
	},
})

-- https://wiki.hypr.land/Configuring/Basics/Variables/#decoration
hl.config({
	decoration = {
		-- Use round window corners.
		rounding = 8,

		blur = {
			enabled = true,
			size = 8,
			passes = 2,
		},
		-- Dim unfocused windows (0.0 = no dim, 1.0 = fully dimmed).
		dim_inactive = true,
		dim_strength = 0.15,
	},
})

hl.window_rule({
	match = {
		class = "folio",
	},
	opacity = "0.7 override 0.7 override",
})
hl.window_rule({
	match = {
		class = "^org\\.gnome\\.Nautilus$",
	},
	opacity = "0.6 override 0.6 override",
})

-- https://wiki.hypr.land/Configuring/Basics/Variables/#animations
-- Hyper Horizontal Slingshot ("crazy left/right elastic overshoot")
local duration_scale = (hyde and hyde.config and hyde.config.anim and hyde.config.anim.duration_scale) or 0.4
local prod = function(ds)
	return ds * duration_scale
end

hl.curve("default", { type = "bezier", points = { { 0.12, 0.95 }, { 0.08, 1.0 } } })
hl.curve("slingshot", { type = "bezier", points = { { 0.28, -0.32 }, { 0.18, 1.38 } } })
hl.curve("hyperBounce", { type = "bezier", points = { { 0.12, 1.44 }, { 0.26, 0.90 } } })
hl.curve("snapOut", { type = "bezier", points = { { 0.55, -0.35 }, { 0.85, 0.12 } } })
hl.curve("liner", { type = "bezier", points = { { 0.0, 0.0 }, { 1.0, 1.0 } } })

hl.animation({ leaf = "layers", enabled = true, speed = prod(5), bezier = "hyperBounce", style = "slide" })
hl.animation({ leaf = "layersIn", enabled = true, speed = prod(5), bezier = "slingshot", style = "slide right" })
hl.animation({ leaf = "layersOut", enabled = true, speed = prod(4), bezier = "snapOut", style = "slide left" })
hl.animation({ leaf = "fadeLayers", enabled = true, speed = prod(6), bezier = "default" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = prod(6), bezier = "default" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = prod(5), bezier = "default" })

hl.animation({ leaf = "workspaces", enabled = true, speed = prod(6), bezier = "slingshot", style = "slide" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = prod(6), bezier = "slingshot", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = prod(6), bezier = "hyperBounce", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = prod(6), bezier = "slingshot", style = "slide" })
hl.animation({
	leaf = "specialWorkspaceIn",
	enabled = true,
	speed = prod(6),
	bezier = "slingshot",
	style = "slide right",
})
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = prod(5), bezier = "snapOut", style = "slide left" })

hl.animation({ leaf = "windows", enabled = true, speed = prod(6), bezier = "hyperBounce", style = "slide" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = prod(6.5), bezier = "slingshot", style = "slide right" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = prod(5), bezier = "snapOut", style = "slide left" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = prod(6), bezier = "slingshot", style = "slide" })

hl.animation({ leaf = "fadeIn", enabled = true, speed = prod(6), bezier = "default" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = prod(5), bezier = "default" })
hl.animation({ leaf = "fadeSwitch", enabled = true, speed = prod(5), bezier = "default" })
hl.animation({ leaf = "fadeShadow", enabled = true, speed = prod(5), bezier = "default" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = prod(5), bezier = "default" })

hl.animation({ leaf = "border", enabled = true, speed = prod(2), bezier = "liner" })
hl.animation({ leaf = "borderangle", enabled = true, speed = prod(18), bezier = "liner", style = "loop" })
