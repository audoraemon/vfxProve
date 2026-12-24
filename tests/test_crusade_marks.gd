extends RefCounted
## Crusade War 2 Task 1 (spec §5; CW2-12 to CW2-17): the saved marks of a crusade (crusades, trophies, relics), the fallen's cost,
## banners, relics, and what the bank and the forfeit write (Crusade War 4: no Faith for works). Files are user://test_* only.

const FILE := "user://test_crusade_marks_%s.cfg"


static func run(t) -> void:
	_round_trip(t)
	_old_and_odd_saves(t)
	_fallen_cost(t)
	_banners_and_relics(t)
	_bank_win(t)
	_bank_floor_and_loss(t)
	_forfeit(t)
	_review(t)
	_def(t)


static func _slot(aldermere := 198, capital := 0) -> GodSlot:
	var s := GodSlot.make(1, "ruin", 7)
	s.opened = PackedStringArray(["aldermere", "capital"])
	s.believers = {"aldermere": aldermere, "capital": capital}
	s.night = 6
	s.last_town = "aldermere"
	s.crusade_at = {"aldermere": 6}
	return s


static func _won(extra := {}) -> Dictionary:
	var c := {"won": true, "survivors": 20, "fallen": 0, "banners": 0, "champion_felled": false, "champion": 0, "captains": {}}
	c.merge(extra, true)
	return {"crusade": c}


static func _round_trip(t) -> void:
	var s := _slot(198, 385)
	s.crusades = {"aldermere": 3, "capital": 1}
	s.trophies = {"aldermere": 7}
	s.relics = PackedStringArray(["aurelian", "cassian"])
	var file := FILE % "trip"
	t.check(s.write(file) == OK, "the slot writes")
	var back := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(back != null and back.crusades == s.crusades and back.trophies == s.trophies, "crusades and trophies round-trip (%s %s)" % [back.crusades, back.trophies])
	t.check(back.relics == s.relics, "relics round-trip (%s)" % [back.relics])
	var fresh := GodSlot.make(1, "ruin", 7)
	t.check(fresh.write(file) == OK, "an empty slot writes")
	var cfg := ConfigFile.new()
	cfg.load(file)
	var all := true
	for key in ["crusades", "trophies", "relics"]:
		all = all and cfg.has_section_key(GodSlot.SECTION, key)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(all, "write always writes the three keys")


static func _read_with(t, key_values: Dictionary, name: String) -> GodSlot:
	var s := _slot(198, 0)
	var file := FILE % name
	s.write(file)
	var cfg := ConfigFile.new()
	cfg.load(file)
	for k: String in key_values:
		cfg.set_value(GodSlot.SECTION, k, key_values[k])
	cfg.save(file)
	var back := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	return back


static func _old_and_odd_saves(t) -> void:
	var s := _slot()
	var file := FILE % "old"
	s.write(file)
	var cfg := ConfigFile.new()
	cfg.load(file)
	for key in ["crusades", "trophies", "relics"]:
		cfg.erase_section_key(GodSlot.SECTION, key)
	cfg.save(file)
	var old := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(old != null and old.crusades.is_empty() and old.trophies.is_empty() and old.relics.is_empty(), "an old save loads the three keys empty")
	var odd := _read_with(t, {
		"crusades": {"aldermere": 5000, "atlantis": 2, "capital": -3},
		"trophies": {"aldermere": 120, "capital": "many", "atlantis": 1},
		"relics": PackedStringArray(["gratia", "gratia", "nobody", "aurelian"]),
		}, "odd")
	t.check(odd.crusades == {"aldermere": Conquest.CRUSADES_CAP}, "crusades: unknown town and negative dropped, 5000 clamped to the cap of %d (%s)" % [Conquest.CRUSADES_CAP, odd.crusades])
	t.check(odd.trophies == {"aldermere": 99}, "trophies: unknown town and non-number dropped, 120 clamped to 99 (%s)" % [odd.trophies])
	t.check(odd.relics == PackedStringArray(["gratia", "aurelian"]), "relics: an unknown id and a repeat dropped (%s)" % [odd.relics])
	var wrong := _read_with(t, {"crusades": 4, "trophies": "x", "relics": 7}, "wrong")
	t.check(wrong.crusades.is_empty() and wrong.trophies.is_empty() and wrong.relics.is_empty(), "keys of the wrong type read as empty")


static func _fallen_cost(t) -> void:
	var s := _slot(198)
	var r := Conquest.fallen_cost(s, "aldermere", 12)
	t.check(r.lost == 3 and r.percent_before == 90 and s.believers["aldermere"] == 195, "12 fallen at 198 cost 3 believers (one in five, rounded up): 198 to 195 (%s)" % [r])
	for n in [[0, 0], [1, 1], [5, 1], [6, 2], [10, 2], [11, 3]]:
		var one := _slot(198)
		t.check(Conquest.fallen_cost(one, "aldermere", n[0]).lost == n[1] and Conquest.FALLEN_PER_BELIEVER == 5, "%d fallen cost %d believer(s)" % [n[0], n[1]])
	var floor_slot := _slot(120)
	var f := Conquest.fallen_cost(floor_slot, "aldermere", 100)
	t.check(floor_slot.believers["aldermere"] == 110 and f.lost == 10 and f.percent == 50, "a cost that would pass 50%% is clamped to 110 of 220 (%s)" % [f])
	var below := _slot(100)
	t.check(Conquest.fallen_cost(below, "aldermere", 5).lost == 0 and below.believers["aldermere"] == 100, "a town already under 50% loses nothing more")
	t.check(Conquest.fallen_cost(s, "atlantis", 3).is_empty(), "an unknown town costs nothing")
	t.check(Conquest.fallen_cost(s, "aldermere", -4).lost == 0, "a negative count costs nothing")


static func _banners_and_relics(t) -> void:
	var s := _slot()
	t.check(Conquest.take_banners(s, "aldermere", 3) == 3 and s.trophies["aldermere"] == 3, "three banners are taken")
	t.check(Conquest.take_banners(s, "aldermere", 500) == 96 and s.trophies["aldermere"] == 99, "the count caps at 99 (96 more taken)")
	t.check(Conquest.take_banners(s, "aldermere", 2) == 0 and Conquest.take_banners(s, "atlantis", 2) == 0, "past the cap and an unknown town take none")
	t.check(Conquest.bear_relic(s, 0) == "aurelian" and s.relics == PackedStringArray(["aurelian"]), "the first Champion's relic is borne")
	t.check(Conquest.bear_relic(s, 0) == "" and s.relics.size() == 1, "a relic is never borne twice")
	t.check(Conquest.bear_relic(s, -1) == "" and Conquest.bear_relic(s, 6) == "", "a Champion out of range bears nothing")
	var order := _slot()
	var walked := PackedStringArray()
	for i in 6:
		var c := CrusadeBook.champion_for(order)
		walked.append(str(c))
		Conquest.bear_relic(order, c)
	t.check(",".join(walked) == "0,1,2,3,4,5" and CrusadeBook.champion_for(order) == -1, "champion_for walks the six then -1 (%s)" % [walked])
	t.check(CrusadeBook.CHAMPION_IDS.size() == WarScenes.CHAMPIONS.size() and CrusadeBook.RELICS.size() == 6, "six ids match WarScenes.CHAMPIONS and each has a relic")
	for i in 6:
		t.check(WarScenes.CHAMPIONS[i].to_lower().contains(CrusadeBook.CHAMPION_IDS[i]), "id %s is in the Champion's name %s" % [CrusadeBook.CHAMPION_IDS[i], WarScenes.CHAMPIONS[i]])


static func _bank_win(t) -> void:
	var s := _slot(198)
	var out := _won({"fallen": 12, "banners": 3, "champion_felled": true, "champion": 0,
		"deploy": {"at": "ford", "works": {"stakes": 1, "oil": 1, "barricade": 0}, "price": 18}})  # (an old outcome: the keys are ignored)
	var r := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), out)
	var c: Dictionary = r.crusade
	t.check(c.won and c.fallen == 12 and c.believers_lost == 3 and s.believers["aldermere"] == 195, "a win with 12 fallen at 198 leaves 195: three believers lost (%s)" % [c])
	t.check(c.percent_before == 90 and c.percent == 88, "Results can say 90% to 88%")
	t.check(c.next_in == -1 and not s.crusade_at.has("aldermere"), "195 is under 90%%: the far crusade is called off (next_in %d)" % c.next_in)
	t.check(c.banners == 3 and c.trophies == 3 and s.trophies["aldermere"] == 3, "three banners taken and hung")
	t.check(c.relic == "aurelian" and s.relics.has("aurelian"), "the felled Champion's relic is borne")
	t.check(not c.has("works_price") and not s.has_method("pay_works"), "no works price is reported and no Faith is spent on works (an old outcome's deploy is ignored)")
	t.check(int(s.crusades["aldermere"]) == 1 and c.level_next == 2, "the crusade counts: level_next 2 (%s)" % c.level_next)
	t.check(c.tools_next == PackedStringArray(["tower"]), "the next crusade brings the tower (%s)" % [c.tools_next])
	var kept := _slot(220)
	var r2 := GodNight.bank(kept, CrusadeBook.ID, PackedStringArray(), _won({"fallen": 0, "champion_felled": false, "champion": 1}))
	t.check(r2.crusade.next_in == Conquest.CRUSADE_EVERY and kept.relics.is_empty() and r2.crusade.relic == "", "a win with the Champion alive bears no relic; 100% keeps the far crusade")


static func _bank_floor_and_loss(t) -> void:
	var s := _slot(130)
	var r := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), _won({"survivors": 5, "fallen": 150}))
	t.check(s.believers["aldermere"] == 110 and r.crusade.believers_lost == 20, "a cost that would pass 50%% is clamped (%s)" % [r.crusade])
	var lost := _slot(198)
	var l := GodNight.bank(lost, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": false, "survivors": 0, "fallen": 25, "banners": 4, "champion_felled": true, "champion": 0}})
	t.check(l.crusade.believers_lost == 0 and l.crusade.banners == 0 and l.crusade.relic == "", "a loss costs nothing extra and takes no banner or relic")
	t.check(lost.believers["aldermere"] == 110 and lost.trophies.is_empty() and lost.relics.is_empty(), "a loss is the fall to 50% and nothing else")
	t.check(int(lost.crusades["aldermere"]) == 1 and l.crusade.level_next == 2, "a lost crusade counts")
	var twice := _slot(198)
	GodNight.bank(twice, CrusadeBook.ID, PackedStringArray(), _won({"champion_felled": true, "champion": 0}))
	twice.believers["aldermere"] = 220
	twice.crusade_at["aldermere"] = twice.night
	var again := GodNight.bank(twice, CrusadeBook.ID, PackedStringArray(), _won({"champion_felled": true, "champion": 0}))
	t.check(again.crusade.relic == "" and twice.relics.size() == 1, "the same Champion's relic is never borne twice")
	var big := _slot(220)
	GodNight.bank(big, CrusadeBook.ID, PackedStringArray(), _won({"banners": 90}))
	big.crusade_at["aldermere"] = big.night
	GodNight.bank(big, CrusadeBook.ID, PackedStringArray(), _won({"banners": 90}))
	t.check(big.trophies["aldermere"] == 99, "banners cap at 99 across crusades")


static func _forfeit(t) -> void:
	var s := _slot(198)
	s.in_night = CrusadeBook.ID
	var r := GodNight.forfeit(s)
	t.check(int(s.crusades.get("aldermere", 0)) == 1 and r.crusade.level_next == 2, "an abandoned crusade counts")
	t.check(r.crusade.fallen == 0 and r.crusade.banners == 0 and r.crusade.relic == "" and s.believers["aldermere"] == 110, "a forfeit has the fall and no other effect")


static func _def(t) -> void:
	var s := _slot(198)
	s.faith = 41
	s.trophies = {"aldermere": 4}
	var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere")
	t.check(def.trophies == 4, "the crusade def carries the trophies")
	t.check(MissionDef.new().trophies == 0, "a plain def has the neutral defaults")
	var night := GodNight.def_for(s, "warning", "aldermere")
	t.check(night != null and night.trophies == 4, "every town night carries the town's banners")
	var no_slot := GodNight.def_for(_slot(100), "warning", "aldermere")
	t.check(no_slot.trophies == 0, "a town without banners draws none")


## Crusade War 2 review: the veterans' cap reads the believers left after the fallen's cost; the works cost no Faith.
static func _review(t) -> void:
	var s := _slot(198)
	var r := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), _won({"survivors": 500, "fallen": 40}))
	var cap_after := CrusadeMuster.veteran_cap("aldermere", int(s.believers["aldermere"]))
	t.check(CrusadeMuster.veteran_cap("aldermere", 198) != cap_after, "(the cap moves with the believers: %d at 198, %d after)" % [CrusadeMuster.veteran_cap("aldermere", 198), cap_after])
	t.check(int(r.crusade.veterans) == cap_after and int(s.veterans["aldermere"]) == cap_after, "veterans are capped by the believers that are left (%d)" % int(r.crusade.veterans))
	var n := _slot(198)
	n.in_night = CrusadeBook.ID
	t.check(int(GodNight.forfeit(n).crusade.get("works_price", 0)) == 0, "a forfeit reports no works price")
