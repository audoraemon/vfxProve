extends RefCounted
## Whole battles, looked at twice a second (Crusade War 4 play-test faults 2 and 6): nobody, fighter or rank, stands past the edge of the field, and no two engines stand in one another, from the camp
## to their places. The west is the way in (a body coming on, or a column going home, may be past that edge) and the reserve of our archers stands in the town behind the gate: those are no men lost off
## the field. The engines' apartness is measured on what is drawn: their bodies' boxes on the screen must not meet.

const CD := preload("res://tests/test_crusade_director.gd")
const HM := preload("res://tests/test_war_hazard_march.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const GH := preload("res://tests/test_crusade_great_host.gd")
const SECONDS := 250.0
const STRIDE := 5
## The drawn body of each engine about its foot, in screen px (the parts' boxes, the catapult's with its arm cocked, as it rolls).
const BODY := {"ram": Rect2(-14, -30, 25, 25), "catapult": Rect2(-16, -26, 32, 26), "tower": Rect2(-14, -51, 28, 45)}


static func run(t) -> void:
	await t.process_frame  # the hazards' registry reads the tree's group
	_lanes(t)
	_single_file(t)
	_battle(t, "capital", 7, 1)
	_battle(t, "aldermere", 5, 1)


## How far (px) the corners of the ram's box and another's may lie over one another as they pass: the boxes' corners there are bare (8 pixels at most are drawn by both).
const CORNER := 5.0


## On every road and at every ford: an engine that rolls in its lane passes one that has stopped in another, wherever that stands: the tower's and the catapult's boxes never meet, and the ram's, between
## them, touches theirs at a corner at most.
static func _lanes(t) -> void:
	var worst := ""
	var looks := 0
	for road in WarField.ROADS.size():
		for ford in WarField.FORDS.size():
			var f := WarField.fixed([road, ford])
			var pts := {"ram": f.road(), "catapult": f.road(), "tower": WarTower.road_for(f)}
			var lane := {"ram": 0.0, "catapult": CrusadeDirector.ENGINE_LANE, "tower": -CrusadeDirector.ENGINE_LANE}
			var end := WarCatapult._project(f.road(), WarCatapult.emplacement(f, Vector2(31.0, 0.0)))
			for pair: Array in [["tower", "catapult"], ["tower", "ram"], ["catapult", "ram"]]:
				var s1 := 0.0
				while s1 < (end if pair[0] == "catapult" else 58.0):
					var a := WarCatapult._point_on(pts[pair[0]], s1) + Vector2(0.0, lane[pair[0]])
					for k in range(-10, 11):
						var s2 := s1 + 0.3 * float(k)
						if s2 < 0.0 or (pair[1] == "catapult" and s2 > end):
							continue
						var b := WarCatapult._point_on(pts[pair[1]], s2) + Vector2(0.0, lane[pair[1]])
						looks += 1
						var over := box(pair[0], a).intersection(box(pair[1], b)).size
						if minf(over.x, over.y) > (CORNER if pair[1] == "ram" else 0.0) and worst == "":
							worst = "%s at %s, %s at %s on road %d, ford %d" % [pair[0], a, pair[1], b, road, ford]
					s1 += 0.5
	t.check(looks > 5000 and worst == "", "an engine passes one that stands in another lane clear of its body on every road (%d places; first %s)" % [looks, worst])


## Three engines come to a pit with one bridge over it, laid on the middle of the road: they cross one behind the other, each on the planks, and then keep to their lanes again.
static func _single_file(t) -> void:
	var s := CD._world(1, [], _muster("aldermere", 5), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	d.bridge_enabled = false  # (the bridge is laid here, whole)
	CD._run(s, 0.5)
	d._arrive_tools()
	var bf := FxStage.make(42)
	bf.ctx.field = s.field
	s["bf"] = bf
	var road := d.field.road()
	var at := WarCatapult._point_on(road, 9.0)
	var way := (WarCatapult._point_on(road, 9.5) - at).normalized()
	var pit := HM._pit(s, at, 2.0)
	var log := {"met": "", "off": "", "apart": true}
	var laid := [false]
	CD._run(s, 75.0, func() -> void:
		pit.advance(CD.DT)
		for eng: Variant in [d.tower, d.catapult]:
			eng.tick(CD.DT)
		if not laid[0] and d.hazards.count() > 0:
			laid[0] = d.hazards.bridge(int(d.hazards.active()[0].id), at - way * 3.6, at + way * 3.6, 1.0)
		var pair := engines_meet(d)
		if pair != "" and log.met == "":
			log.met = "%s at %.1f s" % [pair, d.elapsed]
		var out := engines_out(d)
		for name: String in out:
			var g: Vector2 = out[name].ground_pos
			if g.distance_to(at) < 2.0 and not d.hazards.on_strip(int(d.hazards.active()[0].id), g) and log.off == "":
				log.off = "%s at %s" % [name, g])
	t.check(laid[0] and pit.fallen == 0, "a bridge lies over the pit on the road and nobody fell in")
	t.check(log.off == "" and log.met == "", "the engines cross it on its planks and one at a time (off it: '%s'; met: '%s')" % [log.off, log.met])
	for eng: Variant in [d.ram, d.tower, d.catapult]:
		t.check(eng.road_progress() > 13.0, "%s is over it (%.1f along its road)" % [eng.name, eng.road_progress()])
	t.check(absf(d.tower.aside + CrusadeDirector.ENGINE_LANE) < 0.05 and absf(d.catapult.aside - CrusadeDirector.ENGINE_LANE) < 0.05, "and the tower and the catapult are in their lanes again (%.2f, %.2f)" % [d.tower.aside, d.catapult.aside])
	HM._drop(s, [pit])


static func _muster(town: String, level: int) -> CrusadeMuster:
	var believers := 198 if town == "aldermere" else floori(Conquest.population("capital") * Conquest.CRUSADE_PERCENT / 100.0)
	return CrusadeMuster.make(town, believers, 0, level)


static func _battle(t, town: String, level: int, seed_: int) -> void:
	var s := CD._world(seed_, [], _muster(town, level), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	var step := [0]
	var off := {"most": 0, "at": 0.0, "who": {}}
	var met := {"looks": 0, "at": 0.0, "who": ""}
	var together := [0]
	var stood := {}  # squad id -> where each of its ranks stood a step ago
	var jump := {"most": 0.0, "who": "", "steps": 0, "over": 0}
	CD._run(s, SECONDS, func() -> void:
		for eng: Variant in [d.tower, d.catapult]:  # (the engine's frames tick them in the game; _run ticks the ram)
			if eng != null and is_instance_valid(eng):
				eng.tick(CD.DT)
		step[0] += 1
		_walked(d, stood, jump)
		if step[0] % STRIDE != 0:
			return
		var who := men_off(d)
		var n := 0
		for k: String in who:
			n += int(who[k])
		if n > int(off.most):
			off.most = n
			off.at = d.elapsed
			off.who = who
		var pair := engines_meet(d)
		if engines_out(d).size() > 1:
			together[0] += 1
		if pair != "":
			met.looks += 1
			if String(met.who) == "":
				met.who = pair
				met.at = d.elapsed)
	t.check(int(off.most) == 0, "%s level %d: nobody stands past the edge of the field in a whole battle of %.0f s (at most %d, at %.1f s: %s)" % [town, level, d.elapsed, int(off.most), float(off.at), str(off.who)])
	t.check(int(jump.steps) > 100000 and int(jump.over) == 0, "%s level %d: no rank of either side goes faster than a run in any step (%d of %d steps over %.1f units a second, the fastest %.1f: %s)" % [town, level, int(jump.over), int(jump.steps), RUN, float(jump.most), String(jump.who)])
	if d.muster.tools.size() > 0:
		t.check(int(together[0]) > 20, "%s level %d: two engines were on the road together (%d looks)" % [town, level, int(together[0])])
		t.check(int(met.looks) == 0, "%s level %d: no two engines stand in one another (%d looks, first %s at %.1f s)" % [town, level, int(met.looks), String(met.who), float(met.at)])
	CD._done(s)


## The most a rank may go, in units a second (test_crusade_great_host's run, and the little it allows on it).
const RUN := GH.RUN + 0.6


## How fast each rank of either side has gone since the last look. The one exception are men who are set into the field: a body beyond the map's edge or behind the gate is not drawn until it comes in
## (offstage, veiled), and a man away from his rank is a figure; each is looked at from the first step he stands in the ranks on the field.
static func _walked(d: CrusadeDirector, stood: Dictionary, jump: Dictionary) -> void:
	for list: Array[WarSquad] in [d.halcyon, d.ours, d.host_reserve]:
		for sq in list:
			if sq.ranks == null or sq.offstage:
				continue
			var id := sq.get_instance_id()
			var before: PackedVector2Array = stood.get(id, PackedVector2Array())
			var now := PackedVector2Array()
			for i in sq.ranks.size():
				var seen := sq.ranks.is_living(i) and sq.ranks.shown(i)
				now.append(sq.rank_world(i) if seen else Vector2.INF)
				if not seen or i >= before.size() or before[i] == Vector2.INF:
					continue
				var v := now[i].distance_to(before[i]) / CD.DT
				jump.steps += 1
				jump.over += 1 if v > RUN else 0
				if v > float(jump.most):
					jump.most = v
					jump.who = "%s/%s at %.1f s, shape %d, order %d" % [sq.unit(), String(d._role.get(sq, "")), d.elapsed, sq.shape(), sq.current_order]
			stood[id] = now


## The living past the edge of the field now, counted by "unit/role" and by what they are (a figure or a rank).
static func men_off(d: CrusadeDirector) -> Dictionary:
	var out := {}
	for list: Array[WarSquad] in [d.halcyon, d.ours]:
		for sq in list:
			if sq.offstage:
				continue
			var west: bool = sq.coming() or d._columns.has(sq) or d._homeward.has(sq)
			var key := "%s/%s" % [sq.unit(), String(d._role.get(sq, ""))]
			for p in sq.members():
				if is_instance_valid(p) and p.is_alive() and not p.parked and not p.inside and past(p.ground_pos, west):
					out[key + " fighters"] = int(out.get(key + " fighters", 0)) + 1
			for store: WarRanks in [sq.ranks, sq.rest]:
				if store == null:
					continue
				for i in store.size():
					if store.shown(i) and past(store.pos[i], west):
						out[key + " ranks"] = int(out.get(key + " ranks", 0)) + 1
	return out


static func past(g: Vector2, west: bool) -> bool:
	var m := WarField.MAP
	return g.y < m.position.y or g.y > m.end.y or g.x > m.end.x or (g.x < m.position.x and not west)


## The engines on the road or at their places that are not wrecks: name -> engine.
static func engines_out(d: CrusadeDirector) -> Dictionary:
	var out := {}
	if d.ram != null and is_instance_valid(d.ram) and not d.ram.wrecked():
		out["ram"] = d.ram
	if d.catapult != null and is_instance_valid(d.catapult) and not d.catapult.wrecked():
		out["catapult"] = d.catapult
	if d.tower != null and is_instance_valid(d.tower) and not d.tower.wrecked():
		out["tower"] = d.tower
	return out


## The first two engines whose drawn bodies meet now ("" for none).
static func engines_meet(d: CrusadeDirector) -> String:
	var out := engines_out(d)
	var names := out.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			if box(names[i], out[names[i]].ground_pos).intersects(box(names[j], out[names[j]].ground_pos)):
				return "%s and %s" % [names[i], names[j]]
	return ""


static func box(name: String, at: Vector2) -> Rect2:
	var r: Rect2 = BODY[name]
	r.position += Iso.ground_to_screen(at)
	return r
