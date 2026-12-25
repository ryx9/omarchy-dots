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

			-- Refined, subtle velocity lean (not exaggerated)
			tilt = {
				limit = 4200,
				activation = "negative_quadratic",
				window = 95,
				full = 28,
			},

			-- Shake mouse to enlarge cursor smoothly (vector-rendered via hyprcursor)
			shake = {
				enabled = true,
				threshold = 5.5,
				base = 3.2,
				speed = 3.0,
				influence = 0.0,
				limit = 4.5,
				timeout = 1100,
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
