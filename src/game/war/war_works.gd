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
##   A work whose ground fell away (a pit or a crack opened under it) goes down with it for good: fall().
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
## The share of a barricade that must be built before it stops anything (under it only the frame stands).
const BARRICADE_FROM := 0.34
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
var deploy := {"works": {}}

var _spots := {}
var cold := false  # looks only: an hour after the battle no pot burns any more (WarAftermath)
var _stakes := false
var _uses := 0
## Crusade War 4 (D3): how far each work is built, 0..1 (setup() lays them all at `progress`, lay() raises one). A half-built work is weaker: the stakes' uses are STAKE_USES x p
## rounded up, the barricade stands from BARRICADE_FROM with strikes BARRICADE_STRIKES x p (at least one), and a pot is there only at 1.
var _stakes_p := 1.0
var _barricade_p := 1.0
var _oil_p: Array[float] = []
var _hits := 0  # figures the stakes have struck
var _blows := 0  # blows the barricade has taken
var _down := false  # the barricade has fallen: it is never raised again
var _hurt := {}  # instance id -> true: the figures a stake has struck (once each)
var _row_gone := {}  # segment of the stakes row (of stakes_in_row()) -> true: its ground fell away
var _pots_gone := {}  # pot number -> true: its ground fell away, no pot stands there again
var _pots: Array[Dictionary] = []  # {at, lit (seconds of burn left, -1 unlit), spent}
var _barricade := false
var _strikes := 0
var _road := PackedVector2Array()
var _fence: Node2D
## The new pictures (WarWorkRow; null when WarEngineArt is off): the stakes, the barricade, and where a stake has struck a figure, so that length is drawn broken.
var _stakes_row: WarWorkRow
var _bar_row: WarWorkRow
var _row_broken := {}


## The works of `d` (WarDeploy.valid() clamps it) on `f`, each built to `progress` (1: whole, as the bench and the old deploy laid them).
func setup(f: WarField, d: Dictionary, progress := 1.0) -> WarWorks:
	field = f
	deploy = WarDeploy.valid(d)
	name = "WarWorks"
	_spots = WarDeploy.work_spots(f)
	_road = f.road()
	var w: Dictionary = deploy.works
	_stakes = w.has("stakes")
	_barricade = w.has("barricade")
	for i in int(w.get("oil", 0)):
		_oil_p.append(0.0)
	_stakes_p = clampf(progress, 0.0, 1.0)
	_barricade_p = clampf(progress, 0.0, 1.0)
	if not WarEngineArt.works().is_empty():
		y_sort_enabled = true
		if _stakes:
			_stakes_row = WarWorkRow.new().setup(_spots.stakes[0], _spots.stakes[1], stakes_in_row())
			add_child(_stakes_row)
		if _barricade:
			_bar_row = WarWorkRow.new().setup(_spots.barricade[0], _spots.barricade[1])
			add_child(_bar_row)
	_refresh()
	for i in _oil_p.size():
		lay("oil", i, progress)
	if _barricade and _bar_row == null:
		_fence = _Fence.new().setup(self)
		add_child(_fence)
	z_index = 0
	queue_redraw()
	return self


## Crusade War 4 (D3): the work `kind` ("stakes", "oil", "barricade"; `spot` is the pot's number for oil, else 0) is built to `progress` (0..1). A pot appears at 1; the stakes and the
## barricade take the strength of their progress (see the vars above). A work never loses what it has: a lower progress is ignored.
func lay(kind: String, spot: int, progress: float) -> void:
	var p := clampf(progress, 0.0, 1.0)
	match kind:
		"stakes":
			if _stakes:
				_stakes_p = maxf(_stakes_p, p)
		"barricade":
			if _barricade:
				_barricade_p = maxf(_barricade_p, p)
		"oil":
			if spot >= 0 and spot < _oil_p.size():
				_oil_p[spot] = maxf(_oil_p[spot], p)
				if _oil_p[spot] >= 1.0 and not _has_pot(spot) and not _pots_gone.has(spot):
					_pots.append({"at": (_spots.oil as Array)[spot], "lit": -1.0, "cast": 0, "spent": false, "idx": spot})
	_refresh()
	queue_redraw()
	if _fence != null:
		_fence.queue_redraw()


## How far the work is built (0..1; oil: the pot `spot`).
func built(kind: String, spot := 0) -> float:
	match kind:
		"stakes":
			return _stakes_p if _stakes else 0.0
		"barricade":
			return _barricade_p if _barricade else 0.0
		"oil":
			return _oil_p[spot] if spot >= 0 and spot < _oil_p.size() and not _pots_gone.has(spot) else 0.0
	return 0.0


## Crusade War 4 (Z3): the ground fell away where `gone(point) -> bool` says so: the pots over it (one that burns too), the part of the stakes row over it and a barricade with a good part of its
## length over it are taken out of the rules and out of the picture, and never built or raised again. True when anything went.
func fall(gone: Callable) -> bool:
	var went := false
	var keep: Array[Dictionary] = []
	for i in _oil_p.size():
		if not _pots_gone.has(i) and bool(gone.call((_spots.oil as Array)[i])):
			_pots_gone[i] = true
			went = true
	for pot in _pots:
		if not _pots_gone.has(int(pot.idx)):
			keep.append(pot)
	_pots = keep
	if _stakes:
		var n := stakes_in_row()
		for i in n:
			if not _row_gone.has(i) and bool(gone.call(_row_at((float(i) + 0.5) / float(n)))):
				_row_gone[i] = true
				went = true
		if _row_gone.size() == n:
			_stakes = false
	if _barricade and not _down:
		var b: PackedVector2Array = _spots.barricade
		for t: float in [0.25, 0.5, 0.75]:
			if bool(gone.call(b[0].lerp(b[1], t))):
				went = true
				_barricade = false
				_down = true
				if _fence != null:
					_fence.queue_free()
					_fence = null
				break
	if went:
		_refresh()
		queue_redraw()
	return went


## Whether the ground of a work (`spot`: the pot's number) fell away with all of it.
func has_fallen(kind: String, spot := 0) -> bool:
	match kind:
		"stakes":
			return not _row_gone.is_empty() and _row_gone.size() == stakes_in_row()
		"barricade":
			return _down and not _barricade
		"oil":
			return _pots_gone.has(spot)
	return false


## Whether the stakes row has lost its ground at share `k` of its length.
func row_gone_at(k: float) -> bool:
	return not _row_gone.is_empty() and _row_gone.has(clampi(int(k * float(stakes_in_row())), 0, stakes_in_row() - 1))


## The segments the stakes row is drawn in, and how many of them are drawn now.
func stakes_in_row() -> int:
	return maxi(roundi(Iso.ground_to_screen(_row_at(0.0)).distance_to(Iso.ground_to_screen(_row_at(1.0))) / STAKE_SEGMENT), 1)


func stakes_drawn() -> int:
	if not _stakes or _stakes_p <= 0.0:
		return 0
	var n := 0
	for i in ceili(float(stakes_in_row()) * _stakes_p - 0.0001):
		n += 0 if _row_gone.has(i) else 1
	return n


func _row_at(k: float) -> Vector2:
	var s: PackedVector2Array = _spots.stakes
	return s[0].lerp(s[1], k)


## Where the works lie (WarDeploy.work_spots): {stakes: [a, b], oil: [pots], barricade: [a, b]}.
func spots() -> Dictionary:
	return _spots


## How many strikes a barricade built to `p` takes (0 under BARRICADE_FROM): the whole one BARRICADE_STRIKES.
static func strikes_at(p: float) -> int:
	if p < BARRICADE_FROM:
		return 0
	return maxi(1, roundi(float(BARRICADE_STRIKES) * p))


## How many figures a row of stakes built to `p` strikes.
static func uses_at(p: float) -> int:
	return ceili(float(STAKE_USES) * p - 0.0001)


func _has_pot(i: int) -> bool:
	for pot in _pots:
		if int(pot.get("idx", -1)) == i:
			return true
	return false


## The strengths the progress allows, less what has been spent.
func _refresh() -> void:
	_uses = maxi(uses_at(_stakes_p) - _hits, 0) if _stakes else 0
	if _barricade and not _down:
		_strikes = maxi(strikes_at(_barricade_p) - _blows, 0)
	elif not _barricade:
		_strikes = 0
	_dress()


## What each length of the two rows shows now.
func _dress() -> void:
	if _stakes_row != null:
		var n := _stakes_row.kinds.size()
		var shown := ceili(float(n) * _stakes_p - 0.0001) if _stakes else 0
		var spent := _uses <= 0 and _hits > 0
		for i in n:
			var there := i < shown and not _row_gone.has(i)
			_stakes_row.put(i, (&"stakes_broken" if spent or _row_broken.has(i) else &"stakes") if there else &"", 0.55 if _stakes_p < 1.0 and i == shown - 1 else 1.0)
	if _bar_row != null:
		var n := _bar_row.kinds.size()
		for i in n:
			var kind := &""
			if _down:
				kind = &"bar_down" if _barricade else &""  # (nothing where the ground itself fell away)
			elif _barricade and float(i) < float(n) * _barricade_p:
				kind = &"bar" if _blows == 0 else (&"bar_hurt" if _blows > 1 or absf(float(i) - float(n - 1) * 0.5) < 1.6 else &"bar")
			elif _barricade and float(i) < float(n) * (_barricade_p + 0.34) and _barricade_p > 0.0:
				kind = &"bar_half"
			_bar_row.put(i, kind)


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


## The box round the works that slow a crusader now (without area: none does): outside it pace_mult() is 1.0 and touch() 0.
## A new way in which a work slows or hurts must be inside this box too: the director asks nothing of anybody outside it.
func slows_in() -> Rect2:
	var out := Rect2()
	if _stakes and _uses > 0:
		var s: PackedVector2Array = _spots.stakes
		out = Rect2(s[0], Vector2.ZERO).expand(s[1]).grow(STAKES_HALF_W + 0.01)
	if _barricade and _strikes > 0:
		var b: PackedVector2Array = _spots.barricade
		var box := Rect2(b[0], Vector2.ZERO).expand(b[1]).grow(BARRICADE_HALF_W + 0.01)
		out = box if not out.has_area() else out.merge(box)
	return out


## The hurt a mounted figure takes from the stakes now: STAKE_HURT once per figure on entering a standing row, with its halt set; 0 otherwise.
## The director strikes it (p.hurt(touch(p), null)).
func touch(p: Person) -> float:
	if not _stakes or _uses <= 0 or p == null or not is_instance_valid(p) or not _mounted(p):
		return 0.0
	var id := p.get_instance_id()
	if _hurt.has(id) or not _in_stakes(p.ground_pos):
		return 0.0
	_hurt[id] = true
	_hits += 1
	_uses = maxi(uses_at(_stakes_p) - _hits, 0)
	p.stun(STAKE_HALT)
	if _stakes_row != null:
		var s: PackedVector2Array = _spots.stakes
		var along := s[1] - s[0]
		_row_broken[clampi(int((p.ground_pos - s[0]).dot(along) / maxf(along.length_squared(), 0.001) * float(stakes_in_row())), 0, stakes_in_row() - 1)] = true
		_dress()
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
	_blows += 1
	_dress()
	if _fence != null:
		_fence.queue_redraw()
	if _strikes <= 0:
		_down = true
		_dress()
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
	if _row_gone.is_empty() or _seg_dist(at, s[0], s[1]) > STAKES_HALF_W:
		return _seg_dist(at, s[0], s[1]) <= STAKES_HALF_W
	var n := stakes_in_row()
	for i in n:
		if not _row_gone.has(i) and _seg_dist(at, _row_at(float(i) / float(n)), _row_at(float(i + 1) / float(n))) <= STAKES_HALF_W:
			return true
	return false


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
	if _stakes and _stakes_row == null:
		_draw_stakes()
	for pot in _pots:
		_draw_pot(pot)


func _draw_stakes() -> void:
	var s: PackedVector2Array = _spots.stakes
	var spent := _uses <= 0 and _hits > 0
	if _stakes_p <= 0.0:
		return  # nothing raised yet
	if WarFieldAtlas.has("stakes_a"):
		var a := Iso.ground_to_screen(s[0])
		var b := Iso.ground_to_screen(s[1])
		var n := stakes_in_row()
		var order: Array[int] = []
		for i in n:
			order.append(i)
		order.sort_custom(func(x: int, y: int) -> bool: return a.lerp(b, (float(x) + 0.5) / float(n)).y < a.lerp(b, (float(y) + 0.5) / float(n)).y)
		var shown := ceili(float(n) * _stakes_p - 0.0001)  # raised in stages, from the first end; the last one still going up is drawn faint
		for i in order:
			if i >= shown or _row_gone.has(i):
				continue
			var faint := _stakes_p < 1.0 and i == shown - 1
			WarFieldAtlas.draw(self, "stakes_a" if i % 2 == 0 else "stakes_b", a.lerp(b, (float(i) + 0.5) / float(n)), false,
					SPENT_TINT if spent else (Color(1.0, 1.0, 1.0, 0.55) if faint else Color.WHITE))
		return
	var m := maxi(int(s[0].distance_to(s[1]) / 0.6), 1)
	var show := ceili(float(m + 1) * _stakes_p - 0.0001)
	for i in m + 1:
		if i >= show:
			break
		if row_gone_at(float(i) / float(m)):
			continue
		var g := s[0].lerp(s[1], float(i) / float(m))
		var foot := Iso.ground_to_screen(g)
		var col := WOOD_DARK if spent else WOOD
		var grow := 1.0
		if _stakes_p < 1.0 and i == show - 1:
			grow = clampf(float(m + 1) * _stakes_p - float(show - 1), 0.3, 1.0)  # the newest stake is only part way up
		draw_line(foot, foot + Vector2(1.5, -9.0) * grow, col, 2.0)
		if grow >= 1.0:
			draw_line(foot + Vector2(1.5, -9.0), foot + Vector2(2.0, -11.0), IRON, 1.5)


func _draw_pot(pot: Dictionary) -> void:
	var foot := Iso.ground_to_screen(pot.at)
	var burning := float(pot.lit) > 0.0 and not cold
	if burning:
		_draw_burn(pot, foot)
	if WarFieldAtlas.has("oil_pot_lit"):
		# Unlit until a cast or a fire arrow lights it; lit while it burns (the wick's flame is in the sprite); a spent pot is the unlit one, scorched.
		WarFieldAtlas.draw(self, "oil_pot_lit" if burning else "oil_pot_unlit", foot, false, SPENT_TINT if bool(pot.spent) or float(pot.lit) == 0.0 or (cold and float(pot.lit) > 0.0) else Color.WHITE)
		return
	draw_rect(Rect2(foot + Vector2(-4.0, -7.0), Vector2(8.0, 7.0)), WOOD)
	draw_rect(Rect2(foot + Vector2(-4.0, -7.0), Vector2(8.0, 2.0)), PITCH)
	if burning:
		var f := 5.0 + sin(Time.get_ticks_msec() * 0.014 + foot.x) * 1.5
		draw_circle(foot + Vector2(0.0, -9.0), f, Color(FLAME, 0.85))
		draw_circle(foot + Vector2(0.0, -10.0), f * 0.55, Color(1.0, 0.9, 0.5, 0.9))


## The burning ground of a lit pot, OIL_R across (what the director's _burn_oil scorches): a glowing ring, and tongues of flame over it (a fixed spread, flickering with the clock).
func _draw_burn(pot: Dictionary, foot: Vector2) -> void:
	var ring := PackedVector2Array()
	for i in 24:
		ring.append(Iso.ground_to_screen((pot.at as Vector2) + Vector2.from_angle(TAU * float(i) / 24.0) * OIL_R))
	draw_colored_polygon(ring, Color(FLAME, 0.2))
	ring.append(ring[0])
	draw_polyline(ring, Color(FLAME, 0.6), 1.0)
	var t := float(Time.get_ticks_msec()) * 0.012
	for k in 9:
		var a := TAU * float(k) / 9.0 + 0.7
		var r := OIL_R * (0.25 + 0.7 * float((k * 5) % 9) / 9.0)
		var base := Iso.ground_to_screen((pot.at as Vector2) + Vector2.from_angle(a) * r)
		var h := 7.0 + 4.0 * sin(t + float(k) * 1.9)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-3.0, 0.0), base + Vector2(0.0, -h), base + Vector2(3.0, 0.0)]), Color(FLAME, 0.85))
		draw_colored_polygon(PackedVector2Array([base + Vector2(-1.5, 0.0), base + Vector2(0.0, -h * 0.6), base + Vector2(1.5, 0.0)]), Color(1.0, 0.9, 0.5, 0.9))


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
		var built := works._barricade_p
		var broken := works._blows > 0 or built < 1.0  # (a half-built barricade is drawn as the broken one: gaps in the planking)
		if built < WarWorks.BARRICADE_FROM:  # only the frame: three posts
			for t in [0.0, 0.5, 1.0]:
				var q := a.lerp(b, t)
				draw_line(q, q + Vector2(0.0, -6.0 * clampf(built / WarWorks.BARRICADE_FROM, 0.3, 1.0)), WarWorks.WOOD, 2.0)
			return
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
