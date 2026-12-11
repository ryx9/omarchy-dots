-- HyprGlass: Apple-style liquid glass for the transparent windows you already
-- have. Binary: ~/.local/share/hyprglass/hyprglass.so, built from the
-- `hyprland-0.57` branch of https://github.com/hyprnux/hyprglass against the
-- installed Hyprland headers (the prebuilt release links an older
-- libhyprgraphics). Rebuild with `make` after a Hyprland update.
--
-- Hyprland won't keep this plugin when it is loaded from inside the config, so
-- hypr/autostart.lua loads it with `hyprctl plugin load` at login; loading it
-- makes Hyprland re-read the config, and the block below then takes effect.
--
-- The tint follows the current Omarchy theme: this file is re-read on every
-- Hyprland reload, which `omarchy theme set` triggers.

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

-- Linear mix of two 0xRRGGBB colours (t = 0 gives a, t = 1 gives b).
local function mix(a, b, t)
	local ar, ag, ab = channels(a)
	local br, bg, bb = channels(b)
	local function ch(x, y)
		return math.floor(x + (y - x) * t + 0.5)
	end
	return (ch(ar, br) << 16) | (ch(ag, bg) << 8) | ch(ab, bb)
end

-- 0xRRGGBB plus an alpha byte -> the 0xRRGGBBAA hyprglass expects.
local function rgba(c, alpha)
	return (c << 8) | alpha
end

local colors, mode = read_theme()
local accent = colors.accent or 0x8bb6c4
local background = colors.background or 0x0d171f
local foreground = colors.foreground or 0xdfcab2

-- Pull the theme accent deep toward its background on dark themes so the tint
-- feels like coloured crystal rather than a milky pastel veil. Light themes
-- stay airy toward white with a hint of the theme accent.
local tint
if mode == "light" then
	tint = mix(0xffffff, accent, 0.25)
else
	tint = mix(background, accent, 0.22)
end
local edge = mix(accent, 0xffffff, 0.45) -- crisp theme-tinted rim highlight

-- ── Look ─────────────────────────────────────────────────────────────────────
hg.config({
	default_theme = mode == "light" and "light" or "dark",
	default_preset = "apple",
	-- Zen, T3 Code and kitty all report an opaque surface to Hyprland even though
	-- they are drawn translucent, so skipping "opaque" windows hid the glass.
	skip_opaque_windows = false,
	layers = { enabled = false }, -- leave the bar, dock and clock alone
})

-- Apple Liquid Glass: full glass layer opacity so 100% of the backdrop is
-- deeply blurred (no raw sharp background bleeding through), crisp thin bevel
-- & lens rim, and high-contrast rich vibrancy instead of milky grey haze.
hg.preset("apple", {
	inherits = "pomme",

	glass_opacity = 1.0, -- must be 1.0 so the glass replaces 100% of raw unblurred backdrop
	blur_strength = 10.0, -- heavy deep blur
	blur_iterations = 5, -- plugin max (1-5)
	noise_strength = 0.0,

	edge_thickness_px = 18.0,
	edge_height = 24.0,
	fresnel_reflection = 0.28,
	refraction_strength = 0.9,
	chromatic_aberration = 0.35,
	lens_distortion = 0.25,

	fresnel_strength = 0.16,
	fresnel_tint = 0.55,
	fresnel_color = rgba(edge, 0x70),
	specular_strength = 0.35,
	bevel_strength = 0.65,
	bevel_size = 2.5,
	bevel_color = rgba(edge, 0x80),
	bevel_tint = 0.45,
	bevel_shadow = 0.25,

	tint_color = rgba(tint, 0x1c),

	dark = {
		tint_color = rgba(tint, 0x1c),
		brightness = 0.92,
		contrast = 1.18, -- >1.0 pulls away from 0.5 grey, preventing milky wash
		saturation = 1.35,
		vibrancy = 0.4,
		vibrancy_darkness = 0.25,
		adaptive_dim = 0.12,
	},
	light = {
		tint_color = rgba(tint, 0x2a),
		brightness = 1.04,
		contrast = 1.06,
		saturation = 1.25,
		vibrancy = 0.25,
		adaptive_boost = 0.1,
	},
})
