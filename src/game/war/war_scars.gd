class_name WarScars
extends Node2D
const BPX168 := preload("res://src/core/bench_prof.gd")
## The battle's scars (Crusade War polish, lane B): a decal layer that builds up through the battle and stays, so the field at 3:00 is not the field at 0:00.
##   - trampled ground: the march paths and the fighting grounds churn to dark mud, cell by cell (CELL), the more feet the darker;
##   - bodies: every fallen figure lies on after the town's Remains lets it go (Remains keeps one LIFE seconds; here it is kept for good, as its last death pose);
##   - broken spears and shields, scattered where the dead fell, in each side's own colours (half-size sprites);
##   - a dropped standard where a bearer fell and where a squad broke and ran;
##   - scorch (fire, lightning), craters (blows that tear the ground) and blight stains from the powers, at the cast's spot;
##   - at the end (win or loss), crows: a few circle, land among the dead and peck, over the quiet field and its smoke.
## Every list is capped (the oldest decal lapses first), the ground decals are polygons in one canvas item and redrawn only when something changed (twice a second at
## most), the sprites are one atlas batch and the bodies one batch of the people atlas: three canvas items however many decals. The crows are a fourth, redrawn ten times a second.
## It reads the director (squads, phase, bearers) and the crowd's Remains; the one thing it is told is a cast (cast(), from CrusadeDirector.cast_begin).

const TICK := 0.5
const CELL := 0.5
const CAP_CELLS := 1600
const CAP_SCORCH := 48
const CAP_CRATERS := 16
const CAP_BLIGHT := 16
## The baked ground: one screen pixel (one art pixel) per texel, 4 x 4 chunks over the field's 4096 x 2048 px (only the chunks a mark touches exist).
const TEXEL := 1
const ORIGIN := Vector2(-2048.0, -1024.0)
const CHUNK_W := 1024
const CHUNK_H := 512
const CHUNKS_X := 4
const CHUNKS_Y := 4
const CAP_DEBRIS := 14
const CAP_BANNERS := 14
const CAP_BODIES := 180
const CROWS := 11
## A remain that lapsed younger than this was taken up (raised, carried off), not left lying.
const LEFT_LYING := 16.0
const FIRE_KEYS := ["smite", "ember", "solaris", "dragon", "cinder", "tempest", "hellspark"]
const CRATER_KEYS := ["tornado", "shatter", "tsunami", "scatter", "serpent"]
const BLIGHT_KEYS := ["blight", "pestilence", "swallow", "gravetide"]
## One in this many bodies leaves a broken spear or shield behind.
const DEBRIS_EVERY := 5
## A body or a piece of gear is not laid where this many already lie within this reach (the density per area is capped).
const CROWD_REACH := 1.1
const CROWD_MAX := 2
## The persistent bodies and gear sit in the ground's values, never brighter than it.
const BODY_TINT := Color(0.50, 0.45, 0.42)
const FLAT_TINT := Color(0.62, 0.58, 0.55)
## Feet wear only the road and its shoulders (a march path).
const PATH_REACH := 4.2

var director: MissionDirector
var crowd: Crowd
var field: WarField

var _clock := 0.0
var _acc := 0.0
var _chunks := {}
var _dirty_chunks := {}
var _dirty_flat := true
var _dirty_bodies := true
var _cells := {}
var _scorch: Array[Dictionary] = []
var _craters: Array[Dictionary] = []
var _blight: Array[Dictionary] = []
var _debris: Array[Dictionary] = []
var _banners: Array[Dictionary] = []
var _bodies: Array[Dictionary] = []
var _prev := {}
var _tracked := {}
var _fled_squads := {}
var _deaths := 0
var _ended := false
var _crows: Array[Dictionary] = []
var _ground: Node2D
var _flat: Layer
var _body_layer: Layer
var _crow_layer: Layer
var _tex_ok := false
var _road := PackedVector2Array()


class Layer extends Node2D:
	var scars: WarScars
	var kind: StringName

	func _draw() -> void:
		var t__ := BPX168.begin()
		_draw__raw()
		BPX168.add(&"d:war_scars/in", t__)
		BPX168.count(&"nd:war_scars/in")


	func _draw__raw() -> void:
		scars._draw_layer(self)


func setup(f: WarField, d: MissionDirector, c: Crowd) -> WarScars:
	field = f
	director = d
	crowd = c
	name = "WarScars"
	z_index = WarFieldArt.FLAT_Z + 2  # on the ground: over the marks, under every figure
	_ground = Node2D.new()
	_ground.name = "ground"
	add_child(_ground)
	_flat = _layer(&"flat")
	_body_layer = _layer(&"bodies")
	_crow_layer = _layer(&"crows")
	_crow_layer.z_index = 1
	_body_layer.material = WarPalette.material()
	_body_layer.modulate = BODY_TINT
	_flat.modulate = FLAT_TINT
	_road = f.road()  # a militia body keeps the key-green swap
	if is_instance_valid(crowd) and is_instance_valid(crowd._field):
		crowd._field.enemy_killed.connect(_on_killed)
	return self


func _layer(kind: StringName) -> Layer:
	var l := Layer.new()
	l.name = String(kind)
	l.scars = self
	l.kind = kind
	add_child(l)
	return l


func _exit_tree() -> void:
	if is_instance_valid(crowd) and is_instance_valid(crowd._field) and crowd._field.enemy_killed.is_connected(_on_killed):
		crowd._field.enemy_killed.disconnect(_on_killed)


# --- what is told ----------------------------------------------------------------------------------------------------------------------

## A power was cast at `at` (ground): its mark on the ground.
func cast(key: String, at: Vector2) -> void:
	if not WarField.MAP.has_point(at):
		return
	var h := absi(hash([key, roundi(at.x * 10.0), roundi(at.y * 10.0)]))
	if FIRE_KEYS.has(key):
		_add(_scorch, {"at": at, "r": 0.8 + float(h % 5) * 0.12, "seed": h, "fire": true}, CAP_SCORCH)
		_paint_scorch(_scorch[-1])
	if CRATER_KEYS.has(key):
		_add(_craters, {"at": at, "r": 0.45 + float(h % 4) * 0.07, "seed": h}, CAP_CRATERS)
		_paint_crater(_craters[-1])
	if BLIGHT_KEYS.has(key):
		_add(_blight, {"at": at, "r": 1.1 + float(h % 4) * 0.14, "seed": h}, CAP_BLIGHT)
		_paint_blight(_blight[-1])


## Whether `max_n` of the list's pieces already lie within CROWD_REACH of `at`.
static func _crowded(list: Array[Dictionary], key: String, at: Vector2, max_n := CROWD_MAX) -> bool:
	var n := 0
	for d: Dictionary in list:
		if (d[key] as Vector2).distance_to(at) < CROWD_REACH:
			n += 1
	return n >= max_n


static func _add(list: Array[Dictionary], d: Dictionary, cap: int) -> void:
	list.append(d)
	if list.size() > cap:
		list.remove_at(0)


func _on_killed(e: DummyEnemy, _kind: StringName) -> void:
	var p := e as Person
	if p == null or p.side == 0:
		return
	_deaths += 1
	var at := p.ground_pos
	var h := absi(hash([_deaths, roundi(at.x * 10.0)]))
	if _deaths % DEBRIS_EVERY == 0 and not _crowded(_debris, "at", at, 1):
		var ours := p.side == WarSquad.SIDE_OURS
		_add(_debris, {"set": "debris_ours" if ours else "debris_halcyon", "at": at + Vector2(float(h % 7) - 3.0, float((h / 7) % 7) - 3.0) * 0.16}, CAP_DEBRIS)
		_dirty_flat = true
	if director is CrusadeDirector and (director as CrusadeDirector).bearers.has(p):
		_drop_banner(at, p.side == WarSquad.SIDE_OURS)


func _drop_banner(at: Vector2, ours: bool) -> void:
	if _over_hole(at):
		return  # (it fell with its bearer)
	_add(_banners, {"set": "dropped_banner_ours" if ours else "dropped_banner_halcyon", "at": at}, CAP_BANNERS)
	_dirty_flat = true


## Whether the ground at `at` has fallen away (Crusade War 4: a pit, a crack).
func _over_hole(at: Vector2) -> bool:
	return director is CrusadeDirector and (director as CrusadeDirector).over_hole(at)


## What lay where the ground fell away went down with it, and does not come back when a pit closes: the standards, the gear, the bodies.
func _sink() -> void:
	if not director is CrusadeDirector or (director as CrusadeDirector).hazards == null or (director as CrusadeDirector).hazards.count() == 0:
		return
	for list: Array[Dictionary] in [_banners, _debris, _bodies]:
		for i in range(list.size() - 1, -1, -1):
			if _over_hole(list[i].get("at", list[i].get("pos"))):
				list.remove_at(i)
				_dirty_flat = true
				_dirty_bodies = true


# --- the tick --------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var t__ := BPX168.begin()
	_process__raw(delta)
	BPX168.add(&"p:war_scars", t__)


func _process__raw(delta: float) -> void:
	_clock += delta
	_acc += delta
	if _ended:
		_crow_layer.queue_redraw()
	if _acc < TICK:
		return
	_acc = 0.0
	_trample()
	_remains()
	_routs()
	_sink()
	if not _ended and director is CrusadeDirector and (director as CrusadeDirector).phase != CrusadeDirector.Phase.BATTLE:
		_end_field()
	if not _dirty_chunks.is_empty():  # one chunk's upload a tick (2 MB each): no frame carries them all
		var k: Vector2i = _dirty_chunks.keys()[0]
		var ch: Dictionary = _chunks[k]
		(ch.tex as ImageTexture).update(ch.img)
		_dirty_chunks.erase(k)
	if _dirty_flat:
		_dirty_flat = false
		_flat.queue_redraw()
	if _dirty_bodies:
		_dirty_bodies = false
		_body_layer.queue_redraw()


## Feet churn the ground: every figure that moved since the last tick wears its cell down.
func _trample() -> void:
	if not director is CrusadeDirector:
		return
	var d := director as CrusadeDirector
	for list: Array in [d.halcyon, d.ours]:
		for sq: WarSquad in list:
			for p: Person in sq.roster():
				if not is_instance_valid(p) or not p.is_alive():
					continue
				var id := p.get_instance_id()
				var now := p.ground_pos
				var was: Vector2 = _prev.get(id, now)
				_prev[id] = now
				if now.distance_to(was) < 0.12 or not WarField.MAP.has_point(now) or WarFarm.road_dist(_road, now) > PATH_REACH:
					continue
				var key := Vector2i(floori(now.x / CELL), floori(now.y / CELL))
				if not _cells.has(key) and _cells.size() >= CAP_CELLS:
					continue
				var worn := int(_cells.get(key, 0))
				_cells[key] = mini(worn + 1, 8)
				if worn < 8:
					_paint_cell(key, worn + 1)


## The Remains the town lets go of stay lying: a body that lapsed (not one taken up) becomes a decal.
func _remains() -> void:
	if not is_instance_valid(crowd) or crowd.remains == null:
		return
	var rem: Remains = crowd.remains
	var now := {}
	for r: Remains.Remain in rem.all():
		now[r] = true
		_tracked[r] = {"pos": r.pos, "design": r.design, "facing": r.facing}
	for r: Variant in _tracked.keys():
		if now.has(r) or rem.holds(r):
			continue
		var t: Dictionary = _tracked[r]
		_tracked.erase(r)
		if rem.age(r) >= LEFT_LYING and WarField.MAP.has_point(t.pos) and not _crowded(_bodies, "pos", t.pos):
			_add(_bodies, t, CAP_BODIES)
			_dirty_bodies = true


## A squad that broke and ran drops its standard where it stood.
func _routs() -> void:
	if not director is CrusadeDirector:
		return
	var d := director as CrusadeDirector
	for list: Array in [d.halcyon, d.ours]:
		for sq: WarSquad in list:
			if _fled_squads.has(sq) or sq.started() < 2 or sq.fled() * 2 < sq.started():
				continue
			_fled_squads[sq] = true
			if sq.alive_count() > 0:
				_drop_banner(sq.lead(), sq.side == WarSquad.SIDE_OURS)


# --- the end: crows ---------------------------------------------------------------------------------------------------------------------

func _end_field() -> void:
	_ended = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261215
	var heart := WarField.MAP.get_center()
	if not _bodies.is_empty():
		heart = Vector2.ZERO
		for b: Dictionary in _bodies:
			heart += b.pos
		heart /= float(_bodies.size())
	for i in CROWS:
		var perch: Vector2 = heart + Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-7.0, 7.0))
		if not _bodies.is_empty() and i % 2 == 0:
			perch = (_bodies[rng.randi() % _bodies.size()].pos as Vector2) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.4, 0.4))
		perch = Vector2(clampf(perch.x, -38.0, 33.0), clampf(perch.y, -22.0, 22.0))
		_crows.append({"centre": heart + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.0, 3.0)), "radius": rng.randf_range(3.5, 9.0),
			"ang": rng.randf() * TAU, "spd": rng.randf_range(0.5, 0.9) * (1.0 if i % 2 == 0 else -1.0), "alt": rng.randf_range(44.0, 78.0),
			"land_at": rng.randf_range(2.5, 11.0), "perch": perch, "t0": _clock, "seed": rng.randi() % 100})
	_crow_layer.queue_redraw()


## How many crows fly or sit (the tests read it).
func crows() -> int:
	return _crows.size()


func has_ended() -> bool:
	return _ended


# --- numbers for the tests and the report -----------------------------------------------------------------------------------------------

func counts() -> Dictionary:
	return {"cells": _cells.size(), "scorch": _scorch.size(), "craters": _craters.size(), "blight": _blight.size(), "debris": _debris.size(),
		"banners": _banners.size(), "bodies": _bodies.size(), "crows": _crows.size()}


## Records a body by hand (the tests, and a replay).
func lay_body(at: Vector2, design: String, facing: int) -> void:
	if _crowded(_bodies, "pos", at):
		return
	_add(_bodies, {"pos": at, "design": design, "facing": facing}, CAP_BODIES)
	_dirty_bodies = true


# --- drawing ---------------------------------------------------------------------------------------------------------------------------

func _draw_layer(l: Layer) -> void:
	match l.kind:
		&"flat":
			_draw_flat(l)
		&"bodies":
			_draw_bodies(l)
		&"crows":
			_draw_crows(l)


# --- the baked ground ------------------------------------------------------------------------------------------------------------------
# Worn ground, scorch, craters and stains are painted once, when they happen, into a few image chunks (one screen pixel (one art pixel) per texel, touched chunks only, each one
# Sprite2D): a battle's hundreds of dabs cost a handful of draw calls and no per-frame replay.

func _chunk(cx: int, cy: int) -> Dictionary:
	var k := Vector2i(cx, cy)
	if not _chunks.has(k):
		var img := Image.create_empty(CHUNK_W, CHUNK_H, false, Image.FORMAT_RGBA8)
		var spr := Sprite2D.new()
		spr.centered = false
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.scale = Vector2(float(TEXEL), float(TEXEL))
		spr.position = Vector2(ORIGIN.x + cx * CHUNK_W * TEXEL, ORIGIN.y + cy * CHUNK_H * TEXEL)
		var tex := ImageTexture.create_from_image(img)
		spr.texture = tex
		_ground.add_child(spr)
		_chunks[k] = {"img": img, "tex": tex}
	return _chunks[k]


## A screen-pixel rect painted over the baked ground (alpha over).
func _r(r: Rect2, col: Color) -> void:
	var x0 := floori((r.position.x - ORIGIN.x) / float(TEXEL))
	var y0 := floori((r.position.y - ORIGIN.y) / float(TEXEL))
	var x1 := maxi(ceili((r.end.x - ORIGIN.x) / float(TEXEL)), x0 + 1)
	var y1 := maxi(ceili((r.end.y - ORIGIN.y) / float(TEXEL)), y0 + 1)
	x0 = maxi(x0, 0)
	y0 = maxi(y0, 0)
	x1 = mini(x1, CHUNKS_X * CHUNK_W)
	y1 = mini(y1, CHUNKS_Y * CHUNK_H)
	for cy in range(y0 / CHUNK_H, (y1 - 1) / CHUNK_H + 1):
		for cx in range(x0 / CHUNK_W, (x1 - 1) / CHUNK_W + 1):
			var ch := _chunk(cx, cy)
			var img: Image = ch.img
			var ox := cx * CHUNK_W
			var oy := cy * CHUNK_H
			for y in range(maxi(y0, oy), mini(y1, oy + CHUNK_H)):
				for x in range(maxi(x0, ox), mini(x1, ox + CHUNK_W)):
					var dst := img.get_pixel(x - ox, y - oy)
					var oa := col.a + dst.a * (1.0 - col.a)
					var out := Color((col.r * col.a + dst.r * dst.a * (1.0 - col.a)) / oa, (col.g * col.a + dst.g * dst.a * (1.0 - col.a)) / oa, (col.b * col.a + dst.b * dst.a * (1.0 - col.a)) / oa, oa)
					img.set_pixel(x - ox, y - oy, out)
			_dirty_chunks[Vector2i(cx, cy)] = true


## A polygon (screen points) filled in 1-pixel scanlines.
func _fill(pts: PackedVector2Array, col: Color) -> void:
	var lo := pts[0].y
	var hi := pts[0].y
	for p: Vector2 in pts:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var y := lo + 1.0
	while y < hi:
		var xs: Array[float] = []
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			if (a.y <= y and b.y > y) or (b.y <= y and a.y > y):
				xs.append(a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			_r(Rect2(roundf(xs[k]), y, roundf(xs[k + 1]) - roundf(xs[k]), 1.0), col)
		y += 1.0


func _blob(at: Vector2, r: float, seed_: int, col: Color, squash := 1.0) -> void:
	var pts := PackedVector2Array()
	for k in 18:
		var a := float(k) / 18.0 * TAU
		var rr := r * (0.82 + float(TownFloor._hash(seed_ + k * 5, k * 3 + 1) % 36) / 100.0)
		pts.append(Iso.ground_to_screen(at + Vector2(cos(a), sin(a) * squash) * rr).round())
	_fill(pts, col)


## One more pair of feet on a cell: fine grit at the art's pixel scale (single pixels of mud and boot-scuff), and under the second and fifth a faint damp tint.
func _paint_cell(key: Vector2i, n: int) -> void:
	var h := TownFloor._hash(key.x * 7 + 3, key.y * 13 + 5)
	var c := (Vector2(key) + Vector2(0.5, 0.5)) * CELL
	if n == 2 or n == 5:  # soft mud tint: scattered faint pixels over the cell's neighbourhood
		for k in 16:
			var hh := TownFloor._hash(h + k * 29 + n * 101, k * 7 + 3)
			var g := c + Vector2(float(hh % 21) - 10.0, float((hh / 21) % 21) - 10.0) * 0.036
			_r(Rect2(Iso.ground_to_screen(g).round(), Vector2.ONE), Color(0.30, 0.21, 0.12, 0.10 + float(hh % 5) * 0.02))
	for k in 5:  # grit: this step's pixels
		var hh := TownFloor._hash(h + (n * 5 + k) * 17, k * 5 + n)
		var g := c + Vector2(float(hh % 17) - 8.0, float((hh / 17) % 17) - 8.0) * 0.03
		var dark := hh % 3 == 0
		_r(Rect2(Iso.ground_to_screen(g).round(), Vector2.ONE), Color(0.17, 0.11, 0.07, 0.34) if dark else Color(0.33, 0.24, 0.15, 0.30))


func _paint_scorch(s: Dictionary) -> void:
	_blob(s.at, s.r, s.seed, Color(0.12, 0.10, 0.09, 0.55))
	_blob(s.at, s.r * 0.62, s.seed + 3, Color(0.06, 0.05, 0.05, 0.7))
	for k in 5:
		var h := TownFloor._hash(int(s.seed) + k * 11, k + 2)
		var p := Iso.ground_to_screen(s.at + Vector2(float(h % 9) - 4.0, float((h / 9) % 9) - 4.0) * s.r * 0.14).round()
		_r(Rect2(p, Vector2(2, 1)), Color(0.62, 0.30, 0.12, 0.7))


func _paint_blight(b: Dictionary) -> void:
	_blob(b.at, b.r, b.seed, Color(0.10, 0.20, 0.09, 0.5))
	_blob(b.at, b.r * 0.6, b.seed + 9, Color(0.07, 0.13, 0.07, 0.55))


func _paint_crater(c: Dictionary) -> void:
	_blob(c.at, c.r * 1.25, c.seed, Color(0.40, 0.31, 0.20, 0.8), 0.9)  # the thrown-up rim
	_blob(c.at, c.r * 0.95, c.seed + 5, Color(0.24, 0.17, 0.11, 0.9), 0.9)
	_blob(c.at + Vector2(-0.12, -0.08), c.r * 0.55, c.seed + 7, Color(0.14, 0.10, 0.07, 0.85), 0.9)
	for k in 6:
		var h := TownFloor._hash(int(c.seed) + k * 7, k * 3 + 4)
		var a := float(h % 628) / 100.0
		var p := Iso.ground_to_screen(c.at + Vector2(cos(a), sin(a)) * c.r * (1.3 + float(h % 5) * 0.12)).round()
		_r(Rect2(p, Vector2(2, 1)), Color(0.49, 0.40, 0.29))


func _draw_flat(l: Layer) -> void:
	var tex := WarFieldAtlas.texture()
	if tex == null:
		return
	var list: Array[Dictionary] = []
	list.append_array(_debris)
	list.append_array(_banners)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.x + a.at.y < b.at.x + b.at.y)
	for d: Dictionary in list:
		if WarFieldAtlas.has(d.set):
			WarFieldAtlas.draw(l, d.set, Iso.ground_to_screen(d.at).round())


func _draw_bodies(l: Layer) -> void:
	if not SpriteArt.on() or not PeopleArt.ready():
		return
	for b: Dictionary in _bodies:
		var design: String = b.design
		if not PeopleArt.has(design):
			continue
		var info := PeopleArt.info(design)
		var row := 4 * 4 + int(b.facing)  # the "death" animation's row, its last frame
		var n: int = info[4][row]
		var cell: Vector2 = info[3]
		var src := Rect2(info[0] + Vector2((n - 1) * cell.x, info[9][row] * cell.y), cell)
		l.draw_texture_rect_region(info[6], PeopleArt.dst(info, Iso.ground_to_screen(b.pos)), src)


func _draw_crows(l: Layer) -> void:
	var black := Color(0.07, 0.07, 0.10)
	var sheen := Color(0.22, 0.24, 0.34)
	for c: Dictionary in _crows:
		var t := _clock - float(c.t0)
		var landed: bool = t >= float(c.land_at)
		var pos: Vector2
		var alt := 0.0
		if not landed:
			var a: float = float(c.ang) + t * float(c.spd)
			var ground: Vector2 = c.centre + Vector2(cos(a), sin(a) * 0.7) * float(c.radius)
			pos = Iso.ground_to_screen(ground)
			alt = float(c.alt) + sin(t * 1.3 + float(c.seed)) * 4.0
			# the wings: two strokes, up and down
			var up := int(t * 6.0 + float(c.seed)) % 2 == 0
			var p := (pos + Vector2(0.0, -alt)).round()
			l.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(5, 3)), black)  # body
			l.draw_rect(Rect2(p + Vector2(-7, -2 if up else 1), Vector2(5, 2)), black)  # wings, up or down
			l.draw_rect(Rect2(p + Vector2(3, -2 if up else 1), Vector2(5, 2)), black)
			l.draw_rect(Rect2(p + Vector2(3, 0), Vector2(2, 1)), sheen)
		else:
			var tl := t - float(c.land_at)
			pos = Iso.ground_to_screen(c.perch)
			# the last of the glide down, then pecks and the odd hop
			alt = maxf(18.0 - tl * 30.0, 0.0)
			var peck := 1.0 if (int(tl * 2.0 + float(c.seed)) % 5 == 0 and alt <= 0.0) else 0.0
			var hop := 2.0 if int(tl * 0.6 + float(c.seed)) % 7 == 0 and fmod(tl * 3.0, 1.0) < 0.3 else 0.0
			var p := (pos + Vector2(0.0, -alt - hop)).round()
			l.draw_rect(Rect2(p + Vector2(-3, -4 + peck), Vector2(6, 4)), black)  # body
			l.draw_rect(Rect2(p + Vector2(2, -6 + peck * 2.0), Vector2(3, 3)), black)  # head
			l.draw_rect(Rect2(p + Vector2(5, -5 + peck * 2.0), Vector2(2, 1)), sheen)  # beak
			l.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(1, 2)), black)  # feet
			l.draw_rect(Rect2(p + Vector2(1, 0), Vector2(1, 2)), black)
