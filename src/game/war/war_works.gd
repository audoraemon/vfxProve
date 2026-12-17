class_name WarWorks
extends Node2D
## The field works of a deploy (Crusade War 2 spec 4.3; CW2-8 to CW2-10): stakes, up to two oil pots and a barricade, placed where
## WarDeploy.work_spots() says and run headless (the director asks, nothing here reads a node but the figures it is handed).
##   Stakes: a Halcyon figure inside the row walks at x0.5; a mounted one (the knights, the riders) entering takes STAKE_HURT once and halts
##   STAKE_HALT; the row is spent after STAKE_USES such hits (touch() returns the hurt, the director strikes it: a crusader blow, never a power death).
##   Oil pots: only a god cast aimed within OIL_LIGHT_R fires one (light_near()); it burns a patch of OIL_R for OIL_SECONDS and carries that cast's
##   number, so the director counts one blow per cast however many things burn (CW-W1).
##   Barricade: no WalkGrid blocker; figures cross it at x0.5; an engine that reaches it is held (holds()) and strikes it BARRICADE_STRIKES times
##   (strike_barricade()), then rolls on.
## Greybox shapes, one batched draw for stakes and pots and one y-sorted child for the barricade; TEXTURES names the one swappable file per work
## (drawn instead of the shapes once it exists).

signal stakes_spent
signal barricade_broken

const STAKE_HURT := 2.0
const STAKE_HALT := 1.5
const STAKE_USES := 6
const STAKE_PACE := 0.5
const OIL_LIGHT_R := 1.5
const OIL_R := 2.5
const OIL_SECONDS := 10.0
const BARRICADE_STRIKES := 3
const BARRICADE_PACE := 0.5
## How close to a row a figure is inside it, and how close in front of a barricade an engine is held.
const STAKES_HALF_W := 0.9
const BARRICADE_HALF_W := 0.8
const BARRICADE_HOLD := 0.5
## Designs that ride: only these take a stake's hurt.
const MOUNTED := ["holy_knight", "halcyon_rider", "halcyon_rider_captain"]
## The works' sprites are in the War Field atlas (WarFieldAtlas, from assets/pixellab/crusade/cw2/field): stakes_a / stakes_b (32 x 24 segments laid along the row), oil_pot_unlit and
## oil_pot_lit (the lit one has the wick's flame; the burn on the ground is GroundFire's), barricade_whole / barricade_broken. Greybox shapes while the atlas lacks them.
const STAKE_SEGMENT := 26.0  # screen px between segment centres along the row (the sprite is 32 wide)
const SPENT_TINT := Color(0.62, 0.56, 0.52)

const WOOD := Color("5a3f28")
const WOOD_DARK := Color("3a2818")
const IRON := Color("8c929c")
const PITCH := Color("2a2420")
const FLAME := Color("ff9a30")

var field: WarField
var deploy := {"at": "gate", "works": {}}

var _spots := {}
var _stakes := false
var _uses := 0
var _hurt := {}  # instance id -> true: the figures a stake has struck (once each)
var _pots: Array[Dictionary] = []  # {at, lit (seconds of burn left, -1 unlit), spent}
var _barricade := false
var _strikes := 0
var _road := PackedVector2Array()
var _fence: Node2D


## The works of `d` (WarDeploy.valid() clamps it) on `f`.
func setup(f: WarField, d: Dictionary) -> WarWorks:
	field = f
	deploy = WarDeploy.valid(d)
	name = "WarWorks"
	_spots = WarDeploy.work_spots(f, deploy.at)
	_road = f.road()
	var w: Dictionary = deploy.works
	_stakes = w.has("stakes")
	_uses = STAKE_USES if _stakes else 0
	for i in int(w.get("oil", 0)):
		_pots.append({"at": (_spots.oil as Array)[i], "lit": -1.0, "cast": 0, "spent": false})
	_barricade = w.has("barricade")
	_strikes = BARRICADE_STRIKES if _barricade else 0
	if _barricade:
		_fence = _Fence.new().setup(self)
		add_child(_fence)
	z_index = 0
	queue_redraw()
	return self


## The share of his pace a figure keeps now: x0.5 inside a standing row of stakes or on a standing barricade, else 1. Only Halcyon's figures are slowed.
func pace_mult(p: Person, halcyon: bool) -> float:
	if not halcyon or p == null or not is_instance_valid(p):
		return 1.0
	var at := p.ground_pos
	if _stakes and _uses > 0 and _in_stakes(at):
		return STAKE_PACE
	if _barricade and _strikes > 0 and _in_barricade(at):
		return BARRICADE_PACE
	return 1.0


## The hurt a mounted figure takes from the stakes now: STAKE_HURT once per figure on entering a standing row, with its halt set; 0 otherwise.
## The director strikes it (p.hurt(touch(p), null)).
func touch(p: Person) -> float:
	if not _stakes or _uses <= 0 or p == null or not is_instance_valid(p) or not _mounted(p):
		return 0.0
	var id := p.get_instance_id()
	if _hurt.has(id) or not _in_stakes(p.ground_pos):
		return 0.0
	_hurt[id] = true
	_uses -= 1
	p.stun(STAKE_HALT)
	queue_redraw()
	if _uses <= 0:
		stakes_spent.emit()
	return STAKE_HURT


## A god cast numbered `cast_no` aimed at `at`: every unlit pot within OIL_LIGHT_R catches. Returns the patches lit now ({at, r, cast}), [] for none.
func light_near(at: Vector2, cast_no: int) -> Array:
	var out: Array = []
	for pot in _pots:
		if float(pot.lit) < 0.0 and not bool(pot.spent) and (pot.at as Vector2).distance_to(at) <= OIL_LIGHT_R:
			pot.lit = OIL_SECONDS
			pot.cast = cast_no
			out.append({"at": pot.at, "r": OIL_R, "cast": cast_no})
	if not out.is_empty():
		queue_redraw()
	return out


## Where the pots stand that are not lit yet (a cast within OIL_LIGHT_R of one lights it); the scripted policies read it to aim.
func unlit_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for pot in _pots:
		if float(pot.lit) < 0.0 and not bool(pot.spent):
			out.append(pot.at)
	return out


## The patches burning now: {at, r, cast, left}.
func lit() -> Array:
	var out: Array = []
	for pot in _pots:
		if float(pot.lit) > 0.0:
			out.append({"at": pot.at, "r": OIL_R, "cast": int(pot.cast), "left": float(pot.lit)})
	return out


## Whether a barricade holds an engine `engine_s` along `road` (its arc length): standing, and the engine has come within BARRICADE_HOLD of it.
func holds(engine_s: float, road: PackedVector2Array) -> bool:
	if not _barricade or _strikes <= 0:
		return false
	var mid := ((_spots.barricade as PackedVector2Array)[0] + (_spots.barricade as PackedVector2Array)[1]) * 0.5
	var at := WarDeploy.road_s(road, mid)
	return engine_s >= at - BARRICADE_HOLD and engine_s <= at + 2.0


## An engine struck the barricade once. True when this blow breaks it.
func strike_barricade() -> bool:
	if not _barricade or _strikes <= 0:
		return false
	_strikes -= 1
	if _fence != null:
		_fence.queue_redraw()
	if _strikes <= 0:
		barricade_broken.emit()
		if _fence != null:
			_fence.queue_free()
			_fence = null
		return true
	return false


## Whether a stone landing at `at` (radius `r`) falls on the standing barricade (the director takes one strike off it).
func barricade_within(at: Vector2, r: float) -> bool:
	if not _barricade or _strikes <= 0:
		return false
	var s: PackedVector2Array = _spots.barricade
	return _seg_dist(at, s[0], s[1]) <= r + BARRICADE_HALF_W


## What stands: {stakes: uses left (0: none or spent), oil: pots not yet lit, lit: pots burning, barricade: strikes left (0: none or broken)}.
func standing() -> Dictionary:
	var unlit := 0
	var burning := 0
	for pot in _pots:
		if float(pot.lit) < 0.0 and not bool(pot.spent):
			unlit += 1
		elif float(pot.lit) > 0.0:
			burning += 1
	return {"stakes": _uses, "oil": unlit, "lit": burning, "barricade": _strikes}


## Time: a lit pot burns down and is spent.
func tick(delta: float) -> void:
	var changed := false
	for pot in _pots:
		if float(pot.lit) > 0.0:
			pot.lit = float(pot.lit) - delta
			if float(pot.lit) <= 0.0:
				pot.lit = 0.0
				pot.spent = true
				changed = true
	if changed:
		queue_redraw()


func _in_stakes(at: Vector2) -> bool:
	var s: PackedVector2Array = _spots.stakes
	return _seg_dist(at, s[0], s[1]) <= STAKES_HALF_W


func _in_barricade(at: Vector2) -> bool:
	var s: PackedVector2Array = _spots.barricade
	return _seg_dist(at, s[0], s[1]) <= BARRICADE_HALF_W


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0) if l2 > 0.0 else 0.0
	return p.distance_to(a + ab * t)


static func _mounted(p: Person) -> bool:
	return String(p.design_wanted) in MOUNTED


func _process(_delta: float) -> void:
	if is_inside_tree() and not _pots.is_empty():
		queue_redraw()


## One batched draw: the stakes row and the pots (the barricade is its own y-sorted child).
func _draw() -> void:
	if _stakes:
		_draw_stakes()
	for pot in _pots:
		_draw_pot(pot)


func _draw_stakes() -> void:
	var s: PackedVector2Array = _spots.stakes
	var spent := _uses <= 0
	if WarFieldAtlas.has("stakes_a"):
		var a := Iso.ground_to_screen(s[0])
		var b := Iso.ground_to_screen(s[1])
		var n := maxi(roundi(a.distance_to(b) / STAKE_SEGMENT), 1)
		var order: Array[int] = []
		for i in n:
			order.append(i)
		order.sort_custom(func(x: int, y: int) -> bool: return a.lerp(b, (float(x) + 0.5) / float(n)).y < a.lerp(b, (float(y) + 0.5) / float(n)).y)
		for i in order:
			WarFieldAtlas.draw(self, "stakes_a" if i % 2 == 0 else "stakes_b", a.lerp(b, (float(i) + 0.5) / float(n)), false, SPENT_TINT if spent else Color.WHITE)
		return
	var m := maxi(int(s[0].distance_to(s[1]) / 0.6), 1)
	for i in m + 1:
		var g := s[0].lerp(s[1], float(i) / float(m))
		var foot := Iso.ground_to_screen(g)
		var col := WOOD_DARK if spent else WOOD
		draw_line(foot, foot + Vector2(1.5, -9.0), col, 2.0)
		draw_line(foot + Vector2(1.5, -9.0), foot + Vector2(2.0, -11.0), IRON, 1.5)


func _draw_pot(pot: Dictionary) -> void:
	var foot := Iso.ground_to_screen(pot.at)
	if WarFieldAtlas.has("oil_pot_lit"):
		# Unlit until a cast lights it; lit while it burns (the wick's flame is in the sprite); a spent pot is the unlit one, scorched.
		var burning := float(pot.lit) > 0.0
		WarFieldAtlas.draw(self, "oil_pot_lit" if burning else "oil_pot_unlit", foot, false, SPENT_TINT if bool(pot.spent) or float(pot.lit) == 0.0 else Color.WHITE)
		return
	draw_rect(Rect2(foot + Vector2(-4.0, -7.0), Vector2(8.0, 7.0)), WOOD)
	draw_rect(Rect2(foot + Vector2(-4.0, -7.0), Vector2(8.0, 2.0)), PITCH)
	if float(pot.lit) > 0.0:
		var ring := PackedVector2Array()  # the burning ground, OIL_R across
		for i in 24:
			ring.append(Iso.ground_to_screen((pot.at as Vector2) + Vector2.from_angle(TAU * float(i) / 24.0) * OIL_R))
		draw_colored_polygon(ring, Color(FLAME, 0.22))
		ring.append(ring[0])
		draw_polyline(ring, Color(FLAME, 0.7), 1.0)
		var f := 5.0 + sin(Time.get_ticks_msec() * 0.014 + foot.x) * 1.5
		draw_circle(foot + Vector2(0.0, -9.0), f, Color(FLAME, 0.85))
		draw_circle(foot + Vector2(0.0, -10.0), f * 0.55, Color(1.0, 0.9, 0.5, 0.9))


## The barricade: its own y-sorted node (its foot is the screen point of its centre), planks across the road with a cross brace.
class _Fence extends Node2D:
	var works: WarWorks
	var a := Vector2.ZERO
	var b := Vector2.ZERO

	func setup(w: WarWorks) -> _Fence:
		works = w
		name = "Barricade"
		var s: PackedVector2Array = w._spots.barricade
		var mid := (s[0] + s[1]) * 0.5
		position = Iso.ground_to_screen(mid)
		a = Iso.ground_to_screen(s[0]) - position
		b = Iso.ground_to_screen(s[1]) - position
		y_sort_enabled = false
		return self

	func _draw() -> void:
		var broken := works._strikes < WarWorks.BARRICADE_STRIKES
		if WarFieldAtlas.has("barricade_whole"):
			WarFieldAtlas.draw(self, "barricade_broken" if broken else "barricade_whole", Vector2.ZERO)
			return
		var up := Vector2(0.0, -10.0 + (3.0 if broken else 0.0))
		draw_line(a, b, WarWorks.WOOD_DARK, 3.0)
		draw_line(a + up, b + up, WarWorks.WOOD, 3.0)
		draw_line(a, b + up, WarWorks.WOOD_DARK, 1.5)
		draw_line(a + up, b, WarWorks.WOOD_DARK, 1.5)
		for t in [0.0, 0.5, 1.0]:
			var p := a.lerp(b, t)
			draw_line(p, p + up * 1.2, WarWorks.IRON, 1.5)
