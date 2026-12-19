extends RefCounted
## Crusade War 3 Task 6 (spec §7; CW3-26 to CW3-30): named veterans' data and save, their derived names, who earns a name at a won crusade, who falls,
## and what a loss or forfeit takes. Files are user://test_* only.

const FILE := "user://test_crusade_named_%s.cfg"


static func run(t) -> void:
	_round_trip(t)
	_old_and_odd_saves(t)
	_names(t)
	_rank(t)
	_muster(t)
	_settle_win(t)
	_settle_fall_and_promote(t)
	_settle_caps(t)
	_settle_loss(t)
	_bank_and_forfeit(t)


static func _slot(vets := 6) -> GodSlot:
	var s := GodSlot.make(1, "ruin", 7)
	s.opened = PackedStringArray(["aldermere", "capital"])
	s.believers = {"aldermere": 198, "capital": 0}
	s.night = 6
	s.last_town = "aldermere"
	s.crusade_at = {"aldermere": 6}
	s.veterans = {"aldermere": vets}
	return s


static func _kill(kills: int, unit := "F1", named_id := -1, slot := 0, alive := true) -> Dictionary:
	return {"kills": kills, "unit": unit, "named_id": named_id, "slot": slot, "alive": alive}


static func _read_with(key_values: Dictionary, name: String, vets := 6) -> GodSlot:
	var s := _slot(vets)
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


static func _round_trip(t) -> void:
	var s := _slot()
	s.named = {"aldermere": [{"id": 0, "kills": 5, "battles": 2}, {"id": 3, "kills": 12, "battles": 4}]}
	s.named_serial = {"aldermere": 4}
	var file := FILE % "trip"
	t.check(s.write(file) == OK, "the slot writes")
	var back := GodSlot.read(file)
	t.check(back.named == s.named and back.named_serial == s.named_serial, "named and named_serial round-trip (%s %s)" % [back.named, back.named_serial])
	var fresh := GodSlot.make(1, "ruin", 7)
	fresh.write(file)
	var cfg := ConfigFile.new()
	cfg.load(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(cfg.has_section_key(GodSlot.SECTION, "named") and cfg.has_section_key(GodSlot.SECTION, "named_serial"), "write always writes both keys")


static func _old_and_odd_saves(t) -> void:
	var s := _slot()
	var file := FILE % "old"
	s.write(file)
	var cfg := ConfigFile.new()
	cfg.load(file)
	cfg.erase_section_key(GodSlot.SECTION, "named")
	cfg.erase_section_key(GodSlot.SECTION, "named_serial")
	cfg.save(file)
	var old := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(old.named.is_empty() and old.named_serial.is_empty(), "an old save loads with no named veterans")
	var many := []
	for i in 8:
		many.append({"id": i, "kills": 1, "battles": 1})
	var b := _read_with({"named": {"aldermere": many, "atlantis": [{"id": 0, "kills": 1, "battles": 1}]}}, "long", 3)
	t.check(b.named.get("aldermere", []).size() == 3 and not b.named.has("atlantis"), "a list longer than the veterans is cut from the end; an unknown town is dropped (%s)" % [b.named])
	b = _read_with({"named": {"aldermere": many}}, "cap", 6)
	t.check(b.named["aldermere"].size() == Conquest.NAMED_MAX, "never more than NAMED_MAX")
	b = _read_with({"named": {"aldermere": [{"id": 2, "kills": 5, "battles": 1}, {"id": 2, "kills": 9, "battles": 1}, {"id": -1, "kills": 1, "battles": 1}, "junk", {"kills": 3}]}}, "dup")
	t.check(b.named["aldermere"].size() == 1 and int(b.named["aldermere"][0].kills) == 5, "duplicate, negative and malformed ids are dropped (%s)" % [b.named])
	b = _read_with({"named": {"aldermere": [{"id": 0, "kills": -4, "battles": -1}, {"id": 1, "kills": 99999, "battles": 500}]}}, "clamp")
	var l: Array = b.named["aldermere"]
	t.check(l[0].kills == 0 and l[0].battles == 0 and l[1].kills == 999 and l[1].battles == 99, "kills clamp to 0-999 and battles to 0-99 (%s)" % [l])
	t.check(int(b.named_serial.get("aldermere", 0)) == 2, "the serial is past the highest id kept")
	b = _read_with({"named": "nonsense", "named_serial": {"aldermere": -3, "capital": "x"}}, "bad")
	t.check(b.named.is_empty() and b.named_serial.is_empty(), "non-dictionary named and bad serials load empty")
	b = _read_with({"named": {"aldermere": [{"id": 1, "kills": 1, "battles": 1}]}}, "none", 0)
	t.check(b.named.is_empty(), "a town with no veterans keeps no names")


static func _names(t) -> void:
	var a := CrusadeBook.veteran_name(7, "aldermere", 0)
	t.check(a == CrusadeBook.veteran_name(7, "aldermere", 0) and a != "", "a name is the same for the same seed, town and id (%s)" % a)
	var seen := {}
	for id in 40:
		seen[CrusadeBook.veteran_name(7, "aldermere", id)] = true
	t.check(seen.size() >= 30, "ids give different names (%d of 40)" % seen.size())
	t.check(CrusadeBook.veteran_name(7, "aldermere", 3) != CrusadeBook.veteran_name(8, "aldermere", 3) or CrusadeBook.veteran_name(7, "aldermere", 4) != CrusadeBook.veteran_name(8, "aldermere", 4), "the seed changes names")
	t.check(CrusadeBook.VET_GIVEN.size() == 24 and CrusadeBook.VET_EPITHET.size() == 24, "24 given names and 24 epithets")
	var stepped := CrusadeBook.veteran_name(7, "aldermere", 0, PackedStringArray([a]))
	t.check(stepped != a and stepped != "", "the step rule: a name that is taken steps on (%s)" % stepped)
	var all_given := PackedStringArray()
	var h := hash([7, "aldermere", 0, "vet"])
	var e := CrusadeBook.VET_EPITHET[posmod(h >> 8, 24)]
	for g in CrusadeBook.VET_GIVEN:
		all_given.append("%s %s" % [g, e])
	var wrapped := CrusadeBook.veteran_name(7, "aldermere", 0, all_given)
	t.check(not all_given.has(wrapped), "with every given name taken the epithet steps too (%s)" % wrapped)
	var list := []
	for i in 5:
		list.append({"id": i, "kills": 0, "battles": 0})
	var names := CrusadeBook.names_of(7, "aldermere", list)
	var uniq := {}
	for n in names:
		uniq[n] = true
	t.check(names.size() == 5 and uniq.size() == 5, "a town's named veterans never share a name")
	t.check(not names[0].contains("0"), "plain names")
	# a clash: the later id steps past the earlier one, and keeps that name when the earlier one is gone from the list
	var clash_seed := -1
	var hi := 0
	for sd in 3000:
		for b in range(1, 6):
			for lo in b:
				if clash_seed < 0 and CrusadeBook.veteran_name(sd, "aldermere", lo) == CrusadeBook.veteran_name(sd, "aldermere", b):
					clash_seed = sd
					hi = b
	t.check(clash_seed >= 0, "a name clash exists to test (seed %d, id %d)" % [clash_seed, hi])
	var full := []
	for i in hi + 1:
		full.append({"id": i, "kills": 0, "battles": 0})
	var with_all := CrusadeBook.names_of(clash_seed, "aldermere", full)
	var alone := CrusadeBook.names_of(clash_seed, "aldermere", [{"id": hi, "kills": 0, "battles": 0}])
	t.check(alone[0] == with_all[hi] and CrusadeBook.name_of_id(clash_seed, "aldermere", hi) == with_all[hi], "a veteran's name is the same once the id he clashed with has fallen (%s)" % with_all[hi])


static func _rank(t) -> void:
	t.check(CrusadeBook.rank_of({"battles": 0, "kills": 0}) == 1 and CrusadeBook.rank_of({"battles": 2, "kills": 11}) == 1, "rank 1 below 3 battles and 12 kills")
	t.check(CrusadeBook.rank_of({"battles": 3, "kills": 0}) == 2 and CrusadeBook.rank_of({"battles": 0, "kills": 12}) == 2, "3 battles or 12 kills is rank 2")
	t.check(CrusadeBook.rank_of({"battles": 3, "kills": 12}) == 3, "both is rank 3")
	t.check(CrusadeBook.rank_title(1) == "Sworn" and CrusadeBook.rank_title(2) == "Sergeant" and CrusadeBook.rank_title(3) == "Captain", "rank titles")
	t.check(CrusadeBook.rank_title(0) == "Sworn" and CrusadeBook.rank_title(9) == "Captain", "titles clamp")


static func _muster(t) -> void:
	var s := _slot(6)
	s.named = {"aldermere": [{"id": 0, "kills": 5, "battles": 2}, {"id": 1, "kills": 3, "battles": 1}]}
	var m := CrusadeBook.muster_for(s, "aldermere")
	t.check(m.named.size() == 2 and m.veterans == 6, "muster_for passes the town's named list (%s)" % [m.named])
	var few := CrusadeMuster.make("aldermere", 198, 1, 1, -1, s.named["aldermere"])
	t.check(few.named.size() == 1, "the muster clips the list to the veterans")
	t.check(CrusadeMuster.make("aldermere", 198, 4).named.is_empty(), "no list, no named")
	m.named[0].kills = 99
	t.check(int(s.named["aldermere"][0].kills) == 5, "the muster holds copies")


static func _settle_win(t) -> void:
	var s := _slot(4)
	var kills := {"a": _kill(5, "F1", -1, 1), "b": _kill(3, "F2", -1, 2), "c": _kill(1, "F1", -1, 3), "d": _kill(0, "F1", -1, 4)}
	var r := Conquest.name_veterans(s, "aldermere", {"won": true, "kills": kills, "named_fell": []})
	t.check(r.new.size() == 3 and s.named["aldermere"].size() == 3, "4 veterans, kills 5/3/1/0: three are named (%s)" % [r.new])
	t.check(int(r.new[0].kills) == 5 and int(r.new[1].kills) == 3 and int(r.new[2].kills) == 1, "most kills first, then the next best fills to 3")
	t.check(int(s.named["aldermere"][0].battles) == 1 and int(s.named_serial["aldermere"]) == 3, "a new name has fought one battle; the serial moved on")
	t.check(r.living.size() == 3 and r.new[0].name != "" and r.fell.is_empty(), "living, names and no fallen")
	# a survivor with 3 kills takes a free place; ties go to the lower slot
	var s2 := _slot(6)
	var k2 := {"x": _kill(4, "F1", -1, 9), "y": _kill(4, "F4", -1, 2), "z": _kill(9, "H1", -1, 1), "w": _kill(7, "F1", -1, 3, false), "v": _kill(7, "F5", -1, 4)}
	var r2 := Conquest.name_veterans(s2, "aldermere", {"won": true, "kills": k2, "named_fell": []})
	t.check(r2.new.size() == 2 and int(r2.new[0].kills) == 4 and int(r2.new[1].kills) == 4, "the turned, the fallen and the Prophet are never named; two earn a name (%s)" % [r2.new])
	t.check(s2.named["aldermere"].size() == 2, "two named is the minimum only when three are asked and none qualify beyond")
	# fill to NAMED_MIN with a town keeping 3+ veterans
	var s3 := _slot(3)
	var r3 := Conquest.name_veterans(s3, "aldermere", {"won": true, "kills": {"a": _kill(0), "b": _kill(0, "F1", -1, 2), "c": _kill(0, "F2", -1, 3), "d": _kill(0, "F1", -1, 4)}, "named_fell": []})
	t.check(r3.new.size() == 3, "three veterans kept and no kills: three are named all the same")
	# fewer than 3 veterans: no fill
	var s4 := _slot(2)
	var r4 := Conquest.name_veterans(s4, "aldermere", {"won": true, "kills": {"a": _kill(0), "b": _kill(1, "F1", -1, 2)}, "named_fell": []})
	t.check(r4.new.is_empty() and not s4.named.has("aldermere"), "a town with 2 veterans fills nothing from 0 and 1 kills")
	var s5 := _slot(2)
	var r5 := Conquest.name_veterans(s5, "aldermere", {"won": true, "kills": {"a": _kill(6), "b": _kill(1, "F1", -1, 2)}, "named_fell": []})
	t.check(r5.new.size() == 1, "...but a 6-kill survivor is named at once")
	t.check(Conquest.name_veterans(s5, "nowhere", {}).is_empty(), "an unknown town answers {}")


static func _settle_fall_and_promote(t) -> void:
	var s := _slot(6)
	s.named = {"aldermere": [{"id": 0, "kills": 8, "battles": 2}, {"id": 1, "kills": 9, "battles": 4}, {"id": 2, "kills": 1, "battles": 0}]}
	s.named_serial = {"aldermere": 3}
	var before := CrusadeBook.names_of(s.seed, "aldermere", s.named["aldermere"])
	var k := {"p": _kill(2, "F4", 0), "q": _kill(4, "F4", 1), "r": _kill(7, "F4", 2, 1, false)}
	var r := Conquest.name_veterans(s, "aldermere", {"won": true, "kills": k, "named_fell": [2]})
	t.check(r.fell.size() == 1 and r.fell[0].name == before[2] and int(r.fell[0].kills) == 8, "the one who fell is reported with his name and his kills, this battle's included (%s)" % [r.fell])
	var ids := []
	for v: Dictionary in s.named["aldermere"]:
		ids.append(int(v.id))
	t.check(not ids.has(2), "...and is gone for good (%s)" % [ids])
	var p0: Dictionary = s.named["aldermere"][0]
	t.check(int(p0.kills) == 10 and int(p0.battles) == 3, "a survivor gains a battle and this battle's kills (%s)" % [p0])
	t.check(r.promoted.size() == 2 and r.promoted[0].name == before[0], "battles 3 and kills 12 each raise a rank (%s)" % [r.promoted])
	t.check(int(r.promoted[0].rank) == 2 and int(r.promoted[1].rank) == 3, "to Sergeant and to Captain")
	t.check(int(s.named_serial["aldermere"]) >= 3, "the serial never goes back")


static func _settle_caps(t) -> void:
	var s := _slot(2)
	s.named = {"aldermere": [{"id": 0, "kills": 1, "battles": 0}, {"id": 1, "kills": 9, "battles": 0}, {"id": 2, "kills": 4, "battles": 0}]}
	var r := Conquest.name_veterans(s, "aldermere", {"won": true, "kills": {}, "named_fell": []})
	t.check(s.named["aldermere"].size() == 2 and r.released.size() == 1 and int(r.released[0].kills) == 1, "named beyond the veterans kept are released, fewest kills first (%s)" % [r.released])
	var full := _slot(6)
	full.named = {"aldermere": [{"id": 0, "kills": 1, "battles": 0}, {"id": 1, "kills": 1, "battles": 0}, {"id": 2, "kills": 1, "battles": 0},
		{"id": 3, "kills": 1, "battles": 0}, {"id": 4, "kills": 1, "battles": 0}]}
	var r2 := Conquest.name_veterans(full, "aldermere", {"won": true, "kills": {"n": _kill(30)}, "named_fell": []})
	t.check(r2.new.is_empty() and full.named["aldermere"].size() == Conquest.NAMED_MAX, "five named: no sixth")
	full.named_serial = {}
	var r3 := Conquest.name_veterans(full, "aldermere", {"won": true, "kills": {}, "named_fell": [0, 1]})
	t.check(r3.fell.size() == 2 and full.named["aldermere"].size() == 3 and int(full.named_serial["aldermere"]) == 5, "two fall, three stay; the serial keeps ids unique")
	var names := {}
	for v: Dictionary in r3.living:
		names[v.name] = true
	t.check(names.size() == 3, "living names are distinct")


static func _settle_loss(t) -> void:
	var s := _slot(6)
	s.named = {"aldermere": [{"id": 0, "kills": 8, "battles": 2}, {"id": 1, "kills": 9, "battles": 4}]}
	var r := Conquest.name_veterans(s, "aldermere", {"won": false})
	t.check(r.lost.size() == 2 and not s.named.has("aldermere") and r.living.is_empty(), "a loss: every named veteran is lost and the list is empty (%s)" % [r.lost])
	t.check(r.lost[0].name != "" and r.lost[1].kills == 9, "the lost are named with their kills")


static func _bank_and_forfeit(t) -> void:
	var s := _slot(6)
	s.named = {"aldermere": [{"id": 0, "kills": 8, "battles": 2}]}
	s.named_serial = {"aldermere": 1}
	var kills := {"n": _kill(6, "F1", -1, 5), "m": _kill(2, "F4", 0, 1)}
	var out := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": true, "survivors": 20, "fallen": 0, "banners": 0, "champion_felled": false, "champion": 0, "deploy": {}, "kills": kills, "named_fell": []}})
	var c: Dictionary = out.crusade
	t.check(c.has("named_fell") and c.has("named_new") and c.has("named_promoted") and c.has("named_lost") and c.has("named_living"), "the result carries the five named lists")
	t.check(c.named_new.size() >= 1 and c.named_living.size() >= 2 and c.named_lost.is_empty(), "a win names the 6-kill survivor and keeps the old one (%s)" % [c.named_living])
	t.check(s.named["aldermere"].size() == c.named_living.size(), "the slot holds what the result lists")
	var l := _slot(6)
	l.named = {"aldermere": [{"id": 0, "kills": 8, "battles": 2}, {"id": 1, "kills": 1, "battles": 1}]}
	var lost := GodNight.bank(l, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": false, "survivors": 0}})
	t.check(lost.crusade.named_lost.size() == 2 and not l.named.has("aldermere") and lost.crusade.named_living.is_empty(), "a lost crusade loses every named veteran")
	var f := _slot(6)
	f.named = {"aldermere": [{"id": 0, "kills": 8, "battles": 2}]}
	f.in_night = CrusadeBook.ID
	var forfeited := GodNight.forfeit(f)
	t.check(forfeited.crusade.named_lost.size() == 1 and not f.named.has("aldermere"), "a forfeit loses them too")
	var calm := _slot(6)
	calm.crusade_at = {}
	calm.named = {"aldermere": [{"id": 0, "kills": 8, "battles": 2}]}
	calm.in_night = CrusadeBook.ID
	GodNight.forfeit(calm)
	t.check(calm.named.has("aldermere"), "a town that was not besieged loses nothing")
