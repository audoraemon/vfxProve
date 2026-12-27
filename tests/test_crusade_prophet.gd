extends RefCounted
## Crusade War 4, the Battle Line (Task 13, ruling BL-44): nobody of ours holds the front any more and our Prophet stands behind it alone. Halcyon's foot does not stop before him to press an empty line:
##  - whoever pressed our front and whoever waited behind others goes for him, and none of them stands idle;
##  - he dead and only the archers on the wall left, nobody runs after him: they stand before our wall again;
##  - a company that rallies has its front back, and they share it again;
##  - a body still on the road, or with a pit before it, comes to him all the same, and one that had gone round an end of our line.
## Aldermere's dev host (test_crusade_director's world, seed 1), its bodies set down before our line; our spirit is kept up, for it is the bodies that are looked at. Read through get() so the file loads
## without the rule (RED).

const TD := preload("res://tests/test_crusade_director.gd")
const BL := preload("res://tests/test_crusade_battle_line.gd")
const Re := preload("res://tests/test_crusade_reserve.gd")
const Wrap := preload("res://tests/test_crusade_wrap.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const DT := TD.DT
const F := Vector2.LEFT
## Nobody stands idle before him this long, and by then somebody has struck him.
const SOON := 10.0


static func run(t) -> void:
	await t.process_frame  # (the hazards' registry reads the tree's group)
	for off: float in [3.0, 4.0, 5.0, 6.0, -4.0, -5.0]:
		for k in 2:
			_dxv(off, k)
	for k in 42:
		_dxr(k)
	_alone(t)
	_rallies(t)
	_past_our_front(t)
	_from_the_road(t)
	_round_a_pit(t)
	_round_an_end(t)
	_empty_bar(t)


## Two bodies press the two halves of our front and a third waits in rows behind them (both ends of our line are told taken), everybody lasting.
static func _pressed() -> Dictionary:
	var s := Wrap._empty()
	var d: CrusadeDirector = s.d
	Wrap._hardy(d)
	var b := Wrap._fill(d)
	BL._put(d, b[2], 16.0, 1.0)
	s["b"] = b
	_go(s, 20.0)
	return s


## Runs `seconds` with our spirit full and nobody sent round an end. Gives {"struck": when the Prophet was first struck (INF: never), "idle": the longest any of the bodies stood still with nobody of it fighting}.
static func _go(s: Dictionary, seconds: float, each := Callable()) -> Dictionary:
	var d: CrusadeDirector = s.d
	var from := d.elapsed
	var hp := d.prophet.health if is_instance_valid(d.prophet) else 0.0
	var lg := {"next": d.elapsed, "struck": INF, "idle": 0.0}
	var still := {}  # a body's place in the list -> [where its lead was, for how long]
	TD._run(s, seconds, func() -> void:
		d.morale.ours = WarMorale.START
		d.set("_wrap_t", 999.0)
		if d.elapsed >= float(lg.next):
			lg.next = d.elapsed + 1.0
			d._share_front({1: 1, -1: 1})
		if float(lg.struck) == INF and is_instance_valid(d.prophet) and d.prophet.health < hp:
			lg.struck = d.elapsed - from
		for k in (s.b as Array).size():
			var b: WarBattalion = s.b[k]
			var was: Array = still.get(k, [b.lead(), 0.0])
			var fights := 0
			for sq in b.members():
				fights += sq.fighting()
			still[k] = [b.lead(), 0.0 if fights > 0 or b.lead().distance_to(was[0]) > 0.02 else float(was[1]) + DT]
			lg.idle = maxf(float(lg.idle), still[k][1])
		if each.is_valid():
			each.call())
	return lg


## The companies `names` and both halves of the reserve fall to the last man.
static func _fell(d: CrusadeDirector, names: Array) -> void:
	for name: String in names:
		Wrap._fell_company(d, name)
	for i in 2:
		for sq in d._half_squads(i):
			for k in sq.ranks.size() if sq.ranks != null else 0:
				sq.ranks.hp[k] = 1.0
			for p in sq.members():
				p.health = 1.0
			Re._kill(d, sq)


static func _before_him(d: CrusadeDirector, b: WarBattalion) -> float:
	return (b.lead() - d.line_front()).dot(F)


## Where each body stands and what it does.
static func _told(d: CrusadeDirector, b: Array[WarBattalion]) -> String:
	var out := PackedStringArray(["front %s, Prophet %s" % ["none" if d._front_now().is_empty() else "held", "%.0f" % d.prophet.health if is_instance_valid(d.prophet) and d.prophet.is_alive() else "dead"]])
	for body in b:
		var books := PackedStringArray()
		for name: String in ["_places", "_waits", "_press_to", "_pressing", "_wraps", "_routes", "_at_prophet"]:
			if Wrap._book(d, name).has(body):
				books.append(name)
		var f := 0
		for sq in body.members():
			f += sq.fighting()
		out.append("%s %.1f before our front, %d fight, %s" % [WarSquad.Order.keys()[body.current_order()], _before_him(d, body), f, " ".join(books)])
	return "; ".join(out)


static func _alone(t) -> void:
	var s := _pressed()
	var d: CrusadeDirector = s.d
	var b: Array[WarBattalion] = s.b
	t.check(Wrap._book(d, "_places").size() == 2 and Wrap._book(d, "_waits").has(b[2]), "(two bodies press our front, the third waits behind them)")
	_fell(d, ["left", "centre", "right"])
	var lg := _go(s, SOON + 2.0)
	t.check(d._front_now().is_empty() and d.prophet.is_alive() and d.archers_on_wall() > 0, "(nobody holds our front: the Prophet stands alone, archers on the wall)")
	t.check(float(lg.struck) <= SOON, "he is struck within %.0f s of our last man's fall (%.1f)" % [SOON, lg.struck])
	t.check(float(lg.idle) < SOON, "none of the bodies stands idle that long (%.1f s)" % lg.idle)
	t.check(b[2].lead().distance_to(d.prophet.ground_pos) < 1.0, "whoever waited behind the others goes for him too (%.1f off)" % b[2].lead().distance_to(d.prophet.ground_pos))
	# He falls: only the archers are left. The bodies stand before our wall as they did before, and press nobody's ground behind it.
	d.prophet.health = 1.0
	_go(s, 5.0)
	t.check(not is_instance_valid(d.prophet) or not d.prophet.is_alive(), "(he falls)")
	_go(s, 15.0)
	var out := PackedStringArray()
	var stand := 0
	for body in b:
		stand += 1 if body.current_order() == WarSquad.Order.PRESS and _before_him(d, body) > 0.0 else 0
		out.append("%s %.1f" % [WarSquad.Order.keys()[body.current_order()], _before_him(d, body)])
	t.check(d.phase == CrusadeDirector.Phase.BATTLE and stand == b.size(), "nobody runs after the dead: they stand pressing before our front again (%s)" % ", ".join(out))
	t.check(Wrap._book(d, "_at_prophet").is_empty(), "and none is still sent after him")
	if is_instance_valid(d.prophet):
		(s.crowd as Crowd).soldiers.erase(d.prophet)
		(s.field as EnemyField).remove(d.prophet)
		d.prophet.free()
	_go(s, 3.0)
	t.check(d.phase == CrusadeDirector.Phase.BATTLE, "nor once his body is gone")
	TD._done(s)


## Our centre runs, the other companies and the reserve have fallen: they go for the Prophet; the centre rallies, and it is its front they share again.
static func _rallies(t) -> void:
	var s := _pressed()
	var d: CrusadeDirector = s.d
	var b: Array[WarBattalion] = s.b
	_fell(d, ["left", "right"])
	var scare := {"next": d.elapsed}
	var lg := _go(s, 8.0, func() -> void:
		if d.elapsed < float(scare.next):
			return
		scare.next = d.elapsed + 1.0
		for sq: WarSquad in Re.Co.company(d, "centre").squads:
			for p in sq.members():
				if p.mind == Person.Mind.FIGHT:
					p.stop_fighting()  # (whoever fights hears no fright)
		Re._frighten(d, "centre", 12.0))
	t.check(d._front_now().is_empty() and BL._judged(d, "centre").broken, "(our centre runs, nobody else is left)")
	t.check(float(lg.struck) <= SOON, "the bodies go for the Prophet (%.1f)" % lg.struck)
	for i in 40:
		if not d._front_now().is_empty():
			break
		_go(s, 1.0)
	t.check(not d._front_now().is_empty(), "(the centre has rallied)")
	_go(s, 2.0)
	t.check(Wrap._book(d, "_places").size() >= 1, "a body has its place there again (%d)" % Wrap._book(d, "_places").size())
	lg = _go(s, 25.0)
	t.check(float(lg.idle) < SOON, "and none of the others stands idle behind our line meanwhile (%.1f s)" % lg.idle)
	var at_it := 0
	for body in b:
		at_it += 1 if Wrap._at_place(d, body) else 0
	t.check(at_it >= 1, "before the company that is back a body presses at its place (%d)" % at_it)
	t.check(Wrap._book(d, "_at_prophet").is_empty(), "none is sent after him any more (%s)" % _told(d, b))
	TD._done(s)


static func _dxv(off: float, k: int) -> void:
	var s := _pressed()
	var d: CrusadeDirector = s.d
	var b: Array[WarBattalion] = s.b
	if k == 1:
		_go(s, 3.0)
	d._waits.erase(b[2])
	b[2].place_at(d.prophet.ground_pos + F.orthogonal() * off, F.orthogonal() * -signf(off))
	Wrap._book(d, "_at_prophet")[b[2]] = true
	var lg := _go(s, 20.0)
	print("DXV off %.0f at %d s: struck after %.1f, _at_prophet %s" % [off, 20 + 3 * k, lg.struck, Wrap._book(d, "_at_prophet").has(b[2])])
	TD._done(s)


static func _dxr(n: int) -> void:
	var s := _pressed()
	var d: CrusadeDirector = s.d
	var b: Array[WarBattalion] = s.b
	_go(s, 0.35 * n)
	_fell(d, ["left", "right"])
	var scare := {"next": d.elapsed}
	_go(s, 8.0, func() -> void:
		if d.elapsed < float(scare.next):
			return
		scare.next = d.elapsed + 1.0
		for sq: WarSquad in Re.Co.company(d, "centre").squads:
			for p in sq.members():
				if p.mind == Person.Mind.FIGHT:
					p.stop_fighting()
		Re._frighten(d, "centre", 12.0))
	for i in 40:
		if not d._front_now().is_empty():
			break
		_go(s, 1.0)
	var at := d.elapsed
	var pr := func() -> String:
		var p := d.prophet
		var near := 0
		for sq in d.halcyon:
			for q in sq.members():
				near += 1 if q.is_alive() and q.ground_pos.distance_to(p.ground_pos) < 1.0 else 0
		var ps: WarSquad = null
		for sq in d.ours:
			if sq.members().has(p):
				ps = sq
		return "%s mind %d hp %.0f near %d order %s lead %s slot %s leash %s" % [p.ground_pos.snappedf(0.1), p.mind, p.health, near, WarSquad.Order.keys()[ps.current_order] if ps else "-", ps.lead().snappedf(0.1) if ps else "-", ps.slot_of(p).snappedf(0.1) if ps else "-", p.leash]
	print("DXS %d rallied %.1f prophet %s" % [n, at, pr.call()])
	_go(s, 2.0)
	var clear := -1.0
	var tn := 0
	var tt := 0
	for k in 25:
		_go(s, 1.0)
		for x in b:
			if Wrap._book(d, "_at_prophet").has(x):
				tt += 1
				tn += 1 if x.has_method("turning") and x.turning() else 0
		if clear < 0.0 and Wrap._book(d, "_at_prophet").is_empty():
			clear = d.elapsed - at
		if k % 8 == 0:
			print("DXS   +%d prophet %s | %s" % [k + 3, pr.call(), " | ".join(b.map(func(x: WarBattalion) -> String: return "%s %s ap %s" % [WarSquad.Order.keys()[x.current_order()], x.lead().snappedf(0.1), Wrap._book(d, "_at_prophet").has(x)]))])
	var at_it := 0
	for body in b:
		at_it += 1 if Wrap._at_place(d, body) else 0
	print("DXS %d END none sent after him: %s (first after %.0f s), at its place %d, turning %d of %d, hp lost %.0f" % [n, Wrap._book(d, "_at_prophet").is_empty(), clear, at_it, tn, tt, 1.0e6 - d.prophet.health])
	TD._done(s)


## A body that went past our front for him has no place there when our companies are back (two others have them): it does not stand and wait behind our line. It goes on for him; he dead, it seeks our front.
static func _past_our_front(t) -> void:
	var s := _pressed()
	var d: CrusadeDirector = s.d
	var b: Array[WarBattalion] = s.b
	d._waits.erase(b[2])
	b[2].place_at(d.prophet.ground_pos + F.orthogonal() * 4.0, F.orthogonal() * -1.0)
	Wrap._book(d, "_at_prophet")[b[2]] = true
	var lg := _go(s, SOON)
	t.check(Wrap._book(d, "_places").size() == 2 and not Wrap._book(d, "_places").has(b[2]), "(the front is held, and two others have its places)")
	t.check(float(lg.struck) <= SOON and Wrap._book(d, "_at_prophet").has(b[2]), "the body behind our line goes on for him (struck after %.1f s; %s)" % [lg.struck, _told(d, b)])
	d.prophet.health = 1.0
	_go(s, 25.0)
	t.check(not is_instance_valid(d.prophet) or not d.prophet.is_alive(), "(he falls)")
	t.check(Wrap._book(d, "_at_prophet").is_empty() and Wrap._book(d, "_waits").has(b[2]) and _before_him(d, b[2]) > CrusadeDirector.CONTACT_GAP, "then it comes back before our front and waits its turn there (%s)" % _told(d, b))
	TD._done(s)


## The third body is still on the road when our last man falls: it does not end its road before an empty line.
static func _from_the_road(t) -> void:
	var s := _pressed()
	var d: CrusadeDirector = s.d
	var b: Array[WarBattalion] = s.b
	BL._put(d, b[2], 26.0, 1.0)
	d._press_to.erase(b[2])
	d._waits.erase(b[2])
	var front := d._front_point(CrusadeDirector.CONTACT_GAP, b[2].lead())
	d._routes[b[2]] = {"pts": [front + F * 18.0, front + F * 9.0], "i": 0, "then": WarSquad.Order.CHARGE, "to": front, "live": true, "press": true}
	b[2].order(WarSquad.Order.MARCH, front + F * 18.0)
	_go(s, 1.0)
	_fell(d, ["left", "centre", "right"])
	var lg := _go(s, 30.0)
	t.check(b[2].lead().distance_to(d.prophet.ground_pos) < 1.0, "a body on the road goes on to him (%.1f off, its order %s)" % [b[2].lead().distance_to(d.prophet.ground_pos), WarSquad.Order.keys()[b[2].current_order()]])
	t.check(float(lg.idle) < SOON, "and stands idle nowhere on its way (%.1f s)" % lg.idle)
	TD._done(s)


## A pit lies between the body that waited and the Prophet: it goes round it and comes to him, and nobody walks in.
static func _round_a_pit(t) -> void:
	var s := _pressed()
	var d: CrusadeDirector = s.d
	var b: Array[WarBattalion] = s.b
	BL._away(d, b[0])
	BL._away(d, b[1])
	BL._put(d, b[2], 16.0, 1.0)
	d._press_to.erase(b[2])
	b[2].order(WarSquad.Order.PRESS, b[2].lead())
	var bf := FxStage.make(41)
	bf.ctx.field = s.field
	var r := 0.9
	var pit_at: Vector2 = b[2].lead().lerp(d.prophet.ground_pos, 0.5)
	var pit := SolarisPit.new().setup(s.field, pit_at, r, 1.0)
	bf.ctx.world.add_child(pit)
	pit.armed = true
	_fell(d, ["left", "centre", "right"])
	var into := [0]
	_go(s, 40.0, func() -> void:
		for sq in d.halcyon:
			for p in sq.members():
				if p.is_alive() and p.ground_pos.distance_to(pit_at) < r - 0.05:
					into[0] += 1)
	t.check(b[2].lead().distance_to(d.prophet.ground_pos) < 1.0, "a body goes round a pit on its way to him (%.1f off, its order %s)" % [b[2].lead().distance_to(d.prophet.ground_pos), WarSquad.Order.keys()[b[2].current_order()]])
	t.check(into[0] == 0, "and nobody walks into it (%d frames)" % into[0])
	pit.free()
	FxStage.drop(bf)
	TD._done(s)


## A body that had gone round an end of our line and presses there with nobody left to fight: three paces from him it stood until somebody else had come (g175 of the gate, 11 s).
static func _round_an_end(t) -> void:
	var s := Wrap._empty()
	var d: CrusadeDirector = s.d
	Wrap._hardy(d)
	var b := Wrap._fill(d)
	for k in [1, 2]:  # (nobody else comes)
		BL._away(d, b[k])
	BL._put(d, b[0], 0.5, 2.5)
	b[0].order(WarSquad.Order.PRESS, b[0].lead())
	Wrap._book(d, "_wraps")[b[0]] = {"s": 1, "to": b[0].lead(), "at": d.elapsed, "idle": 0}
	_fell(d, ["left", "centre", "right"])
	var one: Array[WarBattalion] = [b[0]]
	s["b"] = one
	var lg := _go(s, SOON)
	t.check(float(lg.struck) <= SOON, "whoever had gone round an end of our line goes for him too (struck at %.1f; %s)" % [lg.struck, _told(d, one)])
	t.check(not Wrap._book(d, "_wraps").has(b[0]), "and is a body of the front again: the line has no end to press")
	TD._done(s)


## BL-45: what the player reads as an empty bar is a rout. One whole point left shows 1 %; below it the bar shows nothing and the battle is lost.
static func _empty_bar(t) -> void:
	var s := Wrap._empty()
	var d: CrusadeDirector = s.d
	d.morale.ours = 1.0
	TD._run(s, 1.0)
	t.check(d.phase == CrusadeDirector.Phase.BATTLE and is_equal_approx(float(d.war_bar().ours), 0.01), "with one point left the bar shows it (%.3f) and the battle goes on" % d.war_bar().ours)
	for i in 40:  # (to the step right after a look: a rank's death or a blow at the gate may end the battle between two of them, and the bar must be made anew then)
		if d._look_t == 0.0:
			break
		TD._run(s, TD.DT)
	t.check(d._look_t == 0.0, "the look is just over")
	d.morale.ours = 0.9
	TD._run(s, 1.0)
	t.check(d.phase == CrusadeDirector.Phase.LOST and d.reason() == "routed", "with less our host breaks (%s)" % d.reason())
	t.check(float(d.war_bar().ours) == 0.0, "and the bar shows nothing left (%.3f)" % d.war_bar().ours)
	TD._done(s)
