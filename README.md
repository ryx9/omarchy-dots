# Omarchy Dots

A complete reliquary of configuration arcana for an Omarchy / Arch-Wayland workstation: custom Quickshell ML4W-style top bar (`omacale.bar`), modular Hyprland Lua configs with Apple Liquid Glass (`hyprglass`), Kitty + Fish + Oh My Posh + Tmux, Helix + Yazi, a fully customized Zen Browser setup, and WirePlumber/systemd HDMI audio helpers.

<p align="center">
  <img src=".github/assets/desktop-workspace.png" alt="Omarchy desktop with Yazi, Neovim in Kitty, and ML4W Glass Center bar" width="49%">
  <img src=".github/assets/terminal-stack.png" alt="Floating Kitty running Tmux, Helix, and Fish with Oh My Posh over Hyprglass" width="49%">
</p>
<p align="center">
  <img src=".github/assets/desktop-clean.png" alt="Dark theme desktop with balanced corner widgets, calendar & clock card, and 0.7 frosted glass opacity" width="49%">
  <img src=".github/assets/desktop-light.png" alt="Light theme desktop with opaque 1.0 bar and corner widgets (Catppuccin Latte)" width="49%">
</p>

---

## Stack at a Glance

| Module | Path | Role & Highlights |
| :--- | :--- | :--- |
| **Shell & Top Bar** | [`omarchy/plugins/omacale.bar`](omarchy/plugins/omacale.bar), [`omacale/`](omacale) | Custom ML4W-style Quickshell top bar with 11 live-recolouring presets, corner widgets (weather, vitals, music, screen time, calendar & clock), auto `0.7` dark / `1.0` light opacity |
| **Window Manager** | [`hypr/`](hypr) | Modular Hyprland Lua config, `hyprglass` Apple Liquid Glass preset (contour widgets on dark themes, disabled on light), slingshot animations, scrolling ws 3, display switcher |
| **Terminal** | [`kitty/`](kitty) | `CaskaydiaMono Nerd Font`, theme-synced `0.7` dark / `1.0` light opacity, slanted powerline tabs, CSI-u `Shift/Alt+Enter` forwarding |
| **Shell & Prompt** | [`fish/`](fish), [`omp/`](omp) | Fish functions (`ff`, `op`, `clip`, `gnew`), session-safe `poweroff`/`reboot`, `zoxide`, `thefuck`, Dracula Oh My Posh |
| **Multiplexer** | [`tmux/`](tmux) | `C-Space` prefix, vi copy mode, `Alt+Enter`/`Alt+1..9` bindings, OSC 52, `tpm` + `resurrect` + `continuum` |
| **Editor** | [`helix/`](helix) | Relative line numbers, `C-s`/`C-q` ergonomic binds, inline Yazi (`C-e`) & Lazygit (`C-g`), Python/TS/C++/Rust/JSON LSPs |
| **File Manager** | [`yazi/`](yazi) | `[1, 2, 3]` pane layout, MIME openers, Wayland URI copy (`y`), custom `shell.yazi` Fish drop (`;` / `:`) |
| **Browser** | [`zen/`](zen) | One-command `apply.py` patching `user.js`, 30 keybinds, 22 search bangs, opaque `zen-polish.css`, Omarchy startpage |
| **Audio & Theme** | [`systemd/`](systemd), [`wireplumber/`](wireplumber), [`omarchy/`](omarchy) | Auto HDMI audio sink watcher + `S16LE` HDMI ALSA fix + Everforest palette overrides |

---

## 1. Omacale Shell & ML4W Top Bar (`omacale.bar` & `omacale/`)

[`omarchy/plugins/omacale.bar`](omarchy/plugins/omacale.bar) extends Omacale with a frameless, multi-island **ML4W-inspired top bar** (`Ml4wBarContent.qml`, `Ml4wSurface.qml`, `Ml4wWorkspaces.qml`) written purely in Quickshell/QML while keeping every native Omacale drawer, popout, focus cursor, and 3rd-party Omarchy bar plugin intact. State and preferences live in [`omacale/settings.json`](omacale/settings.json).

### Bar Themes (11 Live Presets)

Every preset maps onto `Colours.qml` (`palette: "omarchy"` in [`omacale/settings.json`](omacale/settings.json)), so switching Omarchy themes dynamically recolours frosted islands, specular rims, capsules, and active workspaces:

<p align="center">
  <img src=".github/assets/bar-themes-showcase.png" alt="Showcase of ML4W bar themes across left-ws, center-ws, and modern layouts" width="100%">
</p>

| Preset ID | Name | Default Layout | Visual Style |
| :--- | :--- | :--- | :--- |
| `ml4w-glass` | **ML4W Glass** | `left-ws` | Floating frosted gradient islands |
| `ml4w-glass-center` | **ML4W Glass Center** | `center-ws` | Frosted glass islands with centered workspaces |
| `ml4w-transparent` | **ML4W Transparent** | `left-ws` | Crystal-clear specular-rim glass islands |
| `ml4w-transparent-center` | **ML4W Transparent Center** | `center-ws` | Clear specular islands with centered workspaces |
| `ml4w-modern` | **ML4W Modern** | `modern` | `2px` accent-outlined capsules + active window pill |
| `ml4w-modern-colored` | **ML4W Modern Colored** | `modern` | Vibrant theme-filled capsule pills |
| `ml4w-modern-minimal` | **ML4W Modern Minimal** | `modern` | Hollow `2px` outlined transparent capsules |
| `ml4w-modern-black` | **ML4W Modern Black** | `modern` | Deep obsidian capsules with primary highlights |
| `ml4w-modern-white` | **ML4W Modern White** | `modern` | Crisp light capsules with dark ink |
| `ml4w-classic` | **ML4W Classic** | `modern` | High-contrast dark badges & rounded light pill modules |
| `ml4w-minimal` | **ML4W Minimal** | `left-ws` | Full-width translucent top strip |

### Live Theme Switcher Popout & Bar Controls

<p align="center">
  <img src=".github/assets/bar-theme-picker.png" alt="Live ML4W Bar Themes popout with swatches, layout selector, and bar toggles" width="88%">
</p>

Clicking the palette button on the right side of the bar opens the **`barThemes`** popout:
- **Live swatches**: instant preview of island/capsule fills and workspace highlight colours.
- **Layout override**: `Auto` (follows preset default), `Left WS` (Apps + Workspaces left, Clock center), `Center WS` (Apps + Clock left, Workspaces center), or `Modern` (Apps + Workspaces left, Active Window center, Clock right).
- **Quick toggles**: `WS: 1 2 3` / `WS: Shapes` (`workspaceStyle`), `Frameless`, `Sys Stats` (live CPU/RAM capsule), and **Bar settings**.

| Bar Target | Left Click | Right / Middle Click |
| :--- | :--- | :--- |
| **Apps / Logo badge** | Launcher | Right: Settings |
| **Clock badge** | Dashboard | Right: Notifications sidebar |
| **Active window pill** | Window info (`windowInfo`) | — |
| **Hardware pill** (`Sys Stats`) | Dashboard (`performance` tab) | — |
| **Theme palette button** | Toggle `barThemes` popout | Right: Cycle next theme · Middle: Bar settings |
| **Power button** | Session menu | — |

```bash
# List presets, switch theme (or pass "" to cycle), or open the live switcher
qs -p /usr/share/omarchy/shell ipc call omacale ml4wThemes
qs -p /usr/share/omarchy/shell ipc call omacale ml4wTheme "ml4w-glass-center"
qs -p /usr/share/omarchy/shell ipc call omacale popout "barThemes"
```

---

## 2. Hyprland (`hypr/`)

[`hypr/hyprland.lua`](hypr/hyprland.lua) boots Omarchy defaults and layers modular Lua overrides:

- **Appearance & Liquid Glass ([`looknfeel.lua`](hypr/looknfeel.lua), [`glass.lua`](hypr/glass.lua))**:
  - `Bibata-Modern-Classic` (`24px`), `gaps_in = 5`, `gaps_out = 20`, `border_size = 2`, `rounding = 8`, inactive window dim `0.15`, plus transparency overrides for `folio` (`0.7`) and Nautilus (`0.6`).
  - Loads [`omacale.lua`](omarchy/plugins/omacale.bar/omacale.lua) and `$HOME/.local/share/hyprglass/hyprglass.so` on startup (`autostart.lua`).
  - [`glass.lua`](hypr/glass.lua) reads `~/.local/state/omarchy/current/theme/colors.toml`, blends accent and white for light/dark polarity, and configures an `apple` Liquid Glass preset (`pomme` base with subtle lens refraction, Fresnel/bevel highlights, and adaptive tint).
  - **Animations**: Custom **Hyper Horizontal Slingshot** Bezier curves (`slingshot`, `hyperBounce`, `snapOut`) with `duration_scale = 0.4`.
- **Workspace Layouts & Window Rules ([`custom/layouts.lua`](hypr/custom/layouts.lua), [`custom/windowrules.lua`](hypr/custom/windowrules.lua), [`custom/floating-terminals.lua`](hypr/custom/floating-terminals.lua))**:
  - Dwindle everywhere (`force_split = 2`, full-width single window), **except Workspace 3**, which runs **scrolling layout** (`column_width = 0.50`, ideal for side-by-side Yazi/editor panes).
  - Designated workspaces: `1` → T3 Code (`0.8` opacity), `2` → Zen Browser, `5` → YouTube Music (fullscreen).
  - Floating layer rules (`monitor_w * 0.85 × monitor_h * 0.88`, no `hyprbars`) for custom floating terminals, Yazi, `nmtui`, `display-modes` (`500×300`), `kotodama-picker` (`900×560`), and GUI viewers launched from Yazi (`papers`, `onlyoffice-desktopeditors`, `haruna`, `mpv`, `omaview`).
- **Monitors, Input & Helpers ([`monitors.lua`](hypr/monitors.lua), [`input.lua`](hypr/input.lua), [`display-modes`](hypr/display-modes), [`autostart.lua`](hypr/autostart.lua))**:
  - `scale = 1.6`, `GDK_SCALE = 1.5`; `us,pk` keyboard toggle via `Alt + Shift`; 3-finger horizontal touchpad workspace swipe.
  - `display-modes` script menu switches between **Extend**, **Duplicate (mirror)**, and **HDMI only**.
  - Autostarts cursor theme, T3 Code AppImage, Zen Browser, YouTube Music, `hyprglass.so`, and `wl-paste --watch cliphist store`.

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
- **Typography & Glass**: `CaskaydiaMono Nerd Font` at `11pt`, `background_opacity 0.8`, `window_padding_width 10`, zero OS titlebars, live theme colour include from `~/.local/state/omarchy/current/theme/kitty.conf`.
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

## 6. System Services & Audio (`omarchy/`, `systemd/`, `wireplumber/`)

- **Automatic HDMI Audio Switching**: [`omarchy-hdmi-audio-watch`](omarchy/bin/omarchy-hdmi-audio-watch) (managed as a user unit via [`omarchy-hdmi-audio.service`](systemd/user/omarchy-hdmi-audio.service)) listens for monitor hotplug events and routes default PipeWire audio to HDMI automatically when connected.
- **HDMI Silent Output Fix**: [`wireplumber/wireplumber.conf.d/hdmi-audio-format.conf`](wireplumber/wireplumber.conf.d/hdmi-audio-format.conf) forces `audio.format = "S16LE"` on `alsa_output.*.hdmi-*` sinks to prevent silent `S32_LE` playback on 16/20-bit HDMI monitors/TVs.
- **Theme Override**: [`omarchy/themes/everforest/colors.toml`](omarchy/themes/everforest/colors.toml) provides custom Everforest colour tokens.

---

## Setup

```bash
git clone https://github.com/ryx9/omarchy-dots.git
cd omarchy-dots
```

Link the modules you want (back up existing directories first):

```bash
ln -s "$PWD/hypr"                               ~/.config/hypr
ln -s "$PWD/helix"                              ~/.config/helix
ln -s "$PWD/kitty"                              ~/.config/kitty
ln -s "$PWD/fish"                               ~/.config/fish
ln -s "$PWD/tmux"                               ~/.config/tmux
ln -s "$PWD/yazi"                               ~/.config/yazi
ln -s "$PWD/omp"                                ~/.config/omp
ln -s "$PWD/omacale"                            ~/.config/omacale
ln -s "$PWD/omarchy/plugins/omacale.bar"        ~/.config/omarchy/plugins/omacale.bar
ln -s "$PWD/omarchy/bin/omarchy-hdmi-audio-watch" ~/.config/omarchy/bin/omarchy-hdmi-audio-watch
ln -s "$PWD/systemd/user/omarchy-hdmi-audio.service" ~/.config/systemd/user/omarchy-hdmi-audio.service
ln -s "$PWD/wireplumber/wireplumber.conf.d/hdmi-audio-format.conf" ~/.config/wireplumber/wireplumber.conf.d/hdmi-audio-format.conf

# Enable HDMI audio watcher & apply Zen Browser profile patches
systemctl --user enable --now omarchy-hdmi-audio.service
python3 "$PWD/zen/apply.py"
```

> Personal configs, not a distribution. Bring your own backups and sufficient willingness to debug your own sorcery.
