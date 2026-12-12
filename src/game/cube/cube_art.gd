class_name CubeArt
extends Node2D
## The Cube's Starlit Cloister art (Cube Awaken §4, §10 round B, §11): a tiled marble floor with the clearing's gold rings, the painted
## cloud void beyond the maze, the walls as iso prisms batched into a few chunks (never a node per wall) with a carved marble strip on
## their faces, entrance arches, the gate slots, two Believer Gates, eight prayer seats, the sacred tree (one sprite per stage, growing
## within it) and the Lantern stone. The pieces are Codex paintings fitted by tools/dev/ref_convert/cube_art.py (assets/cube/); a piece
## whose sprite is missing falls back to the round A shapes. Everything is drawn in screen space under the y-sorted world.

const WALL_H := 30.0
const CARVED := 4.0
const FLAT_Z := -8

## The round A shapes' colours (a piece whose painting is missing). Round B's surfaces carry their own (cube_art.py), under the Cube's
## own grade (CubeCity.look_grade(), about x0.87).
const MARBLE := Color(0.58, 0.61, 0.70)
const MARBLE_LIGHT := Color(0.68, 0.72, 0.82)
const MARBLE_INLAY := Color(0.46, 0.50, 0.62)
const TILE_LINE := Color(0.40, 0.44, 0.56, 0.5)
const WALL_EAST := Color(0.44, 0.48, 0.62)
const WALL_SOUTH := Color(0.36, 0.40, 0.54)
const WALL_TOP := Color(0.74, 0.71, 0.78)
const WALL_BAND := Color(0.98, 0.99, 1.0)
const VOID_BLUE := Color(0.05, 0.07, 0.17)
const VOID_FAR := Color(0.02, 0.03, 0.09)
const GOLD := Color(1.0, 0.82, 0.38)
const COLD := Color(0.46, 0.50, 0.58)
const STAR_COUNT := 160
## The painted pieces (assets/cube/, written with their anchors by cube_art.py).
const ART_DIR := "res://assets/cube/"
## The floor and wall textures repeat every FLOOR_SIZE / WALL_REPEAT screen px (cube_art.py's floor_tile(), wall_strip()).
const FLOOR_SIZE := Vector2(128.0, 64.0)
const WALL_REPEAT := 128.0
## Light from the upper left, as the paintings: the south (left) face lit, the east (right) face in shade.
const LIT_FACE := Color(1.0, 1.0, 1.0)
const SHADE_FACE := Color(0.70, 0.68, 0.80)
const STONE_GLOW := Color(0.70, 0.85, 1.0)
const PLATE := Color(0.88, 0.85, 0.86)
## The light the Cube's lanterns, braziers and tree cast (TownPools via CubeCity.look_lights()).
const FLAME := Color(1.0, 0.74, 0.40)
## How often a wall piece (one ground unit) carries each decor, out of 100 (its hash, so the same every night): flowers on its top, a
## lantern on a wall's end piece, a vine or a banner on a face the camera sees.
const FLOWERS_BIG := 18
const FLOWERS_SMALL := 14
const LANTERN := 30
const VINE := 10
const BANNER := 5
## The court's corners, from the tree (ground units): a statue at the back, braziers at the other three.
const COURT_CORNER := 3.4
## The court corners that carry a piece: the back one the statue, the side ones braziers (the front one would stand on the wall).
const COURT_PIECES := 3

static var _tex := {}
static var _man := {}
## Every wall piece's origin (snapped to the half unit), for which faces show (wall_decor()); built in _build_chunks().
static var _wall_set := {}

var maze: CubeMaze
var _chunks: Array[Node2D] = []
var _parts: Array[Part] = []
var _percent := 0.0
var _stone_lit := false


## One piece that changes or sorts on its own: a gate, a Believer Gate, the tree, the stone, an arch or the seats.
class Part extends Node2D:
	var art: CubeArt
	var kind: StringName
	var index := 0
	var at := Vector2.ZERO
	var on := false

	func _draw() -> void:
		art._draw_part(self)


## One batch of wall pieces with the same front depth, y-sorted at depth `front` (see _build_chunks()). `band` is that front * 2.
class Chunk extends Node2D:
	var rects: Array[Rect2] = []
	var front := 0.0
	var band := 0

	var _mesh: ArrayMesh
	var _decor: Array[Dictionary] = []

	## The walls are static: every face of every prism in one mesh with vertex colours, one draw call a chunk (Task 13: five polygons a
	## prism were five calls each).
	func _draw() -> void:
		var tex := CubeArt.texture("wall")
		if _mesh == null:
			if tex != null:
				_mesh = CubeArt.textured_mesh(rects, WALL_H, Vector2(0.0, front * 16.0), tex.get_size())
			else:
				_mesh = CubeArt.prism_mesh(rects, WALL_H, Vector2(0.0, front * 16.0), CubeArt.WALL_EAST, CubeArt.WALL_SOUTH, CubeArt.WALL_TOP, CubeArt.WALL_BAND)
		draw_mesh(_mesh, tex)
		if _decor.is_empty():
			# Grouped by piece (one draw call a texture), back to front within each.
			_decor = CubeArt.wall_decor(rects, CubeArt._wall_set)
			_decor.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
				return x.piece < y.piece if x.piece != y.piece else x.g.x + x.g.y < y.g.x + y.g.y)
		for d: Dictionary in _decor:
			var t := CubeArt.texture(d.piece)
			if t == null:
				continue
			var at: Vector2 = Iso.ground_to_screen(d.g) - position + Vector2(0.0, -WALL_H)
			if d.hang:
				draw_texture(t, (at + Vector2(-t.get_width() * 0.5, float(d.drop))).round(), d.tint)
			else:
				draw_texture(t, (at - CubeArt.anchor(d.piece) + Vector2(0.0, float(d.drop))).round(), d.tint)


## A painted piece's texture (null when the file is missing: the caller draws the round A shape).
static func texture(piece: String) -> Texture2D:
	if not _tex.has(piece):
		var path := ART_DIR + piece + ".png"
		_tex[piece] = load(path) if ResourceLoader.exists(path) else null
	return _tex[piece]


## A painted piece's ground point in its own pixels (cube_art.py's anchor: the bottom of its lowest row).
static func anchor(piece: String) -> Vector2:
	if _man.is_empty():
		var text := FileAccess.get_file_as_string(ART_DIR + "manifest.json")
		var parsed: Variant = JSON.parse_string(text) if text != "" else null
		_man = parsed if parsed is Dictionary else {"_none": true}
	var e: Variant = _man.get(piece)
	if e is Dictionary and (e as Dictionary).has("anchor"):
		var a: Array = e["anchor"]
		return Vector2(float(a[0]), float(a[1]))
	return Vector2.ZERO


func setup(m: CubeMaze) -> CubeArt:
	maze = m
	name = "CubeArt"
	# The chunks and parts sort with the people in the world layer (Battlefield's y-sorted WorldLayer): this node sorts its children into
	# the parent's order. z_index -8 parts and the floor (-9) leave the sort.
	y_sort_enabled = true
	var floor_node := Floor.new()
	floor_node.name = "CubeFloor"
	floor_node.art = self
	# Over the ground plane, under the dim layer: the town's own floor is covered.
	floor_node.z_index = -9
	floor_node.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(floor_node)
	_build_chunks()
	_add_part(&"arch", 0, Vector2(-maze_half(), maze.entrance_spawns()[0].y))
	_add_part(&"arch", 1, Vector2(maze_half(), maze.entrance_spawns()[1].y))
	for i in maze.slots().size():
		var p := _add_part(&"gate", i, (maze.slots()[i].rect as Rect2).get_center())
		p.on = false
		p.z_index = FLAT_Z
	for i in maze.believer_gates().size():
		var bg := _add_part(&"believer", i, maze.believer_gates()[i])
		var face := believer_face(i)
		if not face.is_empty():
			# Sorted at the wall face the painted door stands in, not the cell centre, so people in front of it pass over it.
			bg.position = Iso.ground_to_screen(face.sort)
	# Flat ground (the seat discs, a lowered gate's slab) lies under the y-sorted layer, over the floor, so it never paints over feet.
	_add_part(&"seats", 0, maze.tree_at()).z_index = FLAT_Z
	_add_part(&"tree", 0, maze.tree_at())
	_add_part(&"stone", 0, maze.stone_at())
	var corners := court_corners(maze)
	for i in COURT_PIECES:
		_add_part(&"statue" if i == 0 else &"brazier", i, corners[i])
	return self


## The court's four corners inside its walls, back corner (the statue's) first.
static func court_corners(m: CubeMaze) -> Array[Vector2]:
	var t := m.tree_at()
	var k := COURT_CORNER
	return [t + Vector2(-k, -k), t + Vector2(k, -k), t + Vector2(-k, k), t + Vector2(k, k)]


## A wall piece's decor (Chunk draws it after its walls): flowers or a lantern on its top, a vine or a banner hanging on a face the
## camera sees (south: no piece at y + 1; east: none at x + 1). {piece, g (ground: the top's centre, or the face's middle), hang
## (true: the sprite's top at the wall's top), drop (px down), tint, light (true: a lantern)}.
static func wall_decor(rects: Array[Rect2], walls: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in rects:
		var h := _hash(r.position)
		var c := r.get_center()
		var south := not walls.has(_key(r.position + Vector2(0.0, 1.0)))
		var east := not walls.has(_key(r.position + Vector2(1.0, 0.0)))
		var open_sides := int(not walls.has(_key(r.position + Vector2(-1.0, 0.0)))) + int(not walls.has(_key(r.position + Vector2(0.0, -1.0)))) \
			+ int(east) + int(south)
		if open_sides >= 3 and h % 100 < LANTERN:
			out.append({"piece": "wall_lantern", "g": c, "hang": false, "drop": 6, "tint": Color.WHITE, "light": true})
		elif h % 100 < FLOWERS_BIG:
			out.append({"piece": "flowers_big", "g": c, "hang": false, "drop": 6, "tint": Color.WHITE, "light": false})
		elif h % 100 < FLOWERS_BIG + FLOWERS_SMALL:
			out.append({"piece": "flowers_small", "g": c, "hang": false, "drop": 5, "tint": Color.WHITE, "light": false})
		var h2 := (h / 100) % 100
		if south and h2 < VINE:
			out.append({"piece": "vine", "g": Vector2(c.x, r.end.y), "hang": true, "drop": -3, "tint": Color.WHITE, "light": false})
		elif east and h2 < VINE * 2:
			out.append({"piece": "vine", "g": Vector2(r.end.x, c.y), "hang": true, "drop": -3, "tint": SHADE_FACE, "light": false})
		elif south and h2 < VINE * 2 + BANNER:
			out.append({"piece": "banner_star", "g": Vector2(c.x, r.end.y), "hang": true, "drop": 1, "tint": Color.WHITE, "light": false})
	return out


static func _key(g: Vector2) -> Vector2i:
	return Vector2i(roundi(g.x * 2.0), roundi(g.y * 2.0))


## A fixed hash of a ground point (the same every run and machine).
static func _hash(g: Vector2) -> int:
	var k := _key(g)
	var h := (k.x * 73856093) ^ (k.y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16)) % 1000000


## The Cube's light pools (CubeCity.look_lights(), TownPools): every wall lantern, the court's braziers and the tree. Drawn only.
static func lights(m: CubeMaze) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var walls := wall_set(m)
	var rects: Array[Rect2] = []
	for r in m.walls():
		rects.append_array(pieces(r, m.chamber.wall))
	for d in wall_decor(rects, walls):
		if d.light:
			var pos := Iso.ground_to_screen(d.g) + Vector2(0.0, -WALL_H - 18.0)
			out.append({"pos": pos, "g": d.g, "radius": 44.0, "color": FLAME, "flicker": 0.6, "alpha": 0.55})
	var corners := court_corners(m)
	for i in range(1, COURT_PIECES):
		out.append({"pos": Iso.ground_to_screen(corners[i]) + Vector2(0.0, -30.0), "g": corners[i], "radius": 60.0, "color": FLAME,
			"flicker": 1.0, "alpha": 0.7})
	out.append({"pos": Iso.ground_to_screen(m.tree_at()) + Vector2(0.0, -20.0), "g": m.tree_at(), "radius": 96.0,
		"color": Color(1.0, 0.82, 0.48), "flicker": 0.2, "alpha": 0.65})
	return out


## Every wall piece's origin key (wall_decor()'s neighbour test).
static func wall_set(m: CubeMaze) -> Dictionary:
	var out := {}
	for r in m.walls():
		for piece in pieces(r, m.chamber.wall):
			out[_key(piece.position)] = true
	return out


func maze_half() -> float:
	return maze.chamber.cells * maze.chamber.pitch * 0.5


## The nodes the walls are drawn with: a handful of batches, never one per wall (§11).
func wall_chunks() -> Array[Node2D]:
	return _chunks


## Tree growth in percent (0-100): the placeholder tree's size and glow.
func set_stage(percent: float) -> void:
	var p := snappedf(clampf(percent, 0.0, 100.0), 0.5)
	if is_equal_approx(p, _percent):
		return
	_percent = p
	var tree := _part(&"tree", 0)
	if tree != null:
		tree.queue_redraw()


## The Lantern stone: cold grey, or lit gold.
func set_stone_lit(on: bool) -> void:
	if on == _stone_lit:
		return
	_stone_lit = on
	var p := _part(&"stone", 0)
	if p == null:
		return
	p.on = on
	p.queue_redraw()


## Gate slot `i` raised (a block closing the corridor) or lowered (a floor slab).
func set_gate(i: int, raised: bool) -> void:
	var p := _part(&"gate", i)
	if p != null and p.on != raised:
		p.on = raised
		p.z_index = 0 if raised else FLAT_Z  # a raised block stands, y-sorted; a lowered slab is ground
		p.queue_redraw()


## Believer Gate `i` is the open one, the other shut; below 0, both shut.
func set_believer_gate(i: int) -> void:
	for k in maze.believer_gates().size():
		var p := _part(&"believer", k)
		var open := k == i
		if p != null and p.on != open:
			p.on = open
			p.queue_redraw()


# --- building ------------------------------------------------------------------------------------------------------------------

## Every wall is cut into pieces at most `wall` (1.0) long on both axes, from its start, so each piece's front F = end.x + end.y falls on
## a 0.5 step (walls lie on half-cell lines). One chunk per distinct F, sorted at depth F - wall. For a piece of length L along its axis
## and thickness t = wall the origin must lie in (F - t - 0.25, F - L + 0.25) for a person 0.25 off its faces (the closest a walker
## gets: blockers grow 0.25) to sort right; with L <= t = 1.0 that holds and F - 1.0 is the middle of it. The guarantee is: a person
## >= 0.25 off any face of a wall sorts correctly.
func _build_chunks() -> void:
	var cut := maze.chamber.wall
	_wall_set = wall_set(maze)
	var groups := {}
	for r in maze.walls():
		for piece in pieces(r, cut):
			var k := roundi((piece.end.x + piece.end.y) * 2.0)
			if not groups.has(k):
				groups[k] = []
			groups[k].append(piece)
	var keys: Array = groups.keys()
	keys.sort()
	for k: int in keys:
		var c := Chunk.new()
		c.name = "Walls%d" % k
		c.band = k
		c.front = float(k) * 0.5 - cut
		for r: Rect2 in groups[k]:
			c.rects.append(r)
		c.rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.end.x < b.end.x if a.end.x != b.end.x else a.end.y < b.end.y)
		c.position = Vector2(0.0, c.front * 16.0)
		c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED  # the strip repeats along every wall
		add_child(c)
		_chunks.append(c)


## `r` cut from its start into slices of `max_len` along each axis, the last one the remainder (walls lie on half-cell lines, so every
## piece edge does too).
static func pieces(r: Rect2, max_len: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var y := r.position.y
	while y < r.end.y - 0.0001:
		var h := minf(max_len, r.end.y - y)
		var x := r.position.x
		while x < r.end.x - 0.0001:
			var w := minf(max_len, r.end.x - x)
			out.append(Rect2(x, y, w, h))
			x += w
		y += h
	return out


func _add_part(kind: StringName, index: int, at: Vector2) -> Part:
	var p := Part.new()
	p.art = self
	p.kind = kind
	p.index = index
	p.at = at
	p.name = "%s%d" % [kind, index]
	# Sorted at its own front: the nearer ground corner of what it stands on.
	p.position = Iso.ground_to_screen(at)
	add_child(p)
	_parts.append(p)
	return p


func _part(kind: StringName, index: int) -> Part:
	for p in _parts:
		if p.kind == kind and p.index == index:
			return p
	return null


# --- drawing -------------------------------------------------------------------------------------------------------------------

## An iso prism: `r` on the ground, `h` tall, in screen coordinates relative to `base`. Plain faces, a lighter carved band at the top.
static func prism(ci: CanvasItem, r: Rect2, h: float, base: Vector2, east: Color, south: Color, top: Color, band: Color) -> void:
	var up := Vector2(0.0, -h)
	var a := Iso.ground_to_screen(r.position) - base
	var b := Iso.ground_to_screen(Vector2(r.end.x, r.position.y)) - base
	var c := Iso.ground_to_screen(r.end) - base
	var d := Iso.ground_to_screen(Vector2(r.position.x, r.end.y)) - base
	ci.draw_colored_polygon(PackedVector2Array([b, c, c + up, b + up]), east)
	ci.draw_colored_polygon(PackedVector2Array([d, c, c + up, d + up]), south)
	var cut := Vector2(0.0, -CARVED)
	ci.draw_colored_polygon(PackedVector2Array([b + up, c + up, c + up - cut, b + up - cut]), band)
	ci.draw_colored_polygon(PackedVector2Array([d + up, c + up, c + up - cut, d + up - cut]), band)
	ci.draw_colored_polygon(PackedVector2Array([a + up, b + up, c + up, d + up]), top)


## The same faces as prism() for every rect of `rects`, as one mesh of vertex-coloured triangles.
static func prism_mesh(rects: Array[Rect2], h: float, base: Vector2, east: Color, south: Color, top: Color, band: Color) -> ArrayMesh:
	var up := Vector2(0.0, -h)
	var cut := Vector2(0.0, -CARVED)
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	for r in rects:
		var a := Iso.ground_to_screen(r.position) - base
		var b := Iso.ground_to_screen(Vector2(r.end.x, r.position.y)) - base
		var c := Iso.ground_to_screen(r.end) - base
		var d := Iso.ground_to_screen(Vector2(r.position.x, r.end.y)) - base
		var faces := [[[b, c, c + up, b + up], east], [[d, c, c + up, d + up], south], [[b + up, c + up, c + up - cut, b + up - cut], band],
			[[d + up, c + up, c + up - cut, d + up - cut], band], [[a + up, b + up, c + up, d + up], top]]
		for f in faces:
			var q: Array = f[0]
			for i: int in [0, 1, 2, 0, 2, 3]:
				verts.append(q[i])
				cols.append(f[1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## prism_mesh()'s walls with the carved strip on their faces: each side face maps the strip's WALL_H rows from top to bottom and runs
## along it at one strip pixel a screen pixel, measured from the ground origin, so neighbouring pieces continue it. The top samples
## the strip's last (white) row under WALL_TOP. Side faces are lit from the upper left (LIT_FACE south, SHADE_FACE east).
static func textured_mesh(rects: Array[Rect2], h: float, base: Vector2, size: Vector2) -> ArrayMesh:
	var up := Vector2(0.0, -h)
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var v_bottom := h / size.y
	var v_top_face := (size.y - 0.5) / size.y
	var k := 32.0 / WALL_REPEAT
	for r in rects:
		var a := Iso.ground_to_screen(r.position) - base
		var b := Iso.ground_to_screen(Vector2(r.end.x, r.position.y)) - base
		var c := Iso.ground_to_screen(r.end) - base
		var d := Iso.ground_to_screen(Vector2(r.position.x, r.end.y)) - base
		# east face: along y from b to c; south face: along x from d to c
		var east_u := [r.position.y * k, r.end.y * k]
		var south_u := [r.position.x * k, r.end.x * k]
		var faces := [
			[[b, c, c + up, b + up], [Vector2(east_u[0], v_bottom), Vector2(east_u[1], v_bottom), Vector2(east_u[1], 0.0), Vector2(east_u[0], 0.0)], SHADE_FACE],
			[[d, c, c + up, d + up], [Vector2(south_u[0], v_bottom), Vector2(south_u[1], v_bottom), Vector2(south_u[1], 0.0), Vector2(south_u[0], 0.0)], LIT_FACE],
			[[a + up, b + up, c + up, d + up], [Vector2(0.5 / size.x, v_top_face), Vector2(0.5 / size.x, v_top_face), Vector2(0.5 / size.x, v_top_face), Vector2(0.5 / size.x, v_top_face)], WALL_TOP]]
		for f in faces:
			var q: Array = f[0]
			var uv: Array = f[1]
			for i: int in [0, 1, 2, 0, 2, 3]:
				verts.append(q[i])
				uvs.append(uv[i])
				cols.append(f[2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _poly(rect: Rect2, base := Vector2.ZERO) -> PackedVector2Array:
	return PackedVector2Array([Iso.ground_to_screen(rect.position) - base, Iso.ground_to_screen(Vector2(rect.end.x, rect.position.y)) - base,
		Iso.ground_to_screen(rect.end) - base, Iso.ground_to_screen(Vector2(rect.position.x, rect.end.y)) - base])


static func _ring(centre: Vector2, radius: float, steps := 32) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in steps + 1:
		var a := TAU * float(k) / float(steps)
		out.append(Iso.ground_to_screen(centre + Vector2(cos(a), sin(a)) * radius))
	return out


## The floor, the clearing's inlay and the cloud void with its stars.
class Floor extends Node2D:
	var art: CubeArt

	func _draw() -> void:
		var m := art.maze.chamber.map
		var half := art.maze_half()
		var floor_rect := Rect2(-half, -half, half * 2.0, half * 2.0)
		var clouds := CubeArt.texture("clouds")
		var tiles := CubeArt.texture("floor")
		draw_colored_polygon(CubeArt._poly(m.grow(60.0)), CubeArt.VOID_FAR)
		if clouds != null:
			# The painted cloud sea, repeating in screen space under everything (texture_repeat is set in setup()).
			_textured(CubeArt._poly(m.grow(60.0)), clouds, clouds.get_size(), Color(0.85, 0.85, 0.95))
			_stars(m, half)
		else:
			draw_colored_polygon(CubeArt._poly(m), CubeArt.VOID_BLUE)
			_stars(m, half)
		# The floor, and the entrance lanes (the walkable strips from each arch out to the map's edge, between the lane walls).
		var spawns := art.maze.entrance_spawns()
		var lanes: Array[Rect2] = [floor_rect]
		for which in 2:
			var x0 := m.position.x if which == 0 else half
			var w := (-half - m.position.x) if which == 0 else (m.end.x - half)
			lanes.append(Rect2(x0, spawns[which].y - 8.0, w, 16.0))
		# The aqueduct under the floor's near edges (south and east), the clouds showing through its arches; the floors cover what
		# hangs behind a neighbour.
		var arcade := CubeArt.texture("arcade")
		if arcade != null:
			for r in lanes:
				_arcade(r.grow(0.5), arcade)
		for r in lanes:
			if tiles != null:
				_textured(CubeArt._poly(r), tiles, CubeArt.FLOOR_SIZE, Color.WHITE)
			else:
				draw_colored_polygon(CubeArt._poly(r), CubeArt.MARBLE)
		# The clearing: the same tiles a shade lighter, gold rings round the tree and through the seats.
		if tiles != null:
			_textured(CubeArt._poly(art.maze.court()), tiles, CubeArt.FLOOR_SIZE, Color(1.3, 1.22, 1.12))
		else:
			draw_colored_polygon(CubeArt._poly(art.maze.court()), CubeArt.MARBLE_LIGHT)
		var tree := art.maze.tree_at()
		var ring := Color(CubeArt.GOLD, 0.75)
		draw_polyline(CubeArt._ring(tree, CubeMaze.SEAT_RADIUS), ring, 2.0)
		draw_polyline(CubeArt._ring(tree, 1.4), ring, 2.0)
		draw_polyline(CubeArt._ring(tree, art.maze.court().size.x * 0.5 - 0.3), Color(CubeArt.GOLD, 0.5), 1.0)

	## A polygon filled with `tex` repeating in screen space every `period` px (one draw call).
	func _textured(pts: PackedVector2Array, tex: Texture2D, period: Vector2, tint: Color) -> void:
		var uvs := PackedVector2Array()
		for q in pts:
			uvs.append(q / period)
		draw_polygon(pts, PackedColorArray([tint, tint, tint, tint]), uvs, tex)

	## The arcade strip hung under `r`'s south and east edges: one period (64 px) two ground units, lit on the south, shaded east.
	func _arcade(r: Rect2, tex: Texture2D) -> void:
		var down := Vector2(0.0, tex.get_height())
		var d := Iso.ground_to_screen(Vector2(r.position.x, r.end.y))
		var c := Iso.ground_to_screen(r.end)
		var b := Iso.ground_to_screen(Vector2(r.end.x, r.position.y))
		var su := [r.position.x * 0.5, r.end.x * 0.5]
		var eu := [r.position.y * 0.5, r.end.y * 0.5]
		for f in [[d, c, su, CubeArt.LIT_FACE], [b, c, eu, CubeArt.SHADE_FACE]]:
			var p0: Vector2 = f[0]
			var p1: Vector2 = f[1]
			var u: Array = f[2]
			var col: Color = f[3]
			draw_polygon(PackedVector2Array([p0, p1, p1 + down, p0 + down]), PackedColorArray([col, col, col, col]),
				PackedVector2Array([Vector2(u[0], 0.0), Vector2(u[1], 0.0), Vector2(u[1], 1.0), Vector2(u[0], 1.0)]), tex)

	## The stars over the void (round A's alone, over the clouds in round B).
	func _stars(m: Rect2, half: float) -> void:
		var spread := m.grow(40.0)
		for k in CubeArt.STAR_COUNT:
			var g := Vector2(fposmod(float(k) * 0.6180339 * 7.0, 1.0), fposmod(float(k) * 0.7548777 * 5.0 + 0.3, 1.0))
			var at := spread.position + g * spread.size
			if Rect2(-half, -half, half * 2.0, half * 2.0).grow(1.0).has_point(at):
				continue
			var sp := Iso.ground_to_screen(at)
			var size := 1.0 + float(k % 3)
			draw_rect(Rect2(sp - Vector2.ONE * size * 0.5, Vector2.ONE * size), Color(0.9, 0.93, 1.0, 0.55 + 0.15 * float(k % 4)))


func _draw_part(p: Part) -> void:
	match p.kind:
		&"arch": _draw_arch(p)
		&"gate": _draw_gate(p)
		&"believer": _draw_believer(p)
		&"seats": _draw_seats(p)
		&"tree": _draw_tree(p)
		&"stone": _draw_stone(p)
		&"statue": _sprite(p, "statue", p.at)
		&"brazier": _sprite(p, "brazier", p.at)


func _local(p: Part, g: Vector2) -> Vector2:
	return Iso.ground_to_screen(g) - p.position


## Draws painted `piece` with its anchor on ground point `g` (scaled about the anchor). False when the piece has no painting.
func _sprite(p: Part, piece: String, g: Vector2, scale := 1.0, tint := Color.WHITE) -> bool:
	var t := texture(piece)
	if t == null:
		return false
	var at := _local(p, g)
	p.draw_set_transform(at, 0.0, Vector2(scale, scale))
	p.draw_texture(t, -anchor(piece), tint)
	p.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


## The ground under the front (lowest) end of a painted wall piece that runs along ground y with its face east (+x) at `face_x`,
## centred on `y`: the piece spans about its width / 32 - 0.5 ground units.
func _along_y(piece: String, face_x: float, y: float) -> Vector2:
	var t := texture(piece)
	var span := (t.get_width() / 32.0 - 0.5) if t != null else 2.0
	return Vector2(face_x, y + span * 0.5)


## The same for a piece that runs along ground x with its face south (+y) at `face_y`, centred on `x`.
func _along_x(piece: String, face_y: float, x: float) -> Vector2:
	var t := texture(piece)
	var span := (t.get_width() / 32.0 - 0.5) if t != null else 2.0
	return Vector2(x + span * 0.5, face_y)


## Where Believer Gate `i`'s painted door stands: in one of its cell's walls, on the face the camera sees (east faces take the _y
## paintings, south faces the _x ones). The cell's west and north walls show their inner face and come first; an east or south wall
## shows its outer face. Never across a corridor, where shut doors would read as a block on the path. {axis "y"|"x", face (ground:
## the face line), sort (ground)}; empty without the paintings or a wall (the round A posts are drawn).
func believer_face(i: int) -> Dictionary:
	if texture("believer_shut_y") == null or texture("believer_shut_x") == null:
		return {}
	var at := maze.believer_gates()[i]
	var h := maze.chamber.pitch * 0.5
	for side: Vector2 in [Vector2(-h, 0.0), Vector2(0.0, -h), Vector2(h, 0.0), Vector2(0.0, h)]:
		for w: Rect2 in maze.walls():
			if not w.has_point(at + side):
				continue
			if side.y == 0.0:
				return {"axis": "y", "face": w.end.x, "sort": Vector2(w.end.x, at.y)}
			return {"axis": "x", "face": w.end.y, "sort": Vector2(at.x, w.end.y)}
	return {}


func _draw_arch(p: Part) -> void:
	if _sprite(p, "arch", _along_y("arch", p.at.x + 0.5, p.at.y)):
		return
	# Two pillars either side of the entrance's opening and a lintel over it (the opening is one corridor wide).
	var half := maze.chamber.pitch * 0.5 - 0.5
	for side: float in [-1.0, 1.0]:
		var r := Rect2(p.at + Vector2(-0.5, side * half - 0.4), Vector2(1.0, 0.8))
		prism(p, r, WALL_H + 8.0, p.position, WALL_EAST, WALL_SOUTH, WALL_TOP, GOLD)
	var lintel := Rect2(p.at + Vector2(-0.5, -half), Vector2(1.0, half * 2.0))
	var up := Vector2(0.0, -(WALL_H + 8.0))
	var pts := PackedVector2Array()
	for g: Vector2 in [lintel.position, Vector2(lintel.end.x, lintel.position.y), lintel.end, Vector2(lintel.position.x, lintel.end.y)]:
		pts.append(_local(p, g) + up)
	p.draw_colored_polygon(pts, WALL_BAND)


func _draw_gate(p: Part) -> void:
	var rect: Rect2 = maze.slots()[p.index].rect
	# Raised: the carved slab painted along the corridor's cut (its lowest corner on the rect's far corner).
	if p.on and _sprite(p, "gate_up_x" if rect.size.x >= rect.size.y else "gate_up_y", rect.end):
		return
	if not p.on and texture("floor") != null:
		# Lowered: a lighter marble plate with a gold edge and a gold star, flush with the floor.
		p.draw_colored_polygon(_poly(rect, p.position), Color(PLATE, 0.9))
		var rim := _poly(rect, p.position)
		rim.append(rim[0])
		p.draw_polyline(rim, GOLD, 1.0)
		var c := _local(p, rect.get_center())
		for d: Vector2 in [Vector2(0, -3), Vector2(0, 3), Vector2(-5, 0), Vector2(5, 0)]:
			p.draw_line(c, c + d, GOLD, 1.0)
		return
	if p.on:
		# Raised: a block as high as the walls, a cold light along its top.
		prism(p, rect.grow(0.15), WALL_H, p.position, Color(0.42, 0.50, 0.70), Color(0.34, 0.42, 0.62), Color(0.70, 0.80, 1.0), Color(0.55, 0.9, 1.0))
	else:
		# Lowered: a floor slab with a dark seam.
		p.draw_colored_polygon(_poly(rect, p.position), Color(0.50, 0.55, 0.70))
		var edge := _poly(rect, p.position)
		edge.append(edge[0])
		p.draw_polyline(edge, Color(0.4, 0.45, 0.58), 1.0)


func _draw_believer(p: Part) -> void:
	var face := believer_face(p.index)
	if not face.is_empty():
		var piece := "believer_%s_%s" % ["open" if p.on else "shut", face.axis]
		var at := maze.believer_gates()[p.index]
		var g := _along_y(piece, face.face, at.y) if face.axis == "y" else _along_x(piece, face.face, at.x)
		if _sprite(p, piece, g):
			if p.on:
				p.draw_circle(_local(p, g), 22.0, Color(GOLD, 0.10))
			return
	# A gate of two posts and a lintel across the corridor: gold when open, a dull shut slab when shut.
	var h := maze.chamber.pitch * 0.5 - 0.5
	var col := GOLD if p.on else COLD
	for side: float in [-1.0, 1.0]:
		prism(p, Rect2(p.at + Vector2(side * h - 0.25, -0.25), Vector2(0.5, 0.5)), WALL_H, p.position, col.darkened(0.15), col.darkened(0.3), col, col.lightened(0.3))
	if p.on:
		p.draw_circle(_local(p, p.at) + Vector2(0.0, -WALL_H * 0.6), 18.0, Color(GOLD, 0.12))
	else:
		prism(p, Rect2(p.at + Vector2(-h, -0.15), Vector2(h * 2.0, 0.3)), WALL_H * 0.7, p.position, COLD.darkened(0.1), COLD.darkened(0.25), COLD, COLD.lightened(0.2))


func _draw_seats(p: Part) -> void:
	if texture("seat_ring") != null:
		# The believers kneel on gold-ringed inlays (the concept's court), flush with the floor.
		for s: Vector2 in maze.seats():
			_sprite(p, "seat_ring", s + Vector2(0.15, 0.15))
		return
	for s: Vector2 in maze.seats():
		var ring := PackedVector2Array()
		for k in 13:
			var a := TAU * float(k) / 12.0
			ring.append(_local(p, s + Vector2(cos(a), sin(a)) * 0.45))
		p.draw_colored_polygon(ring, MARBLE_INLAY)
		p.draw_polyline(ring, MARBLE_LIGHT, 1.0)


func _draw_tree(p: Part) -> void:
	var stage := clampi(CubeChamber.STAGES.find(maze.chamber.stage), 0, CubeChamber.STAGES.size() - 1)
	var piece := tree_piece(stage, _percent)
	if texture(piece) != null:
		# Its light is a pool (lights()); the painting carries its own glow.
		_sprite(p, piece, p.at + Vector2(0.4, 0.4), tree_scale(stage, _percent))
		return
	var grow := 0.3 + 0.7 * _percent / 100.0
	var warm := Color(1.0, 0.78, 0.4)
	# The warmest light of the Cube: a soft glow that swells with the tree.
	for k in 4:
		p.draw_circle(Vector2(0.0, -40.0 * grow), (110.0 - 22.0 * float(k)) * grow, Color(warm, 0.05 + 0.03 * float(k)))
	var trunk := 5.0 + 5.0 * grow
	var th := 46.0 * grow
	p.draw_colored_polygon(PackedVector2Array([Vector2(-trunk, 0.0), Vector2(trunk, 0.0), Vector2(trunk * 0.6, -th), Vector2(-trunk * 0.6, -th)]), Color(0.36, 0.26, 0.2))
	var crown := Color(0.34, 0.62, 0.44).lerp(Color(0.5, 0.78, 0.5), _percent / 100.0)
	for off: Vector2 in [Vector2(-20, -10), Vector2(20, -10), Vector2(0, -26), Vector2(-10, 4), Vector2(12, 2)]:
		p.draw_circle(Vector2(0.0, -th) + off * grow, 26.0 * grow, crown)
	p.draw_circle(Vector2(0.0, -th - 14.0 * grow), 16.0 * grow, crown.lightened(0.18))


## The tree's painting at growth `percent` of a chamber whose tree is stage `stage`: its own stage's, then from TREE_NEXT on the next
## stage's (the world tree stays itself), so the night's growth shows.
const TREE_NEXT := 60.0


static func tree_piece(stage: int, percent: float) -> String:
	return "tree_%d" % (stage + 1 if percent >= TREE_NEXT and stage < CubeChamber.STAGES.size() - 1 else stage)


## The painting's scale: 0.75 to 1 over each painting's share of the night.
static func tree_scale(stage: int, percent: float) -> float:
	if stage >= CubeChamber.STAGES.size() - 1:
		return 0.75 + 0.25 * percent / 100.0
	if percent >= TREE_NEXT:
		return 0.8 + 0.2 * (percent - TREE_NEXT) / (100.0 - TREE_NEXT)
	return 0.75 + 0.25 * percent / TREE_NEXT


func _draw_stone(p: Part) -> void:
	if _sprite(p, "stone_lit" if p.on else "stone_cold", p.at + Vector2(0.3, 0.3)):
		if p.on:
			for k in 3:
				p.draw_circle(Vector2(0.0, -40.0), 30.0 - 8.0 * float(k), Color(STONE_GLOW, 0.08 + 0.05 * float(k)))
		return
	var col := GOLD if p.on else COLD
	prism(p, Rect2(p.at + Vector2(-0.4, -0.4), Vector2(0.8, 0.8)), 12.0, p.position, col.darkened(0.15), col.darkened(0.3), col, col.lightened(0.25))
	if p.on:
		p.draw_circle(Vector2(0.0, -14.0), 26.0, Color(GOLD, 0.18))
