class_name HouseFronts
## The Capital's rows of houses, no two neighbours alike (2026-12-29; docs/superpowers/specs/2026-12-29-capital-house-rows.md): each painted
## house has other fronts of its own size, "<set>_<n>" in the sprite manifest (a storey taller or lower, another plaster, roof and awning;
## tools/dev/make_row_fronts.py), and every plot takes the one its neighbours wear least. DAY and NIGHT only. Drawing only: the plot, its footprint, its
## height in the rules, its health and its doors are the plain house's, and no dice are thrown. `--fronts=off`: every house as it was painted.

## How far a plot looks for neighbours, in units.
const NEAR := 4.5

static var _on := -1
## The active city's plots: {front corner: set name}, worked out once a city.
static var _worn := {}
static var _city := &""


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--fronts=off" in OS.get_cmdline_user_args() else 1
	return _on == 1


## The set the plot `r` of painted house `set_name` draws: the house itself, or one of its fronts.
static func of(set_name: String, r: Rect2) -> String:
	if not on() or TownLook.active == Town.Look.CURRENT or SpriteArt.variants(set_name).is_empty():
		return set_name
	var c := City.current()
	if _city != c.id():
		_city = c.id()
		_worn = _deal(c.structures())
	return _worn.get(_key(r), set_name)


## The painted house a front belongs to ("gpt_patrician_2": "gpt_patrician"), or the name as it is.
static func house_of(n: String) -> String:
	var cut := n.rfind("_")
	if n.begins_with("gpt_") and cut > 4 and n.substr(cut + 1).is_valid_int():
		return n.substr(0, cut)
	return n


static func _key(r: Rect2) -> Vector2i:
	return Vector2i((r.end * 100.0).round())


## Goes through the plots of each painted house in the city's order; each takes the front the plots around it wear least (the nearer, the
## more it counts), then the one worn least in the whole town.
static func _deal(plots: Array[Dictionary]) -> Dictionary:
	var out := {}
	var done := {}  # painted house: [[centre, front], ...]
	for d in plots:
		if d.get("role", &"") != CapitalPlots.ROLE:
			continue
		var house := String(d.tag)
		var kinds := [house]
		for n: int in SpriteArt.variants(house):
			kinds.append("%s_%d" % [house, n])
		if kinds.size() < 2:
			continue
		var r: Rect2 = d.rect
		out[_key(r)] = least_worn(done.get_or_add(house, []), r.get_center(), kinds)
	return out


## The one of `kinds` that is worn least round `at`, and then in the whole town; `before` holds [place, kind] of all dealt so far and gets this one.
static func least_worn(before: Array, at: Vector2, kinds: Array) -> String:
	var best := ""
	var least := INF
	for k: String in kinds:
		var worn := 0.0
		for b: Array in before:
			if b[1] == k:
				worn += 0.01 + maxf(0.0, NEAR - at.distance_to(b[0]))
		if worn < least - 0.0001:
			least = worn
			best = k
	before.append([at, best])
	return best
