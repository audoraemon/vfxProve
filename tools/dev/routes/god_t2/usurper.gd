extends RefCounted
## The scripted player's per-type policies for The Usurper (Tier 2 gate, spec 4.3 and 5.4): one act_<type>(bc, ctx) for each god type, playing only
## that type's Tier 1 + Tier 2 powers (GodTree.keys_for(type, 2)); behaviour_check --god=<type>:2 plays them through _scripted().
## `bc` is the behaviour_check script, ctx = {rules, slots, d (the UsurperDirector), crowd, memo, mission}.
##
## Every policy plays the rule as a player reads it off the screen: take Vey and Brask out of command by two acts of two DIFFERENT sign kinds
## (the same kind twice is one hand at work: the Temple accuses Oren whatever his alibi), each in front of his own men (disgrace: fleeing,
## asleep, held, in a frenzy or named a criminal, seen by three of them), or sick (unfit), or dead with an alibi (a death by a natural sign
## -- sky, earth, fire -- is excused once). A cast is made only when the director's own why-not banner has nothing to say about it
## (UsurperDirector.why_not(), a public read). When Oren is already accused, the wardens marching him are dealt with by a sign of a kind that
## took neither rival (Ruling R3: the same sign does not free him) -- the Recovery route.
## Tier 2 review (spec 3.7): before the rivals, each policy wins three councillors (a wonder at each undecided's stranger, WONDER_KEYS; the arrests'
## wardens taken with FREE_KEYS, the prisoner spared) and takes each rival's sworn men (SWORN_KEYS) so his fall is not seen by them; with both
## rivals out and three supporters the council is called and Oren walks to it himself. Every cast spares the councillors and Oren and is made
## only when why_not() has nothing to say about it.
## Death and Passage and Decree play the Recovery route on purpose (ACCEPTS_ACCUSATION): the north wall seldom has four people about Oren and a
## body there draws no crowd, so the policy makes no alibi, takes the rivals out by two kinds and frees Oren on his march (the plan's Recovery route).
## KAK_USURPER_DEBUG=1 in the environment prints each look's reads in the report lines (each cast's why-not, the rivals' minds and the crowd that
## sees Oren); KAK_USURPER_WATCH=1 casts nothing and prints how many see Oren as it changes.

const GodT1 := preload("res://tools/dev/routes/god_t1.gd")

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

## The rivals in the order the policy takes them (the open street first).
const RIVALS := [&"vey", &"brask"]
## Each type's keys for each rival, the first the policy may cast (the director's why_not() has nothing to say) at him first.
const PLANS := {
	"ruin": {&"vey": ["smite", "ember", "scatter"], &"brask": ["scatter", "ember", "smite"]},
	"death": {&"vey": ["deathmark"], &"brask": ["gravecall", "deathmark"]},
	"veil": {&"vey": ["slumber", "blight", "doom"], &"brask": ["blight", "slumber", "doom"]},
	"passage": {&"vey": ["windfall", "hellspark", "skylift"], &"brask": ["houndgate", "hellspark", "skylift"]},
	"decree": {&"vey": ["redefine"], &"brask": ["breath"]},
	"dominion": {&"vey": ["madness", "wisp", "whisper"], &"brask": ["wisp", "madness", "whisper"]},
}
## The keys that take the wardens marching Oren, per type, with the radius each takes about its aim (Oren trails 1.9 or more from the second
## warden: only a blow that stays inside that is cast).
const FREE_KEYS := {
	"ruin": [["ember", 0.0], ["smite", 1.4], ["scatter", 0.0]],
	"death": [["deathmark", 0.0]],
	"veil": [["slumber", 1.5], ["doom", 0.8], ["blight", 0.0]],
	"passage": [["hellspark", 1.5, 0.8]],
	"decree": [["redefine", 0.0], ["breath", 1.0]],
	"dominion": [["wisp", 0.0], ["whisper", 0.0]],
}
## The types that play the Recovery route on purpose: no alibi is made (the quiet north wall seldom has four people about Oren; a body there draws
## no crowd), the rivals fall by two kinds, Oren is accused for want of one and is freed on his march, which any sign does (only "the same hand
## twice" needs a third kind: Ruling R3).
const ACCEPTS_ACCUSATION := ["death", "passage", "decree"]
## The types that cast on one rival, wait for his fall to register, then cast on the other (their kills fall with no sign naming them).
const SEQUENTIAL := ["death", "decree"]
## The types that take Brask first (Decree: his breath falls unnamed, which reads as the newest sign: it must come before Redefine, not after).
const BRASK_FIRST := ["decree"]
## The types that take the rivals strictly in order, Vey first (Tier 2 review: Decree; see _play()).
const IN_ORDER := []
const SEQUENCE_WAIT := 25.0
## With a rival still in command, the wardens are dealt with only once the march has this many seconds left.
const FREE_AT := 22.0
## How far Oren must be from a blow's aim, besides its radius, for the policy to cast it.
const OREN_ROOM := 1.0
## ...and for a blow aimed past the warden, which Oren is walked clear of by the offset itself.
const OFFSET_ROOM := 0.6
## Tier 2 review (spec 3.7): each type's keys, each [key, the radius it takes round its aim]. WONDER_KEYS: a wonder (a body, a fire, a light, a
## lift) cast at an undecided's stranger, in his sight; SWORN_KEYS: a sworn man taken (dead, lifted off, sent away) before his rival falls.
const WONDER_KEYS := {
	"ruin": [["ember", 0.0], ["smite", 1.4]],
	"death": [["deathmark", 0.0]],
	"veil": [["doom", 0.8]],
	"passage": [["skylift", 0.0]],
	"decree": [["breath", 1.0]],
	"dominion": [["wisp", 0.0]],
}
const SWORN_KEYS := {
	"ruin": [["scatter", 0.0], ["smite", 1.4]],
	"death": [["deathmark", 0.0]],
	"veil": [["doom", 0.8]],
	"passage": [["skylift", 0.0]],
	"decree": [["breath", 1.25]],
	"dominion": [["wisp", 0.0], ["whisper", 0.0]],
}
## The keys that take an arrest's wardens where they differ from FREE_KEYS (Dominion: no Madness -- a maddened warden kills about him).
const ARREST_KEYS := {"dominion": [["wisp", 0.0], ["whisper", 0.0]]}
## Seconds before FREE_AT in which nothing but the march's wardens is cast at (their keys kept ready).
const MARCH_KEEP := 8.0
## A sworn man this far from his rival is away (lured or sent off) and is not cast at.
const SWORN_GONE := 5.0
## How far past a sworn man, away from his rival, a sized circle (Breath at Targeting.AREA_MIN: 1.25) is aimed.
const SIZED_STEP := 0.35
## How far a councillor (or Oren) must be from a blow's aim, besides its radius, for the policy to cast it.
const SPARE_ROOM := 0.4
## Supporters won before the policy stops seeking more (one spare: a supporter can still be lost).
const SUPPORT_GOAL := 4
## A rival cast on is left this many seconds to fall before another cast is made on him.
const SETTLE := 4.0
## How long the fall of a rival just cast on is awaited before a natural kill is cast on the other.
const FALL_WAIT := 3.0


# --- shared reads ---

static func _dir(ctx: Dictionary) -> UsurperDirector:
	return ctx.d as UsurperDirector


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	return (ctx.rules as Rules).cast(int(ctx.slots[key]), at, extra) != null


## The mission's seconds gone (the policy's own clock).
static func _now(ctx: Dictionary) -> float:
	var left := (ctx.rules as Rules).time_left
	if not ctx.memo.has("t0"):
		ctx.memo["t0"] = left
	return float(ctx.memo.t0) - left


## Rival `r` in command, out of doors and on his feet; null otherwise.
static func _in_command(d: UsurperDirector, r: StringName) -> Person:
	if d.ledger.out(r):
		return null
	var v: Variant = d.person_of(r)
	if not MissionDirector._alive(v) or (v as Person).inside:
		return null
	return v as Person


## Rival `r`'s men still standing.
static func _men(d: UsurperDirector, r: StringName) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in d.men.get(r, []):
		if MissionDirector._alive(v):
			out.append(v as Person)
	return out


static func _begin(ctx: Dictionary) -> UsurperDirector:
	var d := _dir(ctx)
	if d == null or d.ledger == null:
		return null
	if not ctx.memo.has("used"):
		ctx.memo["used"] = {}
		ctx.memo["when"] = {}
	return d


## The kind each rival fell to, or the kind just cast on him.
static func _kind_for(d: UsurperDirector, ctx: Dictionary, r: StringName) -> StringName:
	var k := d.ledger.kind_of(r)
	return k if k != &"" else StringName(ctx.memo.used.get(r, &""))


## How many of rival `r`'s men are in his sight (debug).
static func _seeing(d: UsurperDirector, r: StringName) -> int:
	var p := _in_command(d, r)
	if p == null:
		return 0
	var n := 0
	for m in _men(d, r):
		if m.ground_pos.distance_to(p.ground_pos) <= 3.0:
			n += 1
	return n


## How many people (not Oren) see Oren now, to the quiet sign's sight (the alibi's count); `soldiers_only` counts the soldiers among them.
static func _oren_seen(ctx: Dictionary, d: UsurperDirector, soldiers_only := false) -> int:
	var points: Array[Vector2] = [d.oren.ground_pos]
	var exclude: Array[Person] = [d.oren]
	var n := 0
	for w in (ctx.crowd as Crowd).witnesses_of(points, Suspicion.QUIET_SIGN_SIGHT, exclude):
		if not soldiers_only or (ctx.crowd as Crowd).soldiers.has(w):
			n += 1
	return n


# --- the Recovery route: the wardens marching Oren ---

## The march's time left in real seconds (march_left() counts mission seconds, which a hurried Lantern clock runs faster than real ones).
static func _march_real(ctx: Dictionary, d: UsurperDirector) -> float:
	return d.march_left() / maxf((ctx.rules as Rules).clock_rate, 1.0)


## Oren is on the march: a sign of a third kind (one that took neither rival) on the wardens, where its blow leaves Oren alone.
static func _free_oren(bc, ctx: Dictionary, type: String, d: UsurperDirector) -> String:
	if d.wardens.is_empty() or d.oren == null or not MissionDirector._alive(d.oren):
		return ""
	# Freed early, Oren is accused again by the next fall: the wardens wait until both rivals are out, or the march is nearly over.
	if not (d.ledger.out(&"vey") and d.ledger.out(&"brask")) and _march_real(ctx, d) > FREE_AT:
		return ""
	var taken: Array[StringName] = [d.ledger.kind_of(&"vey"), d.ledger.kind_of(&"brask")]
	for row: Array in FREE_KEYS[type]:
		var key: String = row[0]
		var kind := SignKinds.of(key)
		if (d.ledger.accused_why() == &"same_hand" and kind in taken) or not _ready(bc, ctx, key):
			continue
		for w in d.wardens:
			if not MissionDirector._alive(w) or w.inside:
				continue
			# A mouth that burns round its aim (a row with an offset) is opened on the far side of the warden from Oren, a step off him.
			var aim: Vector2 = w.ground_pos
			var room := OREN_ROOM
			if row.size() > 2:
				var away := w.ground_pos - d.oren.ground_pos
				aim += (away.normalized() if away.length() > 0.05 else Vector2.RIGHT) * float(row[2])
				room = OFFSET_ROOM
			if d.oren.ground_pos.distance_to(aim) <= float(row[1]) + room:
				continue
			if _cast(ctx, key, aim):
				return "%s on a warden (frees Oren: %s)" % [key, kind]
	return ""


# --- the council and the sworn men (Tier 2 review) ---

## Nobody the policy keeps -- a councillor or Oren, but `target` -- stands within `radius` (plus SPARE_ROOM) of `aim`, or where `key` kills.
static func _spares(d: UsurperDirector, key: String, aim: Vector2, radius: float, target: Person, sized := false) -> bool:
	var keep: Array = d.councillors.duplicate()
	keep.append(d.oren)
	for v: Variant in keep:
		if v == target or not MissionDirector._alive(v) or (v as Person).inside:
			continue
		var g := (v as Person).ground_pos
		if g.distance_to(aim) <= radius + SPARE_ROOM or (not sized and d.kills(key, aim, g)):
			return false
	return true


## `key` is the only key left for a rival still in command (Decree's Redefine for Vey, its Breath for Brask): it is kept for him, not spent on
## the council.
static func _kept(type: String, d: UsurperDirector, key: String) -> bool:
	for r: StringName in RIVALS:
		if not d.ledger.out(r) and PLANS[type][r] == [key]:
			return true
		# A rival shut indoors shows at his door for a few seconds with his sworn men by him: the key that takes them waits for it.
		var v: Variant = d.person_of(r)
		if not d.ledger.out(r) and MissionDirector._alive(v) and (v as Person).inside and SWORN_KEYS[type].any(func(row: Array) -> bool: return row[0] == key):
			return true
	return false


## An arrest under way: its wardens taken with a FREE_KEYS sign, the prisoner and the councillors spared (broken, he is FOR OREN).
static func _break_arrest(bc, ctx: Dictionary, type: String, d: UsurperDirector) -> String:
	for a: Dictionary in d.arrests:
		if a.state != &"seize" and a.state != &"march":
			continue
		if not MissionDirector._alive(a.who):
			continue
		var prisoner := a.who as Person
		for row: Array in ARREST_KEYS.get(type, FREE_KEYS[type]):
			var key: String = row[0]
			if not _ready(bc, ctx, key) or _kept(type, d, key):
				continue
			for w: Variant in a.wardens:
				# One already off his duty (lured, whispered, frightened) is not cast at again: the other is.
				if not MissionDirector._alive(w) or (w as Person).inside or (w as Person).mind != Person.Mind.DUTY:
					continue
				var wp := w as Person
				var aim := wp.ground_pos
				var room := OREN_ROOM
				if row.size() > 2:
					var away := wp.ground_pos - prisoner.ground_pos
					aim += (away.normalized() if away.length() > 0.05 else Vector2.RIGHT) * float(row[2])
					room = OFFSET_ROOM
				if prisoner.ground_pos.distance_to(aim) <= float(row[1]) + room or not _spares(d, key, aim, float(row[1]), wp):
					continue
				if d.why_not(key, aim) != "" or d.oren.ground_pos.distance_to(aim) < 4.0:
					continue
				var more := _extras(bc, ctx, key, wp)
				if more.has("skip"):
					continue
				if _cast(ctx, key, aim, more):
					return "%s on an arrest warden (a councillor freed)" % key
	return ""


## An undecided not yet won with his stranger standing: a WONDER_KEYS sign at the stranger, in his sight, the councillors and Oren spared.
static func _win_undecided(bc, ctx: Dictionary, type: String, d: UsurperDirector) -> String:
	if d.supporters().size() >= SUPPORT_GOAL:
		return ""
	for st in d.strangers:
		if not MissionDirector._alive(st) or st.inside:
			continue
		var waiting := false
		for p in d.councillors:
			if MissionDirector._alive(p) and d.kind_of_councillor(p) == &"undecided" and not d.supporters().has(p) \
					and p.ground_pos.distance_to(st.ground_pos) <= 3.0:
				waiting = true
		if not waiting:
			continue
		for row: Array in WONDER_KEYS[type]:
			var key: String = row[0]
			var aim := st.ground_pos
			if not _ready(bc, ctx, key) or _kept(type, d, key) or not _spares(d, key, aim, float(row[1]), st) or d.why_not(key, aim) != "" \
					or d.oren.ground_pos.distance_to(aim) < 4.0:
				continue
			var more := _extras(bc, ctx, key, st)
			if more.has("skip"):
				continue
			if _cast(ctx, key, aim, more):
				return "%s on a stranger (a wonder before an undecided)" % key
	return ""


## A sworn man of a rival in command still standing: a SWORN_KEYS sign on him that leaves his rival, the councillors and Oren alone.
static func _take_sworn(bc, ctx: Dictionary, type: String, d: UsurperDirector, order: Array) -> String:
	for r: StringName in order:
		var rival := _in_command(d, r)
		if rival == null:
			continue
		for v: Variant in d.sworn.get(r, []):
			if not MissionDirector._alive(v) or (v as Person).inside:
				continue
			var sw := v as Person
			# One lured, whispered, frightened or asleep sees nothing now: the rival is struck while he is away (he is not cast at again).
			if not (ctx.crowd as Crowd).can_witness(sw) or sw.ground_pos.distance_to(rival.ground_pos) > SWORN_GONE:
				continue
			for row: Array in SWORN_KEYS[type]:
				var key: String = row[0]
				var aim := sw.ground_pos
				var more := {}
				# A circle Decree sizes (Breath) is cast at its smallest, a step past him from his rival, so it holds him and not the rival.
				var sized := key in Targeting.AREA_KEYS
				if sized:
					var away := sw.ground_pos - rival.ground_pos
					aim += (away.normalized() if away.length() > 0.05 else Vector2.RIGHT) * SIZED_STEP
					more = {"area": Targeting.AREA_MIN}
				if not _ready(bc, ctx, key) or rival.ground_pos.distance_to(aim) <= float(row[1]) + SPARE_ROOM 						or (not sized and d.reaches(key, aim, rival.ground_pos)):
					continue
				var why := d.why_not_sized(key, aim, Targeting.AREA_MIN) if sized else d.why_not(key, aim)
				if not _spares(d, key, aim, float(row[1]), sw, sized) or why != "" or d.oren.ground_pos.distance_to(aim) < 4.0:
					continue
				if not sized:
					more = _extras(bc, ctx, key, sw)
				if more.has("skip"):
					continue
				if _cast(ctx, key, aim, more):
					return "%s on a sworn man of %s" % [key, r]
	return ""


# --- one play ---

## What `key` is cast with besides its aim: Windfall's way and mode (stone: the sky), Redefine's mode (the law names him a criminal), a whisper's
## target and the way out, a lift's ground past the walls; {"skip": true} when there is no fair way to cast it now; {} for a plain click.
static func _extras(bc, ctx: Dictionary, key: String, target: Person) -> Dictionary:
	match key:
		"windfall":
			return {"dir": Vector2.RIGHT, "mode": "stone"}
		"redefine":
			return {"mode": "criminal"}
		"whisper":
			var to := GodT1.outside_spot(bc, ctx, target.ground_pos, MindWhisperFx.REACH - 0.5)
			return {"skip": true} if to == Vector2.INF else {"target": target, "to": to}
		"skylift":
			var to := GodT1.outside_spot(bc, ctx, target.ground_pos, 12.0)
			return {"skip": true} if to == Vector2.INF else {"to": to}
	return {}


## A cast on rival `r` (or his man `who`) with `key`, when the key is ready, the director's why-not has no word for it, the kind is not the one
## already cast on the other rival, and Oren is clear of it.
static func _strike(bc, ctx: Dictionary, d: UsurperDirector, key: String, r: StringName, extra := {}, who: Person = null) -> String:
	var target := who if who != null else _in_command(d, r)
	if OS.get_environment("KAK_USURPER_DEBUG") != "" and int(_now(ctx) * 4.0) % 20 == 0 and ctx.slots.has(key):
		print("USURPERDBG t=%.1f %s on %s: refusal='%s' target=%s" % [_now(ctx), key, r, (ctx.rules as Rules).refusal(int(ctx.slots[key])), target != null])
	if target == null or not ctx.memo.has("used") or not _ready(bc, ctx, key):
		return ""
	var other: StringName = &"brask" if r == &"vey" else &"vey"
	var kind := SignKinds.of(key)
	if kind != &"" and kind == _kind_for(d, ctx, other):
		return ""
	if _now(ctx) - float(ctx.memo.when.get(r, -99.0)) < SETTLE:
		return ""
	# Sequential types (R23): a fall no sign names reads as the newest sign cast, so the first rival's fall must land before the next sign is cast.
	if ctx.memo.get("sequential", false) and not d.ledger.out(other) and ctx.memo.when.has(other) 			and _now(ctx) - float(ctx.memo.when[other]) < SEQUENCE_WAIT:
		return ""
	# A natural kill is excused once: the other rival's fall is let register before a second one is cast (it would be "no accident").
	if SignKinds.natural(kind) and "kill" in MissionVerbs.verbs_of(key) and not d.ledger.out(other) 			and _now(ctx) - float(ctx.memo.when.get(other, -99.0)) < FALL_WAIT:
		return ""
	var at := target.ground_pos
	# In the dark a Slumber's circle is 3.5, not 1.5: it sleeps his men with him, and nobody sees him disgraced. A player leaves it for the day.
	if key == "slumber" and (ctx.crowd as Crowd).in_dark(at):
		return ""
	var why := d.why_not(key, at)
	if OS.get_environment("KAK_USURPER_DEBUG") != "" and (int(_now(ctx) * 4.0) % 20 == 0 or (OS.get_environment("KAK_USURPER_FINE") != "" and _now(ctx) < 9.0)):
		print("USURPERDBG t=%.1f %s on %s: why='%s' alibi=%s men_see=%d might=%.1f" % [_now(ctx), key, r, why, d.alibi_now(at), _seeing(d, r), (ctx.rules as Rules).might.value])
	if why != "" and not (why == UsurperDirector.NO_ALIBI_BANNER and ctx.memo.get("accept", false)):
		return ""
	if d.oren != null and MissionDirector._alive(d.oren) and d.oren.ground_pos.distance_to(at) < 4.0:
		return ""
	var more := _extras(bc, ctx, key, target)
	if more.has("skip"):
		return ""
	if not _cast(ctx, key, at, extra if not extra.is_empty() else more):
		return ""
	ctx.memo.used[r] = kind
	ctx.memo.when[r] = _now(ctx)
	return "%s on %s" % [key, r]


## The plan of `type`: Recovery first (Oren marched), then each rival's keys in order.
static func _play(bc, ctx: Dictionary, type: String) -> String:
	var d := _begin(ctx)
	if d == null:
		return ""
	ctx.memo["accept"] = type in ACCEPTS_ACCUSATION or (type == "veil" and d.vey != null and (ctx.crowd as Crowd).in_dark(d.vey.ground_pos))
	ctx.memo["sequential"] = type in SEQUENTIAL
	if OS.get_environment("KAK_USURPER_WATCH") != "" and MissionDirector._alive(d.oren):
		var n := _oren_seen(ctx, d, false)
		if n != int(ctx.memo.get("seen", -1)):
			ctx.memo["seen"] = n
			print("USURPERDBG t=%.1f oren_seen=%d (soldiers %d) at %s" % [_now(ctx), n, _oren_seen(ctx, d, true), d.oren.ground_pos])
		return ""
	var did := _free_oren(bc, ctx, type, d)
	if did != "":
		return did
	# Oren's march nearly due to be broken: the keys are kept for its wardens.
	if not d.wardens.is_empty() and _march_real(ctx, d) <= FREE_AT + MARCH_KEEP:
		return ""
	did = _break_arrest(bc, ctx, type, d)
	if did != "":
		return did
	did = _win_undecided(bc, ctx, type, d)
	if did != "":
		return did
	var order: Array = [&"brask", &"vey"] if type in BRASK_FIRST else RIVALS
	did = _take_sworn(bc, ctx, type, d, order)
	if did != "":
		return did
	for r: StringName in order:
		for key: String in PLANS[type][r]:
			did = _strike(bc, ctx, d, key, r)
			if did != "":
				return did
		# Strictly in order (Decree): Brask out first shuts Vey in the Watch House, where too few of his men see him to disgrace him.
		if type in IN_ORDER and _in_command(d, r) != null:
			break
	return ""


static func act_ruin(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "ruin")


static func act_death(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "death")


static func act_veil(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "veil")


static func act_passage(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "passage")


static func act_decree(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "decree")


static func act_dominion(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "dominion")


# --- the one-power bot and the report ---

## The one-power bot's targets (god_t2.act_only), in turn: Vey, Brask, each rival's men, the ground round Oren (a crowd drawn there is an alibi),
## the wardens marching him; and (Tier 2 review) the sworn men, the undecided's strangers and the arrests' wardens. `pool` is Vey and Brask, then their men (Bound's second person); `dir` runs a Windfall across the line from
## the rival; Oren's surroundings take the wonder mode (a crowd is drawn: S6) and are never Oren himself.
static func one_power_targets(_bc, ctx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d := ctx.d as UsurperDirector
	if d == null or d.ledger == null:
		return out
	var pool: Array = []
	for r: StringName in RIVALS:
		var v: Variant = d.person_of(r)
		if MissionDirector._alive(v):
			pool.append(v)
		pool.append_array(_men(d, r))
	for r: StringName in RIVALS:
		var p := _in_command(d, r)
		if p != null:
			out.append({"at": p.ground_pos, "who": p, "pool": pool, "dir": Vector2.RIGHT, "what": "the %s" % r})
	for r: StringName in RIVALS:
		for m in _men(d, r):
			if not m.inside:
				out.append({"at": m.ground_pos, "who": m, "pool": pool, "dir": Vector2.RIGHT, "what": "a man of %s" % r})
	if d.oren != null and MissionDirector._alive(d.oren) and not d.oren.inside:
		var grid: WalkGrid = (ctx.crowd as Crowd).walk_grid()
		for off: Vector2 in [Vector2(0.0, 3.5), Vector2(3.5, 0.0), Vector2(-3.5, 0.0), Vector2(0.0, 5.0), Vector2(5.0, 2.0), Vector2(-5.0, 2.0)]:
			var g := d.oren.ground_pos + off
			if grid == null or grid.walkable(g):
				out.append({"at": g, "who": null, "pool": pool, "dir": Vector2.RIGHT, "mode": "goods", "what": "the ground by Oren"})
				break
	for w in d.wardens:
		if MissionDirector._alive(w) and not w.inside:
			out.append({"at": w.ground_pos, "who": w, "pool": pool, "dir": Vector2.RIGHT, "what": "a warden"})
	for r: StringName in RIVALS:
		for v: Variant in d.sworn.get(r, []):
			if MissionDirector._alive(v) and not (v as Person).inside:
				out.append({"at": (v as Person).ground_pos, "who": v, "pool": pool, "dir": Vector2.RIGHT, "what": "a sworn man of %s" % r})
	for st in d.strangers:
		if MissionDirector._alive(st) and not st.inside:
			out.append({"at": st.ground_pos, "who": st, "pool": pool, "dir": Vector2.RIGHT, "mode": "goods", "what": "a stranger"})
	for a: Dictionary in d.arrests:
		if a.state == &"seize" or a.state == &"march":
			for w: Variant in a.wardens:
				if MissionDirector._alive(w) and not (w as Person).inside:
					out.append({"at": (w as Person).ground_pos, "who": w, "pool": pool, "dir": Vector2.RIGHT, "what": "an arrest warden"})
	return out


## The numbers the report lines print: who is out and by which kind, Oren's accusation and the march's seconds left, the layout drawn.
static func state(_bc, ctx: Dictionary) -> String:
	var d := ctx.d as UsurperDirector
	if d == null or d.ledger == null:
		return ""
	var kinds := PackedStringArray()
	for r: StringName in RIVALS:
		var k := String(d.ledger.kind_of(r))
		kinds.append("%s=%s" % [r, k if k != "" else "-"])
	var left := d.march_left()
	var march := "-" if left == INF else "%.0f" % left
	var casts := " casts=%d" % int(ctx.memo.casts) if ctx.has("memo") and ctx.memo.has("casts") else ""  # the one-power bot's successful casts
	var why := String(d.ledger.accused_why()) if d.ledger.accused() else "-"
	var dbg := ""
	if OS.get_environment("KAK_USURPER_DEBUG") != "":
		for r: StringName in RIVALS:
			var v: Variant = d.person_of(r)
			if not MissionDirector._alive(v):
				dbg += " %s[gone]" % r
			else:
				var p := v as Person
				dbg += " %s[%s ill=%.0f home=%s in=%s hp=%s men=%d seen=%d]" % [r, Person.Mind.keys()[p.mind], p.ill_left(), p.home_sick, p.inside,
					p.burning(), _men(d, r).size(), _seeing(d, r)]
		if MissionDirector._alive(d.oren):
			var ws := PackedStringArray()
			for w in d.wardens:
				if MissionDirector._alive(w):
					ws.append("%.1f" % w.ground_pos.distance_to(d.oren.ground_pos))
			dbg += " wardens_from_oren=[%s]" % ",".join(ws)
		dbg += " oren_seen=%d(soldiers %d)" % [_oren_seen(ctx, d, false), _oren_seen(ctx, d, true)] if MissionDirector._alive(d.oren) else ""
	var rep: Dictionary = d.report()
	return "out=%s accused=%s march=%s layout=%d for=%d free=%d seated=%s%s%s" % [",".join(kinds), why, march, int(rep.layout),
		int(rep.supporters), int(rep.free), rep.seated, casts, dbg]
