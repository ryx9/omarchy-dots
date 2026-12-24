-- HyprGlass: Unified Apple Liquid Glass for bar, widgets, terminals, and themed apps.
-- Binary: ~/.local/share/hyprglass/hyprglass.so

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

local function read_border_colors(colors, mode)
	local ok, cached = pcall(dofile, os.getenv("HOME") .. "/.local/state/omarchy/current/border-colors.lua")
	if ok and type(cached) == "table" and cached.c1 and cached.c2 then
		return cached.c1, cached.c2, cached.inactive or colors.muted or 0x414868
	end
	local c1 = colors.accent or colors.blue or 0x7fbbb3
	local c2 = colors.green or colors.magenta or colors.cyan or 0xa7c080
	if c2 == c1 then
		c2 = colors.bright_magenta or colors.yellow or 0xdbbc7f
	end
	local inactive = colors.muted or colors.selection or 0x414868
	return c1, c2, inactive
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
local c1, c2, inactive_col = read_border_colors(colors, mode)
local accent = colors.accent or c1
local background = colors.background or 0x11111b

-- ── Dynamic animated two-shade active border gradient ────────────────────────
local active_grad = {
	colors = { string.format("rgba(%06xee)", c1), string.format("rgba(%06xee)", c2) },
	angle = 45,
}
local inactive_rgba = string.format("rgba(%06x55)", inactive_col)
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

-- ── Uniform opacity rules (dark: frosted glass, light: 100% opaque) ──────────
-- Browsers (zen, firefox, chromium, chrome-* PWAs) stay untouched and opaque.
-- Terminals manage their own exact bg opacity (0.62 dark / 1.0 light) with
-- 100% crisp text; override Omarchy's default 0.985/0.96 whole-window fade.
hl.window_rule({
	match = { tag = "terminal" },
	opacity = "1.0 override 1.0 override",
})

local themed_apps = "^(com\\.t3tools\\.T3Code|org\\.gnome\\.Nautilus|folio|omawrite|com\\.github\\.th-ch\\.youtube-music|1[pP]assword|com\\.onepassword\\.OnePassword)$"
hl.window_rule({
	match = { class = themed_apps },
	opacity = mode == "light" and "1.0 override 1.0 override" or "0.80 override 0.80 override",
})

-- Luminous icy rim and subtle focus highlight derived from the active theme.
local edge = mix(c1, 0xffffff, 0.72)
local focus_edge = mix(c2, 0xffffff, 0.52)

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
-- Deep multi-pass frost blur, restrained edge warp so text stays razor sharp,
-- subtle theme-tinted glass rim, and adaptive dim/boost.
hg.preset("widget", {
	inherits = "pomme",

	glass_opacity = 1.0,
	blur_strength = 2.1,
	blur_iterations = 4,
	noise_strength = 0.016,

	edge_thickness_px = 14.0,
	edge_height = 16.0,
	refraction_strength = 1.8,
	refraction_flow = 0.55,
	refraction_spread = 0.40,
	chromatic_aberration = 0.18,
	lens_distortion = 0.07,
	fresnel_reflection = 0.36,

	bevel_strength = 0.52,
	bevel_size = 1.8,
	bevel_color = rgba(edge, 0x86),
	bevel_tint = 0.40,
	bevel_angle = 315.0,
	bevel_shadow = 0.22,

	fresnel_strength = 0.34,
	fresnel_tint = 0.44,
	fresnel_color = rgba(edge, 0x6e),

	specular_strength = 0.48,
	specular_angle = 325.0,

	focus_light = 0.0,
	frost = 0.94,
	frost_blur = 3.2,

	dark = {
		tint_color = rgba(background, 0x54),
		brightness = 0.72,
		contrast = 1.08,
		saturation = 1.24,
		vibrancy = 0.42,
		vibrancy_darkness = 0.18,
		adaptive_dim = 0.38,
		adaptive_boost = 0.0,
	},

	light = {
		tint_color = rgba(mix(0xf7f5f0, accent, 0.08), 0x5e),
		brightness = 1.06,
		contrast = 1.04,
		saturation = 1.14,
		vibrancy = 0.30,
		adaptive_boost = 0.36,
		adaptive_dim = 0.0,
	},
})

-- ── Window preset (terminals & themed apps: exact widget blur, slightly lighter)
hg.preset("apple", {
	inherits = "widget",

	-- Same blur strength, iterations, frost & noise as widgets; softer dim &
	-- lighter tint so terminals and apps feel airy and readable.
	focus_light = 0.26,
	focus_light_color = rgba(focus_edge, 0xa8),

	dark = {
		tint_color = rgba(background, 0x36),
		brightness = 0.84,
		contrast = 1.07,
		saturation = 1.26,
		vibrancy = 0.46,
		vibrancy_darkness = 0.12,
		adaptive_dim = 0.22,
		adaptive_boost = 0.0,
	},

	light = {
		tint_color = rgba(mix(0xf7f5f0, accent, 0.06), 0x42),
		brightness = 1.06,
		contrast = 1.04,
		saturation = 1.14,
		vibrancy = 0.30,
		adaptive_boost = 0.32,
		adaptive_dim = 0.0,
	},
})

-- ── Apply identical widget liquid-glass blur to top bar & all desktop widgets
local widget_layer_opts = {
	preset = "widget",
	mask_mode = "contour",
	mask_threshold = 0.24,
	mask_feather = 0.08,
}
hg.layer("omacale", widget_layer_opts)
hg.layer("omacale-widgets", widget_layer_opts)
hg.layer("omacale-widgets-tl", widget_layer_opts)
hg.layer("omacale-widgets-tr", widget_layer_opts)
hg.layer("omacale-widgets-bl", widget_layer_opts)
hg.layer("omacale-widgets-br", widget_layer_opts)
hg.layer("omacale-widgets-weather", widget_layer_opts)
hg.layer("omacale-widgets-vitals", widget_layer_opts)
hg.layer("omacale-widgets-screentime", widget_layer_opts)
hg.layer("omacale-widgets-media", widget_layer_opts)
hg.layer("omacale-widgets-calendar", widget_layer_opts)
