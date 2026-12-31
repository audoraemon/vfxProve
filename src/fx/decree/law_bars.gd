class_name LawBars
extends QuadFx
## A ring of metal bars on the ground (shaders/law_bars.gdshader): the cage's and the fence's. One quad, stretched over the ring as it is now.
## A look only.

const SH := preload("res://shaders/law_bars.gdshader")
const IRON := [Color("1d1e27"), Color("454957"), Color("7d8394"), Color("cfd6e2")]
const BRASS := [Color("33200f"), Color("80501a"), Color("d2942c"), Color("ffe08a")]
const GROW := 14.0

var ring := 1.0
var high := 56.0
var roof := 0.0


static func ring_of(metal: Array, bars_high: float, thick: float) -> LawBars:
	var b := LawBars.new()
	b.setup(SH, Vector2.ONE)
	b.high = bars_high
	b.set_param(&"high", bars_high)
	b.set_param(&"thick", thick)
	for i in 4:
		b.set_param([&"metal_dark", &"metal_mid", &"metal_light", &"metal_shine"][i], metal[i])
	return b


## The ring stands round `at` (px on the screen) at `radius` (ground units); `above` px over the bars are kept free for what sticks out.
func stand(at: Vector2, radius: float, above: float, roof_px := 0.0) -> void:
	ring = radius
	roof = roof_px
	var h := Vector2(radius * 32.0 * sqrt(2.0), radius * 16.0 * sqrt(2.0))
	var top := h.y + high + above
	var middle := at.round()
	scale = Vector2(h.x * 2.0 + GROW * 2.0, top + h.y + GROW)
	position = middle + Vector2(0.0, (h.y + GROW - top) * 0.5)
	set_param(&"from", middle)
	set_param(&"half_axes", h)
	set_param(&"roof", roof_px)
