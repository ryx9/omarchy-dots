#!/bin/bash
# Rebuild / switch the theme-synced sculpted 3D vector cursor (Omarchy-Sculpt)
# to match the active Omarchy theme's palette, and apply it live.

BUILDER="$HOME/.config/omarchy/bin/omarchy-build-cursor"
[[ -x "$BUILDER" ]] || exit 0

exec "$BUILDER" --apply --size 32
