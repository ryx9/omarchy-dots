-- HyprGlass: Ultimate Apple Liquid Glass for translucent windows.
-- Binary: ~/.local/share/hyprglass/hyprglass.so (built from hyprland-0.57 of
-- https://github.com/hyprnux/hyprglass against the installed Hyprland headers).

if not hl.plugin.hyprglass then
	return
end

local hg = hl.plugin.hyprglass

-- ── Theme colours ────────────────────────────────────────────────────────────
local function read_theme()
	local colors, mode = {}, "dark"
	local f = io.open(os.getenv("HOME") .. "/.local/state/omarchy/current/theme/colors.toml", "r")
	if f then
		for line in f:lines() do
			local k, v = line:match('^%s*([%w_]+)%s*=%s*"#(%x%x%x%x%x%x)"')
			if k then
				colors[k] = tonumber(v, 16)
			end
			local m = line:match('^%s*mode%s*=%s*"(%a+)"')
			if m then
				mode = m
			end
		end
		f:close()
	end
	return colors, mode
end

local function channels(c)
	return (c >> 16) & 0xff, (c >> 8) & 0xff, c & 0xff
end

local function mix(a, b, t)
	local ar, ag, ab = channels(a)
	local br, bg, bb = channels(b)
	local function ch(x, y)
		return math.floor(x + (y - x) * t + 0.5)
	end
	return (ch(ar, br) << 16) | (ch(ag, bg) << 8) | ch(ab, bb)
end

local function rgba(c, alpha)
	return (c << 8) | alpha
end

local colors, mode = read_theme()
local accent = colors.accent or 0x8bb6c4
local background = colors.background or 0x11111b

-- Deep crystal tint in dark mode, airy frosted quartz in light mode.
local tint = mode == "light"
	and mix(0xffffff, accent, 0.22)
	or mix(background, accent, 0.30)

-- Luminous icy rim and subtle focus highlight derived from the active theme.
local edge = mix(accent, 0xffffff, 0.72)
local focus_edge = mix(accent, 0xffffff, 0.58)

-- ── Global config ────────────────────────────────────────────────────────────
hg.config({
	default_theme = mode == "light" and "light" or "dark",
	default_preset = "apple",
	skip_opaque_windows = false,
	layers = { enabled = false }, -- keep Omacale bar, dock, and clock untouched
})

-- ── Ultimate Apple Liquid Glass preset ───────────────────────────────────────
hg.preset("apple", {
	inherits = "pomme",

	-- Optical clarity & silky multi-pass frosted blur
	glass_opacity = 1.0,
	blur_strength = 1.35,
	blur_iterations = 3,
	noise_strength = 0.014, -- eliminates 8-bit gradient banding without looking grainy

	-- Curved lens edge + prismatic refraction + surrounding mirror reflection
	edge_thickness_px = 24.0,
	edge_height = 32.0,
	refraction_strength = 5.2,
	refraction_flow = 0.85,
	refraction_spread = 0.70,
	chromatic_aberration = 0.65,
	lens_distortion = 0.26,
	fresnel_reflection = 0.58,

	-- Sculpted 3D glass rim: top-left specular bevel + subtle bottom-right shadow
	bevel_strength = 0.68,
	bevel_size = 2.8,
	bevel_color = rgba(edge, 0xa8),
	bevel_tint = 0.45,
	bevel_angle = 315.0,
	bevel_shadow = 0.28,

	fresnel_strength = 0.48,
	fresnel_tint = 0.52,
	fresnel_color = rgba(edge, 0x88),

	specular_strength = 0.72,
	specular_angle = 330.0,

	-- Active window inner glass rim sheen + automatic frost over overlapping windows
	focus_light = 0.42,
	focus_light_color = rgba(focus_edge, 0xc8),
	frost = 0.85,
	frost_blur = 2.6,

	tint_color = rgba(tint, 0x16),

	dark = {
		tint_color = rgba(tint, 0x16),
		brightness = 0.98,
		contrast = 1.15,
		saturation = 1.38,
		vibrancy = 0.68,
		vibrancy_darkness = 0.12,
		adaptive_dim = 0.14,
	},

	light = {
		tint_color = rgba(tint, 0x22),
		brightness = 1.07,
		contrast = 1.07,
		saturation = 1.28,
		vibrancy = 0.48,
		adaptive_boost = 0.18,
	},
})
