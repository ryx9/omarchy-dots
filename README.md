# Omarchy Dots

A complete reliquary of configuration arcana for an Omarchy / Arch-Wayland workstation: custom Quickshell ML4W-style 3D sculpted glass top bar (`omacale.bar`) with 6 theme-synced desktop widgets (including live **Larper Todos**), modular Hyprland Lua configs with calibrated Apple Liquid Glass (`hyprglass`), theme-synced `Omarchy-Sculpt` vector cursor (`hypr-dynamic-cursors`), minimal `hyprlock`, resilient smart poweroff/single-splash shutdown helpers, Kitty + Fish + Oh My Posh + Tmux, Helix + Yazi, a fully customized Zen Browser setup, and WirePlumber/systemd audio helpers.

<p align="center">
  <img src=".github/assets/desktop-periphery-todos.png" alt="Periphery desktop with 3D sculpted glass top bar and 6 frosted widgets including live Larper Todos" width="100%">
</p>
<p align="center">
  <img src=".github/assets/desktop-clean.png" alt="Everforest desktop with unified Glass bar and frosted corner widgets" width="49%">
  <img src=".github/assets/desktop-glass-apps.png" alt="Lavender theme with full-width Kitty, calibrated frosted glass, and rotating border" width="49%">
</p>
<p align="center">
  <img src=".github/assets/desktop-tokyo-night.png" alt="Tokyo Night with full-width Kitty, frosted glass, and animated blue-coral border" width="49%">
  <img src=".github/assets/desktop-light.png" alt="Catppuccin Latte light theme with opaque 1.0 windows and always-dark sculpted bar" width="49%">
</p>

---

## Stack at a Glance

| Module | Path | Role & Highlights |
| :--- | :--- | :--- |
| **Shell & Top Bar** | [`omarchy/plugins/omacale.bar`](omarchy/plugins/omacale.bar), [`omacale/`](omacale) | Always-dark 3D sculpted Quickshell ML4W top bar (hue-harmonized on light themes too), 6 zero-wiggle draggable/resizable corner widgets (incl. live **Larper Todos**), per-theme dark glass / `1.0` light |
| **Window Manager** | [`hypr/`](hypr) | Modular Hyprland Lua config, `hyprglass` Apple Liquid Glass (per-theme dark calibration; opaque on light), fast rotating two-shade `borderangle` gradient, `Omarchy-Sculpt` 32px cursor + `hypr-dynamic-cursors`, minimal `hyprlock`, scrolling ws 3 |
| **Lock Screen** | [`hypr/hyprlock.conf`](hypr/hyprlock.conf), [`omarchy/plugins/rixx.hyprlock`](omarchy/plugins/rixx.hyprlock) | Minimal, card-free `hyprlock` with oversized `176pt` `Adwaita Sans` clock, frosted dual-accent pill, and wallpaper-contrast-aware live theme sync |
| **Terminal** | [`kitty/`](kitty) | `CaskaydiaMono Nerd Font` (`12pt`), uniform theme-synced `0.68` dark / `1.0` light opacity, slanted powerline tabs, CSI-u `Shift/Alt+Enter` forwarding |
| **Shell & Prompt** | [`fish/`](fish), [`omp/`](omp) | Fish functions (`ff`, `op`, `clip`, `gnew`), session-safe `poweroff`/`reboot`, `zoxide`, `thefuck`, Dracula Oh My Posh |
| **Multiplexer** | [`tmux/`](tmux) | `C-Space` prefix, vi copy mode, `Alt+Enter`/`Alt+1..9` bindings, OSC 52, `tpm` + `resurrect` + `continuum` |
| **Editor** | [`helix/`](helix) | Relative line numbers, `C-s`/`C-q` ergonomic binds, inline Yazi (`C-e`) & Lazygit (`C-g`), Python/TS/C++/Rust/JSON LSPs |
| **File Manager** | [`yazi/`](yazi) | `[1, 2, 3]` pane layout, MIME openers, Wayland URI copy (`y`), custom `shell.yazi` Fish drop (`;` / `:`) |
| **Browser** | [`zen/`](zen) | One-command `apply.py` patching `user.js`, 30 keybinds, 22 search bangs, opaque `zen-polish.css`, Omarchy startpage |
| **Audio, Power & Theme** | [`systemd/`](systemd), [`wireplumber/`](wireplumber), [`omarchy/`](omarchy) | Smart hibernate/poweroff + single-splash shutdown installer, `omarchy-larper-todos`, HDMI/BT audio watchers, `S16LE` HDMI ALSA fix, [`90-theme-opacity.sh`](omarchy/hooks/theme-set.d/90-theme-opacity.sh) + [`95-omarchy-cursor.sh`](omarchy/hooks/theme-set.d/95-omarchy-cursor.sh) theme hooks |

---

## 1. Omacale Shell, Glass Top Bar & Desktop Widgets (`omacale.bar` & `omacale/`)

[`omarchy/plugins/omacale.bar`](omarchy/plugins/omacale.bar) extends Omacale with a frameless, multi-island **ML4W-inspired 3D sculpted top bar** (`Ml4wBarContent.qml`, `Ml4wSurface.qml`, `Ml4wWorkspaces.qml`) and 6 live-themed desktop widgets written purely in Quickshell/QML while keeping every native Omacale drawer, popout, focus cursor, and 3rd-party Omarchy bar plugin intact. State and preferences live in [`omacale/settings.json`](omacale/settings.json).

### Glass Bar Layouts (3 Unified Presets)

All bar presets render an **always-dark, hue-harmonized 3D sculpted surface** (on light themes the bar automatically shifts to a deep matching tone derived from the active palette instead of turning washed out) reading `~/.local/state/omarchy/current/theme-glass.json` via `Colours.qml` and `BarThemes.js`, so you only choose layout placement:

| Preset ID | Name | Layout | Visual Style |
| :--- | :--- | :--- | :--- |
| `ml4w-glass` | **Glass Left** | `left-ws` | Frosted glass islands · workspaces left |
| `ml4w-glass-center` | **Glass Center** *(default)* | `center-ws` | Frosted glass islands · workspaces centered |
| `ml4w-glass-right` | **Glass Right** | `right-ws` | Frosted glass islands · workspaces right |

### Live Layout Switcher Popout & Bar Controls

Clicking the palette button on the right side of the bar opens the **`barThemes`** popout:
- **Layout selector**: `Auto` (follows preset default), `Left WS`, `Center WS`, or `Right WS`.
- **Quick toggles**: `WS: 1 2 3` / `WS: Shapes` (`workspaceStyle`), `Frameless`, `Sys Stats` (live CPU/RAM capsule), and **Bar settings**.

| Bar Target | Left Click | Right / Middle Click |
| :--- | :--- | :--- |
| **Apps / Logo badge** | Launcher | Right: Settings |
| **Clock badge** | Dashboard | Right: Notifications sidebar |
| **Active window pill** | Window info (`windowInfo`) | — |
| **Hardware pill** (`Sys Stats`) | Dashboard (`performance` tab) | — |
| **Layout button** | Toggle `barThemes` popout | Right: Cycle next layout · Middle: Bar settings |
| **Power button** | Session menu | — |

```bash
# List presets, switch layout preset (or pass "" to cycle), or open the switcher
qs -p /usr/share/omarchy/shell ipc call omacale ml4wThemes
qs -p /usr/share/omarchy/shell ipc call omacale ml4wTheme "ml4w-glass-center"
qs -p /usr/share/omarchy/shell ipc call omacale popout "barThemes"
```

### Desktop Widgets ([`Background.qml`](omarchy/plugins/omacale.bar/modules/background/Background.qml), [`DesktopWidgets.qml`](omarchy/plugins/omacale.bar/modules/background/DesktopWidgets.qml))

Six cohesive corner cards rendered on Hyprland's bottom layer with HyprGlass contour blur (`omacale-widgets`):
- **Weather** (current temp, condition, feels-like, humidity, sunset, 3-day outlook; click to refresh)
- **System Vitals** (CPU/MEM/BAT or disk rings, uptime, network speed/SSID)
- **Larper Todos** (live active task count, overdue badge, today/done summary, up to 5 tasks with one-click completion synced via [`omarchy-larper-todos`](omarchy/bin/omarchy-larper-todos) to SQLite + markdown + Todoist queue, and quick jump to workspace 4; click to refresh)
- **Screen Time** (today's total, 7-day sparkline, top-3 segmented app breakdown; click to reload)
- **Music** (always-on MPRIS card with cover art, seek bar, and prev/play/next transport controls)
- **Calendar & Clock** (live time, date, interactive month switcher; click card to jump back to current month)

**Interaction & Persistence:**
- Rendered on a **fixed fullscreen canvas** with a disjoint `Region` input mask for zero-wiggle 1:1 dragging and resizing (`0.60×`–`1.55×`, bottom-right hover grip). Hold **`Shift`** while dragging to bypass smart alignment snap guides.
- Clean short clicks (`< 4px`) trigger refresh/reset via `handleTap()` so full-card handlers never block dragging.
- **Right-click menu** on any widget: **Back to default**, **Reset all widgets**, quick size picks (`0.85×` / `1.0×` / `1.15×`), and **Hide widget** (double-clicking the resize grip also resets that widget). Custom positions/scales persist in `~/.config/omacale/widget-layout.json`.

---

## 2. Hyprland (`hypr/`)

[`hypr/hyprland.lua`](hypr/hyprland.lua) boots Omarchy defaults and layers modular Lua overrides:

- **Appearance, Liquid Glass, Cursor & Rotating Borders ([`custom/looknfeel.lua`](hypr/custom/looknfeel.lua), [`custom/animations.lua`](hypr/custom/animations.lua), [`glass.lua`](hypr/glass.lua), [`dynamic-cursors.lua`](hypr/dynamic-cursors.lua))**:
  - Theme-synced **`Omarchy-Sculpt` (`32px`)** vector cursor rebuilt automatically on theme change by [`95-omarchy-cursor.sh`](omarchy/hooks/theme-set.d/95-omarchy-cursor.sh) / [`omarchy-build-cursor`](omarchy/bin/omarchy-build-cursor), paired with `hypr-dynamic-cursors` tilt & early shake-to-find physics.
  - `gaps_in = 5`, `gaps_out = 20`, `border_size = 2`, `rounding = 8`, inactive window dim `0.15`.
  - [`looknfeel.lua`](hypr/looknfeel.lua) loads [`omacale.lua`](omarchy/plugins/omacale.bar/omacale.lua) and delegates personal overrides and animations to `hypr/custom/`; `hyprglass.so` and `dynamic-cursors.so` load on startup (`autostart.lua`).
  - [`glass.lua`](hypr/glass.lua) reads `~/.local/state/omarchy/current/border-colors.lua` (generated by [`90-theme-opacity.sh`](omarchy/hooks/theme-set.d/90-theme-opacity.sh)) and applies:
    - **Contour Liquid Glass** on `omacale` and `omacale-widgets` layers (dark themes only; disabled on light themes so light windows and cards stay solid `1.0`).
    - **Visibly rotating two-shade active borders** (`borderangle`, `speed = 16`, linear continuous loop) using full-alpha (`ff`) theme color pairs anchored on accent + wallpaper hues.
    - **Per-theme calibrated dark glass** across bar, widgets, terminals & themed apps (deepened tint RGB and luminance/wallpaper-glare compensation to eliminate milkiness while keeping light themes `1.0` opaque). Browsers (`zen`, `firefox`, `chromium`, `chrome-*` PWAs) always stay opaque (`1.0`).
  - **Animations ([`custom/animations.lua`](hypr/custom/animations.lua))**: Liquid-glass choreographed spring curves (`fluentSpring`, `silkOvershoot`, `velvetExpo`, `borderSweep`) with parallax `slidefade` workspaces and vertical glass-shade scratchpad.
- **Minimal Hyprlock ([`hypr/hyprlock.conf`](hypr/hyprlock.conf), [`omarchy/plugins/rixx.hyprlock`](omarchy/plugins/rixx.hyprlock))**:
  - Replaces the stock Omarchy shell lock with a card-free, minimal `hyprlock` layout: compact date above a **`176pt` `Adwaita Sans` hero clock** and a sleek `400×66` frosted-glass pill with dual-accent gradient outline and zero placeholder text.
  - Wallpaper-luminance-aware colors (`$hl_clock`, `$hl_date`, `$hl_shadow`, `$hl_bg_brightness`) are regenerated on every theme change into `~/.local/state/omarchy/current/hyprlock-colors.conf`.
- **Workspace Layouts & Window Rules ([`custom/layouts.lua`](hypr/custom/layouts.lua), [`custom/windowrules.lua`](hypr/custom/windowrules.lua), [`custom/floating-terminals.lua`](hypr/custom/floating-terminals.lua))**:
  - Dwindle everywhere (`force_split = 2`, full-width single window), **except Workspace 3**, which runs **scrolling layout** (`column_width = 0.50`, ideal for side-by-side Yazi/editor panes).
  - Designated workspaces: `1` → T3 Code, `2` → Zen Browser (silent), `4` → Larper (silent), scratchpad → YouTube Music (silent).
  - Floating layer rules (`monitor_w * 0.85 × monitor_h * 0.88`, no `hyprbars`) for custom floating terminals, Yazi, `nmtui`, `display-modes` (`500×300`), `kotodama-picker` (`900×560`), and GUI viewers launched from Yazi (`papers`, `onlyoffice-desktopeditors`, `haruna`, `mpv`, `omaview`).
- **Monitors, Input & Helpers ([`monitors.lua`](hypr/monitors.lua), [`input.lua`](hypr/input.lua), [`display-modes`](hypr/display-modes), [`autostart.lua`](hypr/autostart.lua))**:
  - `scale = 1.6`, `GDK_SCALE = 1.5`; `us,pk` keyboard toggle via `Alt + Shift`; 3-finger horizontal touchpad workspace swipe.
  - `display-modes` script menu switches between **Extend**, **Duplicate (mirror)**, and **HDMI only**.
  - Staggered startup (`autostart.lua`): loads cursor, `hyprglass.so`, `dynamic-cursors.so`, and cliphist immediately, then stages T3 Code (`0.4s`), Zen (`2.5s`), Larper (`4.5s`, `nice 5`), and YouTube Music (`6.5s`, `nice 5`) using quoted `pgrep -x` checks to avoid CPU/NVMe contention.

<details>
<summary><strong>Hyprland Custom Keybindings</strong> (<code>hypr/custom/bindings/*.lua</code>)</summary>

| Bind | Action | Source |
| :--- | :--- | :--- |
| `SUPER + SPACE` / `SUPER + A` | Omacale menu / Launcher | [`omacale.lua`](hypr/custom/bindings/omacale.lua) |
| `SUPER + TAB` / `SUPER + CTRL + 0` | Workspace overview / Bar focus cursor | [`omacale.lua`](hypr/custom/bindings/omacale.lua) |
| `SUPER + D` (`ALT+D` / `ALT+P`) | Dashboard (Media / Performance tabs) | [`omacale.lua`](hypr/custom/bindings/omacale.lua) |
| `SUPER + N` / `SUPER + U` / `SUPER + CTRL + V` | Notifications sidebar / Quick toggles / Clipboard | [`omacale.lua`](hypr/custom/bindings/omacale.lua) |
| `SUPER + SHIFT + I` / `SUPER + ALT + I` | Omacale settings / Active window info | [`omacale.lua`](hypr/custom/bindings/omacale.lua) |
| `SUPER + SHIFT + ESCAPE` | Session power menu | [`omacale.lua`](hypr/custom/bindings/omacale.lua) |
| `SUPER + SHIFT + RETURN` | Floating Kitty terminal (`85%×88%`) | [`applications.lua`](hypr/custom/bindings/applications.lua) |
| `SUPER + SHIFT + F` / `SUPER + SHIFT + E` | Yazi (floating terminal / tiled) | [`applications.lua`](hypr/custom/bindings/applications.lua) |
| `SUPER + W` / `SUPER + F7` (`SUPER + P`) | `nmtui` floating TUI / Display mode switcher | [`applications.lua`](hypr/custom/bindings/applications.lua) |
| `SUPER + ALT + 1..0` | Silently move active window to workspace `1–10` | [`workspaces.lua`](hypr/custom/bindings/workspaces.lua) |
| `SUPER + PERIOD` / `SUPER + CTRL + X` / Hold `F9` | Emoji picker / Omarchy dictation toggle & PTT | [`personal.lua`](hypr/custom/bindings/personal.lua) |
| `SUPER + H` / `SHIFT + PRINT` / `SUPER + R` / `SUPER + SHIFT + K` | Kotodama dictation, T3 screenshot capture, session recording & project bridge | [`kotodama.lua`](hypr/custom/bindings/kotodama.lua) |

</details>

---

## 3. Terminal Stack (`kitty/`, `fish/`, `omp/`, `tmux/`)

### Kitty ([`kitty/kitty.conf`](kitty/kitty.conf))
- **Typography & Glass**: `CaskaydiaMono Nerd Font` at `12pt`, `background_opacity` synced by [`90-theme-opacity.sh`](omarchy/hooks/theme-set.d/90-theme-opacity.sh) (`0.68` on dark themes, `1.0` on light themes), `window_padding_width 10`, zero OS titlebars, live theme colour include from `~/.local/state/omarchy/current/theme/kitty.conf`.
- **UX & Key Forwarding**: `copy_on_select clipboard`, beam cursor (`0.35s` blink), slanted powerline bottom tab bar, `listen_on unix:${XDG_RUNTIME_DIR}/omarchy-kitty-{kitty_pid}` socket, and explicit CSI-u escape sequences for `Shift+Enter` (`\e[13;2u`) and `Alt+Shift+Enter` (`\e[13;4u`) so `tmux` and TUIs distinguish modified Enter keys cleanly.

### Fish & Oh My Posh ([`fish/`](fish), [`omp/dracula.omp.json`](omp/dracula.omp.json))
- **Prompt & Tooling**: `oh-my-posh` using [`omp/dracula.omp.json`](omp/dracula.omp.json) (user, folder, git branch/status, Python venv, execution time), `zoxide` (`cd` aliased to `z`), `thefuck`, and `fisher`.
- **Custom Functions**:
  - [`ff`](fish/functions/ff.fish) — `fd` + `ripgrep` + `fzf` + `bat` Swiss-army navigator (`ff` / `ff file`, `ff git`, `ff grep`, `ff dir`, `ff count`), opening chosen file/line directly in `nvim`.
  - [`op`](fish/functions/op.fish) — Smart opener routing PDFs → `okular`, Office docs → `onlyoffice-desktopeditors`, videos → `mpv`, images → `feh`, text → `nvim`, archives → interactive extraction (`zip`/`7z`/`tar`/`rar`).
  - [`clip`](fish/functions/clip.fish) — Safe Wayland `wl-copy` helper with non-empty guard and stdout echo.
  - Inline utilities in [`config.fish`](fish/config.fish): `mkcd`, `zit` (clean project zip excluding `.git`/`.venv`/`node_modules`), `brightness <0-100>`, `pubip`, `bt`, Tailscale VPS git helpers (`gnew`, `gclone`, `gpush`, `ginit` against host `shoom`), plus session-saving `poweroff` / `reboot` wrappers (defaulting to hibernation/session save, with `-c` / `--clean` for a fresh slate).
  - Concise aliases for `git` (`g`, `gs`, `gaa`, `gcm`, `gl`, `gp`, `gpf`), `uv` (`uvr`, `uvm`, `usync`, `pytest`), `pacman` (`pi`, `pu`, `pr`, `ps`), `docker` (`dpa`, `dcu`, `dcd`), `helix` (`h`, `hx`), `yazi` (`y`), and `lazygit` (`lg`).

### Tmux ([`tmux/tmux.conf`](tmux/tmux.conf))
- **Prefix & Navigation**: `C-Space` primary prefix (with `C-b` fallback), `bind q` config reload, vi copy mode (`v`/`y`) with **OSC 52** clipboard forwarding.
- **Root (no-prefix) splits & movement**: `Alt+Enter` / `Alt+Shift+Enter` horizontal/vertical splits preserving CWD, `Alt+Esc` kill pane, `Ctrl+Alt+Arrows` select/Shift-resize panes, `Alt+1..9` & `Alt+Left/Right` switch/swap windows, `Alt+Up/Down` cycle sessions.
- **Persistence**: Managed by `tpm` with `tmux-resurrect` (`@resurrect-strategy-nvim 'session'`) and `tmux-continuum` (auto-restore on start, 5-minute save interval).

---

## 4. Editor & File Manager (`helix/`, `yazi/`)

### Helix ([`helix/config.toml`](helix/config.toml), [`helix/languages.toml`](helix/languages.toml))
- **Editing UX**: `base16_default` theme, relative line numbers, `120` column ruler, persistent bufferline, soft-wrap with `↪` indicator, and custom statusline (`diagnostics`, `selections`, `register`, `file-encoding`).
- **Ergonomic Keymap**: `Ctrl+S` save, `Ctrl+Q` / `Alt+Q` quit, `Ctrl+C` comment toggle, `Alt+Up/Down` move lines, `Alt+Left/Right` & `H/L` cycle buffers, `Ctrl+V` / `Alt+Y` system clipboard, `Tab` / `Shift+Tab` jump functions, **`Ctrl+E`** inline Yazi file picker, and **`Ctrl+G`** inline Lazygit.
- **LSP & Formatting (`languages.toml`)**:
  - **Python**: `pyright` + `ruff` + `black` (`--line-length=88`)
  - **JS / TS**: `typescript-language-server` + `eslint`
  - **C / C++**: `clangd` (`--clang-tidy`, `iwyu`)
  - **Rust**: `rust-analyzer` (`clippy` on save, all features)
  - **JSON**: `vscode-json-language-server`

### Yazi ([`yazi/`](yazi))
- **View & Navigation**: `[1, 2, 3]` column ratio (parent / current / preview), natural directory-first sorting with size linemode, quick jumps (`gh`, `g/`, `gt`), `.` hidden toggle, `1–5` tab jump, `,s`/`,n`/`,m`/`,e`/`,r` sort chords.
- **Openers & Plugins**: Routes PDFs (`papers`), Office suites (`onlyoffice-desktopeditors`), video (`haruna` / `mpv`), images (`mpv`), code/configs (`nvim`), and archives (`7z`). `y` copies selected paths to Wayland as `text/uri-list` alongside internal yank; `;` / `:` / `Ctrl+S` invoke the bundled [`shell.yazi`](yazi/plugins/shell.yazi/init.lua) plugin to drop cleanly into `fish`.

---

## 5. Zen Browser (`zen/`)

[`zen/apply.py`](zen/apply.py) configures any existing Zen profile idempotently using Python stdlib + system `liblz4.so.1` via `ctypes` (zero `pip` dependencies) to read/write Mozilla `mozLz40` search files:

- **[`user.js`](zen/user.js)**: Enforces opaque UI (`acrylic-* = false`, `linux.transparency = false`), aligns `zen.theme.border-radius` (`8px`) with Hyprland, enables `userChrome`/`userContent`, preserves sessions (`browser.startup.page = 3`), prompts for downloads (`~/junk` default), and allows the local unpacked startpage extension.
- **[`chrome/zen-polish.css`](zen/chrome/zen-polish.css) & `userContent.css`**: Strips residual glass/transparency and polishes sidebar/URL bar contrast.
- **[`customKeys.json`](zen/customKeys.json)**: 30 custom keyboard shortcuts.
- **[`search-bangs.json`](zen/search-bangs.json)**: Built-in engine aliases (`!g`, `!ddg`, `!w`, `!p`, `!b`) plus 22 custom bangs (`!yt`, `!ytm`, `!gh`, `!ghcode`, `!r`, `!aw`, `!aur`, `!arch`, `!so`, `!mdn`, `!npm`, `!pypi`, `!crates`, `!maps`, `!gi`, `!tr`, `!scholar`, `!amz`, `!x`, `!gpt`, `!claude`, `!imdb`).
- **[`startpage/`](zen/startpage)**: Custom Omarchy-themed New Tab startpage (`omarchy-startpage@zen.local`) with live clock, weather, theme tokens (`theme.css`), and local bundled fonts (Instrument Serif, Plus Jakarta Sans, Rubik).

---

## 6. System Services, Theme Sync, Power & Audio (`omarchy/`, `systemd/`, `wireplumber/`)

- **Per-Theme Glass, Border & Lock Sync Hook ([`omarchy/hooks/theme-set.d/90-theme-opacity.sh`](omarchy/hooks/theme-set.d/90-theme-opacity.sh))**: Runs on every `omarchy theme set` to perceptually calibrate dark-theme glass opacity, deepened tint RGB, frost, brightness, and `adaptive_dim` per theme + active wallpaper glare (keeping all light themes `1.0` opaque), pick a distinct two-shade border gradient (`border-colors.lua` + `theme-glass.json`), export wallpaper-contrast-aware colors to `hyprlock-colors.conf`, update `kitty`/`alacritty`/`foot`/`ghostty` opacity (`SIGUSR1` to kitty), and reload Hyprland.
- **Cursor Theme Sync Hook ([`omarchy/hooks/theme-set.d/95-omarchy-cursor.sh`](omarchy/hooks/theme-set.d/95-omarchy-cursor.sh))**: Invokes [`omarchy-build-cursor`](omarchy/bin/omarchy-build-cursor) to rebuild the `32px` vibrant `Omarchy-Sculpt` vector cursor palette to match the active theme.
- **Resilient Poweroff & Single-Splash Shutdown**:
  - [`omarchy-smart-poweroff`](omarchy/bin/omarchy-smart-poweroff) (wired across [`Launcher.qml`](omarchy/plugins/omacale.bar/modules/launcher/Launcher.qml), [`Session.qml`](omarchy/plugins/omacale.bar/modules/session/Session.qml), and [`omarchy-menu.jsonc`](omarchy/extensions/omarchy-menu.jsonc)): snapshots session as a safety net, boosts power profile during hibernation compression, clears the snapshot on clean resume, and supports `cold` / `clean` / `reboot` / `reboot-clean` / `firmware`.
  - [`omarchy-no-double-shutdown-splash`](omarchy/bin/omarchy-no-double-shutdown-splash): installs update-safe systemd drop-ins (`99-no-double-splash.conf`) disabling the redundant Plymouth shutdown/reboot VT63 handoff so `ShutdownCover.qml` renders one smooth fade straight to poweroff/reboot (`--revert` restores stock behavior).
- **Larper Todos Bridge ([`omarchy-larper-todos`](omarchy/bin/omarchy-larper-todos))**: Read-only SQLite/WAL query helper (`mode=ro`) feeding the desktop Todos widget, plus `--complete <id>` delegating to Larper's `tasks_service.update_task` (updating SQLite, markdown notes, and Todoist sync status).
- **Automatic HDMI & Bluetooth Audio Switching**: [`omarchy-hdmi-audio-watch`](omarchy/bin/omarchy-hdmi-audio-watch) ([`omarchy-hdmi-audio.service`](systemd/user/omarchy-hdmi-audio.service)) and [`omarchy-bluetooth-audio-watch`](omarchy/bin/omarchy-bluetooth-audio-watch) route default PipeWire sinks automatically.
- **HDMI Silent Output Fix**: [`wireplumber/wireplumber.conf.d/hdmi-audio-format.conf`](wireplumber/wireplumber.conf.d/hdmi-audio-format.conf) forces `audio.format = "S16LE"` on `alsa_output.*.hdmi-*` sinks to prevent silent `S32_LE` playback on 16/20-bit HDMI monitors/TVs.
- **Theme Override**: [`omarchy/themes/everforest/colors.toml`](omarchy/themes/everforest/colors.toml) provides custom Everforest colour tokens.
- **Arch Linux Migration & Pure-TTY Setup**: See [`docs/arch-migration.md`](docs/arch-migration.md) for the full `[omarchy]` → upstream Arch Linux setup (`core/linux`, `snap-pac` + Limine 3-snapshot hooks, masked Plymouth/Omarchy splash, dual-mode [`hypr/bin/hypr`](hypr/bin/hypr) `uwsm` / `omarchy` TTY launcher, and `hyprglass` / `dynamic-cursors` rebuild instructions).
- **One-Way Google Drive Sync & Yazi Offload**: [`rclone-google-drive-sync.service`](systemd/user/rclone-google-drive-sync.service) + [`yazi/plugins/gdrive.yazi`](yazi/plugins/gdrive.yazi/main.lua) (`g D` upload & free local space, `g d` browse/restore from Drive, `g s` sync now).

---

## Setup

```bash
git clone https://github.com/ryx9/omarchy-dots.git
cd omarchy-dots
```

Link the modules you want (back up existing directories first):

```bash
ln -s "$PWD/hypr"                               ~/.config/hypr
ln -s "$PWD/hypr/bin/hypr"                      ~/.local/bin/hypr
ln -s "$PWD/helix"                              ~/.config/helix
ln -s "$PWD/kitty"                              ~/.config/kitty
ln -s "$PWD/fish"                               ~/.config/fish
ln -s "$PWD/tmux"                               ~/.config/tmux
ln -s "$PWD/yazi"                               ~/.config/yazi
ln -s "$PWD/omp"                                ~/.config/omp
ln -s "$PWD/omacale"                            ~/.config/omacale
ln -s "$PWD/omarchy/plugins/omacale.bar"        ~/.config/omarchy/plugins/omacale.bar
ln -s "$PWD/omarchy/plugins/rixx.hyprlock"      ~/.config/omarchy/plugins/rixx.hyprlock
ln -s "$PWD/omarchy/hooks/theme-set.d/90-theme-opacity.sh" ~/.config/omarchy/hooks/theme-set.d/90-theme-opacity.sh
ln -s "$PWD/omarchy/hooks/theme-set.d/95-omarchy-cursor.sh" ~/.config/omarchy/hooks/theme-set.d/95-omarchy-cursor.sh
ln -s "$PWD/omarchy/bin/omarchy-hdmi-audio-watch" ~/.config/omarchy/bin/omarchy-hdmi-audio-watch
ln -s "$PWD/omarchy/bin/omarchy-larper-todos" ~/.local/bin/omarchy-larper-todos
ln -s "$PWD/omarchy/bin/omarchy-smart-poweroff" ~/.local/bin/omarchy-smart-poweroff
ln -s "$PWD/omarchy/bin/omarchy-no-double-shutdown-splash" ~/.local/bin/omarchy-no-double-shutdown-splash
ln -s "$PWD/systemd/user/omarchy-hdmi-audio.service" ~/.config/systemd/user/omarchy-hdmi-audio.service
ln -s "$PWD/wireplumber/wireplumber.conf.d/hdmi-audio-format.conf" ~/.config/wireplumber/wireplumber.conf.d/hdmi-audio-format.conf

# Enable HDMI audio watcher & apply Zen Browser profile patches
systemctl --user enable --now omarchy-hdmi-audio.service
python3 "$PWD/zen/apply.py"
```

> Personal configs, not a distribution. Bring your own backups and sufficient willingness to debug your own sorcery.
