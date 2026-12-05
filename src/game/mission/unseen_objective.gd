class_name UnseenObjective
extends Objective
## The shared Unseen reward of the Tier 1 board (v0.08 for the Warning; Tier 1 rework G7 for all five): the town never reaches Local Emergency.
## The alarm's stage only rises, so once it has the mark is lost for good. A director may add its own reason through an optional
## `unseen_lost() -> bool` (a delivered report in Prayers): it is OR'd into the rule, so a director with none (the Warning) is unchanged.
##
## On a board night it also speaks: the banner UNSEEN once at the win while the mark is kept, and "SEEN - THE UNSEEN MARK IS LOST" once when it
## first fails. The results show the one mark: the existing bonus row, labelled "Unseen", ticked or crossed. A campaign night (the Omen's
## Unseen, for its DP) has no banners and reads as it always did. Banners move nobody, so no reference row can change.

const WIN_BANNER := "UNSEEN"
const LOST_BANNER := "SEEN - THE UNSEEN MARK IS LOST"

var _rules: Rules = null
var _lost_said := false
var _win_said := false
## The verdict at the main win (board nights): once it is set, the wish-hold phase cannot flip the mark either way and says nothing more.
var _decided := false
var _decided_lost := false


func _init() -> void:
	label = "Unseen"
	reason = "unseen"


func begin(rules: Rules) -> void:
	if rules.mission == null or rules.mission.tier_floor < 0:
		return  # not a board night
	_rules = rules
	if not rules.main_won.is_connected(_on_main_won):
		rules.main_won.connect(_on_main_won)
	var crowd := rules.crowd()
	if is_instance_valid(crowd) and not crowd.alarms.stage_changed.is_connected(_on_stage):
		crowd.alarms.stage_changed.connect(_on_stage)


func check(rules: Rules) -> Status:
	if _decided:
		return Status.FAILED if _decided_lost else Status.PENDING
	if _lost(rules):
		_say_lost()
		return Status.FAILED
	return Status.PENDING


## The rule: Local Emergency reached, or the director's own reason.
func _lost(rules: Rules) -> bool:
	return is_lost(rules)


## The rule as a shared test (AtWinWish `unseen` reads it too).
static func is_lost(rules: Rules) -> bool:
	var crowd := rules.crowd()
	if is_instance_valid(crowd) and crowd.alarms.stage >= AlarmManager.Stage.LOCAL_EMERGENCY:
		return true
	return rules.director != null and rules.director.has_method("unseen_lost") and bool(rules.director.call("unseen_lost"))


func _on_stage(stage: AlarmManager.Stage, _why: String) -> void:
	if _decided:
		return
	if stage >= AlarmManager.Stage.LOCAL_EMERGENCY:
		_say_lost()


func _on_main_won() -> void:
	if _rules == null or _decided:
		return
	_decided = true
	_decided_lost = _lost(_rules)
	if _decided_lost:
		_say_lost()
		return
	_win_said = true
	_rules.banner.emit(WIN_BANNER)


func _say_lost() -> void:
	if _rules == null or _lost_said:
		return
	_lost_said = true
	_rules.banner.emit(LOST_BANNER)
