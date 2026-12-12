class_name CubeArt
extends Node2D
## The Cube's stand-in art (Cube Awaken §4, §10 round A, §11): a plain pale-marble floor with the clearing's inlay, the cloud void
## beyond the maze with its stars, the walls as iso prisms batched into a few chunks (never a node per wall), entrance arches, the
## four gate slots, two Believer Gates, eight seat stones, a placeholder tree that grows and the Lantern stone. Nothing is random: the
## stars lie on a fixed sequence. Everything is drawn in screen space under the y-sorted world (the iso projection of ground units).

const WALL_H := 22.0
const CARVED := 4.0
const FLAT_Z := -8

## Tuned against the NIGHT grade (Task 5 look pass; the grade multiplies these by about (0.49, 0.50, 0.69)): the floor a mid tone, so a dark soldier and a
## light believer both stand out from it, the wall tops lighter than the floor and the wall sides darker, so a wall never melts into the paving.
const MARBLE := Color(0.58, 0.61, 0.70)
const MARBLE_LIGHT := Color(0.68, 0.72, 0.82)
const MARBLE_INLAY := Color(0.46, 0.50, 0.62)
const TILE_LINE := Color(0.40, 0.44, 0.56, 0.5)
const WALL_EAST := Color(0.44, 0.48, 0.62)
const WALL_SOUTH := Color(0.36, 0.40, 0.54)
const WALL_TOP := Color(0.92, 0.96, 1.0)
const WALL_BAND := Color(0.98, 0.99, 1.0)
const VOID_BLUE := Color(0.05, 0.07, 0.17)
const VOID_FAR := Color(0.02, 0.03, 0.09)
const GOLD := Color(1.0, 0.82, 0.38)
const COLD := Color(0.46, 0.50, 0.58)
const STAR_COUNT := 160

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

	## The walls are static: every face of every prism in one mesh with vertex colours, one draw call a chunk (Task 13: five polygons a
	## prism were five calls each).
	func _draw() -> void:
		if _mesh == null:
			_mesh = CubeArt.prism_mesh(rects, WALL_H, Vector2(0.0, front * 16.0), CubeArt.WALL_EAST, CubeArt.WALL_SOUTH, CubeArt.WALL_TOP, CubeArt.WALL_BAND)
		draw_mesh(_mesh, null)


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
	add_child(floor_node)
	_build_chunks()
	_add_part(&"arch", 0, Vector2(-maze_half(), maze.entrance_spawns()[0].y))
	_add_part(&"arch", 1, Vector2(maze_half(), maze.entrance_spawns()[1].y))
	for i in maze.slots().size():
		var p := _add_part(&"gate", i, (maze.slots()[i].rect as Rect2).get_center())
		p.on = false
		p.z_index = FLAT_Z
	for i in maze.believer_gates().size():
		_add_part(&"believer", i, maze.believer_gates()[i])
	# Flat ground (the seat discs, a lowered gate's slab) lies under the y-sorted layer, over the floor, so it never paints over feet.
	_add_part(&"seats", 0, maze.tree_at()).z_index = FLAT_Z
	_add_part(&"tree", 0, maze.tree_at())
	_add_part(&"stone", 0, maze.stone_at())
	return self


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
		draw_colored_polygon(CubeArt._poly(m.grow(60.0)), CubeArt.VOID_FAR)
		draw_colored_polygon(CubeArt._poly(m), CubeArt.VOID_BLUE)
		# Stars on a fixed sequence over the void (the strips round the maze and out past the map).
		var spread := m.grow(40.0)
		for k in CubeArt.STAR_COUNT:
			var g := Vector2(fposmod(float(k) * 0.6180339 * 7.0, 1.0), fposmod(float(k) * 0.7548777 * 5.0 + 0.3, 1.0))
			var at := spread.position + g * spread.size
			if Rect2(-half, -half, half * 2.0, half * 2.0).grow(1.0).has_point(at):
				continue
			var s := Iso.ground_to_screen(at)
			var size := 1.0 + float(k % 3)
			draw_rect(Rect2(s - Vector2.ONE * size * 0.5, Vector2.ONE * size), Color(0.9, 0.93, 1.0, 0.55 + 0.15 * float(k % 4)))
		var floor_rect := Rect2(-half, -half, half * 2.0, half * 2.0)
		draw_colored_polygon(CubeArt._poly(floor_rect), CubeArt.MARBLE)
		# The entrance lanes (the walkable strips from each arch out to the map's edge, between the lane walls) are floor too, not void.
		var spawns := art.maze.entrance_spawns()
		for which in 2:
			var x0 := m.position.x if which == 0 else half
			var w := (-half - m.position.x) if which == 0 else (m.end.x - half)
			draw_colored_polygon(CubeArt._poly(Rect2(x0, spawns[which].y - 8.0, w, 16.0)), CubeArt.MARBLE)
		# Tile lines every cell: faint, so the floor reads as paving and not as one slab.
		var pitch := art.maze.chamber.pitch
		for k in range(1, art.maze.chamber.cells):
			var o := -half + pitch * float(k)
			draw_line(Iso.ground_to_screen(Vector2(o, -half)), Iso.ground_to_screen(Vector2(o, half)), CubeArt.TILE_LINE, 1.0)
			draw_line(Iso.ground_to_screen(Vector2(-half, o)), Iso.ground_to_screen(Vector2(half, o)), CubeArt.TILE_LINE, 1.0)
		# The clearing: a lighter court with a ring inlay round the tree and the seats'.
		draw_colored_polygon(CubeArt._poly(art.maze.court()), CubeArt.MARBLE_LIGHT)
		var tree := art.maze.tree_at()
		draw_polyline(CubeArt._ring(tree, CubeMaze.SEAT_RADIUS), CubeArt.MARBLE_INLAY, 2.0)
		draw_polyline(CubeArt._ring(tree, 1.4), CubeArt.MARBLE_INLAY, 2.0)
		draw_polyline(CubeArt._ring(tree, art.maze.court().size.x * 0.5 - 0.3), CubeArt.MARBLE_INLAY, 1.0)


func _draw_part(p: Part) -> void:
	match p.kind:
		&"arch": _draw_arch(p)
		&"gate": _draw_gate(p)
		&"believer": _draw_believer(p)
		&"seats": _draw_seats(p)
		&"tree": _draw_tree(p)
		&"stone": _draw_stone(p)


func _local(p: Part, g: Vector2) -> Vector2:
	return Iso.ground_to_screen(g) - p.position


func _draw_arch(p: Part) -> void:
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
	for s: Vector2 in maze.seats():
		var ring := PackedVector2Array()
		for k in 13:
			var a := TAU * float(k) / 12.0
			ring.append(_local(p, s + Vector2(cos(a), sin(a)) * 0.45))
		p.draw_colored_polygon(ring, MARBLE_INLAY)
		p.draw_polyline(ring, MARBLE_LIGHT, 1.0)


func _draw_tree(p: Part) -> void:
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


func _draw_stone(p: Part) -> void:
	var col := GOLD if p.on else COLD
	prism(p, Rect2(p.at + Vector2(-0.4, -0.4), Vector2(0.8, 0.8)), 12.0, p.position, col.darkened(0.15), col.darkened(0.3), col, col.lightened(0.25))
	if p.on:
		p.draw_circle(Vector2(0.0, -14.0), 26.0, Color(GOLD, 0.18))
