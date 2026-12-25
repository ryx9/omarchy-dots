-- Hypr-Dynamic-Cursors: subtle velocity tilt + macOS-style shake-to-find
-- paired with Omarchy-Sculpt native SVG Hyprcursor (zero pixelation at 4x).
-- No-op if the plugin binary (~/.local/share/hypr-dynamic-cursors/dynamic-cursors.so)
-- is not loaded.

if not hl.plugin.dynamic_cursors then
	return
end

hl.config({
	plugin = {
		dynamic_cursors = {
			enabled = true,
			mode = "tilt",
			threshold = 2,

			-- Responsive, refined velocity lean
			tilt = {
				limit = 3400,
				activation = "negative_quadratic",
				window = 75,
				full = 28,
			},

			-- Trigger shake-to-find earlier with a light flick, crisp ramp, quick settle
			shake = {
				enabled = true,
				threshold = 3.8,
				base = 3.0,
				speed = 4.5,
				influence = 0.25,
				limit = 4.5,
				timeout = 850,
				effects = false,
				ipc = false,
			},

			-- Native SVG hyprcursor rasterization at magnified resolution (zero pixelation)
			hyprcursor = {
				enabled = true,
				nearest = 0,
				resolution = -1,
				fallback = "default",
			},
		},
	},
})

-- Keep precision editing / resizing / spinner shapes upright and rock-steady
local steady_shapes = {
	"text",
	"vertical-text",
	"crosshair",
	"cell",
	"ns-resize",
	"ew-resize",
	"nwse-resize",
	"nesw-resize",
	"wait",
}
for _, shape in ipairs(steady_shapes) do
	hl.plugin.dynamic_cursors.shape_rule({
		shape = shape,
		mode = "none",
	})
end
