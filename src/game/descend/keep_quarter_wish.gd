class_name KeepQuarterWish
extends MissionWish
## A keep wish on a quarter of the town (spec §8.1, W5 Peaceful Streets): in a ring of QUARTER_R round a centre no building is harmed
## (Wish.harmed()) and no lay townsman dies, through the ascent. The mission's own men -- watchmen, the keeper, soldiers, clergy -- do not
## count (NOT_LAY). The centre comes from bind(): params "at" (a Vector2, a test's) or the director's post_of(i) of a drawn post
## (the Warning's). params: "label" for the tag.

const QUARTER_R := 4.0
## Seconds between looks at the ring's buildings.
const LOOK := 0.25

var centre := Vector2.INF
var _harmed := false
var _look := 0.0
var _field: EnemyField


func bind(director: MissionDirector) -> bool:
	if def.params.has("at"):
		centre = def.params.at
	elif director.has_method("post_of") and director.stars_total() > 0:
		centre = director.call("post_of", rng.randi_range(0, director.stars_total() - 1))
	if centre == Vector2.INF:
		return false
	_listen_blight()
	if _crowd != null and _crowd._field != null and not _crowd._field.enemy_killed.is_connected(_on_killed):
		_field = _crowd._field
		_field.enemy_killed.connect(_on_killed)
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
