class_name RivalWish
extends GoneWish
## "Strike, burn or rot the RIVAL MILL, or be rid of its MILLER" (The Rival Miller, WR-7): GoneWish's miller (a lay townsman tagged at the
## descent, gone when dead, out of the town or turned by the god) plus one of Aldermere's two mills, drawn at choose(). Granted the first
## frame either holds, and it stays granted; it fails only by its wisher. The mill is harmed as any building is (Wish.harmed(): down, below
## full hit points, burning, or blighted -- the runner latches the Blight that lands from the descent on). Neither is reserved from the
## director: no board director uses a mill, and the mill stands outside the walls.
## params: the miller's "label", "edge" (as GoneWish), and "mill_label", the mill's tag.

## The two mills' art tags (Structure.art_tag).
const MILLS := [&"windmill", &"watermill"]

var mill: Structure
var _blighted := {}
var _env: EnvironmentField
var _struck := false


func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	var pool: Array[Structure] = []
	for s: Structure in town._built:
		if is_instance_valid(s) and not s.destroyed and s.art_tag in MILLS:
			pool.append(s)
	if pool.is_empty() or not super(crowd, town, rng, taken):
		return false
	mill = pool[rng.randi_range(0, pool.size() - 1)]
	_env = crowd._env
	if _env != null and not _env.structure_blighted.is_connected(_on_blighted):
		_env.structure_blighted.connect(_on_blighted)
	return true


func _on_blighted(s: Structure) -> void:
	_blighted[s] = true


## The mill is harmed now, latched: a repaired or cooled mill does not take the wish back.
func mill_struck() -> bool:
	if not _struck and mill != null and Wish.harmed(null, _crowd, mill, _blighted):
		_struck = true
	return _struck


func _act(rules: Rules) -> Status:
	if not _gone and MissionDirector._alive(target) and Walls.outside(target.ground_pos):
		_gone = true  # out of the town (a beam set him down beyond the walls) is as gone as dead
	if mill_struck():
		return Status.DONE
	return super(rules)


## Mission Talk: the other miller while he is there.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	_talk_put_there(cast, &"miller", target)


func _target_tags() -> Array[MapTag]:
	var out := super()
	if not _struck and is_instance_valid(mill) and not mill.destroyed:
		out.append(MapTag.place(mill.center(), COLOR, String(def.params.get("mill_label", "")), mill.height, true))
	return out


func release() -> void:
	if is_instance_valid(_env) and _env.structure_blighted.is_connected(_on_blighted):
		_env.structure_blighted.disconnect(_on_blighted)
	_env = null


## One plain line for the results when the wish failed or was left unanswered (C15); "" once granted.
func why_not() -> String:
	if status == Objective.Status.DONE:
		return ""
	if status == Objective.Status.FAILED:
		return "The one who prayed died first"
	return "The rival mill still stands and the miller still works"
