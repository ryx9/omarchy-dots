#!/bin/bash
# Theme-sync hook run on every `omarchy theme set`:
# 1. Computes per-theme optimal dark glass opacity/tint/vibrancy (based on theme
#    background luminance & saturation so muted themes like Everforest stay
#    luminous & glassy instead of muddy, while light themes are 100% opaque).
# 2. Picks a high-contrast, visibly distinct two-shade border gradient from the
#    active theme + wallpaper dominant hues (min 65° hue separation so Hyprland
#    borderangle rotation is unmistakably visible).
# 3. Writes border-colors.lua (HyprGlass + borders + T3Code/themed-app opacity),
#    theme-glass.json (live-watched by Quickshell bar & widgets), and updates
#    terminal opacity (kitty, alacritty, foot, ghostty).

set -u

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/current"
COLORS_FILE="$STATE_DIR/theme/colors.toml"
BG_LINK="$STATE_DIR/background"
BORDER_LUA="$STATE_DIR/border-colors.lua"
GLASS_JSON="$STATE_DIR/theme-glass.json"
[[ -f "$COLORS_FILE" ]] || exit 0

OPACITY=$(python3 - "$COLORS_FILE" "$BG_LINK" "$BORDER_LUA" "$GLASS_JSON" <<'PY'
import colorsys, json, math, os, re, sys

colors_path, bg_path, border_out, glass_json_out = sys.argv[1:5]

try:
    text = open(colors_path, "r", encoding="utf-8").read()
except OSError:
    print("0.48")
    sys.exit(0)

palette = {}
for k, hx in re.findall(r'^[ \t]*([a-zA-Z0-9_]+)[ \t]*=[ \t]*["\']?#?([0-9a-fA-F]{6})["\']?', text, re.M):
    palette[k] = hx.lower()

def hex_to_rgb(hx):
    return int(hx[0:2], 16) / 255.0, int(hx[2:4], 16) / 255.0, int(hx[4:6], 16) / 255.0

def rgb_to_hex(r, g, b):
    return f"{max(0, min(255, int(round(r * 255)))):02x}{max(0, min(255, int(round(g * 255)))):02x}{max(0, min(255, int(round(b * 255)))):02x}"

def lum(hx):
    r, g, b = hex_to_rgb(hx)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b

def hue_dist(h1, h2):
    d = abs(h1 - h2) % 1.0
    return min(d, 1.0 - d)

bg_hex = palette.get("background", "1a1b26")
bg_lum = lum(bg_hex)
_, bg_sat, bg_val = colorsys.rgb_to_hsv(*hex_to_rgb(bg_hex))

m_mode = re.search(r'^[ \t]*mode[ \t]*=[ \t]*["\']?(light|dark)["\']?', text, re.M | re.I)
if m_mode:
    mode = m_mode.group(1).lower()
else:
    mode = "light" if bg_lum > 0.5 else "dark"

# ── Extract dominant vibrant hues & overall saturation from active wallpaper ─
wall_hues = []
wall_sat = 0.25
if os.path.exists(bg_path):
    try:
        from PIL import Image
        img = Image.open(os.path.realpath(bg_path)).convert("RGB")
        img.thumbnail((64, 64))
        bins = {}
        s_sum = 0.0
        n_px = 0
        pixels = img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata()
        for r, g, b in pixels:
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            h, s, v = colorsys.rgb_to_hsv(rf, gf, bf)
            s_sum += s
            n_px += 1
            if s < 0.18 or v < 0.14 or v > 0.96:
                continue
            bucket = int(round(h * 12)) % 12
            bins[bucket] = bins.get(bucket, 0.0) + s * (0.4 + 0.6 * v)
        if n_px > 0:
            wall_sat = s_sum / n_px
        top = sorted(bins.items(), key=lambda kv: kv[1], reverse=True)[:3]
        wall_hues = [(b / 12.0, w) for b, w in top]
    except Exception:
        pass

# ── Per-theme dark glass calibration (luminance + saturation + wallpaper) ────
# Mid-dark muted themes (e.g. Everforest #2d353b, Gruvbox, Nord, Ristretto)
# turn muddy with heavy dark tint, so they get lower opacity, lighter tint,
# less dim, and stronger vibrancy. Deep dark themes (Catppuccin, Tokyo Night)
# hold rich color with slightly firmer glass; vivid wallpapers (sat > 0.45)
# get a gentle opacity/dim boost so colored terminal labels stay crisp.
if mode == "light":
    widget_alpha = 1.0
    term_opacity = 1.0
    app_opacity = 1.0
    widget_tint = 0x58
    widget_brightness = 1.06
    widget_dim = 0.0
    win_tint = 0x40
    win_brightness = 1.06
    win_dim = 0.0
    sat = 1.14
    vib = 0.30
elif bg_lum >= 0.145 and bg_sat < 0.30:
    # Mid-dark muted/earthy (Everforest, Nord, Gruvbox, Ristretto)
    widget_alpha = 0.44
    term_opacity = 0.42
    app_opacity = 0.70
    widget_tint = 0x16
    widget_brightness = 0.94
    widget_dim = 0.10
    win_tint = 0x0e
    win_brightness = 1.00
    win_dim = 0.05
    sat = 1.54
    vib = 0.74
elif bg_lum < 0.06:
    # Ultra-dark / OLED (Vantablack, Void)
    widget_alpha = 0.48
    term_opacity = 0.46
    app_opacity = 0.74
    widget_tint = 0x1c
    widget_brightness = 0.92
    widget_dim = 0.12
    win_tint = 0x12
    win_brightness = 0.98
    win_dim = 0.06
    sat = 1.48
    vib = 0.68
else:
    # Classic rich dark (Tokyo Night, Catppuccin, Van Gogh, Dracula)
    widget_alpha = 0.50
    term_opacity = 0.46
    app_opacity = 0.72
    widget_tint = 0x1e
    widget_brightness = 0.90
    widget_dim = 0.14
    win_tint = 0x12
    win_brightness = 0.97
    win_dim = 0.08
    sat = 1.48
    vib = 0.66

if mode == "dark" and wall_sat > 0.45:
    # Vivid/neon wallpaper readability guard (e.g. Tokyo Night sunset)
    boost = min(1.0, (wall_sat - 0.45) / 0.25)
    widget_alpha = min(0.64, widget_alpha + 0.08 * boost)
    term_opacity = min(0.62, term_opacity + 0.12 * boost)
    app_opacity = min(0.80, app_opacity + 0.06 * boost)
    widget_tint = min(0x30, widget_tint + int(round(0x0c * boost)))
    win_tint = min(0x28, win_tint + int(round(0x0e * boost)))
    widget_dim = min(0.26, widget_dim + 0.08 * boost)
    win_dim = min(0.22, win_dim + 0.12 * boost)
    sat = max(1.18, sat - 0.22 * boost)
    vib = max(0.42, vib - 0.16 * boost)

# ── Pick two unmistakably distinct, harmonious shades for rotating borders ───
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

    # Enforce strong hue separation (>= 0.18, ideal ~0.34 / 122°) so Hyprland's
    # borderangle rotation is clearly visible instead of looking static.
    def score_c2(item):
        k, hx, h, s, v = item
        if hx == c1:
            return -999.0
        hd = hue_dist(h, h1)
        if hd < 0.16:
            return -50.0 + hd * 100.0
        # Sweet spot: 0.24..0.46 (~86°..165° separation)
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

try:
    os.makedirs(os.path.dirname(border_out), exist_ok=True)
    with open(border_out, "w", encoding="utf-8") as f:
        f.write(
            "return {\n"
            f'\tmode = "{mode}",\n'
            f"\tc1 = 0x{c1},\n"
            f"\tc2 = 0x{c2},\n"
            f"\tinactive = 0x{inactive},\n"
            f"\tapp_opacity = {app_opacity:.2f},\n"
            f"\twidget_tint = 0x{widget_tint:02x},\n"
            f"\twidget_brightness = {widget_brightness:.2f},\n"
            f"\twidget_dim = {widget_dim:.2f},\n"
            f"\twin_tint = 0x{win_tint:02x},\n"
            f"\twin_brightness = {win_brightness:.2f},\n"
            f"\twin_dim = {win_dim:.2f},\n"
            f"\tsat = {sat:.2f},\n"
            f"\tvib = {vib:.2f},\n"
            "}\n"
        )
    with open(glass_json_out, "w", encoding="utf-8") as f:
        json.dump(
            {
                "mode": mode,
                "widgetAlpha": round(widget_alpha, 2),
                "termOpacity": round(term_opacity, 2),
                "appOpacity": round(app_opacity, 2),
                "c1": f"#{c1}",
                "c2": f"#{c2}",
            },
            f,
            indent=2,
        )
        f.write("\n")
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
