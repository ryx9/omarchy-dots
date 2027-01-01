# Omarchy → Arch Linux Migration Guide

Notes documenting how this workstation was decoupled from the `[omarchy]` repository onto upstream **Arch Linux** (pure TTY1 login, standard `core/linux` kernel, Arch `extra/hyprland`, `uwsm`, and automated Btrfs/Limine safety hooks) while keeping the existing Quickshell (`omacale.bar`), Hyprland Lua config, plugins, themes, and `antigravity-cli` (`/usr/bin/agy`) intact.

---

## 1. Pacman Repositories & Mirrors

- Commented out `[omarchy]` in `/etc/pacman.conf` (backup saved as `/etc/pacman.conf.bak.*`).
- Replaced `/etc/pacman.d/mirrorlist` (`stable-mirror.omarchy.org`) with official Arch HTTPS mirrors via `reflector`, with Arch's Fastly & GeoIP CDNs at the top:
  ```text
  Server = https://fastly.mirror.pkgbuild.com/$repo/os/$arch
  Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch
  ```
- Kept `[core]`, `[extra]`, `[multilib]`, and `[plenty]` (`zapfast`) enabled.
- Left `antigravity-cli` (`/usr/bin/agy`) and frozen Omarchy runtime files in `/usr/share/omarchy` untouched.

### First Upgrade Note
Omarchy's `hyprland` (`0.57.2-20`) had a higher pkgrel than Arch `extra/hyprland` (`0.57.2-6`) even though Arch's build targets newer `hyprgraphics` (`0.9.0-1`) and `aquamarine` (`0.16.0-2`). The one-time alignment command was:

```bash
sudo pacman -Syu extra/hyprland
```

After that, normal `sudo pacman -Syu` (and `yay -Sua` for AUR packages) works cleanly.

---

## 2. Arch Pacman Safety Hooks (`/etc/pacman.d/hooks/`)

Replaced Omarchy's update-wrapper guard with standard Arch ALPM hooks:

| Hook | Purpose |
| :--- | :--- |
| `00-omarchy-update-guard.hook -> /dev/null` | Masks Omarchy's `pacman -Syu` blocker so direct `sudo pacman -Syu` works. |
| `snap-pac` (`05-snap-pac-pre.hook`, `zz-snap-pac-post.hook`) | Automatically creates Pre + Post Btrfs Snapper snapshots around every `pacman` transaction. |
| `zzz-arch-limine-snapper-sync.hook` | Runs `limine-snapper-sync` strictly *after* `zz-snap-pac-post.hook` to update bootable snapshots in `/boot/limine.conf`. |
| `10-arch-hyprland-reload-pause.hook` / `90-arch-hyprland-reload-resume.hook` | Pauses/resumes Hyprland config auto-reload during `hyprland`, `aquamarine`, `hyprgraphics`, and `quickshell` upgrades (skips live reload if the compositor binary was replaced). |
| `95-arch-hyprglass-notice.hook` | Prints a post-upgrade reminder whenever `hyprland` upgrades so C++ plugins (`hyprglass`, `dynamic-cursors`) are rebuilt before restarting Hyprland. |

---

## 3. Kernel, Limine Bootloader & Snapshot Retention

- Installed upstream `core/linux` and `core/linux-headers` alongside `linux-omarchy` (kept as an instant fallback entry in Limine).
- Stripped `omarchy-splash` / `plymouth` from `mkinitcpio` via `/etc/mkinitcpio.conf.d/99-no-omarchy-splash.conf` while keeping `keyboard`, `keymap`, `consolefont`, `block`, `encrypt` (LUKS), `omarchy-snapshot-overlay`, `omarchy-restore`, and `resume` intact.
- Added `/etc/limine-entry-tool.d/zz-arch.conf` (sorts after `omarchy-defaults.conf`):
  - `TARGET_OS_NAME="Arch Linux"`
  - `BOOT_ORDER="linux, linux-omarchy, linux-omarchy-*, *, *fallback, Snapshots"`
  - `MAX_SNAPSHOT_ENTRIES=3`
  - Clean `KERNEL_CMDLINE[default]` without `splash`, `systemd.show_status=false`, `systemd.tty.term.console=dumb`, or `vt.global_cursor_default=0` (keeps the TTY cursor visible while preserving LUKS, Btrfs `subvol=@`, hibernation `resume_offset`, and `initramfs_async=0`).
- Aligned `/etc/snapper/configs/root` (`NUMBER_LIMIT="3"`, `NUMBER_LIMIT_IMPORTANT="3"`) and pruned older snapshots so Limine stays cleanly at **`3 / 3 snapshots`**.
- Rebranded `/boot/limine.conf` (`interface_branding: Arch Linux`, `/+Arch Linux`) and rebuilt UKIs via `sudo limine-update`.

---

## 4. OS Identity, Hostname, Fastfetch & Shutdown Splash

- **OS Release:** Symlinked `/etc/os-release -> ../usr/lib/os-release` (Arch `filesystem` package; previous file backed up to `/etc/os-release.bak.omarchy`).
- **Hostname:** `sudo hostnamectl set-hostname arch`.
- **Fastfetch:** Updated [`fastfetch/config.jsonc`](../fastfetch/config.jsonc), [`fastfetch/compact.jsonc`](../fastfetch/compact.jsonc), and [`fastfetch/micro.jsonc`](../fastfetch/micro.jsonc) to use the native `"os"` module (`Arch Linux`) and parse the latest upgrade date from `/var/log/pacman.log`.
- **Poweroff / Reboot Splash:** Backed up Omarchy's `/etc/systemd/system/{plymouth-*,omarchy-shutdown-splash,omarchy-splash-hold}.service` overrides to `/root/omarchy-splash-units-backup/` and masked all Plymouth + Omarchy shutdown/boot splash units (`systemctl mask ...`).

---

## 5. Pure TTY1 Login & Dual-Mode `hypr` Launcher

- Disabled `greetd.service` and verified `getty@tty1.service` is enabled (TTY1 displays `Arch Linux <kernel> (tty1)` → `arch login:`).
- Removed eager `conda initialize` from `~/.bashrc` so TTY `bash` starts in ~120 ms without shadowing `/usr/bin` binaries (`source ~/miniconda3/etc/profile.d/conda.sh` loads conda on demand).
- Passwordless `Default_keyring.keyring` stays active via `gnome-keyring-daemon.socket` (`enabled`).
- Installed [`hypr/bin/hypr`](../hypr/bin/hypr) (symlinked at `~/.local/bin/hypr`):
  - **`hypr`** *(or `hypr uwsm`)* — launches Hyprland via upstream Arch **`uwsm`** (`exec uwsm start -- hyprland.desktop`).
  - **`hypr omarchy`** — launches Hyprland via **`omarchy-system-session start`**.
  - Both modes strip Conda from `PATH` before starting the graphical session (preventing `omarchy-sleep-lock.service` from invoking Miniconda's `dbus-monitor`).
- Updated `/etc/systemd/user/app-graphical.slice` (backup in `/root/omarchy-splash-units-backup/app-graphical.slice`) to conflict/order with **both** `wayland-session-shutdown.target` and `omarchy-session-shutdown.target` so `uwsm` logout tears down all `app-graphical.slice` apps cleanly.
- Session save/restore (`poweroff` / `reboot` → `omarchy-session-save` → `omarchy-session-restore`, which uses `uwsm-app --`) works identically in both modes.

---

## 6. Hyprland C++ Plugins After Arch `hyprland` Upgrades

Hyprland C++ plugins are ABI-locked to the exact installed `hyprland` / `hyprgraphics` version:

- Removed incompatible `omarchy-hyprland-titlebars` (`libhyprgraphics.so.7`) and guarded `["hyprbars:no_bar"]` in [`hypr/custom/floating-terminals.lua`](../hypr/custom/floating-terminals.lua).
- Moved the `hl.plugin.hyprglass` guard in [`hypr/glass.lua`](../hypr/glass.lua) below the active-border gradient and opacity rules so the two-tone rotating `borderangle` border works even if `hyprglass` isn't loaded.
- Whenever Arch upgrades `hyprland`, rebuild both local plugins before restarting your session:

```bash
# 1. HyprGlass (hyprland-0.57 branch -> ~/.local/share/hyprglass/hyprglass.so)
make -C ~/.local/share/hyprglass/src clean && \
make -C ~/.local/share/hyprglass/src -j"$(nproc)" && \
cp -f ~/.local/share/hyprglass/src/hyprglass.so ~/.local/share/hyprglass/hyprglass.so

# 2. hypr-dynamic-cursors (-> ~/.local/share/hypr-dynamic-cursors/dynamic-cursors.so)
make -C ~/.local/share/hypr-dynamic-cursors/src clean && \
make -C ~/.local/share/hypr-dynamic-cursors/src -j"$(nproc)" && \
cp -f ~/.local/share/hypr-dynamic-cursors/src/out/dynamic-cursors.so ~/.local/share/hypr-dynamic-cursors/dynamic-cursors.so
```

---

## 7. Rollback Reference

- **Boot rollback:** Pick any of the 3 Snapper snapshots or `//linux-omarchy` directly from Limine's boot menu.
- **Re-enable `greetd`:** `sudo systemctl enable --now greetd.service`
- **Config backups on disk:**
  - `/etc/pacman.conf.bak.*`, `/etc/pacman.d/mirrorlist.bak.*`
  - `/etc/default/limine.bak.*`, `/boot/limine.conf.bak.*`
  - `/etc/os-release.bak.omarchy`
  - `/root/omarchy-splash-units-backup/`
