class_name CubeRule
extends RefCounted
## One of the higher chambers' rules (Cube higher Awakens §3), switched on by CubeChamber.rules. CubeDirector and CubeParty call these hooks;
## here every one is neutral, and a rule overrides what it needs. A rule keeps no strong reference to the night, and any person it remembers
## it keeps by instance id or checks with is_instance_valid(). No random number.

## The director's hint phase (MissionDirector.hint_phase(), MissionSteps' "ph") each rule may claim in the Fight, the foremost first.
const HINT_PHASES := {&"breaker": "breaker", &"bearer": "bearer", &"gaze": "unseen"}

## The id it was made for (CubeDirector.rule()).
var id: StringName = &""

var _dref: WeakRef
var _d: CubeDirector:
	get:
		return _dref.get_ref() as CubeDirector if _dref != null else null


## One rule an id in the chamber's `rules`, in that order, each set up for `d`.
static func make_all(d: CubeDirector) -> Array[CubeRule]:
	var out: Array[CubeRule] = []
	for name: StringName in d.chamber.rules:
		var r: CubeRule = null
		match name:
			&"bearer": r = CubeBearer.new()
			&"breaker": r = CubeBreaker.new()
			&"gaze": r = CubeGaze.new()
		if r == null:
			push_error("CubeRule.make_all: no rule '%s'" % name)
			continue
		r.id = name
		out.append(r.setup(d))
	return out


## Called once, when the night is set up (its chamber, maze, crowd, rules and art are there).
func setup(d: CubeDirector) -> CubeRule:
	_dref = weakref(d)
	return self


## A wave begins, before its first man comes in (CubeDirector.parties_sent does not count it yet).
func begin_wave() -> void:
	pass


## A man of the wave has come in. `kind`: &"" (any man, the inquisitor too), &"bearer" or &"breaker"; `party` is his group (the director does
## not hold it yet while its first men come in).
func on_spawn(_p: Person, _kind: StringName, _party: CubeParty) -> void:
	pass


## One step of the Fight (never of Plan), after the wave has walked.
func step(_dt: float) -> void:
	pass


## A soldier who is working (not retreating, not held) is about to be ordered. True: this rule moved him, and his party does not.
## `force`: the roads or the orders have just changed, so say the order again.
func order(_p: Person, _party: CubeParty, _force: bool) -> bool:
	return false


## The wave is over and the night is going back to Plan.
func end_wave() -> void:
	pass


## Whether the step the player reads now is this rule's (HINT_PHASES).
func wants_step() -> bool:
	return false


## Whether this rule's tags go before every other of the director's, so that their labels are never the ones dropped.
func tags_lead() -> bool:
	return false


## Why the tree does not grow now, in capitals, or "".
func stops_growth() -> String:
	return ""


func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	return out


## Words after slot `i`'s Plan label (with their leading space), or "".
func gate_note(_i: int) -> String:
	return ""


func hud_lines() -> PackedStringArray:
	return PackedStringArray()


## As MissionDirector.strip_rows(): {"in": seconds, "label": String}.
func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	return out


## Whether slot `i`'s stone is not free this wave.
func holds_stone(_i: int) -> bool:
	return false


## A banner for the first time the rule meets the player, or "". Asked at each Begin until it gives words; those are said once a night.
func wave_words() -> String:
	return ""


func teardown() -> void:
	pass
