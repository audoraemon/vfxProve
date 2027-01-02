class_name WarRankLayer
extends Node2D
## One squad's ranks drawn in one batch (Crusade War 4, spec 5.2): a Node2D, a child of the y-sorted parent of the squad's Persons, that records a foot shadow and one `draw_texture_rect_region` per living rank,
## back to front by screen y, with the same atlas rect, the same shadow and the same light (under WarPalette's key material) as a Person standing there. Its node follows the squad's lead every frame, so a rigid march
## moves every rank for the price of one position; it records again only when the clip's frame changes (walk 8 fps, idle 4, run 12; the layers are staggered by index % 4 so they do not all record on one frame),
## when `mark_dirty()` says so (the ranks moved: a death, a step, a new shape), when the formation has wheeled 1 degree, and, in a column on a bend of the road, every frame.
## The node's own y is the screen y of the row of ranks nearest the fighters, moved one pixel toward the fighters, so the Persons in front of the ranks draw over them (in a column: the head row).

## The fps of the three clips (PeopleArt.FPS_AT of idle, walk, run) and the anims they are.
const ANIM_IDLE := 0
const ANIM_WALK := 1
const RISE := 8  # (getup)
const ANIM_RUN := 2
## The squad's lead moves faster than this: its ranks walk.
const MOVE_EPS := 0.05
## A wheel of one degree re-records the ranks.
const WHEEL_COS := 0.99984769515  # cos(1 degree)
## Frames between two records of one layer (the stagger of the layers).
const EVERY := 4
## A column's row faces along the trail from this far ahead of it to this far behind it, as the fighters of the column do (WarBattalion._trail_face): taken over half of that, the row swung round a bend of
## the road so quickly that its outermost man slid across at twice a run. The rows take a little more than the fighters' half: the outer file of seven swings further out than any fighter.
const ROW_SPAN := 0.65
## How a column goes round a bend row by row (design 2026-12-27, M5). A row's men are spread across the trail by the way it runs from a stretch behind the row to as far ahead of it: SPAN_PER_HALF times the
## row's half width (no narrower than ROW_SPAN, no wider than SPAN_MOST), so the row comes round over a length of road in which its inner man only steps short and its outer man need not run. The man on the
## outer side also falls behind his row by LAG_SHARE of his distance out for each radian the road bends about the row, and catches up as the bend leaves it. The row's facing stays the road's where it stands.
const SPAN_PER_HALF := 2.5
const SPAN_MOST := 4.0
const LAG_SHARE := 0.15
## A marching column is no ruled grid (M6): each man stands off his exact place by up to this share of the space between men, each way; a column that stands dresses in DRESS_TIME.
const UNEVEN := 0.17
const DRESS_TIME := 0.8
## A column's row keeps the facing it had until its way is this far (radians) past the border between two of the four.
const FACE_MARGIN := 0.087
## The same as the least difference between the two parts of his way (_row_face).
const FACE_CLEAR := sqrt(2.0) * sin(FACE_MARGIN)
## A direction of each facing (PeopleArt.Facing order).
const FACING_WAY: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.UP, Vector2.LEFT]
## The two axes of the ground on the screen: a transform of them makes the screen points of a whole array at once, to the last digit those of Iso.ground_to_screen().
const TO_SCREEN_X := Vector2(32.0, 16.0)
const TO_SCREEN_Y := Vector2(-32.0, 16.0)
## The river's strip: who stands in it off the bridge is drawn down in the water (WarLand.dip()).
const WADE_FROM := WarField.STREAM_X
const WADE_TO := WarField.STREAM_X + WarField.STREAM_W
## Index packing for the y sort of a record.
const SORT_STRIDE := 4096.0
## A kneeling rank is drawn as a kneeling Person whose design has no pray of its own (no war design has): cut at the waist (Person.cut_height) and let down this far on the screen, however large its art is drawn.
const KNEEL_DROP := 3.0
## Crusade War 4 (A4): a rank coming on from beyond the map's edge fades in over this much ground past the veil (WarRanks.veil_x); behind it he is not drawn at all.
const FADE_GROUND := 1.0
## Crusade War 4 (the Battle Line, P20): a company of our line is up to twenty-six files wide and stands aslant on the screen, so one sort key for all of it would lay its far end over men who stand before it.
## Its ranks are drawn in strips of at most this many files, each a child of the layer with a sort key of its own (a block is no wider than one or two such strips, and keeps the one key).
const STRIP_FILES := 4


## One strip of a company's ranks: it draws the men of `order` for its layer.
class Strip:
	extends Node2D
	var layer: WarRankLayer
	var order := PackedInt32Array()
	## Those of them in its nearest living row; whether something it is drawn from has changed since its last draw.
	var front := PackedInt32Array()
	var stale := true

	func _draw() -> void:
		layer._draw_rows(self, layer.at_home(order), -position)


## The men of a batch who pass a large engine (WarEngineBody) on its other side than the batch does, by its one sort key: they are drawn apart, all behind it or all before it, as Persons there would be.
## `key` is their place in the draw order; the drawing hangs from it by a child, so that it follows both the men and the engine without being recorded again.
class Aside:
	extends Node2D
	var men: AsideMen

	func _init(of: WarRankLayer) -> void:
		men = AsideMen.new()
		men.layer = of
		men.material = of.material
		add_child(men)

	func put(key: float) -> void:
		if position.y != key:
			position.y = key
			men.position.y = -key


class AsideMen:
	extends Node2D
	var layer: WarRankLayer
	var order := PackedInt32Array()

	func _draw() -> void:
		layer._draw_rows(self, order, Vector2.ZERO)


## The ranks drawn in the last `_draw`, and the shadow under each of them: [its rect about the feet, its colour], a Person's own (Person.foot_shadow).
var drawn_last := 0
var drawn_shadow: Array = []
## And the body: [the size of its atlas rect, where that is drawn about the feet], a Person's own drawn_src and drawn_dst.
var drawn_body: Array = []
## How many times the layer has recorded (queued a redraw) and the tick of the last one: the tests read the rate.
var records := 0
var last_record_tick := 0
## The squad's tabard colour as it was handed over (the hand-over test reads it; the layer never draws with it).
var tint := Color.WHITE
## Crusade War 4 (A6): the layer of a squad's front at rest (WarSquad.rest): its rows stand at the front's own slots, round the lead, also in a column on the road, never on the block's trail.
var rigid := false
## A record is owed before this frame is drawn (record_soon).
var _soon := false

## The light on the figures (EnemyField.lights): the world's own is the layer's modulate, a torch's or a blast's is taken for each rank where it stands, so a rank is lit as a Person there is.
var lights: LightField
## Per rank: the light of torches and blasts on it, as a share of the world's own. Empty while none reaches the block.
var _lit := PackedColorArray()
## Whether that light is for show only (LightField.add_static): it must leave the ranks' places alone.
var _lit_shown := false
## The look and the light of the world the last record was drawn in: the shadows and the fires' share are made for them.
var _look_rec: Variant = null
var _cast_rec := true
var _amb_rec := 1.0
## The ground the ranks took at the last record of their places.
var _box := Rect2()
## Per rank: how far he has faded in (1: whole). Empty while none stands near the veil or behind it; `_veiling` while any does (the layer records at every turn then).
var _fade := PackedFloat32Array()
var _veiling := false

var _sq: WarSquad
var _ranks: WarRanks
var _design := ""
var _info: Array = []
var _tick := 0
var _clock := 0.0
## Where each look of the men's kind starts in the texture, against the first (empty: they are all alike), and how long each man covers himself yet (on `_clock`; empty: nobody does).
var _look_at := PackedVector2Array()
var _covers := PackedFloat32Array()
var _covers_next := INF
## Who a god's power has frightened (fright_at()): man -> [since (on `_clock`), how long he lies, crouches or stares, how (Fright), his way off it in px, the facing he looks at it with, how he is drawn now
## (fright_of(), worked out once a picture)]. `_fright_beat`: the picture of it that was last drawn.
var _frights := {}
var _fright_beat := -1
var _anim := ANIM_IDLE
var _face_idx := 0
var _base_frame := -1
var _geom_dirty := true
var _pending := true
var _force := true
var _facing_rec := Vector2.RIGHT
var _lead_rec := Vector2.INF
var _key_off := 0.0
## Per rank: its feet relative to the node at the last record; the living in the back-to-front order they are drawn.
var _rel := PackedVector2Array()
var _order := PackedInt32Array()
var _strips: Array[Strip] = []  # left to right across the company; empty for every other squad
## Those drawn apart beside an engine: two for each engine near (behind it, before it), and per rank the one he is in (0: none). `_aside_of` is empty while nobody is.
var _asides: Array[Aside] = []
var _aside_of := PackedByteArray()
## Where the block and the engines near it stood when they were last sorted out.
var _asides_as := []
## What the last record was made from (_rebuild: a record of the same men on the same ground is the same record), and the strip each man is in.
var _pos_rec := PackedVector2Array()
var _state_rec := PackedByteArray()
var _slot_rec := PackedInt32Array()
var _local_rec := PackedVector2Array()
var _layout_rec := -1
var _rows_rec := Vector2i(-1, -1)
var _keys_rec := PackedFloat64Array()
## Those of the last record in the row nearest the fighters, all whom it shows, and per rank his place in the keys (_rebuild_same, _rebuild_walkers).
var _near_row := PackedInt32Array()
var _shown := PackedInt32Array()
var _key_at := PackedInt32Array()
## The rows' facings at the last record (the marks of a column's men are made by them).
var _row_faces_rec := PackedByteArray()
var _strip_of := PackedByteArray()
## Per rank, how he walks when he is on his way by himself (0: as his block does), those of the last record who do, and what the last draw was made by (_redraw_changed).
var _gait := PackedByteArray()
var _walkers := PackedInt32Array()
var _stirred := true
var _was_tinted := false
var _look_drawn := []
var _walk_drawn := -1
var _was_bent := false
var _depth := 0.0
var _trail_mode := false
var _column_rec := false  # (whether the last record was a column's: its marks are its rows' facings)
var _uneven := PackedVector2Array()  # (uneven(i) of every rank, made as the store grows)
var _dress := 0.0  # how far the men of a column stand off their places now (0: dressed, 1: on the march); tick() alone moves it
var _span := ROW_SPAN  # (the three below are the template's, made with its rows)
var _gap := Vector2.ZERO
## The rows of the ranks' template in a column (their y, ascending), made again when the template changes.
var _row_ys := PackedFloat32Array()
var _rows_layout := -1
## The way each of those rows faced at the last walk down the trail.
var _row_dirs := PackedVector2Array()
## The way each row of a column is spread across and along (its men's places are laid by it; the row faces by _row_dirs).
var _row_spreads := PackedVector2Array()
## The facing each of those rows is drawn with (_row_face).
var _row_faces := PackedByteArray()
## Per rank the row he is in, made for the places `_row_local`; and where he stands off his row's middle, across it and back from it, made for `_stood_cur`, `_stood_local` and `_stood_off`.
var _row_of := PackedInt32Array()
var _row_runs := PackedInt32Array()  # (where in the store another row begins, and the end of it)
var _row_local := PackedVector2Array()
var _stood_x := PackedFloat64Array()
var _stood_y := PackedFloat64Array()
var _stood_in := PackedFloat64Array()  # (his place across it with the sign turned: how far he is on the inner side of a bend)
var _stood_cur := PackedVector2Array()
var _stood_local := PackedVector2Array()
var _stood_off := Vector2.INF
## The distances behind the lead its rows ask the road for, and the column's place in its block they were made for (INF: to be made anew).
var _asked := PackedFloat32Array()
var _asked_base := INF
## Per rank, the facing he was recorded with where it is not the body's (1 + PeopleArt.Facing; 0: the body's, _face_idx), and the body's at that record.
var _faces := PackedByteArray()
var _face_rec := -1
## What the last sync was made for (lead, facing, the ranks' changes, the column's own numbers): a second read in one frame walks no trail.
var _sync_lead := Vector2.INF
var _sync_facing := Vector2.INF
var _sync_changes := -1
var _sync_base := INF
var _sync_side := Vector2.INF
var _sync_dress := -1.0
var _sync_way := -1


## The layer of squad `sq`'s `ranks`, drawn as `design`. `tint` is the squad's tabard colour; the layer does not use it: a Person draws his atlas rect in white and the shared material does the colouring (WarPalette),
## so the ranks draw white too (a tint here would yellow them against the fighters).
func setup(sq: WarSquad, ranks_: WarRanks, design: String, tint: Color) -> void:
	_sq = sq
	_ranks = ranks_
	_design = PeopleArt.design_named(design, true)
	_info = PeopleArt.info(PeopleArt.look_name(_design, 0))
	_look_at = PeopleArt.looks_at(_design)
	material = WarPalette.material()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sq._d != null and sq._d.crowd != null and sq._d.crowd._field != null:
		lights = sq._d.crowd._field.lights
	_rel.resize(ranks_.size())
	_geom_dirty = true
	_pending = true
	_force = true
	self.tint = tint
	if sq.in_company() and _strips.is_empty():
		y_sort_enabled = true
		_add_strips(ceili(float(sq.wide_files) / float(STRIP_FILES)))


func _add_strips(n: int) -> void:
	for k in n:
		var strip := Strip.new()
		strip.layer = self
		strip.material = material
		_strips.append(strip)
		add_child(strip)


## The strips a company's ranks are drawn in (empty for a squad drawn as one).
func strips() -> Array[Strip]:
	return _strips


func _redraw() -> void:
	_look_drawn = _look_now()
	_walk_drawn = _walk_now()
	_was_tinted = not _lit.is_empty() or not _fade.is_empty()
	_stirred = false
	queue_redraw()
	for strip in _strips:
		strip.stale = false
		strip.queue_redraw()
	_redraw_asides()


func _redraw_asides() -> void:
	if not _aside_of.is_empty():
		for a in _asides:
			a.men.queue_redraw()


## Those of `order` who are not drawn apart.
func at_home(order: PackedInt32Array) -> PackedInt32Array:
	if _aside_of.is_empty():
		return order
	var out := PackedInt32Array()
	for i in order:
		if _aside_of[i] == 0:
			out.append(i)
	return out


## Sorts out who passes a large engine on its other side than his batch (Aside), each frame while one is near.
func _set_asides() -> void:
	var near: Array[WarEngineBody] = []
	if not WarEngineBody.standing.is_empty() and not _order.is_empty() and _lead_rec != Vector2.INF:
		var g := Rect2(_box.position + (_sq.lead() if not _ranks.detached() else _ranks.frame_lead()) - _lead_rec, _box.size)
		var seen := Rect2((g.position.x - g.end.y) * 32.0, (g.position.x + g.position.y) * 16.0, (g.size.x + g.size.y) * 32.0, (g.size.x + g.size.y) * 16.0).grow(4.0)
		for b: WarEngineBody in WarEngineBody.standing.values():
			if b.cover.intersects(seen):
				near.append(b)
	if near.is_empty() and _aside_of.is_empty():
		return
	var as_it_is := [position, records]  # (a block that stands beside an engine that stands: nobody has gone round it since)
	for b in near:
		as_it_is.append(b.cover)
		as_it_is.append(b.side)
	if as_it_is != _asides_as:
		_asides_as = as_it_is
		_sort_out(near)


func _sort_out(near: Array[WarEngineBody]) -> void:
	var of := PackedByteArray()
	var lists: Array[PackedInt32Array] = []
	for k in near.size() * 2:
		lists.append(PackedInt32Array())
	if not near.is_empty():
		of.resize(_rel.size())
		var any := false
		var rel := _rel
		var whole := _strips.is_empty()
		for k in near.size():
			var box := Rect2(near[k].cover.position - position, near[k].cover.size)
			var from := box.position
			var to_ := box.end
			for i in _order:
				var at := rel[i]
				if at.y < from.y or at.y >= to_.y or at.x < from.x or at.x >= to_.x or of[i] != 0:
					continue
				var line := near[k].line_y(position.x + at.x) - position.y
				var before := at.y < line
				if before != ((0.0 if whole else _strips[_strip_of[i]].position.y) < line):
					var to := k * 2 + (0 if before else 1)
					of[i] = to + 1
					lists[to].append(i)
					any = true
		if not any:
			of = PackedByteArray()
	while _asides.size() < lists.size() and not of.is_empty():
		var a := Aside.new(self)
		_asides.append(a)
		add_child(a)
		y_sort_enabled = true
	if of != _aside_of:
		_aside_of = of
		queue_redraw()
		for strip in _strips:
			strip.queue_redraw()
	for k in _asides.size():
		var list := lists[k] if k < lists.size() else PackedInt32Array()
		if k < lists.size():
			_asides[k].put((near[k / 2].behind_y() if k % 2 == 0 else near[k / 2].before_y()) - position.y)
		if _asides[k].men.order != list:
			_asides[k].men.order = list
			_asides[k].men.queue_redraw()


## What all the men of a record are drawn by, whoever they are: the clip and its frame, the way they look, the world's look.
func _look_now() -> Array:
	return [_anim, _face_idx, _base_frame, _ranks.layout, _ranks.free_state() if _ranks.detached() else -1, TownLook.active, Structure.cast_shadows]


func _walk_now() -> int:
	return int(_clock * PeopleArt.FPS_AT[ANIM_WALK])


## Draws again what a record has changed. A man on his way has his block recorded at every frame, and meanwhile most of its men, and often he too, stand on the very pixels they stood on.
func _redraw_changed() -> void:
	if not _lit.is_empty() or not _fade.is_empty() or _was_tinted or _look_now() != _look_drawn:
		_redraw()
		return
	var step := _walk_now()
	if step != _walk_drawn:  # (whoever walks in a block that stands has a clip of his own)
		_walk_drawn = step
		for i in _walkers:
			_stir(i)
	if _strips.is_empty():
		if _stirred:
			queue_redraw()
	else:
		for strip in _strips:
			if strip.stale:
				strip.stale = false
				strip.queue_redraw()
				_stirred = true
		if _stirred:
			queue_redraw()  # (it draws none of them itself: it counts them)
	if _stirred:
		_redraw_asides()
	_stirred = false


## Man `i` is drawn otherwise than he was.
func _stir(i: int) -> void:
	if _strips.is_empty():
		_stirred = true
	elif i < _strip_of.size() and _strip_of[i] < _strips.size():
		_strips[_strip_of[i]].stale = true


## The ranks changed (a death, a step, a new shape): record them afresh at the next turn.
func mark_dirty() -> void:
	_geom_dirty = true
	_pending = true


## Records at once (Crusade War 4 A6: a man of the front who rests or wakes is drawn by the rest layer from this very frame on, never by both it and his Person, nor by neither).
func record_now() -> void:
	_soon = false
	if _sq == null or _ranks == null:
		return
	_force = false
	_rebuild()
	_pending = false
	records += 1
	last_record_tick = _tick
	_redraw()
	if WarTorches.here != null:
		WarTorches.here.layer_laid(self, true, true)
	_set_asides()


## Records once before this frame is drawn, however many ask (Crusade War 4 A6 fix 1: the men who rest or wake in one frame, at a look, a stone or a power, cost one record, not one each): at the
## layer's next tick if it comes first (the squad's step), else when the frame's deferred calls run, which is before anything is drawn.
func record_soon() -> void:
	_geom_dirty = true
	_pending = true
	if _soon:
		return
	_soon = true
	_flush_soon.call_deferred()


func _flush_soon() -> void:
	if _soon:
		record_now()


## The ranks' world points are made anew at the next sync, whatever stood still (CW4 A4: a block's trail laid anew under a column that has not moved yet).
func resync() -> void:
	_sync_changes = -1


## The anim the ranks play: run on a charge or a rout, walk while the lead moves, else idle. On the god's word they walk, also when it is to flee: so a commanded Person is drawn (Person._sprite_pose_code).
func _anim_now(apart: bool) -> int:
	if apart:
		return ANIM_WALK if _ranks.free_moving() else ANIM_IDLE
	if _sq.lead_speed_now() > MOVE_EPS:
		var o := _sq.current_order
		return ANIM_RUN if o == WarSquad.Order.CHARGE or o == WarSquad.Order.ROUT else ANIM_WALK
	return ANIM_IDLE


## The people sprite's facing for a ground direction (as Person: east when screen x leads, a back view when it looks up the screen).
static func facing_index(f: Vector2) -> int:
	var east := f.x - f.y > 0.0
	if f.x + f.y < 0.0:
		return PeopleArt.Facing.NE if east else PeopleArt.Facing.NW
	return PeopleArt.Facing.SE if east else PeopleArt.Facing.SW


## One frame's turn (the squad's step calls it): the clock, the follow, and a record when something asks for one.
func tick(delta: float) -> void:
	if _sq == null or _ranks == null:
		return
	_tick += 1
	_clock += delta
	if _clock >= _covers_next:
		_uncover()
	if not _frights.is_empty():
		_frighten()
	if _soon:
		_soon = false  # (record_soon: this tick records)
		_geom_dirty = true
		_pending = true
		_force = true
	var away := _ranks.detached()
	if away:
		_ranks.set_frame(_sq.lead(), _sq.facing)  # (a body away on the god's word still knows where its squad has gone)
	if _ranks.advance(delta):  # (a rank is stepping up into a fallen man's place: it moves, so it records every frame until it has arrived)
		_geom_dirty = true
		_force = true
	if _on_foot():
		_ranks.go_pace = maxf(WarRanks.STEP_PACE, _sq.march_speed() * (WarPace.DRESS_CAP + WarPace.CLOSE_GAIN * WarPace.CLOSE_MAX))  # (as fast as a fighter who closes a gap)
		_geom_dirty = true
		_force = true
	var apart := _ranks.detached()  # (from here on nothing sends them away or brings them back)
	var facing := _sq.facing
	var anim := _anim_now(apart)
	if anim != _anim:
		_anim = anim
		_pending = true
	var fi := facing_index(_ranks.free_way() if apart else _sq.way())
	if fi != _face_idx:
		_face_idx = fi
		_pending = true
		if _trail_mode:
			_geom_dirty = true  # (a row is marked against the body's facing)
	var bf := int(_clock * PeopleArt.FPS_AT[_anim])
	if bf != _base_frame:
		_base_frame = bf
		_pending = true
	if _facing_rec.dot(facing) < WHEEL_COS:
		_geom_dirty = true
	var lead := _ranks.frame_lead() if apart else _sq.lead()
	if away != apart:
		_geom_dirty = true
		_force = true
	var column := _column_ready()
	var dress := move_toward(_dress, 1.0 if _sq.lead_speed_now() > MOVE_EPS else 0.0, delta / DRESS_TIME) if column and _trail_mode else 0.0
	if dress != _dress:
		_dress = dress
		_geom_dirty = true
		_force = true
	if column:
		var bent := _sq.riding() or float(_sq.column_straight.call()) < float(_sq.column_back.call()) + _depth
		if bent and lead != _lead_rec:
			_geom_dirty = true
			_force = true  # (a bend: every frame, not every fourth)
		elif _was_bent and not bent:
			_geom_dirty = true
		_was_bent = bent
	elif _trail_mode:
		_geom_dirty = true  # (the column has formed a line)
	if _veiling:
		_geom_dirty = true  # (ranks come out from behind the veil: each turn shows the next)
	var at := Vector2((lead.x - lead.y) * 32.0, (lead.x + lead.y) * 16.0).round() + Vector2(0.0, _key_off)  # (Iso.ground_to_screen(lead))
	if at != position:
		position = at
		if WarTorches.here != null:
			WarTorches.here.layer_moved(self)
	var turn := (_tick + _sq.index) % EVERY == 0
	var glow := false
	var shown := false
	if TownLook.active != _look_rec or Structure.cast_shadows != _cast_rec:
		_pending = true  # (another look: the shadows under the ranks are its own from this frame on, as a Person's are)
		_force = true
	if lights != null:
		var amb := lights.ambient
		if amb != _amb_rec and not _lit.is_empty():
			_pending = true  # (the world's light is in the layer's modulate: a fire's share of it is another now)
			_force = _force or not _lit_shown
		modulate = Color(amb * lights.tint.r, amb * lights.tint.g, amb * lights.tint.b)
		if turn or _force:
			var box := Rect2(_box.position + lead - _lead_rec, _box.size)
			glow = lights.reaches(box) if _lead_rec != Vector2.INF else true
			shown = not glow and lights.reaches(box, true)
			if glow or shown or not _lit.is_empty():
				_pending = true  # (a light flickers, moves and fades: the block under it records at every turn, and once more when it is gone)
	if (_geom_dirty or _pending) and (_force or turn):
		_force = false
		var placed := _geom_dirty
		if placed:
			_rebuild()
		_light_ranks(glow, shown)
		_look_rec = TownLook.active
		_cast_rec = Structure.cast_shadows
		_amb_rec = lights.ambient if lights != null else 1.0
		_pending = false
		records += 1
		last_record_tick = _tick
		_redraw_changed()
		if WarTorches.here != null:
			WarTorches.here.layer_laid(self, placed)
	_set_asides()


## What _on_foot() was asked last, and its answer.
var _foot_box := Rect2()
var _foot_known := Vector2i(-1, -1)
var _foot_near := false


## Whether ranks are on their own feet, or a hazard lies near enough that some may have to be: then the points are made every frame.
func _on_foot() -> bool:
	if _ranks.loose_count() > 0:
		return true
	if _ranks.hazards == null or _ranks.hazards.count() == 0 or _ranks.detached():
		return false
	var box := _ranks.bounds()
	var known := Vector2i(_ranks.hazards.stamp, _ranks.hazards.moved)
	if box != _foot_box or known != _foot_known:  # (a block that stands beside hazards that stand is asked at every frame: the answer is the last one)
		_foot_box = box
		_foot_known = known
		_foot_near = not _ranks.hazards.near_box(box.grow(2.0), WarHazards.KEEP_PAST).is_empty()
	return _foot_near


## The light of torches and blasts on each rank, when any reaches the block. By one for show only (`shown`) they are lit where their points were last made: making them anew here would change where the
## next man steps out of the block.
func _light_ranks(glow: bool, shown := false) -> void:
	_lit_shown = shown
	if not glow and not shown:
		if not _lit.is_empty():
			_lit = PackedColorArray()
		return
	if glow:
		sync_geometry()
		_ranks.refresh()
	var n := mini(_ranks.size(), _ranks.pos.size())
	_lit.resize(n)
	var amb := maxf(lights.ambient, 0.01)
	var t := lights.tint
	for i in n:
		if _ranks.is_living(i):
			# As a figure on his own is lit (DummyEnemy.lit), over the layer's modulate: ambient times tint.
			var c := DummyEnemy.lit(lights.sample(_ranks.pos[i]), amb, t)
			_lit[i] = Color(c.r / maxf(amb * t.r, 0.01), c.g / maxf(amb * t.g, 0.01), c.b / maxf(amb * t.b, 0.01))


## The colour rank `i` is drawn in, under the layer's modulate.
func light_of(i: int) -> Color:
	return _lit[i] if i < _lit.size() else Color.WHITE


## Whether the squad stands in a column on the road now, a block's or its own, or rides along it: the ranks follow the trail.
func _column_ready() -> bool:
	return (_sq.shape() == WarFormation.Shape.COLUMN or _sq.riding()) and not rigid and not _ranks.detached() and _sq.column_trail.is_valid() and _sq.column_back.is_valid()


## The ranks' world points for the squad's state now: from the trail in a column on the road, else the lead and the facing. Public so a read of a rank's place is exact.
func sync_geometry() -> void:
	if _sq == null or _ranks == null:
		return
	if _column_ready():
		var base := float(_sq.column_back.call())
		var side := (_sq.column_side.call() as Vector2) if _sq.column_side.is_valid() else Vector2.ZERO
		var way := facing_index(_sq.way())
		if _trail_mode and _sync_changes == _ranks.changes and _sync_lead == _sq.lead() and _sync_facing == _sq.facing and _sync_base == base and _sync_side == side and _sync_dress == _dress \
				and _sync_way == way:
			return
		_sync_dress = _dress
		_sync_way = way
		_sync_lead = _sq.lead()
		_sync_facing = _sq.facing
		_sync_base = base
		_sync_side = side
		_trail_world()
		_sync_changes = _ranks.changes
	else:
		_ranks.release_world()
		_trail_mode = false
		_dress = 0.0
		_ranks.set_frame(_sq.lead(), _sq.facing)


## A rank's world point (exact now).
func world_of(i: int) -> Vector2:
	sync_geometry()
	return _ranks.world_of(i)


## A man's own fixed difference from his exact place, from his index alone: each part within -UNEVEN and UNEVEN, to be taken times the space between men.
static func uneven(i: int) -> Vector2:
	return Vector2(fposmod(float(i) * 0.7548776662, 1.0) * 2.0 - 1.0, fposmod(float(i) * 0.5698402910, 1.0) * 2.0 - 1.0) * UNEVEN


## The column's ranks from the trail alone: each row's centre is the trail `back` behind the block's lead, its files spread across the way the trail runs about it (see SPAN_PER_HALF), its outer men a little
## behind in a bend. One batched question to the road for all the rows.
func _trail_world() -> void:
	var n := _ranks.size()
	var base := float(_sq.column_back.call())
	if _rows_layout != _ranks.layout:  # the rows of the template (their y, ascending) change only with the template, not as ranks step up
		_rows_layout = _ranks.layout
		var ys := PackedFloat32Array()
		for i in n:
			ys.append(_ranks.local[i].y)
		for t in _ranks._tpl:
			ys.append(t.y)
		ys.sort()
		_row_ys = PackedFloat32Array()
		var last := INF
		for y in ys:
			if y != last:
				_row_ys.append(y)
				last = y
		var half := 0.0
		for i in n:
			half = maxf(half, absf(_ranks.local[i].x))
		for t in _ranks._tpl:
			half = maxf(half, absf(t.x))
		_span = clampf(SPAN_PER_HALF * half, ROW_SPAN, SPAN_MOST)
		_row_local = PackedVector2Array()
		_asked_base = INF
		var deep := _ranks._row_depth()
		var tpl := _ranks._tpl
		_gap = Vector2(absf(tpl[1].x - tpl[0].x) if _ranks.files > 1 and tpl.size() > 1 else deep, deep)
	var local := _ranks.local  # (the store's arrays read once, not looked up on it for every rank: Crusade War 4 A5)
	if _row_local != local:  # (whose row is which: the men keep theirs until one steps up)
		_row_local = local.duplicate()
		_row_of.resize(n)
		_row_runs.resize(0)
		for i in n:
			_row_of[i] = _row_ys.bsearch(local[i].y)
			if i == 0 or _row_of[i] != _row_of[i - 1]:
				_row_runs.append(i)
		_row_runs.append(n)
	# What the rows ask the road for, `rows` numbers after another: their centres, the two ends of the stretch each faces by, the two of the stretch each is spread by, and the road a full span behind.
	var rows := _row_ys.size()
	if _asked_base != base:  # (the same numbers from frame to frame while the column keeps its rows and its place in the block)
		_asked_base = base
		_asked.resize(rows * 6)
		for r in rows:
			var y := _row_ys[r]
			var ahead_back := maxf(base + y - ROW_SPAN, 0.0)  # (CW4 A4: a column of ranks alone has its first row at its lead: its way is from just behind it)
			var from := maxf(base + y - _span, 0.0)
			_asked[r] = base + y
			_asked[rows + r] = ahead_back
			_asked[rows * 2 + r] = ahead_back + 2.0 * ROW_SPAN
			_asked[rows * 3 + r] = from
			_asked[rows * 4 + r] = from + 2.0 * _span
			_asked[rows * 5 + r] = base + y + _span
	var asked := _asked
	var depth := _row_ys[rows - 1] if rows > 0 else 0.0
	_depth = depth + 1.0 + _span
	var pts: PackedVector2Array = _sq.column_trail.call(asked)
	var bends := PackedFloat32Array()  # per row how far the road turns about it, signed, weighed down for the rows that have hardly any road ahead of them
	bends.resize(rows)
	_row_spreads.resize(rows)
	_row_dirs.resize(rows)
	_row_faces.resize(rows)
	# (rows from the rear: each may take the facing of the row behind it, which stands where it will come from)
	for r in range(rows - 1, -1, -1):
		var chord := pts[rows * 3 + r] - pts[rows * 4 + r]
		_row_spreads[r] = chord.normalized() if chord.length_squared() > 0.000001 else _sq.facing
		var newer := pts[rows * 3 + r] - pts[r]
		var older := pts[r] - pts[rows * 5 + r]
		if newer.length_squared() > 0.000001 and older.length_squared() > 0.000001:
			bends[r] = older.angle_to(newer) * clampf(asked[r] / _span, 0.0, 1.0)
		var d := pts[rows + r] - pts[rows * 2 + r]
		var dir := d.normalized() if d.length_squared() > 0.000001 else _sq.facing
		_row_dirs[r] = dir
		_row_faces[r] = facing_index(dir) if absf(absf(dir.x) - absf(dir.y)) >= FACE_CLEAR else _row_face(dir, r)
	while _uneven.size() < n:
		_uneven.append(uneven(_uneven.size()))
	var cur := _ranks.cur
	var off := _gap * _dress
	if _stood_cur != cur or _stood_local != local or _stood_off != off:  # (where each stands off his row's middle: the men of a column on the march keep it from frame to frame)
		_stood_cur = cur.duplicate()
		_stood_local = _row_local
		_stood_off = off
		_stood_x.resize(n)
		_stood_y.resize(n)
		_stood_in.resize(n)
		for i in n:
			var c := cur[i]
			var u := _uneven[i] * off
			_stood_in[i] = -c.x
			_stood_x[i] = c.x + u.x
			_stood_y[i] = c.y - local[i].y + u.y  # (a rank stepping up is still behind its place: back along the trail by what is left of its step)
	if _ranks.on_steps() > 0:
		var state := _ranks.state
		var loose := _ranks.loose
		for i in n:
			if state[i] == WarRanks.State.STEPPING and loose[i] == 0:  # (his step's way, turned as his row is)
				var step := local[i] - _ranks.from_local[i]
				var ahead := _row_spreads[_row_of[i]]
				_ranks.way_of[i] = (Vector2(-ahead.y, ahead.x) * step.x - ahead * step.y).normalized()
	var world := PackedVector2Array()
	world.resize(n)
	var side := (_sq.column_side.call() as Vector2) if _sq.column_side.is_valid() else Vector2.ZERO
	var xs := _stood_x
	var ys := _stood_y
	var ins := _stood_in
	var runs := _row_runs
	var rides := _sq.riding()
	for k in runs.size() - 1:  # (row by row, as they stand in the store)
		var r := _row_of[runs[k]]
		var centre := pts[r] + side
		var ahead_dir := _row_spreads[r]
		var across := Vector2(-ahead_dir.y, ahead_dir.x)
		if rides:
			across *= _sq.ride_width(centre.x)  # (each row closes up as it comes to the ford)
		var bend := bends[r]
		if bend == 0.0:
			for i in range(runs[k], runs[k + 1]):
				world[i] = centre + across * xs[i] - ahead_dir * ys[i]
		else:
			for i in range(runs[k], runs[k + 1]):
				world[i] = centre + across * xs[i] - ahead_dir * (ys[i] + LAG_SHARE * maxf(ins[i] * bend, 0.0))
	_ranks.row_fronts = _row_dirs
	_ranks.row_in = _row_of
	_ranks.set_world(world)
	_trail_mode = true


## The facing of row `r`, whose way is `dir`: the one of `dir` once it is FACE_MARGIN clear of the border to the next. Till then, the fighters' at the front where theirs is one of the two beside that border
## (so no seam shows between them and the ranks), else that of the row behind. It goes by the state of the squad and the road alone, never by how often it is asked (BL-42).
func _row_face(dir: Vector2, r: int) -> int:
	if absf(absf(dir.x) - absf(dir.y)) >= FACE_CLEAR:
		return facing_index(dir)
	var theirs := facing_index(_sq.way())
	if theirs == facing_index(dir.rotated(2.0 * FACE_MARGIN)) or theirs == facing_index(dir.rotated(-2.0 * FACE_MARGIN)):
		return theirs
	return _row_faces[r + 1] if r + 1 < _row_faces.size() else facing_index(dir.rotated(FACE_MARGIN))


## The way the row of rank `i` faces: along the trail in a column on the road, else as the squad does.
func row_dir(i: int) -> Vector2:
	if _ranks.loose[i] == 1 and _ranks.way_of[i] != Vector2.ZERO:
		return _ranks.way_of[i]
	if not _trail_mode:
		return _sq.facing
	var r := _row_ys.bsearch(_ranks.local[i].y)
	return _row_dirs[r] if r < _row_dirs.size() and _row_dirs[r] != Vector2.ZERO else _sq.facing


## The way the place of rank `i` is laid by, for whoever turns a point of the world into a place of his body: in a bend of the road it is not quite the way his row faces.
func place_dir(i: int) -> Vector2:
	if not _trail_mode:
		return _sq.facing
	var r := _row_ys.bsearch(_ranks.local[i].y)
	return _row_spreads[r] if r < _row_spreads.size() and _row_spreads[r] != Vector2.ZERO else _sq.facing


## The record: the ranks' world points, their feet on the screen relative to the node, and the order they are drawn in.
func _rebuild() -> void:
	_geom_dirty = false
	sync_geometry()
	_ranks.refresh()
	var lead := _ranks.frame_lead() if _ranks.detached() else _sq.lead()
	var lead_screen := Iso.ground_to_screen(lead)
	var n := _ranks.size()
	# (Crusade War 4 A5: every record walks every rank of the block, so the store's arrays are read once and is_living(), row_of(), shown() and
	# Iso.ground_to_screen() are written out in the loops, the same sums in the same order.)
	var state := _ranks.state
	var slot := _ranks.slot
	var pos := _ranks.pos
	var walks := _ranks.stepping() > 0
	var first := _ranks.first_slot - _ranks.seat0
	var files := _ranks.files
	if _same_men(Vector2i(first, files)):
		if _state_rec != state:
			_take_steps()
		if not (_same_ground(lead) and _rebuild_walkers(lead_screen)):
			_rebuild_same(lead, lead_screen)
		return
	_pos_rec = pos.duplicate()
	_state_rec = state.duplicate()
	_slot_rec = slot.duplicate()
	_rows_rec = Vector2i(first, files)
	_column_rec = _trail_mode
	# The sort key: the screen y of the row of ranks nearest the fighters, one pixel toward the fighters.
	var min_row := 1 << 30
	_near_row.resize(0)
	if rigid:  # (A6: a front at rest has its rows by its slots' depth: the row nearest the fighters is the one least far back)
		var min_y := INF
		for i in n:
			var s := state[i]
			if s != WarRanks.State.DEAD and s != WarRanks.State.GONE and s != WarRanks.State.OUT:
				min_y = minf(min_y, _ranks.local[i].y)
		for i in n:
			var s := state[i]
			if s != WarRanks.State.DEAD and s != WarRanks.State.GONE and s != WarRanks.State.OUT and _ranks.local[i].y <= min_y + 0.05:
				_near_row.append(i)
	else:
		for i in n:
			var s := state[i]
			if s != WarRanks.State.DEAD and s != WarRanks.State.GONE and s != WarRanks.State.OUT:
				var row := (slot[i] - first) / files
				if row > min_row:
					continue
				if row < min_row:  # (a nearer row than any before him: those did not count)
					min_row = row
					_near_row.resize(0)
				_near_row.append(i)
	_key_off = _key_of(lead_screen)
	var origin := lead_screen.round() + Vector2(0.0, _key_off)
	_lead_rec = lead
	_facing_rec = _sq.facing
	if _rel.size() != n:
		_rel.resize(n)
	var loose := _ranks.loose
	var on_way := _ranks.on_way
	var way_of := _ranks.way_of
	_gait.resize(n)
	var column := _trail_mode
	_faces.resize(n)
	_face_rec = _face_idx
	_row_faces_rec = _row_faces.duplicate()
	_walkers.resize(0)
	_shown.resize(0)
	_key_at.resize(n)
	var stirred := PackedInt32Array()
	var keys := PackedFloat64Array()
	_box = _ranks.bounds()
	var veil := _ranks.veil_x if not _ranks.past_veil(FADE_GROUND) else -INF  # (whoever is FADE_GROUND past it has faded in whole: a block all of whose men are is drawn as one that never had a veil)
	_veiling = false
	if veil > -INF:
		_fade.resize(n)
	elif not _fade.is_empty():
		_fade = PackedFloat32Array()
	var wades := WarLand.here != null
	for i in n:
		var s := state[i]
		var living := s != WarRanks.State.DEAD and s != WarRanks.State.GONE and s != WarRanks.State.OUT
		var g := pos[i]
		if not (living and g.x >= veil):  # (not shown(i))
			if veil > -INF and living:
				_veiling = true
			continue
		if veil > -INF:
			_fade[i] = clampf((g.x - veil) / FADE_GROUND, 0.0, 1.0)
			_veiling = _veiling or _fade[i] < 1.0
		var r := (Vector2((g.x - g.y) * 32.0, (g.x + g.y) * 16.0) - origin).round()  # (Iso.ground_to_screen(g) - origin)
		if wades and g.x > WADE_FROM and g.x < WADE_TO:
			r.y += WarLand.dip(g)
		var gait := 0
		if walks and s == WarRanks.State.STEPPING:
			gait = _gait_of(way_of[i], on_way[i] == 1) if loose[i] == 1 else 64
			_walkers.append(i)
		var mark := 0
		if column or gait != 0:
			var f := face_of(i) if gait != 0 else int(_row_faces[_row_of[i]])
			mark = 0 if f == _face_idx else f + 1
		if r != _rel[i] or gait != _gait[i] or mark != _faces[i]:
			_rel[i] = r
			_gait[i] = gait
			_faces[i] = mark
			stirred.append(i)
		_shown.append(i)
		_key_at[i] = keys.size()
		keys.append(floorf((r.y + 8192.0) * 8.0) * SORT_STRIDE + float(i))
	var same := keys == _keys_rec
	if not same:
		_keys_rec = keys
		same = _sort_by_keys()
	position = origin
	if not _strips.is_empty():
		_cut_strips(origin, same and _layout_rec == _ranks.layout and _local_rec == _ranks.local)
	_layout_rec = _ranks.layout
	_local_rec = _ranks.local.duplicate()
	for i in stirred:
		_stir(i)


## The key of the record under the lead's own point: the row of men nearest the fighters, one pixel toward them.
func _key_of(lead_screen: Vector2) -> float:
	var key_y := lead_screen.y
	if not _near_row.is_empty():
		var at := Transform2D(TO_SCREEN_X, TO_SCREEN_Y, Vector2.ZERO) * _ranks.pos
		var sum := 0.0
		for i in _near_row:
			sum += at[i].y
		var row_y := sum / float(_near_row.size())
		var toward := signf(lead_screen.y - row_y)
		key_y = row_y + (toward if toward != 0.0 else -1.0)
	return roundf(key_y - lead_screen.round().y)


## How a man on his own feet is drawn, by his way and whether he is on it: another number, another clip or another row of it.
func _gait_of(way: Vector2, goes: bool) -> int:
	return 1 + (2 if goes else 0) + (4 if way.x - way.y > 0.0 else 0) + (8 if way.x + way.y < 0.0 else 0) + (16 if way == Vector2.ZERO else 0)


## The order the men are drawn in, by their keys: whether it is the one it was.
func _sort_by_keys() -> bool:
	var keys := _keys_rec.duplicate()
	keys.sort()
	var was := _order
	_order = PackedInt32Array()
	_order.resize(keys.size())
	for j in keys.size():
		_order[j] = int(keys[j]) & 4095
	if _order == was:
		return true
	_stirred = true
	return false


## Whether the men have the places and states of the last record, on the same ground.
func _placed_as_recorded(lead: Vector2, rows: Vector2i) -> bool:
	return _same_ground(lead) and _same_men(rows)


func _same_ground(lead: Vector2) -> bool:
	return lead == _lead_rec and _sq.facing == _facing_rec and (not _trail_mode or _face_idx == _face_rec)


## Whether the men of the last record are those of this one, each with the same place in the body and in the state he was in, or on his way to his place where he was in it, or the other way round (they may have
## gone on, all of them).
func _same_men(rows: Vector2i) -> bool:
	return _lead_rec != Vector2.INF and _trail_mode == _column_rec and _layout_rec == _ranks.layout and _rows_rec == rows and _fade.is_empty() and _ranks.past_veil(FADE_GROUND) \
		and _slot_rec == _ranks.slot and _local_rec == _ranks.local and (_state_rec == _ranks.state or _only_steps())


## Whether nobody's state has changed but from being in his place to being on his way to it, or back: he is shown as he was, in the same row.
func _only_steps() -> bool:
	var state := _ranks.state
	if state.size() != _state_rec.size():
		return false
	for i in state.size():
		if state[i] != _state_rec[i] and (state[i] > WarRanks.State.STEPPING or _state_rec[i] > WarRanks.State.STEPPING):  # (IN_RANK and STEPPING are the first two)
			return false
	return true


## Who is on his way now (while a body walks to a new front somebody comes to his place at nearly every frame), and whoever has come to his place is drawn as his row is again.
func _take_steps() -> void:
	var state := _ranks.state
	_walkers.resize(0)
	for i in _shown:
		if state[i] == WarRanks.State.STEPPING:
			_walkers.append(i)
		elif _state_rec[i] != state[i]:
			var f := int(_row_faces[_row_of[i]]) if _trail_mode else _face_idx
			_gait[i] = 0
			_faces[i] = 0 if f == _face_idx else f + 1
			_stir(i)
	_state_rec = state.duplicate()


## The record again where the men are those of the last one (_same_men) and have gone on: who is shown, which row is the nearest and who walks by himself need not be looked up, and few of the men have
## come to stand on another pixel about the layer's point.
func _rebuild_same(lead: Vector2, lead_screen: Vector2) -> void:
	var pos := _ranks.pos
	_pos_rec = pos.duplicate()
	_key_off = _key_of(lead_screen)
	var origin := lead_screen.round() + Vector2(0.0, _key_off)
	_lead_rec = lead
	_facing_rec = _sq.facing
	_box = _ranks.bounds()
	if _trail_mode and (_face_idx != _face_rec or _row_faces != _row_faces_rec):
		_row_faces_rec = _row_faces.duplicate()
		for i in _shown:
			if _gait[i] == 0:
				var f := int(_row_faces[_row_of[i]])
				var mark := 0 if f == _face_idx else f + 1
				if mark != _faces[i]:
					_faces[i] = mark
					_stir(i)
	_face_rec = _face_idx
	_mark_walkers()
	var at := Transform2D(TO_SCREEN_X, TO_SCREEN_Y, -origin) * pos
	var rel := _rel
	var rose := PackedInt32Array()  # (whoever stands higher or lower than he did)
	var one := _strips.is_empty()
	for i in _shown:
		var r := at[i].round()
		if r != rel[i]:
			if r.y != rel[i].y:
				rose.append(i)
			rel[i] = r
			if one:
				_stirred = true
			else:
				_stir(i)
	var same := _keep_order(rose)
	position = origin
	if not _strips.is_empty():
		_cut_strips(origin, same)


## How the men on their way are drawn now (_gait, _faces).
func _mark_walkers() -> void:
	var loose := _ranks.loose
	var on_way := _ranks.on_way
	var way_of := _ranks.way_of
	for i in _walkers:
		var gait := _gait_of(way_of[i], on_way[i] == 1) if loose[i] == 1 else 64
		var f := face_of(i)
		var mark := 0 if f == _face_idx else f + 1
		if gait != _gait[i] or mark != _faces[i]:
			_gait[i] = gait
			_faces[i] = mark
			_stir(i)


## So many who stand higher or lower are looked for one by one in the order; more, and all are sorted.
const FEW_ROSE := 12

## The keys of those who stand higher or lower than at the last record: whether the men are still drawn in the order they were.
func _keep_order(rose: PackedInt32Array) -> bool:
	if rose.is_empty():
		return true
	for i in rose:
		_keys_rec[_key_at[i]] = floorf((_rel[i].y + 8192.0) * 8.0) * SORT_STRIDE + float(i)
	if rose.size() > FEW_ROSE:
		return _sort_by_keys()
	var last := _order.size() - 1
	for i in rose:  # (each still between the two he was between: nobody else has another key)
		var at := _order.find(i)
		var key := _keys_rec[_key_at[i]]
		if (at > 0 and _keys_rec[_key_at[_order[at - 1]]] > key) or (at < last and _keys_rec[_key_at[_order[at + 1]]] < key):
			return _sort_by_keys()
	return true


## The record again where only the men on their way have moved since the last one (a block is recorded at every frame while one of its men is on his own feet): they alone are looked at. False when somebody
## else has moved too, or the row the block is sorted by has another key: then every man is.
func _rebuild_walkers(lead_screen: Vector2) -> bool:
	var pos := _ranks.pos
	for i in _walkers:
		_pos_rec[i] = pos[i]
	if _pos_rec != pos or _key_of(lead_screen) != _key_off:
		return false
	var origin := lead_screen.round() + Vector2(0.0, _key_off)
	position = origin
	_box = _ranks.bounds()
	_mark_walkers()
	var rose := PackedInt32Array()
	for i in _walkers:
		var r := (Iso.ground_to_screen(pos[i]) - origin).round()
		if WarLand.here != null and pos[i].x > WADE_FROM and pos[i].x < WADE_TO:
			r.y += WarLand.dip(pos[i])
		if r != _rel[i]:
			if r.y != _rel[i].y:
				rose.append(i)
			_rel[i] = r
			_stir(i)
	var same := _keep_order(rose)
	if not _strips.is_empty() and not _walkers.is_empty():
		_cut_strips(origin, same)
	return true


## The men of the record go to their strips by their file, in the order they are drawn, and each strip takes its sort key as the layer does: the screen y of its own nearest living row, one pixel the way the
## squad faces. Whoever has stepped out of an engine's lane past the end of his company stands behind the next one, in front of its men on the screen: there is a strip more for each end, made with the first lane.
## `same`: they are the men of the last record in the same order, each with the same place.
func _cut_strips(origin: Vector2, same: bool) -> void:
	var own := ceili(float(_sq.wide_files) / float(STRIP_FILES))
	if _sq.lane.y > 0.0 and _strips.size() == own:
		_add_strips(2)
		same = false
	if not same:
		_deal_strips(own)
	var pos := _ranks.pos
	var toward := signf(_sq.facing.x + _sq.facing.y)
	for strip in _strips:
		if strip.front.is_empty():
			continue
		var sum := 0.0
		for i in strip.front:
			sum += (pos[i].x + pos[i].y) * 16.0  # (Iso.ground_to_screen(pos).y)
		var at := Vector2(0.0, roundf(sum / float(strip.front.size()) + (toward if toward != 0.0 else -1.0) - origin.y))
		if at != strip.position:
			strip.position = at
			strip.stale = true


## Every man of the record to his strip, of which the first `own` are the company's files.
func _deal_strips(own: int) -> void:
	var local := _ranks.local
	var n := _strips.size()
	var half := float(_sq.wide_files - 1) * 0.5
	var lists: Array[PackedInt32Array] = []
	var near := PackedFloat32Array()
	for k in n:
		lists.append(PackedInt32Array())
		near.append(INF)
	_strip_of.resize(_ranks.size())
	for i in _order:
		var file := roundi(local[i].x / WarFormation.BLOCK_GAP_X + half)
		var k := clampi(file / STRIP_FILES, 0, own - 1)
		if n > own and (file < 0 or file >= _sq.wide_files):
			k = own if file < 0 else own + 1
		lists[k].append(i)
		_strip_of[i] = k
		near[k] = minf(near[k], local[i].y)
	for k in n:
		var strip := _strips[k]
		if strip.order != lists[k]:
			strip.order = lists[k]
			strip.stale = true
		strip.front.resize(0)
		for i in lists[k]:
			if local[i].y <= near[k] + 0.05:
				strip.front.append(i)


func _draw() -> void:
	drawn_last = 0
	if _ranks == null or _info.is_empty():
		return
	if _strips.is_empty():
		_draw_rows(self, at_home(_order), Vector2.ZERO)
	drawn_last = _order.size()


## The ranks `order` drawn on `ci` (the layer, or one of its strips, whose own place is `-off` from the layer's).
func _draw_rows(ci: CanvasItem, order: PackedInt32Array, off: Vector2) -> void:
	if _ranks == null or _info.is_empty() or order.is_empty():
		return
	var cell: Vector2 = _info[3]
	var block: Vector2 = _info[0]
	var foot: Vector2 = _info[2]
	var atlas: Texture2D = _info[6]
	var row := _anim * 4 + _face_idx
	var n: int = _info[15][row]
	var fps: float = PeopleArt.FPS_AT[_anim]
	var t := floorf(_clock * fps) / fps
	var phase := _ranks.phase
	var walk_step := _ranks.stepping() > 0 and _anim == ANIM_IDLE  # (a rank on the move in a squad that stands walks: never drawn sliding)
	var w_row := ANIM_WALK * 4 + _face_idx
	var w_fps: float = PeopleArt.FPS_AT[ANIM_WALK]
	var y: float = _info[9][row] * cell.y
	var w_t := floorf(_clock * w_fps) / w_fps
	var size := cell
	var drop := 0.0
	if _ranks.detached() and _ranks.free_state() == WarRanks.State.KNEEL:
		size.y = Person.cut_height(_info, PeopleArt.extra_height(_design))
		drop = KNEEL_DROP
	# The shadows of all of them first, from the white pixel a Person of the design paints with (PeopleArt.paint_of(): his body's own atlas where it has one): one run of draws.
	var k: float = _info[7]
	drawn_shadow = Person.foot_shadow(PeopleArt.under(_info, row, Rect2(-4, -1, 9, 2)), DummyEnemy.COL_SHADOW)
	var people: Texture2D = _info[8][0]
	var white: Rect2 = _info[8][1]
	var under: Rect2 = drawn_shadow[0]
	var dark: Color = drawn_shadow[1]
	var tinted := not _lit.is_empty() or not _fade.is_empty()
	var at := off + under.position
	var rel := _rel
	var scared := {}  # (who a power has frightened: how he is drawn)
	if not _frights.is_empty() and not _ranks.detached():
		for i in order:
			var fright: Array = _frights.get(i, [])
			if fright.is_empty() or (fright[5] as Array).is_empty() or i >= _rel.size():
				continue
			if scared.is_empty():
				rel = _rel.duplicate()
			scared[i] = fright[5]
			rel[i] += fright[5][0]
	var foot_size := under.size
	var loose := _ranks.loose
	var state := _ranks.state
	if walk_step and _ranks.on_steps() == 0:  # (nobody but men on their own feet, whose shadows are where everybody's are)
		for i in order:
			ci.draw_texture_rect_region(people, Rect2(rel[i] + off + under.position, foot_size), white, dark * _lit_faded(i) if tinted else dark, false, false)
	elif walk_step:  # (who steps has his shadow under a walking man's feet)
		var w_under: Rect2 = Person.foot_shadow(PeopleArt.under(_info, w_row, Rect2(-4, -1, 9, 2)), DummyEnemy.COL_SHADOW)[0]
		for i in order:
			var u := w_under if state[i] == WarRanks.State.STEPPING and loose[i] != 1 else under
			ci.draw_texture_rect_region(people, Rect2(rel[i] + off + u.position, u.size), white, dark * _lit_faded(i) if tinted else dark, false, false)
	elif tinted:
		for i in order:
			ci.draw_texture_rect_region(people, Rect2(rel[i] + at, foot_size), white, dark * _lit_faded(i), false, false)
	else:
		for i in order:
			ci.draw_texture_rect_region(people, Rect2(rel[i] + at, foot_size), white, dark, false, false)
	at = off - foot * k + Vector2(0.0, drop)
	var body := size * k
	drawn_body = [size, Rect2(at - off, body)]
	var cells: Array[Rect2] = []  # (the clip's frames: most men of a block are drawn from one of them)
	for f in n:
		cells.append(Rect2(block + Vector2(f * cell.x, y), size))
	var faces := _faces
	var looks := _ranks.look
	var look_at := _look_at
	var many := look_at.size()
	var held := _ranks.detached()  # (under a god's word they stand, or kneel, as they were bidden: nothing but their breath)
	var covered := not _covers.is_empty() and not held
	if covered and _covers.size() < looks.size():  # (men of another body have joined them since)
		_covers.resize(looks.size())
	var turns := 4 if held and many > 0 and _anim == ANIM_IDLE else n
	var lame := many > 0 and _ranks.lame
	var hp := _ranks.hp
	var half := _ranks.hp_full * 0.5
	if not tinted and not walk_step and not covered and scared.is_empty() and not lame and not loose.has(1) and faces.count(0) == faces.size():  # (every man in step and to the front, in the world's own light: most blocks, most of the time)
		if many == 0:
			for i in order:
				ci.draw_texture_rect_region(atlas, Rect2(rel[i] + at, body), cells[int(floorf((t + phase[i]) * fps)) % n], Color.WHITE, false, false)
		elif _anim == ANIM_IDLE and not held:
			var stand := PeopleArt.stand_table()
			for i in order:  # (PeopleArt.stand_frame(), without the call)
				var l := looks[i]
				var src := cells[stand[(l & 7) * PeopleArt.STAND_ROUND + ((int(floorf((t + phase[i]) * fps)) + l * 37) & (PeopleArt.STAND_ROUND - 1))]]
				src.position += look_at[l % many]
				ci.draw_texture_rect_region(atlas, Rect2(rel[i] + at, body), src, Color.WHITE, false, false)
		else:
			for i in order:
				var src := cells[int(floorf((t + phase[i]) * fps)) % turns]
				src.position += look_at[looks[i] % many]
				ci.draw_texture_rect_region(atlas, Rect2(rel[i] + at, body), src, Color.WHITE, false, false)
		return
	var clips := {}  # (the frames of the other clips and facings, by their row in the atlas, cut when a man needs them)
	var on_way := _ranks.on_way
	var gait := ANIM_WALK if _anim == ANIM_IDLE else _anim  # (the clip of a man who gets on, on his own feet: anim_of())
	var gait_fps: float = PeopleArt.FPS_AT[gait]
	var gait_t := floorf(_clock * gait_fps) / gait_fps
	var idle_fps: float = PeopleArt.FPS_AT[ANIM_IDLE]
	var idle_t := floorf(_clock * idle_fps) / idle_fps
	var marked := not faces.is_empty()
	var stand := PeopleArt.stand_table()
	for i in order:
		var a := _anim  # (src_of(), with what is the same for all of them read once)
		var face := _face_idx
		var beat: int
		if loose[i] == 1:
			var goes := on_way[i] == 1
			a = gait if goes else ANIM_IDLE
			face = face_of(i)
			beat = int(floorf((gait_t + phase[i]) * gait_fps if goes else (idle_t + phase[i]) * idle_fps))
		else:
			if marked and faces[i] != 0:
				face = faces[i] - 1
			if walk_step and state[i] == WarRanks.State.STEPPING:
				a = ANIM_WALK
				beat = int(floorf((w_t + phase[i]) * w_fps))
			else:
				beat = int(floorf((t + phase[i]) * fps))
		var hurt := lame and hp[i] <= half
		var how: Array = scared.get(i, [])
		if not how.is_empty() and how[1] >= 0:
			a = how[1]
			beat = how[2]
			face = how[3]
		elif many > 0:
			if hurt and a == ANIM_WALK:
				a = PeopleArt.LIMP
			elif covered and _covers[i] > _clock:
				if a == ANIM_IDLE:
					beat = PeopleArt.Alive.COVER
				else:
					a = PeopleArt.UNDER_ARROWS
			elif a == ANIM_IDLE:
				beat = beat & 3 if held else stand[(looks[i] & 7) * PeopleArt.STAND_ROUND + ((beat + looks[i] * 37) & (PeopleArt.STAND_ROUND - 1))]  # (PeopleArt.stand_frame(), without the call)
		var list := cells if a == _anim and face == _face_idx else _clip(clips, a * 4 + face, size)
		var src := list[beat % list.size()]
		if many > 0:
			src.position += look_at[looks[i] % many]
		ci.draw_texture_rect_region(atlas, Rect2(rel[i] + at, body), src, _lit_faded(i) if tinted else Color.WHITE, false, false)
		if hurt:
			PeopleArt.draw_blood(ci, PeopleArt.info(PeopleArt.look_name(_design, looks[i])), a * 4 + face, beat % list.size(), Rect2(rel[i] + at, body), _lit_faded(i) if tinted else Color.WHITE)


## The frames of the clip in row `row` of the atlas, as much of each cell as `size`; kept in `clips` for the draw that asks.
func _clip(clips: Dictionary, row: int, size: Vector2) -> Array[Rect2]:
	if not clips.has(row):
		var cell: Vector2 = _info[3]
		var block: Vector2 = _info[0]
		var out: Array[Rect2] = []
		for m in int(_info[15][row]):
			out.append(Rect2(block + Vector2(m * cell.x, _info[9][row] * cell.y), size))
		clips[row] = out
	return clips[row]


## light_of(i) with the fade of a rank just come on from beyond the edge.
func _lit_faded(i: int) -> Color:
	var c := light_of(i)
	if i < _fade.size():
		c.a *= _fade[i]
	return c


## How many ranks the last record drew (a headless run never calls _draw: what it would have drawn).
func shown_last() -> int:
	return _order.size()


## The anim (an index of PeopleArt.ANIMS) rank `i` plays now: the squad's, except a rank stepping up in a squad that stands, which walks.
func anim_of(i: int) -> int:
	if _ranks.loose[i] == 1:  # (on his own feet: he walks while he gets on, and stands where he cannot)
		return (ANIM_WALK if _anim == ANIM_IDLE else _anim) if _ranks.on_way[i] == 1 else ANIM_IDLE
	if _anim == ANIM_IDLE and _ranks.state[i] == WarRanks.State.STEPPING:
		return ANIM_WALK
	return _anim


## The walk-clock time rank `i` is drawn at (the quantised clip clock plus its own phase): a woken Person given it as his walk phase shows the very cell the rank showed.
func clock_of(i: int) -> float:
	var a := anim_of(i)
	var fps: float = PeopleArt.FPS_AT[a]
	return floorf(_clock * fps) / fps + _ranks.phase[i]


## The atlas rect rank `i` was last drawn with (as `_draw` cuts it).
func src_of(i: int) -> Rect2:
	var a := anim_of(i)
	var frame := int(floorf(clock_of(i) * PeopleArt.FPS_AT[a]))
	var block: Vector2 = _info[0]
	if not _look_at.is_empty():
		block += _look_at[_ranks.look[i] % _look_at.size()]
		if a == ANIM_WALK and _ranks.hp[i] <= _ranks.hp_full * 0.5:
			a = PeopleArt.LIMP
		elif covers(i):
			frame = PeopleArt.Alive.COVER if a == ANIM_IDLE else frame
			a = PeopleArt.UNDER_ARROWS if a != ANIM_IDLE else a
		elif a == ANIM_IDLE:
			frame = frame & 3 if _ranks.detached() else PeopleArt.stand_frame(_ranks.look[i], frame)
	var row := a * 4 + face_of(i)
	var cell: Vector2 = _info[3]
	return Rect2(block + Vector2((frame % int(_info[15][row])) * cell.x, _info[9][row] * cell.y), cell)


## An arrow came down at the world point `g`: the men within `reach` hold their shields over their heads, or duck, for about `seconds`. For the eye alone: their points are read as they were last
## made, and nothing is made anew for it.
func cover_at(g: Vector2, reach: float, seconds: float) -> void:
	if _look_at.is_empty() or _ranks == null or _lead_rec == Vector2.INF or _order.is_empty():
		return
	var lead := _ranks.frame_lead() if _ranks.detached() else _sq.lead()
	if not _box.grow(reach).has_point(g - lead + _lead_rec):
		return
	var pos := _ranks.pos
	var hit := false
	for i in _order:
		if pos[i].distance_squared_to(g) <= reach * reach:
			if _covers.size() != _ranks.size():
				_covers.resize(_ranks.size())
			var until := _clock + seconds * (0.8 + 0.1 * float(_ranks.look[i] % 5))
			_covers[i] = until
			_covers_next = minf(_covers_next, until)
			_stir(i)
			hit = true
	if hit:
		_show_stirred()


## How a god's power takes the men who live through it: thrown down, he gets up again; driven back a few steps, he crouches; or he turns to it and ducks.
enum Fright { THROWN, DRIVEN, STARES }
## Out to so far beyond the power's own reach (ground units) each of them happens; how fast the fright runs outward (units a second).
const FRIGHT_REACH := [1.3, 3.2, 6.5]
const FRIGHT_RUNS := 16.0
## Pictures of it a second; the first and the last picture of the clip a man gets up by, as he lies and as he crouches.
const FRIGHT_RATE := 12.0
const LIES := 0
const CROUCHES := 4
## Seconds he falls, goes back, and gets up; px he is thrown and driven.
const FALLS := 0.34
const RISES := 0.75
const THROWN_PX := 15.0
const DRIVEN_PX := 10.0


## A god's power struck at `g`, `near` ground units wide: the men round it who live are thrown down, driven back or stare (Fright), each in his own time; `all` is false for its own side, who know whose
## power it is and do not stare. For the eye alone: where a man stands for the battle is not touched, and only how he is drawn moves. Men on the march, under a god's word or on their own feet are left out.
func fright_at(g: Vector2, near: float, all := true) -> int:
	if _look_at.is_empty() or _ranks == null or _lead_rec == Vector2.INF or _order.is_empty() or _ranks.detached() or _anim != ANIM_IDLE:
		return 0
	var far: float = near + FRIGHT_REACH[Fright.STARES if all else Fright.DRIVEN]
	if not _box.grow(far).has_point(g - _sq.lead() + _lead_rec):
		return 0
	var pos := _ranks.pos
	var n := 0
	for i in _order:
		var off := pos[i] - g
		var d := off.length()
		if d > far or _ranks.loose[i] == 1 or _ranks.state[i] == WarRanks.State.STEPPING or not _ranks.is_living(i):
			continue
		var own := float(posmod(_ranks.look[i] * 37 + i * 101, 97)) / 97.0
		var how := Fright.THROWN if d < near + FRIGHT_REACH[0] * (0.7 + 0.6 * own) else (Fright.DRIVEN if d < near + FRIGHT_REACH[1] * (0.7 + 0.6 * own) else Fright.STARES)
		if how == Fright.STARES and not all:
			continue
		var way := Iso.ground_to_screen(off / maxf(d, 0.01))
		way = way / maxf(way.length(), 0.01) * (THROWN_PX if how == Fright.THROWN else (DRIVEN_PX if how == Fright.DRIVEN else 0.0)) * (0.7 + 0.5 * own)
		var stays: float = [0.5 + 1.4 * own, 0.9 + 1.5 * own, 1.4 + 1.8 * own][how]
		_frights[i] = [_clock + maxf(d - near, 0.0) / FRIGHT_RUNS + 0.12 * own, stays, how, way, facing_index(-off), []]
		n += 1
	_fright_beat = -1
	return n


## How a frightened man is drawn now: [px beside his place, the clip's row in ANIMS (-1: his own), its picture, the facing (-1: his own)]; empty once it is over.
func fright_of(i: int) -> Array:
	var f: Array = _frights[i]
	var t: float = _clock - f[0]
	var back: float = FALLS + f[1]
	if t >= back + RISES:
		return []
	if t < 0.0:
		return [Vector2.ZERO, -1, 0, -1]
	var gone := minf(t / FALLS, 1.0)
	gone = 1.0 - (1.0 - gone) * (1.0 - gone)
	var home := clampf((t - back) / RISES, 0.0, 1.0)
	var px: Vector2 = ((f[3] as Vector2) * gone * (1.0 - home)).round()
	var last := int(_info[15][RISE * 4 + int(f[4])]) - 1
	match int(f[2]):
		Fright.THROWN:
			var picture := roundi(lerpf(float(last), float(LIES), gone)) if t < FALLS else roundi(lerpf(float(LIES), float(last), home))
			return [px, RISE, picture, f[4]]
		Fright.DRIVEN:
			if t < FALLS:
				return [px, ANIM_WALK, int(t * 16.0), f[4]]
			return [px, RISE, roundi(lerpf(float(CROUCHES), float(last), home)), f[4]]
	return [Vector2.ZERO, ANIM_IDLE, PeopleArt.Alive.COVER if fmod(t, 1.7) < 1.1 else 0, f[4]]


## The frightened are drawn again when their picture changes, and who is over it stands as he stood.
func _frighten() -> void:
	var beat := int(_clock * FRIGHT_RATE)
	if beat == _fright_beat:
		return
	_fright_beat = beat
	var changed := false
	for i: int in _frights.keys():
		var how: Array = [] if i >= _ranks.size() or not _ranks.is_living(i) or _ranks.detached() or _anim != ANIM_IDLE else fright_of(i)
		if how.is_empty():
			_frights.erase(i)
		elif how == _frights[i][5]:
			continue
		else:
			_frights[i][5] = how
		changed = true
		_stir(i)
	if changed:
		_show_stirred()


## Whether rank `i` covers himself now.
func covers(i: int) -> bool:
	return i < _covers.size() and _covers[i] > _clock and not _ranks.detached()


## Whoever has covered himself long enough stands as he stood.
func _uncover() -> void:
	_covers_next = INF
	for i in _covers.size():
		if _covers[i] > _clock:
			_covers_next = minf(_covers_next, _covers[i])
		elif _covers[i] > 0.0:
			_covers[i] = 0.0
			_stir(i)
	if _covers_next == INF:
		_covers = PackedFloat32Array()
	_show_stirred()


## Draws those again who show another picture on the same ground (no record is made).
func _show_stirred() -> void:
	if _strips.is_empty():
		queue_redraw()
	else:
		for strip in _strips:
			if strip.stale:
				strip.stale = false
				strip.queue_redraw()
	_redraw_asides()


## The people sprite facing index rank `i` is drawn with: the way he walks when that is his own (WarRanks.walks_his_way), else his row's in a column on the road, else the body's.
func face_of(i: int) -> int:
	if _ranks.walks_his_way(i):
		return facing_index(_ranks.way_of[i])
	if _trail_mode:
		var r := _row_ys.bsearch(_ranks.local[i].y)
		if r < _row_faces.size():
			return _row_faces[r]
	return _face_idx


## A direction in the world that faces as rank `i` is drawn (face_of): what a Person who wakes from him turns to.
func face_way(i: int) -> Vector2:
	var d := _ranks.way_of[i] if _ranks.walks_his_way(i) else (row_dir(i) if _trail_mode else _ranks.facing_of(i))
	var f := face_of(i)
	return d if facing_index(d) == f else FACING_WAY[f]


## Whether the ranks stand on the block's trail now (a column on the road): their points are the trail's, not the lead's and the facing's.
func in_trail() -> bool:
	return _trail_mode


## The people sprite facing index the ranks draw with now.
func face_index() -> int:
	return _face_idx
