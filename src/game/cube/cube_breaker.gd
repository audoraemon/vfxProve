class_name CubeBreaker
extends CubeRule
## The Stone-breaker (Cube higher Awakens §3.2, from The Elder Tree). One soldier of a wave carries a hammer. He takes the maze's own cell road
## as if every gate were down, stops before the first raised gate on it (the one the Plan marked) and hammers it for BREAK_SECONDS; stopping him for a moment starts the
## count again. A broken gate stays down for the rest of the wave and its stone comes back in the next Plan. Once it falls he walks on to the
## next raised one; with none ahead he is a ring soldier like any other. No random number.

const BREAK_SECONDS := 10.0
## He hammers from within this of his standing place.
const REACH := 1.0
## His standing place, from the middle of the gate back along his road (the gate's blocker reaches 0.75).
const STAND_BACK := 1.25
const TAG := "BREAKS IN %d"
const TAG_MAN := "STONE-BREAKER"
const NOTE := " BREAKER"
const WORDS := "A STONE-BREAKER COMES - HE BREAKS THE FIRST GATE ON HIS ROAD"
const ROW := "A gate breaks"
const KNOCK := &"msn_knock"
const KNOCK_DB := 0.0
const DUST := Color(0.94, 0.89, 0.78)

## Each maze's cell road with every gate down (each cell's next one toward the court), by its instance id: the layout never changes, and the
## Plan asks every frame.
static var _roads := {}

## The wave's breakers, by instance id: {"party": WeakRef to his CubeParty, "mark": the slot he is bound for (-1: none) and "stand": where he
## stands for it, "gate": the slot he hammers (-1: none), "count": seconds hammered}.
var _men := {}
## Slots broken this wave.
var _broken: Array[int] = []
var _comes := false
var _view: Hammers
## The Plan's marked gates (_marked()) and what they were worked out from: the raised gates and the wave. Worked out again only when
## one of them changes (_mark_builds counts the times).
var _marks: Array[int] = []
var _marks_from: Array = []
var _mark_builds := 0


## The first raised gate on the road from `at` to the court with every gate down: {"gate": slot (-1: none), "stand": where he stands to
## hammer it, on `at`'s side}. `raised` is CubeDirector.raised.
static func first_gate(maze: CubeMaze, at: Vector2, raised: Array) -> Dictionary:
	var key := maze.get_instance_id()
	if not _roads.has(key):
		_roads[key] = maze._bfs_full(maze._court_cells(), {}).parent
	var parent: Dictionary = _roads[key]
	var slots := maze.slots()
	var c := maze._cell_at(at)
	while parent.has(c):
		var next: Vector2i = parent[c]
		var edge := maze._edge_between(c, next)
		for i in slots.size():
			if raised[i] and slots[i].edge == edge:
				var mid: Vector2 = slots[i].at
				return {"gate": i, "stand": mid + (maze._cell_centre(c) - mid).normalized() * STAND_BACK}
		c = next
	return {"gate": -1, "stand": Vector2.INF}


func setup(d: CubeDirector) -> CubeRule:
	super(d)
	if d._art != null:
		_view = Hammers.new()
		_view.rule = weakref(self)
		_view.name = "CubeHammers"
		_view.z_index = 3
		d._art.add_child(_view)
	return self


## While a breaker walks to a raised gate or hammers it.
func wants_step() -> bool:
	var d := _d
	if d == null or d.phase != CubeDirector.Phase.FIGHT:
		return false
	for id: int in _men:
		var mark := int(_men[id].mark)
		if mark >= 0 and d.raised[mark] and _man(id) != null:
			return true
	return false


func begin_wave() -> void:
	_men.clear()
	_broken.clear()
	_marks_from.clear()
	_comes = _d._wave(_d.parties_sent).any(func(g: Dictionary) -> bool: return bool(g.breaker))


func on_spawn(p: Person, kind: StringName, party: CubeParty) -> void:
	if kind == &"breaker":
		var job := {"party": weakref(party), "mark": -1, "stand": Vector2.INF, "gate": -1, "count": 0.0}
		_men[p.get_instance_id()] = job
		# From his door, as the Plan marked it (gate_note()).
		_bound_for(job, _d.maze.entrance_spawns()[party._entrance])


func order(p: Person, _party: CubeParty, force: bool) -> bool:
	var d := _d
	if not _men.has(p.get_instance_id()):
		return false
	var job: Dictionary = _men[p.get_instance_id()]
	if _bound_for(job, p.ground_pos) < 0:
		return false
	# Asleep or frightened he is left to it: an order would wake or turn him at once.
	if p.mind == Person.Mind.ASLEEP or p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE:
		return true
	var stand := d.snap(job.stand)
	if force or p.mind != Person.Mind.POST or not p.anchor.is_equal_approx(stand):
		p.send_to_post(stand, false, true)
	return true


func step(dt: float) -> void:
	var d := _d
	for id: int in _men:
		var job: Dictionary = _men[id]
		var p := _man(id)
		var gate := -1
		if p != null:
			var mark := _bound_for(job, p.ground_pos)
			if mark >= 0 and _hammering(p, d.snap(job.stand)):
				gate = mark
		if gate != int(job.gate):
			# A new count: it begins with his first blow (0 s hammered).
			job.gate = gate
			job.count = 0.0
			if gate >= 0:
				_knock(gate)
			continue
		if gate < 0:
			continue
		var before := float(job.count)
		job.count = before + dt
		if floorf(float(job.count) + 0.0001) > floorf(before + 0.0001):
			_knock(gate)
		if float(job.count) >= BREAK_SECONDS - 0.0001:
			_break(gate)
			job.gate = -1
			job.count = 0.0


## The slot he is bound for (-1: none). Once found it is his until it is down, so the Plan's mark holds wherever his feet take him; then he
## looks again from `from`.
func _bound_for(job: Dictionary, from: Vector2) -> int:
	var d := _d
	if int(job.mark) < 0 or not d.raised[int(job.mark)]:
		var ahead := first_gate(d.maze, from, d.raised)
		job.mark = int(ahead.gate)
		job.stand = ahead.stand
	return int(job.mark)


## At his post, on his feet and in nobody's hold.
func _hammering(p: Person, stand: Vector2) -> bool:
	return p.mind == Person.Mind.POST and p.anchor.is_equal_approx(stand) and p.ground_pos.distance_to(stand) <= REACH \
		and p.state == Person.State.WANDER and not p.held_by_god() and not p.is_down() and not p.is_frozen() and not p.is_screaming() \
		and p.wait <= 0.0 and p._flinch_left <= 0.0 and p.pace_hold() > 0.0 and not (p.is_dreaded() and not p.is_shadow())


## The breaker of instance `id`, or null: gone, dead, out of the maze or walking out. (A man who has left stays valid for a frame.)
func _man(id: int) -> Person:
	var v: Variant = instance_from_id(id) if is_instance_id_valid(id) else null
	if v == null or not _men.has(id):
		return null
	var p: Person = v
	var party := (_men[id].party as WeakRef).get_ref() as CubeParty
	if party == null or not p.is_alive() or not party.members().has(p) or party._role_of(p) == CubeParty.Role.RETREAT:
		return null
	return p


func _break(i: int) -> void:
	var d := _d
	d.raised[i] = false
	_broken.append(i)
	d._stamp(i, false)
	d._after_gate(i)
	# Bound for the next one at once, so the step line is never another's for the frame between.
	for id: int in _men:
		var p := _man(id)
		if p != null:
			_bound_for(_men[id], p.ground_pos)
	if d._art != null:
		d._art.burst(&"broken", Iso.ground_to_screen(d.maze.slots()[i].at) + Vector2(0.0, -12.0), DUST, 40, 60.0)


func _knock(i: int) -> void:
	var d := _d
	var at: Vector2 = d.maze.slots()[i].at
	if d._art != null:
		d._art.burst(&"knock", Iso.ground_to_screen(at) + Vector2(0.0, -14.0), DUST, 8, 30.0)
	if is_instance_valid(d._snd):
		d._snd.cue(KNOCK, at, KNOCK_DB)


## The hammering now: slot -> seconds left (the least of two hammers on one gate). Nothing outside a Fight.
func _counts() -> Dictionary:
	var out := {}
	var d := _d
	if d == null or d.phase != CubeDirector.Phase.FIGHT:
		return out
	for id: int in _men:
		var gate := int(_men[id].gate)
		if gate >= 0 and d.raised[gate] and _man(id) != null:
			out[gate] = minf(out.get(gate, BREAK_SECONDS), maxf(BREAK_SECONDS - float(_men[id].count), 0.0))
	return out


## Seconds until the soonest gate breaks, or -1 when nobody hammers.
func breaks_in() -> float:
	var counts := _counts()
	return counts.values().min() if not counts.is_empty() else -1.0


## The slots broken in this wave.
func broken() -> Array[int]:
	return _broken.duplicate()


func end_wave() -> void:
	_men.clear()
	_broken.clear()
	_comes = false


func holds_stone(i: int) -> bool:
	return _broken.has(i)


func gate_note(i: int) -> String:
	var d := _d
	var spawns := d.maze.entrance_spawns()
	for g in d._wave(d.parties_sent):
		if bool(g.breaker) and int(first_gate(d.maze, spawns[int(g.entrance)], d.raised).gate) == i:
			return NOTE
	return ""


func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	var d := _d
	if d == null or d.phase != CubeDirector.Phase.FIGHT:
		return out
	for id: int in _men:
		var p := _man(id)
		if p != null:
			out.append(MapTag.person(p, LegendPanel.DANGER, TAG_MAN, true))
	var counts := _counts()
	for gate: int in counts:
		var t := MapTag.place(d.maze.slots()[gate].at, LegendPanel.DANGER, TAG % maxi(ceili(float(counts[gate])), 1), 0.0, true)
		t.ring = clampf(1.0 - float(counts[gate]) / BREAK_SECONDS, 0.0, 1.0)
		out.append(t)
	return out


func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var left := breaks_in()
	if left >= 0.0:
		out.append({"in": left, "label": ROW})
	return out


func wave_words() -> String:
	return WORDS if _comes else ""


func teardown() -> void:
	_men.clear()
	_broken.clear()
	if is_instance_valid(_view):
		if _view.is_inside_tree():
			_view.queue_free()
		else:
			_view.free()
	_view = null


## Whether the Plan has a gate to mark (gate_note()).
func _marked() -> Array[int]:
	var d := _d
	if d == null or d.phase != CubeDirector.Phase.PLAN:
		return []
	var from: Array = [d.parties_sent, d.raised.duplicate()]
	if from != _marks_from:
		_marks_from = from
		_mark_builds += 1
		_marks = []
		for i in d.raised.size():
			if d.raised[i] and gate_note(i) != "":
				_marks.append(i)
	return _marks


## The hammers (look only): one at each breaker's side, swinging while he strikes; in the Plan, a great one over the gate marked for him,
## its cells ringed in red, so the mark reads wherever the drawn roads run.
class Hammers extends Node2D:
	const HAFT := Color(0.45, 0.30, 0.18)
	const HEAD := Color(0.62, 0.64, 0.72)
	const EDGE := Color(0.10, 0.08, 0.14)
	const MARK := Color(1.0, 0.36, 0.26)
	## The Plan's hammer over the marked gate, this far above its middle (px) and this many times the man's.
	const MARK_UP := 62.0
	const MARK_SCALE := 2.0
	var rule: WeakRef
	var _shown := false

	func _process(_delta: float) -> void:
		var r := rule.get_ref() as CubeBreaker
		var any := r != null and r._d != null and (r._d.phase == CubeDirector.Phase.FIGHT and not r._men.is_empty() or not r._marked().is_empty())
		if any or _shown:
			_shown = any
			queue_redraw()

	func _draw() -> void:
		var r := rule.get_ref() as CubeBreaker
		if r == null or not _shown:
			return
		var t := Time.get_ticks_msec() * 0.001
		for i in r._marked():
			var slot: Dictionary = r._d.maze.slots()[i]
			var rect: Rect2 = slot.rect
			var ring := PackedVector2Array()
			for at: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position]:
				ring.append(Iso.ground_to_screen(at))
			var beat := 0.75 + 0.25 * sin(t * 4.0)
			draw_polyline(ring, Color(MARK, beat), 3.0)
			var top := Iso.ground_to_screen(slot.at) + Vector2(0.0, -MARK_UP)
			draw_circle(top, 17.0, Color(EDGE, 0.85))
			draw_arc(top, 17.0, 0.0, TAU, 32, Color(MARK, beat), 2.0)
			_hammer(top + Vector2(-5.0, 9.0), 0.55 + 0.2 * sin(t * 4.0), MARK_SCALE)
		if r._d.phase != CubeDirector.Phase.FIGHT:
			return
		for id: int in r._men:
			var p := r._man(id)
			if p == null:
				continue
			# Raised slowly, brought down fast, once a second while he counts; else it hangs at his side.
			var f := fposmod(float(r._men[id].count), 1.0)
			var angle := lerpf(0.5, -1.1, f / 0.8) if f < 0.8 else lerpf(-1.1, 1.3, (f - 0.8) / 0.2)
			if int(r._men[id].gate) < 0:
				angle = 0.25 + 0.04 * sin(t * 3.0)
			_hammer(p.foot_px() + Vector2(5.0, -7.0), angle, 1.0)


	## A hammer held at `hand`, its haft turned `angle` from upright.
	func _hammer(hand: Vector2, angle: float, size: float) -> void:
		var tip := hand + Vector2(0.0, -10.0 * size).rotated(angle)
		draw_line(hand, tip, EDGE, 3.0 * size)
		draw_line(hand, tip, HAFT, size)
		draw_set_transform(tip, angle, Vector2(size, size))
		draw_rect(Rect2(-4.0, -3.0, 8.0, 5.0), EDGE)
		draw_rect(Rect2(-3.0, -2.0, 6.0, 3.0), HEAD)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
