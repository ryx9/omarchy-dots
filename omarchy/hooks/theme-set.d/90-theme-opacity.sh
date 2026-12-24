#!/bin/bash
# Theme-sync hook run on every `omarchy theme set`:
# 1. Terminal opacity: 0.62 on dark themes (slightly lighter than 0.70 widgets)
#    and 1.0 (solid opaque) on all light themes.
# 2. Wallpaper- & theme-aware two-shade Hyprland border gradient written to
#    ~/.local/state/omarchy/current/border-colors.lua.
# 3. Live-reloads Kitty (SIGUSR1) and Hyprland so hypr/glass.lua applies the
#    exact same blur strength & dynamic borders to bar, widgets, terminals, and
#    themed apps (leaving browsers always opaque).

set -u

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/current"
COLORS_FILE="$STATE_DIR/theme/colors.toml"
BG_LINK="$STATE_DIR/background"
BORDER_LUA="$STATE_DIR/border-colors.lua"
[[ -f "$COLORS_FILE" ]] || exit 0

OPACITY=$(python3 - "$COLORS_FILE" "$BG_LINK" "$BORDER_LUA" <<'PY'
import colorsys, math, os, re, sys

colors_path, bg_path, border_out = sys.argv[1:4]

try:
    text = open(colors_path, "r", encoding="utf-8").read()
except OSError:
    print("0.62")
    sys.exit(0)

# Parse hex colors from colors.toml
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

m_mode = re.search(r'^[ \t]*mode[ \t]*=[ \t]*["\']?(light|dark)["\']?', text, re.M | re.I)
if m_mode:
    mode = m_mode.group(1).lower()
else:
    bg_hex = palette.get("background", "1a1b26")
    mode = "light" if lum(bg_hex) > 0.5 else "dark"

# Extract dominant vibrant hues from active wallpaper (fast 64x64 sample)
wall_hues = []
if os.path.exists(bg_path):
    try:
        from PIL import Image
        img = Image.open(os.path.realpath(bg_path)).convert("RGB")
        img.thumbnail((64, 64))
        bins = {}
        pixels = img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata()
        for r, g, b in pixels:
            rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
            h, s, v = colorsys.rgb_to_hsv(rf, gf, bf)
            if s < 0.20 or v < 0.14 or v > 0.96:
                continue
            bucket = int(round(h * 12)) % 12
            w = s * (0.4 + 0.6 * v)
            bins[bucket] = bins.get(bucket, 0.0) + w
        top = sorted(bins.items(), key=lambda kv: kv[1], reverse=True)[:3]
        wall_hues = [(b / 12.0, w) for b, w in top]
    except Exception:
        pass

# Gather vibrant theme candidate colors
cand_keys = [
    "accent", "bright_blue", "bright_cyan", "bright_magenta", "bright_green",
    "bright_yellow", "bright_red", "blue", "cyan", "magenta", "green",
    "yellow", "orange", "red",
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
    # Keep colors readable against theme background (always allow signature accent)
    if k != "accent":
        if mode == "dark" and v < 0.42:
            continue
        if mode == "light" and v > 0.90:
            continue
    cands.append((k, hx, h, s, v))

if not cands:
    fallback1 = palette.get("accent", "7fbbb3")
    c1 = fallback1
    c2 = palette.get("green", palette.get("blue", "a7c080"))
else:
    def score_c1(item):
        k, hx, h, s, v = item
        sc = 0.0
        if k == "accent":
            sc += 1.25
        sc += s * 0.45
        if mode == "dark":
            sc += v * 0.20
        else:
            sc += (1.0 - v) * 0.15
        if wall_hues:
            best_align = max(math.cos(2 * math.pi * hue_dist(h, wh)) * w for wh, w in wall_hues)
            norm = sum(w for _, w in wall_hues) or 1.0
            sc += 0.25 * (best_align / norm)
        return sc

    first = max(cands, key=score_c1)
    c1 = first[1]
    h1, s1, v1 = first[2], first[3], first[4]

    def score_c2(item):
        k, hx, h, s, v = item
        if hx == c1:
            return -999.0
        hd = hue_dist(h, h1)
        # Prefer refined analogous-to-cool/warm shift (0.08..0.28) over harsh
        # red/green complementary clashes.
        sep_score = 1.0 - abs(hd - 0.17) / 0.22
        sc = sep_score * 0.95 + s * 0.40
        if hd < 0.05:
            sc -= 0.8
        if hd > 0.34:
            sc -= 0.45
        if wall_hues:
            wh = wall_hues[1][0] if len(wall_hues) > 1 else wall_hues[0][0]
            sc += 0.30 * (1.0 - hue_dist(h, wh) * 2.0)
        return sc

    second = max(cands, key=score_c2)
    c2 = second[1]
    if c2 == c1:
        # Synthesize a crisp shifted partner shade from c1
        r, g, b = colorsys.hsv_to_rgb((h1 + 0.14) % 1.0, min(0.9, max(0.35, s1)), min(0.95, max(0.45, v1)))
        c2 = rgb_to_hex(r, g, b)

inactive = palette.get("muted", palette.get("selection", palette.get("dark_foreground", "414868")))

# Write dynamic border cache for hypr/glass.lua
try:
    os.makedirs(os.path.dirname(border_out), exist_ok=True)
    with open(border_out, "w", encoding="utf-8") as f:
        f.write(
            "return {\n"
            f'\tmode = "{mode}",\n'
            f"\tc1 = 0x{c1},\n"
            f"\tc2 = 0x{c2},\n"
            f"\tinactive = 0x{inactive},\n"
            "}\n"
        )
except OSError:
    pass

# Terminal bg opacity: 0.62 on dark themes (slightly lighter than 0.70 widgets), 1.0 on light
print("1.0" if mode == "light" else "0.62")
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

# Kitty (live-reloaded via SIGUSR1; theme sets dynamic_background_opacity yes)
update_file(
    os.path.join(home, ".config/kitty/kitty.conf"),
    lambda t: set_kv_after_include(
        t,
        r'^[ \t]*background_opacity[ \t]+.*$',
        f'background_opacity {opacity}',
        r'^[ \t]*include[ \t]+.*$',
    ),
)

# Alacritty (TOML; avoid duplicate [window] table)
update_file(
    os.path.join(home, ".config/alacritty/alacritty.toml"),
    lambda t: set_ini_key(
        t,
        "window",
        r'^[ \t]*opacity[ \t]*=.*$',
        f'opacity = {opacity}',
    ),
)

# Foot (theme uses [colors-dark])
update_file(
    os.path.join(home, ".config/foot/foot.ini"),
    lambda t: set_ini_key(
        t,
        "colors-dark",
        r'^[ \t]*alpha[ \t]*=.*$',
        f'alpha={opacity}',
    ),
)

# Ghostty
update_file(
    os.path.join(home, ".config/ghostty/config"),
    lambda t: set_kv_after_include(
        t,
        r'^[ \t]*background-opacity[ \t]*=.*$',
        f'background-opacity = {opacity}',
        r'^[ \t]*config-file[ \t]*=.*$',
    ),
)
PY

# Live-reload running Kitty instances
pkill -SIGUSR1 -x kitty >/dev/null 2>&1 || true

# Reload Hyprland so hypr/glass.lua re-evaluates theme opacity, blur & dynamic borders
if command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
fi
