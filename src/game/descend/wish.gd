class_name Wish
extends Objective
## A wish heard at a board night's descent (v0.11 M1, spec §5), run as an Objective: check() is where it stands -- PENDING,
## DONE (granted) or FAILED -- and it stays where it ends. Each has a wisher, a real citizen tagged WISH; the wisher dying
## before it is granted fails it ("Their prayer goes unanswered"). Granted, the wisher becomes a Believer. A kind's script
## chooses its targets (choose()), watches them (step(), on_cast()) and judges its act (_act()).

## The wishes' colour on the map and the HUD (spec §5.1): soft blue.
const COLOR := Color("8fb8ff")
## The wisher's tag.
const WISHER_LABEL := "WISH"
## A failed wish's words (spec §5.1).
const UNANSWERED := "Their prayer goes unanswered"
## Roles a wisher or a target never has: the town's responders and the directors' own people.
const NOT_LAY := [CitizenProfile.Role.CLERGY, CitizenProfile.Role.ENGINEER, CitizenProfile.Role.BELLKEEPER,
	CitizenProfile.Role.WATCHMAN, CitizenProfile.Role.MAYOR, CitizenProfile.Role.NOBLE, CitizenProfile.Role.MONK,
	CitizenProfile.Role.CHILD]  # the children (Children) are never cast in a part
## Mission Talk: the moments a wish can report (MissionTalk adds its own, SceneText.OWN_MOMENTS) and the roles its people take.
const TALK_MOMENTS: Array[StringName] = [&"open", &"granted", &"failed", &"held", &"act", &"dragged"]
const TALK_ROLES: Array[StringName] = [&"wisher", &"child", &"soldier", &"son", &"bailiff", &"neighbour", &"bully", &"collector",
	&"brother", &"sergeant", &"family", &"zealot", &"priest", &"watchman", &"miller", &"friend", &"acolyte", &"investigator", &"afraid",
	&"doubter"]

var def: WishDef
## The Civilization Trait whose night hears this wish, set before choose(); null for an ordinary wish (Trait Wishes).
var from_trait: CivTrait
## The believers it pays, at the night's multiplier (Descent.hear()).
var reward := 0
var wisher: Person
## Where it ended: PENDING while open.
var status := Status.PENDING
var _crowd: Crowd


## "open", "held", "granted" or "failed", for the HUD and the results (spec §6.1): `held` is Wish.held(), read only while open.
static func state_name(s: Status, is_held := false) -> String:
	match s:
		Status.DONE:
			return "granted"
		Status.FAILED:
			return "failed"
	return "held" if is_held else "open"


## Virtual (spec §6.1): a keep wish whose thing is safe right now, provisionally; false for every deed. Read only while open.
func held() -> bool:
	return false


## The seed and mission this wish was heard in (Descent.hear()), for its source id.
var _seed := 0
var _mission := ""


## This wish as heard in the night of `p_seed` for mission `p_mission` (chained).
func heard_as(p_seed: int, p_mission: String) -> Wish:
	_seed = p_seed
	_mission = p_mission
	return self


## The ledger's key (spec §6.3): "<wish seed>:<mission id>:<wish id>". A restart or an abandoned night hears the same ids; a
## counted night has new ones.
func source_id() -> String:
	return "%d:%s:%s" % [_seed, _mission, def.id if def != null else ""]


## Virtual: chooses the wisher and the targets from the town (spec §5.1), none of them in `taken` (each added to it); false
## when the town cannot give them, and the wish is not heard. The base takes a wisher among the lay citizens.
func choose(crowd: Crowd, _town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	_crowd = crowd
	# A trait wish's wisher is never one of its trait's own people, whatever the wish itself may name.
	var held := taken
	if from_trait != null:
		held = taken.duplicate()
		held.append_array(from_trait.claimed())
	wisher = pick_lay(crowd, rng, held)
	if wisher != null and from_trait != null:
		taken.append(wisher)
	return wisher != null


## Everyone the wish sets aside (v0.11 M1): its wisher, and its kind's people (PunishWish adds its target). The Descent
## reserves them on the director.
func people() -> Array[Person]:
	var out: Array[Person] = []
	if wisher != null:
		out.append(wisher)
	return out


## The buildings the wish sets aside (v0.11 M2): RuinWish's target. The Descent reserves them on the director
## (MissionDirector.reserved_places).
func places() -> Array[Structure]:
	var out: Array[Structure] = []
	return out


## Virtual: one frame of the night, while the wish is open.
func step(_rules: Rules, _delta: float) -> void:
	pass


## Virtual: a power was cast at `at` (Descent passes Rules.cast_made on).
func on_cast(_key: String, _at: Vector2) -> void:
	pass


## Virtual: where the wish's own act stands, the wisher aside.
func _act(_rules: Rules) -> Status:
	return Status.PENDING


## Where the wish stands (spec §5.2): granted the moment its act is done; failed when its act fails or its wisher dies
## first. Once ended, it stays ended.
func check(rules: Rules) -> Status:
	if status != Status.PENDING:
		return status
	var s := _act(rules)
	if s == Status.PENDING and not MissionDirector._alive(wisher):
		s = Status.FAILED
	status = s
	return status


## Granted (spec §5.2): the wisher believes.
func grant() -> void:
	if MissionDirector._alive(wisher) and wisher.profile != null:
		wisher.profile.faith = CitizenProfile.Faith.BELIEVER


## " (Festival Night)" for a trait's wish, "" for an ordinary one: put right before every HUD line's " (+N)".
func trait_tag() -> String:
	var n := def.trait_name() if def != null else ""
	return "" if n == "" else " (%s)" % n


## One plain reason line for the results, for a wish that failed or was never answered ("The Temple burned", "No wonder was seen");
## "" for none. A mission's wish overrides this with its own words (Wish Rework C5). The base names the wisher's death, else that
## the thing was not done.
func why_not() -> String:
	if not MissionDirector._alive(wisher):
		return "The one who prayed died"
	return "It was not done" if status == Status.PENDING else "It can no longer be done"


## "Burn the moneylender's house (+10)".
func hud_text(_rules: Rules) -> String:
	return "%s%s (+%d)" % [def.text, trait_tag(), reward]


## Mission Talk: puts the one who prays, those the wish is about and how it stands into `cast`. Read only. A kind calls
## this and adds its own people, moments and places.
func talk_cast(cast: TalkCast) -> void:
	_talk_put(cast, &"wisher", wisher)
	match status:
		Status.DONE:
			cast.now[&"granted"] = true
		Status.FAILED:
			cast.now[&"failed"] = true
		_:
			cast.now[&"open"] = true
			if _talk_held():
				cast.now[&"held"] = true


## Virtual: held(), for the talk. Not held() itself, which in some kinds notes a harm as it reads: a keep kind answers
## here without writing.
func _talk_held() -> bool:
	return false


## `v` takes `role` while he lives: the dead and the freed say nothing.
static func _talk_put(cast: TalkCast, role: StringName, v: Variant) -> void:
	if MissionDirector._alive(v):
		cast.put(role, v)


## Mission Talk: `v` is there to speak and to be spoken of: living, out of doors and inside the walls.
static func _talk_there(v: Variant) -> bool:
	return MissionDirector._alive(v) and not (v as Person).inside and not Walls.outside((v as Person).ground_pos)


## `v` takes `role` while he is there (_talk_there()).
static func _talk_put_there(cast: TalkCast, role: StringName, v: Variant) -> void:
	if _talk_there(v):
		cast.put(role, v)


## The map's tags while open (spec §5.1-§5.2): the act's targets first, then the wisher, WISH.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if status != Status.PENDING:
		return out
	out.append_array(_target_tags())
	if MissionDirector._alive(wisher) and not wisher.inside:
		out.append(MapTag.person(wisher, COLOR, WISHER_LABEL))
	return out


## Virtual: the act's targets' tags.
func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	return out


## Virtual: a timed wish (spec §5.2: the Rescue kind) waits for the player to engage it.
func timed() -> bool:
	return false


## Virtual: open and not yet engaged (a timed wish); its tag answers a click.
func waiting() -> bool:
	return false


## Virtual: the player engages it; true when it was waiting and now runs.
func engage() -> bool:
	return false


## Virtual: lets go of the world's signals.
func release() -> void:
	pass


## `s` is harmed (spec §7.2): down, below full hit points, burning (ScaffoldWish's test), or in `blighted` (the structures the caller saw
## Blight land on; EnvironmentField.structure_blighted). A freed building counts as harmed.
static func harmed(_env: EnvironmentField, crowd: Crowd, s: Structure, blighted: Dictionary) -> bool:
	if not is_instance_valid(s) or s.destroyed or s.hp < s.max_hp or blighted.has(s):
		return true
	return crowd != null and crowd.fires != null and crowd.fires.is_burning(s)


## A lay citizen at random for a wisher or a target, added to `taken`; null when there is none.
static func pick_lay(crowd: Crowd, rng: RandomNumberGenerator, taken: Array) -> Person:
	var pool := lay(crowd, taken)
	if pool.is_empty():
		return null
	var p := pool[rng.randi_range(0, pool.size() - 1)]
	taken.append(p)
	return p


## `p` stands in a place the director keeps quiet (Crowd.wish_keepout): no wish takes him. Always false off the board Warning.
static func kept_out(crowd: Crowd, p: Person) -> bool:
	for k in crowd.wish_keepout:
		if p.ground_pos.distance_to(Vector2(k.x, k.y)) <= k.z:
			return true
	return false


## The lay citizens not in `taken`, in the crowd's order: alive, out of doors, of no faith, of no role in NOT_LAY, not in a kept-out place.
static func lay(crowd: Crowd, taken: Array) -> Array[Person]:
	var out: Array[Person] = []
	for p in crowd.citizens:
		if MissionDirector._alive(p) and not kept_out(crowd, p) and not p.inside and p.profile != null and not p.profile.role in NOT_LAY \
				and p.profile.faith == CitizenProfile.Faith.NONE and not taken.has(p):
			out.append(p)
	return out
