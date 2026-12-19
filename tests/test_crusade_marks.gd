extends RefCounted
## Crusade War 2 Task 1 (spec §5; CW2-12 to CW2-17): the saved marks of a crusade (crusades, trophies, relics, deploy_last), the fallen's cost,
## banners, relics, Faith for works, and what the bank and the forfeit write. Files are user://test_* only.

const FILE := "user://test_crusade_marks_%s.cfg"


static func run(t) -> void:
	_round_trip(t)
	_old_and_odd_saves(t)
	_pay_works(t)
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
	var c := {"won": true, "survivors": 20, "fallen": 0, "banners": 0, "champion_felled": false, "champion": 0, "deploy": {}}
	c.merge(extra, true)
	return {"crusade": c}


static func _round_trip(t) -> void:
	var s := _slot(198, 385)
	s.crusades = {"aldermere": 3, "capital": 1}
	s.trophies = {"aldermere": 7}
	s.relics = PackedStringArray(["aurelian", "cassian"])
	s.deploy_last = {"aldermere": {"at": "hill", "works": {"stakes": 1, "oil": 2, "barricade": 0}}}
	var file := FILE % "trip"
	t.check(s.write(file) == OK, "the slot writes")
	var back := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(back != null and back.crusades == s.crusades and back.trophies == s.trophies, "crusades and trophies round-trip (%s %s)" % [back.crusades, back.trophies])
	t.check(back.relics == s.relics and back.deploy_last == s.deploy_last, "relics and deploy_last round-trip (%s %s)" % [back.relics, back.deploy_last])
	var fresh := GodSlot.make(1, "ruin", 7)
	t.check(fresh.write(file) == OK, "an empty slot writes")
	var cfg := ConfigFile.new()
	cfg.load(file)
	var all := true
	for key in ["crusades", "trophies", "relics", "deploy_last"]:
		all = all and cfg.has_section_key(GodSlot.SECTION, key)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(all, "write always writes all four keys")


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
	for key in ["crusades", "trophies", "relics", "deploy_last"]:
		cfg.erase_section_key(GodSlot.SECTION, key)
	cfg.save(file)
	var old := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(old != null and old.crusades.is_empty() and old.trophies.is_empty() and old.relics.is_empty() and old.deploy_last.is_empty(), "an old save loads the four keys empty")
	var odd := _read_with(t, {
		"crusades": {"aldermere": 5000, "atlantis": 2, "capital": -3},
		"trophies": {"aldermere": 120, "capital": "many", "atlantis": 1},
		"relics": PackedStringArray(["gratia", "gratia", "nobody", "aurelian"]),
		"deploy_last": {
			"aldermere": {"at": "hill", "works": {"stakes": 9, "oil": 5, "barricade": -2, "moat": 3}},
			"capital": {"at": "the moon", "works": {}},
			"atlantis": {"at": "gate", "works": {}}}}, "odd")
	t.check(odd.crusades == {"aldermere": Conquest.CRUSADES_CAP}, "crusades: unknown town and negative dropped, 5000 clamped to the cap of %d (%s)" % [Conquest.CRUSADES_CAP, odd.crusades])
	t.check(odd.trophies == {"aldermere": 99}, "trophies: unknown town and non-number dropped, 120 clamped to 99 (%s)" % [odd.trophies])
	t.check(odd.relics == PackedStringArray(["gratia", "aurelian"]), "relics: an unknown id and a repeat dropped (%s)" % [odd.relics])
	t.check(odd.deploy_last.size() == 1 and odd.deploy_last["aldermere"].at == "hill", "deploy_last: an unknown position and an unknown town dropped (%s)" % [odd.deploy_last])
	var w: Dictionary = odd.deploy_last["aldermere"].works
	t.check(w == {"stakes": 1, "oil": 2, "barricade": 0}, "deploy_last: works clamped to their most, an unknown work dropped (%s)" % [w])
	var wrong := _read_with(t, {"crusades": 4, "trophies": "x", "relics": 7, "deploy_last": [1]}, "wrong")
	t.check(wrong.crusades.is_empty() and wrong.trophies.is_empty() and wrong.relics.is_empty() and wrong.deploy_last.is_empty(), "keys of the wrong type read as empty")


static func _pay_works(t) -> void:
	var s := _slot()
	s.faith = 30
	t.check(s.pay_works(28) and s.faith == 2, "pay_works spends exactly the price")
	t.check(not s.pay_works(3) and s.faith == 2, "a purse smaller than the price refuses and spends nothing")
	t.check(s.pay_works(0) and s.faith == 2, "a free work spends nothing")
	t.check(not s.pay_works(-5) and s.faith == 2, "a negative price is refused")
	t.check(s.pay_works(2) and s.faith == 0, "the last Faith can be spent")


static func _fallen_cost(t) -> void:
	var s := _slot(198)
	var r := Conquest.fallen_cost(s, "aldermere", 12)
	t.check(r.lost == 12 and r.percent_before == 90 and r.percent == 84 and s.believers["aldermere"] == 186, "12 fallen at 198 cost 12 believers: 90%% to 84%% (%s)" % [r])
	var floor_slot := _slot(120)
	var f := Conquest.fallen_cost(floor_slot, "aldermere", 40)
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
		"deploy": {"at": "ford", "works": {"stakes": 1, "oil": 1, "barricade": 0}, "price": 18}})
	var r := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), out)
	var c: Dictionary = r.crusade
	t.check(c.won and c.fallen == 12 and c.believers_lost == 12 and s.believers["aldermere"] == 186, "a win with 12 fallen at 198 leaves 186 (%s)" % [c])
	t.check(c.percent_before == 90 and c.percent == 84, "Results can say 90% to 84%")
	t.check(c.next_in == -1 and not s.crusade_at.has("aldermere"), "186 is under 90%%: the far crusade is called off (next_in %d)" % c.next_in)
	t.check(c.banners == 3 and c.trophies == 3 and s.trophies["aldermere"] == 3, "three banners taken and hung")
	t.check(c.relic == "aurelian" and s.relics.has("aurelian"), "the felled Champion's relic is borne")
	t.check(c.works_price == 18 and s.deploy_last["aldermere"].at == "ford" and s.deploy_last["aldermere"].works.oil == 1, "the works' price is reported and the deploy kept as the town's default")
	t.check(int(s.crusades["aldermere"]) == 1 and c.level_next == 2, "the crusade counts: level_next 2 (%s)" % c.level_next)
	t.check(c.tools_next == PackedStringArray(["tower"]), "the next crusade brings the tower (%s)" % [c.tools_next])
	var kept := _slot(220)
	var r2 := GodNight.bank(kept, CrusadeBook.ID, PackedStringArray(), _won({"fallen": 0, "champion_felled": false, "champion": 1}))
	t.check(r2.crusade.next_in == Conquest.CRUSADE_EVERY and kept.relics.is_empty() and r2.crusade.relic == "", "a win with the Champion alive bears no relic; 100% keeps the far crusade")


static func _bank_floor_and_loss(t) -> void:
	var s := _slot(130)
	var r := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), _won({"survivors": 5, "fallen": 80}))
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
	s.deploy_last = {"aldermere": {"at": "hill", "works": {"stakes": 1, "oil": 0, "barricade": 0}}}
	var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere")
	t.check(def.trophies == 4 and def.works_faith == 41 and def.deploy_last.at == "hill", "the crusade def carries trophies, the purse and the last deploy")
	def.deploy_last["at"] = "gate"
	t.check(s.deploy_last["aldermere"].at == "hill", "the def's deploy_last is a copy")
	t.check(MissionDef.new().trophies == 0 and MissionDef.new().works_faith == -1 and MissionDef.new().deploy_last.is_empty(), "a plain def has the neutral defaults")
	var night := GodNight.def_for(s, "warning", "aldermere")
	t.check(night != null and night.trophies == 4, "every town night carries the town's banners")
	var no_slot := GodNight.def_for(_slot(100), "warning", "aldermere")
	t.check(no_slot.trophies == 0, "a town without banners draws none")


## Crusade War 2 review: the veterans' cap reads the believers left after the fallen's cost; a forfeit keeps the works' price paid at the clock; the paid price round-trips.
static func _review(t) -> void:
	var s := _slot(198)
	var r := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), _won({"survivors": 500, "fallen": 40}))
	var cap_after := CrusadeMuster.veteran_cap("aldermere", int(s.believers["aldermere"]))
	t.check(CrusadeMuster.veteran_cap("aldermere", 198) != cap_after, "(the cap moves with the believers: %d at 198, %d after)" % [CrusadeMuster.veteran_cap("aldermere", 198), cap_after])
	t.check(int(r.crusade.veterans) == cap_after and int(s.veterans["aldermere"]) == cap_after, "veterans are capped by the believers that are left (%d)" % int(r.crusade.veterans))
	var f := _slot(198)
	f.in_night = CrusadeBook.ID
	f.in_night_works = 18
	var file := FILE % "works"
	t.check(f.write(file) == OK and GodSlot.read(file).in_night_works == 18, "the works paid at the clock are saved with the open night")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var out := GodNight.forfeit(f)
	t.check(int(out.crusade.works_price) == 18 and f.in_night_works == 0, "a forfeit reports the price paid and clears it (%s)" % [out.crusade])
	var n := _slot(198)
	n.in_night = CrusadeBook.ID
	t.check(int(GodNight.forfeit(n).crusade.works_price) == 0, "a forfeit with nothing paid reports 0")
