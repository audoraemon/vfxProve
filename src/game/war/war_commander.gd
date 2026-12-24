class_name WarCommander
extends RefCounted
## Crusade War 3 (spec §8; CW3-31 to CW3-36): Halcyon's commander and his temperament. Pure data: the words the screens show (the tell before the battle, the
## counter in verbs) and the knobs the director reads (stage times, halts, the escort, the hunt). A temperament changes orders, targets and stage times only,
## never a figure's health, blow, reach, pace, count or a morale weight, so nothing here is a number of a figure.

const MARSHAL := "marshal"
const ZEALOT := "zealot"
const SIEGE := "siege"
const HUNTER := "hunter"
## The four, in the fixed order the pick walks; the first is the town's first crusade, the other three take turns.
const IDS := ["marshal", "zealot", "siege", "hunter"]

## The Zealot's wave 2 leaves this many seconds before SECOND_WAVE_AT (its telegraph moves with it); his late push waits this long, not PUSH_AFTER.
const ZEALOT_EARLY := 14.0
const ZEALOT_PUSH := 10.0
## The Siege-master's other blocks halt this far before our line until an engine strikes or SIEGE_WAIT seconds have passed.
const SIEGE_SHORT := 9.0
const SIEGE_WAIT := 30.0
## An escort walks this far beside the engine it guards.
const ESCORT_OFFSET := 2.5

## CW2's battle (CrusadeDirector.SECOND_WAVE_AT, HOST_STANDS_SHORT, PUSH_AFTER): the Marshal's plan is exactly these.
const BASE_SECOND_WAVE_AT := 84.0
const BASE_HALT_SHORT := 3.5
const BASE_PUSH_AFTER := 20.0
## The catapult's stone rota (spec §5.4): every second throw falls on the wall while archers stand there; the Siege-master throws every one at it.
const BASE_WALL_EVERY := WarCatapult.WALL_EVERY

## id -> {"title", "tell", "counter"}: the words, in verbs only (no power is named). `tell` is what the player reads before the battle; `counter` what answers him.
const WORDS := {
	"marshal": {"title": "the Marshal", "tell": "He fights by the book.", "counter": "Hold the line and answer each tool as it comes."},
	"zealot": {"title": "the Zealot", "tell": "He charges early: the ford slows him, oil burns him.", "counter": "Light the oil at the ford; wreck the ram first."},
	"siege": {"title": "the Siege-master", "tell": "He waits for his engines: break them and his host stands idle.", "counter": "Break the ram through its guard."},
	"hunter": {"title": "the Hunter", "tell": "He hunts your leaders: guard the Prophet and your named veterans.", "counter": "Burn the knights' lane; stop the wedge."},
}
## CW3 fix wave (spec 8.4): the counter in each god's own verbs, by temperament. A god with no row (a dev run, no god) and the Marshal read WORDS' own counter, which is Ruin's.
## Verbs only: no power is named.
const COUNTERS := {
	"ruin": {},
	"death": {
		"zealot": "Weaken the bearers as his blocks run in early.",
		"siege": "Cut down the crew through the escort; turn the fallen against the ram.",
		"hunter": "Weaken the knights' and riders' leaders; stand the dead before the Prophet.",
	},
	"veil": {
		"zealot": "Rot the bearers in the early wave; wreck the ram.",
		"siege": "Rot the escorted ram: the escort does not stop rot.",
		"hunter": "Rot the hunting party's leaders.",
	},
	"passage": {
		"zealot": "Send his front block back to camp as it charges.",
		"siege": "Send the escort off the ram, then break it.",
		"hunter": "Send the hunting party back to its edge.",
	},
	"decree": {
		"zealot": "Pen the first block at the ford.",
		"siege": "Pen the escort and the crew together.",
		"hunter": "Pen the wedge before the line.",
	},
	"dominion": {
		"zealot": "Turn a bearer: the early block turns on the next.",
		"siege": "Turn a crewman: the escort's ram stands.",
		"hunter": "Turn the riders' captain: the hunt turns.",
	},
}
## The tags that show a temperament on the field (Task 9 draws them).
const TAGS := {"zealot": "EARLY CHARGE", "siege": "SIEGE HOLDS", "hunter": "HUNTERS"}


## True for one of the four ids.
static func is_id(id: String) -> bool:
	return IDS.has(id)


## `id` kept to the four: anything else is the Marshal (a dev run, an old save, a mistyped --commander).
static func valid(id: String) -> String:
	return id if IDS.has(id) else MARSHAL


## One temperament's words: {"title" "the Zealot", "tell", "counter"}; the Marshal's for an unknown id. `god_type` words the counter in that god's own verbs (COUNTERS).
static func words(id: String, god_type := "") -> Dictionary:
	var w: Dictionary = (WORDS[valid(id)] as Dictionary).duplicate()
	var row: Dictionary = (COUNTERS[god_type] as Dictionary) if COUNTERS.has(god_type) else {}
	if row.has(valid(id)):
		w["counter"] = String(row[valid(id)])
	return w


## The knobs the director reads for `id`'s battle. Every key is present for every id; the Marshal's are CW2's numbers.
## - `second_wave_at`: when wave 2 leaves; `halt_short`: how far before our line a block halts (0 = contact); `push_after`: seconds of no fighting before the
##   late push; `press_at_once`: blocks take PRESS on arrival; `vanguard_first`: the flagellants lead each wave;
## - `escort`: engines that get a footman block beside them (`"ram"` in wave 1, `"engine"` the tower or else the catapult in wave 2);
## - `siege_hold`: blocks other than the escorts halt at `halt_short` until an engine strikes or `siege_wait` passes; `siege_wait`;
## - `wall_every`: every n-th stone falls on the wall while archers stand there; `crossbow_flanks`: the crossbows take the flank stands at every position;
## - `hunt`: the roles of the hunting party (their charge points are our leaders); `hunt_guard`: the Champion's guard joins it at wave 3.
static func plan(id: String) -> Dictionary:
	var p := {"second_wave_at": BASE_SECOND_WAVE_AT, "halt_short": BASE_HALT_SHORT, "push_after": BASE_PUSH_AFTER, "press_at_once": false,
		"vanguard_first": false, "escort": [], "siege_hold": false, "siege_wait": SIEGE_WAIT, "wall_every": BASE_WALL_EVERY, "crossbow_flanks": false,
		"hunt": [], "hunt_guard": false}
	match valid(id):
		ZEALOT:
			p.second_wave_at = BASE_SECOND_WAVE_AT - ZEALOT_EARLY
			p.halt_short = 0.0
			p.push_after = ZEALOT_PUSH
			p.press_at_once = true
			p.vanguard_first = true
		SIEGE:
			p.halt_short = SIEGE_SHORT
			p.escort = ["ram", "engine"]
			p.siege_hold = true
			p.wall_every = 1
			p.crossbow_flanks = true
		HUNTER:
			p.hunt = ["flank", "riders", "vanguard"]
			p.hunt_guard = true
	return p


## "led by <name>, the <Temperament>" for the middle of a line; with no name (a dev run) "led by the Marshal".
static func led_clause(id: String, name: String) -> String:
	var title := String(words(id).title)
	return "led by %s, %s" % [name, title] if name != "" else "led by %s" % title


## The same with a capital, the plate's row: "Led by Brother Osric, the Zealot".
static func led_by(id: String, name: String) -> String:
	var clause := led_clause(id, name)
	return clause.substr(0, 1).to_upper() + clause.substr(1)


## The temperament as a screen line without the name: "the Zealot: he charges early: ...".
static func tell_of(id: String) -> String:
	return String(words(id).tell)


## The tell's body in the plate heading's form: "he charges early: the ford slows him, oil burns him" (no capital, no full stop).
static func tell_clause(id: String) -> String:
	var tell := String(words(id).tell).trim_suffix(".")
	return tell.substr(0, 1).to_lower() + tell.substr(1)


## The leader's words from longest to shortest, for a row of a fixed room (the plate picks the first that fits): "Led by <name>, the <Temperament>", then without
## "Led by", then without "the", then the name alone (the Temperament alone with no name).
static func led_forms(id: String, name: String) -> PackedStringArray:
	var title := String(words(id).title)
	if name == "":
		return PackedStringArray(["Led by %s" % title, title.substr(0, 1).to_upper() + title.substr(1)])
	return PackedStringArray(["Led by %s, %s" % [name, title], "%s, %s" % [name, title], "%s, %s" % [name, title.trim_prefix("the ")], name])
