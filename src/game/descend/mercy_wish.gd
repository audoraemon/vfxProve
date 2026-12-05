class_name MercyWish
extends Wish
## "Get my brother out of the town" (v0.11 M1, spec §5.3, Mercy; Wish Rework spec §4: the outcome, by any route): he is out when he
## escapes -- led to a gate by a whisper, scared into running for one, or set down outside the walls -- and him dying first fails it. A way out is one of the town's gates (exits()): the map's own exits lie past the river
## and the fields, beyond any whisper's reach.
## v0.11 M5 (mission spec §6): "count" -- how many of the wisher's household are to be led out (1, the default: Lead my brother out, as
## before); more (Lead my family out) are chosen as Show yourself to my family chooses (FamilyWish._household()), each tagged FAMILY and
## pointed at from the edge, granted when the last escapes and failed when one dies first. An escaped body is freed at once, so escapes
## are kept by instance id. Any way out counts (the final review): the wish listens to the crowd's escapes, so one of them -- or the
## brother -- who leaves the town alive on his own is out, never read as dead.

## How near a gate a whispered brother must come.
const EXIT_REACH := 1.5
## The household's tag (v0.11 M5).
const FAMILY_LABEL := "FAMILY"
## How long one must stand outside the walls to be out of the town (Wish Rework spec §4), and how often a frightened one is re-aimed.
const OUT_HOLD := 1.0
const RETARGET := 0.5

## The brother to be led out.
var target: Person
var _out := false
## With "count" above 1 (v0.11 M5): the household to be led out (untyped: one may be freed), each one's instance id, and the ids of those
## who escaped.
var family := []
var _ids: Array[int] = []
var _escaped: Array[int] = []
## Per member index: seconds spent outside the walls, and seconds to the next re-aim of a frightened one.
var _held := {}
var _aim_in := {}


## The ways out: the active city's gates out of its walls (CityDef.gate_exits(); Aldermere: the Main Gate, the Side
## Gate and the postern).
static func exits() -> Array[Vector2]:
	return City.current().gate_exits()


## How many are to be led out (v0.11 M5): "count", 1 by default.
func count() -> int:
	return int(def.params.get("count", 1)) if def != null else 1


func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	if count() > 1:
		return _choose_family(crowd, rng, taken)
	# Two people or none: checked before either is taken, so a failed choose leaves nobody in `taken`.
	if Wish.lay(crowd, taken).size() < 2 or not super(crowd, town, rng, taken):
		return false
	target = Wish.pick_lay(crowd, rng, taken)
	if target == null:
		return false
	_ids.append(target.get_instance_id())
	_listen()
	return true


## The wisher and count() of his household (v0.11 M5): as Show yourself to my family chooses, from a random start; false when no household
## is big enough.
func _choose_family(crowd: Crowd, rng: RandomNumberGenerator, taken: Array) -> bool:
	_crowd = crowd
	var pool := Wish.lay(crowd, taken)
	if pool.is_empty():
		return false
	var start := rng.randi_range(0, pool.size() - 1)
	for k in pool.size():
		var w := pool[(start + k) % pool.size()]
		var near := FamilyWish._household(w, pool)
		if near.size() >= count():
			wisher = w
			for p in near.slice(0, count()):
				family.append(p)
				_ids.append(p.get_instance_id())
			taken.append(wisher)
			taken.append_array(family)
			_listen()
			return true
	return false


## Hears the crowd's escapes (v0.11 M5, the final review): whoever of the wish's own leaves the town alive -- whispered to a gate, or
## walking out of his own accord -- is out, though his body is freed at once.
func _listen() -> void:
	if not _crowd.escaped.is_connected(_on_escaped):
		_crowd.escaped.connect(_on_escaped)


## One of the crowd got away (v0.11 M5, the final review): the brother, or a member of the family not yet counted, is recorded as out
## by his instance id while he is still whole.
func _on_escaped(p: Person) -> void:
	if is_instance_valid(target) and p == target:
		_out = true
	var id := p.get_instance_id()
	if _ids.has(id) and not _escaped.has(id):
		_escaped.append(id)


## Lets go of the crowd's escapes (v0.11 M5, the final review).
func release() -> void:
	if is_instance_valid(_crowd) and _crowd.escaped.is_connected(_on_escaped):
		_crowd.escaped.disconnect(_on_escaped)


func people() -> Array[Person]:
	var out := super()
	if target != null:
		out.append(target)
	for v: Variant in family:
		if is_instance_valid(v):
			out.append(v as Person)
	return out


## `p` stands within EXIT_REACH of a way out (v0.11 M5, the old step's test).
static func _at_exit(p: Person) -> bool:
	for e in exits():
		if p.ground_pos.distance_to(e) <= EXIT_REACH:
			return true
	return false


## Out of the town by any road (Wish Rework spec §4): each one whispered or frightened at a gate escapes (Crowd.escape(), as a boat's
## passenger does; it counts as an escape); one who stands outside the walls (Walls.outside()) for OUT_HOLD seconds -- set down there, say
## -- escapes too; and one frightened is aimed at the nearest way out every RETARGET seconds, so he takes the fright as his chance.
func step(_rules: Rules, delta: float) -> void:
	var members := _members()
	for k in members.size():
		var v: Variant = members[k]
		if _escaped.has(_ids[k]) or not MissionDirector._alive(v):
			continue
		var p := v as Person
		if p.inside:
			_held[k] = 0.0
			continue
		var scared := frightened(p)
		if (scared or p.mind == Person.Mind.WHISPERED) and _at_exit(p):
			_let_out(k, p)
			continue
		if Walls.outside(p.ground_pos):
			_held[k] = float(_held.get(k, 0.0)) + delta
			if float(_held[k]) >= OUT_HOLD:
				_let_out(k, p)
				continue
		else:
			_held[k] = 0.0
		if scared:
			_aim_in[k] = float(_aim_in.get(k, 0.0)) - delta
			if float(_aim_in[k]) <= 0.0:
				_aim_in[k] = RETARGET
				p.set_goal(_nearest_exit(p.ground_pos))


## Whether `p` is frightened (Wish Rework spec §4): in one of the minds a fright makes -- PANIC, SHELTER (FestivalDirector.BROKE_MINDS) -- or
## FLEE.
static func frightened(p: Person) -> bool:
	return p.mind in FestivalDirector.BROKE_MINDS or p.mind == Person.Mind.FLEE


## The way out nearest `at`.
static func _nearest_exit(at: Vector2) -> Vector2:
	var best := Vector2.INF
	for e in exits():
		if best == Vector2.INF or at.distance_squared_to(e) < at.distance_squared_to(best):
			best = e
	return best


## The wish's people in the order of `_ids`: the brother, or the household.
func _members() -> Array:
	return family if count() > 1 else [target]


## Member `k` escapes now.
func _let_out(k: int, p: Person) -> void:
	_escaped.append(_ids[k])
	if count() == 1:
		_out = true
	_crowd._field.remove(p)
	_crowd.escape(p)


func _act(_rules: Rules) -> Status:
	if count() > 1:
		if _escaped.size() >= family.size():
			return Status.DONE
		for k in family.size():
			if not _escaped.has(_ids[k]) and not MissionDirector._alive(family[k]):
				return Status.FAILED
		return Status.PENDING
	if _out:
		return Status.DONE
	return Status.PENDING if MissionDirector._alive(target) else Status.FAILED


## "Lead my family out (+15) 1 / 3" (v0.11 M5); the brother's as before.
func hud_text(rules: Rules) -> String:
	if count() > 1:
		return "%s%s (+%d) %d / %d" % [def.text, trait_tag(), reward, _escaped.size(), family.size()]
	return super(rules)


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if count() > 1:
		for k in family.size():
			var v: Variant = family[k]
			if not _escaped.has(_ids[k]) and MissionDirector._alive(v) and not (v as Person).inside:
				out.append(MapTag.person((v as Person), COLOR, FAMILY_LABEL, true))
		return out
	if not _out and MissionDirector._alive(target) and not target.inside:
		out.append(MapTag.person(target, COLOR, "BROTHER"))
	return out
