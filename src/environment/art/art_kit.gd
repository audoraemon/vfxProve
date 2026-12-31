class_name ArtKit
extends RefCounted
## Shared kit for Aldermere's procedural building art (the town visual upgrade, after
## concepts/TOWN REF/Town Visual Upgrade.png): variety hashed from a structure's seed, so drawing never touches
## its rng stream (tools/dev/state_digest.gd covers that stream); helpers that place points, quads and lines on
## the two visible walls; and the palette sampled from the reference.
##
## Art is collected, not drawn piece by piece: begin(), then poly()/line() calls, then flush(ci), which hands all the
## fills to the canvas as one triangle array and all the hairlines as one multiline. Each lands in a static GPU
## buffer, so a standing building costs a few draw calls a frame and no per-frame vertex work. (Drawn one by one, a
## cottage's ~90 quads and lines broke gl_compatibility's batches ~35 times and were re-uploaded every frame.) Lines
## land on top of the fills of the same flush, so art that needs a fill over a line flushes in between.
##
## Fills carry their unlit material colour and a lighting code (in UV.x); structure_art.gdshader lights them with
## Structure._face_color's maths from uniforms, so a light, scorch or frost change never rebuilds the geometry (it
## used to: ~7 ms a frame of GDScript under Cinderfall's moving lights). Lines cannot carry a code, so detail lines
## are translucent ink that darkens or brightens whatever lit surface is under them.

## Structure numbers its footprint corners 0 = back (north-west), 1 = right, 2 = front, 3 = left. The two walls
## the camera sees are named by their far corner: LEFT runs 3 -> 2 (the +y wall), RIGHT runs 1 -> 2 (the +x wall).
## Along either, u goes from 0 at the far corner to 1 at the front corner.
const LEFT := 3
const RIGHT := 1

## Lighting codes: lit as the left wall, the right wall or a top (roof, walkway); ink (darkens with scorch only);
## emissive (window glow, a gateway's dark).
const LIT_LEFT := 2.0
const LIT_RIGHT := 3.0
const LIT_TOP := 4.0
const INK := 5.0
const EMIT := 6.0

## Plaster [lit (right wall), shade (left wall)], and the timber framing it.
const PLASTER := [Color("e0c290"), Color("b99769")]
const TIMBER := Color("4e3624")
const TIMBER_DARK := Color("35251a")
## Stone foot course under the plaster.
const PLINTH := [Color("8e8478"), Color("73695f")]
## Roofs as [lit, mid, dark, seam, ridge, outline].
const SLATE := [Color("6479a3"), Color("54698f"), Color("45587c"), Color("35435f"), Color("93a6c8"), Color("1d2335")]
const RED_TILE := [Color("bd6a40"), Color("a7532f"), Color("8c4428"), Color("6a3424"), Color("d08a5e"), Color("3b1c12")]
## Ink along wall footings and chimney edges.
const OUTLINE_WALL := Color("2a1c14")
## Town stone: [lit (right wall), shade (left wall)], the walkway, and the ink at its foot.
const STONE := [Color("9f9796"), Color("7f797d")]
const STONE_TOP := Color("b4aca8")
const OUTLINE_STONE := Color("3a3438")
## Banner cloth [blue, lit edge, cross].
const BANNER := [Color("1f45a6"), Color("3563c8"), Color("e8dcc0")]
const IRON := Color("6a5a55")
## A gateway's darkness.
const VOID := Color("171210")
## Temple sandstone [lit (right wall), shade (left wall)] and its teal roof [lit, mid, dark, seam, ridge, outline].
const SANDSTONE := [Color("d6c08c"), Color("b49c6a")]
const TEAL := [Color("4a9ba1"), Color("3e8f97"), Color("357a80"), Color("2c6469"), Color("7cc3c8"), Color("173a3d")]
## Wood for posts, planks, counters and barrels [lit, mid, shade].
const WOOD := [Color("9a6a3c"), Color("7e5530"), Color("5c3d22")]
## A dark interior seen through an open front, and its floor.
const INTERIOR := Color("2c221a")
const INTERIOR_FLOOR := Color("5a4632")
## Furnace glow [core, rim].
const FURNACE := [Color("ffe08a"), Color("ff8a2a")]
## Crops: wheat [light, mid, dark]; cabbage leaves [light, mid, dark]; soil.
const WHEAT := [Color("f5c24a"), Color("dca334"), Color("a8741f")]
const LEAF := [Color("8fb03a"), Color("5f8a2a"), Color("3d5e22")]
const SOIL := [Color("6e5236"), Color("5a432c")]
## Foliage [light, mid, dark, outline] for oaks and for pines, and bark.
const OAK := [Color("6a9434"), Color("44702e"), Color("2c4a27"), Color("172616")]
const PINE := [Color("5a7a30"), Color("35562f"), Color("253e27"), Color("14241a")]
const BARK := Color("5a3e26")
## Market produce.
const PRODUCE := [Color("d83a2a"), Color("e8a23a"), Color("8cc04a"), Color("f0d060"), Color("8a4ab0")]
## Barn planks [lit, shade, seam].
const PLANK := [Color("9c6c40"), Color("7e5532"), Color("573a22")]
const CHIMNEY := [Color("a39a92"), Color("847b75"), Color("5f5856")]
const CHIMNEY_CAP := Color("8a3a2a")
const DOOR := [Color("8a5a32"), Color("6a4226")]
## Window glow is emissive: the same at night as at noon.
const GLOW := Color("ffd98a")
const GLOW_RIM := Color("f0a040")
const WINDOW_OFF := Color("2a2220")
## Translucent detail lines: dark ink of a given strength, and a light sheen.
const SHADE_LINE := Color(0.08, 0.05, 0.04, 0.8)

## Multiplies every colour poly() and line() collect (ArtTuning's tint for baked decor); white leaves them as given.
static var color_mul := Color.WHITE
## Moves every textured quad tex() collects (its corners, in the flush target's space): a piece's tuned size about its
## ground point, inside one batch (PlantLayer; the floor bake scales with draw_set_transform instead). Identity leaves
## them where given; fills and lines never take it. Set it round the quads it is for and back to identity after; begin()
## resets it too, so a stray one never reaches the next drawing.
static var tex_xform := Transform2D.IDENTITY
## Wind (structure_art.gdshader and shaders/wind.gdshader move what carries a weight in UV.y). While wind_gain is not
## zero, each vertex drawn takes wind_gain x clamp((wind_from_y - y) / wind_span, 0, 1): no weight at the line
## wind_from_y, the full gain wind_span px beyond it (up for a positive span, down for a negative one). A positive
## gain sways, px across (a tree's crown); a negative one ripples (cloth, a banner). Art sets it round the parts that
## move and sets wind_gain back to 0 after.
static var wind_from_y := 0.0
static var wind_span := 1.0
static var wind_gain := 0.0
static var _pts := PackedVector2Array()
static var _cols := PackedColorArray()
static var _uvs := PackedVector2Array()
static var _idx := PackedInt32Array()
static var _line_pts := PackedVector2Array()
static var _line_cols := PackedColorArray()
## Drawing closed off by tex() calls, in call order: ["poly", idx, pts, cols, uvs] fills and
## ["tex", texture, idx, pts, cols, uvs] textured quads (same-texture neighbours share one). flush() emits these, then
## the open fills, then every line on top.
static var _segs: Array = []
## While recording, every flush is also kept, so the drawing can be replayed without running the art again.
static var _recording := false
static var _rec: Array = []
## The flip_h of the last tex() call (last_flip(), for tests).
static var _last_flip := false


## A stable number in [0, 1) for this seed and salt. Different salts give independent choices.
static func hash01(seed_value: int, salt: int) -> float:
	return float(absi(hash(Vector2i(seed_value & 0x7fffffff, salt * 7919 + 17))) % 100003) / 100003.0


## A stable choice in [0, n).
static func pick(seed_value: int, salt: int, n: int) -> int:
	return mini(int(hash01(seed_value, salt) * n), n - 1)


## The art plan a structure keeps from setup(): pure data from its seed, kind and role; empty for kinds with no art.
static func plan_for(s: Structure) -> Dictionary:
	match s.kind:
		Structure.Kind.HOUSE:
			return HouseArt.plan(s)
		Structure.Kind.KEEP, Structure.Kind.CASTLE_WALL, Structure.Kind.GATE:
			return StoneArt.plan(s)
		Structure.Kind.TEMPLE, Structure.Kind.BARRACKS:
			return CivicArt.plan(s)
		Structure.Kind.MARKET_STALL, Structure.Kind.BRIDGE, Structure.Kind.FARM_FIELD, Structure.Kind.TREE:
			return PropArt.plan(s)
		Structure.Kind.FOUNTAIN:
			return PropArt.plan(s)
	return {}


## Black ink at `strength` alpha, or a white sheen at `strength` alpha when `light` is true.
static func ink(strength: float, light := false) -> Color:
	return Color(1, 1, 1, strength) if light else Color(0.06, 0.04, 0.04, strength)


## The lighting code of a visible wall.
static func face_code(face: int) -> float:
	return LIT_LEFT if face == LEFT else LIT_RIGHT


## Start collecting a drawing (drops anything a previous draw left unflushed).
static func begin() -> void:
	wind_gain = 0.0
	tex_xform = Transform2D.IDENTITY
	_pts.clear()
	_cols.clear()
	_uvs.clear()
	_idx.clear()
	_line_pts.clear()
	_line_cols.clear()
	_segs.clear()
	_last_flip = false


## Hand what was collected to `ci` (fills, then lines on top) and start over.
static func flush(ci: CanvasItem) -> void:
	for s: Array in _segs:
		if s[0] == "poly":
			RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), s[1], s[2], s[3], s[4])
		else:
			RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), s[2], s[3], s[4], s[5],
				PackedInt32Array(), PackedFloat32Array(), (s[1] as Texture2D).get_rid())
	_segs.clear()
	_emit(ci, [_idx, _pts, _cols, _uvs, _line_pts, _line_cols])
	if _recording:
		_rec.append([_idx, _pts, _cols, _uvs, _line_pts, _line_cols])
		_idx = PackedInt32Array()
		_pts = PackedVector2Array()
		_cols = PackedColorArray()
		_uvs = PackedVector2Array()
		_line_pts = PackedVector2Array()
		_line_cols = PackedColorArray()
	else:
		begin()


## Start a drawing that is also recorded; take() hands the recording back.
static func record() -> void:
	begin()
	_recording = true
	_rec = []


static func take() -> Array:
	_recording = false
	var out := _rec
	_rec = []
	return out


## A recording's layers as one batch: every fill in order, then every line, each line cut out of the opaque fills
## of the layers drawn after its own, so it still shows only where it showed before. Two draw calls where each
## layer took two (the renderer pays per call, and a town shows dozens of houses). Done once per recording.
static func flatten(rec: Array) -> Array:
	if rec.size() < 2:
		return rec
	# Each layer's opaque fill triangles, with their boxes for a quick reject.
	var layer_tris: Array = []
	for b in rec:
		var idx: PackedInt32Array = b[0]
		var p: PackedVector2Array = b[1]
		var c: PackedColorArray = b[2]
		var list: Array = []
		for t in range(0, idx.size(), 3):
			if c[idx[t]].a < 0.99:
				continue
			var a := p[idx[t]]
			var bb := p[idx[t + 1]]
			var cc := p[idx[t + 2]]
			if absf((bb - a).cross(cc - a)) < 0.5:
				continue
			list.append([Rect2(a, Vector2.ZERO).expand(bb).expand(cc), PackedVector2Array([a, bb, cc])])
		layer_tris.append(list)
	var idx_out := PackedInt32Array()
	var pts_out := PackedVector2Array()
	var cols_out := PackedColorArray()
	var uvs_out := PackedVector2Array()
	var lpts_out := PackedVector2Array()
	var lcols_out := PackedColorArray()
	for i in rec.size():
		var b: Array = rec[i]
		var base := pts_out.size()
		for k in (b[0] as PackedInt32Array):
			idx_out.append(k + base)
		pts_out.append_array(b[1])
		cols_out.append_array(b[2])
		uvs_out.append_array(b[3])
		var lp: PackedVector2Array = b[4]
		var lc: PackedColorArray = b[5]
		for k in range(0, lp.size(), 2):
			var pieces: Array = [PackedVector2Array([lp[k], lp[k + 1]])]
			var box := Rect2(lp[k], Vector2.ZERO).expand(lp[k + 1]).grow(0.5)
			for j in range(i + 1, rec.size()):
				for tri: Array in layer_tris[j]:
					if pieces.is_empty():
						break
					if not (tri[0] as Rect2).intersects(box):
						continue
					var next: Array = []
					for piece: PackedVector2Array in pieces:
						next.append_array(Geometry2D.clip_polyline_with_polygon(piece, tri[1]))
					pieces = next
			for piece: PackedVector2Array in pieces:
				for m in piece.size() - 1:
					lpts_out.append(piece[m])
					lpts_out.append(piece[m + 1])
					lcols_out.append(lc[k >> 1])
	return [[idx_out, pts_out, cols_out, uvs_out, lpts_out, lcols_out]]


## Draw a recording again: nothing in it depends on the light, which the shader applies.
static func replay(ci: CanvasItem, rec: Array) -> void:
	for b in rec:
		_emit(ci, b)


static func _emit(ci: CanvasItem, b: Array) -> void:
	if not (b[0] as PackedInt32Array).is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), b[0], b[1], b[2], b[3])
	if not (b[4] as PackedVector2Array).is_empty():
		ci.draw_multiline_colors(b[4], b[5], -1.0)


## The textured rectangle `src` of `tex`, top-left at `dst` (px, in the flush target's space), tinted `c` (and by
## color_mul), drawn in call order with the fills around it (decor sprites, DecorSprites). `flip_h` mirrors it left to
## right in the same rect (its left and right u swap). Not while recording.
## `to`: the size it is drawn at, when that is not its own (a picture with finer pixels than the world's: DecorSprites' "scale").
static func tex(t: Texture2D, src: Rect2, dst: Vector2, c := Color.WHITE, flip_h := false, to := Vector2.ZERO) -> void:
	if _recording:
		push_error("ArtKit.tex: textured quads are not recorded")
		return
	if color_mul != Color.WHITE:
		c = Color(c.r * color_mul.r, c.g * color_mul.g, c.b * color_mul.b, c.a)
	_close_fills()
	var seg: Array
	if not _segs.is_empty() and _segs[-1][0] == "tex" and _segs[-1][1] == t:
		seg = _segs[-1]
	else:
		seg = ["tex", t, PackedInt32Array(), PackedVector2Array(), PackedColorArray(), PackedVector2Array()]
		_segs.append(seg)
	var ts := Vector2(t.get_size())
	var base := (seg[3] as PackedVector2Array).size()
	_last_flip = flip_h
	var corners := [Vector2.ZERO, Vector2(src.size.x, 0), src.size, Vector2(0, src.size.y)]
	for k in 4:
		var corner: Vector2 = corners[k] if to == Vector2.ZERO else (corners[k] as Vector2) / src.size * to
		seg[3].append(tex_xform * (dst + corner))
		seg[4].append(c)
		# Flipped, each corner samples the source at its mirror column (left u <-> right u).
		var u: Vector2 = corners[k]
		if flip_h:
			u.x = src.size.x - u.x
		seg[5].append((src.position + u) / ts)
	for k in [0, 1, 2, 0, 2, 3]:
		seg[2].append(base + k)


## Close the open fills into a "poly" segment (tex() keeps them under what it draws next).
static func _close_fills() -> void:
	if _idx.is_empty():
		return
	_segs.append(["poly", _idx, _pts, _cols, _uvs])
	_idx = PackedInt32Array()
	_pts = PackedVector2Array()
	_cols = PackedColorArray()
	_uvs = PackedVector2Array()


## The last pending textured quad, for tests: [source rect (texture px; a flipped quad's too), top-left (px)]; [] when
## there is none.
static func last_quad() -> Array:
	for i in range(_segs.size() - 1, -1, -1):
		var seg: Array = _segs[i]
		if seg[0] == "tex":
			var uv: PackedVector2Array = seg[5]
			var pts: PackedVector2Array = seg[3]
			var ts := Vector2((seg[1] as Texture2D).get_size())
			var n := uv.size()
			return [Rect2(uv[n - 4] * ts, (uv[n - 2] - uv[n - 4]) * ts).abs(), pts[n - 4]]
	return []


## The flip_h of the last tex() call, for tests (false after begin()).
static func last_flip() -> bool:
	return _last_flip


## The pending segments, for tests: ["poly", vertex count] or ["tex", texture, quad count].
static func segments() -> Array:
	var out := []
	for s: Array in _segs:
		if s[0] == "poly":
			out.append(["poly", (s[2] as PackedVector2Array).size()])
		else:
			out.append(["tex", s[1], (s[3] as PackedVector2Array).size() / 4])
	return out


## One flat triangle or convex quad (3 or 4 points) in unlit colour `c`, lit by `code`. While wind_gain is set,
## each vertex also takes its wind weight (see wind_gain).
static func poly(p: PackedVector2Array, c: Color, code: float) -> void:
	if color_mul != Color.WHITE:
		c = Color(c.r * color_mul.r, c.g * color_mul.g, c.b * color_mul.b, c.a)
	var base := _pts.size()
	_pts.append_array(p)
	if wind_gain != 0.0:
		for i in p.size():
			_cols.append(c)
			_uvs.append(Vector2(code, wind_gain * clampf((wind_from_y - p[i].y) / wind_span, 0.0, 1.0)))
	else:
		var uv := Vector2(code, 0.0)
		for i in p.size():
			_cols.append(c)
			_uvs.append(uv)
	_idx.append(base)
	_idx.append(base + 1)
	_idx.append(base + 2)
	if p.size() == 4:
		_idx.append(base)
		_idx.append(base + 2)
		_idx.append(base + 3)


## poly() with each vertex's wind weight given outright (see wind_gain), for moving parts whose weight does not
## follow height (an awning's front edge).
static func poly_wind(p: PackedVector2Array, c: Color, code: float, w: PackedFloat32Array) -> void:
	var gain := wind_gain
	wind_gain = 0.0
	poly(p, c, code)
	wind_gain = gain
	var first := _uvs.size() - p.size()
	for i in p.size():
		_uvs[first + i] = Vector2(code, w[i])


## A flat convex polygon of any number of points, as a triangle fan from its first point.
static func fan(p: PackedVector2Array, c: Color, code: float) -> void:
	for i in range(1, p.size() - 1):
		poly(PackedVector2Array([p[0], p[i], p[i + 1]]), c, code)


## One hairline (1 px at any zoom). Its colour is final: use ink() for detail over lit surfaces.
static func line(a: Vector2, b: Vector2, c: Color) -> void:
	if color_mul != Color.WHITE and c.a >= 0.99:
		c = Color(c.r * color_mul.r, c.g * color_mul.g, c.b * color_mul.b, c.a)
	_line_pts.append(a)
	_line_pts.append(b)
	_line_cols.append(c)


## A filled convex polygon around `c` of `n` points with radii `r` (x, y), as a triangle fan.
static func blob(c: Vector2, r: Vector2, col: Color, code: float, n := 8) -> void:
	var prev := c + Vector2(r.x, 0)
	for i in range(1, n + 1):
		var ang := TAU * i / n
		var p := c + Vector2(cos(ang) * r.x, sin(ang) * r.y)
		poly(PackedVector2Array([c, prev, p]), col, code)
		prev = p


## Block masonry on a wall between heights h0..h1 and along u0..u1: dark mortar under blocks that each take a
## hashed shade of `base`. Mortar courses are lines (mortar_lines()), drawn later over everything in the flush.
static func masonry(s: Structure, face: int, h0: float, h1: float, base: Color, salt: int, course := 6.0,
		block := 12.0, u0 := 0.0, u1 := 1.0, tint := 0.16) -> void:
	face_quad(s, face, u0, u1, h0, h1, base.darkened(0.3))
	var px := maxf(face_px(s, face), 1.0)
	var x_from := u0 * px
	var x_to := u1 * px
	var rows := ceili((h1 - h0) / course)
	for row in rows:
		var y0 := h0 + row * course
		var y1 := minf(y0 + course, h1)
		var x := x_from - (block * 0.5 if row % 2 == 1 else 0.0)
		var i := 0
		while x < x_to:
			var xa := maxf(x, x_from)
			var xb := minf(x + block, x_to)
			if xb - xa >= 2.0:
				var t := (hash01(s.rng.seed, salt + face * 100003 + row * 211 + i) - 0.5) * tint
				var bc := base.lightened(t) if t > 0.0 else base.darkened(-t)
				face_quad(s, face, (xa + (1.0 if xa > x_from else 0.0)) / px, xb / px, y0 + 1.0, y1, bc)
			x += block
			i += 1


## Mortar courses for masonry(): ink lines every `course` px between h0 and h1.
static func mortar_lines(s: Structure, face: int, h0: float, h1: float, course := 6.0, u0 := 0.0, u1 := 1.0,
		strength := 0.3) -> void:
	for row in range(1, ceili((h1 - h0) / course)):
		face_line(s, face, u0, h0 + row * course, u1, h0 + row * course, ink(strength))


## Screen point (structure-local) on a visible wall: `u` along it (0 far corner, 1 front corner), `h` px up.
static func face_pt(s: Structure, face: int, u: float, h: float) -> Vector2:
	return s._s[face].lerp(s._s[2], u) + Vector2(0, -h)


## Width of a visible wall in screen px.
static func face_px(s: Structure, face: int) -> float:
	return absf(s._s[2].x - s._s[face].x)


## A parallelogram on a wall spanning u0..u1 and h0..h1: it leans with the wall, the way iso pixel art draws a
## window. Lit as that wall unless `code` says otherwise.
static func face_quad(s: Structure, face: int, u0: float, u1: float, h0: float, h1: float, c: Color,
		code := -1.0) -> void:
	poly(PackedVector2Array([face_pt(s, face, u0, h0), face_pt(s, face, u1, h0), face_pt(s, face, u1, h1),
		face_pt(s, face, u0, h1)]), c, face_code(face) if code < 0.0 else code)


## Hairline on a wall from (u0, h0) to (u1, h1).
static func face_line(s: Structure, face: int, u0: float, h0: float, u1: float, h1: float, c: Color) -> void:
	line(face_pt(s, face, u0, h0), face_pt(s, face, u1, h1), c)


## A framed window centred at `u` with its sill at `h`: `w` px wide, `tall` px high, glowing when `lit`, with a
## mullion. `frame` is the (unlit) timber colour. `strength` (0-1) takes a lit window's glow that share of the way from the
## dark pane (House Life's DAY windows, HouseLife.DAY_WINDOW); 1 is the full glow.
static func window(s: Structure, face: int, u: float, h: float, w: float, tall: float, lit: bool, frame: Color,
		strength := 1.0) -> void:
	var du := w / maxf(face_px(s, face), 1.0)
	var fu := 1.0 / maxf(face_px(s, face), 1.0)
	face_quad(s, face, u - du * 0.5 - fu, u + du * 0.5 + fu, h - 1.0, h + tall + 1.0, frame)
	if lit:
		var full := strength >= 1.0
		face_quad(s, face, u - du * 0.5, u + du * 0.5, h, h + tall, GLOW_RIM if full else WINDOW_OFF.lerp(GLOW_RIM, strength), EMIT)
		face_quad(s, face, u - du * 0.5 + fu, u + du * 0.5, h + 1.0, h + tall, GLOW if full else WINDOW_OFF.lerp(GLOW, strength), EMIT)
	else:
		face_quad(s, face, u - du * 0.5, u + du * 0.5, h, h + tall, WINDOW_OFF)
	face_line(s, face, u, h, u, h + tall, ink(0.7))
