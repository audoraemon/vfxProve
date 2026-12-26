class_name HouseDayLife
extends Node2D
const BPX122 := preload("res://src/core/bench_prof.gd")
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md): day life not tied to people (section 7): washing lines,
## window boxes, birds on the roof ridges and the cat on the step. By day only (hidden at NIGHT), picked per dwelling by
## ArtKit.hash01 (the same house always gets the same things), drawn by code in ArtKit palette colours: no painted art, nothing from
## the crowd's random numbers. Town.attach_houses() makes it in the DAY and NIGHT looks while HouseLife.on.
## A dead family's house loses every piece (washing, boxes, cat, birds); a fled family's keeps its washing and boxes (the cat and
## the birds still come and go). The cat leaves when a power lands within HouseLife.FEAR_REACH (plus the power's radius) or while
## the house burns, and comes back CAT_AWAY seconds after. Each house with something to show has one small node sorted just after
## it; at most SHAPE_CAP small shapes are drawn at once, the pieces nearest the middle of the screen first (birds keep their
## share). While HouseLife.moving is off (FLOW, --capture, headless) nothing moves: three birds perch and the cat sits, as at t = 0.

## The salts of the picks (ArtKit.hash01(seed_of(s), salt)) and the share of dwellings each goes to.
const SALT_LINE := 11
const SALT_BOXES := 12
const SALT_CAT := 13
const SHARE_LINE := 0.25
const SHARE_BOXES := 1.0 / 3.0
const SHARE_CAT := 1.0 / 6.0
## Birds on screen at most, and how many perch at t = 0.
const BIRDS_MAX := 6
const BIRDS_AT_START := 3
## Small shapes drawn at once at most (about 40, plan Task 5), and what each piece costs: the line (two posts and its span, three cloths), the
## boxes (a box, its flowers), the cat (it and its shadow), a bird (body and head, or body and wing).
const SHAPE_CAP := 40
const COST_LINE := 5
const COST_BOXES := 2
const COST_CAT := 2
const COST_BIRD := 2
## Washing line: the free ground it needs beside the house (two sides, two distances from the wall), its posts' height (px), its sag, a cloth's size,
## and the sway period (s).
const LINE_OFFS := [0.55, 0.85]
const LINE_CLEAR := 0.25
const POST_H := 13.0
const SAG := 2.0
const CLOTH := Vector2(5.0, 7.0)
const SWAY := 2.0
## Window boxes: how far up the wall (a share of the house's height) and how long a flower takes to nod.
const BOX_UP := 0.28
const NOD := 2.4
## The cat: how far from the door point it sits, how long it stays away after a fright, and how often it flicks its tail.
const CAT_SIDE := Vector2(0.45, 0.0)
const CAT_AWAY := 30.0
const CAT_FLICK := 8.0
## A bird: seconds waiting between perches, pecking, landing and flying off; how far up a roof's ridge sits (share of its height).
const BIRD_WAIT := Vector2(3.0, 9.0)
const PECK := Vector2(4.0, 8.0)
const LAND := 0.4
const FLY := 1.0
const RIDGE_UP := 0.82
## How often the pieces' state is read, and how long an animation frame lasts.
const POLL := 0.25
const FRAME := 0.25
## A piece node sorts just after its house (TownLookDecor.SORT_AFTER).
const SORT_AFTER := 0.01

var registry: HouseRegistry
var town: Town
var _day := false
var _plans: Array[Plan] = []
var _by := {}
var _birds: Array[Bird] = []
var _poll := 0.0
var _clock := 0.0
var _frame := -1
var _shapes := 0


## What a dwelling gets: the pieces picked for it, where they stand, and what shows now.
class Plan:
	var s: Structure
	var seed := 0
	var line := false
	## The line's two posts (ground), its three cloths and the points between, for the free-ground test.
	var posts := PackedVector2Array()
	var cloths := PackedVector2Array()
	var cloth_col: Array[Color] = []
	var boxes := false
	var box_at := Vector2.ZERO
	var cat := false
	var cat_breed := Animal.Breed.TABBY
	var cat_away := 0.0
	var state := HouseRegistry.State.EMPTY
	## Not dead and standing: a dead family's or a ruin's house shows nothing.
	var alive := true
	var burning := false
	var drawn := false
	var node: Piece
	var sig := -1

	func shows_line() -> bool:
		return line and alive

	func shows_boxes() -> bool:
		return boxes and alive

	func shows_cat() -> bool:
		return cat and alive and not burning and cat_away <= 0.0

	## The shapes its pieces cost now.
	func cost() -> int:
		return (HouseDayLife.COST_LINE if shows_line() else 0) + (HouseDayLife.COST_BOXES if shows_boxes() else 0) \
			+ (HouseDayLife.COST_CAT if shows_cat() else 0)


## A bird of the pool: waiting off screen, landing on a roof ridge, pecking, flying off.
class Bird:
	enum Phase { WAIT, LAND, PECK, LEAVE }
	var phase := Phase.WAIT
	var seed := 0
	var n := 0
	var t := 0.0
	var dur := 0.0
	var plan: Plan
	var ridge := Vector2.ZERO
	var dir := 1.0
	var col := Color.WHITE
	var node: Flier
	var sig := -1


## The node a house's pieces are drawn in, sorted just after it.
class Piece extends Node2D:
	var life: HouseDayLife
	var plan: Plan

	func _draw() -> void:
		var t__ := BPX122.begin()
		_draw__raw()
		BPX122.add(&"d:house_day_life/in", t__)
		BPX122.count(&"nd:house_day_life/in")


	func _draw__raw() -> void:
		life._draw_piece(self, plan)


## The node a bird is drawn in, sorted just after the house it stands on.
class Flier extends Node2D:
	var life: HouseDayLife
	var bird: Bird

	func _draw() -> void:
		var t__ := BPX122.begin()
		_draw__raw()
		BPX122.add(&"d:house_day_life/in", t__)
		BPX122.count(&"nd:house_day_life/in")


	func _draw__raw() -> void:
		life._draw_bird(self, bird)


func setup(reg: HouseRegistry, town_: Town) -> HouseDayLife:
	registry = reg
	town = town_
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_day = town != null and town.look == Town.Look.DAY
	visible = _day
	if registry == null:
		return self
	_build()
	for i in BIRDS_MAX:
		var b := Bird.new()
		b.seed = 7001 + i * 131
		b.col = [ArtKit.BARK, ArtKit.IRON, ArtKit.TIMBER][ArtKit.pick(b.seed, 1, 3)]
		b.dir = 1.0 if ArtKit.hash01(b.seed, 2) < 0.5 else -1.0
		b.node = Flier.new()
		b.node.life = self
		b.node.bird = b
		b.node.visible = false
		add_child(b.node)
		_birds.append(b)
		if i < BIRDS_AT_START:
			_perch(b, i)
		else:
			b.t = lerpf(BIRD_WAIT.x, BIRD_WAIT.y, ArtKit.hash01(b.seed, 3))
			b.dur = b.t
			b.t = 0.0
	if is_instance_valid(registry.crowd):
		registry.crowd.danger_landed.connect(_on_danger)
	var env: EnvironmentField = registry.env
	if is_instance_valid(env):
		env.structure_destroyed.connect(_on_changed)
		env.structure_restored.connect(_on_changed)
		env.structure_removed.connect(_on_removed)
	_sample()
	_budget()
	_apply(true)
	return self


## A dwelling's seed for its picks: its footprint's corner, as HouseLife's timers.
static func seed_of(s: Structure) -> int:
	return int(s.footprint.position.x * 97.0) * 31 + int(s.footprint.position.y * 89.0)


## Whether `s` is picked for `kind`: &"line", &"boxes" or &"cat" (a hash of the house alone; a line also needs free ground).
static func picked(s: Structure, kind: StringName) -> bool:
	match kind:
		&"line":
			return ArtKit.hash01(seed_of(s), SALT_LINE) < SHARE_LINE
		&"boxes":
			return ArtKit.hash01(seed_of(s), SALT_BOXES) < SHARE_BOXES
		&"cat":
			return ArtKit.hash01(seed_of(s), SALT_CAT) < SHARE_CAT
	return false


## Whether a power landing at `points` with `radius` reaches the house: within the radius plus HouseLife.FEAR_REACH of its footprint.
static func reaches(s: Structure, points: Array, radius: float) -> bool:
	if not is_instance_valid(s):
		return false
	for g: Vector2 in points:
		var q := Vector2(clampf(g.x, s.footprint.position.x, s.footprint.end.x), clampf(g.y, s.footprint.position.y, s.footprint.end.y))
		if q.distance_to(g) <= radius + HouseLife.FEAR_REACH:
			return true
	return false


## Draws `breed`'s sheet frame (row, col; a column past the row's last holds the last) with its feet at `at` (the canvas item's px),
## mirrored when `facing` is -1, over a small shadow. The breed's shape from rows when it has no sheet. Used by the dogs too.
static func draw_animal(c: CanvasItem, breed: Animal.Breed, row: int, col: int, at: Vector2, facing: int) -> void:
	var shadow := Person.foot_shadow(Rect2(at + Vector2(-5.0, -1.0), Vector2(10.0, 2.0)), Color(0.0, 0.0, 0.0, 0.28))
	c.draw_rect(shadow[0], shadow[1])
	var sh := Animal.sheet(breed)
	if sh.is_empty():
		var rows: Array = Animal.DOG_SIT if breed in Animal.DOGS else Animal.CAT_SIT
		var pal: Array = Animal.PALETTE[breed]
		var h := rows.size()
		var w: int = (rows[0] as String).length()
		var ox := -w / 2
		for y in h:
			var line: String = rows[y]
			for x in line.length():
				var ch := line[x]
				if ch == ".":
					continue
				var col_px: Color = pal[1] if ch == "D" else (pal[2] if ch in "LS" else (Animal.EYE if ch == "K" else pal[0]))
				var px := ox + x if facing > 0 else -(ox + x) - 1
				c.draw_rect(Rect2(at.x + px, at.y + y - h, 1, 1), col_px)
		return
	var cell: int = sh.cell
	var foot: Vector2 = sh.foot
	var frames: Array = sh.frames
	if row >= frames.size() or int(frames[row]) == 0:
		row = Animal.Row.STILL
		col = 0
	col = clampi(col, 0, maxi(int(frames[row]) - 1, 0))
	c.draw_set_transform(at.round(), 0.0, Vector2(float(facing), 1.0))
	c.draw_texture_rect_region(sh.tex, Rect2(-foot.x, -foot.y, cell, cell), Rect2(col * cell, row * cell, cell, cell))
	c.draw_set_transform(Vector2.ZERO)


# ---- reads (tests and the other nodes) ----

func _plan(s: Structure) -> Plan:
	return _by.get(s) as Plan


## Whether `s` has a washing line (picked, and free ground found beside it), whether or not it shows now.
func has_line(s: Structure) -> bool:
	var p := _plan(s)
	return p != null and p.line


func has_boxes(s: Structure) -> bool:
	var p := _plan(s)
	return p != null and p.boxes


## Every ground point of the line: its posts and the span and cloths between.
func line_points(s: Structure) -> PackedVector2Array:
	var p := _plan(s)
	if p == null or not p.line:
		return PackedVector2Array()
	var out := PackedVector2Array(p.posts)
	out.append_array(p.cloths)
	return out


## Whether the pieces show now: by day only, and not on a dead family's or a fallen house.
func line_shown(s: Structure) -> bool:
	var p := _plan(s)
	return _day and p != null and p.shows_line()


func boxes_shown(s: Structure) -> bool:
	var p := _plan(s)
	return _day and p != null and p.shows_boxes()


## Whether the cat sits on `s`'s step now.
func cat_here(s: Structure) -> bool:
	var p := _plan(s)
	return _day and p != null and p.shows_cat()


func cat_pos(s: Structure) -> Vector2:
	return registry.door_point(s) + CAT_SIDE


## How many pieces (line, boxes, cat) `s` shows now.
func pieces(s: Structure) -> int:
	return (1 if line_shown(s) else 0) + (1 if boxes_shown(s) else 0) + (1 if cat_here(s) else 0)


func birds_up() -> int:
	var n := 0
	for b in _birds:
		if b.phase != Bird.Phase.WAIT:
			n += 1
	return n


## The houses birds stand on now (landing or pecking).
func perches() -> Array[Structure]:
	var out: Array[Structure] = []
	for b in _birds:
		if (b.phase == Bird.Phase.LAND or b.phase == Bird.Phase.PECK) and b.plan != null and is_instance_valid(b.plan.s):
			out.append(b.plan.s)
	return out


## Small shapes drawn now: the pieces that fit the budget, and the birds.
func shape_count() -> int:
	return (_shapes + birds_up() * COST_BIRD) if _day else 0


# ---- building ----

func _build() -> void:
	var env := registry.env
	var city := City.current()
	var roads: Array = city.roads()
	var water: Array[Rect2] = city.rivers()
	var feet: Array[Rect2] = []
	for o in env.structures():
		if is_instance_valid(o) and o.kind != Structure.Kind.FARM_FIELD:
			feet.append(o.footprint)
	for s in registry.houses():
		if not registry.is_dwelling(s):
			continue
		var p := Plan.new()
		p.s = s
		p.seed = seed_of(s)
		p.cat_breed = Animal.CATS[ArtKit.pick(p.seed, 21, Animal.CATS.size())]
		if picked(s, &"line"):
			_place_line(p, roads, water, feet, city.map())
		p.boxes = picked(s, &"boxes")
		if p.boxes:
			var f := s.footprint
			var u := 0.3 + 0.4 * ArtKit.hash01(p.seed, 42)
			p.box_at = Vector2(f.end.x, lerpf(f.position.y, f.end.y, u)) if ArtKit.hash01(p.seed, 41) < 0.5 \
				else Vector2(lerpf(f.position.x, f.end.x, u), f.end.y)
		p.cat = picked(s, &"cat")
		_plans.append(p)
		_by[s] = p


## The washing line of `p`: on the free ground beside the house, east or west (the order by hash), at the nearer or the further offset.
func _place_line(p: Plan, roads: Array, water: Array[Rect2], feet: Array[Rect2], map: Rect2) -> void:
	var f := p.s.footprint
	var sides := [0, 1]
	if ArtKit.hash01(p.seed, 31) < 0.5:
		sides.reverse()
	var half := clampf(f.size.y * 0.5, 0.45, 0.7)
	var mid := f.get_center().y
	for side: int in sides:
		for off: float in LINE_OFFS:
			var x := f.end.x + off if side == 0 else f.position.x - off
			var a := Vector2(x, mid - half)
			var b := Vector2(x, mid + half)
			var pts := PackedVector2Array([a, b])
			for k in 3:
				pts.append(a.lerp(b, (k + 1) / 4.0))
			for k in [0.125, 0.375, 0.625, 0.875]:
				pts.append(a.lerp(b, k))
			var free := true
			for g in pts:
				free = free and _free(g, roads, water, feet, map)
			if free:
				p.line = true
				p.posts = PackedVector2Array([a, b])
				p.cloths = PackedVector2Array(pts.slice(2))
				for k in 3:
					p.cloth_col.append([ArtKit.PLASTER[0], ArtKit.BANNER[0], ArtKit.RED_TILE[0], ArtKit.LEAF[0], ArtKit.SANDSTONE[0], ArtKit.BANNER[2]][ArtKit.pick(p.seed, 51 + k, 6)])
				return


## Whether ground point `g` is free: inside the map, on no road, no water, no footprint (a margin round each).
static func _free(g: Vector2, roads: Array, water: Array[Rect2], feet: Array[Rect2], map: Rect2) -> bool:
	if not map.grow(-1.0).has_point(g):
		return false
	for r: Rect2 in roads:
		if r.grow(LINE_CLEAR).has_point(g):
			return false
	for r in water:
		if r.grow(LINE_CLEAR).has_point(g):
			return false
	for r in feet:
		if r.grow(LINE_CLEAR).has_point(g):
			return false
	return true


# ---- stepping ----

func _process(delta: float) -> void:
	var t__ := BPX122.begin()
	_process__raw(delta)
	BPX122.add(&"p:house_day_life", t__)


func _process__raw(delta: float) -> void:
	step(delta)


## Reads the houses at POLL, runs the birds' and the cat's timers (not while HouseLife.moving is off), and redraws the pieces whose
## frame changed.
func step(dt: float) -> void:
	if registry == null or _plans.is_empty():
		return
	var mdt := dt if HouseLife.moving else 0.0
	_clock += mdt
	for p in _plans:
		p.cat_away = maxf(p.cat_away - mdt, 0.0)
	_poll -= dt
	if _poll <= 0.0:
		_poll = POLL
		_sample()
		_budget()
	if _day:
		for b in _birds:
			_step_bird(b, mdt)
	_apply(false)


## The state of every house from the registry.
func _sample() -> void:
	var fires: FireManager = registry.crowd.fires if is_instance_valid(registry.crowd) else null
	for p in _plans:
		if not is_instance_valid(p.s):
			p.alive = false
			continue
		p.state = registry.state(p.s)
		p.alive = not p.s.destroyed and p.state != HouseRegistry.State.DEAD
		p.burning = fires != null and fires.is_burning(p.s)
		if p.burning and p.cat:
			p.cat_away = CAT_AWAY


## Which houses' pieces fit the shape budget: the nearest the middle of the screen first, after the birds' share.
func _budget() -> void:
	_shapes = 0
	if not _day:
		for p in _plans:
			p.drawn = false
		return
	var cands: Array[Plan] = []
	for p in _plans:
		p.drawn = false
		if is_instance_valid(p.s) and p.cost() > 0 and _on_view(p.s.position):
			cands.append(p)
	var c := Structure.view.get_center() if Structure.view.has_area() else Vector2.ZERO
	cands.sort_custom(func(a: Plan, b: Plan) -> bool: return a.s.position.distance_squared_to(c) < b.s.position.distance_squared_to(c))
	var left := SHAPE_CAP - COST_BIRD * BIRDS_MAX
	for p in cands:
		var k := p.cost()
		if k <= left:
			left -= k
			p.drawn = true
			_shapes += k


static func _on_view(at: Vector2) -> bool:
	return not Structure.view.has_area() or Structure.view.has_point(at)


## Shows and redraws the pieces' nodes: a node is made the first time its house has something to draw, hidden when it has none,
## redrawn when what it shows or its animation frame changed.
func _apply(first: bool) -> void:
	var fr := int(_clock / FRAME)
	var frame_changed := fr != _frame
	_frame = fr
	for p in _plans:
		var want := _day and p.drawn
		if not want:
			if p.node != null and p.node.visible:
				p.node.visible = false
				p.sig = -1
			continue
		if p.node == null:
			p.node = Piece.new()
			p.node.life = self
			p.node.plan = p
			add_child(p.node)
		p.node.position = p.s.position + Vector2(0.0, SORT_AFTER)
		p.node.visible = true
		var sig := (1 if p.shows_line() else 0) + (2 if p.shows_boxes() else 0) + (4 if p.shows_cat() else 0)
		if sig != p.sig or (frame_changed and HouseLife.moving) or first:
			p.sig = sig
			p.node.queue_redraw()
	for b in _birds:
		_apply_bird(b, frame_changed or first)


# ---- the birds ----

## Lands bird `b` on the `k`-th hashed house that is free, with the peck already begun (the start of a town; the same at every start).
func _perch(b: Bird, k: int) -> void:
	var plan := _pick_house(b, k)
	if plan == null:
		return
	_land(b, plan)
	b.phase = Bird.Phase.PECK
	b.t = 0.0
	b.dur = lerpf(PECK.x, PECK.y, ArtKit.hash01(b.seed, 5 + b.n))


func _pick_house(b: Bird, k: int) -> Plan:
	if _plans.is_empty():
		return null
	for tries in 6:
		var plan := _plans[ArtKit.pick(b.seed, 100 + b.n * 7 + k * 13 + tries, _plans.size())]
		if plan.alive and is_instance_valid(plan.s) and _on_view(plan.s.position) and not perches().has(plan.s):
			return plan
	return null


func _land(b: Bird, plan: Plan) -> void:
	b.n += 1
	b.plan = plan
	var f := plan.s.footprint
	var ridge_g := f.get_center()
	b.ridge = Iso.ground_to_screen(ridge_g) - plan.s.position + Vector2(roundf((ArtKit.hash01(b.seed, 200 + b.n) - 0.5) * 20.0), -roundf(plan.s.height * RIDGE_UP))
	b.dir = 1.0 if ArtKit.hash01(b.seed, 300 + b.n) < 0.5 else -1.0
	b.phase = Bird.Phase.LAND
	b.t = 0.0
	b.dur = LAND


func _step_bird(b: Bird, dt: float) -> void:
	b.t += dt
	match b.phase:
		Bird.Phase.WAIT:
			if b.t >= b.dur:
				var plan := _pick_house(b, 0)
				if plan != null:
					_land(b, plan)
				else:
					b.t = 0.0
					b.dur = lerpf(BIRD_WAIT.x, BIRD_WAIT.y, ArtKit.hash01(b.seed, 400 + b.n))
					b.n += 1
		Bird.Phase.LAND:
			if b.t >= b.dur:
				b.phase = Bird.Phase.PECK
				b.t = 0.0
				b.dur = lerpf(PECK.x, PECK.y, ArtKit.hash01(b.seed, 500 + b.n))
		Bird.Phase.PECK:
			if b.t >= b.dur or b.plan == null or not b.plan.alive:
				b.phase = Bird.Phase.LEAVE
				b.t = 0.0
				b.dur = FLY
		Bird.Phase.LEAVE:
			if b.t >= b.dur:
				b.phase = Bird.Phase.WAIT
				b.plan = null
				b.t = 0.0
				b.dur = lerpf(BIRD_WAIT.x, BIRD_WAIT.y, ArtKit.hash01(b.seed, 600 + b.n))


func _apply_bird(b: Bird, frame_changed: bool) -> void:
	if not _day or b.phase == Bird.Phase.WAIT or b.plan == null or not is_instance_valid(b.plan.s):
		if b.node.visible:
			b.node.visible = false
			b.sig = -1
		if not _day and b.phase != Bird.Phase.WAIT:
			b.phase = Bird.Phase.WAIT
			b.plan = null
		return
	b.node.position = b.plan.s.position + Vector2(0.0, SORT_AFTER)
	b.node.visible = true
	var sig := b.phase * 10 + int(b.t * 8.0)
	if sig != b.sig or frame_changed:
		b.sig = sig
		b.node.queue_redraw()


# ---- drawing ----

## A house's pieces, in the node's space: the washing line, the window boxes, the cat on the step.
func _draw_piece(c: Node2D, p: Plan) -> void:
	if not is_instance_valid(p.s):
		return
	var o := c.position
	var sway_t := _clock / SWAY
	if p.shows_line():
		var a := Iso.ground_to_screen(p.posts[0]) - o
		var b := Iso.ground_to_screen(p.posts[1]) - o
		var ta := a + Vector2(0.0, -POST_H)
		var tb := b + Vector2(0.0, -POST_H)
		c.draw_multiline(PackedVector2Array([a, ta, b, tb]), ArtKit.WOOD[1], 1.0)
		c.draw_polyline(PackedVector2Array([ta, ta.lerp(tb, 0.5) + Vector2(0.0, SAG), tb]), Color(ArtKit.TIMBER_DARK, 0.9), 1.0)
		for i in 3:
			var q := ta.lerp(tb, (i + 1) / 4.0) + Vector2(0.0, SAG * (1.0 - absf(float(i) - 1.0) * 0.5))
			var swing := roundf(sin(TAU * (sway_t + i / 3.0)) * 1.2)
			c.draw_rect(Rect2((q + Vector2(-CLOTH.x * 0.5 + swing, 0.0)).round(), CLOTH), p.cloth_col[i])
	if p.shows_boxes():
		var at := (Iso.ground_to_screen(p.box_at) - o + Vector2(0.0, -roundf(p.s.height * BOX_UP))).round()
		c.draw_rect(Rect2(at + Vector2(-4.0, 0.0), Vector2(8.0, 3.0)), ArtKit.WOOD[1])
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for i in 3:
			var nod := 1.0 + float(int(sin(TAU * (_clock / NOD + i / 3.0)) > 0.3))
			pts.append(at + Vector2(-3.0 + 3.0 * i, 0.0))
			pts.append(at + Vector2(-3.0 + 3.0 * i, -1.0 - nod))
			cols.append(ArtKit.PRODUCE[ArtKit.pick(p.seed, 61 + i, ArtKit.PRODUCE.size())])
		c.draw_multiline_colors(pts, cols, 1.0)
	if p.shows_cat():
		var at := Iso.ground_to_screen(registry.door_point(p.s) + CAT_SIDE) - o
		var sh := Animal.sheet(p.cat_breed)
		var row := Animal.Row.SIT
		var col := 99
		if not sh.is_empty():
			var n := int((sh.frames as Array)[Animal.Row.IDLE])
			var ph := fposmod(_clock + ArtKit.hash01(p.seed, 71) * CAT_FLICK, CAT_FLICK)
			if n > 0 and ph < n / 6.0:
				row = Animal.Row.IDLE
				col = int(ph * 6.0)
		draw_animal(c, p.cat_breed, row, col, at, 1 if ArtKit.hash01(p.seed, 72) < 0.5 else -1)


## A bird, in its node's space: body and head (a wing while it flies).
func _draw_bird(c: Node2D, b: Bird) -> void:
	var at := b.ridge
	var flying := false
	match b.phase:
		Bird.Phase.LAND:
			var k := 1.0 - b.t / b.dur
			at += Vector2(b.dir * 6.0 * k, -14.0 * k)
			flying = true
		Bird.Phase.LEAVE:
			var k := b.t / b.dur
			at += Vector2(-b.dir * 24.0 * k, -18.0 * k)
			flying = true
	at = at.round()
	var d := b.dir
	c.draw_rect(Rect2(at + Vector2(-2.0, -2.0), Vector2(4.0, 2.0)), b.col)
	if flying:
		var flap := int(_clock * 12.0) % 2 == 0
		c.draw_rect(Rect2(at + Vector2(-2.0, -3.0 if flap else -1.0), Vector2(3.0, 1.0)), b.col.lightened(0.25))
	else:
		var peck := int(b.t * 1.7) % 2 == 0 and int(b.t * 3.4) % 2 == 0
		c.draw_rect(Rect2(at + Vector2(d * 2.0 - (1.0 if d < 0.0 else 0.0), -3.0 + (2.0 if peck else 0.0)), Vector2(2.0, 2.0)), b.col.lightened(0.15))


# ---- the world's events ----

func _on_danger(_key: String, points: Array, radius: float) -> void:
	for p in _plans:
		if p.cat and is_instance_valid(p.s) and reaches(p.s, points, radius):
			p.cat_away = CAT_AWAY


## A house fell or was rebuilt: read it again at the next step.
func _on_changed(_s: Structure, _kind = null) -> void:
	_poll = 0.0


func _on_removed(s: Structure) -> void:
	var p: Plan = _by.get(s)
	if p == null:
		return
	_by.erase(s)
	_plans.erase(p)
	for b in _birds:
		if b.plan == p:
			b.phase = Bird.Phase.WAIT
			b.plan = null
	if p.node != null:
		p.node.queue_free()
