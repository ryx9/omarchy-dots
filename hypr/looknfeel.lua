-- Change the default Omarchy look'n'feel.

-- Load omacale.lua before personal overrides so custom tweaks still win.
pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/omacale.bar/omacale.lua")

-- Personal look'n'feel overrides and animations live under hypr/custom/.
require("hypr.custom.looknfeel")
require("hypr.custom.animations")
