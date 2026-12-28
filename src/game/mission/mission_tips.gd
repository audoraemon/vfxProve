class_name MissionTips
extends RefCounted
## The tutorial's first-time events of a night (Task 7, spec 5.2, 6): a poller that exists only while tips are on, on a god's night that is not the
## Crusade War. step() watches the night's state once a frame and names each event on its edge, once a night; Mission passes them to Tips.event().
## It allocates nothing when nothing changed: the cheap reads run every call, the HUD's layout reads (tags, the wishes plate) every SLOW_EVERY-th.

const SLOW_EVERY := 8

var _m: Mission
var _fired := {}  ## event -> true, once raised this night
var _out := PackedStringArray()
var _first := true
var _calls := 0
var _cast := false
var _why_seen := 0
var _alert_up := false


func setup(m: Mission) -> MissionTips:
	_m = m
	if is_instance_valid(m._rules):
		m._rules.cast_made.connect(_on_cast)
	_why_seen = m._hud.why_count if is_instance_valid(m._hud) else 0
	return self


func _on_cast(_slot: int, _key: String, _at: Vector2) -> void:
	_cast = true


## The events that became true this frame (also passed to Tips.event()). Empty, and nothing built, when none did.
func step() -> PackedStringArray:
	_out.clear()
	if not is_instance_valid(_m) or not _m.started():
		return _out
	if _first:
		_first = false
		if _m._town != null and is_instance_valid(_m._town) and _m._town.look == Town.Look.DAY:
			_raise(&"first_day")
		if is_instance_valid(_m._crowd) and _m._crowd.mist != null:
			_raise(&"first_dawn")
		if _m._def != null and _m._def.tier >= 2:
			_raise(&"first_tier2_night")
		if GodNight.is_hunt(_m.mission_id):
			_raise(&"first_hunt")
	if _cast:
		_cast = false
		_raise(&"first_cast")
	var hud := _m._hud
	var rules := _m._rules
	if is_instance_valid(hud) and hud.why_count > _why_seen:
		_why_seen = hud.why_count
		_raise(&"first_why_not")
	if not _fired.has(&"first_gaze") and Hud.gaze_of(rules) > 0.0:
		_raise(&"first_gaze")
	var crowd := _m._crowd
	if is_instance_valid(crowd):
		if not _fired.has(&"first_suspicion") and crowd.suspicion != null and crowd.suspicion.value > 0.0:
			_raise(&"first_suspicion")
		if not _fired.has(&"keeper_sent") and crowd.bell != null and _sent(crowd.bell):
			_raise(&"keeper_sent")
	if not _fired.has(&"first_traits") and is_instance_valid(hud) and hud.traits_plate_up():
		_raise(&"first_traits")
	if not _fired.has(&"ascend_shown") and is_instance_valid(hud) and hud.ascend_shown():
		_raise(&"ascend_shown")
	if not _fired.has(&"cube_plan") and _m._director is CubeDirector and (_m._director as CubeDirector).phase == CubeDirector.Phase.PLAN:
		_raise(&"cube_plan")  # only while the rite is in its Plan phase: cu_gate points at a gate spot that exists only then
	if not _fired.has(&"threat_cleared") and is_instance_valid(_m._alert):
		var up: bool = _m._alert.card_shown()
		if _alert_up and not up:
			_raise(&"threat_cleared")
		_alert_up = up
	_calls += 1
	if (_calls - 1) % SLOW_EVERY == 0:
		_slow(hud)
	return _out


## The reads that lay the HUD out: the tags, the wishes plate, the wish rows.
func _slow(hud: Hud) -> void:
	if not is_instance_valid(hud):
		return
	if not _fired.has(&"first_tag") and hud.nearest_tag_rect().has_area():
		_raise(&"first_tag")
	if not _fired.has(&"first_wish") and hud.wishes_rect().has_area():
		_raise(&"first_wish")
	if not _fired.has(&"wish_failed") and is_instance_valid(_m._rules) and _m._rules.descent != null:
		for w: Wish in _m._rules.descent.wishes:
			if w.status == Objective.Status.FAILED:
				_raise(&"wish_failed")
				break


static func _sent(bell: BellNetwork) -> bool:
	return bell.state == BellNetwork.State.CALLED or bell.state == BellNetwork.State.CLIMBING \
		or bell.state == BellNetwork.State.WAITING or bell.state == BellNetwork.State.RUNG


func _raise(name: StringName) -> void:
	if _fired.has(name):
		return
	_fired[name] = true
	_out.append(String(name))
	Tips.event(name)
