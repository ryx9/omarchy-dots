-- Personal Hyprland look'n'feel overrides (loaded from hypr/looknfeel.lua).

-- https://wiki.hypr.land/Configuring/Basics/Variables/#general
hl.env("XCURSOR_THEME", "Omarchy-Sculpt")
hl.env("XCURSOR_SIZE", "32")
hl.env("HYPRCURSOR_THEME", "Omarchy-Sculpt")
hl.env("HYPRCURSOR_SIZE", "32")
hl.config({
	general = {
		gaps_in = 5,
		gaps_out = 20,
		border_size = 2,
	},
})

-- https://wiki.hypr.land/Configuring/Basics/Variables/#decoration
hl.config({
	decoration = {
		rounding = 8,

		blur = {
			enabled = true,
			size = 6,
			passes = 2,
			new_optimizations = true,
			xray = false,
		},
		-- Dim unfocused windows (0.0 = no dim, 1.0 = fully dimmed).
		dim_inactive = true,
		dim_strength = 0.15,
	},
})

-- Themed app opacity (T3Code, Nautilus, omawrite, etc.) is managed dynamically
-- by hypr/glass.lua so dark themes are translucent glass and light themes opaque.
