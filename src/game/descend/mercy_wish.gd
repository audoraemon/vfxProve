class_name MercyWish
extends MissionWish
## "Get my brother out of the town" (v0.11 M1, spec §5.3, Mercy; Wish Rework spec §4: the outcome, by any route): he is out when he
## escapes -- led to a gate by a whisper, scared into running for one, or set down outside the walls -- and him dying first fails it. A way out is one of the town's gates (exits()): the map's own exits lie past the river
## and the fields, beyond any whisper's reach.
## v0.11 M5 (mission spec §6): "count" -- how many of the wisher's household are to be led out (1, the default: Lead my brother out, as
## before); more (Lead my family out) are chosen as Show yourself to my family chooses (FamilyWish._household()), each tagged FAMILY and
## pointed at from the edge, granted when the last escapes and failed when one dies first. An escaped body is freed at once, so escapes
## are kept by instance id. Any way out counts (the final review): the wish listens to the crowd's escapes, so one of them -- or the
## brother -- who leaves the town alive on his own is out, never read as dead.
## Wish Rework WR-8 (spec §8.4, L1 No One Left Behind): param "mode" "follow" -- the target is the acolyte's FRIEND, a townsman of any faith set down
## beside his drawn hiding place at bind(). He follows the acolyte (aimed FOLLOW_GAP behind him every RETARGET seconds, standing where the acolyte
## hides); when the acolyte leaves, a friend within FOLLOW_OUT leaves with him, else he walks on to that way out. The wish fails when the friend dies
## or the acolyte is lost (dead or taken back) before he is out. The soldiers never seize the friend: only a charge is seized.

## How near a gate a whispered brother must come.
const EXIT_REACH := 1.5
## The household's tag (v0.11 M5).
const FAMILY_LABEL := "FAMILY"
## How long one must stand outside the walls to be out of the town (Wish Rework spec §4), and how often a frightened one is re-aimed.
const OUT_HOLD := 1.0
const RETARGET := 0.5
## `follow` mode: how far behind the acolyte the friend is aimed, how near him he stands without a re-aim, how near the acolyte he must be when
## the acolyte leaves to leave with him, how far from the drawn hiding place he is set down, and how far a way out may be missed by the walker.
const FOLLOW_GAP := 1.0
const FOLLOW_SLACK := 0.6
const FOLLOW_OUT := 3.0
const FRIEND_SET := 1.0
const FRIEND_NEAR := 1.5
## The friend is not re-aimed to a spot that has moved less than this from his last aim.
const FOLLOW_MOVE := 0.5

## The brother to be led out (in `follow` mode: the friend).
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
## `follow` mode: the director, the acolyte's instance id, whether he has left (and where he stood as he did), whether the friend leaves with
## him, and the seconds to the friend's next re-aim.
var _director: MissionDirector
var _acolyte_id := 0
var _acolyte_out := false
var _exit_at := Vector2.INF
var _with_him := false
var _follow_in := 0.0


## The ways out: the active city's gates out of its walls (CityDef.gate_exits(); Aldermere: the Main Gate, the Side
## Gate and the postern).
static func exits() -> Array[Vector2]:
	return City.current().gate_exits()


## How many are to be led out (v0.11 M5): "count", 1 by default.
func count() -> int:
	return int(def.params.get("count", 1)) if def != null else 1


func choose(crowd: Crowd, town: Town, p_rng: RandomNumberGenerator, taken: Array) -> bool:
	if count() > 1:
		return _choose_family(crowd, p_rng, taken)
	# Two people or none: checked before either is taken, so a failed choose leaves nobody in `taken`.
	if Wish.lay(crowd, taken).size() < 2 or not super(crowd, town, p_rng, taken):
		return false
	if follow():
		target = _pick_friend(crowd, p_rng, taken)
	else:
		target = Wish.pick_lay(crowd, p_rng, taken)
	if target == null:
		return false
	_ids.append(target.get_instance_id())
	_listen()
	return true


## `follow` mode (WR-8): the friend follows the charge of the night's director and leaves with him.
func follow() -> bool:
	return def != null and String(def.params.get("mode", "")) == "follow"


## A townsman of any faith, out of doors and not yet taken, for the friend (spec §11.7: Wish.lay()'s test without the faith clause).
static func lay_any(crowd: Crowd, taken: Array) -> Array[Person]:
	var out: Array[Person] = []
	for p in crowd.citizens:
		if MissionDirector._alive(p) and not Wish.kept_out(crowd, p) and not p.inside and p.profile != null \
				and not p.profile.role in Wish.NOT_LAY and not taken.has(p):
			out.append(p)
	return out


## The friend: one of lay_any() at random, added to `taken`; null for none.
func _pick_friend(crowd: Crowd, p_rng: RandomNumberGenerator, taken: Array) -> Person:
	var pool := lay_any(crowd, taken)
	if pool.is_empty():
		return null
	var p := pool[p_rng.randi_range(0, pool.size() - 1)]
	taken.append(p)
	return p


## `follow` mode: the friend is set down within FRIEND_NEAR of the director's drawn hiding place, beside the acolyte, before the first frame. It
## moves only the friend, who is the wish's own person: nothing of the director's. False when the director has no acolyte to follow.
func bind(director: MissionDirector, _taken: Array = []) -> bool:
	if not follow():
		return true
	if target == null or not director.has_method("acolyte") or not director.has_method("hide_spot"):
		return false
	var at: Vector2 = director.call("hide_spot")
	var man := director.call("acolyte") as Person
	if at == Vector2.INF or not MissionDirector._alive(man):
		return false
	var spot := director._walkable(at + Vector2.from_angle(rng.randf() * TAU) * FRIEND_SET)
	if spot.distance_to(at) > FRIEND_NEAR:
		spot = director._walkable(at)
	director._set_down(target, spot)
	_director = director
	_acolyte_id = man.get_instance_id()
	return true


## The wisher and count() of his household (v0.11 M5): as Show yourself to my family chooses, from a random start; false when no household
## is big enough.
func _choose_family(crowd: Crowd, p_rng: RandomNumberGenerator, taken: Array) -> bool:
	_crowd = crowd
	var pool := Wish.lay(crowd, taken)
	if pool.is_empty():
		return false
	var start := p_rng.randi_range(0, pool.size() - 1)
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
	if follow() and id == _acolyte_id and not _acolyte_out:
		# The acolyte has left (WR-8): a friend within FOLLOW_OUT of him leaves with him (step() lets him out: this is the crowd's own signal,
		# and the crowd may be walking its list of citizens), the rest walk on to the way out he took.
		_acolyte_out = true
		_exit_at = p.ground_pos
		_with_him = MissionDirector._alive(target) and target.ground_pos.distance_to(p.ground_pos) <= FOLLOW_OUT


## Lets go of the crowd's escapes (v0.11 M5, the final review).
func release() -> void:
	if is_instance_valid(_crowd) and _crowd.escaped.is_connected(_on_escaped):
		_crowd.escaped.disconnect(_on_escaped)
	super()


func people() -> Array[Person]:
	var out := super()
	if target != null:
		out.append(target)
	for v: Variant in family:
		if is_instance_valid(v):
			out.append(v as Person)
	return out


## Mission Talk: the brother of the wish `brother` while he is still in the town; of Get my family out, those not yet out; of the
## friend's wish, the friend and the acolyte, and `act` while the friend follows him.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	if def == null:
		return
	match def.id:
		"brother":
			if not _out:
				_talk_put(cast, &"brother", target)
		"family_out":
			for k in family.size():
				if not _escaped.has(_ids[k]):
					_talk_put_there(cast, &"family", family[k])
		"lamb_friend":
			_talk_friend(cast)


## The friend and the acolyte while they are there; `act` while the acolyte walks, nobody holding him, and the friend is free to come after him.
func _talk_friend(cast: TalkCast) -> void:
	var friend_there := not _ids.is_empty() and not _escaped.has(_ids[0]) and _talk_there(target)
	if friend_there:
		cast.put(&"friend", target)
	var man: Variant = instance_from_id(_acolyte_id)
	if _acolyte_out or not _talk_there(man):
		return
	cast.put(&"acolyte", man)
	var seized := _director != null and _director.has_method("seized") and bool(_director.call("seized"))  # marched back: no walk of his own
	if status == Status.PENDING and friend_there and (man as Person).has_goal() and not seized and not frightened(target) and not target.held_by_god():
		cast.now[&"act"] = true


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
	if follow():
		_follow_step(delta)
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


## `follow` mode, one frame: the friend goes after the acolyte, FOLLOW_GAP behind him, re-aimed every RETARGET seconds (and left standing while he
## is within FOLLOW_GAP + FOLLOW_SLACK of him, as when the acolyte hides: he waits where he waits); a frightened friend is the generic step's
## (aimed at a gate), a held one is the god's. Once the acolyte has left, the friend leaves with him (within FOLLOW_OUT at that moment) or walks
## on to the way out he took.
func _follow_step(delta: float) -> void:
	var f := target
	if not MissionDirector._alive(f) or _escaped.has(_ids[0]):
		return
	if _acolyte_out:
		if _with_him or f.ground_pos.distance_to(_exit_at) <= EXIT_REACH:
			_let_out(0, f)
			return
		if frightened(f) or f.held_by_god() or f.inside:
			return
		_follow_in -= delta
		if _follow_in <= 0.0:
			_follow_in = RETARGET
			_walk_to(f, _exit_at)
		return
	var man := instance_from_id(_acolyte_id) as Person
	if not MissionDirector._alive(man) or frightened(f) or f.held_by_god() or f.inside:
		return
	_follow_in -= delta
	if _follow_in > 0.0:
		return
	_follow_in = RETARGET
	var off := f.ground_pos - man.ground_pos
	if off.length() <= FOLLOW_GAP + FOLLOW_SLACK:
		return
	_walk_to(f, man.ground_pos + off.normalized() * FOLLOW_GAP)


## `p` is on duty for `at`, set again only when it has moved.
static func _walk_to(p: Person, at: Vector2) -> void:
	if p.mind != Person.Mind.DUTY or p.anchor.distance_to(at) > FOLLOW_MOVE:
		p.go_duty(at)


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
	if follow() and _acolyte_lost():
		return Status.FAILED
	return Status.PENDING if MissionDirector._alive(target) else Status.FAILED


## `follow` mode: the acolyte is dead or taken back to the Temple, and did not leave: the friend cannot be got out with him.
func _acolyte_lost() -> bool:
	if _acolyte_out or _director == null:
		return false
	var man := instance_from_id(_acolyte_id)
	if man == null or not is_instance_valid(man) or not (man as Person).is_alive():
		return true
	return bool(_director.get("taken"))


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
		out.append(MapTag.person(target, COLOR, String(def.params.get("label", "BROTHER")), follow()))  # the friend moves: pointed at from the edge
	return out


## One plain reason line for a failed or unanswered `follow` wish (Wish Rework C15); the brother and the family keep the generic line.
func why_not() -> String:
	if not follow():
		return super()
	if status == Status.DONE:
		return ""
	if status == Status.FAILED:
		return "The friend was left behind" if MissionDirector._alive(target) else "His friend died"
	return "His friend did not get out"
