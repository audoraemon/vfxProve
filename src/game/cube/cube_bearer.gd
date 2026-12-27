class_name CubeBearer
extends CubeRule
## The Lantern bearer (Cube higher Awakens §3.1, from The Young Tree). One soldier of a wave (CubeParty's &"bearer") carries a tall lantern:
## a marcher who is frightened, lured or asleep within RADIUS of him comes to after COMES_TO, the bearer himself after FREES_HIMSELF, where
## it would have lasted its full time. A count is one man's, one state's: it starts again when the state ends or changes, when he leaves the
## light, and when the power lays it on him afresh. A whisper, a compulsion (the Wisp's Enthrall too) and a stun are holds, and last. The light
## is ground distance, walls or not; it dies with him, or goes with him out of the maze. No random number.

const RADIUS := 4.0
const COMES_TO := 2.0
const FREES_HIMSELF := 3.0
const TAG := "LANTERN BEARER"
const WORDS := "ONE CARRIES THE LANTERN - HIS LIGHT WAKES THE FRIGHTENED AND THE SLEEPING"
const LIGHT := Color(1.0, 0.82, 0.45)

## The bearer's instance id, 0 when this wave's has not come in.
var _id := 0
## Per marcher (instance id): {"mind": the state counted, "left": what it had left at the last step, "t": seconds in the light}.
var _counts := {}
var _nodes: Array[Node2D] = []


## The floor ring (under the people), or the lantern on its pole (over them).
class Glow extends Node2D:
	var rule: CubeBearer
	var lamp := false

	func _process(_delta: float) -> void:
		var on := rule.shown() != null
		if on or visible:
			visible = on
			queue_redraw()

	func _draw() -> void:
		var p := rule.shown()
		if p == null:
			return
		if not lamp:
			var ring := CubeArt._ring(p.ground_pos, CubeBearer.RADIUS, 48)
			draw_colored_polygon(ring.slice(0, -1), Color(CubeBearer.LIGHT, 0.13))
			draw_polyline(ring, Color(CubeBearer.LIGHT, 0.85), 2.0)
			return
		var foot := (p.foot_px() + Vector2(6.0, 0.0)).round()
		var top := foot + Vector2(0.0, -30.0)
		draw_line(foot, top, Color(0.20, 0.14, 0.10), 2.0)
		draw_circle(top, 9.0, Color(CubeBearer.LIGHT, 0.16))
		draw_circle(top, 5.0, Color(CubeBearer.LIGHT, 0.28))
		draw_rect(Rect2(top + Vector2(-3.0, -4.0), Vector2(6.0, 8.0)), Color(0.20, 0.14, 0.10))
		draw_rect(Rect2(top + Vector2(-2.0, -3.0), Vector2(4.0, 6.0)), CubeBearer.LIGHT)
		# Its pointed cap and the drop under it: a lantern, not a sign.
		draw_colored_polygon(PackedVector2Array([top + Vector2(-5.0, -4.0), top + Vector2(0.0, -9.0), top + Vector2(5.0, -4.0)]), Color(0.20, 0.14, 0.10))
		draw_rect(Rect2(top + Vector2(-1.0, 4.0), Vector2(2.0, 2.0)), Color(0.88, 0.69, 0.29))


func setup(d: CubeDirector) -> CubeRule:
	super(d)
	if d._art != null:
		for lamp: bool in [false, true]:
			var n := Glow.new()
			n.rule = self
			n.lamp = lamp
			n.visible = false
			n.z_index = 3 if lamp else CubeArt.FLAT_Z + 2
			d._art.add_child(n)
			_nodes.append(n)
	return self


func teardown() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			if n.is_inside_tree():
				n.queue_free()
			else:
				n.free()
	_nodes.clear()


## The bearer while he is alive and in the maze, else null.
func bearer() -> Person:
	var d := _d
	if d == null or _id == 0 or not is_instance_id_valid(_id):
		return null
	var p := instance_from_id(_id) as Person
	return p if d.marchers().has(p) else null


## The bearer whose light is to be shown: in the Fight only (a rite won or lost mid-wave stops the steps, not the wave).
func shown() -> Person:
	var d := _d
	return bearer() if d != null and d.phase == CubeDirector.Phase.FIGHT else null


## Whether `p` stands within the light.
func in_light(p: Person) -> bool:
	var b := bearer()
	return b != null and p.ground_pos.distance_to(b.ground_pos) <= RADIUS


func wants_step() -> bool:
	return shown() != null


func begin_wave() -> void:
	_id = 0
	_counts.clear()


func end_wave() -> void:
	begin_wave()


func on_spawn(p: Person, kind: StringName, _party: CubeParty) -> void:
	if kind == &"bearer":
		_id = p.get_instance_id()


## A sleeping soldier is left where he lies: the party's next order would wake him at once, and his sleep is the light's to shorten.
func order(p: Person, _party: CubeParty, _force: bool) -> bool:
	return p.is_asleep()


func step(dt: float) -> void:
	var b := bearer()
	var next := {}
	if b != null:
		for p in _d.marchers():
			var mind := p.mind
			var left := 0.0
			match mind:
				Person.Mind.PANIC: left = p._panic_left
				Person.Mind.ASLEEP: left = p._sleep_left
				Person.Mind.OBSERVE:
					if not p.lured():
						continue
					left = p._observe_left
				Person.Mind.FLEE: pass
				_: continue
			if p.ground_pos.distance_to(b.ground_pos) > RADIUS:
				continue
			var id := p.get_instance_id()
			var was: Dictionary = _counts.get(id, {})
			# More left than a step ago: the power has laid it on him again.
			var t := dt
			if not was.is_empty() and int(was.mind) == mind and left <= float(was.left) + 0.0001:
				t += float(was.t)
			if t >= (FREES_HIMSELF if p == b else COMES_TO) - 0.0001:
				p.come_to()
			else:
				next[id] = {"mind": mind, "left": left, "t": t}
	_counts = next


func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	var p := shown()
	if p != null:
		out.append(MapTag.person(p, LegendPanel.DANGER, TAG, true))
	return out


## Said at the first Begin whose wave brings him (the director has counted that wave already).
func wave_words() -> String:
	var d := _d
	if d == null or not d._wave(d.parties_sent - 1).any(func(g: Dictionary) -> bool: return bool(g.bearer)):
		return ""
	return WORDS
