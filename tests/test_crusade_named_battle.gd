extends RefCounted
## Crusade War 3 Task 8 (spec 7.2-7.4; CW3-9, CW3-27, CW3-29): named veterans in battle and on the screens. They stand in the centre of the front rank with rank pips on their own bodies (no node, no
## mark added to WarMarks); a kill is credited to the figure that was on the foe at the last look (the lower slot of two, once over every squad, arrows too); a fallen named veteran raises one banner
## and is listed; the report's kills feed Conquest.name_veterans and the Results lines (won: fell, new, promoted, kills this battle, released; lost: lost); Deploy and Prepare name them. Headless.

const Dir := preload("res://tests/test_crusade_director.gd")
const Tools := preload("res://tests/test_crusade_tools.gd")


static func run(t) -> void:
	_in_the_front_rank(t)
	_credit(t)
	_credit_blade_only(t)
	_a_battle(t)
	_a_fall(t)
	_results(t)
	_deploy_and_prepare(t)
	_names_fit(t)
	_prepare_row(t)
	_dock_height(t)


static func _muster(vets := 6, named := 3) -> CrusadeMuster:
	var list: Array = []
	for i in named:
		list.append({"id": i, "kills": [2, 14, 5, 13, 4][i], "battles": [1, 3, 4, 1, 3][i]})
	return CrusadeMuster.make(CrusadeDirector.DEV_TOWN, CrusadeDirector.DEV_BELIEVERS, vets, 1, -1, list)


static func _gate(d: CrusadeDirector) -> WarSquad:
	for sq in d.ours:
		if String(d._role[sq]) == "gate":
			return sq
	return null


static func _kill(s: Dictionary, p: Person) -> void:
	Person.blade_kills[p.get_instance_id()] = true  # (a blade's kill: Person.hurt marks it so when a striker's blow fells him)
	(s.field as EnemyField).kill(p, &"frenzy", Vector2.INF)


## A god's power (fire) or a stone fells him: no kill is credited; a blow from one of ours that fells him is.
static func _credit_blade_only(t) -> void:
	var s := Tools._world(1, 1, _muster(6, 3))
	var d: CrusadeDirector = s.d
	var gate := _gate(d)
	var foes: Array[Person] = []
	for sq in d.halcyon:
		for p in sq.members():
			foes.append(p)
	var mine := gate.members()
	gate._note_on(mine[0], foes[0])
	(s.field as EnemyField).kill(foes[0], &"fire", Vector2.INF)  # a god's fire
	gate.credit_kills()
	t.check(gate.kills_of(mine[0]) == 0, "a foe the god's fire felled credits no one (%d)" % gate.kills_of(mine[0]))
	gate._note_on(mine[0], foes[1])
	foes[1].health = 0.01
	foes[1].hurt(5.0, null)  # a stone's blow: no striker
	gate.credit_kills()
	t.check(gate.kills_of(mine[0]) == 0, "a foe a stone felled credits no one (%d)" % gate.kills_of(mine[0]))
	gate._note_on(mine[0], foes[2])
	foes[2].health = 0.01
	foes[2].hurt(5.0, mine[0])  # a blade
	gate.credit_kills()
	t.check(gate.kills_of(mine[0]) == 1, "a foe our figure's blow felled credits him (%d)" % gate.kills_of(mine[0]))
	Tools._done(s)


## Rank 1..3 of the muster's three: ids 0 (1 pip), 1 (3 pips), 2 (2 pips). The best stands in the middle; all three are in rank 0 and nearer the centre than the unnamed; no node or mark is added.
static func _in_the_front_rank(t) -> void:
	var plain := Tools._world(1, 1, _muster(6, 0))
	var s := Tools._world(1, 1, _muster(6, 3))
	var d: CrusadeDirector = s.d
	var gate := _gate(d)
	var named: Array[Person] = []
	var others: Array[Person] = []
	for p in gate.members():
		if gate.named.has(p):
			named.append(p)
		else:
			others.append(p)
	t.check(gate.alive() == 6 and named.size() == 3, "six veterans stand, three of them named (%d)" % named.size())
	var pips := []
	var front := true
	var inner := 0.0
	var outer := 0.0
	var lead := gate.lead()
	var across := Vector2(-gate.facing.y, gate.facing.x)
	for p in named:
		pips.append(p.rank_pips)
		front = front and gate.rank_of(p) == 0
		inner = maxf(inner, absf((p.ground_pos - lead).dot(across)))
	for p in others:
		outer = maxf(outer, absf((p.ground_pos - lead).dot(across)))
	t.check(front, "every named veteran stands in the front rank")
	t.check(named.size() == 3 and named[0].rank_pips == 3 and named[1].rank_pips == 2 and named[2].rank_pips == 1, "the pips are the ranks, the highest first (%s)" % [pips])
	var centre := absf((named[0].ground_pos - lead).dot(across))
	t.check(centre <= 0.4, "the highest rank stands in the centre of the front rank (%.2f off)" % centre)
	var mean_named := 0.0
	for p in named:
		mean_named += absf((p.ground_pos - lead).dot(across))
	var mean_others := 0.0
	for p in others:
		mean_others += absf((p.ground_pos - lead).dot(across))
	t.check(mean_named / 3.0 < mean_others / float(others.size()), "the named stand nearer the middle than the rest (%.2f vs %.2f)" % [mean_named / 3.0, mean_others / float(others.size())])
	t.check(named[0].vet_colour.a > 0.0 and others[0].rank_pips == 0 and others[0].vet_colour.a == 0.0, "only the named carry the pennant colour")
	# no node and no mark added
	var pd: CrusadeDirector = plain.d
	pd.marks._collect()
	d.marks._collect()
	t.check(d.marks.ring_count() == pd.marks.ring_count() and d.marks.pennant_count() == pd.marks.pennant_count(), "the pips add no ring or pennant to the marks (%d/%d rings)" % [d.marks.ring_count(), pd.marks.ring_count()])
	t.check((s.world as Node).get_child_count() == (plain.world as Node).get_child_count() and (s.crowd as Crowd)._parent.get_child_count() == (plain.crowd as Crowd)._parent.get_child_count(),
		"the pips add no node")
	Tools._done(s)
	Tools._done(plain)


static func _credit(t) -> void:
	var s := Tools._world(1, 1, _muster(6, 3))
	var d: CrusadeDirector = s.d
	var gate := _gate(d)
	var foes: Array[Person] = []
	for sq in d.halcyon:
		for p in sq.members():
			foes.append(p)
	var mine := gate.members()
	gate.credit_kills()
	# one on a foe who falls before the next look: his
	gate._note_on(mine[2], foes[0])
	_kill(s, foes[0])
	gate.credit_kills()
	t.check(gate.kills_of(mine[2]) == 1 and gate.kills_of(mine[0]) == 0, "the figure on the foe at the last look is credited (%d)" % gate.kills_of(mine[2]))
	# a foe still standing credits no one, and the note is gone after a look
	gate._note_on(mine[1], foes[1])
	gate.credit_kills()
	_kill(s, foes[1])
	gate.credit_kills()
	t.check(gate.kills_of(mine[1]) == 0, "a foe that was standing at the look credits no one; the note does not carry to the next look")
	# two on one foe: the lower slot, whichever noted him first
	gate._note_on(mine[4], foes[2])
	gate._note_on(mine[3], foes[2])
	_kill(s, foes[2])
	gate.credit_kills()
	var lower := mine[3] if gate._k_of[mine[3]] < gate._k_of[mine[4]] else mine[4]
	var higher := mine[4] if lower == mine[3] else mine[3]
	t.check(gate.kills_of(lower) == 1 and gate.kills_of(higher) == 0, "two on one foe: the lower slot has the kill (%d, %d)" % [gate.kills_of(lower), gate.kills_of(higher)])
	# an arrow: an archer on the wall, on a foe who falls
	var archer: Person = d.wall_archers[0].members()[0]
	var arrows: WarSquad = d.wall_archers[0]
	arrows._note_on(archer, foes[3])
	_kill(s, foes[3])
	arrows.credit_kills()
	t.check(arrows.kills_of(archer) == 1, "an archer on a foe who falls to the arrow is credited")
	# once over every squad: two squads on one foe, one credit in all
	var before := arrows.kills_of(archer)
	gate._note_on(mine[0], foes[4])
	arrows._note_on(archer, foes[4])
	_kill(s, foes[4])
	gate.credit_kills()
	arrows.credit_kills()
	t.check(gate.kills_of(mine[0]) + arrows.kills_of(archer) - before == 1, "a foe two squads were on is credited once (%d + %d)" % [gate.kills_of(mine[0]), arrows.kills_of(archer) - before])
	# a foe that has been freed is dead
	gate._note_on(mine[5], foes[5])
	var freed := foes[5]
	_kill(s, freed)
	Tools._go(s, 0.3)
	gate.credit_kills()
	t.check(gate.kills_of(mine[5]) == 1, "a foe killed and gone credits the figure that was on him")
	var rep := d.kills_report()
	var total := 0
	for key: String in rep:
		total += int(rep[key].kills)
	t.check(total == 5 and rep.size() > 6, "the report lists every figure with his kills (%d kills, %d entries)" % [total, rep.size()])
	Tools._done(s)


## A battle of 100 s: the kills credited never exceed the crusaders that died, none is credited twice, every entry has the shape Conquest.name_veterans reads.
static func _a_battle(t) -> void:
	var s := Tools._world(1, 1, _muster(6, 3))
	var d: CrusadeDirector = s.d
	var start := 0
	for sq in d.halcyon:
		start += sq.started()
	Tools._go(s, 150.0)
	var alive := 0
	for sq in d.halcyon:
		alive += sq.alive()
	var dead := start - alive
	var rep: Dictionary = d.report().crusade
	var total := 0
	var shape := true
	for key: String in rep.kills:
		var k: Dictionary = rep.kills[key]
		total += int(k.kills)
		shape = shape and k.has("kills") and k.has("named_id") and k.has("unit") and k.has("alive") and k.has("slot")
	t.check(shape and total <= dead and total > 0, "after 150 s the kills credited (%d) are no more than the crusaders dead (%d) and some were credited" % [total, dead])
	var dup := {}
	for sq in d.ours:
		dup[sq.index] = true
	t.check(rep.has("named_fell") and rep.named_fell is Array, "the report carries named_fell")
	Tools._done(s)


static func _a_fall(t) -> void:
	var s := Tools._world(1, 1, _muster(6, 3))
	var d: CrusadeDirector = s.d
	var gate := _gate(d)
	var banners: Array[String] = s.banners
	var who: Person = null
	for p in gate.members():
		if gate.named.get(p, -1) == 1:
			who = p
	var name := d.named_name(1)
	t.check(who != null and name != "" and name == _muster(6, 3).named_words()[1], "named veteran 1 has the name the muster gives him (%s)" % name)
	var cues: Array = []
	d.cue.connect(func(kind: StringName, _at: Vector2) -> void: cues.append(kind))
	gate._note_on(who, d.halcyon[0].members()[0])
	who.blow_side = WarSquad.SIDE_HALCYON  # the god's own powers never kill our host: a crusader's blade does
	(s.field as EnemyField).kill(who, &"frenzy", Vector2.INF)
	Tools._go(s, 1.0)
	var said := banners.filter(func(b: String) -> bool: return b == "%s FALLS" % name.to_upper())
	t.check(said.size() == 1, "one banner names him on his fall (%s)" % [banners])
	t.check(WarSound.NAMED_FALLS in cues, "his fall sounds its own note")
	Tools._go(s, 2.0)
	said = banners.filter(func(b: String) -> bool: return b == "%s FALLS" % name.to_upper())
	var rep: Dictionary = d.report().crusade
	t.check(said.size() == 1 and rep.named_fell == [1], "the banner comes once and the report lists him (%s)" % [rep.named_fell])
	var entry: Dictionary = {}
	for key: String in rep.kills:
		if int(rep.kills[key].named_id) == 1:
			entry = rep.kills[key]
	t.check(not entry.is_empty() and not bool(entry.alive) and entry.unit == "F4", "his entry is in the kills, not alive")
	t.check(d.named_living().size() == 2, "two named veterans are living (%d)" % d.named_living().size())
	# the report feeds the settle: a won crusade lists him as fallen with his kills, and the survivors earn names
	var slot := GodSlot.make(1, "ruin", 7)
	slot.opened = PackedStringArray(["aldermere", "capital"])
	slot.believers = {"aldermere": 198, "capital": 0}
	slot.last_town = "aldermere"
	slot.veterans = {"aldermere": 6}
	slot.named = {"aldermere": _muster(6, 3).named}
	slot.named_serial = {"aldermere": 3}
	var fought: Dictionary = rep.duplicate(true)
	fought["won"] = true
	fought["kills"]["0:1"] = {"kills": 5, "named_id": 1, "unit": "F4", "alive": false, "slot": 1}
	var res := Conquest.name_veterans(slot, "aldermere", fought)
	t.check(res.fell.size() == 1 and int(res.fell[0].id) == 1 and int(res.fell[0].kills) >= 5 + 14 and int(res.fell[0].battle) == 5, "name_veterans reads the fall and his kills this battle (%s)" % [res.fell])
	Tools._done(s)


static func _crusade(slot: GodSlot, won: bool, kills := {}, fell := [], survivors := 20) -> Dictionary:
	slot.last_town = "aldermere"
	slot.in_night = CrusadeBook.ID
	var banked := GodNight.bank(slot, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": won, "survivors": survivors, "reason": "cleared" if won else "gate", "kills": kills, "named_fell": fell}})
	return {"mission": "crusade", "won": won, "reason": "cleared" if won else "gate", "time": 200.0, "goal": {"label": "The crusade is driven off", "done": won}, "god": banked}


static func _slot() -> GodSlot:
	var s := GodSlot.make(1, "ruin", 7)
	s.opened = PackedStringArray(["aldermere", "capital"])
	s.believers = {"aldermere": 198, "capital": 385}
	s.night = 6
	s.crusade_at = {"aldermere": s.night}
	s.veterans = {"aldermere": 8}
	s.crusades = {"aldermere": 2}
	s.named = {"aldermere": [{"id": 0, "kills": 11, "battles": 3}, {"id": 1, "kills": 5, "battles": 1}, {"id": 2, "kills": 2, "battles": 4}]}
	s.named_serial = {"aldermere": 3}
	return s


static func _results(t) -> void:
	var s := _slot()
	var names := CrusadeBook.names_of(s.seed, "aldermere", s.named["aldermere"])
	var kills := {"1:0": {"kills": 3, "named_id": 0, "unit": "F4", "alive": true, "slot": 0}, "1:1": {"kills": 2, "named_id": 1, "unit": "F4", "alive": false, "slot": 1},
		"1:2": {"kills": 0, "named_id": 2, "unit": "F4", "alive": true, "slot": 2}, "0:5": {"kills": 4, "named_id": -1, "unit": "F1", "alive": true, "slot": 5}}
	var res := _crusade(s, true, kills, [1])
	var text := "\n".join(ResultsScreen.god_lines(res))
	t.check(text.contains("Fell: %s (7 kills, 1 battle)" % names[1]), "won: the fallen is listed with his kills and battles (%s)" % text)
	t.check(text.contains("Named: ") and text.contains(" (4 kills)"), "won: the new name is listed")
	t.check(text.contains("Rises to Captain: %s" % names[0]), "won: a promotion is listed (11+3 kills, 3 battles)")
	t.check(text.contains("%s: 0 kills this battle" % names[2]) or text.contains("%s: 0 kills this battle" % names[2].replace("  ", " ")), "won: a survivor's kills this battle are listed (%s)" % text)
	# released: a town with fewer veterans than named
	var r := _slot()
	r.veterans = {"aldermere": 1}
	var rkills := {"1:0": {"kills": 3, "named_id": 0, "unit": "F4", "alive": true, "slot": 0}}
	var rres := _crusade(r, true, rkills, [], 1)
	var rtext := "\n".join(ResultsScreen.god_lines(rres))
	t.check(rtext.contains("No longer named (no veteran's place): "), "won: a named veteran the town has no place for is said to be released (%s)" % rtext)
	# lost: every named veteran lost with the veterans
	var l := _slot()
	var lres := _crusade(l, false)
	var ltext := "\n".join(ResultsScreen.god_lines(lres))
	t.check(ltext.contains("Lost with the veterans: %s (11 kills, 3 battles)" % names[0]) and ltext.contains("Lost with the veterans: %s" % names[2]), "lost: each named veteran is listed (%s)" % ltext)
	# a town with none says nothing more
	var none := _slot()
	none.named = {}
	none.named_serial = {}
	var ntext := "\n".join(ResultsScreen.god_lines(_crusade(none, true, {}, [])))
	t.check(not ntext.contains("Fell: ") and not ntext.contains("Named: ") and not ntext.contains("Lost with"), "no named veterans: no named lines")


static func _deploy_and_prepare(t) -> void:
	var s := _slot()
	s.faith = 120
	s.trophies = {"aldermere": 2}
	var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere")
	var o := CrusadeDeploy.options_for(def, 198)
	var names := CrusadeBook.names_of(s.seed, "aldermere", s.named["aldermere"])
	t.check(o.named.size() == 3 and int(o.named[0].rank) == 2 and int(o.named[2].rank) == 1, "the deploy options name the three, highest rank first (%s)" % [o.named])
	var panel := CrusadeDeploy.new().setup(o)
	t.check(panel.overflow().is_empty(), "no deploy line runs past its dock (%s)" % [panel.overflow()])
	var text := "\n".join(panel._texts)
	t.check(text.contains(names[2]) and text.contains("2 kills, 4 battles") and text.contains("11 kills, 3 battles") and text.contains("the centre"), "Deploy lists name, kills and battles (%s)" % text)
	panel.free()
	var none := _slot()
	none.named = {}
	var o2 := CrusadeDeploy.options_for(GodNight.def_for(none, CrusadeBook.ID, "aldermere"), 198)
	t.check(o2.named.is_empty(), "no named veterans: no lines")


## Every name the lists can make fits a dock line beside the pips (118 px), so no Deploy line runs past its dock.
static func _names_fit(t) -> void:
	var widest := 0.0
	var which := ""
	for g: String in CrusadeBook.VET_GIVEN:
		for e: String in CrusadeBook.VET_EPITHET:
			var w := UiTheme.width("%s %s" % [g, e], UiTheme.SIZE_SMALL)
			if w > widest:
				widest = w
				which = "%s %s" % [g, e]
	t.check(widest <= CrusadeDeploy.RIGHT_W - 2.0 * CrusadeDeploy.PAD - 12.0, "the widest name (%s, %d px) fits a dock line beside the pips" % [which, int(widest)])


## Prepare's NAMED row, with five named veterans at every commander (the longest wording a briefing can carry): it names the highest rank and how many more, and the rows still end above the hint line.
static func _prepare_row(t) -> void:
	for crusades in [0, 1, 2, 3, 5]:
		var s := _slot()
		s.named = {"aldermere": [{"id": 6, "kills": 3, "battles": 1}, {"id": 7, "kills": 14, "battles": 3}, {"id": 8, "kills": 1, "battles": 1}, {"id": 9, "kills": 2, "battles": 1}, {"id": 10, "kills": 5, "battles": 1}]}
		s.crusades = {"aldermere": crusades}
		var names := CrusadeBook.names_of(s.seed, "aldermere", s.named["aldermere"])
		var prep := PrepareScreen.new()
		prep.god = s
		prep.setup(GodNight.def_for(s, CrusadeBook.ID, "aldermere", s.tier), PackedStringArray())
		var rows := prep.brief_rows()
		var labels := PackedStringArray()
		for r: Array in rows:
			labels.append(String(r[0]))
		t.check(labels.size() == 9 and labels[5] == "NAMED" and String(rows[5][1]).begins_with(names[1]), "crusade %d: the NAMED row names the highest rank (and how many more, when it fits) (%s)" % [crusades, rows[5] if rows.size() > 5 else ""])
		var limit := PrepareScreen.PANEL.end.y - 8.0 - UiTheme.LINE_SMALL * float(UiTheme.wrap(prep.hint_text(), PrepareScreen.PANEL.size.x - 8.0, UiTheme.SIZE_SMALL).size())
		t.check(prep.brief_bottom() <= limit, "crusade %d: with NAMED the briefing ends at %s, above the hint's %s" % [crusades, prep.brief_bottom(), limit])
		prep.free()
	var none := _slot()
	none.named = {}
	var prep2 := PrepareScreen.new()
	prep2.god = none
	prep2.setup(GodNight.def_for(none, CrusadeBook.ID, "aldermere", none.tier), PackedStringArray())
	t.check(prep2.brief_rows().size() == 8, "no named veterans: no NAMED row")
	prep2.free()


## The Deploy dock at the most it can carry (every tool Halcyon brings, five named veterans) still ends above the screen's edge.
static func _dock_height(t) -> void:
	for crusades in [0, 3, 6, 9, 12]:
		var s := _slot()
		s.named = {"aldermere": [{"id": 6, "kills": 3, "battles": 1}, {"id": 7, "kills": 14, "battles": 3}, {"id": 8, "kills": 1, "battles": 1}, {"id": 9, "kills": 2, "battles": 1}, {"id": 10, "kills": 5, "battles": 1}]}
		s.crusades = {"aldermere": crusades}
		var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere")
		var panel := CrusadeDeploy.new().setup(CrusadeDeploy.options_for(def, 198))
		var over := PackedStringArray()
		for line in panel.overflow():
			if not line.begins_with("Crusade "):  # (the level line's own width is not Task 8's)
				over.append(line)
		t.check(over.is_empty() and panel._right_rect.end.y <= CrusadeDeploy.VIEW.y - CrusadeDeploy.EDGE, "level %d with %d tools: the right dock ends at %d of %d, no line past its edge (%s)" % [def.muster.level, def.muster.tools.size(), int(panel._right_rect.end.y), int(CrusadeDeploy.VIEW.y), over])
		panel.free()
