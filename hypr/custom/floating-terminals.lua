-- Use native Hyprland floating state without Omarchy's centered float styling.
local floating_size = { "monitor_w * 0.85", "monitor_h * 0.88" }
local has_hyprbars = hl.plugin and hl.plugin.hyprbars ~= nil

local function rule(opts)
	if has_hyprbars then
		opts["hyprbars:no_bar"] = true
	end
	return opts
end

o.window("^org\\.omarchy\\.custom-floating-terminal$", rule({
	float = true,
	size = floating_size,
}))
o.window("^org\\.omarchy\\.custom-yazi$", rule({
	float = true,
	size = floating_size,
}))
o.window("^org\\.omarchy\\.custom-yazi-tiled$", rule({}))
o.window("^org\\.omarchy\\.custom-nmtui$", rule({
	float = true,
	size = floating_size,
}))
o.window("^org\\.omarchy\\.kotodama-picker$", rule({
	float = true,
	center = true,
	size = { 900, 560 },
}))
o.window("^org\\.omarchy\\.display-modes$", rule({
	float = true,
	center = true,
	size = { 500, 300 },
}))
