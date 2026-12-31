class_name WarParts
extends RefCounted
## The siege engines drawn from their parts (Crusade War 4 C2, spec 7). assets/pixellab/war/parts/parts.json (cut by tools/dev/cut_engine_parts.py) lists each
## engine's body, wheels and moving parts per facing; this loads the sheets once and draws a pose: the body, then each part turned about its pivot (the log, the arm,
## the ramp), then the wheel. Where `parts.json` has no entry for an engine (or is absent) `engine()` answers {} and the engine draws today's sheet instead.
## A part's white silhouette (made here from its own pixels) is drawn over it for a hit's flash or ice, as the atlas's silhouettes are for the sheets.

const DIR := "res://assets/pixellab/war/parts/"

static var _meta := {}
static var _loaded := false
static var _off := false
static var _tex := {}
static var _sil := {}


## A test's switch: false pretends there is no parts.json (every engine falls back to its sheet).
static func set_enabled(on: bool) -> void:
	_off = not on


static func enabled() -> bool:
	return not _off


static func reload() -> void:
	_loaded = false
	_meta = {}
	_tex = {}
	_sil = {}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_meta = {}
	if not FileAccess.file_exists(DIR + "parts.json"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "parts.json"))
	if parsed is Dictionary and parsed.get("engines") is Dictionary:
		_meta = parsed.engines


## The engine's parts for `side` ("se" or "sw"): {} when there are none, else the manifest's table with `tex` and `sil` (the sheet and its silhouette) added.
static func engine(name: String, side: String) -> Dictionary:
	if _off:
		return {}
	_load()
	var e: Variant = _meta.get(name)
	if not (e is Dictionary) or not (e.get(side) is Dictionary):
		return {}
	var key := "%s_%s" % [name, side]
	if not _tex.has(key):
		var path: String = DIR + String(e[side].png)
		if not ResourceLoader.exists(path):
			_tex[key] = null
		else:
			var t: Texture2D = load(path)
			_tex[key] = t
			_sil[key] = _silhouette(t)
	if _tex[key] == null:
		return {}
	var out: Dictionary = e[side]
	if not out.has("tex"):
		out["tex"] = _tex[key]
		out["sil"] = _sil[key]
	return out


## The loose stone the loader carries, for the facing `side` ("se" or "sw"): {tex, rect (in the sheet), pivot}, or {} when there is none.
static func stone(side := "se") -> Dictionary:
	var fresh := WarEngineArt.stone(side)
	if not fresh.is_empty():
		return fresh
	var e := engine("catapult", side)
	if e.is_empty() or not (e.parts as Dictionary).has("stone"):
		return {}
	var p: Dictionary = e.parts.stone
	var r: Array = p.rect
	return {"tex": e.tex, "rect": Rect2(r[0], r[1], r[2], r[3]), "pivot": Vector2(p.pivot[0], p.pivot[1])}


## Where the crew stand (CW4 C3 art round 1), authored in screen px from the engine's foot (parts_spec.json "crew"): the `kind`'s (&"push", &"haul") `k`th point, or the `load` point, as a
## screen offset in px; Vector2.INF when the engine has no parts (the caller falls back to WarRig.crew_offset). A kind with fewer points than `k` wraps round them.
static func crew_px(name: String, side: String, kind: StringName, k: int) -> Vector2:
	if _off:
		return Vector2.INF
	_load()
	var e: Variant = _meta.get(name)
	if not (e is Dictionary) or not (e.get(side) is Dictionary):
		return Vector2.INF
	var crew: Variant = (e[side] as Dictionary).get("crew")
	if not (crew is Dictionary) or not (crew as Dictionary).has(String(kind)):
		return Vector2.INF
	var v: Variant = crew[String(kind)]
	if v is Array and (v as Array).size() > 0 and (v as Array)[0] is Array:
		var list: Array = v
		var q: Array = list[posmod(k, list.size())]
		return Vector2(q[0], q[1])
	if v is Array and (v as Array).size() == 2:
		return Vector2(v[0], v[1])
	return Vector2.INF


## How many points the engine has for `kind` (0 when none).
static func crew_count(name: String, side: String, kind: StringName) -> int:
	if _off:
		return 0
	_load()
	var e: Variant = _meta.get(name)
	if not (e is Dictionary) or not (e.get(side) is Dictionary):
		return 0
	var crew: Variant = (e[side] as Dictionary).get("crew")
	if not (crew is Dictionary) or not (crew as Dictionary).has(String(kind)):
		return 0
	var v: Variant = crew[String(kind)]
	return (v as Array).size() if v is Array and (v as Array).size() > 0 and (v as Array)[0] is Array else 1


## Where part `name`'s pivot is drawn for `pose` (the same sum WarParts.draw makes: the body's shift, the part's own offset, its attach), in screen px from the engine's foot. The pivot
## is the one point a rotation leaves alone, so it is also where a rope tied to the part stays tied.
static func part_point(e: Dictionary, pose: Dictionary, name: String) -> Vector2:
	var p: Dictionary = e.parts[name]
	var set: Array = (pose.get("parts", {}) as Dictionary).get(name, [0.0, Vector2.ZERO])
	var shift: Vector2 = pose.get("shift", Vector2.ZERO)
	return Vector2(p.attach[0], p.attach[1]) - Vector2(e.foot[0], e.foot[1]) + shift + (set[1] as Vector2)


## The rope's tied end for the engine ("crew.rope": a cell px), as a screen offset from the foot; INF when none.
static func rope_px(name: String, side: String) -> Vector2:
	if _off:
		return Vector2.INF
	_load()
	var e: Variant = _meta.get(name)
	if not (e is Dictionary) or not (e.get(side) is Dictionary):
		return Vector2.INF
	var en: Dictionary = e[side]
	var crew: Variant = en.get("crew")
	if not (crew is Dictionary) or not (crew as Dictionary).has("rope"):
		return Vector2.INF
	var r: Array = crew.rope
	return Vector2(float(r[0]) - float(en.foot[0]), float(r[1]) - float(en.foot[1]))


static func _silhouette(t: Texture2D) -> Texture2D:
	var img := t.get_image()
	if img == null:
		return t
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(img)


## The wheel's radius in px and its frame count (the strip's frames, else the steps a single wheel is turned through): [radius, n]. [0, 1] when it has no wheel.
static func wheel_spec(e: Dictionary) -> Array:
	var ws: Array = e.get("wheels", [])
	if ws.is_empty():
		return [0.0, 1]
	var w: Dictionary = ws[0]
	var frames := int(w.get("frames", 1))
	# A strip that shows a share of a turn over one loop ("turn", the catapult's quarter turn) is rolled by a wheel that much smaller: one loop = 2 pi r turn.
	return [float(w.get("radius", 5.0)) * float(w.get("turn", 1.0)), frames if frames > 1 else int(e.get("wheel_steps", 1))]


## Draws `e` (from engine()) on `ci` with its ground point at `origin`: the body, the parts in `pose.parts` ({name: [degrees, shift px]}) turned about their pivots, then
## the wheel (`pose.wheel`, a frame). A part that is a strip of frames (the catapult's arm empty / loaded, the tower's ramp) draws `pose.frames[name]` (0 when absent) and is
## never turned unless the pose gives it an angle; a `loose` part (the loader's stone) is not drawn on the engine. `pose.shift` moves everything (a jolt, a hop) and `pose.sway` (degrees) leans the whole engine about its foot. With `over` (alpha above
## 0) the silhouettes are drawn instead, in that colour.
static func draw(ci: CanvasItem, origin: Vector2, e: Dictionary, pose: Dictionary, over := Color(1, 1, 1, 0)) -> void:
	var tex: Texture2D = e.sil if over.a > 0.01 else e.tex
	var mod := over if over.a > 0.01 else Color.WHITE
	var foot := Vector2(e.foot[0], e.foot[1])
	var shift: Vector2 = pose.get("shift", Vector2.ZERO)
	var cell := Vector2(e.cell[0], e.cell[1])
	var base := Transform2D(deg_to_rad(float(pose.get("sway", 0.0))), origin)
	ci.draw_set_transform_matrix(base)
	ci.draw_texture_rect_region(tex, Rect2(-foot + shift, cell), Rect2(Vector2.ZERO, cell), mod)
	var parts: Dictionary = pose.get("parts", {})
	var frames_of: Dictionary = pose.get("frames", {})
	for name in e.parts:
		var p: Dictionary = e.parts[name]
		if p.get("loose", false):
			continue
		var set: Array = parts.get(name, [0.0, Vector2.ZERO])
		var rect: Array = p.rect
		var n := int(p.get("frames", 1))
		if n > 1:
			rect = [float(rect[0]) + float(clampi(int(frames_of.get(name, 0)), 0, n - 1)) * float(rect[2]), rect[1], rect[2], rect[3]]
		_draw_one(ci, base, tex, mod, rect, p.pivot, p.attach, -foot + shift + (set[1] as Vector2), float(set[0]))
	var ws: Array = e.get("wheels", [])
	for w: Dictionary in ws:
		var r: Array = w.rect
		var frames := int(w.get("frames", 1))
		var rect := [r[0], r[1], r[2], r[3]]
		var angle := 0.0
		if frames > 1:
			rect[0] = float(r[0]) + float(posmod(int(pose.get("wheel", 0)), frames)) * float(r[2])
		else:
			var steps := maxi(int(e.get("wheel_steps", 1)), 1)
			angle = 360.0 * float(posmod(int(pose.get("wheel", 0)), steps)) / float(steps)
		_draw_one(ci, base, tex, mod, rect, w.pivot, w.attach, -foot + shift, angle)
	ci.draw_set_transform(origin)


static func _draw_one(ci: CanvasItem, base: Transform2D, tex: Texture2D, mod: Color, rect: Array, pivot: Array, attach: Array, from: Vector2, degrees: float) -> void:
	var at := from + Vector2(attach[0], attach[1])
	ci.draw_set_transform_matrix(base * Transform2D(deg_to_rad(degrees), at))
	var pv := Vector2(pivot[0], pivot[1])
	ci.draw_texture_rect_region(tex, Rect2(-pv, Vector2(rect[2], rect[3])), Rect2(rect[0], rect[1], rect[2], rect[3]), mod)
