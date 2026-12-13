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
local background = colors.background or 0x2d353b

-- A lighter, airy accent without losing the original theme identity.
local tint
if mode == "light" then
	tint = mix(0xffffff, accent, 0.20)
else
	tint = mix(accent, 0xffffff, 0.48)
end

-- Soft icy highlight.
local edge = mix(accent, 0xffffff, 0.68)

-- ── Look ─────────────────────────────────────────────────────────────────────
hg.config({
	default_theme = mode == "light" and "light" or "dark",
	default_preset = "apple",
	skip_opaque_windows = false,
	layers = { enabled = false },
})

-- ── Apple-inspired Liquid Glass ──────────────────────────────────────────────
hg.preset("apple", {
	inherits = "pomme",

	glass_opacity = 1.0,
	blur_strength = 5.5,
	blur_iterations = 2,
	noise_strength = 0.025,

	-- Subtle lens geometry
	edge_thickness_px = 9.0,
	edge_height = 12.0,
	fresnel_reflection = 0.22,
	refraction_strength = 0.65,
	chromatic_aberration = 0.08,
	lens_distortion = 0.12,

	-- Soft reflective edges
	fresnel_strength = 0.20,
	fresnel_tint = 0.38,
	fresnel_color = rgba(edge, 0x65),
	specular_strength = 0.28,
	bevel_strength = 0.38,
	bevel_size = 1.5,
	bevel_color = rgba(edge, 0x75),
	bevel_tint = 0.35,
	bevel_shadow = 0.15,

	-- Light, restrained colour tint
	tint_color = rgba(tint, 0x12),

	dark = {
		tint_color = rgba(tint, 0x12),
		brightness = 1.00,
		contrast = 1.08,
		saturation = 1.12,
		vibrancy = 0.35,
		vibrancy_darkness = 0.18,
		adaptive_dim = 0.06,
	},

	light = {
		tint_color = rgba(tint, 0x20),
		brightness = 1.04,
		contrast = 1.04,
		saturation = 1.12,
		vibrancy = 0.25,
		adaptive_boost = 0.08,
	},
})
