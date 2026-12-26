class_name AtWinWish
extends MissionWish
## An at-win deed (spec §6.2): judged once, when the main objective is won (Rules.main_won) -- granted if its condition holds then, else
## failed -- and failed at once when the condition breaks first, where a break is final (a toll, a seen mark). params: "rule":
## "no_toll" (the Lantern's bell never tolled), "unseen" (the alarm never reached Local Emergency: UnseenObjective's own test) or
## "no_pursuer" (no one hunts the charge as he leaves: the director's pursuing() and seized(), added with the Lost Lamb's task).

var _rules: Rules
var _decided := false
var _ok := false
var _broken := false


## One rule's test: true when the condition is broken at this moment.
static func broken(rule: String, rules: Rules) -> bool:
	match rule:
		"no_toll":
			# The Lantern's toll, or the town's bell rung: the Tier 1 Lamb has a bell and no Lantern (A Silent Departure).
			return (rules.lantern != null and rules.lantern.tolled) \
				or (rules._crowd != null and rules._crowd.alarms != null and rules._crowd.alarms.bell_rung)
		"unseen":
			return UnseenObjective.is_lost(rules)
		"no_pursuer":
			var d := rules.director
			if d == null:
				return false
			return (d.has_method("pursuing") and bool(d.call("pursuing"))) or (d.has_method("seized") and bool(d.call("seized")))
	return false


## Rules whose break can be seen before the win, and is final: a toll rings once, the alarm only rises. A pursuit comes and goes: it is
## judged at the win alone.
static func final_break(rule: String) -> bool:
	return rule == "no_toll" or rule == "unseen"


func step(rules: Rules, _delta: float) -> void:
	if _decided or status != Status.PENDING:
		return
	if _rules == null:
		_rules = rules
		if not rules.main_won.is_connected(_on_main_won):
			rules.main_won.connect(_on_main_won)
	var rule := String(def.params.get("rule", ""))
	if final_break(rule) and broken(rule, rules):
		_decided = true
		_broken = true
	elif rules.main_done:
		_on_main_won()  # the win came without the signal being heard: judge it now


func _on_main_won() -> void:
	if _decided or _rules == null:
		return
	_decided = true
	_ok = not broken(String(def.params.get("rule", "")), _rules)
	_broken = not _ok


func _act(_rules_now: Rules) -> Status:
	if not _decided:
		return Status.PENDING
	return Status.DONE if _ok and not _broken else Status.FAILED


func release() -> void:
	if _rules != null and is_instance_valid(_rules) and _rules.main_won.is_connected(_on_main_won):
		_rules.main_won.disconnect(_on_main_won)
	super()


## Mission Talk: of Freedom from Fear, the investigator while he is there; `act` while he pursues and the acolyte is near before him.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	if String(def.params.get("rule", "")) != "no_pursuer" or not is_instance_valid(_rules):
		return
	var lamb := _rules.director as LambBoardDirector
	if lamb == null or not _talk_there(lamb.investigator):
		return
	var man := lamb.investigator as Person
	cast.put(&"investigator", man)
	var boy: Variant = lamb.acolyte()
	if status == Status.PENDING and lamb.pursuing() and _talk_there(boy) \
			and (boy as Person).ground_pos.distance_to(man.ground_pos) <= LambBoardDirector.TALK_CHASE:
		cast.now[&"act"] = true


## One plain reason line for a failed or unanswered wish (Wish Rework C15); "" once granted. Keyed by rule, worded per mission.
func why_not() -> String:
	if status == Status.DONE:
		return ""
	var failed := status == Status.FAILED or _broken
	var night := _mission if _mission != "" else def.mission_id  # the night's mission, not the wish's own home
	match String(def.params.get("rule", "")):
		"no_toll":
			if night == "warning":
				return "The bell tolled before the warnings were stopped" if failed else "The warnings were not stopped before the night ended"
			if night == "lost_lamb":
				return "The bell tolled before he was out" if failed else "He did not get out"
			return "The bell tolled first" if failed else "The night was not won before the bell"
		"no_pursuer":
			return "Someone was hunting him as he left" if failed else "He did not get out"
		"unseen":
			if night == "spoiled_harvest":
				return "The town rose in alarm first" if failed else "The reserve was not spoiled in time"
			if night == "warning":
				return "The alarm was raised" if failed else "The night ended before it was won unseen"
			if night == "lost_lamb":
				return "The town saw the god's hand" if failed else "He did not get out"
			return "The town rose in alarm first" if failed else "The night was not won unseen"
	return "It was not done"
