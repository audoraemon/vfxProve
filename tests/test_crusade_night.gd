extends RefCounted
## Crusade War Task 2 (spec §3.2, §4; CW3-CW8, CW17, CW-P2, CW-T2a-c): a besieged town's night is the crusade: draw, cards, def, look,
## bank, forfeit, the planning after every night kind, and the save left mid-crusade.

const FILE := "user://test_crusade_night_%s.cfg"


static func run(t) -> void:
	_draw(t)
	_cards(t)
	_def(t)
	_look(t)
	_bank_won(t)
	_bank_lost(t)
	_forfeit(t)
	_planning(t)
	_save_mid_crusade(t)
	_below_half(t)
	_win_untouched_notice(t)


static func _slot(aldermere := 198, capital := 385) -> GodSlot:
	var s := GodSlot.make(1, "ruin", 7)
	s.opened = PackedStringArray(["aldermere", "capital"])
	s.believers = {"aldermere": aldermere, "capital": capital}
	s.night = 6
	return s


static func _besiege(s: GodSlot, town: String) -> void:
	s.crusade_at[town] = s.night


static func _draw(t) -> void:
	var s := _slot()
	_besiege(s, "aldermere")
	t.check(GodNight.draw(s, "aldermere") == CrusadeBook.ID, "a besieged Aldermere draws the crusade")
	t.check(GodNight.draw(s, "capital") != CrusadeBook.ID and GodNight.draw(s, "capital") != "", "the Capital, not besieged, draws as usual")
	_besiege(s, "capital")
	t.check(GodNight.draw(s, "capital") == CrusadeBook.ID and GodNight.draw(s, "aldermere") == CrusadeBook.ID, "two besieged towns each draw their own crusade")
	var warned := _slot()
	warned.crusade_at["aldermere"] = warned.night + 2
	t.check(GodNight.draw(warned, "aldermere") != CrusadeBook.ID, "a warned (not yet besieged) town draws as usual")
	# A due Hunt first (CW5).
	var hunted := _slot()
	_besiege(hunted, "aldermere")
	_besiege(hunted, "capital")
	hunted.notice = 100
	t.check(GodNight.draw(hunted, "aldermere") == String(GodNight.hunt_for(hunted).id), "a due Hunt is drawn before the crusade")
	t.check(GodNight.draw(hunted, "capital") == "", "the besieged Capital draws '' while the Hunt waits")
	hunted.notice = 0
	t.check(GodNight.draw(hunted, "aldermere") == CrusadeBook.ID, "the night after the Hunt draws the crusade")
	# Awaken ignores a siege.
	var awake := _slot()
	awake.tier = 1
	awake.level = 10
	awake.divine_power = 0
	var before := Game.awaken_target(awake)
	_besiege(awake, "aldermere")
	t.check(Game.awaken_target(awake) == before, "Awaken's target is unchanged by a siege (%s)" % before)


static func _cards(t) -> void:
	var s := _slot()
	_besiege(s, "aldermere")
	var cards := MissionCards.cards(s, "aldermere")
	t.check(cards.size() == 1 and cards[0].id == CrusadeBook.ID and cards[0].crusade and not cards[0].raised and not cards[0].hunt, "a besieged town deals the crusade card alone")
	t.check(cards[0].tier == s.tier and cards[0].own_tier == s.tier, "the card shows the town's tier, not raised")
	t.check(MissionCards.cards(s, "capital").size() >= 1 and not MissionCards.cards(s, "capital")[0].crusade, "the Capital's cards are ordinary")
	_besiege(s, "capital")
	t.check(MissionCards.cards(s, "capital").size() == 1 and MissionCards.cards(s, "capital")[0].crusade, "both besieged: each its own crusade card")
	s.notice = 100
	var hunt_cards := MissionCards.cards(s, "aldermere")
	t.check(hunt_cards.size() == 1 and hunt_cards[0].hunt and MissionCards.cards(s, "capital").is_empty(), "a due Hunt is the only card; the Capital has none")


static func _def(t) -> void:
	var s := _slot(198, 385)
	_besiege(s, "capital")
	var def := GodNight.def_for(s, CrusadeBook.ID, "capital")
	t.check(def != null and def.city == CrusadeBook.FIELD, "the crusade def is on the War Field pocket")
	t.check(def.muster != null and def.muster.host == 231 and def.muster.crusade == 800 and def.muster.town == "capital", "its muster is the Capital's (H 231, C 800: %d, %d)" % [def.muster.host, def.muster.crusade])
	t.check(def.lantern == "", "no Lantern on the field")
	t.check(def.god_type == s.type and def.might_capacity == s.max_might(), "the god's type and Might are on the def")
	t.near(def.clock, CrusadeBook.DAWN + s.extra_clock(), 0.001, "dawn is 300 s plus the Faith clock")
	t.check(def.goal == "Drive the crusade from The Capital before dawn", "the goal names the town (%s)" % def.goal)
	var ald := GodNight.def_for(s, CrusadeBook.ID, "aldermere")
	t.check(ald.muster.host == 119 and ald.muster.crusade == 600, "Aldermere's muster: H 119, C 600 (%d, %d)" % [ald.muster.host, ald.muster.crusade])
	var other := GodNight.def_for(s, "crusade", "aldermere")
	t.check(other.muster != ald.muster and def.muster != null, "each def builds its own muster")
	s.veterans["aldermere"] = 5
	t.check(GodNight.def_for(s, CrusadeBook.ID, "aldermere").muster.veterans == 5, "the town's veterans are in the muster")
	t.check(MissionBook.get_mission(CrusadeBook.ID).id == CrusadeBook.ID, "MissionBook knows the crusade by id")
	t.check(MissionBook.is_dev(CrusadeBook.ID), "the crusade is dev-reachable, never on the board")
	var on_board := false
	for m in MissionBook.all():
		on_board = on_board or m.id == CrusadeBook.ID
	for m in MissionBook.dev_missions():
		on_board = on_board or m.id == CrusadeBook.ID
	t.check(not on_board, "the crusade is in neither all() nor dev_missions()")


static func _look(t) -> void:
	var day := 0
	var same := true
	var n := 400
	for night in n:
		var s := _slot()
		s.night = night
		s.last_town = "aldermere"
		var look := GodNight.look_for(s, CrusadeBook.ID)
		if look == Town.Look.DAY:
			day += 1
		same = same and GodNight.look_for(s, CrusadeBook.ID) == look and look == WarField.look_roll(s.seed, night, "aldermere")
	t.check(day >= n * 0.4 and day <= n * 0.6, "the crusade's look is DAY 40-60%% of nights (%d of %d)" % [day, n])
	t.check(same, "the look is stable per night and is WarField.look_roll")
	var a := _slot()
	var b := _slot()
	b.seed = 99
	var diff := false
	for night in 60:
		a.night = night
		b.night = night
		diff = diff or GodNight.look_for(a, CrusadeBook.ID) != GodNight.look_for(b, CrusadeBook.ID)
	t.check(diff, "another god's seed rolls another sequence")
	# last_town picks the roll: the Capital's differs from Aldermere's on some night, and equals WarField.look_roll for the Capital.
	var cap := _slot()
	var differs := false
	var cap_ok := true
	for night in 60:
		cap.night = night
		cap.last_town = "capital"
		var in_cap := GodNight.look_for(cap, CrusadeBook.ID)
		cap_ok = cap_ok and in_cap == WarField.look_roll(cap.seed, night, "capital")
		cap.last_town = "aldermere"
		differs = differs or in_cap != GodNight.look_for(cap, CrusadeBook.ID)
	t.check(cap_ok and differs, "look_for reads slot.last_town: the Capital's roll is its own")
	# An ordinary id keeps its old path: fixed values recorded from the branch before the crusade (seed 7, "warning"): DAY = 1, NIGHT = 2.
	var tier1 := _slot()
	var nights := [0, 3, 7, 11, 12, 20, 33, 41]
	var want := [1, 2, 2, 1, 2, 2, 2, 1]
	var got := []
	for night in nights:
		tier1.night = night
		got.append(int(GodNight.look_for(tier1, "warning")))
	t.check(got == want, "an ordinary id keeps its old look rolls (%s)" % [got])


static func _win(survivors: int) -> Dictionary:
	return {"crusade": {"won": true, "survivors": survivors, "reason": "broken"}}


static func _bank_won(t) -> void:
	var s := _slot()
	_besiege(s, "aldermere")
	s.in_night = CrusadeBook.ID
	s.in_night_tier = 1
	s.notice = 30
	s.last_mission = "keep_me"
	s.last_town = "aldermere"
	var bags := s.bags.duplicate(true)
	var faith := s.faith
	var night := s.night
	var r := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(["smite"]), _win(99))
	t.check(s.night == night + 1 and r.night == night + 1, "won: the night counts")
	t.check(s.in_night == "" and s.in_night_tier == 0, "won: in_night is cleared")
	t.check(r.crusade.won and r.crusade.faith == CrusadeBook.CRUSADE_FAITH * s.tier, "won: Faith is 20 x tier (%s)" % [r.crusade])
	t.check(s.faith == faith + CrusadeBook.CRUSADE_FAITH * s.tier + Conquest.bonus(s) and r.faith_total == s.faith, "won: Faith banked with the conquered bonus")
	t.check(r.divine_power == GodNight.MAIN_DP * s.tier, "won: Divine Power MAIN_DP x tier (%d)" % r.divine_power)
	t.check(s.notice == 30 and r.notice_change == 0, "won: the Notice is unchanged")
	t.check(s.last_mission == "keep_me" and s.bags == bags, "won: last_mission and the bags are left alone")
	t.check(Conquest.crusade_state(s, "aldermere") == "held" and Conquest.nights_to_crusade(s, "aldermere") == 5 and r.crusade.next_in == 5, "won: the town is held, the next crusade in 5")
	t.check(r.crusade.veterans == CrusadeMuster.veteran_cap("aldermere", 198) and int(s.veterans["aldermere"]) == r.crusade.veterans, "won: veterans capped at a third of the host (%d)" % r.crusade.veterans)
	t.check(s.believers["aldermere"] == 198 and r.crusade.percent == r.crusade.percent_before, "won: believers unchanged")
	t.check(int(s.carried.get("smite", 0)) == 1, "won: the abilities cast are carried")
	t.check(r.has("crusades_planned"), "won: the result lists the crusades planned")


static func _bank_lost(t) -> void:
	var s := _slot(220, 385)
	_besiege(s, "aldermere")
	s.in_night = CrusadeBook.ID
	s.last_town = "aldermere"
	s.veterans["aldermere"] = 4
	var dp := s.divine_power
	var faith := s.faith
	var r := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": false, "survivors": 0, "reason": "dawn"}})
	t.check(s.believers["aldermere"] == 110 and r.crusade.percent == 50 and r.crusade.percent_before == 100, "lost: the town falls to 50%% (%s)" % [r.crusade])
	t.check(not s.veterans.has("aldermere") and not s.crusade_at.has("aldermere"), "lost: veterans lost, no crusade stays planned")
	t.check(s.divine_power == dp and r.divine_power == 0 and r.crusade.faith == 0, "lost: no Divine Power, no crusade Faith")
	t.check(s.faith == faith + Conquest.bonus(s), "lost: only the conquered bonus pays (%d)" % (s.faith - faith))
	t.check(s.opened.has("capital"), "lost: opened towns stay open")
	t.check(r.crusade.next_in == -1 and s.in_night == "", "lost: nothing planned, in_night cleared")


static func _forfeit(t) -> void:
	var s := _slot(220, 385)
	_besiege(s, "aldermere")
	s.in_night = CrusadeBook.ID
	s.last_town = "aldermere"
	s.notice = 40
	s.last_mission = "keep_me"
	var night := s.night
	var host := CrusadeBook.muster_for(s, "aldermere")
	var chose := WarCaptains.choose(host.commander, Array(host.tools), host.host, host.crusade)
	var r := GodNight.forfeit(s)
	t.check(s.night == night + 1 and s.in_night == "" and s.believers["aldermere"] == 110, "forfeit mid-crusade: counted, cleared, the town at 50%")
	t.check(String((r.crusade.get("captains", {}) as Dictionary).get("line", "")) == String(chose.line) and String(chose.line).begins_with("Your captains"), "forfeit: Results can say what the captains chose (%s)" % chose.line)
	t.check(r.crusade.won == false and s.notice == 40 and s.last_mission == "keep_me", "forfeit: a loss, Notice and last_mission untouched")
	t.check(String(r.line) == GodNight.CRUSADE_ABANDONED % [night + 1, "Aldermere", 50] and String(r.line).contains("Aldermere falls to 50%"),
		"forfeit: the hub line says the crusade holds the field and what the town fell to (%s)" % r.line)
	# Once: the open night is gone, so the game's guard (in_night == "") finds nothing to forfeit again.
	t.check(s.in_night == "" and not Conquest.besieged(s, "aldermere"), "a second leave finds no open night and no siege")
	# A town already under the fall stays where it is, and the line says so.
	var low := _slot(80, 385)
	_besiege(low, "aldermere")
	low.in_night = CrusadeBook.ID
	low.last_town = "aldermere"
	var lr := GodNight.forfeit(low)
	t.check(low.believers["aldermere"] == 80 and String(lr.line).contains("Aldermere stays at 36%"), "a town under 50%% stays: the line says so (%s)" % lr.line)
	# A save left mid-crusade, opened by the game's load-time forfeit (Game.load_god).
	var file := "user://test_crusade_night_load.cfg"
	var left := _slot(220, 385)
	_besiege(left, "aldermere")
	left.in_night = CrusadeBook.ID
	left.last_town = "aldermere"
	left.veterans = {"aldermere": 20}
	t.check(left.write(file) == OK, "the mid-crusade slot is written")
	var got := Game.load_god(file)
	var ls: GodSlot = got[0]
	t.check(ls != null and ls.in_night == "" and ls.believers["aldermere"] == 110 and not ls.veterans.has("aldermere") and not Conquest.besieged(ls, "aldermere"),
		"opened, the slot is forfeited: the town at 50%, veterans lost, no siege")
	t.check(String(got[1]).contains("Aldermere falls to 50%") and String(got[1]).contains("the crusade holds the field"), "and the hub says so once (%s)" % got[1])
	t.check(String(Game.load_god(file)[1]) == "", "opened again, nothing more is charged")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var cap := _slot(220, 400)
	_besiege(cap, "capital")
	cap.last_town = "capital"
	cap.in_night = CrusadeBook.ID
	GodNight.forfeit(cap)
	t.check(cap.believers["capital"] == 214 and cap.believers["aldermere"] == 220, "forfeit in the Capital falls the Capital only")


static func _planning(t) -> void:
	var s := _slot(198, 0)
	t.check(s.crusade_at.is_empty(), "a fresh slot plans nothing")
	var r := GodNight.forfeit(_open(s, TierBook.missions(1)[0]))
	t.check(r.crusades_planned == PackedStringArray(["aldermere"]) and int(s.crusade_at["aldermere"]) == s.night + 2, "an ordinary forfeit plans a ready town's crusade (%s)" % [r.crusades_planned])
	var b := _slot(198, 0)
	var rb := GodNight.bank(b, TierBook.missions(1)[0], PackedStringArray(), {"descend": {}})
	t.check(rb.crusades_planned == PackedStringArray(["aldermere"]), "an ordinary bank plans it too")
	var rite := _slot(198, 0)
	var rr := GodNight.bank(rite, RiteBook.SAPLING, PackedStringArray(), {"won": false})
	t.check(rr.crusades_planned == PackedStringArray(["aldermere"]), "a rite's bank plans it as well")
	var rf := _slot(198, 0)
	rf.in_night = RiteBook.SAPLING
	t.check(GodNight.forfeit(rf).crusades_planned == PackedStringArray(["aldermere"]), "a rite's forfeit too")


static func _open(s: GodSlot, id: String) -> GodSlot:
	s.in_night = id
	return s


static func _save_mid_crusade(t) -> void:
	var s := _slot(220, 0)
	_besiege(s, "aldermere")
	s.in_night = CrusadeBook.ID
	s.in_night_tier = 1
	var file := FILE % "mid"
	s.write(file)
	var back := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(back != null and back.in_night == CrusadeBook.ID and Conquest.besieged(back, "aldermere"), "a save left mid-crusade reads as in_night crusade, still besieged")
	GodNight.forfeit(back)
	t.check(back.believers["aldermere"] == 110 and back.in_night == "", "loading it forfeits once: 50%, cleared")


static func _below_half(t) -> void:
	var s := _slot(40)
	_besiege(s, "aldermere")
	s.in_night = CrusadeBook.ID
	s.last_town = "aldermere"
	var r := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": false}})
	t.check(s.believers["aldermere"] == 40 and r.crusade.percent == r.crusade.percent_before, "a loss never raises a town below 50%")


static func _win_untouched_notice(t) -> void:
	var s := _slot(198)
	_besiege(s, "aldermere")
	s.last_town = "aldermere"
	s.notice = 99
	GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), _win(3))
	t.check(s.notice == 99 and not s.hunt_due(), "a crusade never fills the Notice into a Hunt")
