# Omarchy Dots

A modest reliquary of configuration arcana for an Omarchy/Arch-Wayland sanctum: `omarchy` (custom ML4W-style `omacale.bar` shell plugin & helpers), `omacale`, `hypr` (Lua configs & `hyprglass` liquid glass), `kitty`, `fish`, `tmux`, `helix`, `yazi`, `zen`, and `oh-my-posh`, crafted with the usual accumulation of keybinds, bar themes, shell incantations, and other minute adjustments.

<p align="center">
  <img src=".github/assets/desktop-workspace.png" alt="Omarchy desktop with Yazi, Neovim in Kitty, and ML4W Glass Center bar" width="49%">
  <img src=".github/assets/desktop-clean.png" alt="Clean Omarchy desktop with frosted ML4W Glass Center bar and desktop clock" width="49%">
</p>

## ML4W-Style Omacale Top Bar (`omacale.bar`)

[`omarchy/plugins/omacale.bar`](omarchy/plugins/omacale.bar) extends Omacale with a frameless, multi-island **ML4W-inspired top bar** (`Ml4wBarContent.qml`, `Ml4wSurface.qml`, `Ml4wWorkspaces.qml`) built purely in Quickshell/QML. It preserves every native Omacale drawer, hover/click popout, key-nav focus ring, and 3rd-party Omarchy bar plugin while adding live theme presets that automatically recolour to match your active Omarchy theme.

### Theme Gallery

Every theme maps dynamically onto `Colours.qml` (`palette: "omarchy"` or Material seed), so switching Omarchy themes immediately updates the bar across glass, specular, outlined capsule, classic contrast, and minimal strip styles:

<p align="center">
  <img src=".github/assets/bar-themes-showcase.png" alt="Showcase of ML4W bar themes across left-ws, center-ws, and modern layouts" width="100%">
</p>

| Preset ID | Name | Default Layout | Style |
| :--- | :--- | :--- | :--- |
| `ml4w-glass` | **ML4W Glass** | `left-ws` | Floating frosted gradient islands |
| `ml4w-glass-center` | **ML4W Glass Center** | `center-ws` | Frosted glass islands with workspaces centered |
| `ml4w-transparent` | **ML4W Transparent** | `left-ws` | Crystal-clear specular-rim glass islands |
| `ml4w-transparent-center` | **ML4W Transparent Center** | `center-ws` | Clear specular islands with workspaces centered |
| `ml4w-modern` | **ML4W Modern** | `modern` | `2px` accent-outlined capsules + center active window pill |
| `ml4w-modern-colored` | **ML4W Modern Colored** | `modern` | Vibrant theme-filled capsule pills |
| `ml4w-modern-minimal` | **ML4W Modern Minimal** | `modern` | Hollow `2px` outlined transparent capsules |
| `ml4w-modern-black` | **ML4W Modern Black** | `modern` | Deep obsidian capsules with primary highlights |
| `ml4w-modern-white` | **ML4W Modern White** | `modern` | Crisp light capsules with dark ink |
| `ml4w-classic` | **ML4W Classic** | `modern` | High-contrast dark badges & rounded light pill modules |
| `ml4w-minimal` | **ML4W Minimal** | `left-ws` | Full-width translucent top strip |

### Live Theme Switcher Popout

<p align="center">
  <img src=".github/assets/bar-theme-picker.png" alt="Live ML4W Bar Themes popout with swatches, layout selector, and bar toggles" width="88%">
</p>

Clicking the palette icon on the right side of the bar opens the **`barThemes`** popout, offering:
- **Instant theme swatches** with live preview of island, capsule, and workspace accent colours.
- **Layout override selector**: `Auto` (follows preset default), `Left WS` (Apps + Workspaces on left, Clock center), `Center WS` (Apps + Clock on left, Workspaces centered), or `Modern` (Apps + Workspaces on left, Active Window centered, Clock moved right).
- **Quick bar toggles**:
  - `WS: 1 2 3` / `WS: Shapes` (`bar.ml4w.workspaceStyle`)
  - `Frameless` (`bar.ml4w.frameless`)
  - `Sys Stats` (`bar.ml4w.showHardware` — CPU & RAM capsule)
  - Direct shortcut to **Bar settings** (`settings` → `taskbar`).

### Bar Interactions & IPC

| Target / Command | Action |
| :--- | :--- |
| **Apps / Logo badge** | Left-click: Launcher · Right-click: Settings |
| **Clock badge** | Left-click: Dashboard · Right-click: Notifications sidebar |
| **Active window pill** (`modern` / `classic`) | Click: Window info popout (`windowInfo`) |
| **Hardware pill** (`Sys Stats`) | Click: Dashboard performance tab |
| **Theme palette button** | Left-click: `barThemes` popout · Right-click: Next theme · Middle-click: Bar settings |
| **Power button** | Click: Session menu |

Switch themes or open the popout via Quickshell IPC:

```bash
# List all preset IDs
qs -p /usr/share/omarchy/shell ipc call omacale ml4wThemes

# Switch to a specific theme (or omit argument to cycle to next)
qs -p /usr/share/omarchy/shell ipc call omacale ml4wTheme "ml4w-glass-center"
qs -p /usr/share/omarchy/shell ipc call omacale ml4wTheme ""

# Toggle the live theme picker popout
qs -p /usr/share/omarchy/shell ipc call omacale popout "barThemes"
```

Omacale bindings in [`hypr/custom/bindings/omacale.lua`](hypr/custom/bindings/omacale.lua):
- `SUPER + SPACE` — Omacale menu · `SUPER + A` — Launcher · `SUPER + TAB` — Workspace overview
- `SUPER + D` — Dashboard (`SUPER + ALT + D` Media, `SUPER + ALT + P` Performance)
- `SUPER + N` — Notifications sidebar · `SUPER + U` — Quick toggles · `SUPER + CTRL + V` — Clipboard
- `SUPER + SHIFT + I` — Settings · `SUPER + ALT + I` — Active window info · `SUPER + CTRL + 0` — Bar keyboard focus

## What's Inside

| Path | Purpose |
| :--- | :--- |
| [`omarchy/plugins/omacale.bar`](omarchy/plugins/omacale.bar) | Customized Omacale bar shell plugin with ML4W theme presets & switcher popout |
| [`omacale/settings.json`](omacale/settings.json) | Persisted Omacale shell configuration (`ml4w-glass-center`, dashboard, overview, theme palette) |
| [`hypr/`](hypr) | Modular Hyprland Lua config (`custom/` bindings, window rules, floating terminals, `glass.lua` `hyprglass` rules, display mode switcher) |
| [`omarchy/bin/omarchy-hdmi-audio-watch`](omarchy/bin/omarchy-hdmi-audio-watch) | Auto-routes audio to HDMI on monitor plug-in (paired with [`systemd/user/omarchy-hdmi-audio.service`](systemd/user/omarchy-hdmi-audio.service) and [`wireplumber/`](wireplumber/wireplumber.conf.d/hdmi-audio-format.conf) `S16LE` fix) |
| [`omarchy/themes/everforest/colors.toml`](omarchy/themes/everforest/colors.toml) | Everforest palette overrides |
| [`fish/`](fish), [`kitty/`](kitty), [`tmux/`](tmux), [`helix/`](helix), [`yazi/`](yazi), [`omp/`](omp) | Shell, terminal, multiplexer, editor, file manager, and Oh My Posh prompt configs |
| [`zen/`](zen) | Zen Browser custom keybinds (`customKeys.json`), search bangs, `user.js`, UI CSS polish, Omarchy-themed startpage, and [`apply.py`](zen/apply.py) |

## Setup

```bash
git clone https://github.com/ryx9/omarchy-dots.git
cd omarchy-dots
```

```bash
ln -s "$PWD/hypr"       ~/.config/hypr
ln -s "$PWD/helix"      ~/.config/helix
ln -s "$PWD/kitty"      ~/.config/kitty
ln -s "$PWD/fish"       ~/.config/fish
ln -s "$PWD/tmux"       ~/.config/tmux
ln -s "$PWD/yazi"       ~/.config/yazi
ln -s "$PWD/omacale"    ~/.config/omacale
ln -s "$PWD/omarchy/plugins/omacale.bar" ~/.config/omarchy/plugins/omacale.bar
python3 "$PWD/zen/apply.py"
```

> Personal configs, not a distribution. Bring your own backups and sufficient willingness to debug your own sorcery.
