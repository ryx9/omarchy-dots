#!/bin/bash
# Theme-sync hook run on every `omarchy theme set`:
# 1. Perceptually calibrates dark-theme glass opacity, deepened tint RGB, frost,
#    brightness, adaptive_dim, and vibrancy per theme (factoring in background
#    luminance/chroma, active wallpaper glare/saturation, and per-theme tuning)
#    so every dark theme looks uniformly rich & crystal-smoked — never milky or
#    washed-out — while all light themes remain 100% solid opaque.
# 2. Picks a high-contrast two-shade border gradient from the active theme +
#    wallpaper dominant hues.
# 3. Writes border-colors.lua (HyprGlass + borders + themed-app opacity),
#    theme-glass.json (live-watched by Quickshell bar & widgets),
#    hyprlock-colors.conf (live theme colors for hyprlock), and updates terminal
#    background opacity (kitty, alacritty, foot, ghostty).

set -u

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/current"
COLORS_FILE="$STATE_DIR/theme/colors.toml"
THEME_NAME_FILE="$STATE_DIR/theme.name"
BG_LINK="$STATE_DIR/background"
BORDER_LUA="$STATE_DIR/border-colors.lua"
GLASS_JSON="$STATE_DIR/theme-glass.json"
HYPRLOCK_CONF="$STATE_DIR/hyprlock-colors.conf"
[[ -f "$COLORS_FILE" ]] || exit 0

OPACITY=$(python3 - "$COLORS_FILE" "$THEME_NAME_FILE" "$BG_LINK" "$BORDER_LUA" "$GLASS_JSON" "$HYPRLOCK_CONF" <<'PY'
import colorsys, json, math, os, re, sys

colors_path, theme_name_path, bg_path, border_out, glass_json_out, hyprlock_out = sys.argv[1:7]

try:
    text = open(colors_path, "r", encoding="utf-8").read()
except OSError:
    print("0.74")
    sys.exit(0)

theme_slug = ""
try:
    theme_slug = open(theme_name_path, "r", encoding="utf-8").read().strip().lower()
except OSError:
    pass

palette = {}
for k, hx in re.findall(r'^[ \t]*([a-zA-Z0-9_]+)[ \t]*=[ \t]*["\']?#?([0-9a-fA-F]{6})["\']?', text, re.M):
    palette[k] = hx.lower()

def clamp(x, lo, hi):
    return max(lo, min(hi, x))

def lerp(a, b, t):
    return a + (b - a) * t

def hex_to_rgb(hx):
    return int(hx[0:2], 16) / 255.0, int(hx[2:4], 16) / 255.0, int(hx[4:6], 16) / 255.0

def hex_to_rgb255(hx):
    return int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16)

def rgb_to_hex(r, g, b):
    return f"{max(0, min(255, int(round(r * 255)))):02x}{max(0, min(255, int(round(g * 255)))):02x}{max(0, min(255, int(round(b * 255)))):02x}"

def scale_hex(hx, factor):
    r, g, b = hex_to_rgb(hx)
    return rgb_to_hex(r * factor, g * factor, b * factor)

def mix_hex(hx1, hx2, t):
    r1, g1, b1 = hex_to_rgb(hx1)
    r2, g2, b2 = hex_to_rgb(hx2)
    return rgb_to_hex(lerp(r1, r2, t), lerp(g1, g2, t), lerp(b1, b2, t))

def lum(hx):
    r, g, b = hex_to_rgb(hx)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b

def hue_dist(h1, h2):
    d = abs(h1 - h2) % 1.0
    return min(d, 1.0 - d)

bg_hex = palette.get("background", "1a1b26")
fg_hex = palette.get("foreground", "cdd6f4")
bg_lum = lum(bg_hex)
_, bg_sat, bg_val = colorsys.rgb_to_hsv(*hex_to_rgb(bg_hex))

m_mode = re.search(r'^[ \t]*mode[ \t]*=[ \t]*["\']?(light|dark)["\']?', text, re.M | re.I)
if m_mode:
    mode = m_mode.group(1).lower()
else:
    mode = "light" if bg_lum > 0.5 else "dark"

# ── Analyze active wallpaper: dominant hues + brightness/glare/saturation ────
wall_hues = []
wall_mean_lum = 0.20
wall_p90_lum = 0.35
wall_sat = 0.30
if os.path.exists(bg_path):
    try:
        from PIL import Image
        img = Image.open(os.path.realpath(bg_path)).convert("RGB")
        img.thumbnail((64, 64))
        bins = {}
        lums = []
        s_sum = 0.0
        pixels = img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata()
        for r, g, b in pixels:
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            lums.append(0.2126 * rf + 0.7152 * gf + 0.0722 * bf)
            h, s, v = colorsys.rgb_to_hsv(rf, gf, bf)
            s_sum += s
            if s < 0.18 or v < 0.14 or v > 0.96:
                continue
            bucket = int(round(h * 12)) % 12
            bins[bucket] = bins.get(bucket, 0.0) + s * (0.4 + 0.6 * v)
        if lums:
            lums.sort()
            wall_mean_lum = sum(lums) / len(lums)
            wall_p90_lum = lums[min(len(lums) - 1, int(len(lums) * 0.90))]
            wall_sat = s_sum / len(lums)
        top = sorted(bins.items(), key=lambda kv: kv[1], reverse=True)[:3]
        wall_hues = [(b / 12.0, w) for b, w in top]
    except Exception:
        pass

# ── Per-theme fine-tuning deltas for all installed dark themes ───────────────
# Keys: (d_term, d_widget, d_app, d_frost, d_bright, d_dim, d_tint_darken)
# Positive d_term/d_widget/d_app makes glass firmer; negative makes it clearer.
THEME_TUNING = {
    # Pitch-black / OLED dark themes: hold crisp obsidian depth at lower alpha
    "vantablack":                               (-0.04, -0.04, -0.02, +0.02, +0.02, -0.02, 0.00),
    "void":                                     (-0.03, -0.03, -0.02, +0.01, +0.01, -0.02, 0.00),
    "a-road-with-lightning-bolts-in-the-aether":(-0.02, -0.02, -0.01,  0.00, -0.01, +0.01, 0.02),
    "liquid-glass":                             (-0.05, -0.05, -0.03, +0.03, +0.02, -0.03, 0.00),
    "anduril-bluechip":                         (-0.02, -0.02, -0.01,  0.00,  0.00,  0.00, 0.00),
    "last-horizon":                             (-0.02, -0.02, -0.01,  0.00,  0.00,  0.00, 0.00),
    "ethereal":                                 (-0.02, -0.02,  0.00,  0.00, -0.01, +0.01, 0.04),
    "hackerman":                                (-0.02, -0.02,  0.00,  0.00,  0.00,  0.00, 0.02),
    "chinese-hills":                            (+0.04, +0.03, +0.03, -0.04, -0.04, +0.05, 0.08),
    "nordwall":                                 (-0.01, -0.01,  0.00, -0.01, -0.01, +0.01, 0.04),
    "solaris":                                  (-0.01, -0.01,  0.00, -0.01, -0.01, +0.01, 0.04),
    "sun-setting-horizon":                      (-0.01, -0.01,  0.00, -0.01, -0.02, +0.02, 0.05),
    "periphery":                                (+0.01, +0.00, +0.01, -0.02, -0.02, +0.02, 0.06),
    "nature":                                   (-0.01, -0.01,  0.00, -0.01, -0.01, +0.01, 0.05),
    "diablo-dreams":                            (+0.02, +0.01, +0.02, -0.03, -0.03, +0.03, 0.06),
    "commit":                                   (-0.02, -0.02, -0.01, +0.01, +0.01, -0.01, 0.02),
    "cthulhu-deep-one":                         (-0.01, -0.01,  0.00,  0.00,  0.00,  0.00, 0.04),
    # Deep charcoal, purple & saturated midnight dark themes
    "lavender":                                 (+0.02, +0.01, +0.02, -0.03, -0.03, +0.03, 0.12),
    "coppernight":                              (+0.01, +0.00, +0.01, -0.02, -0.02, +0.02, 0.09),
    "matte-black":                              (-0.02, -0.02,  0.00, -0.01,  0.00,  0.00, 0.05),
    "vhs80":                                    (+0.01, +0.00, +0.01, -0.02, -0.02, +0.02, 0.08),
    "sf":                                       (+0.01, +0.00, +0.01, -0.02, -0.02, +0.02, 0.08),
    "solitude":                                 (-0.01, -0.01,  0.00, -0.01,  0.00,  0.00, 0.05),
    "blade-rainner":                            (+0.01, +0.00, +0.01, -0.02, -0.02, +0.02, 0.08),
    "aether":                                   (+0.01, +0.00, +0.01, -0.02, -0.02, +0.02, 0.08),
    "futurism":                                 (+0.00, +0.00, +0.01, -0.01, -0.01, +0.01, 0.08),
    "delete":                                   (+0.00, +0.00, +0.01, -0.01, -0.01, +0.01, 0.07),
    "dos-moos":                                 (-0.01, -0.01,  0.00,  0.00,  0.00,  0.00, 0.06),
    "screenshot-2026-07-09-09-21-30":           (+0.01, +0.01, +0.01, -0.02, -0.02, +0.02, 0.10),
    "5-zen-boat":                               (+0.01, +0.01, +0.01, -0.02, -0.02, +0.02, 0.10),
    "retro-82":                                 (+0.01,  0.00, +0.01, -0.02, -0.02, +0.02, 0.10),
    "van-gogh":                                 (+0.01,  0.00, +0.01, -0.02, -0.02, +0.02, 0.10),
    "rose-pine-dark":                           (+0.01,  0.00, +0.01, -0.02, -0.01, +0.01, 0.08),
    "atlas-deco":                               (+0.02, +0.01, +0.02, -0.03, -0.03, +0.03, 0.12),
    # Classic daily dark themes (prevent sunset/bright-bg milkiness)
    "mechanoonna":                              (+0.02, +0.01, +0.02, -0.03, -0.03, +0.03, 0.13),
    "tokyo-night":                              (+0.01,  0.00, +0.01, -0.02, -0.02, +0.02, 0.10),
    "starship":                                 (+0.01, +0.01, +0.01, -0.02, -0.02, +0.02, 0.10),
    "event-horizon":                            (+0.01, +0.01, +0.01, -0.02, -0.02, +0.02, 0.12),
    "wallhaven-4dmwo4":                         (+0.02, +0.01, +0.01, -0.03, -0.02, +0.02, 0.13),
    "catppuccin":                               (+0.02, +0.01, +0.02, -0.03, -0.03, +0.03, 0.14),
    "omarchy-oxycarbon-theme":                  (+0.02, +0.01, +0.02, -0.03, -0.03, +0.03, 0.14),
    "kanagawa":                                 (+0.02, +0.01, +0.01, -0.03, -0.02, +0.02, 0.12),
    "lumon":                                    (+0.02, +0.01, +0.02, -0.03, -0.03, +0.03, 0.14),
    "jade-horse":                               (+0.02, +0.01, +0.01, -0.03, -0.02, +0.02, 0.14),
    "miasma":                                   (+0.02, +0.01, +0.02, -0.03, -0.03, +0.03, 0.16),
    # Elevated slate / earthy mid-dark themes: strongest anti-milkiness & tint deepening
    "giants":                                   (+0.03, +0.02, +0.02, -0.04, -0.04, +0.04, 0.18),
    "ristretto":                                (+0.02, +0.01, +0.02, -0.04, -0.04, +0.04, 0.18),
    "gruvbox":                                  (+0.02, +0.01, +0.02, -0.04, -0.04, +0.04, 0.18),
    "nord":                                     (+0.03, +0.02, +0.02, -0.05, -0.05, +0.05, 0.22),
    "everforest":                               (+0.03, +0.02, +0.02, -0.05, -0.05, +0.05, 0.22),
}

# ── Per-theme glass calibration (light themes stay 100% solid opaque) ────────
if mode == "light":
    widget_alpha = 1.00
    term_opacity = 1.00
    app_opacity = 1.00
    tint_rgb = bg_hex
    widget_tint = 0x58
    widget_brightness = 1.06
    widget_dim = 0.00
    win_tint = 0x40
    win_brightness = 1.06
    win_dim = 0.00
    frost = 0.72
    frost_blur = 2.00
    contrast = 1.04
    sat = 1.14
    vib = 0.30
    vib_dark = 0.08
else:
    # Continuous dark-theme luminance normalization: 0.0 (pitch black) -> 1.0 (Nord/Everforest)
    t_lum = clamp((bg_lum - 0.02) / 0.19, 0.0, 1.0)

    # High-chroma dark backgrounds (deep navy/teal) glow perceptually brighter under blur
    chroma_lift = clamp((bg_sat - 0.40) / 0.50, 0.0, 1.0) * (0.35 + 0.65 * t_lum)

    # Wallpaper glare factor: bright skies/sunsets/parchment (high p90 or mean lum)
    # cause milky bleed-through unless opacity, dim, and tint step up smoothly.
    wall_glare = (
        clamp((wall_p90_lum - 0.28) / 0.46, 0.0, 1.0) * 0.60
        + clamp((wall_mean_lum - 0.18) / 0.42, 0.0, 1.0) * 0.40
    )
    # Extra guard for ultra-bright wallpapers paired with dark themes (e.g. chinese-hills, giants)
    extreme_glare = clamp((wall_mean_lum - 0.42) / 0.35, 0.0, 1.0)
    wall_vivid = clamp((wall_sat - 0.42) / 0.35, 0.0, 1.0)
    dark_wall_bonus = clamp((0.14 - wall_mean_lum) / 0.12, 0.0, 1.0)

    # Baseline smooth curves across dark theme luminance
    term_opacity = lerp(0.67, 0.78, t_lum)
    widget_alpha = lerp(0.64, 0.75, t_lum)
    app_opacity  = lerp(0.80, 0.87, t_lum)

    # Crystal-smoked glass frost (far below old milky 0.90!)
    frost      = lerp(0.24, 0.14, t_lum)
    frost_blur = lerp(1.45, 1.15, t_lum)

    # Keep blurred backdrop rich and deep across every dark theme shade
    widget_brightness = lerp(0.90, 0.79, t_lum) - 0.03 * chroma_lift
    widget_dim        = lerp(0.18, 0.28, t_lum) + 0.03 * chroma_lift
    widget_tint       = int(round(lerp(0x26, 0x36, t_lum)))
    contrast          = lerp(1.06, 1.10, t_lum)
    sat               = lerp(1.24, 1.14, t_lum) - 0.08 * chroma_lift
    vib               = lerp(0.36, 0.24, t_lum) - 0.06 * chroma_lift
    vib_dark          = lerp(0.24, 0.36, t_lum)

    # Darken the tint RGB proportionally to bg_lum so pale slate backgrounds
    # (#2e3440 Nord, #2d353b Everforest) never add gray/milky haze to the glass.
    tint_darken = lerp(0.00, 0.38, t_lum)

    # Apply per-theme fine-tuning if known
    if theme_slug in THEME_TUNING:
        d_term, d_wid, d_app, d_frost, d_bri, d_dim, d_td = THEME_TUNING[theme_slug]
        term_opacity      += d_term
        widget_alpha      += d_wid
        app_opacity       += d_app
        frost             += d_frost
        widget_brightness += d_bri
        widget_dim        += d_dim
        tint_darken       += d_td

    # Wallpaper glare & vividness protection (kills milky blowout on bright skies/parchment)
    term_opacity      += 0.06 * wall_glare + 0.05 * extreme_glare + 0.02 * wall_vivid - 0.04 * dark_wall_bonus
    widget_alpha      += 0.05 * wall_glare + 0.05 * extreme_glare + 0.02 * wall_vivid - 0.04 * dark_wall_bonus
    app_opacity       += 0.04 * wall_glare + 0.03 * extreme_glare + 0.01 * wall_vivid - 0.02 * dark_wall_bonus
    widget_dim        += 0.12 * wall_glare + 0.06 * extreme_glare + 0.04 * wall_vivid - 0.04 * dark_wall_bonus
    widget_brightness -= 0.07 * wall_glare + 0.04 * extreme_glare + 0.02 * wall_vivid - 0.03 * dark_wall_bonus
    widget_tint       += int(round(0x10 * wall_glare + 0x0a * extreme_glare + 0x05 * wall_vivid - 0x06 * dark_wall_bonus))
    frost             -= 0.05 * wall_glare + 0.03 * extreme_glare
    sat               -= 0.10 * wall_vivid + 0.04 * wall_glare
    vib               -= 0.08 * wall_glare + 0.06 * wall_vivid
    vib_dark          += 0.06 * wall_glare + 0.04 * extreme_glare

    # Final safety clamps
    term_opacity      = clamp(term_opacity, 0.60, 0.88)
    widget_alpha      = clamp(widget_alpha, 0.58, 0.85)
    app_opacity       = clamp(app_opacity,  0.76, 0.92)
    frost             = clamp(frost,        0.10, 0.28)
    frost_blur        = clamp(frost_blur,   1.05, 1.55)
    widget_brightness = clamp(widget_brightness, 0.70, 0.94)
    widget_dim        = clamp(widget_dim,   0.14, 0.45)
    widget_tint       = int(clamp(widget_tint, 0x1e, 0x52))
    sat               = clamp(sat,          1.04, 1.30)
    vib               = clamp(vib,          0.15, 0.40)
    vib_dark          = clamp(vib_dark,     0.20, 0.46)
    tint_darken       = clamp(tint_darken,  0.00, 0.56)

    tint_rgb = scale_hex(bg_hex, 1.0 - tint_darken)

    # Windows get slightly stronger dimming/tint than bar widgets for crisp code readability
    win_tint       = int(clamp(widget_tint + 0x04, 0x20, 0x56))
    win_brightness = clamp(widget_brightness - 0.02, 0.68, 0.92)
    win_dim        = clamp(widget_dim + 0.03, 0.16, 0.48)

# ── Pick two unmistakably distinct, harmonious shades for active borders ─────
cand_keys = [
    "accent", "bright_magenta", "bright_yellow", "bright_red", "bright_cyan",
    "bright_blue", "bright_green", "magenta", "orange", "yellow", "red",
    "blue", "cyan", "green",
]
cands = []
seen = set()
for k in cand_keys:
    hx = palette.get(k)
    if not hx or hx in seen:
        continue
    seen.add(hx)
    r, g, b = hex_to_rgb(hx)
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    if k != "accent":
        if mode == "dark" and v < 0.50:
            continue
        if mode == "light" and v > 0.92:
            continue
        if s < 0.22:
            continue
    cands.append((k, hx, h, s, v))

if not cands:
    c1 = palette.get("accent", "7fbbb3")
    c2 = palette.get("magenta", palette.get("yellow", "d699b6"))
else:
    first = max(
        cands,
        key=lambda i: (1.50 if i[0] == "accent" else 0.0)
        + i[3] * 0.45
        + (i[4] * 0.20 if mode == "dark" else (1.0 - i[4]) * 0.15),
    )
    c1, h1, s1, v1 = first[1], first[2], first[3], first[4]

    def score_c2(item):
        k, hx, h, s, v = item
        if hx == c1:
            return -999.0
        hd = hue_dist(h, h1)
        if hd < 0.16:
            return -50.0 + hd * 100.0
        sep_score = 1.0 - abs(hd - 0.34) / 0.26
        sc = sep_score * 1.15 + s * 0.65 + (v * 0.25 if mode == "dark" else 0.0)
        if wall_hues:
            best_w = max(1.0 - hue_dist(h, wh) * 2.0 for wh, _ in wall_hues)
            sc += 0.28 * best_w
        return sc

    second = max(cands, key=score_c2)
    c2 = second[1]
    if c2 == c1 or hue_dist(second[2], h1) < 0.14:
        r, g, b = colorsys.hsv_to_rgb((h1 + 0.33) % 1.0, min(0.88, max(0.45, s1)), min(0.95, max(0.68, v1)))
        c2 = rgb_to_hex(r, g, b)

inactive = palette.get("muted", palette.get("selection", palette.get("dark_foreground", "414868")))
err_hex = palette.get("red", palette.get("bright_red", "f7768e"))

def rgba_str(hx, alpha):
    r, g, b = hex_to_rgb255(hx)
    return f"rgba({r}, {g}, {b}, {alpha:.2f})"

try:
    os.makedirs(os.path.dirname(border_out), exist_ok=True)
    with open(border_out, "w", encoding="utf-8") as f:
        f.write(
            "return {\n"
            f'\tmode = "{mode}",\n'
            f'\ttheme = "{theme_slug}",\n'
            f"\tc1 = 0x{c1},\n"
            f"\tc2 = 0x{c2},\n"
            f"\tinactive = 0x{inactive},\n"
            f"\ttint_rgb = 0x{tint_rgb},\n"
            f"\tapp_opacity = {app_opacity:.2f},\n"
            f"\twidget_tint = 0x{widget_tint:02x},\n"
            f"\twidget_brightness = {widget_brightness:.2f},\n"
            f"\twidget_dim = {widget_dim:.2f},\n"
            f"\twin_tint = 0x{win_tint:02x},\n"
            f"\twin_brightness = {win_brightness:.2f},\n"
            f"\twin_dim = {win_dim:.2f},\n"
            f"\tfrost = {frost:.2f},\n"
            f"\tfrost_blur = {frost_blur:.2f},\n"
            f"\tcontrast = {contrast:.2f},\n"
            f"\tsat = {sat:.2f},\n"
            f"\tvib = {vib:.2f},\n"
            f"\tvib_dark = {vib_dark:.2f},\n"
            "}\n"
        )
    with open(glass_json_out, "w", encoding="utf-8") as f:
        json.dump(
            {
                "mode": mode,
                "theme": theme_slug,
                "widgetAlpha": round(widget_alpha, 2),
                "termOpacity": round(term_opacity, 2),
                "appOpacity": round(app_opacity, 2),
                "frost": round(frost, 2),
                "tintRgb": f"#{tint_rgb}",
                "c1": f"#{c1}",
                "c2": f"#{c2}",
            },
            f,
            indent=2,
        )
        f.write("\n")

    # ── Write live theme colors for hyprlock ─────────────────────────────────
    hl_bg_base = tint_rgb if mode == "dark" else bg_hex
    hl_card_alpha = 0.42 if mode == "dark" else 0.78
    hl_inner_alpha = 0.56 if mode == "dark" else 0.86
    hl_border_alpha = 0.24 if mode == "dark" else 0.28
    hl_bg_bright = 0.64 if mode == "dark" else (0.78 if wall_mean_lum < 0.48 else 0.90)
    hl_bg_contrast = 1.06 if mode == "dark" else 1.03
    hl_bg_vib = 0.24 if mode == "dark" else 0.16
    # Ensure card-free floating clock stays crisp over any dark or light wallpaper
    use_light_clock = (mode == "dark") or (wall_mean_lum < 0.48)
    hl_clock_hex = fg_hex if mode == "dark" else (bg_hex if use_light_clock else fg_hex)
    hl_shadow_rgba = "rgba(0, 0, 0, 0.46)" if use_light_clock else "rgba(255, 255, 255, 0.36)"
    with open(hyprlock_out, "w", encoding="utf-8") as f:
        f.write(
            f"# Auto-generated by 90-theme-opacity.sh for theme: {theme_slug or 'current'} ({mode})\n"
            f"$hl_bg = {rgba_str(hl_bg_base, 1.00)}\n"
            f"$hl_card = {rgba_str(hl_bg_base, hl_card_alpha)}\n"
            f"$hl_card_border = {rgba_str(fg_hex if mode == 'dark' else c1, hl_border_alpha)}\n"
            f"$hl_inner = {rgba_str(hl_bg_base, hl_inner_alpha)}\n"
            f"$hl_outer = {rgba_str(c1, 0.92)}\n"
            f"$hl_outer_alt = {rgba_str(c2, 0.92)}\n"
            f"$hl_font = {rgba_str(fg_hex, 0.96)}\n"
            f"$hl_muted = {rgba_str(fg_hex, 0.64)}\n"
            f"$hl_clock = {rgba_str(hl_clock_hex, 0.96)}\n"
            f"$hl_date = {rgba_str(hl_clock_hex, 0.78)}\n"
            f"$hl_shadow = {hl_shadow_rgba}\n"
            f"$hl_accent = {rgba_str(c1, 1.00)}\n"
            f"$hl_check = {rgba_str(c2, 0.95)}\n"
            f"$hl_fail = {rgba_str(err_hex, 0.95)}\n"
            f"$hl_bg_brightness = {hl_bg_bright:.2f}\n"
            f"$hl_bg_contrast = {hl_bg_contrast:.2f}\n"
            f"$hl_bg_vibrancy = {hl_bg_vib:.2f}\n"
        )
except OSError:
    pass

print(f"{term_opacity:.2f}")
PY
)

python3 - "$OPACITY" <<'PY'
import os, re, sys

opacity = sys.argv[1]
home = os.path.expanduser("~")

def update_file(path, fn):
    if not os.path.isfile(path):
        return
    with open(path, "r", encoding="utf-8") as f:
        old = f.read()
    new = fn(old)
    if new != old:
        with open(path, "w", encoding="utf-8") as f:
            f.write(new)

def set_kv_after_include(text, key_re, line, after_re=None):
    pat = re.compile(key_re, re.M)
    if pat.search(text):
        return pat.sub(line, text, count=1)
    if after_re:
        m = re.search(after_re, text, re.M)
        if m:
            pos = m.end()
            return text[:pos] + "\n" + line + text[pos:]
    sep = "" if (not text or text.endswith("\n")) else "\n"
    return text + sep + line + "\n"

def set_ini_key(text, section, key_re, line):
    header_re = re.compile(rf'^\[{re.escape(section)}\][ \t]*(?:#.*)?$', re.M)
    m = header_re.search(text)
    if not m:
        sep = "" if (not text or text.endswith("\n")) else ("\n\n" if not text.endswith("\n\n") else "")
        return text + f"{sep}[{section}]\n{line}\n"
    start = m.end()
    next_sec = re.search(r'^\[[^\]]+\]', text[start:], re.M)
    end = start + next_sec.start() if next_sec else len(text)
    body = text[start:end]
    pat = re.compile(key_re, re.M)
    if pat.search(body):
        new_body = pat.sub(line, body, count=1)
    else:
        ins = "\n" + line
        if body.endswith("\n\n"):
            new_body = body[:-1] + line + "\n\n"
        elif body.endswith("\n"):
            new_body = body + line + "\n"
        else:
            new_body = body + ins + "\n"
    return text[:start] + new_body + text[end:]

update_file(
    os.path.join(home, ".config/kitty/kitty.conf"),
    lambda t: set_kv_after_include(t, r'^[ \t]*background_opacity[ \t]+.*$', f'background_opacity {opacity}', r'^[ \t]*include[ \t]+.*$'),
)
update_file(
    os.path.join(home, ".config/alacritty/alacritty.toml"),
    lambda t: set_ini_key(t, "window", r'^[ \t]*opacity[ \t]*=.*$', f'opacity = {opacity}'),
)
update_file(
    os.path.join(home, ".config/foot/foot.ini"),
    lambda t: set_ini_key(t, "colors-dark", r'^[ \t]*alpha[ \t]*=.*$', f'alpha={opacity}'),
)
update_file(
    os.path.join(home, ".config/ghostty/config"),
    lambda t: set_kv_after_include(t, r'^[ \t]*background-opacity[ \t]*=.*$', f'background-opacity = {opacity}', r'^[ \t]*config-file[ \t]*=.*$'),
)
PY

pkill -SIGUSR1 -x kitty >/dev/null 2>&1 || true

if command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
fi
