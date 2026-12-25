class_name KeepQuarterWish
extends MissionWish
## A keep wish on a quarter of the town (spec §8.1, W5 Peaceful Streets): in a ring of QUARTER_R round a centre no building is harmed
## (Wish.harmed()) and no lay townsman dies, through the ascent. The mission's own men -- watchmen, the keeper, soldiers, clergy -- do not
## count (NOT_LAY). The centre comes from bind(): params "at" (a Vector2, a test's) or a point of the director's wish_focus() drawn with the wish's rng
## (the Warning's posts, else the mission's focus). After bind() places() lists the ring's standing structures. params: "label" for the tag.

const QUARTER_R := 4.0
## Seconds between looks at the ring's buildings.
const LOOK := 0.25

var centre := Vector2.INF
var _harmed := false
var _look := 0.0
var _field: EnemyField
var _ring: Array[Structure] = []


func bind(director: MissionDirector, taken: Array = []) -> bool:
	if def.params.has("at"):
		centre = def.params.at
		_ring = _ring_at(centre)
	else:
		# The drawn point first, then each other in turn (as KeepPlaceWish does): a point whose ring holds a building the mission must destroy
		# (wants_down), one another wish took (`taken`) or one the director set aside is no quarter for a keep wish (SP-11, finding 1).
		var focus := director.wish_focus()
		var start := rng.randi_range(0, focus.size() - 1) if focus.size() > 1 else 0
		for k in focus.size():
			var at := focus[(start + k) % focus.size()]
			if not at.is_finite():
				continue
			var ring := _ring_at(at)
			if _ring_clean(ring, taken, director):
				centre = at
				_ring = ring
				break
	if centre == Vector2.INF:
		return false
	_listen_blight()
	if _crowd != null and _crowd._field != null and not _crowd._field.enemy_killed.is_connected(_on_killed):
		_field = _crowd._field
		_field.enemy_killed.connect(_on_killed)
	return true


## The standing structures within QUARTER_R of `at`.
func _ring_at(at: Vector2) -> Array[Structure]:
	var out: Array[Structure] = []
	for s: Structure in (_town._built if _town != null else []):
		if is_instance_valid(s) and not s.destroyed and s.center().distance_to(at) <= QUARTER_R:
			out.append(s)
	return out


## No structure of `ring` is one the mission must bring down, another wish's (`taken`) or a place the director set aside.
func _ring_clean(ring: Array[Structure], taken: Array, director: MissionDirector) -> bool:
	for s in ring:
		if taken.has(s) or director.reserved_places.has(s) or director.wants_down(s):
			return false
	return true


## A lay townsman: a citizen of no role in NOT_LAY (ruling 7: Wish.lay()'s test without the faith clause), not a soldier.
static func lay_townsman(p: Person) -> bool:
	return p != null and p.profile != null and not p.soldier and not p.profile.role in Wish.NOT_LAY


func _on_killed(e: DummyEnemy, _kind: StringName) -> void:
	var p := e as Person
	if centre != Vector2.INF and lay_townsman(p) and p.ground_pos.distance_to(centre) <= QUARTER_R:
		_harmed = true


func step(_rules: Rules, delta: float) -> void:
	if _harmed or centre == Vector2.INF or _town == null:
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = LOOK
	for s: Structure in _town._built:
		if is_instance_valid(s) and s.center().distance_to(centre) <= QUARTER_R and Wish.harmed(null, _crowd, s, _blighted):
			_harmed = true
			return


## One plain reason line for a wish that failed or was left unanswered (Wish Rework C15).
func why_not() -> String:
	if status == Status.DONE:
		return ""
	return "A house or a townsman in the quiet streets was harmed" if _harmed else "The quiet streets were not kept in peace to the end"


## Mission Talk: the quarter's centre is what a danger near is feared for.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	if centre != Vector2.INF:
		cast.places.append(centre)


func _talk_held() -> bool:
	return held()


## The ring's standing structures at bind (a Ruin wish heard later avoids them).
func places() -> Array[Structure]:
	var out := super()
	for s in _ring:
		if is_instance_valid(s) and not s.destroyed:
			out.append(s)
	return out


func held() -> bool:
	return centre != Vector2.INF and not _harmed


func _act(_rules: Rules) -> Status:
	return Status.FAILED if _harmed else Status.PENDING


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if centre != Vector2.INF:
		out.append(MapTag.place(centre, COLOR, String(def.params.get("label", "QUIET STREETS")), 0.0, true))
	return out


func release() -> void:
	if is_instance_valid(_field) and _field.enemy_killed.is_connected(_on_killed):
		_field.enemy_killed.disconnect(_on_killed)
	_field = null
	super()
