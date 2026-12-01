-- Remove default input language switch bindings (using Alt+Shift instead)
hl.unbind("SUPER + I")
hl.unbind("SUPER + SHIFT + I")

o.bind("SUPER + H", nil, "voxtype record toggle")
o.bind("SUPER + PERIOD", nil, "omarchy-shell shell toggle omarchy.emojis")

if o.dictation_installed and o.dictation_installed() then
	o.rebind("SUPER + CTRL + X", "Toggle dictation", "omarchy-dictation toggle")
	o.bind_hold(
		"F9",
		"Start dictation (push-to-talk)",
		"omarchy-dictation start",
		"Stop dictation (push-to-talk)",
		"omarchy-dictation stop"
	)
end
