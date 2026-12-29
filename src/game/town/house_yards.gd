class_name HouseYards
## What the fenced plots beside the houses are used for (2026-12-29; docs/superpowers/specs/2026-12-29-lived-in-homes.md): flowers as painted,
## vegetable beds, hens with their coop, washing day, firewood. Every yard is drawn on the garden's own plot ("garden_1_3" in the decor manifest;
## tools/dev/make_yards.py), so nobody walks another way, and no two yards near each other are alike. DAY and NIGHT only. Drawing only, and no
## dice are thrown. `--yards=off`: every plot a flower garden.

## The yards by their number in the set's name; 1 is the garden itself.
const FLOWERS := 1
const BEDS := 2
const HENS := 3
const WASHING := 4
const FIREWOOD := 5
const KINDS: Array[String] = ["2", "3", "1", "4", "5"]
## What a yard draws in (px, relative to a corner of its plot): a line of washing stands higher than flowers (TownDecor.LOW_BOX).
const BOX := Rect2(-4, -18, 8, 20)

static var _on := -1
## The active city's plots: {back corner: yard}, worked out once a city.
static var _used := {}
static var _city := &""


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--yards=off" in OS.get_cmdline_user_args() else 1
	return _on == 1 and TownLook.active != Town.Look.CURRENT


## The yard of the plot at `at`, FLOWERS when it is none of the active city's gardens.
static func kind_at(at: Vector2) -> int:
	var c := City.current()
	if _city != c.id():
		_city = c.id()
		_used = {}
		var before := []
		for g in c.gardens():
			_used[_key(g.position)] = int(HouseFronts.least_worn(before, g.get_center(), KINDS))
	return _used.get(_key(at), FLOWERS)


## Whether the yard at `at` stands too high to be painted into the floor, a line of washing: spoilt, the floor would still show it (HouseMarks).
static func stands_high(at: Vector2) -> bool:
	return on() and kind_at(at) == WASHING


## The set that garden `plot` ("garden_1") draws at `at`.
static func of(plot: String, at: Vector2) -> String:
	if plot == "" or not on() or at == Vector2.INF:
		return plot
	var k := kind_at(at)
	var n := "%s_%d" % [plot, k]
	return n if k != FLOWERS and DecorSprites.manifest().has(n) else plot


static func _key(at: Vector2) -> Vector2i:
	return Vector2i((at * 100.0).round())
