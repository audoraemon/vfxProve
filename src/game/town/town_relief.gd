class_name TownRelief
extends Node
## NIGHT's lamplight with a direction (docs/superpowers/specs/2026-12-27-real-light-and-water.md). Every standing building's light
## is worked out pixel by pixel from the lamps round it and the way each wall faces (its face map: tools/dev/face_maps.py) and
## kept in one atlas (relief_bake.gdshader). The light map (TownPools) lays each building's own light over the ground's pools,
## back to front, in one draw call: a wall turned to a lamp glows, its neighbour round the corner stays in the moonlight.
## A lamp here is a pool of TownPools (the same index). When one goes out, comes back or dims, only the buildings it reaches are
## worked out again. Drawing only: nothing the town does reads it. `--real-light=off` (and any look but NIGHT) has none.

## Its light changed: the light map is to be drawn again (TownPools.touch()).
signal changed

const FACES := "res://assets/pixellab/faces/"
const ATLAS_W := 2048
const PAD := 2
## A lamp reaches this much further up a wall than its pool on the ground, and burns this high at least (ground units).
const REACH := 2.3
const LOW := 0.42
const POWER := 1.9
const MAX_LAMPS := 16
## Screen px of one ground unit of height (face_light.gdshaderinc's TALL).
const TALL := 38.0
## A lamp's strength must change by this share before its buildings are worked out again.
const SHARE_STEP := 0.03
## Pieces are looked up by columns of the screen this wide (px).
const COLUMN := 128.0

## The fires painted into a building's art: set -> [px in the art, where ("wall" on the left wall, "right" on the right one, "top" over
## the middle, or a roof's own spot: ground units from the front corner), strength].
const PAINTED := {"town_gate": [[Vector2(19, 79), "wall", 0.85], [Vector2(54, 96), "wall", 0.85]],
	"town_tower": [[Vector2(60, 30), "top", 1.3]], "town_tower_corner": [[Vector2(74, 38), "top", 1.3]],
	"citadel_tower": [[Vector2(50, 12), "top", 1.0]], "smithy": [[Vector2(47, 81), "wall", 0.8]], "barracks": [[Vector2(190, 115), "right", 0.8]],
	"citadel_keep": [[Vector2(69, 69), Vector2(-0.22, -0.22), 1.0], [Vector2(19, 44), Vector2(-1.78, -0.22), 1.0],
		[Vector2(119, 44), Vector2(-0.22, -1.78), 1.0], [Vector2(69, 19), Vector2(-1.78, -1.78), 1.0]],
	"citadel_gate": [[Vector2(37, 55), "wall", 0.7], [Vector2(64, 68), "wall", 0.7]],
	"gpt_barbican": [[Vector2(40, 84), "wall", 0.8], [Vector2(70, 98), "wall", 0.8]],
	"gpt_districtgate": [[Vector2(49, 64), "wall", 0.6], [Vector2(81, 77), "right", 0.7]], "gpt_drawbridge": [[Vector2(57, 78), "wall", 0.6]],
	"gpt_glassworks": [[Vector2(85, 74), "wall", 0.8]], "gpt_bathhouse": [[Vector2(96, 78), "right", 0.6]],
	"gpt_bakery": [[Vector2(76, 60), "right", 0.6]], "gpt_potter": [[Vector2(69, 68), "right", 0.5]], "gpt_alleysteps": [[Vector2(20, 37), "wall", 0.5]]}
## Flat tops: set (its name's start, the longest first) -> how high its deck lies over its foot (px): a fire on it lights the stones round it.
const DECKS := {"town_tower_corner": 76.0, "bridge_stone": 17.0, "town_postern": 30.0, "town_tower": 103.0, "town_gate": 56.0, "town_wall": 30.0, "citadel_keep": 99.0,
	"citadel_tower": 73.0, "field_": 3.0, "dock": 3.0}

## Off for the tests that want the old light (and `--real-light=off`).
static var enabled := true
static var _read := false
static var _off := false
static var _faces := {}

## Per building or card: {s: the Structure or Decor, rect: its place on screen (world px), uv: its place in the atlas (px), y: its
## front corner's, near: its lamps' indices, quad: its piece of the atlas, state: the still it was worked out from, ...}.
var pieces: Array[Dictionary] = []
var atlas: SubViewport
## How many times pieces were worked out again (for tests).
var rebakes := 0
var _env: EnvironmentField
var _lamps: Array[Dictionary] = []
## Lamp index -> the pieces it lights; instance id -> its piece.
var _by_lamp := {}
var _of := {}
## Pieces to work out again, and those handed to the atlas but not drawn yet (a minimised window draws nothing).
var _dirty := {}
var _pending := {}
## Pieces that were hit: their stills are looked at again next frame (a blow is told before it cracks the walls).
var _hit := {}
var _canvas: Lights


static func on() -> bool:
	if not _read:
		_read = true
		_off = "--real-light=off" in OS.get_cmdline_user_args()
	return enabled and not _off


## Set `n`'s face map, or null.
static func face_of(n: String) -> Texture2D:
	if not _faces.has(n):
		_faces[n] = load(FACES + n + ".png") if ResourceLoader.exists(FACES + n + ".png") else null
	return _faces[n]


## How high set `n`'s flat top lies over its foot (px), 0 for a roof.
static func deck_of(n: String) -> float:
	for k: String in DECKS:
		if n.begins_with(k):
			return DECKS[k]
	return 0.0


## A light for every painted fire and every flame a building keeps over its sprite (the bridge's and the walls' torches), as
## TownPools.pools_for() lists them. `aloft`: it burns on a roof, so no pool lies on the ground under it.
static func flames(env: EnvironmentField) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in env.structures():
		if not is_instance_valid(s) or s.destroyed or s.sprite.is_empty():
			continue
		var at := Iso.ground_to_screen(s.footprint.end)
		var n := String(s.sprite.name)
		var key := "town_tower_corner" if n.begins_with("town_tower_corner") else ("town_tower" if n.begins_with("town_tower") else n)
		for f: Array in PAINTED.get(key, []):
			var d: Vector2 = f[0] - s.sprite.anchor
			var side: String = f[1] if f[1] is String else "roof"
			var spot: Vector2 = f[1] if f[1] is Vector2 else Vector2.ZERO
			if s.sprite.mirror:
				d.x = -d.x
				side = {"wall": "right", "right": "wall"}.get(side, side)
				spot = Vector2(spot.y, spot.x)
			var g := s.footprint.end + spot
			if side == "roof":
				pass
			elif side == "wall":
				g += Vector2(d.x / 32.0, 0.22)
			elif side == "right":
				g += Vector2(0.22, -d.x / 32.0)
			else:
				g = s.footprint.get_center()
			out.append({"pos": at + d, "radius": 62.0, "color": Structure.TORCH_LIGHT, "flicker": 1.0, "alpha": f[2], "g": g,
				"aloft": side in ["top", "roof"], "structure": s})
		if s.kind == Structure.Kind.BRIDGE or s.art.get("torch", false):
			for t: Vector2 in s._flame_tips():
				out.append({"pos": at + t, "radius": 52.0, "color": Structure.TORCH_LIGHT, "flicker": 1.0, "alpha": 0.8,
					"g": Iso.screen_to_ground(at + t + Vector2(0, 26 if s.kind == Structure.Kind.BRIDGE else 22)), "aloft": false, "structure": s})
	return out


## `pools`: TownPools.pools_for(town), a lamp each.
func setup(town: Town, pools: Array[Dictionary]) -> TownRelief:
	name = "Relief"
	_env = town._env
	for p in pools:
		var g: Vector2 = p.g
		var up := maxf((Iso.ground_to_screen(g).y - (p.pos as Vector2).y) / TALL + (0.45 if p.get("aloft", false) else 0.12), LOW)
		_lamps.append({"at": Vector3(g.x, g.y, up), "reach": float(p.radius) / 45.25 * REACH,
			"power": float(p.get("alpha", TownPools.TORCH_ALPHA)) * POWER, "share": 1.0})
	atlas = SubViewport.new()
	atlas.name = "ReliefAtlas"
	atlas.disable_3d = true
	atlas.transparent_bg = true
	atlas.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	atlas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(atlas)
	_gather(town)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/town/relief_light.gdshader")
	mat.set_shader_parameter("atlas", atlas.get_texture())
	_canvas = Lights.new()
	_canvas.name = "ReliefLights"
	_canvas.relief = self
	_canvas.material = mat
	_env.structure_hit.connect(_on_hit)
	_env.structure_restored.connect(_on_restored)
	_env.decor_removed.connect(_on_decor_removed)
	return self


func _gather(town: Town) -> void:
	var todo: Array[Dictionary] = []
	var columns := {}
	for s in _env.structures():
		var d := _piece(s)
		if d.is_empty():
			continue
		todo.append(d)
		if not d.flat:
			for c in _columns(d.rect):
				if not columns.has(c):
					columns[c] = []
				columns[c].append(d)
	# What stands in front of a building (a tree by a tower) has its own light, or it would wear the wall's behind it.
	for d in _env.decor():
		var c := _card(d, columns)
		if not c.is_empty():
			todo.append(c)
			d.fell.connect(redraw)
	todo.sort_custom(func(a, b): return a.src.size.y > b.src.size.y)
	var at := Vector2(PAD, PAD)
	var row := 0.0
	for d in todo:
		var sz := (d.src.size as Vector2).ceil()
		if at.x + sz.x + PAD * 2 > ATLAS_W:
			at = Vector2(PAD, at.y + row + PAD)
			row = 0.0
		d["uv"] = Rect2(at, d.src.size)
		at.x += sz.x + PAD
		row = maxf(row, sz.y)
	atlas.size = Vector2i(ATLAS_W, maxi(int(at.y + row + PAD), 2))
	todo.sort_custom(func(a, b): return a.y < b.y if a.flat == b.flat else a.flat)
	pieces = todo
	for i in pieces.size():
		_make(i)
		_of[pieces[i].s.get_instance_id()] = i
		_dirty[i] = true


static func _columns(r: Rect2) -> Array:
	return range(floori(r.position.x / COLUMN), floori(r.end.x / COLUMN) + 1)


## A standing building's place on screen and in its art, or {}.
func _piece(s: Structure) -> Dictionary:
	if not is_instance_valid(s) or s.destroyed or s.kind == Structure.Kind.FARM_FIELD or s.sprite.is_empty() or s.sprite.has("fit"):
		return {}
	var sp: Dictionary = s.sprite
	var face := face_of(sp.name)
	if face == null:
		return {}
	var state := s.sprite_state()
	var region: Rect2 = sp.get("region", Rect2())
	var src := region if region.has_area() else Rect2(Vector2.ZERO, sp.size)
	var m := -1.0 if sp.mirror else 1.0
	var at := Iso.ground_to_screen(s.footprint.end)
	var tl := src.position - (sp.anchor as Vector2)
	return {"s": s, "src": src, "face": face, "art": sp.stills.get(state, sp.stills[&"intact"]), "anchor": sp.anchor, "mirror": m,
		"run": region.has_area(), "rect": Rect2(at + (tl if m > 0.0 else Vector2(-tl.x - src.size.x, tl.y)), src.size), "y": at.y,
		"flat": s.z_index < 0, "name": sp.name, "state": state}


## A piece of decor that stands in front of a building in `columns`, or {}: an upright card with its own art's shape.
func _card(d: Decor, columns: Dictionary) -> Dictionary:
	if not is_instance_valid(d) or d.down or d.kind in Decor.ON_WATER or d.kind in DecorSprites.RUNS:
		return {}
	var art := {}
	if d.kind in [Decor.Kind.OAK, Decor.Kind.PINE]:
		art = DecorSprites.tree_set(d.kind, d.seed_value, d.size.y)
	else:
		var n := DecorSprites.name_for(d.kind, d.seed_value, d.size, d.at)
		art = DecorSprites.decor_set(n) if n != "" else {}
	if art.is_empty():
		return {}
	var sc := ArtTuning.scale(d.tuning_key()) * d.scale_mul
	var at := Iso.ground_to_screen(d.at)
	var m := -1.0 if DecorSprites.flipped(d.kind, d.seed_value) else 1.0
	var tl: Vector2 = -(art.anchor as Vector2)
	var rect := Rect2(at + (tl if m > 0.0 else Vector2(-tl.x - art.size.x, tl.y)) * sc, art.size * sc)
	for c in _columns(rect):
		for w: Dictionary in columns.get(c, []):
			if w.y < at.y and (w.rect as Rect2).intersects(rect):
				return {"s": d, "src": Rect2(Vector2.ZERO, art.size), "face": null, "art": art.tex, "whole": (art.tex as Texture2D).get_size() * (art.size as Vector2) / (art.px as Vector2),
					"anchor": art.anchor, "mirror": m,
					"run": false, "rect": rect, "y": at.y, "flat": false, "name": "", "state": &"intact"}
	return {}


## Piece i's quad in the atlas, with the lamps that reach it.
func _make(i: int) -> void:
	var d := pieces[i]
	var s = d.s
	var foot := Rect2(s.at, Vector2.ZERO) if s is Decor else (s as Structure).footprint
	var box: Vector2 = (d.src.size as Vector2).ceil() + Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/town/relief_bake.gdshader")
	for k: String in ["art", "face", "anchor", "mirror", "run"]:
		mat.set_shader_parameter(k, d[k])
	mat.set_shader_parameter("tex_size", d.get("whole", (d.art as Texture2D).get_size()))
	mat.set_shader_parameter("src_at", d.src.position)
	mat.set_shader_parameter("src_size", box)
	mat.set_shader_parameter("corner", foot.end)
	mat.set_shader_parameter("fp", foot.size)
	mat.set_shader_parameter("card", s is Decor)
	mat.set_shader_parameter("deck", deck_of(d.name))
	# The lamps in reach, the strongest here first.
	var near := []
	for l in _lamps.size():
		var lamp := _lamps[l]
		var g := Vector2(lamp.at.x, lamp.at.y)
		var off := g.distance_to(g.clamp(foot.position, foot.end))
		if off < lamp.reach:
			near.append([lamp.power * lamp.reach - off, l])
	near.sort_custom(func(a, b): return a[0] > b[0])
	near = near.slice(0, MAX_LAMPS)
	var at := PackedVector4Array()
	var which := PackedInt32Array()
	for n in near:
		var lamp := _lamps[n[1]]
		at.append(Vector4(lamp.at.x, lamp.at.y, lamp.at.z, lamp.reach))
		which.append(n[1])
		if not _by_lamp.has(n[1]):
			_by_lamp[n[1]] = PackedInt32Array()
		_by_lamp[n[1]].append(i)
	at.resize(MAX_LAMPS)
	mat.set_shader_parameter("count", which.size())
	mat.set_shader_parameter("lamp", at)
	var q := Quad.new()
	q.box = Rect2(Vector2.ZERO, box)
	q.position = d.uv.position
	q.material = mat
	q.visible = false
	atlas.add_child(q)
	d["near"] = which
	d["quad"] = q


## Lamp i now burns at `share` of its full strength (0: out).
func set_share(i: int, share: float) -> void:
	if i >= _lamps.size():
		return
	var old: float = _lamps[i].share
	if old == share or (absf(old - share) < SHARE_STEP and share > 0.0 and share < 1.0):
		return
	_lamps[i].share = share
	for p: int in _by_lamp.get(i, PackedInt32Array()):
		_dirty[p] = true


func share_of(i: int) -> float:
	return _lamps[i].share


func lamp_count() -> int:
	return _lamps.size()


## The piece of `s`, or {}.
func piece_of(s: Object) -> Dictionary:
	return pieces[_of[s.get_instance_id()]] if _of.has(s.get_instance_id()) else {}


## Whether piece `d` still stands, so the light map shows it.
static func shows(d: Dictionary) -> bool:
	var s = d.s
	return is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and not (s.down if s is Decor else (s.destroyed or s.taken))


func redraw() -> void:
	_canvas.queue_redraw()


func _on_hit(s: Structure, _amount := 0.0, _kind := &"") -> void:
	if _of.has(s.get_instance_id()):
		_hit[_of[s.get_instance_id()]] = true


## A cracked building's still has other edges: its light is cut to them.
func _recut(i: int) -> void:
	var d := pieces[i]
	if not shows(d):
		return
	var s: Structure = d.s
	var state := s.sprite_state()
	if state == d.state or not s.sprite.stills.has(state):
		return
	var art: Texture2D = s.sprite.stills[state]
	if art.get_size() != (d.art as Texture2D).get_size():
		return
	d.state = state
	d.art = art
	((d.quad as Quad).material as ShaderMaterial).set_shader_parameter("art", art)
	_dirty[i] = true


func _on_restored(s: Structure) -> void:
	_on_hit(s)
	redraw()


func _on_decor_removed(_d: Decor) -> void:
	redraw()


func _enter_tree() -> void:
	if not RenderingServer.frame_post_draw.is_connected(_drawn):
		RenderingServer.frame_post_draw.connect(_drawn)


func _exit_tree() -> void:
	if RenderingServer.frame_post_draw.is_connected(_drawn):
		RenderingServer.frame_post_draw.disconnect(_drawn)


func _drawn() -> void:
	_pending.clear()


func _process(_delta: float) -> void:
	flush()


## Hands the atlas the pieces whose light changed: only those are drawn again, the rest of it stays.
func flush() -> void:
	for i: int in _hit:
		_recut(i)
	_hit.clear()
	if _dirty.is_empty():
		return
	for i: int in pieces.size():
		(pieces[i].quad as Quad).visible = _dirty.has(i) or _pending.has(i)
	for i: int in _dirty:
		var power := PackedFloat32Array()
		for l: int in pieces[i].near:
			power.append(_lamps[l].power * _lamps[l].share)
		power.resize(MAX_LAMPS)
		((pieces[i].quad as Quad).material as ShaderMaterial).set_shader_parameter("power", power)
		_pending[i] = true
		rebakes += 1
	_dirty.clear()
	atlas.render_target_update_mode = SubViewport.UPDATE_ONCE
	changed.emit()


## The node that draws every building's light into the light map, over the pools.
func canvas() -> Node2D:
	return _canvas


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_canvas) and _canvas.get_parent() == null:
		_canvas.free()


class Quad extends Node2D:
	var box := Rect2()

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		draw_rect(box, Color.WHITE)


class Lights extends Node2D:
	var relief: TownRelief
	## Pieces drawn last (for tests).
	var drawn := 0

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_to_group(&"decor_art")

	## F7 switched the art: the drawn buildings have no face maps.
	func art_changed() -> void:
		queue_redraw()

	func _draw() -> void:
		drawn = 0
		relief.changed.emit()
		if not SpriteArt.on():
			return
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		var size := Vector2(relief.atlas.size)
		for d in relief.pieces:
			if not TownRelief.shows(d):
				continue
			var r: Rect2 = d.rect
			var u := Rect2(d.uv.position / size, d.uv.size / size)
			var o := pts.size()
			var x0 := u.position.x if d.mirror > 0.0 else u.end.x
			var x1 := u.end.x if d.mirror > 0.0 else u.position.x
			pts.append_array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
			uvs.append_array([Vector2(x0, u.position.y), Vector2(x1, u.position.y), Vector2(x1, u.end.y), Vector2(x0, u.end.y)])
			for k in [0, 1, 2, 0, 2, 3]:
				idx.append(o + k)
			drawn += 1
		if not idx.is_empty():
			var cols := PackedColorArray()
			cols.resize(pts.size())
			cols.fill(Color.WHITE)
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)
