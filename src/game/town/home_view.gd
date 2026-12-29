class_name HomeView
## Trees that frame homes (docs/superpowers/specs/2026-12-29-homes-in-use.md): a tree inside the walls that would stand before a house's door or a
## yard is moved along the wall it grows by, or is another tree: a slim one, a high crown, a bush where nothing else will do. Only the small trees
## behind the houses move, and they have no rules; the town's own trees (Structure.Kind.TREE) stay on their spot, as high as they were for
## everything that asks, and only wear another picture. The same spot and picture always give the same answer. DAY and NIGHT. `--trees=old`: every tree as before.

const SHAPES := "res://assets/pixellab/decor/tree_shapes.json"
const HOUSE_SHAPES := "res://assets/pixellab/decor/house_shapes.json"
const STEP := 4.0
## A house stands on a fraction of a pixel, so a point on a whole-pixel edge of its shape comes out a hair to either side: this much counts as on it.
const HAIR := 0.01
## A tree may cover so much of the doors and yards behind it, summed over them; one that covers more is looked at.
const ENOUGH := 0.18
## Where nothing covers less than this, a bush.
const TOO_MUCH := 0.34
const ALONG := [0.5, 0.3, 0.7, 0.12, 0.88]
## The town's own trees: those of the greens, and those between the houses.
const BIG: Array[String] = ["tree", "oak"]

static var _on := -1
static var _shapes := {}
static var _house_shapes := {}
static var _city: CityDef = null
## The active city's doors and yards: [points on the screen, the y they are sorted by, their box].
static var _seen: Array = []
## [the picture dealt to a town tree, its spot] -> the one it wears.
static var _worn := {}


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--trees=old" in OS.get_cmdline_user_args() else 1
	return _on == 1 and TownLook.active != Town.Look.CURRENT


static func shape(set_name: String) -> Array:
	if _shapes.is_empty() and FileAccess.file_exists(SHAPES):
		_shapes = JSON.parse_string(FileAccess.get_file_as_string(SHAPES))
	return _shapes.get(set_name, [])


## Whether the picture of what stands on `s` covers the point `p` of the screen; true also inside the plain outline of one that has no picture.
static func hides(s: Structure, p: Vector2) -> bool:
	if _house_shapes.is_empty() and FileAccess.file_exists(HOUSE_SHAPES):
		_house_shapes = JSON.parse_string(FileAccess.get_file_as_string(HOUSE_SHAPES))
	var n: String = s.sprite.get("name", "")
	var rows: Array = _house_shapes.get(n, shape(n))
	if rows.is_empty():
		return s.height > 0.0 and Geometry2D.is_point_in_polygon(p, TownDecor._silhouette(s.footprint, s.height))
	var foot := Iso.ground_to_screen(s.footprint.end)
	var i := int(floorf((p.y - foot.y - float(rows[0][0]) + HAIR) / STEP))
	var x := (foot.x - p.x) if s.sprite.get("mirror", false) else (p.x - foot.x)
	return i >= 0 and i < rows.size() and x >= float(rows[i][1]) - HAIR and x < float(rows[i][2]) - HAIR


## The doors, as they are painted, and the yards of the active city.
static func seen() -> Array:
	if _city == City.current():
		return _seen
	_city = City.current()
	_seen = []
	_worn = {}
	for h in _city.houses():
		var foot := Iso.ground_to_screen(HouseDoors.at(h))
		var slope := -0.5 if HouseDoors.in_side(h) else 0.5
		var pts := PackedVector2Array()
		for x: float in [-5.0, -1.5, 1.5, 5.0]:
			for up: float in [1.0, 5.0, 9.0, 13.0, 17.0]:
				pts.append(foot + Vector2(x, x * slope - up))
		_seen.append([pts, foot.y, _box(pts)])
	for g in _city.gardens():
		var pts := PackedVector2Array()
		for u: float in [0.1, 0.3, 0.5, 0.7, 0.9]:
			for v: float in [0.15, 0.5, 0.85]:
				pts.append(Iso.ground_to_screen(g.position + Vector2(u, v) * g.size) - Vector2(0.0, 4.0))
		_seen.append([pts, Iso.ground_to_screen(g.get_center()).y, _box(pts)])
	return _seen


static func _box(pts: PackedVector2Array) -> Rect2:
	var b := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		b = b.expand(p)
	return b


## How much of the doors and yards behind it the tree `set_name` covers with its foot at `at` (screen): the shares of each, summed.
static func covers(set_name: String, at: Vector2) -> float:
	var rows := shape(set_name)
	if rows.is_empty():
		return 0.0
	var top := float(rows[0][0])
	var box := Rect2(at.x - 34.0, at.y + top, 68.0, 6.0 - top)
	var sum := 0.0
	for one: Array in seen():
		if at.y <= float(one[1]) or not box.intersects(one[2]):
			continue
		var hid := 0
		for p: Vector2 in one[0]:
			var i := int(floorf((p.y - at.y - top) / STEP))
			if i >= 0 and i < rows.size() and p.x >= at.x + float(rows[i][1]) and p.x < at.x + float(rows[i][2]):
				hid += 1
		sum += float(hid) / (one[0] as PackedVector2Array).size()
	return sum


static func _small(d: Dictionary, kind: int) -> String:
	var base := "town_pine" if kind == Decor.Kind.PINE else "town_oak"
	var v := DecorSprites.variants(base)
	return "" if v.is_empty() else "%s_%d" % [base, v[ArtKit.pick(d.seed, DecorSprites.SALT_TREE, v.size())]]


## Moves or changes the small trees of `out` (TownDecor.spots()) that stand before a home; every piece keeps its place in the list and its seed.
static func clear(out: Array[Dictionary], solid: Array[Rect2]) -> void:
	if not on():
		return
	var houses := City.current().houses()
	for d in out:
		if not d.kind in [Decor.Kind.OAK, Decor.Kind.PINE] or (d.size as Vector2).x <= 0.0 or not TownDecor._walled(d.at, 0.0):
			continue
		var least := covers(_small(d, d.kind), Iso.ground_to_screen(d.at))
		if least <= ENOUGH:
			continue
		var best := [d.at, d.kind]
		var host := Rect2()
		for h in houses:
			if h.grow(0.2).has_point(d.at):
				host = h
		for kind: int in [d.kind, Decor.Kind.PINE if d.kind == Decor.Kind.OAK else Decor.Kind.OAK]:
			var n := _small(d, kind)
			for g in _round(host, d.at):
				if g != d.at and not _may(out, d, g, solid):
					continue
				var c := covers(n, Iso.ground_to_screen(g))
				if c < least - 0.02:
					least = c
					best = [g, kind]
				if least <= ENOUGH:
					break
			if least <= ENOUGH:
				break
		if least > TOO_MUCH:
			d.kind = Decor.Kind.BUSH
			d.size = Vector2.ZERO
		else:
			d.at = best[0]
			d.kind = best[1]


## Where a tree may grow by the two back walls of `host`, its own spot first.
static func _round(host: Rect2, own: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array([own])
	if host.has_area():
		for t: float in ALONG:
			pts.append(Vector2(host.position.x + host.size.x * t, host.position.y - 0.12))
			pts.append(Vector2(host.position.x - 0.12, host.position.y + host.size.y * t))
	return pts


## As TownDecor._houses() asks before it plants one: where nobody walks, in no building, clear of the other pieces.
static func _may(out: Array[Dictionary], d: Dictionary, g: Vector2, solid: Array[Rect2]) -> bool:
	if not TownDecor.blocked(g, solid) or TownDecor._inside_any(g, solid):
		return false
	for o in out:
		if not is_same(o, d) and (o.at as Vector2).distance_to(g) < 0.4:
			return false
	return true


## The picture of the town's tree that stands in the middle of `on_ground` and was dealt `set_name`: that one, or, where it would stand before a home,
## the first of the others, from its own number on, that leaves the home in sight; else the one that covers least.
static func tree(set_name: String, on_ground: Rect2) -> String:
	var base := set_name.get_slice("_", 0)
	if not on() or not base in BIG:
		return set_name
	seen()  # (another city: _worn begins anew)
	var key := [set_name, Vector2i((on_ground.get_center() * 100.0).round())]
	if _worn.has(key):
		return _worn[key]
	var foot := Iso.ground_to_screen(on_ground.end)
	var least := covers(set_name, foot)
	var best := set_name
	if least > ENOUGH:
		var all := SpriteArt.variants(base).map(func(n: int) -> String: return "%s_%d" % [base, n])
		var from := maxi(all.find(set_name), 0)
		for i in range(1, all.size()):
			var n: String = all[(from + i) % all.size()]
			var c := covers(n, foot)
			if c < least - 0.02:
				least = c
				best = n
			if least <= ENOUGH:
				break
	_worn[key] = best
	return best
