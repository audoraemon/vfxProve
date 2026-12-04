extends RefCounted
## The scripted player's per-type policies for The Trial (Tier 2 gate, spec 4.3 and 5.5): one act_<type>(bc, ctx) for each god type, playing only
## that type's Tier 1 + Tier 2 powers (GodTree.keys_for(type, 2)); behaviour_check --god=<type>:2 plays them through _scripted().
## `bc` is the behaviour_check script, ctx = {rules, slots, d (the TrialDirector), crowd, memo, mission}.
##
## Every policy breaks two of the trial's categories by acts of different sign kinds (TrialLedger: two durably broken categories holding
## kinds a and b, a != b), working the categories that can be acted on early (spec 5.5, plan 5D):
## - the PLATFORM from 0:00 (Ruin: Smite twice; Veil: Blight twice; Passage: a Skylift and a Windfall): its first fall starts the carpenters'
##   one rebuild, a second fall is durable;
## - the ACCUSER on his walk (every god but Decree's first act): out of the way for good, then the one deputy the Temple sends out (a person
##   is GONE when dead, lifted or out of the walls; both gone is durable);
## - and, for the three gods with no way to break the platform (Death, Decree, Dominion: no blow, fire, rot or lift), the people and then the
##   CROWD that gathers from CROWD_AT (S22: Death is exempt from "early only"). Their idle stretches between the deputy and the crowd are
##   worked on the carpenters (a real act at a real target, the spec's own sketch for Decree and Dominion), never on Hesta.
## Hesta is DO NOT KILL (T2): every area cast keeps clear of her once she is marched (_safe).
## KAK_TRIAL_DEBUG=1 in the environment prints each report line's categories and kinds.

const GodT1 := preload("res://tools/dev/routes/god_t1.gd")

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

## A blow keeps this far from Hesta's body (her stand, a blast's radius and a margin).
const HESTA_ROOM := 3.4
## The crowd is worked only within this of the platform (the stands lie inside it).
const CROWD_R := 7.0
## The Accuser is first worked on at this mission second by the gods who have the whole wait to fill (Death, Decree, Dominion), seconds.
const PEOPLE_FROM := 34.0
## Madness waits for this many of the crowd to stand within RING_R of its middle, at most RING_WAIT seconds past CROWD_AT.
const RING_NEED := 10
const RING_R := 2.4
const RING_WAIT := 14.0
## A padding act waits until the policy has been quiet this long (mission seconds): well under the 45 s idle bar.
const PAD_GAP := 26.0


# --- shared reads ---

static func _dir(ctx: Dictionary) -> TrialDirector:
	return ctx.d as TrialDirector


static func _begin(ctx: Dictionary) -> TrialDirector:
	var d := _dir(ctx)
	if d == null or d.ledger == null:
		return null
	_hear(ctx, d)
	return d


## KAK_TRIAL_DEBUG: every sign the WitnessLog logs, once per run.
static func _hear(ctx: Dictionary, d: TrialDirector) -> void:
	if OS.get_environment("KAK_TRIAL_DEBUG") == "2" and d.clock() - float(ctx.memo.get("dbg_t", -9.0)) >= 2.0:
		ctx.memo["dbg_t"] = d.clock()
		print("TRIALDBG tick %s" % state(null, ctx))
	if ctx.memo.has("dbg") or OS.get_environment("KAK_TRIAL_DEBUG") == "" or d.witness_log == null:
		return
	ctx.memo["dbg"] = true
	d.witness_log.event_logged.connect(func(e: Dictionary) -> void:
		print("TRIALDBG clock=%.1f sign kind=%s key=%s victims=%d witnesses=%d" % [d.clock(), e.kind, e.key, (e.victims as Array).size(), (e.witnesses as Array).size()]))
	d.witness_log.building_event_logged.connect(func(e: Dictionary) -> void:
		print("TRIALDBG clock=%.1f building kind=%s key=%s" % [d.clock(), e.kind, e.key]))


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _wait(bc, ctx: Dictionary, key: String) -> float:
	return float(bc._slot_wait(ctx.rules, ctx.slots, key))


## Casts `key` at `at`: true when the Rules took it.
static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	return (ctx.rules as Rules).cast(int(ctx.slots[key]), at, extra) != null


## A blow at `at` of radius `r` keeps clear of Hesta (once she is out of doors and marched).
static func _safe(d: TrialDirector, at: Vector2, r: float = HESTA_ROOM) -> bool:
	var h := d.hesta
	if h == null or not MissionDirector._alive(h) or h.inside:
		return true
	return h.ground_pos.distance_to(at) > r


## The platform's middle while it stands and its category is not yet durably broken, else Vector2.INF.
static func _place(d: TrialDirector) -> Vector2:
	if d.ledger.durable(TrialLedger.Cat.PLACE) or not d.platform_up() or not is_instance_valid(d.platform):
		return Vector2.INF
	return d.platform.center()


## The man to remove: the Accuser, or his deputy once out of doors, while the people are not yet durably broken; null for none.
static func _man(d: TrialDirector) -> Person:
	if d.ledger.durable(TrialLedger.Cat.PEOPLE):
		return null
	return d.holder_of(&"accuser")


## The crowd's people standing in the square, living and out of doors.
static func _crowd_in(d: TrialDirector) -> Array[Person]:
	var out: Array[Person] = []
	for g in d.gathering:
		if MissionDirector._alive(g) and not g.inside and g.mind != Person.Mind.FLEE and g.ground_pos.distance_to(d.platform_at) <= CROWD_R:
			out.append(g)
	return out


## How many of the crowd stand within RING_R of `at`.
static func _ringed(d: TrialDirector, at: Vector2) -> int:
	var n := 0
	for p in _crowd_in(d):
		if p.ground_pos.distance_to(at) <= RING_R:
			n += 1
	return n


## The crowd member with the most of the crowd within RING_R of him: where a madness spreads fastest (his own place); Vector2.INF for none.
static func _densest(d: TrialDirector) -> Vector2:
	var best := Vector2.INF
	var most := -1
	for p in _crowd_in(d):
		var n := _ringed(d, p.ground_pos)
		if n > most:
			most = n
			best = p.ground_pos
	return best


## The crowd's middle: the mean of those standing in the square; Vector2.INF when none stand (or the crowd is durably scattered).
static func _crowd_mid(d: TrialDirector) -> Vector2:
	if d.ledger.durable(TrialLedger.Cat.CROWD):
		return Vector2.INF
	var near := _crowd_in(d)
	if near.is_empty():
		return Vector2.INF
	var mid := Vector2.ZERO
	for p in near:
		mid += p.ground_pos
	return mid / float(near.size())


## A living carpenter (the first in the list) out of doors; null for none.
static func _carpenter(d: TrialDirector) -> Person:
	for p in d.carpenters:
		if MissionDirector._alive(p) and not p.inside:
			return p
	return null


## A gate to put a lifted or whispered man down: ground out of the walls near `from`, else far along the way off.
static func _out(bc, ctx: Dictionary, from: Vector2, reach: float) -> Vector2:
	var to := GodT1.outside_spot(bc, ctx, from, reach)
	return to if to != Vector2.INF else from + Vector2(reach, 0.0)


## The policy's own clock: a cast is noted at the mission second it was made (a padding act waits for the gap since the last).
static func _did(ctx: Dictionary, d: TrialDirector, text: String) -> String:
	ctx.memo["last"] = d.clock()
	return text


## Seconds of the mission clock since the policy last cast (a large number before its first cast).
static func _quiet_for(ctx: Dictionary, d: TrialDirector) -> float:
	return d.clock() - float(ctx.memo.get("last", -60.0))


## The ground a Gravecall rises from: walkable, off `at` by the first of its offsets.
static func _rise(ctx: Dictionary, at: Vector2) -> Vector2:
	var grid: WalkGrid = (ctx.crowd as Crowd).walk_grid()
	for off: Vector2 in [Vector2(-3.0, 0.0), Vector2(3.0, 0.0), Vector2(0.0, -3.0), Vector2(0.0, 3.0), Vector2(-2.0, -2.0), Vector2(2.0, 2.0)]:
		if grid == null or grid.walkable(at + off):
			return at + off
	return at + Vector2(-3.0, 0.0)


# --- Ruin: Smite, Ember, Tornado, Scatter ---

## Ember the platform (FIRE: a stall burns down), again once the carpenters have raised it anew (durable); Smite the Accuser, then his deputy
## (SKY, the people: a bolt is the one kill the log names). Two categories, FIRE and SKY.
static func act_ruin(bc, ctx: Dictionary) -> String:
	var d := _begin(ctx)
	if d == null:
		return ""
	var at := _place(d)
	if at != Vector2.INF and _ready(bc, ctx, "ember") and _safe(d, at) and _cast(ctx, "ember", at):
		return _did(ctx, d, "ember the platform")
	var man := _man(d)
	if man != null and _ready(bc, ctx, "smite") and _safe(d, man.ground_pos) and _cast(ctx, "smite", man.ground_pos):
		return _did(ctx, d, "smite the accuser's man")
	var mid := _crowd_mid(d)
	if mid != Vector2.INF and d.clock() >= TrialDirector.CROWD_AT and _ready(bc, ctx, "scatter") and _safe(d, mid, 7.5) and _cast(ctx, "scatter", mid):
		return _did(ctx, d, "scatter the crowd")
	return ""


# --- Veil: Silent Doom, Blight, Slumber, Cloak ---

## Blight the platform (PLAGUE), again after its rebuild (durable); Silent Doom the Accuser, then his deputy (DEATH, the people).
static func act_veil(bc, ctx: Dictionary) -> String:
	var d := _begin(ctx)
	if d == null:
		return ""
	var at := _place(d)
	if at != Vector2.INF and _ready(bc, ctx, "blight") and _safe(d, at) and _cast(ctx, "blight", at):
		return _did(ctx, d, "blight the platform")
	var man := _man(d)
	if man != null and _ready(bc, ctx, "doom") and _safe(d, man.ground_pos) and _cast(ctx, "doom", man.ground_pos):
		return _did(ctx, d, "doom the accuser's man")
	return ""


# --- Passage: Skylift, Windfall, Houndgate, Hellspark ---

## Skylift the platform away (VANISHING), then the carpenters' rebuild struck down by a Windfall (SKY): the place is durable on two kinds.
## Hellspark the Accuser, then his deputy (FIRE, the people).
static func act_passage(bc, ctx: Dictionary) -> String:
	var d := _begin(ctx)
	if d == null:
		return ""
	var at := _place(d)
	if at != Vector2.INF:
		if _ready(bc, ctx, "skylift") and _safe(d, at) and _cast(ctx, "skylift", at, {"to": _out(bc, ctx, at, 14.0)}):
			return _did(ctx, d, "skylift the platform away")
		if _ready(bc, ctx, "windfall") and _safe(d, at) and _cast(ctx, "windfall", at, {"dir": Vector2.RIGHT, "mode": "stone"}):
			return _did(ctx, d, "windfall on the platform")
	var man := _man(d)
	if man != null and _ready(bc, ctx, "hellspark") and _safe(d, man.ground_pos) and _cast(ctx, "hellspark", man.ground_pos):
		return _did(ctx, d, "hellspark the accuser's man")
	return ""


# --- Death: Death Mark, Raise the Dead, Pestilence, Gravecall ---

## No power of Death breaks the platform, so its two categories are the people and the crowd (S22). Death Mark the Accuser, then his deputy
## (DEATH, the people, from PEOPLE_FROM so the wait to the crowd is short); Death Mark a carpenter when the gap since the last cast is long
## (the carpenters have the platform to rebuild); from CROWD_AT Gravecall's wraiths are loosed on the crowd, and the dead raised among it
## (UNDERWORLD).
static func act_death(bc, ctx: Dictionary) -> String:
	var d := _begin(ctx)
	if d == null:
		return ""
	var c := d.clock()
	var man := _man(d)
	if man != null and c >= PEOPLE_FROM and not man.statuses.has(&"frail") and _ready(bc, ctx, "deathmark") and _safe(d, man.ground_pos) \
			and _cast(ctx, "deathmark", man.ground_pos):
		return _did(ctx, d, "death mark the accuser's man")
	var mid := _crowd_mid(d)
	if mid != Vector2.INF and c >= TrialDirector.CROWD_AT:
		if _ready(bc, ctx, "gravecall") and _safe(d, mid, 6.0) and _cast(ctx, "gravecall", _rise(ctx, mid), {"to": mid}):
			return _did(ctx, d, "gravecall among the crowd")
		var body := GodT1.body_near(ctx.crowd, mid, 5.0)
		if body != Vector2.INF and _ready(bc, ctx, "raise") and _safe(d, body, 4.0) and _cast(ctx, "raise", body, {"mode": "zombie"}):
			return _did(ctx, d, "raise the dead among the crowd")
	elif d.ledger.durable(TrialLedger.Cat.PEOPLE) and _quiet_for(ctx, d) >= PAD_GAP and _ready(bc, ctx, "deathmark"):
		var cp := _carpenter(d)
		if cp != null and _cast(ctx, "deathmark", cp.ground_pos):
			return _did(ctx, d, "death mark a carpenter")
	return ""


# --- Decree: Leaving Is Prohibited, Breathing Is Prohibited, Redefine, Bound in Law ---

## The platform has no Decree power against it (the carpenters' work is the town's, not a rule), so the people and the crowd: Redefine names
## the Accuser a criminal (JUDGEMENT: the guards seize him), Breath on his deputy (DEATH); No Leaving round a carpenter when the gap since the
## last cast is long; from CROWD_AT Breath in the crowd.
static func act_decree(bc, ctx: Dictionary) -> String:
	var d := _begin(ctx)
	if d == null:
		return ""
	var c := d.clock()
	var man := _man(d)
	if man != null and c >= PEOPLE_FROM:
		if not d.answered(&"accuser"):
			if _ready(bc, ctx, "redefine") and _cast(ctx, "redefine", man.ground_pos, {"mode": "criminal"}):
				return _did(ctx, d, "redefine the accuser a criminal")
		elif _ready(bc, ctx, "breath") and _safe(d, man.ground_pos, 4.0) and _cast(ctx, "breath", man.ground_pos):
			return _did(ctx, d, "breathing is prohibited round the deputy")
	var mid := _crowd_mid(d)
	if mid != Vector2.INF and c >= TrialDirector.CROWD_AT:
		if _ready(bc, ctx, "breath") and _safe(d, mid, 6.0) and _cast(ctx, "breath", mid):
			return _did(ctx, d, "breathing is prohibited in the crowd")
	elif d.ledger.durable(TrialLedger.Cat.PEOPLE) and _quiet_for(ctx, d) >= PAD_GAP and _ready(bc, ctx, "noleave"):
		var cp := _carpenter(d)
		if cp != null and _cast(ctx, "noleave", cp.ground_pos):
			return _did(ctx, d, "leaving is prohibited round a carpenter")
	return ""


# --- Dominion: Mind Whisper, Discord, Madness, Will-o'-Wisp ---

## Dominion has no way against the platform either: Mind Whisper sends the Accuser, then his deputy, walking out of the walls (TRANCE, the
## people; he is whispered again while he walks, so the cause stays fresh); from CROWD_AT Madness among the crowd and the Wisp's light draw it
## away (MADNESS, WONDER).
static func act_dominion(bc, ctx: Dictionary) -> String:
	var d := _begin(ctx)
	if d == null:
		return ""
	var c := d.clock()
	var man := _man(d)
	if man != null and _ready(bc, ctx, "whisper") and not man.shaken():
		var to := _out(bc, ctx, man.ground_pos, MindWhisperFx.REACH - 0.5)
		if _cast(ctx, "whisper", man.ground_pos, {"target": man, "to": to}):
			return _did(ctx, d, "whisper the accuser's man out of the walls")
	var mid := _crowd_mid(d)
	if mid != Vector2.INF and c >= TrialDirector.CROWD_AT:
		# Madness is shown to the crowd standing close round its middle (a night sees little farther than their ring): the policy lets them take
		# their stands first, a few seconds at most.
		var dense := _densest(d)
		if _ready(bc, ctx, "madness") and dense != Vector2.INF and _safe(d, dense, 6.0) \
				and (_ringed(d, dense) >= RING_NEED or c >= TrialDirector.CROWD_AT + RING_WAIT) and _cast(ctx, "madness", dense):
			return _did(ctx, d, "madness in the crowd")
	elif d.ledger.durable(TrialLedger.Cat.PEOPLE) and _quiet_for(ctx, d) >= PAD_GAP and _ready(bc, ctx, "discord"):
		var cp := _carpenter(d)
		if cp != null and _cast(ctx, "discord", cp.ground_pos):
			return _did(ctx, d, "discord the carpenters")
	return ""


# --- the one-power bot and the report ---

## The one-power bot's targets (god_t2.act_only), in turn: the platform, the Accuser (and his deputy once out), the carpenters, the crowd's
## middle once it stands, and Hesta's escort once marched (never Hesta). `pool` is the people near (Bound's second person).
static func one_power_targets(_bc, ctx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d := ctx.d as TrialDirector
	if d == null or d.ledger == null:
		return out
	var pool: Array = []
	pool.append_array(d.carpenters)
	pool.append_array(d.escort_of_accuser)
	if is_instance_valid(d.platform) and d.platform_up():
		out.append({"at": d.platform.center(), "who": null, "pool": pool, "dir": Vector2.RIGHT, "what": "the platform"})
	for role: StringName in [&"accuser", &"magistrate"]:
		var p := d.holder_of(role)
		if p != null:
			var pl: Array = pool.duplicate()
			pl.append(p)
			out.append({"at": p.ground_pos, "who": p, "pool": pl, "dir": Vector2.DOWN, "what": "the %s's man" % role})
	for p in d.carpenters:
		if MissionDirector._alive(p) and not p.inside:
			out.append({"at": p.ground_pos, "who": p, "pool": pool, "dir": Vector2.DOWN, "what": "a carpenter"})
	var mid := _crowd_mid(d)
	if mid != Vector2.INF and d.clock() >= TrialDirector.CROWD_AT:
		out.append({"at": mid, "who": null, "pool": _crowd_in(d), "dir": Vector2.RIGHT, "what": "the crowd's middle"})
	for s in d.escorts:
		if MissionDirector._alive(s) and not s.inside:
			out.append({"at": s.ground_pos, "who": s, "pool": pool, "dir": Vector2.RIGHT, "what": "Hesta's escort"})
	if out.is_empty():
		out.append({"at": d.platform_at, "who": null, "pool": pool, "dir": Vector2.RIGHT, "what": "the square"})
	return out


## The numbers the report lines print: the categories durably broken with their kinds, the crowd in the square, the layout, the trial's seconds.
static func state(_bc, ctx: Dictionary) -> String:
	var d := ctx.d as TrialDirector
	if d == null:
		return ""
	var r := d.report()
	var cats := PackedStringArray()
	for c in TrialLedger.Cat.values():
		var kinds := PackedStringArray()
		for k in (r.kinds[c] as Array):
			kinds.append(String(k))
		cats.append("%s:%s%s" % [TrialLedger.Cat.keys()[c].substr(0, 3), "D" if d.ledger.durable(c) else ("b" if d.broken(c) else "-"), "+".join(kinds)])
	var casts := " casts=%d" % int(ctx.memo.casts) if ctx.has("memo") and ctx.memo.has("casts") else ""  # the one-power bot's successful casts
	return "cats=%s square=%d layout=%d trial=%.0f%s%s" % [",".join(cats), int(r.in_square), int(r.layout), d.trial_left(), casts, _debug(d)]


## KAK_TRIAL_DEBUG: the Accuser's post and the platform, for the report line.
static func _debug(d: TrialDirector) -> String:
	if OS.get_environment("KAK_TRIAL_DEBUG") == "":
		return ""
	var a := d.accuser
	var h := d.holder_of(&"accuser")
	var s := " DBG clock=%.0f" % d.clock()
	s += " acc=%s" % ("dead" if not MissionDirector._alive(a) else "%s@(%.1f,%.1f)%s" % [Person.Mind.keys()[a.mind], a.ground_pos.x, a.ground_pos.y, "/in" if a.inside else ""])
	s += " holder=%s answered=%s platform=%s" % [("%s@(%.1f,%.1f)" % [Person.Mind.keys()[h.mind], h.ground_pos.x, h.ground_pos.y]) if h != null else "-", d.answered(&"accuser"), d.platform_up()]
	return s
