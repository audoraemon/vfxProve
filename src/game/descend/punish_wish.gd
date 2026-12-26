class_name PunishWish
extends Wish
## "Strike down the cruel tax collector", "Kill the informer, unseen" (v0.11 M1, spec §5.3, Punish): kill the marked citizen.
## params: "label", its tag's; "unseen", the kill must leave no living witness -- judged as The Warning judges
## (Crowd.nearest_witness(), once a Silent Doom's victims have all fallen) -- and a seen kill fails it. A target who leaves
## the town alive is beyond the god's reach: failed.
## v0.11 M4: "soldier" -- the target is a living soldier of no corps out of doors, not taken (soldiers()), at random; "edge" -- its tag
## pointed at from the screen's edge.
## Trait Wishes (Curfew), param "patrol": the soldier is the night's curfew captain (CurfewTrait.captain), put on a street beat; the wish
## is not heard in a town with no street beat.
## Trait Wishes (Religious Night), param "preacher": the target is one of the trait's living preachers (the trait keeps running
## with the others when he falls).
## v0.11 M6: "clergy" -- the target is a living cleric out of doors, not taken (clergy()), at random: "Strike down the zealot,
## unseen". Its default, false, keeps the tax collector, the informer and the sergeant exact.

var target: Person
## Where the target fell, waiting to be judged; its death once judged, and whether anyone saw it.
var _fell_at := Vector2.INF
var _dead := false
var _seen := false


func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	if bool(def.params.get("preacher", false)):
		# Trait Wishes (Religious Night): the false preacher is one of the trait's living preachers, and a lay wisher.
		var tr := from_trait as ReligiousNightTrait
		if tr == null or not tr.heard():
			return false
		var men: Array[Person] = []
		for p in tr.people():
			if not taken.has(p):
				men.append(p)
		if men.is_empty() or not super(crowd, town, rng, taken):
			return false
		target = men[rng.randi_range(0, men.size() - 1)]
		taken.append(target)
		crowd._field.enemy_killed.connect(_on_killed)
		return true
	if bool(def.params.get("clergy", false)):
		# v0.11 M6: a cleric and a lay wisher, both checked before either is taken.
		var priests := clergy(crowd, taken)
		if priests.is_empty() or Wish.lay(crowd, taken).is_empty() or not super(crowd, town, rng, taken):
			return false
		target = priests[rng.randi_range(0, priests.size() - 1)]
		taken.append(target)
		crowd._field.enemy_killed.connect(_on_killed)
		return true
	if bool(def.params.get("soldier", false)):
		# v0.11 M4: a soldier and a lay wisher, both checked before either is taken.
		var patrol := bool(def.params.get("patrol", false))
		if patrol and (not from_trait is CurfewTrait or City.current().street_beats().is_empty()):
			return false
		var pool := soldiers(crowd, taken)
		if patrol:
			# A captain is one of the yard's men or a street beat's own: no wall or Citadel guard is moved off his post.
			pool.assign(pool.filter(func(p: Person) -> bool: return p.on_beat() or (p.post_group == CurfewTrait.YARD_GROUP and p.beat_index < 0)))
		if pool.is_empty() or Wish.lay(crowd, taken).is_empty() or not super(crowd, town, rng, taken):
			return false
		target = pool[rng.randi_range(0, pool.size() - 1)]
		if patrol:
			(from_trait as CurfewTrait).captain = target
		taken.append(target)
		crowd._field.enemy_killed.connect(_on_killed)
		return true
	# Two people or none: checked before either is taken, so a failed choose leaves nobody in `taken`.
	if Wish.lay(crowd, taken).size() < 2 or not super(crowd, town, rng, taken):
		return false
	target = Wish.pick_lay(crowd, rng, taken)
	crowd._field.enemy_killed.connect(_on_killed)
	return true


## The soldiers a sergeant may be (v0.11 M4, mission spec §5): living, out of doors, of no corps, none of `taken` -- the pool
## MissionDirector._free_soldiers() draws from -- in the crowd's order. Each read as a Variant and through MissionDirector._alive()
## before any member (the final review): a body freed after its death fade aborts a typed loop.
static func soldiers(crowd: Crowd, taken: Array) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in crowd.soldiers:
		if not MissionDirector._alive(v):
			continue
		var p := v as Person
		if not p.inside and p.corps == Person.Corps.NONE and not taken.has(p) and not Wish.kept_out(crowd, p):
			out.append(p)
	return out


## The clerics a zealot may be (v0.11 M6, mission spec §5): living, out of doors, of the clergy, none of `taken`, in the crowd's order. Each
## read as a Variant and through MissionDirector._alive() before any member.
static func clergy(crowd: Crowd, taken: Array) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in crowd.citizens:
		if not MissionDirector._alive(v):
			continue
		var p := v as Person
		if not p.inside and p.profile != null and CitizenProfile.is_clergy(p.profile.role) and not taken.has(p):
			out.append(p)
	return out


func people() -> Array[Person]:
	var out := super()
	if target != null:
		out.append(target)
	return out


## Mission Talk: the marked one. The zealot by his own role while he is there, the sergeant by his while he is out of doors (a soldier's
## post may lie outside the walls); else by the tax collector's.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	if def != null and def.id == "sergeant":
		if MissionDirector._alive(target) and not target.inside:
			cast.put(&"sergeant", target)
	elif def != null and def.id == "zealot":
		_talk_put_there(cast, &"zealot", target)
	else:
		_talk_put(cast, &"collector", target)


func _on_killed(e: DummyEnemy, _kind: StringName) -> void:
	if e == target and not _dead and _fell_at == Vector2.INF:
		_fell_at = e.ground_pos


## Judges the death once the crowd has judged its own doomed, so a cast's victims never witness each other.
func step(_rules: Rules, _delta: float) -> void:
	if _fell_at == Vector2.INF or not _crowd._doomed.is_empty():
		return
	_dead = true
	_seen = bool(def.params.get("unseen", false)) and _crowd.nearest_witness(_fell_at) != null
	_fell_at = Vector2.INF


func _act(_rules: Rules) -> Status:
	if _dead:
		return Status.FAILED if _seen else Status.DONE
	if _fell_at == Vector2.INF and not is_instance_valid(target):
		return Status.FAILED
	return Status.PENDING


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if MissionDirector._alive(target) and not target.inside:
		out.append(MapTag.person(target, COLOR, String(def.params.get("label", "")), bool(def.params.get("edge", false))))
	return out


func release() -> void:
	if is_instance_valid(_crowd) and _crowd._field != null and _crowd._field.enemy_killed.is_connected(_on_killed):
		_crowd._field.enemy_killed.disconnect(_on_killed)
