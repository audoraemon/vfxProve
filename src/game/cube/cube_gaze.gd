class_name CubeGaze
extends CubeRule
## Halcyon's Gaze (Cube higher Awakens §3.3, The Ancient Tree): a marcher's death that another marcher sees fills it by SEEN; full, Halcyon
## looks into the Cube and the tree stops growing for LOOK seconds, then it is empty again. It keeps its value between waves and never loses
## the rite: it is the Cube's own small meter, not the town's GazeMeter. Deaths are noted where they fell and judged at the next step(), so a
## cast's victims do not witness each other. No random number.

const FULL := 100.0
const SEEN := 8.0
## How far a marcher sees a death, with a clear line.
const SIGHT := 6.0
const LOOK := 12.0
const WHY := "HALCYON LOOKS INTO THE CUBE"
const ROW := "Halcyon looks away"
const LINE := "HALCYON'S GAZE %d%%"
const WARNING := "HALCYON WATCHES - DEATHS HIS MEN SEE FILL HIS GAZE"
const BANNER := "HALCYON LOOKS INTO THE CUBE - THE TREE STOPS FOR %d SECONDS"
const CUE_DB := 0.0
## From this much the player's step is to kill unseen.
const WARY := 50.0

var value := 0.0
var _look := 0.0
## The instance ids of the wave's men (a group wiped out at one blow drops out of CubeDirector.parties()).
var _roster := {}
## Where marchers fell since the last step (ground points).
var _fallen: Array[Vector2] = []
var _field: EnemyField
var _column: Column


func setup(d: CubeDirector) -> CubeRule:
	super(d)
	if d.crowd != null and is_instance_valid(d.crowd._field):
		_field = d.crowd._field
		_field.enemy_killed.connect(_on_killed)
	return self


## Seconds left of his look, 0 when he does not look.
func looking() -> float:
	return _look


## Whether he looks into a rite still being fought: a look the dawn or a hopeless rite cut short shows nothing (the night steps no rule after it).
func shining() -> bool:
	var d := _d
	return _look > 0.0 and d != null and d.phase != CubeDirector.Phase.WON and d.phase != CubeDirector.Phase.LOST


func wants_step() -> bool:
	var d := _d
	return d != null and d.phase == CubeDirector.Phase.FIGHT and value >= WARY


func begin_wave() -> void:
	_roster.clear()
	_fallen.clear()


func on_spawn(p: Person, _kind: StringName, _party: CubeParty) -> void:
	_roster[p.get_instance_id()] = true


func step(dt: float) -> void:
	var fallen := _fallen.duplicate()
	_fallen.clear()
	if _look > 0.0:
		_look -= dt
		if _look <= 0.0001:
			_look = 0.0
			value = 0.0
		return
	var d := _d
	if d == null or fallen.is_empty():
		return
	var men := d.marchers()
	for at: Vector2 in fallen:
		if men.any(func(w: Person) -> bool: return _sees(d, w, at)):
			value = minf(value + SEEN, FULL)
	if value >= FULL:
		_open(d)


func end_wave() -> void:
	_fallen.clear()


func stops_growth() -> String:
	return WHY if _look > 0.0 else ""


func hud_lines() -> PackedStringArray:
	return PackedStringArray([LINE % int(value)])


func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if shining():
		out.append({"in": _look, "label": ROW})
	return out


func wave_words() -> String:
	return WARNING


func teardown() -> void:
	if is_instance_valid(_field) and _field.enemy_killed.is_connected(_on_killed):
		_field.enemy_killed.disconnect(_on_killed)
	_field = null
	_fallen.clear()
	if is_instance_valid(_column):
		_column.queue_free()
	_column = null


## Judged as he falls: whether it is a marcher's death that could be seen at all (not taken by the Veil or a door of stars, not cloaked).
func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	var p := e as Person
	if p == null or not _roster.has(p.get_instance_id()) or p.home_sick:
		return
	if kind == &"gone" or Crowd.SILENT_KINDS.has(kind) or p.hidden_from_watch():
		return
	_fallen.append(p.ground_pos)


## Whether marcher `w` (alive and in the maze) sees a death at `at`: awake, his wits and eyes about him, near enough, nothing in the way, and
## neither of them in an Unseen Hour.
func _sees(d: CubeDirector, w: Person, at: Vector2) -> bool:
	if w.mind == Person.Mind.ASLEEP or w.inside or w.veil_blind() or LawMark.unseen_by_all(w):
		return false
	if w.ground_pos.distance_to(at) > SIGHT or d.crowd.is_veiled(at) or d.crowd.is_veiled(w.ground_pos):
		return false
	return d._grid == null or d._grid.clear_line(w.ground_pos, at)


func _open(d: CubeDirector) -> void:
	_look = LOOK
	if d.rules != null:
		d.rules.banner.emit(BANNER % int(LOOK))
	if is_instance_valid(d._snd):
		d._snd.cue(&"lantern_flare", d.maze.tree_at(), CUE_DB)
	if is_instance_valid(d._art) and not is_instance_valid(_column):
		_column = Column.new()
		_column.gaze = weakref(self)
		_column.position = Iso.ground_to_screen(d.maze.tree_at())
		d._art.add_child(_column)


## His light falling on the tree (look only): a column from high above down to the roots, while he looks.
class Column extends Node2D:
	const HIGH := 420.0
	const TOP_HALF := 18.0
	const FOOT_HALF := 46.0
	const LIGHT := Color(1.0, 0.86, 0.48)
	const FADE := 0.5

	var gaze: WeakRef
	var _shown := 0.0

	func _init() -> void:
		name = "HalcyonGaze"
		z_index = 4
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add

	## How bright it is to be: full while he looks, else dark.
	func target() -> float:
		var g := gaze.get_ref() as CubeGaze if gaze != null else null
		return 1.0 if g != null and g.shining() else 0.0

	func _process(delta: float) -> void:
		var next := move_toward(_shown, target(), delta / FADE)
		if next != _shown:
			_shown = next
			queue_redraw()

	func _draw() -> void:
		if _shown <= 0.0:
			return
		for k in [1.0, 0.55, 0.25]:
			var top := Color(LIGHT, 0.0)
			var foot := Color(LIGHT, 0.16 * _shown)
			draw_polygon(PackedVector2Array([Vector2(-TOP_HALF * k, -HIGH), Vector2(TOP_HALF * k, -HIGH), Vector2(FOOT_HALF * k, 0.0), Vector2(-FOOT_HALF * k, 0.0)]),
				PackedColorArray([top, top, foot, foot]))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, FOOT_HALF, Color(LIGHT, 0.2 * _shown))
		draw_set_transform(Vector2.ZERO)
