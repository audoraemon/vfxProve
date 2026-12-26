class_name KeepAliveWish
extends MissionWish
## A keep wish on a group of the director's people (spec §7.2: Bloodless Rebellion, The Merciful God): every one stays alive through the
## ascent. The group is read at bind() by the method the def's param "group" names on the director ("collectors": Quarry entries, their
## `.target`; "hunters": people), and kept by
## INSTANCE ID: a man who has left the walls -- freed or standing outside -- counts alive; only a death noted by the field's kill
## signal (or a body found dead) fails it. With param "after_win" the wish is open until the main objective is won and held after;
## the group's dying fails it at any time.

var group: Array[Person] = []
var _ids: Array[int] = []
var _dead := false
var _won := false
var _rules: Rules
var _field: EnemyField


func bind(director: MissionDirector, _taken: Array = []) -> bool:
	var name := String(def.params.get("group", ""))
	if group.is_empty() and name == "soldiers":
		if _crowd != null:  # the crowd's living soldiers now; one who leaves the walls later still counts alive
			for p: Person in _crowd.soldiers:
				if is_instance_valid(p) and p.is_alive():
					group.append(p)
	elif group.is_empty() and director.has_method(name):
		for item: Variant in director.call(name):
			var p: Variant = item
			if item is AssassinateDirector.Quarry:
				p = (item as AssassinateDirector.Quarry).target  # a collector's person is his Quarry's target
			if p != null and is_instance_valid(p) and p is Person:
				group.append(p)
	if group.is_empty():
		return false
	_ids.clear()
	for p in group:
		_ids.append(p.get_instance_id())
	if _crowd != null and _crowd._field != null and not _crowd._field.enemy_killed.is_connected(_on_killed):
		_field = _crowd._field
		_field.enemy_killed.connect(_on_killed)
	return true


func _on_killed(e: DummyEnemy, _kind: StringName) -> void:
	if _ids.has(e.get_instance_id()):
		_dead = true
	elif String(def.params.get("group", "")) == "soldiers" and e is Person and (e as Person).soldier:
		_dead = true  # "no soldier dies": one added after bind (a Mask escort's warden, a Trial warden: Crowd.add_soldier()) counts too


func step(rules: Rules, _delta: float) -> void:
	_rules = rules
	_won = rules.main_done
	for id in _ids:
		var o := instance_from_id(id)
		if o != null and is_instance_valid(o) and not (o as Person).is_alive():
			_dead = true  # a body found dead whose kill signal was missed
	# A freed body (instance gone) is a man who left the town: alive.


func held() -> bool:
	# The win is read live: the god may ascend in the very frame it came, before this wish's next step.
	var won := _won or (is_instance_valid(_rules) and _rules.main_done)
	return not _ids.is_empty() and not _dead and (won or not bool(def.params.get("after_win", false)))


## Mission Talk: those of the group still living in the town (by id: a man who left is freed), as soldiers -- the collectors, while
## they are there, as collectors.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	var collectors := def != null and String(def.params.get("group", "")) == "collectors"
	for id in _ids:
		if collectors:
			_talk_put_there(cast, &"collector", instance_from_id(id))
		else:
			_talk_put(cast, &"soldier", instance_from_id(id))


func _talk_held() -> bool:
	return held()


## One plain line for a failed or unanswered wish (C15); params "why_dead" and "why_open" give its words.
func why_not() -> String:
	if _dead:
		return String(def.params.get("why_dead", "One of them died"))
	if status == Status.PENDING and not held():
		return String(def.params.get("why_open", "They were not all kept safe"))
	return ""


func _act(_rules: Rules) -> Status:
	return Status.FAILED if _dead else Status.PENDING


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if String(def.params.get("group", "")) == "soldiers":
		return out  # too many for one tag each: the wisher's WISH tag and the how-line carry it
	for id in _ids:
		var o := instance_from_id(id)
		if o != null and is_instance_valid(o) and (o as Person).is_alive() and not (o as Person).inside:
			out.append(MapTag.person(o, COLOR, String(def.params.get("label", "")), true))
	return out


func release() -> void:
	if is_instance_valid(_field) and _field.enemy_killed.is_connected(_on_killed):
		_field.enemy_killed.disconnect(_on_killed)
	_field = null
	super()
