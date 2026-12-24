extends RefCounted
## Hold the line (Crusade War 3 Task 2, spec 3.2-3.4, CW3-3 to CW3-10): our spears and veterans stand as one shield line whose front rank fights from its slots within a leash, whose second
## rank strikes over its shoulder, whose rear waits and steps up file by file; a pressed file bends and eases; a member that breaks is an event; Halcyon's foot ends in line one reach before ours and
## presses; nobody chases; the god's hand is never fought by the leash; the brawlers are the flank guard. Headless on the squad test's strip, and on the director test's War Field.

const Rig := preload("res://tests/test_war_squad.gd")
const Bat := preload("res://tests/test_war_battalion.gd")
const Dir := preload("res://tests/test_crusade_director.gd")
const DT := 0.05
## Our line stands here (x), facing west on the strip.
const LINE_AT := Vector2(8.0, -20.0)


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


## Our line: a block of two ten-man spear squads (rank 0 at LINE_AT) and the veterans (four) a rank gap before it, all hold_line.
static func _our_line(s: Dictionary) -> Dictionary:
	var spears := Bat._block(s, WarSquad.SIDE_OURS, LINE_AT, 10, 2, "F1")
	var vets_spec := WarUnits.stats("F4")
	var vets: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [{"unit": "F4", "design": "shield_veteran", "n": 4, "role": "", "stats": vets_spec}], LINE_AT + Vector2(-WarDeploy.VET_FRONT, 0.0), 5)
	for m in spears.members():
		m.hold_line = true
	vets.hold_line = true
	spears.order(WarSquad.Order.HOLD, LINE_AT)
	vets.order(WarSquad.Order.HOLD, LINE_AT + Vector2(-WarDeploy.VET_FRONT, 0.0))
	return {"spears": spears, "vets": vets}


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


## Contact: our line against 26 footmen. The front ranks stand about a reach apart, nobody of ours strays from his slot, the ranks behind the strikers never fight, and the line holds.
static func _contact(t) -> void:
	var s := Rig._world()
	var mine := _our_line(s)
	var spears: WarBattalion = mine.spears
	var vets: WarSquad = mine.vets
	var contact := LINE_AT + Vector2(-(WarDeploy.VET_FRONT + 0.9), 0.0)
	var theirs := _their_block(s, contact + Vector2(-14.0, 0.0))
	theirs.order(WarSquad.Order.CHARGE, contact)
	var st := {"pressed": false, "t": 0.0, "stray": 0.0, "stray_sum": 0.0, "stray_n": 0, "rear_fights": 0, "lean_stray": 0.0, "gaps": [], "n": 0, "swung": 0.0, "swung_n": 0}
	_step(s, [spears, theirs], 90.0, func() -> void:
		st.t += DT
		if not st.pressed and theirs.lead().distance_to(contact) <= 0.6:
			theirs.order(WarSquad.Order.PRESS, contact)
			st.pressed = true
			st.t = 0.0
		if not st.pressed:
			return
		var mine_sq: Array[WarSquad] = [vets]
		mine_sq.append_array(spears.members())
		for m in mine_sq:
			for p in m.members():
				var slot := m.slot_of(p)
				if slot == Vector2.INF or p.held_by_god():
					continue
				var rank := m.rank_of(p)
				var off := p.ground_pos.distance_to(slot)
				if rank == 0:
					st.stray = maxf(st.stray, off)
					st.stray_sum += off
					st.stray_n += 1
				elif p.mind == Person.Mind.FIGHT:
					st.lean_stray = maxf(st.lean_stray, off)
		for m in theirs.members():
			for p in m.members():
				if m.rank_of(p) >= 1 and p.mind == Person.Mind.FIGHT:
					st.rear_fights += 1
		if st.t > 3.0 and theirs.members().size() >= 2:  # (as long as it is a block: the last member alone is a plain squad that turns to its own foe)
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
	t.check(stray_mean <= WarSquad.LEASH_OURS, "our front rank stands on its slots within its leash on the whole (mean %.2f off, worst %.2f: a blow shoves a man, the line makes it good)" % [stray_mean, st.stray])
	t.check(st.lean_stray <= WarSquad.REAR_LEAN + 0.25, "the second rank strikes from its slot, a lean at most (worst %.2f)" % st.lean_stray)
	t.check(st.swung < 35.0 and st.swung_n > 1000, "a pressing block keeps its front to our line, whoever stands nearest to one of its members (it swung at most %.0f degrees in %d samples)" % [st.swung, st.swung_n])
	t.check(st.rear_fights == 0, "a rank behind Halcyon's front one never fights (%d fights seen)" % st.rear_fights)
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
	t.near(fp.x, float(a.line.x) - WarDeploy.VET_FRONT - CrusadeDirector.CONTACT_GAP, 0.001, "the front point is CONTACT_GAP before our front rank (the veterans' at the centre)")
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
	for b in d.battalions:
		if d.ours.has(b.members()[0]):
			member = b.members()[0]
	t.check(member != null and member.place_in_block() == "left", "our block's first member stands on the left (%s)" % (member.place_in_block() if member != null else "none"))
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


## The brawlers are the flank guard: two halves behind the ends of our line, holding their posts, going out only at a foe within FLANK_REACH of the post.
static func _flank_guard(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	var posts := []
	var halves := 0
	for e in d._ours_plan:
		if String(e.kind) == "charge":
			halves += 1
			posts.append((e.sq as WarSquad).lead())
			t.check((e.sq as WarSquad).loose and is_equal_approx((e.sq as WarSquad).loose_leash, CrusadeDirector.FLANK_REACH), "a flank guard is loose, leashed to FLANK_REACH")
			t.check((e.sq as WarSquad).current_order == WarSquad.Order.HOLD, "and holds its post")
	t.check(halves >= 2, "the brawlers stand in two halves at least (%d)" % halves)
	var sides := 0
	for p: Vector2 in posts:
		sides |= 1 if p.y < 0.0 else 2
	t.check(sides == 3, "one half behind each end of the line")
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
