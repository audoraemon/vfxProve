extends RefCounted
## Crusade War Task 1 (spec §3.1, §4; CW1, CW2, CW4, CW6, CW7, CW-P1): the crusade timer, hold, fall, the Faith bonus, the save.

const FILE := "user://test_crusade_plan_%s.cfg"


static func run(t) -> void:
	_plan(t)
	_states(t)
	_hold(t)
	_fall(t)
	_bonus(t)
	_save(t)
	_odd_saves(t)


static func _slot(aldermere := 0, capital := 0) -> GodSlot:
	var s := GodSlot.make(1, "ruin", 7)
	s.opened = PackedStringArray(["aldermere", "capital"])
	s.believers = {"aldermere": aldermere, "capital": capital}
	return s


static func _plan(t) -> void:
	var s := _slot(198)
	t.check(Conquest.crusade_ready(s, "aldermere"), "198 of 220 is 90%: ready")
	t.check(Conquest.plan_crusades(s) == PackedStringArray(["aldermere"]), "plan_crusades plans Aldermere")
	t.check(int(s.crusade_at["aldermere"]) == s.night + 2, "the crusade arrives night + 2 (%s)" % [s.crusade_at])
	t.check(Conquest.plan_crusades(s).is_empty(), "a planned crusade is not planned twice")
	var low := _slot(197)
	t.check(not Conquest.crusade_ready(low, "aldermere"), "197 of 220 is 89%: not ready")
	t.check(Conquest.plan_crusades(low).is_empty() and low.crusade_at.is_empty(), "89% plans nothing")
	# Far-off crusade (after a win: 5 nights) is called off below 90%; inside the warning it stays.
	var far := _slot(198)
	far.crusade_at = {"aldermere": far.night + 5}
	far.believers["aldermere"] = 100
	Conquest.plan_crusades(far)
	t.check(not far.crusade_at.has("aldermere"), "a far-off crusade is called off below 90%")
	var near := _slot(198)
	near.crusade_at = {"aldermere": near.night + 2}
	near.believers["aldermere"] = 100
	Conquest.plan_crusades(near)
	t.check(near.crusade_at.has("aldermere"), "a crusade inside the warning is never withdrawn")
	var both := _slot(198, 385)
	t.check(Conquest.plan_crusades(both).size() == 2, "two ready towns are both planned")


static func _states(t) -> void:
	var s := _slot(198)
	t.check(Conquest.crusade_state(s, "aldermere") == "", "no crusade planned: state empty")
	t.check(Conquest.nights_to_crusade(s, "aldermere") == -1 and not Conquest.besieged(s, "aldermere"), "none planned: -1, not besieged")
	s.crusade_at = {"aldermere": 5}
	s.night = 0
	t.check(Conquest.crusade_state(s, "aldermere") == "held" and Conquest.nights_to_crusade(s, "aldermere") == 5, "5 nights out: held")
	s.night = 3
	t.check(Conquest.crusade_state(s, "aldermere") == "warned" and Conquest.nights_to_crusade(s, "aldermere") == 2, "2 nights out: warned")
	s.night = 4
	t.check(Conquest.crusade_state(s, "aldermere") == "warned", "1 night out: warned")
	s.night = 5
	t.check(Conquest.crusade_state(s, "aldermere") == "besieged" and Conquest.besieged(s, "aldermere"), "0 nights left: besieged")
	s.night = 9
	t.check(Conquest.besieged(s, "aldermere") and Conquest.nights_to_crusade(s, "aldermere") == 0, "nights played elsewhere still count: stays besieged")


static func _hold(t) -> void:
	var s := _slot(198)
	s.night = 7
	s.crusade_at = {"aldermere": 7}
	var cap := CrusadeMuster.veteran_cap("aldermere", 198)
	var r := Conquest.hold(s, "aldermere", 99)
	t.check(int(s.crusade_at["aldermere"]) == 12 and r.next_in == 5, "hold: the next crusade is 5 nights out (%s)" % [r])
	t.check(int(s.veterans["aldermere"]) == cap and cap == 39, "hold: veterans capped at a third of the host (%d, cap %d)" % [int(s.veterans["aldermere"]), cap])
	Conquest.hold(s, "aldermere", 4)
	t.check(int(s.veterans["aldermere"]) == 4, "hold keeps the survivors under the cap")
	t.check(Conquest.hold(s, "nowhere", 3).is_empty(), "hold on an unknown town does nothing")


static func _fall(t) -> void:
	var s := _slot(220, 400)
	s.crusade_at = {"aldermere": 0}
	s.veterans = {"aldermere": 5}
	var r := Conquest.fall(s, "aldermere")
	t.check(s.believers["aldermere"] == 110 and r.percent == 50, "fall: Aldermere to 50%% (%s)" % [r])
	t.check(not s.veterans.has("aldermere") and not s.crusade_at.has("aldermere"), "fall clears veterans and the timer")
	t.check(s.opened.has("capital") and s.believers["capital"] == 400, "opened towns stay open; the other town is untouched")
	var low := _slot(40)
	Conquest.fall(low, "aldermere")
	t.check(low.believers["aldermere"] == 40, "fall never raises a town already lower (%d)" % low.believers["aldermere"])
	var cap := _slot(0, 427)
	Conquest.fall(cap, "capital")
	t.check(cap.believers["capital"] == 214 and Conquest.percent_of(cap, "capital") == 50, "fall on the Capital: ceil(427 x 50%%) = 214, shown as 50%% (%d)" % cap.believers["capital"])
	t.check(Conquest.fall(s, "nowhere").is_empty(), "fall on an unknown town does nothing")


static func _bonus(t) -> void:
	var s := _slot(220, 0)
	t.check(Conquest.bonus(s) == Conquest.CONQUER_FAITH and Conquest.conquered_towns(s) == PackedStringArray(["aldermere"]), "a 100% town pays")
	s.crusade_at = {"aldermere": s.night + 2}
	t.check(Conquest.bonus(s) == Conquest.CONQUER_FAITH, "a warned town still pays (CW4 only skips a besieged one)")
	s.crusade_at = {"aldermere": s.night}
	t.check(Conquest.bonus(s) == 0 and Conquest.conquered_towns(s).is_empty(), "a besieged 100% town pays no Faith (CW4)")


static func _save(t) -> void:
	var s := _slot(198, 385)
	s.crusade_at = {"aldermere": 9, "capital": 12}
	s.veterans = {"aldermere": 7}
	var file := FILE % "trip"
	t.check(s.write(file) == OK, "the slot writes")
	var back := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(back != null and back.crusade_at == s.crusade_at and back.veterans == s.veterans, "crusade_at and veterans round-trip (%s %s)" % [back.crusade_at, back.veterans])
	var fresh := GodSlot.make(1, "ruin", 7)
	t.check(fresh.write(file) == OK, "an empty slot writes")
	var cfg := ConfigFile.new()
	cfg.load(file)
	t.check(cfg.has_section_key(GodSlot.SECTION, "crusade_at") and cfg.has_section_key(GodSlot.SECTION, "veterans"), "write always writes both keys")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


static func _read_with(tag: String, pairs: Dictionary) -> GodSlot:
	var file := FILE % tag
	var cfg := ConfigFile.new()
	for k: String in pairs:
		cfg.set_value(GodSlot.SECTION, k, pairs[k])
	cfg.save(file)
	var s := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	return s


static func _odd_saves(t) -> void:
	var old := _read_with("old", {"type": "ruin"})
	t.check(old != null and old.crusade_at.is_empty() and old.veterans.is_empty(), "an old save (no keys) loads empty")
	var odd := _read_with("odd", {"type": "ruin", "crusade_at": {"nowhere": 4, "aldermere": "soon", "capital": 6}, "veterans": {"nowhere": 3, "aldermere": "many"}})
	t.check(odd.crusade_at == {"capital": 6}, "an unknown town and a string count are dropped from crusade_at (%s)" % [odd.crusade_at])
	t.check(odd.veterans.is_empty(), "an unknown town and a string count are dropped from veterans (%s)" % [odd.veterans])
	var big := _read_with("big", {"type": "ruin", "crusade_at": 3, "veterans": {"aldermere": 99, "capital": -4}})
	t.check(big.crusade_at.is_empty(), "a crusade_at that is not a dictionary is ignored")
	t.check(big.veterans["aldermere"] == CrusadeMuster.veteran_cap("aldermere") and not big.veterans.has("capital"), "veterans clamp to the cap, a negative one is dropped (%s)" % [big.veterans])
	var past := _read_with("past", {"type": "ruin", "night": 10, "crusade_at": {"aldermere": 3}})
	t.check(Conquest.besieged(past, "aldermere"), "a crusade_at in the past: besieged stays besieged")
