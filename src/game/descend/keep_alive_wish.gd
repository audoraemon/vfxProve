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
var _field: EnemyField


func bind(director: MissionDirector) -> bool:
	var name := String(def.params.get("group", ""))
	if group.is_empty() and director.has_method(name):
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


func step(rules: Rules, _delta: float) -> void:
	_won = rules.main_done
	for id in _ids:
		var o := instance_from_id(id)
		if o != null and is_instance_valid(o) and not (o as Person).is_alive():
			_dead = true  # a body found dead whose kill signal was missed
	# A freed body (instance gone) is a man who left the town: alive.


func held() -> bool:
	return not _ids.is_empty() and not _dead and (_won or not bool(def.params.get("after_win", false)))


func _act(_rules: Rules) -> Status:
	return Status.FAILED if _dead else Status.PENDING


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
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


## One plain reason line for a failed wish (Wish Rework C15); "" while it holds.
func why_not() -> String:
	return "A soldier hunting him died" if status == Status.FAILED else ""
