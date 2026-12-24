extends RefCounted
## Crusade War 4 (Z3, the delta review's I-1 and I-2): no engine stands for good at a hole. Whatever lies across an engine's own way (its lane beside the road, the tower's last leg to its dock) it gets past
## once a bridge stands: over a bridge of its own, or, where the one bridge of that hole lies on another's way, by steering for that one. And one that stands for good beside a deck holds nobody up.
## Light: only the hazards, the lanes and the engines are stepped, stand-ins push, and a called bridge stands at once; _in_the_battle runs one whole, with its crew, its load and the bridge's builders.

const CD := preload("res://tests/test_crusade_director.gd")
const HM := preload("res://tests/test_war_hazard_march.gd")
const OF := preload("res://tests/test_crusade_on_the_field.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const DT := 0.1


static func run(t) -> void:
	await t.process_frame  # the hazards' registry reads the tree's group
	_beside_the_road(t)
	_one_crack_over_both(t)
	_across_all_three(t)
	_one_that_stays(t)
	_in_the_battle(t)


## A battle on road `road` and ford `ford` with its tools on the field, nothing stepped but what go() steps.
static func _stage(road: int, ford: int) -> Dictionary:
	var s := CD._world(1, [road, ford], OF._muster("aldermere", 5), Town.Look.DAY)
	CD._run(s, 0.5)
	(s.d as CrusadeDirector)._arrive_tools()
	var bf := FxStage.make(42)
	bf.ctx.field = s.field
	s["bf"] = bf
	return s


static func _road(d: CrusadeDirector, eng: Variant) -> PackedVector2Array:
	return WarTower.road_for(d.field) if eng is WarTower else d.field.road()


static func _lane(eng: Variant) -> float:
	return -CrusadeDirector.ENGINE_LANE if eng is WarTower else (CrusadeDirector.ENGINE_LANE if eng is WarCatapult else 0.0)


## The place on `road` at `x`: {s, at}.
static func _on(road: PackedVector2Array, x: float) -> Dictionary:
	var s := 0.0
	while WarCatapult._point_on(road, s).x < x and s < 200.0:
		s += 0.05
	return {"s": s, "at": WarCatapult._point_on(road, s)}


## Sets `eng` down in its lane at `x`, as it rolls, three stand-ins at it whom no pit knows.
static func _put(d: CrusadeDirector, eng: Variant, x: float) -> void:
	var on := _on(_road(d, eng), x)
	eng._s = on.s
	eng.aside = _lane(eng)
	eng.lane = _lane(eng)
	eng.ground_pos = (on.at as Vector2) + Vector2(0.0, _lane(eng))
	var hands: Array[Person] = [Person.new(), Person.new(), Person.new()]
	eng.crew = hands
	eng.new_crew_provider = Callable()
	eng._sync_position()


static func _there(eng: Variant) -> bool:
	return eng.is_emplaced() if eng is WarCatapult else eng.at_gate()


## Steps the engines of `who` at `hole` until each is at its place, or `limit` s: {"left": those that are not, "off": the first place one of them stood over the hole off its planks, "aside": how far
## beside its road each went, "met": the first two whose drawn bodies met}.
static func _go(d: CrusadeDirector, who: Array, hole: Node, limit := 400.0) -> Dictionary:
	var out := {"left": "", "off": "", "aside": {}, "met": ""}
	for step in roundi(limit / DT):
		hole.call(&"advance", DT)
		d._hazards_step(DT)
		_stand(d)
		d._engines_lanes()
		var all := true
		for eng: Variant in who:
			for p: Person in eng.crew:
				p.ground_pos = eng.ground_pos
			if not _there(eng) and not eng.wrecked():
				eng.tick(DT)
			all = all and _there(eng)
			out.aside[eng.name] = maxf(float(out.aside.get(eng.name, 0.0)), absf(float(eng.aside) - _lane(eng)))
			for area: Dictionary in d.hazards.active():
				if out.off == "" and d.hazards.past_edge(area.id, eng.ground_pos) < 0.0 and not d.hazards.on_strip(area.id, eng.ground_pos):
					out.off = "%s at %s" % [eng.name, eng.ground_pos]
		if out.met == "" and who.size() > 1:
			out.met = _meet(d, who)
		if all:
			break
	for eng: Variant in who:
		if not _there(eng):
			out.left += "%s%s at %s, %.2f aside; " % [eng.name, " wrecked" if eng.wrecked() else "", eng.ground_pos, eng.aside]
	return out


## A bridge that is called stands at once.
static func _stand(d: CrusadeDirector) -> void:
	for id: int in d._bridges:
		var br := d._bridge_of(id)
		if br != null and br.live() and br.stage() != WarBridge.Stage.STANDING:
			br._stand()


static func _meet(d: CrusadeDirector, who: Array) -> String:
	var kind := {d.ram: "ram", d.tower: "tower", d.catapult: "catapult"}
	for i in who.size():
		for j in range(i + 1, who.size()):
			var over := OF.box(kind[who[i]], who[i].ground_pos).intersection(OF.box(kind[who[j]], who[j].ground_pos)).size
			if minf(over.x, over.y) > OF.CORNER:
				return "%s at %s and %s at %s" % [kind[who[i]], who[i].ground_pos, kind[who[j]], who[j].ground_pos]
	return ""


static func _away(d: CrusadeDirector, but: Array) -> void:
	for eng: Variant in [d.ram, d.tower, d.catapult]:
		if not but.has(eng):
			eng.ground_pos = Vector2(-39.0, 0.0)
			eng._s = 0.0


## The hole is known now.
static func _open(d: CrusadeDirector, hole: Node) -> void:
	hole.call(&"advance", DT)
	d.hazards.poll()


## A pit beside the middle of the road, over an engine's lane; and one on the tower's last leg, which is no road of anyone else's.
static func _beside_the_road(t) -> void:
	for road in 3:
		var ford := road % 2
		for row: Array in [["tower", 11.0, -2.4, "a pit 2.4 north of the road"], ["catapult", 7.5, 2.4, "a pit 2.4 south of the road"], ["tower", 28.0, -1.4, "a pit on its last leg"]]:
			var s := _stage(road, ford)
			var d: CrusadeDirector = s.d
			var eng: Variant = d.get(row[0])
			_away(d, [eng])
			var mid: Vector2 = _on(_road(d, eng), row[1]).at
			var hole := HM._pit(s, mid + Vector2(0.0, row[2]), LightOfSolaris.RADIUS)  # (at level 1: its edge as drawn lies 0.07 short of the road's middle)
			_put(d, eng, float(row[1]) - 7.0)
			var got := _go(d, [eng], hole)
			t.check(got.left == "" and got.off == "", "road %d: the %s gets past %s (left: '%s'; off the planks: '%s')" % [road, row[0], row[3], got.left, got.off])
			t.check(d._bridges.size() == 1, "over one bridge (%d)" % d._bridges.size())
			HM._drop(s, [hole])


## One crack across the road and the tower's last leg, square to the road and aslant both ways. With the tower first at it, and with the bridge on the road already, some way aside of the tower's.
static func _one_crack_over_both(t) -> void:
	for road in 3:
		for deg: float in [-35.0, 0.0, 35.0]:
			for first in [true, false]:
				var s := _stage(road, road % 2)
				var d: CrusadeDirector = s.d
				_away(d, [d.tower])
				var at: Vector2 = _on(d.field.road(), 25.0).at
				var way := Vector2(0.0, 9.0).rotated(deg_to_rad(deg))
				var hole := HM._crack(s, at - way, at + way, 1.1)
				_open(d, hole)
				if not first:
					var on := d.hazards.blocks(d.field.road()[4], d.field.road()[5], 0.0)
					d._call_bridge({"id": int(on.id), "kind": on.kind, "enter": on.enter, "dir": (d.field.road()[5] - d.field.road()[4]).normalized(), "side": WarSquad.SIDE_HALCYON, "goal": WarField.GATE_AT})
					_stand(d)
				_put(d, d.tower, 12.0)
				var got := _go(d, [d.tower], hole)
				var words := "road %d, a crack %.0f degrees aslant, %s: the tower" % [road, deg, "the tower first at it" if first else "its bridge on the road"]
				t.check(got.left == "" and got.off == "", "%s reaches its dock (left: '%s'; off the planks: '%s')" % [words, got.left, got.off])
				t.check(d._bridges.size() == 1 and absf(d.tower.aside) < 0.05, "%s crossed the hole's one bridge and stands at the dock, not beside it (%d; %.2f)" % [words, d._bridges.size(), d.tower.aside])
				if not first and road != 0 and deg <= 0.0:  # (aslant the other way the crack ends short of the tower's leg on road 2, and the deck lies near it on road 1)
					t.check(float(got.aside[d.tower.name]) > CrusadeDirector.ENGINE_LANE + 1.0, "%s went %.1f aside for it" % [words, got.aside[d.tower.name]])
				HM._drop(s, [hole])


## All three come to one hole at a time: each in its turn, none through another, and each to its place.
static func _across_all_three(t) -> void:
	for road in 3:
		for kind: String in ["pit", "crack"]:
			var s := _stage(road, road % 2)
			var d: CrusadeDirector = s.d
			var at: Vector2 = _on(d.field.road(), 1.0).at
			var hole: Node = HM._pit(s, at, 2.2) if kind == "pit" else HM._crack(s, at - Vector2(2.0, 6.0), at + Vector2(2.0, 6.0), 1.1)
			for eng: Variant in [d.ram, d.tower, d.catapult]:
				_put(d, eng, -8.0)
			var got := _go(d, [d.ram, d.tower, d.catapult], hole)
			t.check(got.left == "" and got.off == "", "road %d: the three engines get past a %s on the road (left: '%s'; off the planks: '%s')" % [road, kind, got.left, got.off])
			t.check(got.met == "", "and none stands in another (%s)" % got.met)
			HM._drop(s, [hole])


## An engine that will never move again, clear of the planks, is no reason to wait for it; one left on the planks bars them.
static func _one_that_stays(t) -> void:
	for row: Array in [["catapult", 4.6, true, "a catapult set up just past the deck"], ["ram", 4.6, true, "a ram left by its last crew just past the deck"], ["ram", 0.0, false, "a ram left by its last crew on the deck"]]:
		var s := _stage(1, 0)
		var d: CrusadeDirector = s.d
		var other: Variant = d.get(row[0])
		_away(d, [d.tower, other])
		var road := d.field.road()
		var at: Vector2 = _on(road, 13.0).at
		var hole := HM._pit(s, at, 2.2)
		_open(d, hole)
		var id := int(d.hazards.active()[0].id)
		d.hazards.bridge(id, at - Vector2(3.4, 0.0), at + Vector2(3.4, 0.0), 1.0)
		_put(d, d.tower, 4.0)
		_put(d, other, 13.0 + float(row[1]))
		if other is WarCatapult:
			other._emplaced = true
		else:
			var none: Array[Person] = []
			other.crew = none
		var past := [false]
		for step in roundi(120.0 / DT):
			hole.advance(DT)
			d._hazards_step(DT)
			d._engines_lanes()
			for p: Person in d.tower.crew:
				p.ground_pos = d.tower.ground_pos
			d.tower.tick(DT)
			past[0] = past[0] or d.tower.ground_pos.x > at.x + 5.0
		t.check(d.hazards.on_strip(id, other.ground_pos) != bool(row[2]), "(%s: %s)" % [row[3], other.ground_pos])
		t.check(past[0] == bool(row[2]) and not d.tower.wrecked(), "%s %s (the tower at %s)" % [row[3], "holds nobody up" if row[2] else "bars it", d.tower.ground_pos])
		HM._drop(s, [hole])


## The whole of it, once: the tower with its own crew and load comes to a pit on its last leg, calls the bridge, the host's men fetch the timber and build it, and it docks.
static func _in_the_battle(t) -> void:
	var s := _stage(1, 0)
	var d: CrusadeDirector = s.d
	var tower: WarTower = d.tower
	_away(d, [tower])
	var on := _on(WarTower.road_for(d.field), 19.0)
	tower._s = on.s
	tower.ground_pos = (on.at as Vector2) + Vector2(0.0, tower.aside)
	var men: Array = tower.crew + d._tower_load.members()
	for i in men.size():
		men[i].ground_pos = tower.ground_pos + Vector2(-1.2 - 0.4 * float(i / 4), 0.5 * float(i % 4) - 0.75)
	var mid: Vector2 = _on(WarTower.road_for(d.field), 27.0).at
	var hole := HM._pit(s, mid + Vector2(0.0, -1.4), 2.2)
	var log := {"built": -1.0, "docked": -1.0}
	CD._run(s, 260.0, func() -> void:
		hole.advance(DT)
		for p: Variant in men:
			if is_instance_valid(p) and p.is_alive():
				p.health = 1000.0  # (our archers' arrows are not the matter here, nor how the battle goes)
		d.morale.ours = 100.0
		d.morale.theirs = 100.0
		if log.docked < 0.0:
			tower.tick(DT)
		for id: int in d._bridges:
			if log.built < 0.0 and d._bridge_of(id) != null and d._bridge_of(id).stage() == WarBridge.Stage.STANDING:
				log.built = d.elapsed
		if log.docked < 0.0 and tower.is_docked():
			log.docked = d.elapsed)
	t.check(log.built > 0.0, "the host's men build the bridge the tower asked for on its last leg (%.0f s)" % log.built)
	t.check(log.docked > log.built and not tower.wrecked(), "and the tower crosses it and docks (%.0f s; it stands at %s)" % [log.docked, tower.ground_pos])
	HM._drop(s, [hole])
