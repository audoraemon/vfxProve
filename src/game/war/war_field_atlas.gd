class_name WarFieldAtlas
extends RefCounted
## The War Field's sprites in ONE texture (tools/dev/make_warfield_atlas.py): the town's own trees, bushes, rocks, fence and reeds, the Citadel's wall,
## tower and gate, and the war props made for the field (Halcyon's pavilions, standard and armoury rack, our militia's tents, the camp fire). The whole
## field's art therefore draws from one texture and batches however its pieces sort. A sprite is {rect (in the atlas), anchor (its foot, sprite pixels)}.
## The JSON is read with FileAccess: an exported build must include *.json in its export filter (as the decor manifest does).

const PNG := "res://assets/pixellab/warfield/atlas.png"
const MAP := "res://assets/pixellab/warfield/atlas.json"

static var _tex: Texture2D
static var _map := {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if ResourceLoader.exists(PNG):
		_tex = load(PNG)
	if FileAccess.file_exists(MAP):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP))
		if parsed is Dictionary:
			_map = parsed


static func texture() -> Texture2D:
	_load()
	return _tex


static func has(n: String) -> bool:
	_load()
	return _map.has(n)


## Whether `n` is the finished art of its own and not a stand-in (WarFieldDressing.STAND_IN).
static func has_own(n: String) -> bool:
	return has(n)


## Whether `n` draws as something: its own art or its stand-in's.
static func can_draw(n: String) -> bool:
	return has(n) or (WarFieldDressing.STAND_IN.has(n) and has(String(WarFieldDressing.STAND_IN[n])))


static func names() -> Array:
	_load()
	return _map.keys()


## The sprite's rect in the atlas.
static func rect(n: String) -> Rect2:
	_load()
	var r: Array = _map[n].rect
	return Rect2(r[0], r[1], r[2], r[3])


## The sprite's foot (anchor) in its own pixels.
static func anchor(n: String) -> Vector2:
	_load()
	var a: Array = _map[n].anchor
	return Vector2(a[0], a[1])


## Where a house's smoke leaves it, in its own pixels (INF: it has no chimney).
static func chimney(n: String) -> Vector2:
	_load()
	if not _map.has(n) or not (_map[n] as Dictionary).has("chimney"):
		return Vector2.INF
	var c: Array = _map[n].chimney
	return Vector2(c[0], c[1])


## A named point of sprite `n` ("flame", "plate"), from its foot (px).
static func has_point(n: String, what: String) -> bool:
	_load()
	return _map.has(n) and (_map[n] as Dictionary).has(what)


static func point(n: String, what: String) -> Vector2:
	if not has_point(n, what):
		return Vector2.ZERO
	var p: Array = _map[n][what]
	return Vector2(p[0], p[1]) - anchor(n)


## Draws sprite `n` with its foot at screen point `at` on `ci`; `flip` mirrors it about the foot (a negative width flips the picture and draws it from
## its position to the right, so the rect starts at the mirrored left edge).
static func draw(ci: CanvasItem, n: String, at: Vector2, flip := false, mod := Color.WHITE) -> void:
	_load()
	if _tex == null:
		return
	if not _map.has(n):
		# a name whose art has not landed draws through its stand-in from the existing atlas (CW3-14)
		n = String(WarFieldDressing.STAND_IN.get(n, ""))
		if not _map.has(n):
			return
	var src := rect(n)
	var a := anchor(n)
	var dst := Rect2(Vector2(at.x + a.x - src.size.x, at.y - a.y), Vector2(-src.size.x, src.size.y)) if flip else Rect2(at - a, src.size)
	ci.draw_texture_rect_region(_tex, dst, src, mod)
