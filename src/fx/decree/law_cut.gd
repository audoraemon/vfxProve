class_name LawCut
extends QuadFx
## The Decree's sign: a law cut into the ground (shaders/law_cut.gdshader). A chisel nobody holds goes round the edge of the law and through the
## sign in its middle, and light comes up out of the cut for as long as the law holds. cool() ends it: the light dies, the cold cut stays in
## the stones for a while and fills with dust. It outlives its cast (SolarisPit.GROUP: Battlefield.clear_effects() frees it on a restart), and
## it cools by itself when its cast is cut short. A look only: it asks the god's dice nothing.

const SH := preload("res://shaders/law_cut.gdshader")
const SHEET := preload("res://assets/fx/law.png")
## The signs in the sheet, one for each power.
enum Sign { BARS, BREATH, BELL, HOURGLASS, FENCE, CAGE, FOLD, CROWN, QUILL, RINGS }
## The light dies over COOLS seconds, the cold cut stays STAYS more and is gone over FILLS.
const COOLS := 1.4
const STAYS := 9.0
const FILLS := 5.0
## The paving round the edge takes the light this far out (ground units).
const REACH := 0.7

var fx: FxTimeline
var radius := 0.0
## A strip's run and half its breadth, as ground vectors (lay_strip()).
var run := Vector2.ZERO
var run_side := Vector2.ZERO
## How long the chisel takes for the ring and for the sign.
var gather := 0.6
## The chisel's dust and chips (px on the screen round the middle); null: none.
var dust: PixelParticles
var chips: PixelParticles
var _cooling := -1.0
var _cut := 0.0


## A cut round `at`: the law's edge at `ring` (ground units; 0: none) with letters inside it, and `sign_of` in the middle, `sign_r` half wide
## (0: none). On the ground, or on `over`, a layer in screen pixels (what only the player sees).
static func lay(on: FxTimeline, at: Vector2, ring: float, sign_of: int, sign_r: float, seconds: float, over: Node2D = null) -> LawCut:
	var c := LawCut.new()
	c._begin(on, at, Vector2.ONE * (maxf(ring, sign_r) + REACH) * 2.0, seconds)
	c.radius = ring
	c.set_param(&"radius", ring)
	c.set_param(&"sign_r", sign_r)
	c.set_param(&"sign_no", float(sign_of))
	if over == null:
		on.ctx.ground.add_child(c)
	else:
		c.transform = Transform2D(Iso.BASIS.x, Iso.BASIS.y, Iso.ground_to_screen(at).round())
		over.add_child(c)
	return c


## Two long grooves cut from `at` along `dir`, `length` long, `half_w` to each side, with a mason's measure between them.
static func lay_strip(on: FxTimeline, at: Vector2, dir: Vector2, length: float, half_w: float, seconds: float) -> LawCut:
	var c := LawCut.new()
	var mid := at + dir * length * 0.5
	c._begin(on, mid, Vector2(length + REACH * 2.0, (half_w + REACH) * 2.0), seconds)
	c.rotation = dir.angle()
	c.run = dir * length
	c.run_side = dir.orthogonal() * half_w
	c.set_param(&"radius", 0.0)
	c.set_param(&"sign_r", 0.0)
	c.set_param(&"strip", Vector2(length * 0.5, half_w))
	c.set_param(&"strip_way", Vector2(dir.x - dir.y, dir.x + dir.y).normalized())
	on.ctx.ground.add_child(c)
	return c


func _begin(on: FxTimeline, at: Vector2, extent: Vector2, seconds: float) -> void:
	setup(SH, extent)
	fx = on
	gather = maxf(seconds, 0.01)
	position = at
	z_index = 3
	set_param(&"sheet", SHEET)
	set_param(&"from", Iso.ground_to_screen(at).round())
	set_param(&"seed", floorf(fposmod(at.x * 7.31 + at.y * 13.7, 64.0)))
	set_param(&"front", 0.0)
	set_param(&"sign_front", 0.0)
	DecreeParts.mark_water(self)
	add_to_group(SolarisPit.GROUP)


## The middle moves (a law that is dragged).
func move_to(at: Vector2) -> void:
	position = at
	set_param(&"from", Iso.ground_to_screen(at).round())


## The law is over: the light dies, the cut stays a while.
func cool() -> void:
	if _cooling < 0.0:
		_cooling = 0.0


## The light in the cut leaps up once and settles again (something was added to the law, or the bell has struck).
func flare(much := 0.35, seconds := 0.8) -> void:
	if _cooling < 0.0:
		tween_param(&"heat", 1.0 + much, 1.0, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)


func cooling() -> bool:
	return _cooling >= 0.0


func _process(delta: float) -> void:
	super(delta)
	if _cut < 1.0:
		_cut = minf(age / gather, 1.0)
		var k := 1.0 - (1.0 - _cut) * (1.0 - _cut)
		set_param(&"front", k)
		set_param(&"sign_front", _cut)
		_chisel(k)
	if _cooling < 0.0:
		if not is_instance_valid(fx) or fx.finished:
			cool()
		return
	_cooling += delta
	set_param(&"heat", clampf(1.0 - _cooling / COOLS, 0.0, 1.0))
	var over := _cooling - COOLS - STAYS
	if over > 0.0:
		set_param(&"fade", ceilf(clampf(1.0 - over / FILLS, 0.0, 1.0) * 6.0) / 6.0)
		if over >= FILLS:
			queue_free()


## Where the chisel is on the edge it throws up stone dust and chips, one stroke on each side.
func _chisel(k: float) -> void:
	if radius <= 0.0 and run == Vector2.ZERO:
		return
	for side: float in [-1.0, 1.0]:
		var a := side * k * PI
		var at := Vector2(sin(a), -cos(a) * 0.5) * (radius - 0.12) * FxParts.PX_PER_UNIT_MAJOR
		if run != Vector2.ZERO:
			at = Iso.ground_to_screen(run * (k - 0.5) + run_side * side)
		if DecreeParts.wet(Iso.screen_to_ground(Iso.ground_to_screen(position) + at)):
			continue  # no stone there
		if is_instance_valid(dust):
			dust.burst(2, {"radius": 5.0, "offset": at, "speed": Vector2(4, 22), "alt": Vector2(0, 4), "alt_speed": Vector2(8, 34),
				"life": Vector2(0.5, 1.1), "size": Vector2(2, 4), "size_end_mul": 1.7})
		if is_instance_valid(chips):
			chips.burst(1, {"radius": 3.0, "offset": at, "speed": Vector2(20, 80), "alt": Vector2(1, 5), "alt_speed": Vector2(50, 130),
				"life": Vector2(0.6, 1.1), "size": Vector2(1, 2.4)})
