class_name MeadowDetail
extends RefCounted
## What lies in the meadow outside the walls, DAY and NIGHT (docs/superpowers/specs/2026-12-28-fall-fields-market.md): haycocks and stooks
## by the fields, molehills in lines, wild flowers in drifts. Painted into the floor when the town is built, so it costs nothing afterwards,
## and nobody is stopped or hidden by it. Placed by its own hash: no dice are thrown and no other piece moves. `--meadow=off` has none.

const SHEET := preload("res://assets/town/meadow.png")
const CELL := Vector2(32, 24)
## The point a piece stands on, in its cell (tools/dev/small_decor/make_meadow.py's FOOT).
const FOOT := Vector2(15, 20)
## The cells of each kind: [first, how many].
const HAY := [0, 3]
const STOOK := [3, 2]
const MOLES := [5, 2]
## Two clumps of each of five kinds.
const FLOWERS := [7, 10]
const SALT := 911
## One drift of flowers, and one line of molehills, to so much meadow (ground units, squared).
const DRIFT_AREA := 70.0
const MOLE_AREA := 260.0

static var _city: CityDef = null
static var _spots: Array[Dictionary] = []
static var _on := -1


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--meadow=off" in OS.get_cmdline_user_args() else 1
	return _on == 1 and GroundSkin.here() and TownLook.active != Town.Look.CURRENT


## Every piece of the active city, back to front: {at (ground), cell}. Worked out once a city.
static func spots() -> Array[Dictionary]:
	var city := City.current()
	if city == _city:
		return _spots
	_city = city
	_spots = []
	var ways := GroundSkin.way_list()
	var n := 0
	# By every field, in the strip behind its far fence: a stook or a haycock at each third.
	for f: Rect2 in city.fields():
		n += 1
		for k in 3:
			var x := f.position.x + f.size.x * (0.2 + 0.3 * k + 0.1 * _r(n * 7 + k, 1))
			_place(Vector2(x, f.position.y - 0.62 - 0.25 * _r(n * 7 + k, 2)), HAY if (n + k) % 3 == 0 else STOOK, n * 5 + k, ways, 0.45)
	for b: Rect2 in city.barns():
		n += 1
		for k in 2:
			_place(b.end + Vector2(0.55 + 0.75 * k, -0.35 - 0.5 * _r(n * 3 + k, 3)), HAY, n + k, ways, 0.45)
	var fill := TownFloor._fill()
	for i in int(fill.get_area() / DRIFT_AREA):
		var c := fill.position + Vector2(_r(i, 10), _r(i, 11)) * fill.size
		for k in 7 + int(_r(i, 12) * 9.0):
			var a := TAU * _r(i * 31 + k, 13)
			var far := 1.7 * _r(i * 31 + k, 14)
			# A drift is mostly one kind of flower, as they seed themselves.
			var sort := i if _r(i * 31 + k, 15) < 0.8 else i + k
			_place(c + Vector2(cos(a) * 1.3, sin(a)) * far, FLOWERS, sort * 2 + int(_r(i * 31 + k, 16) * 1.99), ways, 0.12)
	for i in int(fill.get_area() / MOLE_AREA):
		var at := fill.position + Vector2(_r(i, 20), _r(i, 21)) * fill.size
		var way := TAU * _r(i, 22)
		for k in 3 + int(_r(i, 23) * 4.0):
			_place(at, MOLES, i + k, ways, 0.2)
			way += (_r(i * 17 + k, 24) - 0.5) * 1.8
			at += Vector2(cos(way), sin(way)) * (0.55 + 0.5 * _r(i * 17 + k, 25))
	_spots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.x + a.at.y < b.at.x + b.at.y)
	return _spots


static func paint(ci: CanvasItem) -> void:
	for s in spots():
		ci.draw_texture_rect_region(SHEET, Rect2(Iso.ground_to_screen(s.at).round() - FOOT, CELL), Rect2(Vector2(CELL.x * s.cell, 0), CELL))


static func _r(i: int, salt: int) -> float:
	return ArtKit.hash01(i * 7919 + 13, SALT + salt)


static func _place(g: Vector2, kind: Array, pick: int, ways: Array, clear: float) -> void:
	if is_open(g, ways, clear):
		_spots.append({"at": g, "cell": int(kind[0]) + posmod(pick, int(kind[1]))})


## Whether `g` is open meadow outside the walls: no water, road, path, field, building or wood within `clear`.
static func is_open(g: Vector2, ways: Array, clear: float) -> bool:
	var city := City.current()
	if not TownFloor._fill().has_point(g) or city.town().grow(1.2).has_point(g) or TownFloor._paved(g) or TownFloor._forest(g):
		return false
	if TownFloor.wet(g) or TownFloor.on_outcrop(g) or TownFall.on_face(g):
		return false
	for r: Rect2 in TownFloor._geo().rivers:
		if r.grow(0.3 + clear).has_point(g):
			return false
	for r: Rect2 in city.fields():
		if r.grow(0.15 + clear).has_point(g):
			return false
	for r: Rect2 in city.blockers() + city.barns():
		if r.grow(clear).has_point(g):
			return false
	for w: Array in ways:
		if Geometry2D.get_closest_point_to_segment(g, w[0], w[1]).distance_to(g) < float(w[2]) + clear:
			return false
	return true
