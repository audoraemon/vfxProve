class_name WarSquad
extends RefCounted
## One squad of the War Field (Crusade War spec 5.2-5.4, 11, CW12, CW24, CW28): director-owned Persons on one `side`, no town duties
## (post_group -1, no corps), an order, and formation slots round a lead point. It looks at its orders every LOOK seconds, staggered by
## its index, never per frame; each figure goes for the nearest foe of the other side within its sight, else takes its slot. No RNG.
##
## `spec` (the director fills it from WarUnits): {"tint": Color (optional), "members": [{"unit": "H1", "design": "crusader_footman",
## "n": 10, "role": ""|"bearer"|"priest"|"prophet"|"champion", "stats": WarUnits.stats(unit)}, ...]} -- stats keys health, blow,
## reach (0: melee), swing, pace, fearless, aura {} or {"r", "mult"}. The members stand rank by rank in the order given.

enum Order { MARCH, HOLD, CHARGE, SHOOT, GUARD, CREW, ROUT }

## The two sides' numbers on Person.side.
const SIDE_OURS := 1
const SIDE_HALCYON := 2
const LOOK := 0.25
const GAP := 0.7
## How far a figure sees a foe, by order (a ranged figure sees its reach and a little over).
const SIGHT_MARCH := 6.0
const SIGHT_HOLD := 5.0
const SIGHT_CHARGE := 60.0
const SIGHT_GUARD := 5.0
const SIGHT_CREW := 4.0
const FIGHT_SECONDS := 30.0
## A figure further from its squad's lead than this is a straggler (the figure mark, spec 10.1).
const STRAGGLE := 6.0
const AURA_R := 6.0

var side := SIDE_HALCYON
var index := 0
var current_order := Order.HOLD
var target: Variant = Vector2.INF
## Which way the squad faces while it stands (a march faces its target).
var facing := Vector2.RIGHT
var bearer: Person
var priest: Person
var prophet: Person
var champion: Person
## A Callable(p: Person) -> float some other holder's aura answers (the Prophet's, over every squad of ours); empty: none.
var extra_aura := Callable()
## A squad whose figures only work (a ram's crew): they never pick a foe, so nothing draws them off their charge.
var passive := false
## How often this squad's blows land before any aura (1.0 = a full blow; the director sets less for untrained militia).
var blow_base := 1.0
## A Callable(foe: Person) -> int ranking the foes a figure may pick: a lower rank is taken first, however far (the militia leave the ram's crew for last, the
## veterans take them first); empty: the nearest foe, as before.
var prefer := Callable()
## A rank at or above this is never chosen (the foe is skipped altogether, not merely taken last).
const SKIP_RANK := 99

var _d: MissionDirector
var _members: Array[Person] = []
var _blow := {}
var _role := {}
var _unit := {}
var _sight := {}
var _auras: Array = []
var _lead := Vector2.ZERO
var _look_in := 0.0
var _fled := 0
var _rows := 2
var _fallen: Array[Dictionary] = []
var _started := 0
## The rng that seeds each figure's own (the director's; null: the crowd's own stream).
var _seeds: RandomNumberGenerator


## A squad of `spec` at `at` for `side`, in the order `index` (it looks at its orders every LOOK seconds, offset by its index); `marks`, when
## given, has the squad registered (the side ring and pennant, spec 10.1).
static func make(d: MissionDirector, side_: int, spec: Dictionary, at: Vector2, index_: int, marks: WarMarks = null, seeds: RandomNumberGenerator = null) -> WarSquad:
	var s := WarSquad.new()
	s._d = d
	s._seeds = seeds
	s.side = side_
	s.index = index_
	s.facing = Vector2.RIGHT if side_ == SIDE_HALCYON else Vector2.LEFT
	s._lead = at
	s._look_in = fposmod(float(index_) * 0.07, LOOK)
	var tint: Color = spec.get("tint", Color(0, 0, 0, 0))
	var total := 0
	for m in spec.members:
		total += int(m.n)
	var k := 0
	for m in spec.members:
		for i in int(m.n):
			var p := s._spawn(m, tint, at + s._slot(k, total))
			k += 1
			if p != null:
				s._members.append(p)
	s._started = s._members.size()
	s._rows = 2
	if marks != null:
		marks.add_squad(s)
	return s


func _spawn(m: Dictionary, tint: Color, at: Vector2) -> Person:
	var crowd := _d.crowd
	var spot := at
	if crowd._grid != null:
		var w := crowd._grid.nearest_walkable(at)
		if w != Vector2.INF:
			spot = w
	var p := crowd.add_soldier(spot, _seeds)
	var st: Dictionary = m.stats
	p.post_group = -1
	p.corps = Person.Corps.NONE
	p.side = side
	p.design_wanted = str(m.design)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # no green fringe at the key's edge
	p.material = WarPalette.material()  # the one shared palette-key material (CW22): never one per figure
	p.tabard_tint = tint
	p.health = float(st.health)
	var reach := float(st.reach)
	p.fight_reach = reach if reach > 0.0 else Person.FIGHT_REACH
	p.fight_swing = float(st.swing)
	p.pace = float(st.pace)
	p.walk_speed = p._mind_speed()
	if bool(st.fearless):
		p.fearless_left = 1.0e9
	_blow[p] = float(st.blow)
	_role[p] = str(m.get("role", ""))
	_unit[p] = str(m.unit)
	_sight[p] = maxf(p.fight_reach + 2.0, SIGHT_MARCH) if p.fight_reach > 1.0 else SIGHT_MARCH
	match str(m.get("role", "")):
		"bearer":
			bearer = p
		"priest":
			priest = p
		"prophet":
			prophet = p
		"champion":
			champion = p
	var aura: Dictionary = st.get("aura", {})
	if not aura.is_empty():
		_auras.append([p, float(aura.r), float(aura.mult)])
	return p


## Set the squad's order: a point (Vector2), a thing with a ground_pos (a Person, the ram), or a Callable returning a point. A hold or a
## shoot stands at once where it is told; a march, a charge, a guard and a crew move the lead point on in step().
func order(o: Order, at: Variant = Vector2.INF) -> void:
	current_order = o
	target = at
	if o == Order.HOLD or o == Order.SHOOT:
		var to := _point()
		_lead = to if to != Vector2.INF else centre()
	_look_in = 0.0


## Where the order points now (INF for none): a point as it is, a thing's ground_pos, a Callable's answer.
func _point() -> Vector2:
	if target is Vector2:
		return target
	if target is Callable:
		var c: Callable = target
		return c.call() if c.is_valid() else Vector2.INF
	if typeof(target) == TYPE_OBJECT and is_instance_valid(target) and "ground_pos" in target:  # (a wrecked ram is freed: `is` on a freed instance is an error)
		return target.ground_pos
	return Vector2.INF


func step(delta: float) -> void:
	_advance(delta)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK
		_look()


## The lead point moves: along a march or a charge at the squad's slowest pace, to a guarded or crewed thing at once, else it stays.
func _advance(delta: float) -> void:
	var to := _point()
	match current_order:
		Order.MARCH, Order.CHARGE:
			if to != Vector2.INF and _lead.distance_to(to) > 0.05:
				var v := (to - _lead)
				facing = v.normalized()
				var pace := _slowest()
				var speed := DummyEnemy.WALK_SPEED * pace * (Person.PANIC_SPEED if current_order == Order.CHARGE else 1.0)
				_lead += v.normalized() * minf(speed * delta, v.length())
		Order.GUARD, Order.CREW:
			if to != Vector2.INF:
				_lead = to


func _slowest() -> float:
	var pace := 99.0
	for p in _members:
		if is_instance_valid(p):
			pace = minf(pace, p.pace)
	return pace if pace < 99.0 else 1.0


## One look: reap the fallen, count the fled, then each figure fights or takes its slot.
func _look() -> void:
	var live: Array[Person] = []
	for p in _members:
		if is_instance_valid(p) and p.is_alive():
			live.append(p)
		else:
			_fallen.append({"unit": _unit.get(p, ""), "role": _role.get(p, "")})
	_members = live
	_fled = 0
	if _members.is_empty():
		return
	var foes: Array[Person] = []
	var scan := _spread() + (SIGHT_CHARGE if current_order == Order.CHARGE else 12.0)
	if current_order != Order.ROUT and _d != null and _d.crowd != null and _d.crowd._field != null:
		var at := centre()
		for e in _d.crowd._field.in_radius(at, scan):
			var q := e as Person
			if q != null and q.side != 0 and q.side != side and q.is_alive() and not q.inside and not q.is_down():
				foes.append(q)
	var n := _members.size()
	var k := 0
	for p in _members:
		var slot := _lead + _slot(k, n)
		k += 1
		if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE or p.mind == Person.Mind.CONFUSED:
			_fled += 1  # (Discord's confusion counts as flight: half a death, until it wears off, spec 8)
			continue
		if p.is_down() or p.held_by_god() or p.whisper_held():
			continue  # a whisper's order (the attack order on a crusader foe) is the god's: the squad does not take him back
		p.blow_scale = aura(p)
		if current_order == Order.ROUT:
			_run(p, _point() if _point() != Vector2.INF else slot)
			continue
		var blow: float = _blow.get(p, 0.0)
		var foe: Person = null
		if blow > 0.0 and not passive:
			foe = _nearest(p, foes)
		if foe != null:
			if p.mind != Person.Mind.FIGHT or p.fight_target != foe:
				p.fight(foe, FIGHT_SECONDS, blow, Person.FightRule.TARGET_ONLY, _sight_for(p))
			continue
		if p.mind == Person.Mind.FIGHT:
			p.stop_fighting()
		if p.mind != Person.Mind.POST or p.anchor.distance_to(slot) > 0.6:
			p.send_to_post(slot, false, current_order == Order.CHARGE)


func _run(p: Person, to: Vector2) -> void:
	if p.mind != Person.Mind.POST or p.anchor.distance_to(to) > 0.6:
		p.send_to_post(to, false, true)


func _sight_for(p: Person) -> float:
	var base: float = _sight.get(p, SIGHT_MARCH)
	match current_order:
		Order.HOLD:
			return minf(base, maxf(SIGHT_HOLD, p.fight_reach + 0.5))
		Order.CHARGE:
			return SIGHT_CHARGE
		Order.SHOOT:
			return p.fight_reach + 0.5 if p.fight_reach > 1.0 else SIGHT_HOLD
		Order.GUARD:
			return SIGHT_GUARD
		Order.CREW:
			return SIGHT_CREW
	return base


func _nearest(p: Person, foes: Array[Person]) -> Person:
	var sight := _sight_for(p)
	var best: Person = null
	var best_d := sight * sight
	var best_rank := 1 << 30
	for q in foes:
		if not is_instance_valid(q) or not q.is_alive():
			continue
		var d := q.ground_pos.distance_squared_to(p.ground_pos)
		if d > sight * sight:
			continue
		var rank := int(prefer.call(q)) if prefer.is_valid() else 0
		if rank >= SKIP_RANK:
			continue
		if rank < best_rank or (rank == best_rank and d <= best_d):
			best_rank = rank
			best_d = d
			best = q
	return best


## The slot of figure `k` of `n` round the lead point: ranks across the facing, the bearer-less rest behind; a guard or a crew rings its charge.
func _slot(k: int, n: int) -> Vector2:
	if current_order == Order.GUARD or current_order == Order.CREW:
		var a := TAU * float(k) / float(maxi(n, 1))
		return Vector2.from_angle(a) * (1.5 if current_order == Order.GUARD else 1.2)
	var rows := _rows if current_order == Order.HOLD or current_order == Order.SHOOT else 3
	var cols := ceili(float(n) / float(rows))
	var row := k / cols
	var col := k % cols
	var across := Vector2(-facing.y, facing.x)
	return across * (float(col) - float(cols - 1) * 0.5) * GAP - facing * float(row) * GAP


func _spread() -> float:
	return GAP * ceilf(sqrt(float(maxi(_members.size(), 1)))) * 1.5


## The aura on figure `p` now: the best multiplier of a bearer or Prophet of this squad within AURA_R (their own stats), else
## `extra_aura`'s, else 1.0.
func aura(p: Person) -> float:
	var best := blow_base
	for a in _auras:
		var h: Person = a[0]
		if is_instance_valid(h) and h.is_alive() and h != p and h.ground_pos.distance_to(p.ground_pos) <= float(a[1]):
			best = maxf(best, float(a[2]))
	if extra_aura.is_valid():
		best = maxf(best, float(extra_aura.call(p)))
	return best


## How many of the squad's living figures are fighting now (no list is built: the director counts engagement every look).
func fighting() -> int:
	var n := 0
	for p in _members:
		if is_instance_valid(p) and p.is_alive() and p.mind == Person.Mind.FIGHT:
			n += 1
	return n


func members() -> Array[Person]:
	var live: Array[Person] = []
	for p in _members:
		if is_instance_valid(p) and p.is_alive():
			live.append(p)
	return live


func alive() -> int:
	return members().size()


## How many were placed at the start.
func started() -> int:
	return _started


## The squad's centre: the mean of its living (Vector2.ZERO when none).
func centre() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for p in _members:
		if is_instance_valid(p) and p.is_alive():
			sum += p.ground_pos
			n += 1
	return sum / float(n) if n > 0 else Vector2.ZERO


## Where the squad means to be (the lead point), so a mark can sit there before the figures have gathered.
func lead() -> Vector2:
	return _lead


## How many of its figures were running scared at the last look.
func fled() -> int:
	return _fled


## `n` living figures with no role move to `other` (a ram's fresh crew sent from a footman squad): their blow, unit and sight go with them.
## The figures handed over, fewer than `n` when the squad has fewer to spare; `skip` (a Callable(p) -> bool) names figures that are not to go.
func hand_to(other: WarSquad, n: int, skip := Callable()) -> Array[Person]:
	var out: Array[Person] = []
	var keep: Array[Person] = []
	for p in _members:
		var spared := skip.is_valid() and is_instance_valid(p) and bool(skip.call(p))  # (a figure the god holds takes no job)
		if out.size() < n and not spared and is_instance_valid(p) and p.is_alive() and str(_role.get(p, "")) == "":
			out.append(p)
		else:
			keep.append(p)
	_members = keep
	for p in out:
		other._members.append(p)
		other._blow[p] = _blow.get(p, 0.0)
		other._role[p] = ""
		other._unit[p] = _unit.get(p, "")
		other._sight[p] = _sight.get(p, SIGHT_MARCH)
		_blow.erase(p)
		_role.erase(p)
		_unit.erase(p)
		_sight.erase(p)
	return out


## Figures that have fallen since the last call, [{unit, role}], for the director's morale: the list is cleared.
func take_fallen() -> Array[Dictionary]:
	var out := _fallen
	_fallen = []
	return out


## Whether `p` is a straggler: away from the squad's lead by more than STRAGGLE (spec 10.1).
func straggler(p: Person) -> bool:
	return p.ground_pos.distance_to(_lead) > STRAGGLE


## The role of `p` in this squad ("", "bearer", "priest", "prophet" or "champion").
func role_of(p: Person) -> String:
	return str(_role.get(p, ""))


## The figures as placed, living or not (read only; the marks walk it without building an array).
func roster() -> Array[Person]:
	return _members
