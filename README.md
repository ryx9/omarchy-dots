# Omarchy Dots

A modest reliquary of configuration arcana for an Omarchy/Arch-Wayland sanctum: `hypr`, `kitty`, `fish`, `tmux`, `helix`, `yazi`, `zen`, and `oh-my-posh`, with the usual accumulation of keybinds, aliases, shell incantations, prompt ornamentation, and other minute adjustments made in pursuit of a terminal that feels appropriately *mine*.

<p align="center">
  <img src=".github/assets/image1.png" alt="Omarchy desktop" width="49%">
  <img src=".github/assets/image2.png" alt="Omarchy desktop" width="49%">
</p>

## Setup

```bash
git clone https://github.com/ryx9/omarchy-dots.git
cd omarchy-dots
```

```bash
ln -s "$PWD/hypr"   ~/.config/hypr
ln -s "$PWD/helix"  ~/.config/helix
ln -s "$PWD/kitty"  ~/.config/kitty
ln -s "$PWD/fish"   ~/.config/fish
ln -s "$PWD/tmux"   ~/.config/tmux
ln -s "$PWD/yazi"   ~/.config/yazi
python3 "$PWD/zen/apply.py"
```

`omp/` contains the prompt's particular runes. `zen/` holds Zen Browser keybindings (`customKeys.json`), search bangs (`search-bangs.json`), opaque UI polish (`chrome/`), Omarchy-themed startpage (`startpage/`), and `user.js`.

> Personal configs, not a distribution. Bring your own backups and sufficient willingness to debug your own sorcery.
