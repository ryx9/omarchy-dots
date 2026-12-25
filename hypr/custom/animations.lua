-- Personal Hyprland animations (loaded from hypr/looknfeel.lua).
-- https://wiki.hypr.land/Configuring/Basics/Variables/#animations
-- Liquid-glass choreographed motion: subtle organic spring settle on windows,
-- drawers, and popups; atmospheric parallax slidefade on workspaces; fast
-- continuous two-shade borderangle rotation around focused windows.

hl.curve("fluentSpring", { type = "bezier", points = { { 0.05, 0.90 }, { 0.10, 1.045 } } })
hl.curve("silkOvershoot", { type = "bezier", points = { { 0.16, 1.00 }, { 0.22, 1.04 } } })
hl.curve("velvetExpo", { type = "bezier", points = { { 0.16, 1.00 }, { 0.30, 1.00 } } })
hl.curve("crispTuck", { type = "bezier", points = { { 0.34, 0.00 }, { 0.66, 0.00 } } })
hl.curve("borderSweep", { type = "bezier", points = { { 0.22, 0.92 }, { 0.24, 1.00 } } })
hl.curve("linear", { type = "bezier", points = { { 0.00, 0.00 }, { 1.00, 1.00 } } })

-- Shell overlays, popups, launcher & menus: liquid-glass bloom
hl.animation({ leaf = "layers", enabled = true, speed = 3.8, bezier = "fluentSpring", style = "popin 84%" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 3.8, bezier = "fluentSpring", style = "popin 84%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2.6, bezier = "velvetExpo", style = "popin 88%" })
hl.animation({ leaf = "fadeLayers", enabled = true, speed = 3.2, bezier = "velvetExpo" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 3.4, bezier = "velvetExpo" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 2.4, bezier = "velvetExpo" })

-- Workspaces: atmospheric parallax glide with smooth crossfade
hl.animation({ leaf = "workspaces", enabled = true, speed = 4.6, bezier = "velvetExpo", style = "slidefade 16%" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 4.6, bezier = "velvetExpo", style = "slidefade 16%" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 4.2, bezier = "velvetExpo", style = "slidefade 16%" })

-- Special workspace / scratchpad: drops smoothly from top like a glass shade
hl.animation({
	leaf = "specialWorkspace",
	enabled = true,
	speed = 4.6,
	bezier = "silkOvershoot",
	style = "slidefadevert -35%",
})
hl.animation({
	leaf = "specialWorkspaceIn",
	enabled = true,
	speed = 4.6,
	bezier = "silkOvershoot",
	style = "slidefadevert -35%",
})
hl.animation({
	leaf = "specialWorkspaceOut",
	enabled = true,
	speed = 3.4,
	bezier = "velvetExpo",
	style = "slidefadevert -35%",
})

-- Windows: organic spring bloom on open, crisp recede on close, liquid re-tile
hl.animation({ leaf = "windows", enabled = true, speed = 4.5, bezier = "fluentSpring", style = "popin 72%" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.5, bezier = "fluentSpring", style = "popin 72%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3.2, bezier = "velvetExpo", style = "popin 82%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4.8, bezier = "silkOvershoot" })

-- Crossfades, inactive dimming & shadows
hl.animation({ leaf = "fadeIn", enabled = true, speed = 3.6, bezier = "velvetExpo" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 2.6, bezier = "velvetExpo" })
hl.animation({ leaf = "fadeSwitch", enabled = true, speed = 3.2, bezier = "velvetExpo" })
hl.animation({ leaf = "fadeShadow", enabled = true, speed = 3.6, bezier = "velvetExpo" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 3.4, bezier = "velvetExpo" })

-- Active border: smooth gradient transition + fast continuous 360° rotation
hl.animation({ leaf = "border", enabled = true, speed = 5.0, bezier = "borderSweep" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 16, bezier = "linear", style = "loop" })
