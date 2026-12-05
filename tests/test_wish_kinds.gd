extends RefCounted
## v0.11 M1 the rest of the pool (spec §5.3): "Save my child" -- waits until engaged (a cast near the child or the soldier;
## the tag's click is the HUD's), then the soldier drags the child toward the Citadel's gate; stopped or turned within 45 s
## grants it, the child dead, the gate reached or the time out fails it (review focus 2); the soldier felled before it is
## engaged by the god's own cast engages and grants it, by any other hand fails it (controller ruling); "Lead my brother
## out" -- whispered to a gate, he escapes; "Show yourself to my family" -- three shown (2026-11-19: a power cast where each sees
## it, no longer a whisper). The pool is the spec's eight. 2026-11-19 (Discord #ideas "Wish not clear"): every wish says what to do
## (WishDef.how), and one only Mind Whisper can grant is not drawn for a loadout without it.

const DT := 0.05


static func run(t) -> void:
	_pool(t)
	_rescue(t)
	_rally(t)
	_early(t)
	_mercy(t)
	_family(t)
	_people(t)
	_hows(t)
	_no_needs(t)
	_same_choose(t)


static func _world(loadout := PackedStringArray()) -> Dictionary:
	var def := TierBook.board("vigil_flame")
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = def.response_profile(ResponseProfile.DEFAULT)
	crowd.spawn()
	var rules := Rules.new().setup(loadout if not loadout.is_empty() else def.default_loadout, null, env, field, crowd, town, def)
	rules.caster = func(_s: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	return {"env": env, "town": town, "field": field, "world": world, "crowd": crowd, "rules": rules}


static func _done(s: Dictionary) -> void:
	var rules: Rules = s.rules
	rules.teardown()
	rules.free()
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.world as Node).free()


static func _def(id: String) -> WishDef:
	for d in WishBook.pool():
		if d.id == id:
			return d
	return null


static func _wish(s: Dictionary, id: String, seed_n := 3) -> Wish:
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	var w := _def(id).instance()
	return w if w.choose(s.crowd, s.town, r, []) else null


static func _arrive(p: Person, at: Vector2) -> void:
	p.ground_pos = at
	p._goal = Vector2.INF
	p._path = PackedVector2Array()


static func _pool(t) -> void:
	var ids := []
	for d in WishBook.pool():
		ids.append(d.id)
	t.check(ids == ["moneylender", "watchtower", "tax_collector", "informer", "child", "brother", "sign", "family", "bailiff",
		"neighbours", "bully", "pressed", "barn", "sergeant", "heretic", "family_out", "zealot", "priest"], "the pool: M1's eight in the spec's order, then M2's two, then M3's two, then M4's two, then M5's two, then M6's two (%s)" % [ids])
	var child := _def("child")
	t.check(child.text == "Save my child" and child.category == &"salvation" and child.reward == 15 and Array(child.clashes) == ["unaware_town"]
		and _def("brother").text == "Get my brother out of the town" and _def("brother").reward == 10
		and _def("family").text == "Show yourself to my family" and _def("family").reward == 10, "their words and rewards")
	var s := _world()
	var drawn := false
	for n in range(1, 21):
		var r := RandomNumberGenerator.new()
		r.seed = n
		var got := WishBook.draw(WishBook.pool(), 8, PackedStringArray(["unaware_town"]), s.crowd, s.town, r)
		for w in got:
			drawn = drawn or w.def.id == "child"
			w.release()
	t.check(not drawn, "Save my child is never heard in an unaware town")
	_done(s)


static func _rescue(t) -> void:
	var s := _world()
	var w := _wish(s, "child") as RescueWish
	t.check(w != null and w.child.profile.family == w.wisher.profile.family and w.child != w.wisher
		and w.soldier.soldier and w.soldier.corps == Person.Corps.NONE, "the child of the wisher's household, and a soldier")
	t.check(w.timed() and w.waiting() and not w.engaged and w.check(s.rules) == Objective.Status.PENDING, "it waits, unengaged")
	var labels := []
	for tag in w.tags():
		labels.append(tag.label)
	t.check(labels == ["THE CHILD", "SOLDIER", Wish.WISHER_LABEL], "the child, the soldier and the wisher tagged (%s)" % [labels])
	w.on_cast("doom", w.child.ground_pos + Vector2(RescueWish.ENGAGE_REACH + 1.0, 0.0))
	t.check(not w.engaged, "a cast too far from them does not engage it")
	w.on_cast("doom", w.child.ground_pos + Vector2(RescueWish.ENGAGE_REACH - 0.2, 0.0))
	t.check(w.engaged and not w.waiting() and w.soldier.mind == Person.Mind.DUTY and not w.engage(),
		"one near the child engages it: the soldier sets out; once only")
	t.check(w.hud_text(s.rules) == "Save my child (+0) 0:45", "its clock shows (%s)" % w.hud_text(s.rules))
	_arrive(w.soldier, w.child.ground_pos)
	w.step(s.rules, RescueWish.RETARGET)
	t.check(w.dragging and w.child.mind == Person.Mind.DUTY and w.soldier.goal().distance_to(RescueWish.GATE) < 1.5,
		"he takes the child toward the Citadel's gate")
	w.soldier.mind = Person.Mind.CONFUSED
	t.check(w.check(s.rules) == Objective.Status.DONE and w.child.mind != Person.Mind.DUTY, "turned: granted, the child let go")
	_done(s)

	var late := _world()
	var l := _wish(late, "child") as RescueWish
	l.engage()
	l.step(late.rules, RescueWish.SECONDS + 1.0)
	t.check(l.check(late.rules) == Objective.Status.FAILED and l.soldier.mind != Person.Mind.DUTY, "45 s gone: failed, the soldier let go")
	_done(late)

	var gate := _world()
	var g := _wish(gate, "child") as RescueWish
	g.engage()
	g.dragging = true
	_arrive(g.soldier, g._gate)
	t.check(g.check(gate.rules) == Objective.Status.FAILED, "the gate reached: failed")
	_done(gate)

	var lost := _world()
	var c := _wish(lost, "child") as RescueWish
	(lost.field as EnemyField).kill(c.child, &"doom")
	t.check(c.check(lost.rules) == Objective.Status.FAILED and c.tags().is_empty(), "the child dead, unengaged: failed (review focus 2)")
	_done(lost)

	var stopped := _world()
	var k := _wish(stopped, "child") as RescueWish
	k.engage()
	(stopped.field as EnemyField).kill(k.soldier, &"doom")
	t.check(k.check(stopped.rules) == Objective.Status.DONE, "the soldier dead: granted")
	_done(stopped)


## Final review, item 1: the town's rally (City Emergency, the first Citadel hit, Judgement's start) sends every corps-less
## soldier to the ring, an engaged rescuer included. That is the town's order, not the god's: the wish stays pending and he
## is sent back on his errand. Only the god's own effects turn him.
static func _rally(t) -> void:
	var s := _world()
	var w := _wish(s, "child") as RescueWish
	w.engage()
	w.step(s.rules, DT)
	t.check(w.soldier.mind == Person.Mind.DUTY, "(set-up) the engaged soldier is on his errand")
	(s.crowd as Crowd).rally()
	t.check(w.soldier.mind == Person.Mind.RALLY, "(set-up) the rally sent him to the ring")
	t.check(w.check(s.rules) == Objective.Status.PENDING, "the town's rally does not grant the rescue")
	w.step(s.rules, RescueWish.RETARGET)
	t.check(w.soldier.mind == Person.Mind.DUTY and w.soldier.goal().distance_to(w.child.ground_pos) < 1.5
		and w.check(s.rules) == Objective.Status.PENDING, "he is back on his errand toward the child, the wish still pending")
	_arrive(w.soldier, w.child.ground_pos)
	w.step(s.rules, RescueWish.RETARGET)
	w.soldier.send_to_post(Vector2.ZERO)
	t.check(w.check(s.rules) == Objective.Status.PENDING, "a POST order is no turning either")
	w.step(s.rules, RescueWish.RETARGET)
	t.check(w.dragging and w.soldier.mind == Person.Mind.DUTY and w.soldier.goal().distance_to(RescueWish.GATE) < 1.5,
		"back on his errand with the child, he drags them to the gate")
	_done(s)

	for m: int in [Person.Mind.PANIC, Person.Mind.FLEE, Person.Mind.WHISPERED, Person.Mind.COMPELLED]:
		var o := _world()
		var x := _wish(o, "child") as RescueWish
		x.engage()
		x.step(o.rules, DT)
		x.soldier.mind = m as Person.Mind
		t.check(x.check(o.rules) == Objective.Status.DONE, "the god's own effect (mind %d) turns him: granted" % m)
		_done(o)


## The controller's ruling: engagement is judged first. The soldier felled before the wish is engaged engages it and grants
## it if the god's own cast felled him; any other hand fails it.
static func _early(t) -> void:
	var god := _world(PackedStringArray(["whisper", "doom", "discord"]))
	var a := _wish(god, "child") as RescueWish
	var slot: int = (god.rules as Rules).loadout.find("doom")
	t.check(slot >= 0 and (god.rules as Rules).cast(slot, a.soldier.ground_pos + Vector2(8.0, 0.0)) == null,
		"(set-up) a Silent Doom goes out, far from the soldier")
	(god.field as EnemyField).kill(a.soldier, &"doom")
	t.check(a.waiting() and a.check(god.rules) == Objective.Status.DONE and a.engaged and not a.waiting(),
		"the soldier felled by the god's own cast before it is engaged: it engages, and is granted")
	_done(god)

	var other := _world()
	var b := _wish(other, "child") as RescueWish
	(other.field as EnemyField).kill(b.soldier, &"fire")
	t.check(b.check(other.rules) == Objective.Status.FAILED and not b.engaged,
		"the soldier felled by any other hand before it is engaged: failed, no reward")
	_done(other)

	var gone := _world()
	var c := _wish(gone, "child") as RescueWish
	c.soldier.die(&"fire", Vector2.INF)
	t.check(c.check(gone.rules) == Objective.Status.FAILED, "the soldier dead some other way, unannounced, before it is engaged: failed")
	_done(gone)

	var click := _world()
	var d := _wish(click, "child") as RescueWish
	t.check(d.engage() and d.engaged and not d.engage(), "a click on its tag (engage()) engages it, once")
	_done(click)


static func _mercy(t) -> void:
	var s := _world()
	var w := _wish(s, "brother") as MercyWish
	var exit: Vector2 = MercyWish.exits()[0]
	_arrive(w.target, exit)
	w.step(s.rules, DT)
	t.check(w.check(s.rules) == Objective.Status.PENDING, "at a gate unwhispered and calm: nothing")
	var escaped := (s.crowd as Crowd).escaped_count
	w.target.whisper(exit, 8.0)
	_arrive(w.target, exit)
	w.step(s.rules, DT)
	t.check(w.check(s.rules) == Objective.Status.DONE and (s.crowd as Crowd).escaped_count == escaped + 1
		and not (s.crowd as Crowd).citizens.has(w.target), "whispered to a gate: he escapes, granted")
	var dead := _wish(s, "brother", 8) as MercyWish
	(s.field as EnemyField).kill(dead.target, &"doom")
	t.check(dead.check(s.rules) == Objective.Status.FAILED, "dead first: failed")
	_done(s)
	_mercy_scared(t)
	_mercy_set_down(t)


## The brother frightened near a gate is aimed at it and escapes (Wish Rework spec §4).
static func _mercy_scared(t) -> void:
	var s := _world()
	var w := _wish(s, "brother") as MercyWish
	var exit: Vector2 = MercyWish.exits()[1]
	_arrive(w.target, exit + Vector2(0.0, -4.0))
	w.target.mind = Person.Mind.PANIC
	t.check(MercyWish.frightened(w.target) and not MercyWish.frightened(w.wisher), "PANIC is a fright; a calm wisher is not")
	w.step(s.rules, DT)
	t.check(w.target.has_goal() and w.check(s.rules) == Objective.Status.PENDING,
		"a frightened brother is aimed at a way out, and not yet out")
	_arrive(w.target, exit)
	w.step(s.rules, DT)
	t.check(w.check(s.rules) == Objective.Status.DONE, "frightened at a gate: he escapes, granted")
	_done(s)


## A brother set down outside the walls is out after OUT_HOLD, not before.
static func _mercy_set_down(t) -> void:
	var s := _world()
	var w := _wish(s, "brother") as MercyWish
	var far := City.current().town().position - Vector2(6.0, 6.0)
	_arrive(w.target, far)
	t.check(Walls.outside(far), "the test spot lies outside the walls")
	w.step(s.rules, MercyWish.OUT_HOLD * 0.5)
	t.check(w.check(s.rules) == Objective.Status.PENDING, "outside for half the hold: not yet")
	w.step(s.rules, MercyWish.OUT_HOLD * 0.6)
	t.check(w.check(s.rules) == Objective.Status.DONE, "outside for the hold: out, granted")
	_done(s)


static func _family(t) -> void:
	var s := _world()
	var w := _wish(s, "family") as FamilyWish
	var near := true
	for p: Person in w.family:
		near = near and p != w.wisher and p.profile.home.distance_to(w.wisher.profile.home) <= FamilyWish.REACH
	t.check(w.family.size() == FamilyWish.COUNT and near, "three living near the wisher's home")
	var first: Person = w.family[0]
	first.whisper(first.ground_pos + Vector2(1.0, 0.0), 8.0)
	w.step(s.rules, DT)
	t.check(w.check(s.rules) == Objective.Status.PENDING and w.hud_text(s.rules) == "Show yourself to my family (+0) 0 / 3",
		"a whisper alone shows the god to nobody (2026-11-19: shown is a power seen) (%s)" % w.hud_text(s.rules))
	w.on_cast("smite", first.ground_pos + Vector2(FamilyWish.SEE + 1.0, 0.0))
	t.check(w.shown.is_empty(), "a cast beyond SEE is not seen")
	first.inside = true
	w.on_cast("smite", first.ground_pos)
	t.check(w.shown.is_empty(), "nor by a member indoors")
	first.inside = false
	w.on_cast("smite", first.ground_pos + Vector2(1.0, 0.0))
	t.check(w.check(s.rules) == Objective.Status.PENDING and w.hud_text(s.rules) == "Show yourself to my family (+0) 1 / 3",
		"a power cast where one sees it: one shown (%s)" % w.hud_text(s.rules))
	w.on_cast("smite", first.ground_pos)
	t.check(w.shown.size() == 1, "each counts once")
	for p: Person in w.family:
		w.on_cast("ember", p.ground_pos)
	t.check(w.check(s.rules) == Objective.Status.DONE, "all three shown: granted")
	var other := _wish(s, "family", 11) as FamilyWish
	(s.field as EnemyField).kill(other.family[1], &"doom")
	t.check(other.check(s.rules) == Objective.Status.FAILED, "one dead before being shown: failed")
	_done(s)


## Each sets its people aside for the Descent to reserve (Task 6), and a choose that fails takes nobody.
static func _people(t) -> void:
	var s := _world()
	var r := _wish(s, "child") as RescueWish
	t.check(r.people().size() == 3 and r.people().has(r.child) and r.people().has(r.soldier), "Save my child sets aside the wisher, child and soldier")
	var m := _wish(s, "brother") as MercyWish
	t.check(m.people().size() == 2 and m.people().has(m.target), "Get my brother out of the town sets aside the wisher and him")
	var f := _wish(s, "family") as FamilyWish
	t.check(f.people().size() == 1 + FamilyWish.COUNT, "Show yourself to my family sets aside the wisher and the three")
	var taken := []
	var bare := _def("brother").instance() as MercyWish
	var crowd: Crowd = s.crowd
	var only: Array[Person] = Wish.lay(crowd, taken)
	taken.append_array(only.slice(1))
	t.check(not bare.choose(crowd, s.town, RandomNumberGenerator.new(), taken) and taken.size() == only.size() - 1,
		"a brother with no second citizen to name takes nobody")
	_done(s)


## Every wish of the pool says exactly what to do, and names the tag it points at; none names a power (Wish Rework: outcome only).
static func _hows(t) -> void:
	var bare := PackedStringArray()
	for d in WishBook.pool():
		if d.how == "" or d.how.length() > 60:
			bare.append(d.id)
	t.check(bare.is_empty(), "every wish has a how-line of at most 60 characters (none or too long: %s)" % [bare])
	t.check(_def("family").how == "Cast a power where each FAMILY member sees it", "Show yourself to my family says what it did")
	t.check(_def("brother").how == "Lead, banish or scare the BROTHER out of the town"
		and _def("family_out").how == "Lead, banish or scare each of the FAMILY out of the town"
		and _def("neighbours").how == "Show each NEIGHBOUR a wonder without hurting him"
		and _def("priest").how == "Show the DOUBTING PRIEST a wonder without hurting him", "the four rewritten wishes name the outcome")
	var d := _def("neighbours")
	t.check(WishBook.routable(d, PackedStringArray(["smite", "ember"])) and WishBook.routable(d, PackedStringArray()),
		"a wish with no routes can be reached from any loadout")
	var routed := WishDef.make("x", "x", &"malice", 1, RuinWish)
	routed.routes = [PackedStringArray(["a", "b"]), PackedStringArray(["c"])]
	t.check(not WishBook.routable(routed, PackedStringArray(["a"])) and WishBook.routable(routed, PackedStringArray(["a", "b"]))
		and WishBook.routable(routed, PackedStringArray(["c", "z"])) and WishBook.routable(routed, PackedStringArray()),
		"a routed wish needs one whole set inside the loadout; an unknown loadout skips nothing")
	var s := _world()
	var defs := WishBook.pool()
	var heard := {}
	for seed_n in 8:
		var r := RandomNumberGenerator.new()
		r.seed = seed_n
		for w in WishBook.draw(defs, 6, PackedStringArray(), s.crowd, s.town, r, PackedStringArray(["smite", "deathmark"])):
			heard[w.def.id] = true
	t.check(heard.has("brother") or heard.has("neighbours") or heard.has("family_out"),
		"a Ruin/Death loadout hears the old whisper wishes now (%s)" % [heard.keys()])
	_done(s)


## No wish names a power in its words or settings, and WishDef has no `needs` (Wish Rework spec §2).
static func _no_needs(t) -> void:
	var powers := ["whisper", "smite", "ember", "deathmark"]
	var named := PackedStringArray()
	for d in WishBook.pool():
		var words := [d.how.to_lower(), d.text.to_lower()]
		for v in d.params.values():
			if v is String:
				words.append(v.to_lower())
		for w in words:
			for key in powers:
				var re := RegEx.create_from_string("\\b%s\\b" % key)
				if re.search(w) != null:
					named.append("%s:%s" % [d.id, key])
	t.check(named.is_empty(), "no wish names a power (%s)" % [named])
	t.check(not ("needs" in _def("brother")), "WishDef has no needs")


## Who each of the four rewritten wishes names, as indices into the crowd's citizens ("wisher:others"), on seeds 1-5; recorded before the
## Wish Rework (WR-2) changed what grants them, so a night that drew one draws the same people.
const CHOSEN := {
	"brother": ["13,105", "47,34", "55,34", "109,202", "52,205"],
	"family_out": ["13,175,94,171", "47,209,128,46", "55,217,216,135", "109,28,190,112", "52,18,68,77"],
	"neighbours": ["13,171,12,93", "47,46,211,130", "55,216,54,135", "109,192,193,31", "52,18,68,77"],
	"priest": ["13,22", "47,90", "55,56", "109,183", "53,115"],
}


static func _sig(s: Dictionary, w: Wish) -> String:
	var out := []
	for p in w.people():
		out.append(str((s.crowd as Crowd).citizens.find(p)))
	return ",".join(out)


static func _same_choose(t) -> void:
	var s := _world()
	var got := {}
	for id in CHOSEN:
		got[id] = []
		for n in range(1, 6):
			var w := _wish(s, id, n)
			got[id].append(_sig(s, w) if w != null else "none")
			if w != null:
				w.release()
	for id in CHOSEN:
		t.check(got[id] == CHOSEN[id], "%s chooses the same people as before the rework, seeds 1-5 (%s)" % [id, got[id]])
	_done(s)
