class_name WarRout
extends RefCounted
## The ending of a won crusade (design 2026-12-28): Halcyon's host breaks and runs for the west edge, our men nearest it give chase for a few steps, the rest cheer. Looks only: nobody is
## struck, no spirit moves, nothing is counted. CrusadeDirector makes it at the first frame of the ending, after it has stopped stepping the battle, so every man here is moved by this class alone:
## the figures (Person) by setting where they stand, the men drawn as ranks by drawing them itself in place of their squads' layers. One pass over the men a frame; nothing looks at pairs of men
## (but once, at the start, by a grid). Each man's own numbers come from his id, so a battle ends the same way every time.

## Our men chase at most this far (ground units), and go after a foe no farther than FOE_REACH.
const CHASE := 2.0
const KNOT := 3.0  # ground units to a side: how near men stand to be one knot
const CHASE_UNTIL := 2.0  # the rout's own seconds (the ending's slow opening holds them back): whoever still runs after a foe stops and cheers within 3 real seconds of the win
const FOE_REACH := 6.0
## The front of the host runs first, the last men this much later (seconds of battle).
const START_SPREAD := 2.0

## A man who gets this near the map's west edge has left the field.
const LEAVE_PAD := 0.6
## How far ahead a man looks for a way, and how near the stakes or the barricade he sets his feet (beyond their own half width).
const LOOK_AHEAD := 0.45
const TRAP_PAD := 0.15
const HOLE_PAD := 0.3
## A run's sideways drift for the first DRIFT_SECONDS, as a share of its pace: each man off his place in the rows.
const DRIFT := 0.45
const DRIFT_SECONDS := 2.0
## Men nearer than this to each other (the side of a grid cell) push apart as they run, so a way round something is a crowd and never a single file.
const ROOM := 0.6
## The first FRONT_SHARE of the host's depth turns within FRONT_WAIT (seconds of battle: the win is in slow motion, so 0.3 s as seen).
const FRONT_SHARE := 0.15
const FRONT_WAIT := 0.09
## A runner's pace, as a share of the panic pace: no two men quite alike.
const PACE_LOW := 0.85
const PACE_HIGH := 1.25
## The ground one loop of a clip covers (units): the frame shown is the ground gone, so feet do not slide whatever the pace.
const WALK_STRIDE := 0.5
const RUN_STRIDE := 1.07
## A cheering man pumps his weapon once in PUMP_LOW..PUMP_HIGH seconds, and hops HOP_PX while it is up. STILL_SHARE of them only look after the fled; CAMERA_SHARE of the rest face the camera
## (some 70 % of all).
## A cheering man jumps HOP_PX world pixels (6 px of the art), up in JUMP_UP seconds and down in JUMP_DOWN, about once a second, each in his own time, and rests between. His shadow stays on the ground.
const HOP_PX := 6.0
const JUMP_UP := 0.12
const JUMP_DOWN := 0.34
const JUMP_LOW := 0.9  # seconds from one jump to the next, at least and at most
const JUMP_HIGH := 1.1
## A man whose design has a cheer clip (PeopleArt.cheer_of()) shouts once a jump: from these seconds after it begins he shows the clip's frame 1, then 2 (his weapon up, over the top of the
## jump, the longest), then 3, then stands (frame 0).
const SHOUT_UP := 0.06
const SHOUT_HELD := 0.54
const SHOUT_DOWN := 0.64
## One hatted man in eight, not of the front row (a comrade stands before him), throws his hat once or twice: a copy of the hat cut from his own frame flies up and turns by quarter turns. His
## head is not drawn bare: there is no such art. HATS: design -> the hat's rect in the idle frame, one for each facing.
const HATS := {"militia_spear": [Rect2(14, 4, 9, 7), Rect2(9, 4, 9, 7), Rect2(9, 3, 12, 8), Rect2(11, 3, 11, 8)]}
const HAT_SECONDS := 0.9
const HAT_LOW := 18.0
const HAT_HIGH := 26.0
const HAT_AGAIN := 1.9  # seconds from his first throw to his second
const PUMP_LOW := 0.45
const PUMP_HIGH := 0.7
const STILL_SHARE := 1.0 / 6.0
const CAMERA_SHARE := 0.84
const CHEER_FX_EVERY := 0.3
## A runner looks for his way every STEER_EVERY frames (each on his own frame) and goes straight on between: he looked LOOK_AHEAD ahead, more than he covers before he looks again. What is
## in the way is asked once for each OPEN_CELL of ground (a cell's middle is nearer to any point of it than TRAP_PAD).
const STEER_EVERY := 8
## A man out of the view (VIEW_PAD px beyond it) is stepped once in AWAY_EVERY frames, by all of them at once, and not drawn.
const AWAY_EVERY := 6
const VIEW_PAD := 48.0
## The host's rear is found again once in REAR_EVERY frames.
const REAR_EVERY := 6
const OPEN_CELL := 0.2
## The height of one band of the drawn ranks on the screen (the y-sort's grain).
const BAND := 8.0
## How often a drawn man reads the light on him again, in frames.
const LIGHT_EVERY := 12

const RUN := 2
const WALK := 1
const IDLE := 0
const SWING := 7

## A pump, by the design: [seen from the front, seen from behind], each a loop of [clip, frame] with the arm up in its middle half. A design not here only hops.
const PUMPS := {
	"militia_spear": [[[IDLE, 0]], [[IDLE, 0]]],  # (the spear stands upright in his idle frame, and goes up with him)
	"zealot_brawler": [[[SWING, 2], [SWING, 3], [SWING, 4], [SWING, 3]], [[SWING, 3], [SWING, 4], [SWING, 4], [SWING, 3]]],
	"shield_veteran": [[[SWING, 2], [SWING, 3], [SWING, 4], [SWING, 3]], [[SWING, 2], [SWING, 3], [SWING, 4], [SWING, 5], [SWING, 4], [SWING, 3]]],
	"militia_archer": [[[IDLE, 0], [SWING, 2], [SWING, 2], [IDLE, 0]], [[IDLE, 0], [SWING, 2], [SWING, 2], [IDLE, 0]]],
}
const NO_PUMP := [[IDLE, 0], [IDLE, 0]]

enum Do { FLEE, CHASE, CHEER, GONE }


## One man: a figure (`p`), or a rank of the drawn design `info`. Which of the two is kept of its own: a figure freed under the ending (by a power still playing) compares equal to null.
class Man:
	var p: Person
	var figure := false
	var info: Array
	var design := ""
	var look := -1  # his number (Person.war_look)
	var at := Vector2.ZERO
	var from := Vector2.ZERO  # where the rout took him
	var does := 0
	var wait := 0.0
	var pace := 1.0
	var h := 0.0  # his own number, 0..1
	var way := Vector2.LEFT
	var left := 0.0  # ground still to chase
	var hand := 1.0
	var run_t := 0.0
	var face := 0
	var anim := 0
	var phase := 0.0
	var hop := 0.0
	var gone := 0.0  # ground covered: his clip's frame
	var runs := false  # his design has a running clip of its own
	var frame := 0  # the frame held while he does not walk or run
	var pumps: Array  # his design's PUMPS
	var turn := 0  # which of the frames between steps and looks is his
	var steered := false
	var since := 0  # frames since he looked for his way
	var px := Vector2.ZERO  # where he stands on the screen's plane, and whether that is in the view
	var seen := true
	var drawn := true  # this class draws him (a figure it does not draw shows himself)
	var off := Vector2.ZERO  # a figure: how far aside he was drawn when the battle was won, kept
	var light := Color.WHITE
	var throws := 0  # times he throws his hat
	var clip := {}  # his design's cheer clip
	var shout := -1  # the clip's frame he shows (-1: none, his own frames)
	var cheered := -1.0  # when he began to cheer


class Band:
	extends Node2D
	var rout: WeakRef
	var men: Array = []

	func _draw() -> void:
		var r := rout.get_ref() as WarRout
		if r != null:
			r.draw_band(self, men)


## The drawn ranks' holder: it goes when the battle's own rank layers go (a restart, the next night).
class Hats:
	extends Node2D
	var rout: WeakRef

	func _draw() -> void:
		var r := rout.get_ref() as WarRout
		if r != null:
			r.draw_hats(self)


class Holder:
	extends Node2D
	var guard: Object

	func _process(_delta: float) -> void:
		if not is_instance_valid(guard) or (guard as Node).is_queued_for_deletion():
			queue_free()


var _dref: WeakRef
var _men: Array[Man] = []
var _t := 0.0
var _frame := 0
var _cheer_t := 0.0
var _cheer_n := 0
var _holder: Holder
var _bands := {}  # band number -> Band
var _layers: Array[WeakRef] = []
var _lights: LightField
var _rear := Vector2.INF
var _front := Vector2.INF
var _field: WarField
var _hats: Hats
var _view := Rect2()  # the view this frame (screen plane px); no area: no camera, everything is seen
var _grid: WalkGrid
var _barricade := PackedVector2Array()
## The works that bar a runner's way west, each [its north end, its south end]; and who runs where this frame: cell -> (x sum, y sum, men).
var _bars: Array[PackedVector2Array] = []
var _shut := {}  # OPEN_CELL cell -> whether the works or the ground bar it
var _crowd := {}


func setup(d: CrusadeDirector) -> WarRout:
	_dref = weakref(d)
	_field = d.field
	_grid = d.crowd._grid if d.crowd != null else null
	if d.crowd != null and d.crowd._field != null:
		_lights = d.crowd._field.lights
	_read_traps(d)
	var squads: Array = []
	for list: Array in [d.halcyon, d.ours, d.host_reserve, d.wall_archers]:
		for sq: WarSquad in list:
			if not squads.has(sq):
				squads.append(sq)
	var seen := {}
	for sq: WarSquad in squads:
		sq.wake_all_rest()  # (a man at rest is a figure again: he cheers, or runs, as one)
		_take_ranks(sq)
		for p in sq.members():
			if seen.has(p.get_instance_id()) or p.parked or p.inside or not p.is_alive():
				continue
			seen[p.get_instance_id()] = true
			_take_figure(p)
	if d.crowd != null:
		d.crowd.ending_hold = true  # (nobody is moved aside for elbow room under the ending)
		if d.crowd._field != null:
			d.crowd._field.rank_hosts.clear()  # (a power that still burns or storms wakes nobody out of the ranks where they stood: they run now)
	_break_host()
	for m in _men:
		m.from = m.at
		m.px = Iso.ground_to_screen(m.at) + m.off
		if m.figure and _holder == null:
			m.drawn = false
		if m.figure and m.drawn:
			m.p.visible = false
			m.light = _light_at(m.at)
	_give_chase()
	_give_hats()
	for m in _men:
		m.pumps = PUMPS.get(PeopleArt.plain(m.design), [NO_PUMP, NO_PUMP])
		m.clip = PeopleArt.cheer_of(m.design)
		m.turn = int(m.h * 977.0) % (STEER_EVERY * AWAY_EVERY)
		m.since = m.turn % STEER_EVERY
	_drop_standards(d)
	return self


## The middle of the rear third (the easternmost) of those of Halcyon's who still run on the field (Vector2.INF: none): the view goes after it.
func rear() -> Vector2:
	return _rear


## The front of our line: the thickest knot of the westernmost third of ours, toward where the foe stood. A knot, not a middle: the middle of a line with gaps in it may be bare ground.
func front() -> Vector2:
	return _front


## Where every living man of a side stands now ({halcyon: true} his host's), those who have left the field too.
func positions(halcyon: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	for m in _men:
		if _alive(m) and _is_theirs(m) == halcyon:
			out.append(m.at)
	return out


## Whether ground point `g` is on the barricade or in a hole.
func in_trap(g: Vector2) -> bool:
	if _barricade.size() == 2 and WarWorks._seg_dist(g, _barricade[0], _barricade[1]) <= WarWorks.BARRICADE_HALF_W:
		return true
	var d := _director()
	return d != null and d.hazards != null and d.hazards.hole_at(g)


## What it draws the men with (null before anyone has run).
func holder() -> CanvasItem:
	return _holder


func step(delta: float) -> void:
	_t += delta
	_frame += 1
	_view = _view_now()
	var cheering: Array[Man] = []
	if _frame % STEER_EVERY == 1:
		_crowd.clear()
		for m in _men:
			if m.does == Do.FLEE:
				var c := Vector2i((m.at / ROOM).floor())
				_crowd[c] = (_crowd.get(c, Vector3.ZERO) as Vector3) + Vector3(m.at.x, m.at.y, 1.0)
	for m in _men:
		var frames := 1
		if not m.seen:
			if (_frame + m.turn) % AWAY_EVERY != 0:
				continue
			frames = AWAY_EVERY
		if m.does == Do.GONE:
			continue
		var p := m.p
		if m.figure:
			if not _alive(m):
				if m.drawn and is_instance_valid(m.p):  # (the dead are drawn by themselves)
					m.drawn = false
					m.p.visible = true
				continue
			if p.state != DummyEnemy.State.WANDER or p.is_frozen() or p.is_down():
				if m.drawn:  # (a power still playing has taken him: he shows himself from now)
					m.drawn = false
					p.visible = true
				m.at = p.ground_pos
				continue
			p.mind = Person.Mind.HOLD  # (whatever a power still playing has put in his head, his part here is this)
		m.hop = 0.0
		if _t < m.wait:
			m.anim = IDLE
			m.frame = -1
		elif m.does == Do.FLEE:
			_flee(m, delta * frames, frames)
		elif m.does == Do.CHASE:
			_chase(m, delta * frames)
		if m.does == Do.CHEER and _t >= m.wait:
			_cheer(m)
			cheering.append(m)
		m.px = Iso.ground_to_screen(m.at) + m.off + Vector2(0.0, WarLand.dip(m.at))
		m.seen = not _view.has_area() or _view.has_point(m.px)
		if m.figure:
			if not m.drawn:
				_pose(m, p)
			elif p.ground_pos != m.at:
				p.ground_pos = m.at
				p._sync_position()  # (his banner, where he carries one, goes with him)
	if _frame % REAR_EVERY == 1:
		_rear = _rear_of()
		_front = _front_of()
	_cheer_fx(delta, cheering)
	_redraw_ranks()


## The view now, on the screen's plane, VIEW_PAD beyond its edges.
func _view_now() -> Rect2:
	var d := _director()
	if d == null or d._moments == null or not is_instance_valid(d._moments) or d._moments._ctx == null:
		return Rect2()
	var cam := d._moments._ctx.shake
	if cam == null or not cam.is_inside_tree():
		return Rect2()
	var size := cam.get_viewport_rect().size / maxf(cam.zoom.x, 0.05)
	return Rect2(cam.get_screen_center_position() - size * 0.5, size).grow(VIEW_PAD)


func _light_at(at: Vector2) -> Color:
	if _lights == null:
		return Color.WHITE
	var amb := _lights.ambient
	var mod := Color(amb * _lights.tint.r, amb * _lights.tint.g, amb * _lights.tint.b)
	var c := DummyEnemy.lit(_lights.sample(at), maxf(amb, 0.01), _lights.tint)
	return Color(c.r / maxf(mod.r, 0.01), c.g / maxf(mod.g, 0.01), c.b / maxf(mod.b, 0.01))


func _front_of() -> Vector2:
	var xs := PackedFloat32Array()
	for m in _men:
		if not _is_theirs(m) and _alive(m):
			xs.append(m.at.x)
	if xs.is_empty():
		return Vector2.INF
	xs.sort()
	var to := xs[xs.size() / 3]
	var knots := {}
	var best := Vector3.ZERO
	for m in _men:
		if not _is_theirs(m) and _alive(m) and m.at.x <= to:
			var c := Vector2i((m.at / KNOT).floor())
			var knot: Vector3 = (knots.get(c, Vector3.ZERO) as Vector3) + Vector3(m.at.x, m.at.y, 1.0)
			knots[c] = knot
			if knot.z > best.z:
				best = knot
	return Vector2(best.x, best.y) / best.z if best.z > 0.0 else Vector2.INF


func _rear_of() -> Vector2:
	var run_x := PackedFloat32Array()
	for m in _men:
		if m.does == Do.FLEE:
			run_x.append(m.at.x)
	if run_x.is_empty():
		return Vector2.INF
	run_x.sort()
	var from := run_x[run_x.size() * 2 / 3]
	var sum := Vector2.ZERO
	var n := 0
	for m in _men:
		if m.does == Do.FLEE and m.at.x >= from and _alive(m):
			sum += m.at
			n += 1
	return sum / float(n) if n > 0 else Vector2.INF


func teardown() -> void:
	var d := _director()
	if d != null and d.crowd != null:
		d.crowd.ending_hold = false
	if is_instance_valid(_holder):
		_holder.queue_free()
	_holder = null
	_bands.clear()


# --- who is here ------------------------------------------------------------------------------------------------------------------

func _director() -> CrusadeDirector:
	return _dref.get_ref() as CrusadeDirector if _dref != null else null


func _read_traps(d: CrusadeDirector) -> void:
	var w := d.works
	if w == null or not is_instance_valid(w):
		return
	var spots := w.spots()
	if w.built("barricade") > 0.0 and not w.has_fallen("barricade"):
		_barricade = spots.barricade
		_bars.append(_barricade)  # (one length of it, no gap: men go round its nearer end; through the stakes they run, between them)
	for i in _bars.size():
		if _bars[i][0].y > _bars[i][1].y:
			_bars[i] = PackedVector2Array([_bars[i][1], _bars[i][0]])


func _new_man(id: int) -> Man:
	var m := Man.new()
	m.h = fposmod(float(id) * 0.6180339887, 1.0)
	m.hand = 1.0 if fposmod(float(id) * 0.754877666, 1.0) < 0.5 else -1.0
	m.phase = fposmod(float(id) * 0.3247179572, 1.0) * 2.0
	return m


func _take_figure(p: Person) -> void:
	var m := _new_man(p.get_instance_id())
	m.p = p
	m.figure = true
	m.design = p._design()
	m.look = p.war_look
	m.runs = p._own_art(RUN)
	m.at = p.ground_pos
	m.pace = p.pace
	p._design()
	m.info = p._design_info
	m.off = p.elbow + p.lag
	m.face = p.drawn_facing()
	m.drawn = p.deck_h <= 0.0 and p.statuses.is_empty()  # (who stands on the wall, or burns or freezes, shows himself)
	p.fight_target = null
	p.mind = Person.Mind.HOLD
	p._goal = Vector2.INF
	p._path = PackedVector2Array()
	p._target = p.ground_pos
	p.speed_cap = INF
	_men.append(m)


## The men of `sq` drawn as ranks: taken where they are drawn now, and drawn here from now on.
func _take_ranks(sq: WarSquad) -> void:
	var ranks := sq.ranks
	var layer := sq.rank_layer
	if ranks == null or not is_instance_valid(layer):
		return
	layer.sync_geometry()
	ranks.refresh()
	var theirs := sq.side == WarSquad.SIDE_HALCYON
	var unit_pace := float(WarUnits.stats(ranks.unit).pace)
	for i in ranks.size():
		if not ranks.is_living(i) or ranks.state[i] == WarRanks.State.OUT or not ranks.shown(i):
			continue
		var m := _new_man(sq.index * 1009 + i * 7 + (0 if theirs else 500009))
		m.design = PeopleArt.look_name(layer._design, ranks.look[i])
		m.look = ranks.look[i]
		m.info = PeopleArt.info(m.design)
		m.runs = (int(m.info[5]) >> RUN) & 1 == 1
		m.at = ranks.pos[i]
		m.pace = unit_pace * ranks.pace_of(i)
		m.face = layer.face_of(i)
		m.light = layer.light_of(i)
		m.does = Do.FLEE if theirs else Do.CHEER
		_men.append(m)
	_layers.append(weakref(layer))
	layer.visible = false
	if is_instance_valid(sq.rest_layer):
		sq.rest_layer.visible = false
	if _holder == null:
		_holder = Holder.new()
		_holder.name = "WarRout"
		_holder.y_sort_enabled = true
		_holder.guard = layer
		layer.get_parent().add_child(_holder)


func _alive(m: Man) -> bool:
	if not m.figure:
		return true
	return is_instance_valid(m.p) and m.p.is_alive()


func _is_theirs(m: Man) -> bool:
	return m.does == Do.FLEE or m.does == Do.GONE


## Halcyon's men and ours are told apart once: theirs run, the front first.
func _break_host() -> void:
	for m in _men:
		if m.p != null:
			m.does = Do.FLEE if m.p.side == WarSquad.SIDE_HALCYON else Do.CHEER
	var front := -INF
	var back := INF
	for m in _men:
		if m.does == Do.FLEE:
			front = maxf(front, m.at.x)
			back = minf(back, m.at.x)
	for m in _men:
		if m.does != Do.FLEE:
			continue
		var k := (front - m.at.x) / maxf(front - back, 0.001)
		m.wait = m.h * FRONT_WAIT + clampf((k - FRONT_SHARE) / (1.0 - FRONT_SHARE), 0.0, 1.0) * (START_SPREAD - FRONT_WAIT)
		m.pace *= Person.PANIC_SPEED * lerpf(PACE_LOW, PACE_HIGH, fposmod(m.h * 7.0, 1.0))
		m.way = Vector2.LEFT


## Those of ours with a foe within FOE_REACH go after him; the rest cheer. The foes are laid in a grid once, so nobody is asked about everybody.
func _give_chase() -> void:
	var cells := {}
	for m in _men:
		if m.does == Do.FLEE:
			var c := Vector2i((m.at / FOE_REACH).floor())
			if not cells.has(c):
				cells[c] = PackedVector2Array()
			cells[c].append(m.at)
	for m in _men:
		if m.does != Do.CHEER:
			continue
		m.wait = 0.15 + 0.75 * m.h
		var foe := _foe_near(cells, m.at)
		if foe == Vector2.INF or (m.p != null and m.p.deck_h > 0.0):
			continue
		m.does = Do.CHASE
		m.wait = 0.1 + 0.6 * m.h
		m.way = (foe - m.at).normalized() if foe.distance_to(m.at) > 0.1 else Vector2.LEFT
		m.left = minf(CHASE * (0.65 + 0.35 * fposmod(m.h * 5.0, 1.0)), foe.distance_to(m.at) + 2.0)
		# (our men keep CW3-1: the charge is the march, a little faster)
		m.pace = WarPace.march_speed(m.pace, 1.0) * WarPace.CHARGE_MULT


func _foe_near(cells: Dictionary, at: Vector2) -> Vector2:
	var c := Vector2i((at / FOE_REACH).floor())
	for dx: int in [0, -1, 1]:
		for dy: int in [0, -1, 1]:
			var list: Variant = cells.get(c + Vector2i(dx, dy))
			if list == null:
				continue
			for g: Vector2 in list:
				if g.distance_squared_to(at) <= FOE_REACH * FOE_REACH:
					return g
	return Vector2.INF


## Halcyon's standards fall where they were carried.
func _drop_standards(d: CrusadeDirector) -> void:
	if d._moments == null or not is_instance_valid(d._moments):
		return
	var carriers: Array[Person] = []
	for b in d.battalions:
		var m := b.members()
		if not m.is_empty() and m[0].side == WarSquad.SIDE_HALCYON:
			carriers.append(b.banner_carrier())
	for sq in d.halcyon:
		carriers.append(sq.banner_carrier())
	var dropped := 0
	for p in carriers:
		if p != null and dropped < WarFlags.CAP - 2:
			d._moments.flags.drop(p.ground_pos, WarPalette.HALCYON_GOLD)
			dropped += 1


# --- a man's step -----------------------------------------------------------------------------------------------------------------

func _blocked(g: Vector2) -> bool:
	var cell := Vector2i((g / OPEN_CELL).floor())
	var shut: Variant = _shut.get(cell)
	if shut == null:
		shut = _shut_at((Vector2(cell) + Vector2(0.5, 0.5)) * OPEN_CELL)
		_shut[cell] = shut
	if shut:
		return true
	var d := _director()  # (a pit may open under the ending: asked each time)
	return d != null and d.hazards != null and d.hazards.count() > 0 and d.hazards.hole_at(g, HOLE_PAD)


func _shut_at(g: Vector2) -> bool:
	if _grid != null and not _grid.walkable(g):
		return true
	return _barricade.size() == 2 and WarWorks._seg_dist(g, _barricade[0], _barricade[1]) <= WarWorks.BARRICADE_HALF_W + TRAP_PAD


## The way to the nearest open ground (Vector2.ZERO: none near).
func _way_out(g: Vector2, want: Vector2) -> Vector2:
	for r: float in [0.5, 1.0, 1.6, 2.4]:
		var best := Vector2.ZERO
		var best_dot := -INF
		for k in 12:
			var dir := Vector2.from_angle(TAU * float(k) / 12.0)
			if not _blocked(g + dir * r) and dir.dot(want) > best_dot:
				best = dir
				best_dot = dir.dot(want)
		if best != Vector2.ZERO:
			return best
	return Vector2.ZERO


## One step of `far` from where `m` stands towards `want`, round what is in the way. Returns false when there is no way.
func _walk(m: Man, want: Vector2, far: float) -> bool:
	var at := m.at
	var reach := maxf(far, LOOK_AHEAD)
	var dir := Vector2.ZERO
	if _blocked(at):
		dir = _way_out(at, want)
	else:
		for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
			var v := want.rotated(turn * m.hand)
			if not _blocked(at + v * reach):
				dir = v
				if turn < 0.0:
					m.hand = -m.hand  # (round the other side: he keeps to it, and does not dither)
				break
	if dir == Vector2.ZERO:
		return false
	m.at = at + dir * far
	m.way = dir
	return true


## A man with the barricade ahead of him makes for one of its ends, each for his own point and from his own distance.
func _round_works(m: Man, want: Vector2) -> Vector2:
	for bar in _bars:
		var a := bar[0]
		var b := bar[1]
		var ahead := m.at.x - lerpf(a.x, b.x, clampf(inverse_lerp(a.y, b.y, m.at.y), 0.0, 1.0))
		var wide := 0.6 + 2.4 * fposmod(m.h * 11.0, 1.0)
		if ahead <= 0.0 or ahead > 1.5 + 5.0 * fposmod(m.h * 5.0, 1.0) or m.at.y < a.y - 0.8 or m.at.y > b.y + 0.8:
			continue
		var north := m.at.y - a.y < b.y - m.at.y
		var goal := (a + Vector2(0.0, -wide)) if north else (b + Vector2(0.0, wide))
		return (goal - m.at).normalized()
	return want


func _flee(m: Man, delta: float, frames: int) -> void:
	m.run_t += delta
	var far := m.pace * delta
	m.frame = -1
	m.since += frames
	if m.steered and m.since < STEER_EVERY and not _blocked(m.at + m.way * maxf(far, LOOK_AHEAD)):
		m.at += m.way * far
		m.gone += far
		_after_step(m)
		return
	m.since = 0
	var at := m.at
	var east := WarField.STREAM_X + WarField.STREAM_W
	var lane := (m.h - 0.5) * (WarField.FORD_W - 0.8)
	var want := Vector2.LEFT
	if at.x > east + 0.4:  # to the ford, the only way over the stream
		want = (Vector2(east + 0.2, _field.ford_y() + lane) - at).normalized()
		if at.x - east > 6.0 and m.run_t < DRIFT_SECONDS:
			want = (want + Vector2(0.0, (fposmod(m.h * 13.0, 1.0) - 0.5) * DRIFT * 2.0)).normalized()
	elif at.x > WarField.STREAM_X - 0.8:
		want = (Vector2(WarField.STREAM_X - 1.2, _field.ford_y() + lane) - at).normalized()
	else:
		want = Vector2(-1.0, (fposmod(m.h * 13.0, 1.0) - 0.5) * DRIFT).normalized()
	want = _round_works(m, want)
	var here: Vector3 = _crowd.get(Vector2i((at / ROOM).floor()), Vector3.ZERO)
	if here.z > 1.0:
		var apart := at - Vector2(here.x, here.y) / here.z
		if apart.length_squared() < 0.0001:
			apart = Vector2.from_angle(m.h * TAU)
		want = (want + apart.normalized() * 0.25 * minf(here.z - 1.0, 4.0)).normalized()
	m.steered = _walk(m, want, far)
	if m.steered:
		m.anim = RUN if m.runs else WALK
		m.gone += far
	else:
		m.anim = IDLE
	_after_step(m)


func _after_step(m: Man) -> void:
	if m.at.x <= _field.west_edge() + LEAVE_PAD:
		m.does = Do.GONE
		if m.p != null:
			m.p.visible = false
			m.p.ground_pos = m.at
	m.face = WarRankLayer.facing_index(m.way)


func _chase(m: Man, delta: float) -> void:
	var far := minf(m.pace * delta, m.left)
	if _t >= CHASE_UNTIL or far <= 0.0 or not _walk(m, m.way, far):
		m.does = Do.CHEER
		return
	m.left -= far
	m.gone += far
	m.frame = -1
	m.anim = WALK
	m.face = WarRankLayer.facing_index(m.way)


func _cheer(m: Man) -> void:
	var still := fposmod(m.h * 29.0, 1.0) < STILL_SHARE
	if still or fposmod(m.h * 17.0, 1.0) >= CAMERA_SHARE:
		m.face = WarRankLayer.facing_index(Vector2.LEFT)  # after the fled
	else:
		m.face = PeopleArt.Facing.SW if fposmod(m.h * 41.0, 1.0) < 0.5 else PeopleArt.Facing.SE
	if still:
		m.anim = IDLE
		m.frame = 0
		m.shout = -1
		return
	var back := m.face == PeopleArt.Facing.NE or m.face == PeopleArt.Facing.NW
	var loop: Array = m.pumps[1 if back else 0]
	var period := lerpf(PUMP_LOW, PUMP_HIGH, fposmod(m.h * 3.0, 1.0))
	var at := fposmod(_t / period + m.h * 7.0, 1.0)
	var shown: Array = loop[int(at * loop.size())]
	m.anim = shown[0]
	m.frame = shown[1]
	if m.cheered < 0.0:
		m.cheered = _t
	if m.drawn:  # (a man who shows himself would take his shadow up with him)
		m.hop = -_jump(m)
	if not m.clip.is_empty():
		var since := _since_jump(m)
		m.shout = 1 if since < SHOUT_UP else (2 if since < SHOUT_HELD else (3 if since < SHOUT_DOWN else 0))
		m.anim = IDLE
		m.frame = 0


## Seconds since his last jump began: each man jumps in his own time.
func _since_jump(m: Man) -> float:
	var every := lerpf(JUMP_LOW, JUMP_HIGH, fposmod(m.h * 19.0, 1.0))
	return fposmod(_t + m.h * 7.0 * every, every)


## How high (px) he is in his jump now.
func _jump(m: Man) -> float:
	var at := _since_jump(m)
	if at < JUMP_UP:
		var up := 1.0 - at / JUMP_UP
		return roundf(HOP_PX * (1.0 - up * up))
	if at < JUMP_UP + JUMP_DOWN:
		return roundf(HOP_PX * (0.5 + 0.5 * cos(PI * (at - JUMP_UP) / JUMP_DOWN)))
	return 0.0


## Who throws his hat: of ours in a hatted design, one in four of those who have a comrade before them (west, toward where the foe stood).
func _give_hats() -> void:
	var cells := {}
	for m in _men:
		if m.does == Do.FLEE:
			continue
		var c := Vector2i(m.at.floor())
		if not cells.has(c):
			cells[c] = PackedVector2Array()
		cells[c].append(m.at)
	for m in _men:
		if m.does == Do.FLEE or not HATS.has(PeopleArt.plain(m.design)) or int(m.h * 997.0) % 8 != 0 or not _covered(cells, m.at):
			continue
		m.throws = 1 + int(m.h * 991.0) % 2


func _covered(cells: Dictionary, at: Vector2) -> bool:
	var c := Vector2i(at.floor())
	for dx: int in [-1, 0]:
		for dy: int in [-1, 0, 1]:
			for g: Vector2 in cells.get(c + Vector2i(dx, dy), PackedVector2Array()):
				if at.x - g.x > 0.2 and at.x - g.x < 1.2 and absf(at.y - g.y) < 0.5:
					return true
	return false


## The hats in the air, over everybody.
func draw_hats(ci: Node2D) -> void:
	for m in _men:
		if m.throws == 0 or m.cheered < 0.0 or not m.drawn or not m.seen or m.does != Do.CHEER:
			continue
		var t := _t - m.cheered - 0.2 - m.h * 1.3
		if t > HAT_AGAIN and m.throws > 1:
			t -= HAT_AGAIN
		if t < 0.0 or t >= HAT_SECONDS:
			continue
		var u := t / HAT_SECONDS
		var info := m.info
		var row := IDLE * 4 + m.face
		var cell: Vector2 = info[3]
		var k: float = info[7]
		var hat := PeopleArt.hat_of(m.design, m.face, HATS[PeopleArt.plain(m.design)])
		if not hat.has_area():
			continue
		var src := Rect2(info[0] + Vector2(0.0, info[9][row] * cell.y) + hat.position, hat.size)
		var head := m.px.round() - (info[2] as Vector2) * k + (hat.position + hat.size * 0.5) * k
		var high := lerpf(HAT_LOW, HAT_HIGH, fposmod(m.h * 23.0, 1.0)) * 4.0 * u * (1.0 - u)
		var at := (head + Vector2(m.hand * 3.0 * sin(PI * u), -high)).round()
		ci.draw_set_transform(at, float(int(u * 8.0) % 4) * PI * 0.5 * m.hand)
		ci.draw_texture_rect_region(info[6], Rect2(-hat.size * k * 0.5, hat.size * k), src, m.light, false, false)


## Where in its loop a walking or running man's clip is (0..1): by the ground he has covered, each from his own foot.
func _stride_at(m: Man) -> float:
	return fposmod(m.gone / (RUN_STRIDE if m.anim == RUN else WALK_STRIDE) + m.h, 1.0)


## A figure shows the man's clip.
func _pose(m: Man, p: Person) -> void:
	p.draw_shift = Vector2(0.0, m.hop + WarLand.dip(m.at))
	if m.does == Do.CHEER and _t >= m.wait:
		p._facing = 1 if m.face == PeopleArt.Facing.SE or m.face == PeopleArt.Facing.NE else -1
		p._back = m.face == PeopleArt.Facing.NE or m.face == PeopleArt.Facing.NW
		if m.anim == SWING:
			p._design()
			var frames: int = p._design_info[4][SWING * 4 + m.face]
			p.show_crew(SWING, 0.3, (mini(m.frame, frames - 1) + 0.5) / maxf(frames, 1.0))
		else:
			p.crew_show_left = 0.0
	elif m.anim == IDLE:
		p.crew_show_left = 0.0
	else:
		p.face_toward(m.way)
		p._design()
		var n: int = p._design_info[4][m.anim * 4 + WarRankLayer.facing_index(m.way)]
		var at := _stride_at(m)
		if p._own_art(m.anim):
			p.show_crew(m.anim, 0.3, at / p._legs(n) if m.anim == WALK else at)
		else:
			p.crew_show_left = 0.0
			p.set_walk_phase(at * float(n) / PeopleArt.FPS_AT[WALK])
			p.show_walk(0.3)
	p._sync_position()


func _cheer_fx(delta: float, cheering: Array[Man]) -> void:
	var d := _director()
	_cheer_t -= delta
	if _cheer_t > 0.0 or cheering.is_empty() or d == null or d._moments == null or not is_instance_valid(d._moments):
		return
	_cheer_t = CHEER_FX_EVERY
	_cheer_n += 1
	var m := cheering[(_cheer_n * 137) % cheering.size()]
	d._moments.fx.cheer(m.at, WarPalette.god_colour().lightened(0.35))


# --- the drawn ranks --------------------------------------------------------------------------------------------------------------

func _redraw_ranks() -> void:
	if not is_instance_valid(_holder):
		return
	for b: Band in _bands.values():
		b.men.clear()
	for m in _men:
		if not m.drawn or not m.seen or m.does == Do.GONE or (m.figure and not _alive(m)):
			continue
		var k := int(floorf(m.px.y * 2.0 / BAND))
		var band: Band = _bands.get(k)
		if band == null:
			band = Band.new()
			band.rout = weakref(self)
			band.position = Vector2(0.0, float(k) * BAND + BAND * 0.5)
			band.material = WarPalette.material()
			band.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_holder.add_child(band)
			_bands[k] = band
		band.men.append(m)
	var mod := Color.WHITE
	var amb := 1.0
	if _lights != null:
		amb = _lights.ambient
		mod = Color(amb * _lights.tint.r, amb * _lights.tint.g, amb * _lights.tint.b)
		for i in range(_frame % LIGHT_EVERY, _men.size(), LIGHT_EVERY):
			var m := _men[i]
			if m.drawn and m.seen:
				m.light = _light_at(m.at)
	if _hats == null:
		_hats = Hats.new()
		_hats.rout = weakref(self)
		_hats.z_index = 1
		_hats.material = WarPalette.material()
		_hats.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_holder.add_child(_hats)
	_hats.modulate = mod
	_hats.queue_redraw()
	for b: Band in _bands.values():
		b.modulate = mod
		b.visible = not b.men.is_empty()
		b.queue_redraw()


## One band's men, shadows first: as WarRankLayer draws a rank, and a Person his own body.
func draw_band(ci: Node2D, men: Array) -> void:
	for m: Man in men:
		var row := m.anim * 4 + m.face
		var under: Array = Person.foot_shadow(PeopleArt.under(m.info, row, Rect2(-4, -1, 9, 2)), DummyEnemy.COL_SHADOW)
		var r: Rect2 = under[0]
		var at := m.px.round() - ci.position
		ci.draw_texture_rect_region(m.info[8][0], Rect2(at + r.position, r.size), m.info[8][1], under[1], false, false)
	for m: Man in men:
		var info := m.info
		var row := m.anim * 4 + m.face
		var cell: Vector2 = info[3]
		var k: float = info[7]
		var n: int = info[4][row]
		var frame := int(floorf((_t + m.phase) * PeopleArt.FPS_AT[m.anim])) % maxi(n, 1)
		if m.frame >= 0:
			frame = mini(m.frame, n - 1)
		elif m.anim == WALK or m.anim == RUN:
			frame = mini(int(_stride_at(m) * float(n)), n - 1)
		var src := Rect2(info[0] + Vector2(frame * cell.x, info[9][row] * cell.y), cell)
		var foot: Vector2 = info[2]
		if m.shout >= 0:
			var clip := m.clip
			cell = Vector2(clip.cell[0], clip.cell[1])
			foot = Vector2(clip.foot[0], clip.foot[1])
			src = Rect2(Vector2(clip.at[0], clip.at[1]) + Vector2(float(m.shout), float(m.face)) * cell, cell)
		var at := m.px.round() - ci.position - foot * k + Vector2(0.0, m.hop)
		ci.draw_texture_rect_region(info[6], Rect2(at, cell * k), src, m.light, false, false)
