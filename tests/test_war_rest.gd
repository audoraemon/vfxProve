extends RefCounted
## The front at rest (Crusade War 4, Task A6): a front man of a ranked squad who holds his place with no foe near rests (his Person parked, a row of the squad's rest store at his slot) and wakes on the
## very spot and walk frame when a foe comes within his wake reach, a power reaches for his ground or the god speaks; the quiet rest again after REST_QUIET; a shooter with a foe in range, the men of a
## role or a name and the banner's man never rest; a squad all at rest marches, wheels and halts with its battalion; and the Capital's host has fewer Persons on the field for it.

const Rig := preload("res://tests/test_war_ranks_powers.gd")
const Dir := preload("res://tests/test_crusade_director.gd")
const Wake := preload("res://tests/test_war_wake.gd")
const Step := preload("res://tests/test_war_step_up.gd")
const DT := 0.05


static func run(t) -> void:
	_far_rests(t)
	for how: String in ["standing", "marching"]:
		_same_spot_same_cell(t, how)
	_wakes_before_contact(t)
	_wakes_at_flank(t)
	_wakes_nearest_first(t)
	for who: Array in [[WarSquad.SIDE_HALCYON, WarUnits.H1, WarUnits.F3], [WarSquad.SIDE_OURS, WarUnits.F4, WarUnits.H10]]:
		_meets_a_charge(t, who[0], who[1], who[2])
	for ours_shoot: bool in [true, false]:
		_shot_at_rest(t, ours_shoot)
	_stone_at_rest(t)
	_freed_at_rest(t)
	_shooter_in_range(t)
	_out_man_walks_home(t)
	_always_fighters(t)
	_power_wakes(t)
	_voice_wakes(t)
	_small_squad_marches(t)
	_marches_with_battalion(t)
	_capital_live_count(t)


# --- The rig ---------------------------------------------------------------

## A block of the rig (20 front, 40 ranks, holding at Rig.AT facing east) that rests, `seconds` on.
static func _resting(seconds := 6.0, front := Rig.FRONT, behind := Rig.RANKS, unit := WarUnits.H1) -> Array:
	var s := Rig.world()
	var sq := Rig.block(s, front, behind, WarSquad.SIDE_HALCYON, Rig.AT, unit)
	sq.rests = true
	Rig.run_for(s, seconds)
	return [s, sq]


## Steps `s` till some of `sq`'s men have stood up and then `n` rest again: the seconds it took (-1: not within `limit`).
static func _rest_again(s: Dictionary, sq: WarSquad, n: int, limit: float) -> float:
	var secs := 0.0
	var stood := false
	while secs < limit:
		Rig.step(s)
		secs += DT
		stood = stood or sq.resting_count() < n
		if stood and sq.resting_count() >= n:
			return secs
	return -1.0


## How many of `sq`'s men stand on the field as Persons.
static func _live(sq: WarSquad) -> int:
	var n := 0
	for p in sq.members():
		if not p.parked:
			n += 1
	return n


## The farthest a resting row standing in his rank stands from his slot.
static func _off_slots(sq: WarSquad) -> float:
	var off := 0.0
	sq.rest.set_frame(sq.lead(), sq.facing)
	sq.rest.refresh()
	for p in sq.members():
		var i := sq.rest_row(p)
		if i >= 0 and sq.rest.state[i] == WarRanks.State.IN_RANK:
			off = maxf(off, sq.rest.pos[i].distance_to(sq.slot_of(p)))
	return off


## A foe of ours standing at `at`, held there by an absolute word (he neither strikes nor dies).
static func _foe(s: Dictionary, at: Vector2) -> Person:
	var foe := (s.crowd as Crowd).add_soldier(at)
	foe.side = WarSquad.SIDE_OURS
	foe.health = 1.0e6
	foe.compel(at, 600.0, Person.WILL_ABSOLUTE, Color.WHITE)
	return foe


# --- At rest ---------------------------------------------------------------

## Far from any foe the front rests on its slots, the banner's man awake; it counts and stands as it did.
static func _far_rests(t) -> void:
	var s := Rig.world()
	var sq := Rig.block(s)
	sq.rests = true
	Rig.run_for(s, 1.0)
	var centre := sq.centre()
	t.check(sq.resting_count() == 0, "nobody rests in his first seconds (%d)" % sq.resting_count())
	Rig.run_for(s, 5.0)
	var keep := sq.banner_carrier()
	t.check(sq.resting_count() == Rig.FRONT - 1, "far from any foe the front rests, all but one (%d of %d)" % [sq.resting_count(), Rig.FRONT])
	t.check(keep != null and not keep.parked and not sq.resting(keep), "the banner's man stands awake")
	t.check(_live(sq) == 1 and (s.field as EnemyField).alive().size() == 1 and (s.crowd as Crowd).soldiers.size() == 1, "one Person on the field (%d)" % _live(sq))
	t.check(sq.front_count() == Rig.FRONT and sq.living() == Rig.FRONT and sq.alive_count() == Rig.FRONT + Rig.RANKS, "the squad counts its men as before (%d front, %d in all)" % [sq.front_count(), sq.alive_count()])
	t.check(_off_slots(sq) < 0.01, "each rests on his slot (%.3f off)" % _off_slots(sq))
	t.check(sq.centre().distance_to(centre) < 0.05, "the squad's middle is where it was (%.3f off)" % sq.centre().distance_to(centre))
	t.check(sq.rest_layer != null and sq.rest_layer.shown_last() == Rig.FRONT - 1 and sq.rest_layer.get_parent() == sq.rank_layer.get_parent(), "the rest layer draws them, beside the ranks (%d)" % (sq.rest_layer.shown_last() if sq.rest_layer != null else -1))
	var fine := true
	for p in sq.members():
		fine = fine and (sq.resting(p) == p.parked) and (not sq.resting(p) or p.ground_pos.distance_to(sq.rest.pos[sq.rest_row(p)]) < 0.001)
	t.check(fine, "a man at rest is parked, and his point is his row's")
	Rig.done(s)


## A man at rest wakes where his row stood, on the cell it was drawn with, his slot his.
static func _same_spot_same_cell(t, how: String) -> void:
	var a := _resting()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	if how == "marching":
		# (the march lays the front anew: they stand up, walk to their new places, and rest again REST_QUIET after)
		sq.order(WarSquad.Order.MARCH, sq.lead() + Vector2(30.0, 0.0))
		_rest_again(s, sq, Rig.FRONT - 2, 16.0)
	var lying: Array[Person] = []
	for p in sq.members():
		if sq.resting(p):
			lying.append(p)
	t.check(lying.size() >= Rig.FRONT - 2, "%s: the front rests (%d)" % [how, lying.size()])
	var bad := PackedStringArray()
	for p: Person in [lying[0], lying[lying.size() / 2], lying[lying.size() - 1]]:
		var i := sq.rest_row(p)
		var at := sq.rest_layer.world_of(i)
		var src := sq.rest_layer.src_of(i)
		var slot := sq.slot_index(p)
		var hp := p.health
		sq.wake_man(p)
		if p.parked or sq.resting(p) or not (s.field as EnemyField).alive().has(p):
			bad.append("%s is not on the field" % p.name)
		if p.ground_pos.distance_to(at) > 0.01:
			bad.append("he stands %.3f from his row" % p.ground_pos.distance_to(at))
		if Wake._cell(p) != src:
			bad.append("his cell %s, the row's %s" % [Wake._cell(p), src])
		if sq.slot_index(p) != slot or not is_equal_approx(p.health, hp) or sq.rest.is_living(i):
			bad.append("his slot %d (was %d), health %.2f (was %.2f), row living %s" % [sq.slot_index(p), slot, p.health, hp, sq.rest.is_living(i)])
	t.check(bad.is_empty(), "%s: he wakes on the very spot and cell, his slot his (%s)" % [how, "; ".join(bad)])
	t.check(sq.rest_layer.shown_last() == sq.resting_count(), "%s: the layer no longer draws the woken (%d drawn, %d rest)" % [how, sq.rest_layer.shown_last(), sq.resting_count()])
	Rig.done(s)


## A foe walks up to the block: each man of the fighting rank he comes near wakes where his row stood as the foe comes within his wake reach (A6 fix 1: his tether, the farthest from his slot his look
## takes a foe, and WAKE_PAD; an H1's tether is LEASH_FIGHT and a sword's reach), never sooner, and before the foe is at his tether; he goes, and after REST_QUIET of quiet they rest again.
static func _wakes_before_contact(t) -> void:
	var a := _resting()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var foe := _foe(s, sq.lead() + sq.facing * 16.0)
	foe.compel(sq.lead(), 600.0, Person.WILL_ABSOLUTE, Color.WHITE)  # (he walks straight at them)
	var rows := {}  # instance id -> the point of his row the step before
	var bad := PackedStringArray()
	var woke := 0
	var min_e := INF
	var max_e := 0.0
	var near := INF
	var secs := 0.0
	while secs < 40.0 and near > 0.5:
		rows.clear()
		for p in sq.members():
			if sq.resting(p):
				rows[p.get_instance_id()] = sq.rest.pos[sq.rest_row(p)]
		Rig.step(s)
		secs += DT
		near = INF
		for p in sq.members():
			near = minf(near, p.ground_pos.distance_to(foe.ground_pos))
			var id := p.get_instance_id()
			if not rows.has(id) or sq.resting(p):
				continue
			woke += 1
			if sq._engages(p):
				min_e = minf(min_e, p.ground_pos.distance_to(foe.ground_pos))
				max_e = maxf(max_e, p.ground_pos.distance_to(foe.ground_pos))
			if p.ground_pos.distance_to(rows[id]) > 0.02:
				bad.append("he stood %.3f off his row" % p.ground_pos.distance_to(rows[id]))
	var tether := WarSquad.LEASH_FIGHT + Person.FIGHT_REACH  # (Task 4: the leash of the two front rows and a sword's reach)
	var wake_r := tether + WarSquad.WAKE_PAD
	var e_lying := 0
	var woken: Array[Person] = []
	for p in sq.members():
		if not sq.resting(p):
			woken.append(p)
		elif sq._engages(p) and p.ground_pos.distance_to(foe.ground_pos) <= wake_r - 0.05:
			e_lying += 1
	print("A6 wake: the fighting rank woke with the foe %.2f to %.2f off (wake reach %.1f, tether %.1f, %d woke)" % [min_e, max_e, wake_r, tether, woke])
	t.check(woke >= 3 and e_lying == 0, "as the foe comes every man of the fighting rank he comes near wakes (%d woke, %d of it rest with him in reach)" % [woke, e_lying])
	t.check(min_e > tether and max_e <= wake_r + 0.01, "each as the foe comes within his wake reach, before he is at his tether (%.2f to %.2f, reach %.1f, tether %.1f)" % [min_e, max_e, wake_r, tether])
	t.check(bad.is_empty(), "each stands where his row stood (%s)" % "; ".join(bad))
	foe.ground_pos = sq.lead() + sq.facing * 40.0
	foe._sync_position()
	foe.compel(foe.ground_pos, 600.0, Person.WILL_ABSOLUTE, Color.WHITE)
	var first := -1.0
	secs = 0.0
	while secs < 20.0 and sq.resting_count() < Rig.FRONT - 1:
		Rig.step(s)
		secs += DT
		if first < 0.0:
			for p in woken:
				if sq.resting(p):
					first = secs
	print("A6 rest again: the first of the woken rests %.2f s after the foe went, the front again after %.1f s" % [first, secs])
	t.check(first >= WarSquad.REST_QUIET - 0.01, "the foe gone, none of the woken rests before REST_QUIET of quiet (the first after %.2f s)" % first)
	t.check(sq.resting_count() == Rig.FRONT - 1, "then the front rests again (%d, %.1f s)" % [sq.resting_count(), secs])
	Rig.done(s)


## A man who waits behind the fighting rank wakes for a foe at his flank before the foe is at his blade (CONTACT_WAKE_R, as a rank does), not for one farther off; once awake he stays so till
## every foe is REST_MORE_W beyond that.
static func _wakes_at_flank(t) -> void:
	var a := _resting()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var across := Vector2(-sq.facing.y, sq.facing.x)
	var w: Person = null
	for p in sq.members():
		if sq.resting(p) and not sq._engages(p) and (w == null or (p.ground_pos - sq.lead()).dot(across) > (w.ground_pos - sq.lead()).dot(across) + 0.01 or ((p.ground_pos - sq.lead()).dot(across) > (w.ground_pos - sq.lead()).dot(across) - 0.01 and (p.ground_pos - sq.lead()).dot(sq.facing) < (w.ground_pos - sq.lead()).dot(sq.facing))):
			w = p
	t.check(w != null, "a man behind the fighting rank rests at the flank")
	if w == null:
		Rig.done(s)
		return
	var row := sq.rest.pos[sq.rest_row(w)]
	var foe := _foe(s, row + across * (WarHost.CONTACT_WAKE_R + 0.3))
	Rig.run_for(s, 0.6)
	t.check(sq.resting(w), "a foe %.1f off his flank does not wake him" % (WarHost.CONTACT_WAKE_R + 0.3))
	foe.ground_pos = row + across * (WarHost.CONTACT_WAKE_R - 0.2)
	foe._sync_position()
	foe.compel(foe.ground_pos, 600.0, Person.WILL_ABSOLUTE, Color.WHITE)
	var secs := 0.0
	while secs < 1.0 and sq.resting(w):
		Rig.step(s)
		secs += DT
	print("A6 flank: a man behind the fighting rank woke %.2f s after a foe came %.1f off his flank" % [secs, WarHost.CONTACT_WAKE_R - 0.2])
	t.check(not sq.resting(w) and secs <= WarSquad.LOOK + 2.0 * DT, "one %.1f off wakes him within a look (%.2f s), before he is at his blade (%.2f)" % [WarHost.CONTACT_WAKE_R - 0.2, secs, w.fight_reach + 0.6])
	t.check(w.ground_pos.distance_to(row) < 0.02, "where his row stood (%.3f off)" % w.ground_pos.distance_to(row))
	Rig.done(s)


## A squad at rest meets a charge of the fastest foe there is at it (our brawlers at Halcyon's foot, Halcyon's riders at ours) with its front awake where the charge comes: when the first of the charge
## comes within his blade's reach of the front, no man of the fighting rank with a charger within his wake reach rests, and in the two seconds after no man at rest has a charger at his blade.
static func _meets_a_charge(t, side: int, unit: String, foe_unit: String) -> void:
	var s := Rig.world()
	var sq := Rig.block(s, Rig.FRONT, Rig.RANKS, side, Rig.AT, unit)
	sq.rests = true
	Rig.run_for(s, 6.0)
	var lying0 := sq.resting_count()
	var foe := Rig.block(s, 12, 0, WarSquad.SIDE_OURS if side == WarSquad.SIDE_HALCYON else WarSquad.SIDE_HALCYON, sq.lead() + sq.facing * 24.0, foe_unit)
	foe.order(WarSquad.Order.CHARGE, sq.lead())
	var reach := maxf(float(WarUnits.stats(foe_unit).reach), Person.FIGHT_REACH) + 0.6
	var secs := 0.0
	var met := -1.0
	var lying_met := -1
	var all_met := -1
	var struck := 0
	var nearest_woke := INF
	var farthest_woke := 0.0
	var was := {}
	var second := 0  # the men of row 1 at contact, and how many of them rest a second later with a charger in their wake reach
	var second_lying := -1
	while secs < 40.0 and (met < 0.0 or secs < met + 2.0):
		was.clear()
		for p in sq.members():
			if sq.resting(p):
				was[p.get_instance_id()] = true
		Rig.step(s)
		secs += DT
		var first := false
		var dist := {}
		for p in sq.members():
			var d := INF
			for q in foe.members():
				if q.is_alive():
					d = minf(d, q.ground_pos.distance_to(p.ground_pos))
			dist[p.get_instance_id()] = d
			if was.has(p.get_instance_id()) and not sq.resting(p) and sq._engages(p):
				nearest_woke = minf(nearest_woke, d)
				farthest_woke = maxf(farthest_woke, d)
			if d <= reach and sq.slot_index(p) >= 0:
				first = first or met < 0.0
				if sq.resting(p):
					struck += 1
		if first:
			met = secs
			lying_met = 0
			all_met = 0
			for p in sq.members():
				second += 1 if sq.fight_row(p) == 1 else 0
				if sq.resting(p) and sq.fight_row(p) == 0:  # (Task 4: two rows fight now, and WAKES_PER_LOOK wakes them a few at a look: the front row is up by contact)
					all_met += 1
					if float(dist[p.get_instance_id()]) <= sq._reaches(p, true).x:
						lying_met += 1
		if met >= 0.0 and second_lying < 0 and secs >= met + 1.0 - 0.001:
			second_lying = 0
			for p in sq.members():
				if sq.resting(p) and sq.fight_row(p) == 1 and float(dist[p.get_instance_id()]) <= sq._reaches(p, true).x:
					second_lying += 1
	t.check(second > 0 and second_lying == 0, "%s meets the %s charge with its second row up within a second of contact (%d of %d rest with a charger in reach)" % [unit, foe_unit, second_lying, second])
	print("A6 charge %s at %s: met after %.1f s, the fighting rank woke with the charge %.2f to %.2f off; at contact %d of it at rest with a charger in his wake reach (%d at rest in all), %d steps a man at rest had a charger at his blade" % [foe_unit, unit, met, nearest_woke, farthest_woke, lying_met, all_met, struck])
	t.check(lying0 >= Rig.FRONT - 1 and met >= 0.0, "%s: the front rested (%d) and the %s charge came on (%.1f s)" % [unit, lying0, foe_unit, met])
	t.check(lying_met == 0, "%s meets the %s charge with its front row awake where it comes (%d at rest with a charger in reach at contact; woke with the charge %.2f off at the nearest)" % [unit, foe_unit, lying_met, nearest_woke])
	t.check(struck == 0, "%s: no man at rest has a charger at his blade (%d)" % [unit, struck])
	Rig.done(s)


## Nearest danger first (A6 fix 1): a foe before each man of the fighting rank at rest, the nearer the later his place in the squad's roll, and one at the blade of the last: at the first look that
## wakes any, the man with a foe at his blade wakes whatever his place, and besides him WAKES_PER_LOOK at most, the nearest dangers; within a second all are up.
static func _wakes_nearest_first(t) -> void:
	var a := _resting(6.0, 40, 40)
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var lying_e: Array[Person] = []
	for p in sq.members():
		if sq.resting(p) and sq._engages(p):
			lying_e.append(p)
	t.check(lying_e.size() > WarSquad.WAKES_PER_LOOK + 4, "a wide fighting rank rests (%d)" % lying_e.size())
	var reach := sq._reaches(lying_e[0], true).x
	var gap := {}  # instance id -> how far his foe stands before him
	var n := lying_e.size()
	var foes: Array[Person] = []
	for j in n:
		var p := lying_e[j]
		var dd := reach - 0.2 - 0.01 * float(j) if j < n - 1 else WarHost.CONTACT_WAKE_R - 0.5
		foes.append(_foe(s, sq.rest.pos[sq.rest_row(p)] + sq.facing * dd))
	for p in lying_e:  # (two rows stand a row apart: a man's danger is the nearest foe of all, not only the one set before him)
		var nearest := INF
		for q in foes:
			nearest = minf(nearest, q.ground_pos.distance_to(sq.rest.pos[sq.rest_row(p)]))
		gap[p.get_instance_id()] = nearest
	var last := lying_e[n - 1]
	var contact: Array[Person] = []  # (the last, and a neighbour of his the same foe is within CONTACT_WAKE_R of)
	for p in lying_e:
		for q in foes:
			if q.ground_pos.distance_to(p.ground_pos) <= WarHost.CONTACT_WAKE_R:
				contact.append(p)
				break
	var woke: Array[Person] = []
	var secs := 0.0
	while secs < 2.0 and woke.is_empty():
		Rig.step(s)
		secs += DT
		for p in lying_e:
			if not sq.resting(p):
				woke.append(p)
	var far_woke := 0.0
	var near_rest := INF
	for p in lying_e:
		if contact.has(p):
			continue
		var dd := float(gap[p.get_instance_id()])
		if woke.has(p):
			far_woke = maxf(far_woke, dd)
		else:
			near_rest = minf(near_rest, dd)
	var all_in := true
	for p in contact:
		all_in = all_in and woke.has(p)
	print("A6 nearest first: %d of %d woke at the first look (%.2f s), the %d with a foe at the blade among them %s; the woken's foes up to %.2f off, the resting's from %.2f" % [woke.size(), n, secs, contact.size(), all_in, far_woke, near_rest])
	t.check(woke.has(last) and all_in, "the men with a foe at their blade wake at the first look, whatever their place (%d woke, %d at the blade)" % [woke.size(), contact.size()])
	t.check(woke.size() <= WarSquad.WAKES_PER_LOOK + contact.size(), "besides them WAKES_PER_LOOK at most at one look (%d, %d at the blade)" % [woke.size(), contact.size()])
	t.check(far_woke <= near_rest + 0.001, "the nearest dangers first (the woken's foes up to %.2f off, the resting's from %.2f)" % [far_woke, near_rest])
	Rig.run_for(s, 1.0)
	var still := 0
	for p in lying_e:
		if sq.resting(p):
			still += 1
	t.check(still == 0, "within a second all of them are up (%d rest)" % still)
	Rig.done(s)


## A shot that lands in a block hits whoever is there (spec 5.2, A6 fix 1): a shooter with no fighter in reach takes the nearest row of the other side, a man at rest among them; the man takes it lying,
## as a rank takes a shot (his health falls, he rests on); a shot that would fell him wakes him, and he falls as a fighter falls, the war counting him. Our wall archer at Halcyon's front, their crossbow at ours.
static func _shot_at_rest(t, ours_shoot: bool) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var who := "our archer" if ours_shoot else "their crossbow"
	var target: WarSquad = Step._ranked(d, d.halcyon if ours_shoot else d.ours, "line", 6)
	var shooters: WarSquad = Step._ranked(d, d.halcyon, "shoot", 1)
	if ours_shoot:
		shooters = d.wall_archers[0] if not d.wall_archers.is_empty() else null
	if target == null or shooters == null:
		t.check(false, "%s: a squad with ranks and a shooters' squad" % who)
		Dir._done(s)
		return
	var lying: Array[Person] = []
	for p in target.members():
		if not p.parked and target.role_of(p) == "" and target.out_place(p) < 0 and target.rest_man(p):
			lying.append(p)  # (the battle's first second: nobody has rested yet, so his front lies down by hand)
	var ahead := 1.0 if ours_shoot else -1.0  # (Halcyon faces east, at us)
	var man: Person = null
	for p in lying:
		if man == null or p.ground_pos.x * ahead > man.ground_pos.x * ahead:
			man = p
	t.check(lying.size() >= 4 and man != null, "%s: the front at rest (%d)" % [who, lying.size()])
	if man == null:
		Dir._done(s)
		return
	var a: Person = shooters.members()[0]
	a.ground_pos = man.ground_pos + Vector2(2.0 * ahead, 0.0)
	shooters._aim_at_ranks(a, shooters.blow_of(a))
	var aim: Dictionary = shooters._rank_aim.get(a.get_instance_id(), {})
	var row := target.rest_row(man)
	t.check(not aim.is_empty() and bool(aim.get("rest", false)) and aim.sq == target and int(aim.i) == row, "%s with no fighter in reach takes the man at rest before him, not a rank behind (%s)" % [who, aim])
	if aim.is_empty() or not bool(aim.get("rest", false)):
		Dir._done(s)
		return
	var hp0 := man.health
	shooters._rank_shots(10.0)
	t.check(man.health < hp0 and target.resting(man) and man.parked, "%s: the shot hurts him where he lies and he rests on (%.2f -> %.2f)" % [who, hp0, man.health])
	man.health = 0.001
	shooters._rank_aim[a.get_instance_id()]["in"] = 0.0
	var morale0 := d.morale.theirs if ours_shoot else d.morale.ours
	var lost := d._fallen_ours
	shooters._rank_shots(10.0)
	t.check(not man.is_alive() and not target.resting(man) and not man.parked and not target.rest.is_living(row), "%s: the shot that fells him wakes him and he falls as a fighter, his row empty" % who)
	Dir._run(s, 0.6)
	if ours_shoot:
		t.near(d.morale.theirs, morale0 - d.morale.per_crusader, 0.0001, "%s: his fall costs Halcyon one crusader's share" % who)
	else:
		t.check(d._fallen_ours == lost + 1, "%s: his fall is a believer's loss on a win (%d)" % [who, d._fallen_ours])
		t.near(d.morale.ours, morale0 - d.morale.per_militia, 0.0001, "%s: and costs our host one militia share" % who)
	Dir._done(s)


## A stone that falls on a man at rest hurts him where he lies, as it hurts a rank (A6 fix 1: he rests on); a stone that would fell him wakes him and he falls as a fighter.
static func _stone_at_rest(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var mine := Step._ranked(d, d.ours, "line", 6)
	if mine == null:
		t.check(false, "the stone: our squad with ranks")
		Dir._done(s)
		return
	var lying: Array[Person] = []
	for p in mine.members():
		if not p.parked and mine.role_of(p) == "" and mine.out_place(p) < 0 and mine.rest_man(p):
			lying.append(p)
	t.check(lying.size() >= 4, "the stone: our front at rest (%d)" % lying.size())
	if lying.is_empty():
		Dir._done(s)
		return
	var man := lying[0]
	var at := man.ground_pos
	var hp0 := man.health
	var others := mine.resting_count() - 1
	d._stone_hurts(at, 0.3, 0.5)
	t.check(mine.resting(man) and man.parked and man.health < hp0 and man.is_alive(), "a stone that does not fell him hurts him where he lies, and he rests on (%.2f -> %.2f)" % [hp0, man.health])
	t.check(mine.resting_count() == others + 1, "and nobody else is touched (%d rest)" % mine.resting_count())
	man.health = 0.1
	d._stone_hurts(at, 0.3, 0.5)
	t.check(not man.is_alive() and not mine.resting(man) and not man.parked, "a stone that fells him wakes him and he falls as a fighter")
	Dir._done(s)


## A man freed while at rest (a body taken off the field) leaves no row and no book behind: the rest store, its layer and the squad's count are without him at the next look.
static func _freed_at_rest(t) -> void:
	var a := _resting()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var n := sq.resting_count()
	var man: Person = null
	for p in sq.members():
		if sq.resting(p):
			man = p
			break
	t.check(man != null, "a man rests")
	if man == null:
		Rig.done(s)
		return
	var i := sq.rest_row(man)
	man.free()
	Rig.run_for(s, 0.5)
	var drawn := sq.rest_layer.shown_last()
	var books := 0  # (the men at rest among the living: the hole he left may have stood his neighbours up, REST_SHIFT)
	for p in sq.members():
		if sq.resting(p):
			books += 1
	t.check(sq.resting_count() == books and books < n and not sq.rest.is_living(i) and drawn == books, "a man freed at rest leaves no row nor book (%d in the book, %d at rest of %d, his row living %s, %d drawn)" % [sq.resting_count(), books, n, sq.rest.is_living(i), drawn])
	Rig.done(s)


## A man out of the ranks with no foe near goes back to his place: with the straight walk there open he falls in on his way after WarHost.SLEEP_AFTER of quiet, a rank where he stands on his walk
## frame, and the rank walks the rest (before A6 he walked all of it, and stood SLEEP_AFTER more at his place).
static func _out_man_walks_home(t) -> void:
	var s := Rig.world()
	var sq := Rig.block(s)
	Rig.run_for(s, 1.0)
	var host: WarHost = s.d.war_host
	var i := sq.ranks.size() - 1
	var p := host.wake(sq, i, WarSquad.Wake.POWER)
	t.check(p != null and sq.out_place(p) == i, "a rank wakes out of the ranks")
	if p == null:
		Rig.done(s)
		return
	var place := sq.rank_world(i)
	p.ground_pos = place + Vector2(-sq.facing.y, sq.facing.x) * 6.0
	p._sync_position()
	var last := p.ground_pos
	var secs := 0.0
	while secs < 20.0 and sq.out_place(p) == i:
		last = p.ground_pos
		Rig.step(s)
		secs += DT
	var off := last.distance_to(sq.rank_world(i))
	var left := last.distance_to(place)
	print("A6 out man: fell back in %.2f s on his way, %.2f from his place, the rank %.3f from where he stood" % [secs, left, off])
	t.check(sq.out_place(p) < 0 and sq.ranks.is_living(i), "he falls back into the ranks (%.1f s)" % secs)
	t.check(secs <= WarHost.SLEEP_AFTER + 3.0 * WarSquad.LOOK and left > WarSquad.LOCK_REACH, "on his way, after SLEEP_AFTER of quiet (%.2f s, %.2f from his place)" % [secs, left])
	t.check(off < 0.1, "a rank where he stood (%.3f off)" % off)
	Rig.run_for(s, 8.0)
	t.check(sq.ranks.state[i] == WarRanks.State.IN_RANK and sq.rank_world(i).distance_to(place) < 0.05, "the rank walks the rest and stands in his place")
	Rig.done(s)


## A crossbowman with a foe in range shoots and stays awake; one with a foe just past his shot stays awake too (WAKE_PAD); with none near the shooters rest.
static func _shooter_in_range(t) -> void:
	var reach := float(WarUnits.stats(WarUnits.H3).reach)
	for d: float in [reach - 1.0, reach + 1.0, 30.0]:
		var s := Rig.world()
		var sq := Rig.block(s, 12, 24, WarSquad.SIDE_HALCYON, Rig.AT, WarUnits.H3)
		sq.rests = true
		var foe := _foe(s, sq.lead() + sq.facing * d)
		var ever := 0
		Rig.run_for(s, 8.0, func() -> void: ever = maxi(ever, sq.resting_count()))
		if d < 20.0:
			t.check(ever == 0, "a crossbowman %.0f from a foe (his reach %.0f) never rests (%d did)" % [d, reach, ever])
		else:
			t.check(sq.resting_count() == 11, "with no foe near the crossbowmen rest (%d)" % sq.resting_count())
		Rig.done(s)


## The men of a role or a name, and the banner's man, never rest; nor any man of a squad that does not (`rests` false), or of a crew or a mounted body.
static func _always_fighters(t) -> void:
	var s := Rig.world()
	var sq := Rig.block(s)
	sq.rests = true
	var men := sq.members()
	sq._role[men[3]] = "priest"
	sq._role[men[4]] = "bearer"
	sq.name_figure(men[5], 7)
	Rig.run_for(s, 8.0)
	var awake: Array[Person] = [men[3], men[4], men[5]]
	if not awake.has(sq.banner_carrier()):
		awake.append(sq.banner_carrier())
	t.check(not sq.resting(men[3]) and not sq.resting(men[4]) and not sq.resting(men[5]) and not sq.resting(sq.banner_carrier()), "the priest, the bearer, the named man and the banner's man stand awake")
	t.check(sq.resting_count() == Rig.FRONT - awake.size(), "every other rests (%d)" % sq.resting_count())
	Rig.done(s)
	for what: String in ["not a resting kind", "a crew", "mounted"]:
		s = Rig.world()
		sq = Rig.block(s, Rig.FRONT, Rig.RANKS, WarSquad.SIDE_HALCYON, Rig.AT, WarUnits.H4 if what == "mounted" else WarUnits.H1)
		sq.rests = what != "not a resting kind"
		sq.passive = what == "a crew"
		var ever := 0
		Rig.run_for(s, 8.0, func() -> void: ever = maxi(ever, sq.resting_count()))
		t.check(ever == 0, "%s: nobody rests (%d)" % [what, ever])
		Rig.done(s)


## A power reaching for a man at rest wakes him and finds him (A3's rule for the ranks); a count of the ground does not wake him; the field's whole-ground reads see his row.
static func _power_wakes(t) -> void:
	var a := _resting()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var field: EnemyField = s.field
	var lying: Array[Person] = []
	for p in sq.members():
		if sq.resting(p):
			lying.append(p)
	var p := lying[0]
	var at := sq.rest.pos[sq.rest_row(p)]
	var n := field.count_in_radius(at, 0.2, WarSquad.SIDE_HALCYON)
	t.check(n >= 1 and sq.resting(p), "a count of the ground counts a man at rest and wakes nobody (%d)" % n)
	var points := 0
	for row: Array in field.rank_points():
		if (row[2] as Vector2).distance_to(at) < 0.001:
			points += 1
	t.check(points == 1, "the whole-ground read sees his row (%d)" % points)
	var got := field.in_radius(at, 0.2)
	t.check(got.has(p) and not p.parked and not sq.resting(p) and p.ground_pos.distance_to(at) < 0.01, "a power's reach wakes him on his spot and finds him")
	var q := lying[1]
	var at_q := sq.rest.pos[sq.rest_row(q)]
	var rect := field.in_rect(Rect2(at_q - Vector2(0.1, 0.1), Vector2(0.2, 0.2)))
	t.check(rect.has(q) and not sq.resting(q), "so does a box")
	var r := lying[2]
	var woke := field.wake_nearest(sq.rest.pos[sq.rest_row(r)], 1, 0.5)
	t.check(woke == 1 and not sq.resting(r), "and the nearest few")
	t.check(sq.resting_count() == Rig.FRONT - 4, "and no one else wakes (%d rest)" % sq.resting_count())
	Rig.run_for(s, 0.3)
	t.check(not sq.resting(p) and not sq.resting(q), "a man woken by a power does not lie down at once again")
	Rig.done(s)


## The god speaks: the men at rest hear it when the wave comes to them, wake, and do as told; the god's word reaches them as it reaches the ranks.
static func _voice_wakes(t) -> void:
	var a := _resting()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var lying: Array[Person] = []
	for p in sq.members():
		if sq.resting(p):
			lying.append(p)
	(s.field as EnemyField).compel_ranks(&"halt", 6.0, sq.lead() + sq.facing * 20.0, VoiceOfGodFx.WAVE_SPEED)
	t.check(sq.resting_count() == lying.size(), "the word on its way: they rest still")
	Rig.run_for(s, 1.0)
	var obey := 0
	for p in lying:
		if not sq.resting(p) and p.mind == Person.Mind.COMPELLED:
			obey += 1
	t.check(obey == lying.size(), "the wave come, each wakes and halts as told (%d of %d)" % [obey, lying.size()])
	Rig.done(s)


## A squad too small to carry a banner rests whole. Ordered on, its men stand up if the march gives them other places (WarSquad.REST_SHIFT: a column's), take them and rest again REST_QUIET after;
## then it marches all at rest, wheels (the frame turns, the places do not move) and halts, a row in his rank on his slot all along and nobody waking.
static func _small_squad_marches(t) -> void:
	var a := _resting(6.0, 4, 8)
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	t.check(sq.resting_count() == 4 and _live(sq) == 0, "a squad of four rests whole (%d)" % sq.resting_count())
	var to := sq.lead() + Vector2(14.0, 0.0)
	sq.order(WarSquad.Order.MARCH, to)
	var secs := _rest_again(s, sq, 4, 12.0)
	t.check(secs >= 0.0 and sq.lead().distance_to(to) > 6.0, "on the march they stand up for their new places and rest again (%.1f s, %.1f to go)" % [secs, sq.lead().distance_to(to)])
	var worst := 0.0
	var ever_awake := 0
	secs = 0.0
	while secs < 40.0 and sq.lead().distance_to(to) > 0.05:
		Rig.step(s)
		secs += DT
		worst = maxf(worst, _off_slots(sq))
		ever_awake = maxi(ever_awake, _live(sq))
	t.check(sq.lead().distance_to(to) <= 0.05, "all at rest it marches to its point (%.2f off, %.1f s)" % [sq.lead().distance_to(to), secs])
	var to2 := sq.lead() + Vector2(0.0, 8.0)
	sq.order(WarSquad.Order.MARCH, to2)
	secs = 0.0
	while secs < 40.0 and sq.lead().distance_to(to2) > 0.05:
		Rig.step(s)
		secs += DT
		worst = maxf(worst, _off_slots(sq))
		ever_awake = maxi(ever_awake, _live(sq))
	t.check(sq.lead().distance_to(to2) <= 0.05 and sq.facing.dot(Vector2.DOWN) > 0.9, "and wheels to its new way (facing %s)" % sq.facing)
	t.check(worst < 0.01 and ever_awake == 0, "nobody woke on the march or the wheel, and a row in his rank stood on his slot all along (%.3f, %d awake)" % [worst, ever_awake])
	sq.order(WarSquad.Order.HOLD, sq.lead())
	Rig.run_for(s, 4.0)
	var still := sq.lead()
	Rig.run_for(s, 1.0)
	var on := true
	for p in sq.members():
		on = on and p.ground_pos.distance_to(sq.slot_of(p)) < WarSquad.LOCK_REACH
	t.check(sq.lead() == still and sq.lead_speed_now() == 0.0 and _off_slots(sq) < 0.01 and on, "and halts, each on his slot")
	Rig.done(s)


## A block of two squads holds and rests; it marches, wheels and halts as a block, the rows of the front at rest going with their slots and nobody waking for it.
static func _marches_with_battalion(t) -> void:
	var s := Rig.world()
	var units := PackedStringArray([WarUnits.H1, WarUnits.H1])
	var ns := PackedInt32Array([Rig.FRONT, Rig.FRONT])
	var pts := WarBattalion.points(units, ns, WarBattalion.ABREAST, Rig.AT, Vector2.RIGHT)
	var members: Array[WarSquad] = []
	for i in 2:
		var sq := Rig.block(s, Rig.FRONT, Rig.RANKS, WarSquad.SIDE_HALCYON, pts[i])
		sq.rests = true
		members.append(sq)
	var b := WarBattalion.make(members)
	b.order(WarSquad.Order.HOLD, Rig.AT)
	var run := func(seconds: float, each := Callable()) -> void:
		for k in roundi(seconds / DT):
			b.step(DT)
			Rig.step(s)
			if each.is_valid():
				each.call()
	run.call(7.0)
	var bearer := members[1] if members[1].bears_banner.is_valid() and bool(members[1].bears_banner.call()) else members[0]
	var whole := members[0] if bearer == members[1] else members[1]
	t.check(whole.resting_count() == Rig.FRONT and bearer.resting_count() == Rig.FRONT - 1 and b.banner_carrier() != null and not b.banner_carrier().parked, "the block rests, its banner's man awake (%d + %d)" % [whole.resting_count(), bearer.resting_count()])
	var worst := 0.0
	var fewest := 99
	var track := func() -> void:
		worst = maxf(worst, maxf(_off_slots(members[0]), _off_slots(members[1])))
		fewest = mini(fewest, members[0].resting_count() + members[1].resting_count())
	var to := b.lead() + Vector2(10.0, 0.0)
	b.order(WarSquad.Order.MARCH, to)
	var secs := 0.0
	while secs < 40.0 and b.lead().distance_to(to) > 0.1:
		run.call(DT, track)
		secs += DT
	t.check(b.lead().distance_to(to) <= 0.1, "all at rest the block marches to its point (%.2f off, %.1f s)" % [b.lead().distance_to(to), secs])
	var to2 := b.lead() + Vector2(0.0, 10.0)
	b.order(WarSquad.Order.MARCH, to2)
	secs = 0.0
	while secs < 60.0 and b.lead().distance_to(to2) > 0.1:
		run.call(DT, track)
		secs += DT
	t.check(b.lead().distance_to(to2) <= 0.1 and members[0].facing.dot(Vector2.DOWN) > 0.9, "and wheels to its new way (facing %s, %.1f s)" % [members[0].facing, secs])
	b.order(WarSquad.Order.HOLD, b.lead())
	run.call(4.0, track)
	var still := b.lead()
	run.call(1.0)
	t.check(b.lead().distance_to(still) < 0.001 and _off_slots(members[0]) < 0.01 and _off_slots(members[1]) < 0.01, "and halts, each on his slot")
	t.check(worst < 0.01, "a row in his rank stood on his slot all along (%.3f)" % worst)
	t.check(fewest >= 2 * Rig.FRONT - 1, "and nobody woke for the march (%d rest at the fewest)" % fewest)
	b.dissolve()  # (the Callables on the squads capture the battalion)
	Rig.done(s)


## The Capital's host at level 7: its foot rests where no foe is near, and fewer Persons stand on the field for it (bench_focus' count); the crews, the riders and the knights never rest.
static func _capital_live_count(t) -> void:
	var s := Dir._world(1, [], CrusadeMuster.make("capital", Conquest.population("capital"), 0, 7))
	var d: CrusadeDirector = s.d
	var kinds_ok := true
	for sq in d.halcyon + d.ours:
		var kind := String(d._role.get(sq, ""))
		var want := sq.ranks != null and CrusadeDirector.REST_KINDS.has(kind) and not sq.mounted() and sq.unit() != WarUnits.H9
		if sq.rests != want:
			kinds_ok = false
	t.check(kinds_ok, "the foot of the lines rest, no crew, rider, knight or Champion's squad does")
	Dir._run(s, 40.0)
	var lying := 0
	var all := 0
	for sq in d.halcyon + d.ours:
		lying += sq.resting_count()
		all += sq.members().size()
	var live: int = d.bench_focus().n
	print("A6 capital lv7 at 40 s: %d living fighters, %d on the field, %d at rest" % [all, live, lying])
	t.check(lying >= 40 and live <= all - lying, "the Capital's host rests (%d of %d at rest, %d on the field)" % [lying, all, live])
	Dir._done(s)
