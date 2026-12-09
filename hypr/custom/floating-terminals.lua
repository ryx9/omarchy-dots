-- Use native Hyprland floating state without Omarchy's centered float styling.
local floating_size = { "monitor_w * 0.85", "monitor_h * 0.88" }

o.window("^org\\.omarchy\\.custom-floating-terminal$", {
	float = true,
	size = floating_size,
	["hyprbars:no_bar"] = true,
})
o.window("^org\\.omarchy\\.custom-yazi$", {
	float = true,
	size = floating_size,
	["hyprbars:no_bar"] = true,
})
o.window("^org\\.omarchy\\.custom-yazi-tiled$", {
	["hyprbars:no_bar"] = true,
})
o.window("^org\\.omarchy\\.custom-nmtui$", {
	float = true,
	size = floating_size,
	["hyprbars:no_bar"] = true,
})
o.window("^org\\.omarchy\\.kotodama-picker$", {
	float = true,
	center = true,
	size = { 900, 560 },
	["hyprbars:no_bar"] = true,
})
o.window("^org\\.omarchy\\.display-modes$", {
	float = true,
	center = true,
	size = { 500, 300 },
	["hyprbars:no_bar"] = true,
})
