-- HyprGlass: Unified Apple Liquid Glass for bar, widgets, terminals, and themed apps.
-- Reads per-theme calibrated dark opacity, crystal-smoked frost, deepened tint,
-- vibrancy, and two-shade border colors written by:
-- ~/.config/omarchy/hooks/theme-set.d/90-theme-opacity.sh.

-- ── Theme colours ────────────────────────────────────────────────────────────
local function read_theme()
	local colors, mode = {}, nil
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
	if not mode then
		local bg = colors.background or 0x11111b
		local r = ((bg >> 16) & 0xff) / 255.0
		local g = ((bg >> 8) & 0xff) / 255.0
		local b = (bg & 0xff) / 255.0
		local lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
		mode = lum > 0.5 and "light" or "dark"
	end
	return colors, mode
end

local function read_glass_cache(colors, mode)
	local ok, cached = pcall(dofile, os.getenv("HOME") .. "/.local/state/omarchy/current/border-colors.lua")
	if ok and type(cached) == "table" then
		return cached
	end
	local c1 = colors.accent or colors.blue or 0x7fbbb3
	local c2 = colors.magenta or colors.yellow or colors.red or 0xd699b6
	local bg = colors.background or 0x11111b
	return {
		mode = mode,
		c1 = c1,
		c2 = c2,
		inactive = colors.muted or colors.selection or 0x414868,
		tint_rgb = bg,
		app_opacity = mode == "light" and 1.0 or 0.84,
		widget_tint = 0x2c,
		widget_brightness = 0.86,
		widget_dim = 0.24,
		win_tint = 0x2e,
		win_brightness = 0.85,
		win_dim = 0.26,
		frost = 0.20,
		frost_blur = 1.35,
		contrast = 1.08,
		sat = 1.18,
		vib = 0.30,
		vib_dark = 0.30,
	}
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
local gc = read_glass_cache(colors, mode)
local c1 = gc.c1 or colors.accent or 0x7fbbb3
local c2 = gc.c2 or colors.magenta or 0xd699b6
local inactive_col = gc.inactive or colors.muted or 0x414868
local accent = colors.accent or c1
local background = colors.background or 0x11111b
local tint_rgb = gc.tint_rgb or background

-- ── Dynamic two-shade active border gradient ─────────────────────────────────
local active_grad = {
	colors = { string.format("rgba(%06xff)", c1), string.format("rgba(%06xff)", c2) },
	angle = 45,
}
local inactive_rgba = string.format("rgba(%06x48)", inactive_col)
hl.config({
	general = {
		col = {
			active_border = active_grad,
			inactive_border = inactive_rgba,
		},
	},
	group = {
		col = {
			border_active = active_grad,
			border_inactive = inactive_rgba,
		},
	},
})

-- ── Per-theme opacity rules (dark: calibrated smoked glass, light: 100% opaque)
-- Browsers (zen, firefox, chromium, chrome-* PWAs) stay untouched and opaque.
-- Terminals manage their own exact bg opacity with 100% crisp text.
hl.window_rule({
	match = { tag = "terminal" },
	opacity = "1.0 override 1.0 override",
})

local app_op = mode == "light" and 1.0 or (gc.app_opacity or 0.84)
local op_str = string.format("%.2f override %.2f override", app_op, app_op)
local themed_apps = "^(com\\.t3tools\\.T3Code|org\\.gnome\\.Nautilus|folio|omawrite|com\\.github\\.th-ch\\.youtube-music|1[pP]assword|com\\.onepassword\\.OnePassword)$"
hl.window_rule({
	match = { class = themed_apps },
	opacity = op_str,
})

if not hl.plugin or not hl.plugin.hyprglass then
	return
end

local hg = hl.plugin.hyprglass

-- Refined liquid-glass rims (toned down from pale white wash to prevent dark milkiness)
local edge = mix(c1, 0xffffff, mode == "light" and 0.68 or 0.36)
local focus_edge = mix(c2, 0xffffff, mode == "light" and 0.56 or 0.32)

-- ── Global config ────────────────────────────────────────────────────────────
hg.config({
	default_theme = mode == "light" and "light" or "dark",
	default_preset = "apple",
	skip_opaque_windows = true,
	layers = {
		enabled = mode ~= "light",
		manage_blur = true,
		mask_mode = "contour",
		mask_threshold = 0.24,
		mask_feather = 0.08,
	},
})

-- ── Widget Liquid Glass preset (crystal-smoked dark glass, zero milky haze) ─
hg.preset("widget", {
	inherits = "pomme",

	glass_opacity = 1.0,
	blur_strength = 1.95,
	blur_iterations = 3,
	noise_strength = 0.011,

	edge_thickness_px = 12.0,
	edge_height = 14.0,
	refraction_strength = 1.65,
	refraction_flow = 0.52,
	refraction_spread = 0.36,
	chromatic_aberration = 0.16,
	lens_distortion = 0.055,
	fresnel_reflection = mode == "light" and 0.34 or 0.16,

	bevel_strength = mode == "light" and 0.48 or 0.34,
	bevel_size = 1.6,
	bevel_color = rgba(edge, mode == "light" and 0x7c or 0x4e),
	bevel_tint = 0.38,
	bevel_angle = 315.0,
	bevel_shadow = 0.20,

	fresnel_strength = mode == "light" and 0.32 or 0.18,
	fresnel_tint = 0.40,
	fresnel_color = rgba(edge, mode == "light" and 0x66 or 0x40),

	specular_strength = mode == "light" and 0.46 or 0.26,
	specular_angle = 325.0,

	focus_light = 0.0,
	frost = mode == "light" and 0.72 or (gc.frost or 0.20),
	frost_blur = mode == "light" and 2.0 or (gc.frost_blur or 1.35),

	dark = {
		tint_color = rgba(tint_rgb, gc.widget_tint or 0x2c),
		brightness = gc.widget_brightness or 0.86,
		contrast = gc.contrast or 1.08,
		saturation = gc.sat or 1.18,
		vibrancy = gc.vib or 0.30,
		vibrancy_darkness = gc.vib_dark or 0.30,
		adaptive_dim = gc.widget_dim or 0.24,
		adaptive_boost = 0.0,
	},

	light = {
		tint_color = rgba(mix(0xf7f5f0, accent, 0.08), 0x58),
		brightness = 1.06,
		contrast = 1.04,
		saturation = 1.14,
		vibrancy = 0.30,
		adaptive_boost = 0.34,
		adaptive_dim = 0.0,
	},
})

-- ── Window preset (terminals & themed apps: calibrated for crisp text contrast)
hg.preset("apple", {
	inherits = "widget",

	focus_light = 0.22,
	focus_light_color = rgba(focus_edge, 0x88),

	dark = {
		tint_color = rgba(tint_rgb, gc.win_tint or gc.widget_tint or 0x2e),
		brightness = gc.win_brightness or gc.widget_brightness or 0.85,
		contrast = gc.contrast or 1.08,
		saturation = gc.sat or 1.18,
		vibrancy = gc.vib or 0.30,
		vibrancy_darkness = gc.vib_dark or 0.30,
		adaptive_dim = gc.win_dim or gc.widget_dim or 0.26,
		adaptive_boost = 0.0,
	},
})

-- ── Apply liquid-glass blur to top bar & desktop widgets ────────────────────
local widget_layer_opts = {
	preset = "widget",
	mask_mode = "contour",
	mask_threshold = 0.24,
	mask_feather = 0.08,
}
hg.layer("omacale", widget_layer_opts)
hg.layer("omacale-widgets", widget_layer_opts)
