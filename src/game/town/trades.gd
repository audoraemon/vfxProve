class_name Trades
extends RefCounted
## The market's trades (docs/superpowers/specs/2027-01-01-lively-town.md): every stall sells its own wares, so whoever leaves it carries those home
## (Loads), and whoever works there stands behind its counter (HouseChores). The stalls' pictures are stall_1 to stall_12; which one a stall wears goes
## by its place in the city's list (SpriteArt.stall_no()), so all of this reads the layout only.

const TABLE := "res://assets/pixellab/town_life/manifest.json"
## What is bought at each of the twelve (PeopleArt.LOADS), and the name of the trade.
const WARES := {
	1: [&"greens"], 2: [&"fish"], 3: [&"bread"], 4: [&"meat"], 5: [&"cloth"], 6: [&"pots", &"jug"],
	7: [&"jug", &"greens"], 8: [&"covered", &"jug"], 9: [&"apples"], 10: [&"pots", &"sack"], 11: [&"sack", &"cloth"], 12: [&"jug", &"covered"]}
const NAMES := {
	1: "greengrocer", 2: "fishmonger", 3: "baker", 4: "butcher", 5: "cloth merchant", 6: "potter",
	7: "herbs", 8: "cheese", 9: "fruit", 10: "smith's wares", 11: "leather", 12: "honey and candles"}
## Where the seller stands at each, from the stall's far corner in units: where the most of head and shoulders shows between canopy and wares; and where buyers do, from the middle of its front (TownLayout.anchors()).
const SPOTS := {
	1: Vector2(0.24, 0.46), 2: Vector2(0.38, 0.42), 3: Vector2(0.16, 0.32), 4: Vector2(0.46, 0.42), 5: Vector2(0.26, 0.42), 6: Vector2(0.38, 0.34),
	7: Vector2(0.22, 0.38), 8: Vector2(0.42, 0.40), 9: Vector2(0.16, 0.32), 10: Vector2(0.48, 0.42), 11: Vector2(0.40, 0.40), 12: Vector2(0.24, 0.38)}
const FRONT := 0.3
## The way round to it from the front: past the stall's open left end, so far beside it.
const BESIDE := 0.15
## A buyer's place is snapped to the crowd's grid: this near to it is still the same stall.
const NEAR := 0.7

static var _windows := {}
static var _read := false


## Whether this stall has a counter to stand behind: one of the city's own, its long side to the buyers.
static func has_counter(s: Structure) -> bool:
	return is_instance_valid(s) and s.kind == Structure.Kind.MARKET_STALL and not s.destroyed and s.footprint.size.x > s.footprint.size.y \
		and s.footprint in City.current().stalls() and not window(SpriteArt.stall_no(s)).is_empty()


static func spot(s: Structure) -> Vector2:
	return s.footprint.position + (SPOTS.get(SpriteArt.stall_no(s), SPOTS[1]) as Vector2)


static func front(s: Structure) -> Vector2:
	return Vector2(s.footprint.get_center().x, s.footprint.end.y + FRONT)


## The turns on the way from the front to the seller's place.
static func way(s: Structure) -> PackedVector2Array:
	var x := s.footprint.position.x - BESIDE
	return PackedVector2Array([Vector2(x, s.footprint.end.y + 0.12), Vector2(x, spot(s).y)])


## What is sold where a buyer stands at `at` (empty: no stall there, or one in the old art).
static func wares_at(at: Vector2) -> Array:
	var stalls := City.current().stalls()
	var best := -1
	var near := NEAR * NEAR
	for i in stalls.size():
		var d := at.distance_squared_to(Vector2(stalls[i].get_center().x, stalls[i].end.y + FRONT))
		if d < near:
			near = d
			best = i
	return WARES.get(SpriteArt.stall_no_at(best), []) if best >= 0 else []


## What a stall of picture `no` leaves open between its canopy and its wares: {x: the first column, rows: [top, bottom] of each (as Vector2)}, in pixels
## from its near corner on the ground. {} when there is no such picture.
static func window(no: int) -> Dictionary:
	if not _read:
		_read = true
		var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE)) if FileAccess.file_exists(TABLE) else {}
		var stalls: Dictionary = table.get("stalls", {})
		for key: String in stalls:
			var rows := PackedVector2Array()
			for r: Array in stalls[key].rows:
				rows.append(Vector2(r[0], r[1]))
			_windows[int(key)] = {"x": int(stalls[key].x), "rows": rows}
	return _windows.get(no, {}) if SpriteArt.on() else {}
