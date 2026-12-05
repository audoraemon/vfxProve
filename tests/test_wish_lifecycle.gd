extends RefCounted
## Wish Rework WR-3 (spec §6): the lifecycle (open, held, granted, failed, unanswered, lost), the ledger that pays a source id once,
## Descent.close() on the ascent, and the save's banked source ids. Review focus 2: a source id pays once across a re-check, a
## restart and a retry from the results; held keep wishes become granted only on an ascent; caught after the win loses held and
## granted alike.

const DT := 0.05
const Wishes := preload("res://tests/test_wishes.gd")


## A keep wish for the tests: held while `safe`, failed the moment it is not.
class KeepStub extends Wish:
	var safe := true
	var hurt := false

	func held() -> bool:
		return safe and not hurt

	func _act(_rules: Rules) -> Status:
		return Status.FAILED if hurt else Status.PENDING


static func run(t) -> void:
	_ledger_once(t)
	_close_ascent(t)
	_close_caught(t)
	_unanswered(t)
	_save_guard(t)
	_god_guard(t)
	_restart_same_ids(t)
	_state_names(t)
	_fix_round(t)


## A keep stub of the world's crowd, sourced as the night's.
static func _keep(s: Dictionary, id: String, d: Descent, seed_n := 3) -> KeepStub:
	var def := WishDef.make(id, "Keep " + id, &"prosperity", 10, KeepStub)
	def.keep = true
	var w := def.instance() as KeepStub
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	if not w.choose(s.crowd, s.town, rng, []):
		return null
	w.reward = d.reward(def.reward)
	w.heard_as(d.wish_seed, d.def.id)
	return w


static func _night(s: Dictionary) -> Descent:
	var d := Descent.new().setup(s.def, 7)
	d.attach(s.rules, s.d)
	d.release()
	return d


static func _ledger_once(t) -> void:
	var s := Wishes._world()
	var rules: Rules = s.rules
	var d := _night(s)
	var sign := Wishes._wish(s, "sign", 9)
	sign.reward = d.reward(sign.def.reward)
	sign.heard_as(d.wish_seed, d.def.id)
	d.wishes.assign([sign])
	d.attach(rules, s.d)
	rules.cast_made.emit(0, "doom", sign.wisher.ground_pos)
	for i in 4:
		rules.advance(DT)
	d.step(rules, DT)
	d.step(rules, DT)
	sign.check(rules)
	t.check(sign.status == Objective.Status.DONE and d.ledger.size() == 1, "a granted wish has one ledger entry after re-checks (%s)" % [d.ledger])
	var id := sign.source_id()
	t.check(id == "%d:%s:sign" % [7, d.def.id] and d.ledger.has(id) and String(d.ledger[id].state) == "granted"
		and int(d.ledger[id].reward) == sign.reward, "its source id is seed:mission:wish (%s)" % [id])
	rules.main_done = true
	rules.ascended = true
	d.close(rules)
	d.close(rules)
	var rep: Dictionary = d.report(rules).descend
	t.check(d.earned(rules) == d.main_reward() + sign.reward and int(rep.kept) == 1 and d.ledger.size() == 1,
		"earned() counts it once, after a double close and a report (%d, kept %s)" % [d.earned(rules), rep.kept])
	d.release()
	Wishes._done(s)


static func _close_ascent(t) -> void:
	var s := Wishes._world()
	var rules: Rules = s.rules
	var d := _night(s)
	var held := _keep(s, "held_one", d, 3)
	var loose := _keep(s, "loose_one", d, 5)
	loose.safe = false
	d.wishes.assign([held, loose])
	d.attach(rules, s.d)
	rules.main_done = true
	rules.advance(DT)
	t.check(held.status == Objective.Status.PENDING and held.held() and not d.ledger.has(held.source_id()),
		"a held keep wish is not granted before the ascent")
	t.check(d.held_count() == 1 and d.earned(rules) == d.main_reward(), "held_count 1; earned is the main's only (%d)" % [d.earned(rules)])
	rules.ascended = true
	d.close(rules)
	t.check(held.status == Objective.Status.DONE and held.wisher.profile.faith == CitizenProfile.Faith.BELIEVER
		and String(d.ledger[held.source_id()].state) == "granted", "close() on the ascent grants the held wish: a Believer, in the ledger")
	t.check(loose.status == Objective.Status.PENDING and not d.ledger.has(loose.source_id()), "an unheld one stays open")
	var rep: Dictionary = d.report(rules).descend
	var rows: Array = rep.wishes
	t.check(d.earned(rules) == d.main_reward() + held.reward and int(rep.kept) == 1 and String(rows[0].state) == "granted"
		and String(rows[1].state) == "unanswered", "it pays and counts as kept; the unheld pays nothing and reads unanswered (%s)" % [rows])
	d.close(rules)
	t.check(d.earned(rules) == d.main_reward() + held.reward, "close() twice pays once")
	d.release()
	Wishes._done(s)


static func _close_caught(t) -> void:
	var s := Wishes._world()
	var rules: Rules = s.rules
	var d := _night(s)
	var held := _keep(s, "held_two", d, 3)
	var sign := Wishes._wish(s, "sign", 9)
	sign.reward = d.reward(sign.def.reward)
	sign.heard_as(d.wish_seed, d.def.id)
	d.wishes.assign([held, sign])
	d.attach(rules, s.d)
	rules.cast_made.emit(0, "doom", sign.wisher.ground_pos)
	rules.main_done = true
	for i in 4:
		rules.advance(DT)
	rules.caught = "dawn"
	d.close(rules)
	var rep: Dictionary = d.report(rules).descend
	var rows: Array = rep.wishes
	t.check(held.status == Objective.Status.PENDING and sign.status == Objective.Status.DONE, "caught: close() grants no held wish")
	t.check(bool(rows[0].lost) and String(rows[0].state) == "lost" and bool(rows[1].lost) and String(rows[1].state) == "granted",
		"caught after the win: held and granted both report lost (%s)" % [rows])
	t.check(int(rep.kept) == 0 and String(rep.lost_text) == Descent.LOST_DAWN and d.earned(rules) == d.main_reward(),
		"kept 0, lost_text as today, the main's believers only (%s, %d)" % [rep.lost_text, d.earned(rules)])
	d.release()
	Wishes._done(s)


static func _unanswered(t) -> void:
	var s := Wishes._world()
	var rules: Rules = s.rules
	var d := _night(s)
	var sign := Wishes._wish(s, "sign", 9)
	sign.reward = d.reward(sign.def.reward)
	sign.heard_as(d.wish_seed, d.def.id)
	d.wishes.assign([sign])
	d.attach(rules, s.d)
	rules.advance(DT)
	rules.main_done = true
	rules.ascended = true
	d.close(rules)
	var rep: Dictionary = d.report(rules).descend
	var row: Dictionary = (rep.wishes as Array)[0]
	t.check(String(row.state) == "unanswered" and not bool(row.lost) and int(rep.kept) == 0 and String(row.type) == "Devotion",
		"a deed still pending at the end reports unanswered, with its type (%s)" % [row])
	t.check(d.earned(rules) == d.main_reward(), "and pays nothing")
	var rows := ResultsScreen.descend_rows({"descend": rep, "goal": {"label": "Goal"}})
	t.check(String((rows[1] as Array)[2]) == "open", "the results row stays a plain 'open' box for it (%s)" % [rows[1]])
	d.release()
	Wishes._done(s)


## DescendState keeps the last BANKED_LIMIT source ids and banks each once.
static func _save_guard(t) -> void:
	var st := DescendState.new()
	var out := {"main": true, "main_time": 100.0, "earned": 25, "kept": 1, "sources": [{"id": "7:warning:sign", "reward": 15}]}
	st.bank("warning", out.duplicate(true))
	t.check(st.believers == 25 and st.banked_wishes.has("7:warning:sign"), "the first bank pays all (%d)" % st.believers)
	var again := st.bank("warning", out.duplicate(true))
	t.check(st.believers == 35 and int(again.believers) == 10 and st.banked_wishes.size() == 1,
		"banking the same source id again adds the wish's believers once (%d)" % st.believers)
	t.check(st.most_wishes.get("warning", 0) == 1, "the most-wishes best is not raised by a replay")
	var cfg := ConfigFile.new()
	st.write(cfg)
	var read := DescendState.read(cfg)
	t.check(read.banked_wishes == st.banked_wishes, "the banked ids are saved and loaded (%s)" % [read.banked_wishes])
	for i in DescendState.BANKED_LIMIT + 6:
		st.bank("warning", {"main": true, "earned": 5, "kept": 1, "sources": [{"id": "x:%d" % i, "reward": 5}]})
	t.check(st.banked_wishes.size() == DescendState.BANKED_LIMIT and st.banked_wishes[st.banked_wishes.size() - 1] == "x:%d" % (DescendState.BANKED_LIMIT + 5),
		"only the last %d are kept (%d)" % [DescendState.BANKED_LIMIT, st.banked_wishes.size()])
	var plain := DescendState.new()
	plain.bank("warning", {"main": true, "earned": 10, "kept": 1})
	t.check(plain.believers == 10 and plain.banked_wishes.is_empty(), "an outcome with no sources banks as before")


## The same guard on the god's file: Divine Power and Faith once.
static func _god_guard(t) -> void:
	var g := GodSlot.make(1, "ruin", 3)
	var out := {"won": true, "descend": {"tier": 1, "main": true, "kept": 1, "earned": 25, "main_time": 100.0,
		"sources": [{"id": "9:warning:sign", "reward": 15}]}}
	var first := GodNight.bank(g, "warning", PackedStringArray(["smite"]), out.duplicate(true))
	var second := GodNight.bank(g, "warning", PackedStringArray(["smite"]), out.duplicate(true))
	t.check(int(first.divine_power) == GodNight.MAIN_DP + GodNight.WISH_DP and int(second.divine_power) == GodNight.MAIN_DP,
		"the god's Divine Power for a wish is paid once (%d then %d)" % [first.divine_power, second.divine_power])
	t.check(int(first.believers) == 25 and int(second.believers) == 10 and g.banked_wishes.size() == 1,
		"and its believers (%d then %d)" % [first.believers, second.believers])
	var path := "user://test_wish_lifecycle_god.cfg"
	g.write(path)
	var read := GodSlot.read(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	t.check(read != null and read.banked_wishes == g.banked_wishes, "the god's banked ids are saved and loaded")


static func _restart_same_ids(t) -> void:
	var s := Wishes._world()
	var seed_a := Descent.seed_for(3, "warning")
	var one := Descent.new().setup(s.def, seed_a)
	one.hear(s.crowd, s.town)
	var two := Descent.new().setup(s.def, seed_a)
	two.hear(s.crowd, s.town)
	var next := Descent.new().setup(s.def, Descent.seed_for(4, "warning"))
	next.hear(s.crowd, s.town)
	var ids := func(d: Descent) -> Array:
		var out := []
		for w in d.wishes:
			out.append(w.source_id())
		return out
	t.check(not ids.call(one).is_empty() and ids.call(one) == ids.call(two), "an R restart hears the same source ids (%s)" % [ids.call(one)])
	var shared := false
	for id in ids.call(next):
		shared = shared or ids.call(one).has(id)
	t.check(not shared, "night + 1 hears new ones (%s vs %s)" % [ids.call(next), ids.call(one)])
	Wishes._done(s)


static func _state_names(t) -> void:
	t.check(Wish.state_name(Objective.Status.PENDING) == "open" and Wish.state_name(Objective.Status.PENDING, true) == "held"
		and Wish.state_name(Objective.Status.DONE) == "granted" and Wish.state_name(Objective.Status.FAILED) == "failed",
		"state_name: open, held, granted, failed")
	var def := WishDef.make("x", "Words", &"salvation", 10, Wish)
	t.check(def.label() == "Words" and not def.keep and not def.at_win and def.title == "" and def.mission_id == "", "a plain def has no title, keep or at_win")
	def.title = "Unheard Omen"
	t.check(def.label() == "Unheard Omen", "label() prefers the title")


## WR-4 fix round (C12): eviction and old saves on both files, the results show what was paid, a held wish on a night with no ascent is lost.
static func _fix_round(t) -> void:
	# the god's file keeps the last 64 and round-trips; an old file without the key loads with none
	var g := GodSlot.make(1, "ruin", 3)
	for i in DescendState.BANKED_LIMIT + 5:
		var out := {"won": true, "descend": {"tier": 1, "main": true, "kept": 1, "earned": 15, "main_time": 100.0,
			"sources": [{"id": "g:%d" % i, "reward": 5}]}}
		GodNight.bank(g, "warning", PackedStringArray(["smite"]), out)
	t.check(g.banked_wishes.size() == DescendState.BANKED_LIMIT and g.banked_wishes[0] == "g:5" and g.banked_wishes.has("g:%d" % (DescendState.BANKED_LIMIT + 4)),
		"the god's file keeps the last %d ids, the oldest gone (%d, first %s)" % [DescendState.BANKED_LIMIT, g.banked_wishes.size(), g.banked_wishes[0]])
	var path := "user://test_wish_lifecycle_old.cfg"
	g.write(path)
	var cfg := ConfigFile.new()
	cfg.load(path)
	for sec in cfg.get_sections():
		if cfg.has_section_key(sec, "banked_wishes"):
			cfg.erase_section_key(sec, "banked_wishes")
	cfg.save(path)
	var old := GodSlot.read(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	t.check(old != null and old.banked_wishes.is_empty(), "an old god file with no banked_wishes loads with none")
	var plain := DescendState.read(ConfigFile.new())
	t.check(plain != null and plain.banked_wishes.is_empty(), "an old save with no banked_wishes loads with none")
	# the results block shows what was paid
	var out2 := {"won": true, "descend": {"tier": 1, "main": true, "kept": 1, "earned": 25, "main_time": 100.0,
		"sources": [{"id": "r:1", "reward": 15}]}}
	var god := GodSlot.make(1, "ruin", 3)
	GodNight.bank(god, "warning", PackedStringArray(["smite"]), out2)
	t.check(int(out2.descend.earned) == 25 and int(out2.descend.kept) == 1, "a first bank shows what the night earned")
	var again := {"won": true, "descend": {"tier": 1, "main": true, "kept": 1, "earned": 25, "main_time": 100.0,
		"sources": [{"id": "r:1", "reward": 15}]}}
	GodNight.bank(god, "warning", PackedStringArray(["smite"]), again)
	t.check(int(again.descend.earned) == 10 and int(again.descend.kept) == 0, "a replay's results block shows the filtered earned and kept (%s)" % [again.descend])
	var st := DescendState.new()
	var o3 := {"main": true, "main_time": 100.0, "earned": 25, "kept": 1, "sources": [{"id": "d:1", "reward": 15}]}
	st.bank("warning", o3.duplicate(true))
	var o4 := o3.duplicate(true)
	st.bank("warning", o4)
	t.check(int(o4.earned) == 10 and int(o4.kept) == 0, "DescendState.bank() writes the paid amounts into its outcome too")
	# a held keep wish on a night with no ascent is lost, never "held"
	var s := Wishes._world()
	var rules: Rules = s.rules
	var d := _night(s)
	var held := _keep(s, "held_three", d, 3)
	d.wishes.assign([held])
	d.attach(rules, s.d)
	rules.main_done = true
	rules.caught = "dawn"
	var rows: Array = d.report(rules).descend.wishes
	t.check(String(rows[0].state) == "lost" and bool(rows[0].lost), "caught after the win: the held wish reads lost (%s)" % [rows[0]])
	var rows2 := ResultsScreen.descend_rows({"descend": d.report(rules).descend, "goal": {"label": "Goal"}})
	t.check(String((rows2[1] as Array)[2]) == "lost", "and the results row says lost (%s)" % [rows2[1]])
	d.release()
	Wishes._done(s)
