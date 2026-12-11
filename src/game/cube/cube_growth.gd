class_name CubeGrowth
extends RefCounted
## The Sapling's growth (Cube Awaken §5.3), in percent of its stage. Each chanting believer adds `per_chanter` a second in the Fight; a lit
## counter-ritual stops it; it never goes down (Halcyon stops the rite, he does not undo it). Pure arithmetic: no scene, no random number.

## Within this of 100 the tree is ripe (float drift over thousands of steps must not hold a win back).
const RIPE_AT := 99.999

var value := 0.0
## Percent a second one chanter gives.
var per_chanter := 100.0 / (8.0 * 210.0)


static func of(chamber: CubeChamber) -> CubeGrowth:
	var g := CubeGrowth.new()
	g.per_chanter = chamber.per_chanter()
	return g


## Percent a second with `chanters` believers chanting (a stone's light is not asked here).
func rate(chanters: int) -> float:
	return per_chanter * float(maxi(chanters, 0))


## One step of `dt` seconds: nothing while `lit` (a counter-ritual burns) or with no chanter; growth never goes down.
func step(dt: float, chanters: int, lit: bool) -> void:
	if lit or dt <= 0.0:
		return
	add(rate(chanters) * dt)


## Raises the value by `amount` (never lowers it), capped at 100.
func add(amount: float) -> void:
	if amount > 0.0:
		value = minf(value + amount, 100.0)


func ripe() -> bool:
	return value >= RIPE_AT


## Whether `value` reaches 100 within `seconds_left` at `rate` percent a second.
static func will_ripen(from: float, per_second: float, seconds_left: float) -> bool:
	return from + per_second * maxf(seconds_left, 0.0) >= RIPE_AT
