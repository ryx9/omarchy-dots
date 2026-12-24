-- HyprGlass: Unified Apple Liquid Glass for bar, widgets, terminals, and themed apps.
-- Reads per-theme dynamic opacity, frost tint, vibrancy, and two-shade rotating
-- border colors written by ~/.config/omarchy/hooks/theme-set.d/90-theme-opacity.sh.

if not hl.plugin.hyprglass then
	return
end

local hg = hl.plugin.hyprglass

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
	return {
		mode = mode,
		c1 = c1,
		c2 = c2,
		inactive = colors.muted or colors.selection or 0x414868,
		app_opacity = mode == "light" and 1.0 or 0.72,
		widget_tint = 0x20,
		widget_brightness = 0.90,
		widget_dim = 0.16,
		win_tint = 0x14,
		win_brightness = 0.96,
		win_dim = 0.10,
		sat = 1.46,
		vib = 0.64,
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

-- ── Dynamic animated two-shade active border gradient ────────────────────────
-- Uses full ff opacity and well-separated theme hues so borderangle rotation
-- visibly flows around focused windows.
local active_grad = {
	colors = { string.format("rgba(%06xff)", c1), string.format("rgba(%06xff)", c2) },
	angle = 45,
}
local inactive_rgba = string.format("rgba(%06x48)", inactive_col)
hl.config({
	general = {
		border_size = 2,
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

-- ── Uniform per-theme opacity rules (dark: frosted glass, light: 100% opaque)
-- Browsers (zen, firefox, chromium, chrome-* PWAs) stay untouched and opaque.
-- Terminals manage their own exact bg opacity with 100% crisp text.
hl.window_rule({
	match = { tag = "terminal" },
	opacity = "1.0 override 1.0 override",
})

local app_op = mode == "light" and 1.0 or (gc.app_opacity or 0.72)
local op_str = string.format("%.2f override %.2f override", app_op, app_op)
local themed_apps = "^(com\\.t3tools\\.T3Code|org\\.gnome\\.Nautilus|folio|omawrite|com\\.github\\.th-ch\\.youtube-music|1[pP]assword|com\\.onepassword\\.OnePassword)$"
hl.window_rule({
	match = { class = themed_apps },
	opacity = op_str,
})

-- Luminous glass rims derived from the active border gradient pair
local edge = mix(c1, 0xffffff, 0.72)
local focus_edge = mix(c2, 0xffffff, 0.56)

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

-- ── Widget Liquid Glass preset (source of truth for blur strength) ───────────
hg.preset("widget", {
	inherits = "pomme",

	glass_opacity = 1.0,
	blur_strength = 2.05,
	blur_iterations = 4,
	noise_strength = 0.015,

	edge_thickness_px = 14.0,
	edge_height = 16.0,
	refraction_strength = 1.9,
	refraction_flow = 0.58,
	refraction_spread = 0.42,
	chromatic_aberration = 0.20,
	lens_distortion = 0.07,
	fresnel_reflection = 0.40,

	bevel_strength = 0.54,
	bevel_size = 1.8,
	bevel_color = rgba(edge, 0x8a),
	bevel_tint = 0.42,
	bevel_angle = 315.0,
	bevel_shadow = 0.18,

	fresnel_strength = 0.36,
	fresnel_tint = 0.46,
	fresnel_color = rgba(edge, 0x72),

	specular_strength = 0.52,
	specular_angle = 325.0,

	focus_light = 0.0,
	frost = 0.90,
	frost_blur = 3.0,

	dark = {
		tint_color = rgba(background, gc.widget_tint or 0x20),
		brightness = gc.widget_brightness or 0.90,
		contrast = 1.08,
		saturation = gc.sat or 1.46,
		vibrancy = gc.vib or 0.64,
		vibrancy_darkness = 0.10,
		adaptive_dim = gc.widget_dim or 0.16,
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

-- ── Window preset (terminals & themed apps: exact widget blur, slightly lighter)
hg.preset("apple", {
	inherits = "widget",

	focus_light = 0.28,
	focus_light_color = rgba(focus_edge, 0xb0),

	dark = {
		tint_color = rgba(background, gc.win_tint or 0x14),
		brightness = gc.win_brightness or 0.96,
		contrast = 1.07,
		saturation = (gc.sat or 1.46) + 0.04,
		vibrancy = (gc.vib or 0.64) + 0.04,
		vibrancy_darkness = 0.06,
		adaptive_dim = gc.win_dim or 0.10,
		adaptive_boost = 0.0,
	},

	light = {
		tint_color = rgba(mix(0xf7f5f0, accent, 0.06), 0x40),
		brightness = 1.06,
		contrast = 1.04,
		saturation = 1.14,
		vibrancy = 0.30,
		adaptive_boost = 0.32,
		adaptive_dim = 0.0,
	},
})

-- ── Apply identical widget liquid-glass blur to top bar & desktop widgets
local widget_layer_opts = {
	preset = "widget",
	mask_mode = "contour",
	mask_threshold = 0.24,
	mask_feather = 0.08,
}
hg.layer("omacale", widget_layer_opts)
hg.layer("omacale-widgets", widget_layer_opts)
