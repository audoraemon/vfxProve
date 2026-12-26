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
	_decided(t)
	_campaign(t)
	_with_unseen(t)
	_play(t)
	_settings(t)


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
	Kit._done(s)
	var w := Kit._world()
	_lose(w)
	_lose(w)
	t.check((w.rules as Rules).bonuses[0].check(w.rules) == Objective.Status.FAILED and _count(w.banners, SEEN) == 1, "lost at Local Emergency before the win: the SEEN banner once (%s)" % ", ".join(w.banners))
	Kit._done(w)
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
	t.check(Game.play_id("market_panic", "") == "" and Game.play_id("market_panic", "", true) == "market_panic"
			and Game.play_id("hide_faithful", "") == "" and Game.play_id("hide_faithful", "", true) == "hide_faithful"
			and Game.play_id("festival", "", true) == "" and Game.play_id("", "", true) == "", "--hidden: also the retired missions and the Hunts, nothing else")
	t.check(Game.play_id("tax_collector", "") == "tax_collector" and Game.play_id("warning", "capital") == "warning@capital", "a Tier 1 board id, in a city when given")
	t.check(Game.play_id("crusade", "") == "crusade" and Game.play_tier("crusade") == 1 and Game.play_files(PackedStringArray(["--play=crusade"])).save == Game.PLAY_SAVE, "--play=crusade starts Halcyon's crusade on the test save")
	t.check(Game.play_id("festival", "") == "" and Game.play_id("nonsense", "") == "" and Game.play_id("", "") == "", "anything but a Tier 1 board id or a new Tier 2 id starts nothing")
	for id in TierBook.missions(1):
		t.check(Game.play_id(id, "") == id, "--play=%s starts" % id)
		t.check(Game.play_tier(id) == 1, "--play=%s plays the Tier 1 keys and gauge" % id)
	# Tier 2 plan 1 (pre-flight S19): a new Tier 2 mission plays too, with its tier's keys and gauge, as the Tier 2 gate's bots do.
	for id in MissionBook.TIER2_NEW:
		t.check(Game.play_id(id, "") == id, "--play=%s (a new Tier 2 mission) starts" % id)
		t.check(Game.play_tier(id) == 2, "--play=%s plays the Tier 1 + 2 keys and the tier-2 gauge" % id)
	t.check(Game.play_might_tier(MissionBook.THREE_OMENS, "ruin", false, false) == 2, "play_might_tier: three_omens as ruin -> 2")
	t.check(Game.play_might_tier("tax_collector", "ruin", false, false) == 1, "play_might_tier: tax_collector -> 1")
	t.check(Game.play_might_tier("tax_collector", "", false, false) == 0, "play_might_tier: no --play type -> 0")
	t.check(Game.play_might_tier(MissionBook.THREE_OMENS, "ruin", true, false) == 0 and Game.play_might_tier(MissionBook.THREE_OMENS, "ruin", false, true) == 0,
		"play_might_tier: a campaign or endless night -> 0")
	# --all-powers (play tests, 2026-12-21): the god's whole path and the top tier's gauge, whatever the mission's tier.
	var every := PackedStringArray(["--play=crusade", "--all-powers"])
	t.check(Game.play_power_tier("crusade", PackedStringArray(["--play=crusade"])) == 1 and Game.play_power_tier(MissionBook.THREE_OMENS, PackedStringArray()) == 2,
		"play_power_tier: without --all-powers, the mission's tier")
	t.check(Game.play_power_tier("crusade", every) == GodTree.TIERS, "play_power_tier: --all-powers plays the top tier")
	for type: String in GodTree.RING:
		t.check(GodTree.keys_for(type, Game.play_power_tier("crusade", every)).size() == GodTree.TIERS * GodTree.PER_TIER, "--all-powers gives %s its whole path" % type)
	t.check(Game.play_wish_god("ruin", false, false) == "ruin" and Game.play_wish_god("", false, false) == "" and Game.play_wish_god("ruin", true, false) == ""
		and Game.play_wish_god("ruin", false, true) == "", "play_wish_god: --play=<mission> --god=ruin draws ruin's wishes; none in a campaign or Endless night (SP-11)")
	# SP-11 follow-up: the mission Game._build_mission() builds for a --play night carries the type (reverting the assignment fails this)
	for case: Array in [["ruin", false, false, "ruin"], ["veil", false, false, "veil"], ["", false, false, ""], ["ruin", true, false, ""], ["ruin", false, true, ""]]:
		var g := Game.new()
		g.save = SaveFile.new()
		g._play_id = "warning"
		g._play_type = case[0]
		g.mission_id = "warning"
		g._in_campaign = case[1]
		g._in_endless = case[2]
		var m: Mission = g._build_mission()
		t.check(m != null and m.wish_god == case[3], "_build_mission: play type '%s' (campaign %s, endless %s) gives wish_god '%s' (%s)" % [case[0], case[1], case[2], case[3], m.wish_god if m != null else "no mission"])
		if m != null:
			m.queue_free()
		g.free()
	t.check(MissionBook.three_omens().slots == 4 and GodTree.keys_for("ruin", Game.play_tier(MissionBook.THREE_OMENS)).size() == 4,
		"The Three Omens' play night drafts a type's four powers into its four slots")
	_play_muster(t)


## Crusade War 4 (Z2a): the muster a --play=crusade night's flags ask for. `--muster=capital` is the bench's Capital host (all its people), at any level, with the commander and the
## veterans kept; no flag at all leaves the mission as it stands.
static func _play_muster(t) -> void:
	var ask := func(flags: Array) -> CrusadeMuster:
		return Game.play_muster(PackedStringArray(["--play=crusade", "--god=ruin"] + flags))
	t.check(ask.call([]) == null and ask.call(["--all-powers"]) == null and ask.call(["--muster=nowhere"]) == null, "play_muster: no crusade flag, no muster of its own (the dev muster plays as before)")
	var bench := CrusadeMuster.make("capital", Conquest.population("capital"), 0, 7)
	var cap: CrusadeMuster = ask.call(["--muster=capital", "--crusade-level=7"])
	t.check(cap != null and cap.town == "capital" and cap.level == 7 and cap.host == bench.host and cap.crusade == bench.crusade and cap.units == bench.units and cap.tools == bench.tools
		and cap.commander == WarCommander.MARSHAL and cap.veterans == 0, "play_muster: --muster=capital --crusade-level=7 is the bench's Capital (%s)" % [[cap.town, cap.host, cap.crusade, cap.tools] if cap != null else null])
	t.check(cap != null and cap.crusade == 1000 and cap.host >= 230 and cap.host <= 250, "about 1000 against 230-250 (%s)" % [[cap.crusade, cap.host] if cap != null else null])
	var low: CrusadeMuster = ask.call(["--muster=capital"])
	t.check(low != null and low.town == "capital" and low.level == 1, "play_muster: the Capital at level 1 when no level is given")
	var full: CrusadeMuster = ask.call(["--muster=capital", "--crusade-level=7", "--commander=siege", "--veterans=6", "--named=3"])
	t.check(full != null and full.town == "capital" and full.commander == "siege" and full.veterans == 6 and full.named.size() == 3, "play_muster: the commander, the veterans and the named stay with the Capital")
	var dev: CrusadeMuster = ask.call(["--crusade-level=5", "--commander=zealot", "--veterans=4", "--named=2"])
	var was := CrusadeMuster.make(CrusadeDirector.DEV_TOWN, CrusadeDirector.DEV_BELIEVERS, 4, 5, -1, [{"id": 0, "kills": 2, "battles": 1}, {"id": 1, "kills": 14, "battles": 3}], "zealot")
	t.check(dev != null and dev.town == CrusadeDirector.DEV_TOWN and dev.units == was.units and dev.host == was.host and dev.crusade == was.crusade and dev.level == 5 and dev.commander == "zealot"
		and dev.named == was.named, "play_muster: without --muster the flags still muster Aldermere as before")


## The verdict is decided at the main win: after UNSEEN, Local Emergency in the wish-hold says nothing and flips nothing; a loss before the win stands.
static func _decided(t) -> void:
	var s := Kit._world()
	var rules: Rules = s.rules
	var unseen := rules.bonuses[0]
	rules.main_won.emit()
	_lose(s)
	t.check(unseen.check(rules) == Objective.Status.PENDING and _count(s.banners, SEEN) == 0 and _count(s.banners, "UNSEEN") == 1,
		"kept at the win: Local Emergency in the wish-hold flips nothing and says nothing (%s)" % ", ".join(s.banners))
	Kit._done(s)
	var u := Kit._world()
	var hook := HookStub.new()
	(u.rules as Rules).director = hook
	(u.rules as Rules).main_won.emit()
	hook.lost = true
	t.check((u.rules as Rules).bonuses[0].check(u.rules) == Objective.Status.PENDING and _count(u.banners, SEEN) == 0, "a hook that turns yes after the win changes nothing")
	(u.rules as Rules).director = u.d
	Kit._done(u)
	var v := Kit._world()
	_lose(v)
	(v.rules as Rules).main_won.emit()
	t.check((v.rules as Rules).bonuses[0].check(v.rules) == Objective.Status.FAILED and _count(v.banners, SEEN) == 1, "lost before the win: still lost, one banner")
	Kit._done(v)


## A --play run's settings go to its own file; --play beside --show or --mission stays on test files; --flow-test beats it.
static func _settings(t) -> void:
	var f := Game.play_files(PackedStringArray(["--play=warning"]))
	t.check(f.settings == Game.PLAY_SETTINGS and f.settings != Settings.PATH and String(f.settings).begins_with("user://test_"), "a play run writes settings to its own test file, never kak_settings.cfg")
	# The isolation itself: seed the play file, save a change through it, and the player's file is untouched.
	var before := FileAccess.get_file_as_bytes(Settings.PATH)
	t.check(Game.seed_play_settings() == OK or not FileAccess.file_exists(Settings.PATH), "the player's settings are copied once into the play file")
	var live := Settings.new().load_from(Game.PLAY_SETTINGS)
	live.music = 0.123
	live.save_to(Game.PLAY_SETTINGS)
	t.check(is_equal_approx(Settings.new().load_from(Game.PLAY_SETTINGS).music, 0.123), "a change saved through the play path lands in the play file")
	t.check(FileAccess.get_file_as_bytes(Settings.PATH) == before, "and the bytes of kak_settings.cfg are unchanged")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.PLAY_SETTINGS))
	t.check(Game.file_branch(PackedStringArray(["--play=warning", "--show=hub"])) == "play", "--play with --show stays on the play files")
	t.check(Game.file_branch(PackedStringArray(["--play=warning", "--mission=lost_lamb"])) == "play", "--play with --mission stays on the play files")
	t.check(Game.file_branch(PackedStringArray(["--play=warning", "--flow-test"])) == "flow" and Game.file_branch(PackedStringArray(["--show=hub"])) == "show"
		and Game.file_branch(PackedStringArray()) == "", "the branch order is flow, play, show")
	for args in [["--play=warning"], ["--play=warning", "--show=hub"], ["--play=warning", "--mission=lost_lamb"], ["--flow-test", "--play=warning"]]:
		var b := Game.file_branch(PackedStringArray(args))
		t.check(b != "", "every combination picks a test-file branch (%s)" % b)
