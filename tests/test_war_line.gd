extends RefCounted
## Hold the line (Crusade War 3 Task 2, spec 3.2-3.4, CW3-3 to CW3-10; the Battle Line, Task 4): our spears and veterans stand as one shield line whose front two rows fight from their slots within a
## leash, woken ranks among them, whose rows behind wait, answer only a foe at their own blade and step up file by file; a pressed file bends and eases; a member that breaks is an event; Halcyon's foot ends in line one reach before ours and
## presses; nobody chases; the god's hand is never fought by the leash; the brawlers are the flank guard. Headless on the squad test's strip, and on the director test's War Field.

const Rig := preload("res://tests/test_war_squad.gd")
const Bat := preload("res://tests/test_war_battalion.gd")
const Dir := preload("res://tests/test_crusade_director.gd")
const Host := preload("res://tests/test_war_ranks_powers.gd")
const DT := 0.05
## Our line stands here (x), facing west on the strip.
const LINE_AT := Vector2(8.0, -20.0)
## The most our two front rows stand off their slots on the mean in the contact fight: 0.12 measured (worst man 1.1); a line that drifts, or whose men are not made good after a blow, passes it.
const STRAY_MEAN := 0.25


static func run(t) -> void:
	_leash_on_a_person(t)
	_contact(t)
	_rear_strikes_back(t)
	_step_up(t)
	_bend(t)
	_one_rank_shortens(t)
	_gods_hand(t)
	_neutral(t)
	_director_line(t)
	_flank_guard(t)
	_march_formed(t)
	_front_two_rows(t)
	for side: int in [WarSquad.SIDE_OURS, WarSquad.SIDE_HALCYON]:
		_leash_of_the_front(t, side)
	_no_line_as_before(t)


## Our line: a centre company of eight files (the Battle Line, BL-2): four veterans in the middle of its front row and twenty spears in the places after them, one grid whose front row stands at LINE_AT.
static func _our_line(s: Dictionary) -> Dictionary:
	var out := {}
	for row: Array in [["vets", "F4", "shield_veteran", 4, 0], ["spears", "F1", "militia_spear", 20, 4]]:
		var spec := {"members": [{"unit": row[1], "design": row[2], "n": row[3], "role": "", "stats": WarUnits.stats(row[1])}], "tint": Color(0.3, 0.7, 0.4), "wide": {"files": 8, "row0": 0, "seat0": row[4]}}
		var sq := WarSquad.make(s.d, WarSquad.SIDE_OURS, spec, LINE_AT, (s.squads as Array).size())
		for p in sq.members():
			(s.all as Array).append(p)
		(s.squads as Array).append(sq)
		sq.hold_line = true
		sq.order(WarSquad.Order.HOLD, LINE_AT)
		out[row[0]] = sq
	return out


## Halcyon's footmen: a block of 26 (three squads), hold_line, charging a point CONTACT_GAP before our front rank, pressing there.
static func _their_block(s: Dictionary, from: Vector2) -> WarBattalion:
	var b := Bat._block(s, WarSquad.SIDE_HALCYON, from, 9, 3, "H1")
	for m in b.members():
		m.hold_line = true
	return b


static func _step(s: Dictionary, blocks: Array, seconds: float, each := Callable()) -> void:
	Bat._run(s, blocks, seconds, each)


## The leash on a Person: a fighter never sets a goal beyond it, lets a foe that draws off go, and a whisper's order is never fought by it.
static func _leash_on_a_person(t) -> void:
	var s := Rig._world()
	var a: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(1)], Vector2(0.0, -20.0))
	var b: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 1)], Vector2(4.0, -20.0), 1)
	var me: Person = a.members()[0]
	var foe: Person = b.members()[0]
	me.ground_pos = Vector2(0.0, -20.0)
	foe.ground_pos = Vector2(4.0, -20.0)
	me._sync_position()
	foe._sync_position()
	foe.hold_pace(Rig.PIN, 0.0)
	me.leash = {"at": Vector2(0.0, -20.0), "r": 0.5}
	me.fight(foe, 30.0, 0.5, Person.FightRule.TARGET_ONLY, 8.0)
	var far := 0.0
	for i in roundi(6.0 / DT):
		Person.frame_no += 1
		me.frame(DT)
		foe.frame(DT)
		far = maxf(far, me.ground_pos.distance_to(Vector2(0.0, -20.0)))
	t.check(far <= 0.6, "a leashed fighter never goes farther than his leash from his slot after a foe 4 away (%.2f)" % far)
	t.check(me.mind != Person.Mind.FIGHT, "a foe beyond the leash and his reach ends the fight (he went back to his post)")
	# a foe within the leash and reach is fought: he steps to the leash's edge and strikes
	foe.ground_pos = Vector2(1.2, -20.0)
	foe._sync_position()
	me.ground_pos = Vector2(0.0, -20.0)
	me._sync_position()
	me.leash = {"at": Vector2(0.0, -20.0), "r": 0.5}
	me.fight(foe, 30.0, 0.5, Person.FightRule.TARGET_ONLY, 8.0)
	var h0 := foe.health
	for i in roundi(4.0 / DT):
		Person.frame_no += 1
		me.frame(DT)
		foe.frame(DT)
	t.check(foe.health < h0 and me.ground_pos.distance_to(Vector2(0.0, -20.0)) <= 0.6, "a foe within leash plus reach is struck from within the leash (%.2f hurt, %.2f out)" % [h0 - foe.health, me.ground_pos.distance_to(Vector2(0.0, -20.0))])
	# the god's hand: a whisper's attack order is never on the leash
	foe.ground_pos = Vector2(5.0, -20.0)
	foe._sync_position()
	me.ground_pos = Vector2(0.0, -20.0)
	me._sync_position()
	me.leash = {"at": Vector2(0.0, -20.0), "r": 0.5}
	var took := me.whisper_fight(foe, 30.0, 0.5)
	var reached := 0.0
	for i in roundi(8.0 / DT):
		Person.frame_no += 1
		me.frame(DT)
		foe.frame(DT)
		reached = maxf(reached, me.ground_pos.x)
	t.check(took and reached > 2.0, "a whisper's order is never fought by the leash (he went %.1f out)" % reached)
	Rig._done(s)


## Contact: our line against 26 footmen. The front ranks stand about a reach apart, nobody of ours strays past his leash, the rows behind the two fighting ones never fight, and the line holds.
static func _contact(t) -> void:
	var s := Rig._world()
	var mine := _our_line(s)
	var contact := LINE_AT + Vector2(-0.9, 0.0)
	var theirs := _their_block(s, contact + Vector2(-14.0, 0.0))
	theirs.order(WarSquad.Order.CHARGE, contact)
	var st := {"pressed": false, "t": 0.0, "stray": 0.0, "stray_sum": 0.0, "stray_n": 0, "rear_fights": 0, "lean_stray": 0.0, "gaps": [], "n": 0, "swung": 0.0, "swung_n": 0}
	_step(s, [theirs], 90.0, func() -> void:
		st.t += DT
		if not st.pressed and theirs.lead().distance_to(contact) <= 0.6:
			theirs.order(WarSquad.Order.PRESS, contact)
			st.pressed = true
			st.t = 0.0
		if not st.pressed:
			return
		var mine_sq: Array[WarSquad] = [mine.vets, mine.spears]
		for m in mine_sq:
			for p in m.members():
				var slot := m.slot_of(p)
				if slot == Vector2.INF or p.held_by_god():
					continue
				var rank := m.fight_row(p)
				var off := p.ground_pos.distance_to(slot)
				if rank < WarSquad.FIGHT_ROWS:
					st.stray = maxf(st.stray, off)
					st.stray_sum += off
					st.stray_n += 1
				elif p.mind == Person.Mind.FIGHT:
					st.lean_stray = maxf(st.lean_stray, off)
		for m in theirs.members():
			for p in m.members():
				if m.fight_row(p) >= WarSquad.FIGHT_ROWS and p.mind == Person.Mind.FIGHT:
					st.rear_fights += 1
		if st.t > 3.0 and theirs.members().size() >= 2:  # (as long as it is a block: the last member alone is a plain squad that turns to its own foe; it lasts 14 to 16 s here, as the blows fall)
			st.swung = maxf(st.swung, absf(rad_to_deg(theirs.facing.angle())))  # (our line stands straight ahead of him, along x)
			st.swung_n += 1
		if st.t > 3.0 and st.t < 23.0 and Person.frame_no % 10 == 0:
			var sum := 0.0
			var cnt := 0
			for m in theirs.members():
				for p in m.members():
					if m.rank_of(p) != 0:
						continue
					var nearest := INF
					for q in mine_sq:
						for e in q.members():
							nearest = minf(nearest, p.ground_pos.distance_to(e.ground_pos))
					sum += nearest
					cnt += 1
			if cnt > 0:
				(st.gaps as Array).append(sum / float(cnt)))
	var gaps: Array = st.gaps
	var mean := 0.0
	for g in gaps:
		mean += float(g)
	mean /= float(maxi(gaps.size(), 1))
	t.check(st.pressed and gaps.size() > 10, "Halcyon's block reaches the contact point and presses (%d samples)" % gaps.size())
	t.check(mean >= 0.4 and mean <= 1.2, "the two front ranks stand about a reach apart for twenty seconds (Halcyon's front rank is %.2f from the nearest of ours, mean)" % mean)
	var stray_mean: float = float(st.stray_sum) / float(maxi(int(st.stray_n), 1))
	print("T4 contact: stray mean %.3f, worst %.3f" % [stray_mean, st.stray])
	t.check(stray_mean <= STRAY_MEAN, "our two front rows stand on their slots on the whole (mean %.2f off, worst %.2f: a blow shoves a man, the line makes it good)" % [stray_mean, st.stray])
	t.check(st.lean_stray <= WarSquad.REAR_LEAN + 0.25, "a row behind them strikes from its slot, a lean at most (worst %.2f)" % st.lean_stray)
	t.check(st.swung < 35.0 and st.swung_n > 200, "a pressing block keeps its front to our line, whoever stands nearest to one of its members (it swung at most %.0f degrees in %d samples)" % [st.swung, st.swung_n])
	t.check(st.rear_fights == 0, "a row behind Halcyon's two front ones never fights (%d fights seen)" % st.rear_fights)
	var hurt := 0
	for m in theirs.members():
		hurt += m.started() - m.alive()
	t.check(hurt > 0, "the line strikes: footmen fall (%d down after 90 s)" % hurt)
	Rig._done(s)


## CW3 fix wave: foes that come at the back of a holding line (riders and knights go to the rear rank of the nearer end) meet blows from the rear rank, which never stands and dies unanswered.
static func _rear_strikes_back(t) -> void:
	var s := Rig._world()
	var vets: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._melee("H2", "militia_spear", 12)], LINE_AT, 0)
	vets.hold_line = true
	vets.order(WarSquad.Order.HOLD, LINE_AT)
	Rig._run(s, 2.0)
	var rear := 0
	for p in vets.members():
		if vets.rank_of(p) >= 2:
			rear += 1
	t.check(rear >= 3, "twelve spears in four ranks stand with a rear rank (%d)" % rear)
	var raid: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 6)], LINE_AT + Vector2(12.0, 0.0), 1)
	raid.order(WarSquad.Order.CHARGE, LINE_AT + Vector2(3.0, 0.0))
	var st := {"rear_fights": 0, "rear_hits": 0}
	var hp := {}
	Rig._run(s, 40.0, func() -> void:
		for p in vets.members():
			if vets.rank_of(p) >= 2 and p.mind == Person.Mind.FIGHT:
				st.rear_fights += 1
		for q in raid.members():
			var was: float = hp.get(q, q.health)
			if q.health < was:
				st.rear_hits += 1
			hp[q] = q.health)
	var down: int = raid.started() - raid.alive()
	t.check(st.rear_fights > 0, "the rear rank of a holding line fights a foe that came at its back (%d fight frames)" % st.rear_fights)
	t.check(down > 0 or st.rear_hits > 0, "the rear rank lands blows on the raiders (%d down, %d hits)" % [down, st.rear_hits])
	Rig._done(s)


## A man of the front rank falls and the man behind him in the same file steps up within two seconds; the file closes, nobody crosses to fill it.
static func _step_up(t) -> void:
	var s := Rig._world()
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(10)], LINE_AT)
	sq.hold_line = true
	sq.order(WarSquad.Order.HOLD, LINE_AT)
	Rig._run(s, 2.0)
	var front: Person = null
	var behind: Person = null
	for p in sq.members():
		if sq.rank_of(p) == 0 and (front == null or p.ground_pos.y < front.ground_pos.y):
			front = p
	var slot0 := sq.slot_of(front)
	for p in sq.members():
		if sq.rank_of(p) == 1 and absf(p.ground_pos.y - front.ground_pos.y) < 0.4:
			behind = p
	t.check(front != null and behind != null, "ten spears stand two ranks of five")
	var behind_file := WarFormation.file_of("F1", WarFormation.Shape.LINE, 10, sq._slot_of[behind])
	var front_file := WarFormation.file_of("F1", WarFormation.Shape.LINE, 10, sq._slot_of[front])
	t.check(behind_file == front_file, "the man behind stands in the same file (%d, %d)" % [front_file, behind_file])
	front.die(&"test")
	Rig._run(s, 2.0)
	var d := behind.ground_pos.distance_to(slot0)
	t.check(sq.rank_of(behind) == 0 and d < 0.35, "the man behind stepped up into the front slot within 2 s (%.2f off)" % d)
	var moved := 0
	for p in sq.members():
		if p != behind and sq.slot_of(p) != Vector2.INF and p.ground_pos.distance_to(sq.slot_of(p)) > 0.5:
			moved += 1
	t.check(moved <= 1, "nobody else crossed to fill the hole (%d figures off their slots)" % moved)
	Rig._done(s)


## A file facing three foes bends back by BEND_STEP a look, no further than BEND_MAX, and eases forward when they go.
static func _bend(t) -> void:
	var s := Rig._world()
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(10)], LINE_AT)
	sq.hold_line = true
	sq.order(WarSquad.Order.HOLD, LINE_AT)
	var foes_sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 3)], Vector2(-26.0, -20.0), 1)
	Rig._run(s, 2.0)
	var front: Person = null
	for p in sq.members():
		if sq.rank_of(p) == 0 and (front == null or p.ground_pos.y < front.ground_pos.y):
			front = p
	var file := WarFormation.file_of("F1", WarFormation.Shape.LINE, 10, sq._slot_of[front])
	var foes: Array[Person] = []
	var k := 0
	for p in foes_sq.members():
		p.hold_pace(Rig.PIN, 0.0)
		p.ground_pos = front.ground_pos + Vector2(-0.6, (float(k) - 1.0) * 0.2)
		p._sync_position()
		foes.append(p)
		k += 1
	var worst := 0.0
	var first := -1.0
	for i in 10:
		sq._update_bend([front] as Array[Person], foes)
		if first < 0.0:
			first = sq.file_bend(file)
		worst = maxf(worst, sq.file_bend(file))
	t.near(first, WarSquad.BEND_STEP, 0.001, "pressed by three foes, the file steps back one step a look")
	t.near(worst, WarSquad.BEND_MAX, 0.001, "and no further than BEND_MAX (%.2f)" % worst)
	var slot_back := sq.slot_of(front)
	t.check(slot_back.x > LINE_AT.x + WarSquad.BEND_MAX - 0.05, "its slots are bent back (slot x %.2f, line %.1f)" % [slot_back.x, LINE_AT.x])
	for i in 6:
		sq._update_bend([front] as Array[Person], [] as Array[Person])
	t.check(sq.file_bend(file) == 0.0, "when the pressure goes the file eases forward again")
	for step: float in [0.19, -0.19]:  # (a footman's march in a look)
		for i in 3:
			sq._update_bend([front] as Array[Person], foes)
		var was := sq.file_bend(file)
		sq._lead += sq.facing * step
		sq._update_bend([front] as Array[Person], [foes_sq.members()[0]] as Array[Person])
		t.near(was - sq.file_bend(file), WarSquad.BEND_STEP * (0.5 if step > 0.0 else 1.0), 0.001, "while the squad walks %s the file eases forward %s" % (["on", "half as fast"] if step > 0.0 else ["back", "as ever"]))
	Rig._done(s)


## Eight in one rank with two fallen from the middle: the line closes from its ends (the slots are centre-out), and nobody is left behind.
static func _one_rank_shortens(t) -> void:
	var s := Rig._world()
	var spec := {"unit": "F4", "design": "shield_veteran", "n": 8, "role": "", "stats": WarUnits.stats("F4")}
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [spec], LINE_AT)
	sq.hold_line = true
	sq.order(WarSquad.Order.HOLD, LINE_AT)
	Rig._run(s, 2.0)
	var mids: Array[Person] = []
	for p in sq.members():
		if int(sq._slot_of[p]) <= 1:
			mids.append(p)
	for p in mids:
		p.die(&"test")
	Rig._run(s, 8.0)
	var used := []
	for p in sq.members():
		used.append(int(sq._slot_of[p]))
	used.sort()
	t.check(used == [0, 1, 2, 3, 4, 5], "six left in one rank hold the first six slots, centre out (%s)" % str(used))
	var far := 0.0
	for p in sq.members():
		far = maxf(far, p.ground_pos.distance_to(sq.slot_of(p)))
	t.check(far < 1.0, "and have closed on them (worst %.2f off)" % far)
	Rig._done(s)


## The leash never fights the god's hand: a figure the squad finds whispered, confused or down is off the leash at once.
static func _gods_hand(t) -> void:
	var s := Rig._world()
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(10)], LINE_AT)
	sq.hold_line = true
	sq.order(WarSquad.Order.HOLD, LINE_AT)
	Rig._run(s, 2.0)
	var leashed := 0
	for p in sq.members():
		if not p.leash.is_empty():
			leashed += 1
	t.check(leashed == 10, "a standing line's figures are all on the leash (%d of 10)" % leashed)
	var a: Person = sq.members()[0]
	var b: Person = sq.members()[1]
	a.mind = Person.Mind.WHISPERED
	b.mind = Person.Mind.CONFUSED
	sq._look()
	t.check(a.leash.is_empty() and b.leash.is_empty(), "a whispered figure and a confused one are off the leash")
	Rig._done(s)


## Neutral: a squad that is not a line (hold_line false, no leash) fights as it did, and its figures carry no leash.
static func _neutral(t) -> void:
	var s := Rig._duel_world()
	Rig._run(s, 20.0)
	var any := false
	for p: Person in s.all:
		any = any or not p.leash.is_empty()
	t.check(not any, "no figure of a plain squad is ever leashed")
	t.check(not (s.squads[0] as WarSquad).hold_line and not (s.squads[1] as WarSquad).loose, "a plain squad holds no line and is no mob")
	Rig._done(s)


## The director: the line's flags, the front point one reach before the veterans, Halcyon's routes ending there and pressing, the banner of a broken member once with its side word.
static func _director_line(t) -> void:
	var s := Dir._world(1, [], CrusadeMuster.make("aldermere", 198, 4))
	var d: CrusadeDirector = s.d
	var lines := 0
	var vets := 0
	var halcyon_lines := 0
	for sq in d.ours:
		var kind := String(d._role[sq])
		if kind == "line" or kind == "gate":
			lines += 1 if sq.hold_line else 0
		if kind == "gate":
			vets += 1
	for sq in d.halcyon:
		var kind := String(d._role[sq])
		if (kind == "line" or kind == "hold") and sq.hold_line:
			halcyon_lines += 1
	t.check(lines > 0 and vets > 0 and halcyon_lines > 0, "our spears and veterans and Halcyon's footmen and pikes hold a line (%d, %d, %d)" % [lines, vets, halcyon_lines])
	var a := d._anchors
	var fp := d._front_point(CrusadeDirector.CONTACT_GAP, a.line)
	t.near(fp.x, float(a.line.x) - CrusadeDirector.CONTACT_GAP, 0.001, "the front point is CONTACT_GAP before our front rank")
	var ends_ok := true
	for r in d._routes.values():
		var rd: Dictionary = r
		if rd.has("ts") and not rd.has("shoot_i") and bool(rd.get("press", false)):
			var to: Vector2 = rd.to
			ends_ok = ends_ok and absf(to.x - fp.x) < 0.001
	t.check(ends_ok, "Halcyon's foot routes end at the contact point")
	# the late push ends one reach before our front rank too, and the movers press there on arriving
	Dir._run(s, 3.0)
	d.elapsed = 100.0
	d._last_engage = 0.0
	d._last_push = -100.0
	d._push()
	var press_ok := not d._press_to.is_empty()
	for mover: Variant in d._press_to:
		var to: Vector2 = d._press_to[mover]
		press_ok = press_ok and absf(to.x - fp.x) < 0.001
	t.check(press_ok, "Halcyon's late push closes to CONTACT_GAP before our front rank, not inside it (%d movers)" % d._press_to.size())
	var first_mover: Variant = d._press_to.keys()[0]
	var spot: Vector2 = d._press_to[first_mover]
	if first_mover is WarBattalion:
		(first_mover as WarBattalion).place_at(spot, Vector2.LEFT)
	else:
		(first_mover as WarSquad).snap(spot, Vector2.LEFT)
	d._press_look()
	t.check(not d._press_to.has(first_mover) and first_mover.current_order() == WarSquad.Order.PRESS if first_mover is WarBattalion else not d._press_to.has(first_mover) and (first_mover as WarSquad).current_order == WarSquad.Order.PRESS, "a mover that stands at its point takes the PRESS order")
	# a member of the line breaks: the banner names its place once, a cue sounds
	var cues: Array[StringName] = []
	d.cue.connect(func(kind: StringName, _at: Vector2) -> void: cues.append(kind))
	var member: WarSquad = null
	for sq in d.ours:
		if sq.in_company() and member == null:
			member = sq
	t.check(member != null and member.place_in_block() == "left" and member.lead().y > 2.0, "our first company stands on the left (%s)" % (member.place_in_block() if member != null else "none"))
	var before := (s.banners as Array).size()
	member._broken = true
	d._line_look()
	d._line_look()
	var told := 0
	for b in (s.banners as Array).slice(before):
		told += 1 if String(b) == CrusadeDirector.BANNER_LINE_BREAKS % "ON THE LEFT" else 0
	t.check(told == 1 and cues.has(WarSound.LINE_BREAKS), "the break is bannered once with its side word and cued (%d)" % told)
	# a turned footmen's squad stands at the line's end as a block
	var host: WarSquad = null
	for sq in d.halcyon:
		if String(d._role[sq]) == "line" and host == null and sq.alive() > 0:
			host = sq
	d._turn(host)
	t.check(host.hold_line and host.side == WarSquad.SIDE_OURS and host.current_order == WarSquad.Order.MARCH, "a turned footmen's squad holds a line of its own")
	var crew_turn: WarSquad = d._crew_squad
	t.check(crew_turn != null and not crew_turn.hold_line, "the ram's crew never holds a line")
	Dir._done(s)


## The brawlers are the reserve: two halves behind our line, holding their posts, no man farther from his place than a man of the line (LEASH_FIGHT; it was 5.0 when they were the flank guard).
static func _flank_guard(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	var posts := []
	var halves := 0
	for e in d._ours_plan:
		if String(e.kind) == "charge":
			halves += 1
			posts.append((e.sq as WarSquad).lead())
			t.check((e.sq as WarSquad).loose and is_equal_approx((e.sq as WarSquad).loose_leash, WarSquad.LEASH_FIGHT), "a half is loose, leashed to LEASH_FIGHT")
			t.check((e.sq as WarSquad).current_order == WarSquad.Order.HOLD, "and holds its post")
	t.check(halves >= 2, "the brawlers stand in two halves at least (%d)" % halves)
	var sides := 0
	for p: Vector2 in posts:
		sides |= 1 if p.y < 0.0 else 2
	t.check(sides == 3 and posts.has(d._anchors.reserve[0]) and posts.has(d._anchors.reserve[1]), "one half to each side of the gate, at the reserve's posts (%s)" % str(posts))
	d.elapsed = 30.0
	d._stages()
	var still := true
	for e in d._ours_plan:
		if String(e.kind) == "charge":
			still = still and (e.sq as WarSquad).current_order == WarSquad.Order.HOLD
	t.check(still, "at 20 s the brawlers do not run out any more")
	Dir._done(s)


## CW3 review: Halcyon's blocks march formed. Over the approach (first 60 s of the march, sampled each second after a 10 s settle) every living Halcyon foot block's mean slot error stays
## under FORMED_MEAN at levels 1, 5 and 7 (the worst block's mean over the window is checked, not a single instant).
const FORMED_MEAN := 0.6


static func _march_formed(t) -> void:
	for level in [1, 5, 7]:
		var s: Dictionary = Dir._world(1, [], CrusadeMuster.make("aldermere", 198, 0, level))
		var d: CrusadeDirector = s.d
		var sum := {}
		var cnt := {}
		Dir._run(s, 10.0)
		for sec in 50:
			Dir._run(s, 1.0)
			for sq in d.halcyon:
				if sq.alive() < 3 or sq.current_order != WarSquad.Order.MARCH or sq._rides():
					continue
				var err := 0.0
				var n := 0
				for p in sq.members():
					var at := p.ground_pos
					if sq.resting(p):
						at = sq.rest.world_of(sq.rest_row(p))  # (Crusade War 4 A6: a man at rest is the row drawn for him; counting only the awake measured the few who were not yet in their places)
						# (A6 fix 1: his row stands at his slot by construction, so he passes by definition; a row stepping to a slot that has changed is read at its drawn point, as it is shown.
						# The awake are still measured at their own ground_pos.)
					elif p.parked:
						continue  # (Crusade War 4 A4: a man of a column still beyond the map's edge waits there, hidden, till his slot crosses it)
					var sl := sq.slot_of(p)
					if sl != Vector2.INF:
						err += at.distance_to(sl)
						n += 1
				if n > 0:
					sum[sq] = float(sum.get(sq, 0.0)) + err / n
					cnt[sq] = int(cnt.get(sq, 0)) + 1
		var worst := 0.0
		for sq in sum:
			worst = maxf(worst, float(sum[sq]) / float(cnt[sq]))
		t.check(not sum.is_empty() and worst < FORMED_MEAN, "level %d: every Halcyon block marches formed (worst mean slot error %.2f over %d blocks)" % [level, worst, sum.size()])
		Dir._done(s)


# --- The front two rows fight (the Battle Line, Task 4) ----------------------

## A company of `front` fighters in the middle of its front row and `behind` ranks, `files` wide, standing at `at` facing `facing`, on the host test's world (its ranks can wake).
static func company(s: Dictionary, side: int, front: int, behind: int, files: int, at: Vector2, facing: Vector2) -> WarSquad:
	var unit: String = WarUnits.F1 if side == WarSquad.SIDE_OURS else WarUnits.H1
	var stats := WarUnits.stats(unit)
	var squads: Array[WarSquad] = s.squads
	var spec := {"members": [{"unit": unit, "design": WarUnits.design(unit), "n": front, "role": "", "stats": stats}], "wide": {"files": files, "row0": 0, "seat0": 0}}
	var sq := WarSquad.make(s.d, side, spec, at, squads.size())
	sq.hold_line = true
	for p in sq.members():
		(s.d as Host.RigDirector).ward(p)
	var r := WarRanks.new()
	r.setup(unit, side, WarUnits.design(unit), sq.started(), behind, 1, float(stats.health))
	var layer := WarRankLayer.new()
	layer.setup(sq, r, WarUnits.design(unit), Color.WHITE)
	(s.node as Node).add_child(layer)
	sq.attach_ranks(r, layer)
	(s.d as Host.RigDirector).war_host.add(sq)
	sq.snap(at, facing)
	sq.ranks_resync()
	sq.order(WarSquad.Order.HOLD, at)
	squads.append(sq)
	return sq


## What `sq`'s fighting men do, one frame: how many of each company row fight, how many of those are woken ranks, how far the farthest stands from a place that has stood still for two seconds, and how many of
## the rows behind fight a foe who is not at their own blade (one who is, they answer: _threats).
static func _watch(sq: WarSquad, st: Dictionary) -> void:
	for p in sq.members():
		var at := sq.slot_of(p)
		if at == Vector2.INF:
			continue
		var id := p.get_instance_id()
		var was: Array = st.place.get(id, [at, 0.0])
		was = [was[0], float(was[1]) + Host.DT] if (was[0] as Vector2).distance_to(at) < 0.1 else [at, 0.0]
		st.place[id] = was
		if p.mind != Person.Mind.FIGHT:
			continue
		var row := sq.fight_row(p)
		st.rows[row] = int(st.rows.get(row, 0)) + 1
		st.woken += 1 if sq.out_place(p) >= 0 else 0
		if row >= WarSquad.FIGHT_ROWS and p.fight_target.ground_pos.distance_to(p.ground_pos) > p.fight_reach + 0.6:
			st.deep += 1
		if float(was[1]) >= 2.0 and p.ground_pos.distance_to(at) > float(st.off):
			st.off = p.ground_pos.distance_to(at)


static func _front_two_rows(t) -> void:
	var s := Host.world()
	var at := Host.AT + Vector2(3.0, 0.0)
	var mine := company(s, WarSquad.SIDE_OURS, 13, 26, 13, at, Vector2(-1.0, 0.0))
	var contact := at + Vector2(-0.9, 0.0)
	var theirs := company(s, WarSquad.SIDE_HALCYON, 9, 18, 9, contact + Vector2(-5.0, 0.0), Vector2(1.0, 0.0))
	theirs.order(WarSquad.Order.PRESS, contact)
	var seen := [{"place": {}, "rows": {}, "woken": 0, "off": 0.0, "deep": 0}, {"place": {}, "rows": {}, "woken": 0, "off": 0.0, "deep": 0}]
	Host.run_for(s, 30.0, func() -> void:
		_watch(mine, seen[0])
		_watch(theirs, seen[1]))
	for i in 2:
		var who: String = ["our company of 39", "Halcyon's block"][i]
		var st: Dictionary = seen[i]
		var rows: Dictionary = st.rows
		t.check(int(rows.get(0, 0)) > 0 and int(rows.get(1, 0)) > 0 and int(st.woken) > 0, "%s: the men of rows 0 and 1 fight, woken ranks among them (%s; %d woken)" % [who, rows, st.woken])
		t.check(int(st.deep) == 0, "%s: nobody of row 2 or behind it goes for a foe who is not at his own blade (%d; fights by row %s)" % [who, st.deep, rows])
		t.check(float(st.off) > 0.0 and float(st.off) <= 1.6, "%s: a fighting man is never more than 1.6 from his place (%.2f)" % [who, st.off])
	Host.done(s)


## A foe standing at `at`, held there.
static func _stander(s: Dictionary, side: int, at: Vector2) -> Person:
	var foe: Person = (s.crowd as Crowd).add_soldier(at)
	foe.side = side
	foe.health = 1000.0
	foe.compel(at, 60.0, Person.WILL_ABSOLUTE, Color.WHITE)
	foe.hold_pace(Rig.PIN, 0.0)
	foe.ground_pos = at
	foe._sync_position()
	return foe


## A man of each row, fighter or woken rank: how far his leash goes, a foe 1.9 from his place is fought, one 2.6 from it let go.
static func _leash_of_the_front(t, side: int) -> void:
	var who: String = "ours" if side == WarSquad.SIDE_OURS else "Halcyon's"
	var other: int = WarSquad.SIDE_HALCYON if side == WarSquad.SIDE_OURS else WarSquad.SIDE_OURS
	var ahead := Vector2(-1.0, 0.0)
	for row in 3:
		var s := Host.world()
		var sq := company(s, side, 5, 10, 5, Host.AT, ahead)  # (one row of fighters, two of ranks)
		Host.run_for(s, 1.0)
		var man: Person = null
		if row == 0:
			man = sq.members()[0]
		else:
			for i in sq.ranks.size():
				if man == null and sq.ranks.is_living(i) and sq.ranks.row_of(i) == row:
					man = (s.d as Host.RigDirector).wake_rank(sq, i, WarSquad.Wake.POWER)
		t.check(man != null and sq.fight_row(man) == row, "%s: a man of row %d" % [who, row])
		if man == null:
			Host.done(s)
			continue
		man.health = 1000.0
		var home := sq.slot_of(man)
		var foe := _stander(s, other, home + ahead * 2.6)
		var far := [false]
		Host.run_for(s, 2.0, func() -> void:
			far[0] = far[0] or man.fight_target == foe)
		t.check(not far[0], "%s row %d: a foe 2.6 from his place is let go" % [who, row])
		var lash: float = man.leash.get("r", -1.0)
		var want := WarSquad.LEASH_FIGHT if row < WarSquad.FIGHT_ROWS else WarSquad.REAR_LEAN
		t.check(is_equal_approx(lash, want), "%s row %d: his leash is %.2f (%.2f)" % [who, row, want, lash])
		if row < WarSquad.FIGHT_ROWS:
			foe.ground_pos = home + ahead * 1.8
			foe._sync_position()
			foe.compel(foe.ground_pos, 60.0, Person.WILL_ABSOLUTE, Color.WHITE)
			var near := [false]
			Host.run_for(s, 2.0, func() -> void:
				near[0] = near[0] or (man.mind == Person.Mind.FIGHT and man.fight_target == foe))
			t.check(near[0], "%s row %d: a foe 1.8 from his place is fought" % [who, row])
		Host.done(s)


## A squad that holds no line: no leash, and it goes out after a foe as before.
static func _no_line_as_before(t) -> void:
	var s := Host.world()
	var sq := Host.block(s, 5, 0, WarSquad.SIDE_OURS, Host.AT, WarUnits.F1)
	sq.hold_line = false
	Host.run_for(s, 1.0)
	var man: Person = sq.members()[0]
	var foe := _stander(s, WarSquad.SIDE_HALCYON, man.ground_pos + sq.facing * 2.6)
	var seen := [false, false]
	Host.run_for(s, 2.0, func() -> void:
		for p in sq.members():
			seen[0] = seen[0] or not p.leash.is_empty()
			seen[1] = seen[1] or p.fight_target == foe)
	t.check(not seen[0] and seen[1], "a squad that holds no line has no leash, and goes for a foe 2.6 off (leashed %s, fought %s)" % [seen[0], seen[1]])
	Host.done(s)
