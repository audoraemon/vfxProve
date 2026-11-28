extends RefCounted
## Tier 1 rework groundwork G7: the shared Unseen reward (UnseenObjective's two banners, the unseen_lost() hook, TierBook.with_unseen()) and the
## --play launcher's paths (Game.play_files(), Game.play_id()): a play run never touches kak_save.cfg.

const Kit := preload("res://tests/test_starfall.gd")
const SEEN := "SEEN - THE UNSEEN MARK IS LOST"


## A director with the optional hook a mission adds (a delivered report in Prayers).
class HookStub extends MissionDirector:
	var lost := false

	func unseen_lost() -> bool:
		return lost


static func run(t) -> void:
	_banners(t)
	_hook(t)
	_campaign(t)
	_with_unseen(t)
	_play(t)


static func _lose(s: Dictionary) -> void:
	var crowd: Crowd = s.crowd
	for i in AlarmManager.LOCAL_EVENTS:
		crowd.alarms.incident(TownLayout.MARKET_SQUARE.get_center())
	crowd.alarms.update(crowd.alarm, 0, 0.0)


static func _count(list: Array, text: String) -> int:
	return list.count(text)


## Kept at the win: UNSEEN, once. Lost: the SEEN banner once, and no UNSEEN after.
static func _banners(t) -> void:
	var s := Kit._world()
	var rules: Rules = s.rules
	var banners: Array = s.banners
	var unseen := rules.bonuses[0]
	t.check(unseen is UnseenObjective and unseen.label == "Unseen" and unseen.check(rules) == Objective.Status.PENDING, "the board Warning's bonus is Unseen, pending")
	rules.main_won.emit()
	rules.main_won.emit()
	t.check(_count(banners, "UNSEEN") == 1 and _count(banners, SEEN) == 0, "kept at the win: one UNSEEN banner (%s)" % ", ".join(banners))
	var r := rules.result()
	t.check(r.bonuses == [{"label": "Unseen", "earned": false}], "the results row is the one Unseen mark (earned only on a win: %s)" % str(r.bonuses))
	_lose(s)
	_lose(s)
	t.check(unseen.check(rules) == Objective.Status.FAILED and _count(banners, SEEN) == 1, "lost at Local Emergency: the SEEN banner once (%s)" % ", ".join(banners))
	Kit._done(s)
	var u := Kit._world()
	_lose(u)
	(u.rules as Rules).main_won.emit()
	t.check(_count(u.banners, SEEN) == 1 and _count(u.banners, "UNSEEN") == 0, "lost before the win: no UNSEEN at the win")
	Kit._done(u)


## A director's unseen_lost() is OR'd into the rule; with no hook the rule is the Warning's own.
static func _hook(t) -> void:
	var s := Kit._world()
	var rules: Rules = s.rules
	var unseen := rules.bonuses[0]
	var plain := MissionDirector.new()
	rules.director = plain
	t.check(unseen.check(rules) == Objective.Status.PENDING, "a director with no hook leaves the rule alone")
	var hook := HookStub.new()
	rules.director = hook
	t.check(unseen.check(rules) == Objective.Status.PENDING, "a hook that says no leaves it pending")
	hook.lost = true
	t.check(unseen.check(rules) == Objective.Status.FAILED and unseen.check(rules) == Objective.Status.FAILED and _count(s.banners, SEEN) == 1,
		"a hook that says yes loses the mark, with one banner")
	rules.director = s.d
	Kit._done(s)


## A campaign night's Unseen (the Omen) has no banners: only a board night's has.
static func _campaign(t) -> void:
	var def := MissionBook.warning()
	var u := def.bonuses()[0] as UnseenObjective
	t.check(u != null and u._rules == null, "an objective that has not begun on a board night connects nothing")


static func _with_unseen(t) -> void:
	var w := TierBook.board("warning")
	t.check(w.bonuses().size() == 1 and w.bonuses()[0] is UnseenObjective, "the Warning's board def carries the shared Unseen (through with_unseen)")
	for id in TierBook.missions(1):
		var m := TierBook.board(id)
		TierBook.with_unseen(m)
		TierBook.with_unseen(m)
		var n := 0
		for b in m.bonuses():
			n += 1 if b is UnseenObjective else 0
		t.check(n == 1, "%s: with_unseen adds the mark once, however often it is called" % id)
	var keep := TierBook.board("festival")
	keep.make_bonuses = func() -> Array[Objective]:
		var out: Array[Objective] = [Objective.new()]
		return out
	TierBook.with_unseen(keep)
	t.check(keep.bonuses().size() == 2 and keep.bonuses()[0].label == "" and keep.bonuses()[1] is UnseenObjective, "a mission's own bonuses stay, the mark after them")


static func _play(t) -> void:
	t.check(Game.play_files(PackedStringArray(["--dev"])).is_empty(), "no --play, no play files")
	var f := Game.play_files(PackedStringArray(["--play=warning", "--god=veil"]))
	t.check(f.save == Game.PLAY_SAVE and f.save != SaveFile.PATH and f.save.begins_with("user://test_"), "a play run saves to its own test file, never kak_save.cfg")
	t.check(f.god != GodSlot.PATH_BASE and String(f.god).begins_with("user://test_"), "and keeps its gods apart too")
	t.check(Game.play_id("tax_collector", "") == "tax_collector" and Game.play_id("warning", "capital") == "warning@capital", "a Tier 1 board id, in a city when given")
	t.check(Game.play_id("festival", "") == "" and Game.play_id("nonsense", "") == "" and Game.play_id("", "") == "", "anything but a Tier 1 board id starts nothing")
	for id in TierBook.missions(1):
		t.check(Game.play_id(id, "") == id, "--play=%s starts" % id)
