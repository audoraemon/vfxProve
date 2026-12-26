class_name TributeDirector
extends TaxCollectorDirector
## The King's Tribute on the Tier 1 board (Tier 1 rework, Task 1; design kings-tribute.md Revision 1, rulings TR-1..TR-9): three collectors walk their rounds
## from 0:00, each from his own quarter, with no hideout, no escort and no counting-house. At each debtor's door he stands out of doors and knocks for COLLECT
## seconds (a doorstep hush keeps the door quiet: a QuietRings ring that moves with him), and the house's coin moves into his satchel; after his last door he
## takes the satchel to the Treasury (the Citadel's gate), where it is secured and he is done for the night. A QuotaLedger counts the coin: the crown needs `quota`
## of the hundred (drawn each night from QUOTAS, T1-R14), so the god wins the moment the most that can still be secured falls under it, and loses the moment it is secured (QuotaObjective).
##
## Every way to stop him is one event the ledger shows once (design §3.4): removed (killed, out of the walls, sent home sick, body gone) his satchel is lost and
## his unvisited houses pass to the nearest collector still on his round, or are all lost with the last; confused at a door the house is lost; frightened with
## coin his satchel is dropped; a house burning, fallen or rotted loses its coin; a sealed door loses its house. Only the board reaches this class
## (TributeBoard.apply); the single-star Tax Collector is TaxCollectorDirector as it was.
##
## The API the scripted policy reads: collectors(), on_round(q), satchel(q), houses_left(q), knocking(q), knock_left(q), next_door(q), next_eta(q), secure_eta(q),
## house_coin(s), house_door(s), houses(), door_sealed(door), removed(q), treasury(), quota_ledger() and the ledger itself.

## The coin the crown needs, how long a knock lasts (mission seconds), and the doorstep hush's radius (g; above Crowd.DOOM_WITNESS, so a doorstep kill is unseen).
const QUOTA := 50
## Night-to-night variety (T1-R14, TR-14): the quotas a night may draw (the crown's need, give or take a little: the HUD shows the drawn one),
## and, per collector, the house he knocks first (FIRSTS: the index into his round as found) and the order of the rest (as found, or reversed). Every choice is fair: a longer walk only gives
## the god more time, and doing nothing still loses well before dawn (tests/test_tribute_rework.gd walks every choice).
const QUOTAS := [45, 50, 55]
const FIRSTS := [0, 1, 2]
const REST_ORDERS := [[0, 1], [1, 0]]
const COLLECT := 8.0
const KNOCK_R := 2.5
## Where each collector is set down at 0:00 (g): the counting-house's door, the north block, the east block by the barracks.
## (Mission Cards §6.2) The 4th row is the Tier 2 team, the west block.
const STARTS := [Vector2(11.5, 0.4), Vector2(3.5, -8.0), Vector2(6.2, 5.4), Vector2(-9.9, -5.4)]
## Each collector's round: the dwelling nearest each spot whose door the street reaches, in his order (design §3.1).
const TRIBUTE_ROUNDS := [
	[Vector2(6.5, 11.5), Vector2(-3.5, 12.5), Vector2(-8.0, 11.5)],
	[Vector2(6.0, -10.4), Vector2(-3.4, -10.4), Vector2(-10.0, 2.5)],
	[Vector2(6.2, 5.4), Vector2(-1.0, 8.0), Vector2(-7.6, 5.4)],
	[Vector2(-9.9, -3.5), Vector2(-12.1, 0.2), Vector2(-9.9, 5.5)],
]
## The coin each round's houses hold, in order (a town with a longer round than this table gives DEFAULT_COIN a house).
const COINS := [[15, 15, 10], [10, 10, 10], [10, 10, 10], [10, 10, 10]]
const DEFAULT_COIN := 10
## The names a town's overrides may set besides the base's (Overrides: a subclass names its own list).
const TRIBUTE_TOWN_VARS := ["starts", "coins"]
const TREASURY_LABEL := "TREASURY"
const WHY_STOPS := "HE STOPS, BUT KEEPS THE SATCHEL"
const WHY_EMPTY := "NOTHING TO TAKE YET"
const WHY_PAID := "THE DOOR IS ALREADY PAID"
const WHY_PASS := "HIS DOORS PASS ON"
const B_TAKEN := "A DEPUTY TAKES UP HIS ROUND"
const B_LAST := "THE LAST COLLECTOR FALLS"
const B_SHUT := "THE DEBTOR SHUTS HIS DOOR"
const B_DROP := "THE COLLECTOR DROPS HIS SATCHEL"
const B_LOST := "THE DEBTOR'S COIN IS LOST"
const B_SEALED := "NO ONE COMES TO THE DOOR"
const B_IN := "THE TRIBUTE IS IN"
const B_EMPTY := "HE REACHES THE TREASURY EMPTY-HANDED"
const B_SICK := "A COLLECTOR GOES HOME SICK"
const B_GUARD := "A GUARD TAKES UP THE SATCHEL"
## How a guard's sight is judged when his collector falls: he sees it when he stands out of doors within his own reach of the spot (Crowd.witness_reach).

var starts: Array = STARTS
var coins: Array = COINS
## Mission Cards §6.2 (tuned by ScaleBook at Tier 2, tuned or default): how many of the rounds walk (3, the 4th row of STARTS / TRIBUTE_ROUNDS / COINS is the Tier 2
## team), how many soldiers walk with each collector (0; the base's _add_quarry guard count), and the coin the houses hold in all (100; 130 with the 4th team),
## which the QUOTAS draw is scaled by when no quota is tuned.
var teams := 3
## `--layout=<i>` of the Tier 2 gate (god_t2.force_layout; -1: the seed's draw): the night plays one fixed set of draws, i % 3 the quota, and for team k the first house
## (i + k) % 3 and the rest's order (i / 3 + k) % 2, so layouts 0-5 meet every first house and both orders.
static var forced_layout := -1
var guards_per_collector := 0
var coin_total := 100
## The night's variety stream (T1-R14): set before setup by a test (NightVariety.fixed), else drawn from the crowd's night seed in _plan().
var variety: NightVariety = null
## The quota tonight drew (QUOTAS), and each collector's drawn order as indices into his round as _plan() found it.
## `quota` is tuned-or-drawn (Mission Cards §6.2, R10 b): the Tier 2 profile sets it to the quota's ceiling (65 of 130) and the night draws
## QUOTAS' offset below it (the dearest draw gives the ceiling), so the coin to stop is never under Tier 1's share; with none set, _plan() draws it as
## QUOTAS scaled by coin_total / 100.
var quota: int:
	get:
		return _quota
	set(v):
		_quota_cap = v
		_quota_tuned = true
var _quota := QUOTA
var _quota_cap := QUOTA
var _quota_tuned := false
var round_orders: Array = []
## The coin ledger (quota `quota`): one source per house, carriers keyed by the collector's index.
var ledger := QuotaLedger.new(QUOTA)
## The doorstep rings: one per collector, held while he knocks.
var _rings := QuietRings.new()
## Per house: its source id by instance id, the house by id, its door by id; per `_plan()`: the coin by house instance id.
var _id_of := {}
var _house_of := {}
var _door_of := {}
var _coin_of := {}
## Quarry indices already removed, and the ones whose doorstep ring is held now.
var _removed := {}
## Mission Cards R10 c ("limited replacements"): the teams a guard has taken over once already, by the fallen collector's index, and how many teams the night began with.
var _replaced := {}
var _teams_at_start := 0
## The collectors who reached the Treasury (TR-3), by index: done for the night.
var _done := {}
var _ringed := {}
## Where each collector last stood alive (a body freed since still has a place to hand his doors on from).
var _where := {}
var _start_pts: Array[Vector2] = []
## Counters for the report.
var dropped := 0
var lost_houses := 0
## Wish Rework (spec §9; read by the wishes only): the banner a house's coin was lost with, by its source id, and the coin each collector secured at
## the Treasury, by his index. Written where the loss or the securing already happens; nothing reads them to decide anything.
var _lost_why := {}
var _secured_by := {}


## Mission Talk: the moments and roles of the written words (TributeScenes).
const TALK_MOMENTS: Array[StringName] = [&"round", &"escorted", &"knock", &"carry", &"homeward", &"secured", &"one_down", &"last_one", &"murder",
	&"deputy", &"dropped", &"shut", &"sealed", &"ruined"]
const TALK_ROLES: Array[StringName] = [&"collector", &"knocker", &"debtor", &"homeward", &"escort", &"deputy", &"home", &"witness"]
## How near a soldier stands to the collector he walks with (g), and the real seconds an event stays news: the reaction to it is that old at most.
const TALK_ESCORT := 5.0
const TALK_NEWS := MissionTalk.REACT_WAIT
## Only the talk reads this: what happened, as {"moment", "at", "who" (the index of the collector it happened to, or -1), "clock"}.
var _talk_news: Array[Dictionary] = []


func _init() -> void:
	super()
	visit_outdoors = true
	no_hide = true
	walls_stop = true
	smoke_out = false
	visit_seconds = COLLECT
	rounds = TRIBUTE_ROUNDS
	guards = [0, 0, 0]


## No hideout: three collectors, each from his own start, set out at 0:00 (the hand-over and the ledger are set up in _begin()).
func _plan() -> void:
	hideout = null
	safe_at = Places.point(&"citadel_gate")
	stop_label = "DEBTOR"
	safe_label = TREASURY_LABEL
	_start_pts.clear()
	if variety == null:
		if forced_layout >= 0:
			var picks: Array = [forced_layout % 3]
			for k in 4:
				@warning_ignore("integer_division")
				picks.append_array([(forced_layout + k) % 3, (forced_layout / 3 + k) % 2])
			variety = NightVariety.fixed(picks, crowd._seed if crowd != null else 0, "tax_collector")
		else:
			variety = NightVariety.of(crowd, "tax_collector")
	var drawn := int(variety.pick(QUOTAS))
	# (draw order: the quota, then each collector's first house and the order of the rest)
	_quota = _quota_cap - (int(QUOTAS.max()) - drawn) if _quota_tuned else roundi(drawn * coin_total / 100.0)
	round_orders.clear()
	var taken: Array = []
	for i in mini(teams, rounds.size()):
		var start := _walkable(_raw_start(i))
		_start_pts.append(start)
		var stops: Array[Structure] = []
		var j := 0
		for spot: Vector2 in rounds[i]:
			var h := _house_reached(spot, start, taken)
			if h != null:
				stops.append(h)
				taken.append(h)
				_coin_of[h.get_instance_id()] = _coin_for(i, j)
			j += 1
		stops = _drawn_order(stops)
		var q := _add_quarry("COLLECTOR", 0.0, stops, (int(guards[i]) if i < guards.size() else 0) + guards_per_collector)
		q.scheduled = false


## The guards of the board night (Mission Cards §6.2): the base's _send_guards (a ring round the collector out of doors, round his door while he knocks indoors), except
## that a collector on the move out of doors is followed hurried, so a man of the watch keeps his pace instead of strolling behind. Tier 1 has no guards: the base's own.
func _send_guards() -> void:
	if guards_per_collector <= 0:
		super()
		return
	var slot := 0
	for q in quarries:
		var base := slot
		slot += q.guards.size()
		if q.dead or q.state == State.SAFE or q.state == State.OUT or not _alive(q.target):
			continue
		var out := not q.target.inside
		var hurried := q.state == State.FLEEING or (out and q.state == State.WALKING)
		for i in q.guards.size():
			var g: Variant = q.guards[i]
			if not _alive(g) or reserved.has(g) or not _tends(g as Person):
				continue
			var spot := _ring_spot(q.target.ground_pos, guard_r, i, q.guards.size(), 0.5) if out \
				else _ring_spot(_door_in(q), DOOR_GUARD_R, base + i, _guard_total, 0.5)
			if (g as Person).anchor.distance_to(spot) > GUARD_MOVE:
				(g as Person).send_to_post(spot, false, hurried)


## A collector's guards stand nearest his own start (the base's hideout door is none here).
func _appoint_guards(q: Quarry, taken: Array) -> Array[Person]:
	return _free_soldiers(_start_at(q), q.guard_count, taken)


## `stops` in tonight's order (T1-R14): the drawn first house, then the rest in the drawn order (as found, or reversed). Each house keeps its own coin.
## Every round makes the same two draws whatever its length (FIRSTS, then REST_ORDERS), so one round's size never shifts the next round's picks;
## a round with fewer houses than the drawn first takes it modulo its size.
func _drawn_order(stops: Array[Structure]) -> Array[Structure]:
	var pick := int(variety.pick(FIRSTS))
	var flip: Array = variety.pick(REST_ORDERS)
	var order: Array = []
	if not stops.is_empty():
		var first := pick % stops.size()
		var rest: Array = range(stops.size()).filter(func(k: int) -> bool: return k != first)
		if flip == REST_ORDERS[1]:
			rest.reverse()
		order = [first] + rest
	round_orders.append(order)
	var out: Array[Structure] = []
	for k: int in order:
		out.append(stops[k])
	return out


## Where collector `i` starts, before the grid's snap: his `starts` entry; a town whose rounds are its own and whose starts are not (the Capital) starts him at his first house.
func _raw_start(i: int) -> Vector2:
	if starts == STARTS and rounds != TRIBUTE_ROUNDS and not (rounds[i] as Array).is_empty():
		return (rounds[i] as Array)[0]
	return starts[i] if i < starts.size() else (rounds[i] as Array)[0]


func _coin_for(i: int, j: int) -> int:
	if i < coins.size() and j < (coins[i] as Array).size():
		return int(coins[i][j])
	return DEFAULT_COIN


func _start_at(q: Quarry) -> Vector2:
	return _start_pts[q.index] if q.index < _start_pts.size() else hide_door


## The resident nearest his own start, made a noble for the night.
func _appoint_target(q: Quarry) -> Person:
	var p := _citizen_near(_start_at(q), CitizenProfile.Role.RESIDENT, _appointed())
	if p != null:
		p.profile.role = CitizenProfile.Role.NOBLE
	return p


func _begin() -> void:
	super()
	_teams_at_start = quarries.size()
	_build_ledger()
	_open_rings()
	for q in quarries:
		if q.state == State.WAITING and _alive(q.target):
			_set_out(q)  # everyone is out at 0:00
	for q in quarries:
		if _alive(q.target):
			_where[q.index] = q.target.ground_pos


func _build_ledger() -> void:
	ledger = QuotaLedger.new(quota)
	var n := 0
	for q in quarries:
		for j in q.stops.size():
			var s := q.stops[j]
			var id := "h%d" % n
			n += 1
			var coin := int(_coin_of.get(s.get_instance_id(), DEFAULT_COIN))
			_id_of[s.get_instance_id()] = id
			_house_of[id] = s
			_door_of[id] = q.stop_doors[j]
			ledger.add_source(id, coin, coin, s.center())


func _open_rings() -> void:
	var spots: Array[Vector2] = []
	for i in quarries.size() * (2 if guards_per_collector > 0 else 1):  # (a guard who takes up a fallen collector's round gets a ring of his own)
		spots.append(_start_pts[i % _start_pts.size()] if not _start_pts.is_empty() else Vector2.ZERO)  # (a deputy slot waits at its team's start until his ring is moved to him)
	_rings.held_by = _knocking_indices
	_rings.is_mine = _is_collector
	_rings.setup(self, spots, KNOCK_R)


func _knocking_indices() -> Array[int]:
	var out: Array[int] = []
	for q in quarries:
		if knocking(q):
			out.append(q.index)
	return out


func _is_collector(p: Person) -> bool:
	for q in quarries:
		var t: Variant = q.target
		if t == p:
			return true
	return false


func _safe_banner() -> String:
	return B_IN


# ---------------------------------------------------------------- the policy's reads

## The ledger the objective, the HUD and the bots read.
func quota_ledger() -> QuotaLedger:
	return ledger


## `q` is out on his round: alive, not removed, not in the Treasury.
func on_round(q: Quarry) -> bool:
	return not _removed.has(q.index) and not q.dead and q.state in [State.WALKING, State.VISITING, State.WAITING, State.FLEEING] and _alive(q.target)


## Every collector on his round, in order.
func collectors() -> Array[Quarry]:
	var out: Array[Quarry] = []
	for q in quarries:
		if on_round(q):
			out.append(q)
	return out


func removed(q: Quarry) -> bool:
	return _removed.has(q.index)


func satchel(q: Quarry) -> int:
	return ledger.carried_by(q.index)


func knocking(q: Quarry) -> bool:
	return q.state == State.VISITING and not _removed.has(q.index) and q.leg < q.stops.size()


## Mission seconds left of his knock (0 when he is not knocking).
func knock_left(q: Quarry) -> float:
	return maxf(q.indoors_left, 0.0) if knocking(q) else 0.0


## His unvisited houses still holding coin, in his order (the one he knocks at included).
func houses_left(q: Quarry) -> Array[Structure]:
	var out: Array[Structure] = []
	for i in range(q.leg, q.stops.size()):
		var s := q.stops[i]
		if is_instance_valid(s) and house_coin(s) > 0:
			out.append(s)
	return out


## The door he walks to now: his next debtor's, the Treasury once his round is done.
func next_door(q: Quarry) -> Vector2:
	return _leg_goal(q)


## Mission seconds until he reaches that door (the walk at his pace now); 0 while he knocks.
func next_eta(q: Quarry) -> float:
	if knocking(q):
		return 0.0
	return walk_left(q.target, _leg_goal(q)) * mission_delta(1.0) if _alive(q.target) else INF


## Mission seconds until he would have secured all he will take: the walk to each remaining door, COLLECT at each, then the walk to the Treasury.
func secure_eta(q: Quarry) -> float:
	if not on_round(q):
		return INF
	var at := q.target.ground_pos
	var total := 0.0
	var i := q.leg
	if knocking(q):
		total += knock_left(q)
		at = q.stop_doors[q.leg]
		i += 1
	elif i < q.stops.size():
		total += walk_left(q.target, q.stop_doors[i]) * mission_delta(1.0) + COLLECT
		at = q.stop_doors[i]
		i += 1
	else:
		return walk_left(q.target, safe_at) * mission_delta(1.0)
	while i < q.stops.size():
		total += _walk_secs(q.target, road_len(at, q.stop_doors[i])) * mission_delta(1.0) + COLLECT
		at = q.stop_doors[i]
		i += 1
	return total + _walk_secs(q.target, road_len(at, safe_at)) * mission_delta(1.0)


## Real seconds to walk `dist` at `p`'s pace now: walk_left()'s own maths (TempleReport.walk_seconds), so every ETA shares one scale.
func _walk_secs(p: Person, dist: float) -> float:
	var slow := p.walk_speed / maxf(Person.PANIC_SPEED * p.pace, 0.0001)
	return dist / maxf(Person.PANIC_SPEED * p.pace * slow, 0.05)


## The coin a house still holds (0 for a house of no round).
func house_coin(s: Structure) -> int:
	var id: Variant = _id_of.get(s.get_instance_id() if is_instance_valid(s) else 0)
	return ledger.units(id) if id != null else 0


func house_door(s: Structure) -> Vector2:
	var id: Variant = _id_of.get(s.get_instance_id() if is_instance_valid(s) else 0)
	return _door_of.get(id, Vector2.INF) if id != null else Vector2.INF


## Every house still holding coin.
func houses() -> Array[Structure]:
	var out: Array[Structure] = []
	for id in ledger.sources():
		if ledger.units(id) > 0 and is_instance_valid(_house_of[id]):
			out.append(_house_of[id])
	return out


func treasury() -> Vector2:
	return safe_at


# ---------------------------------------------------------------- the wishes' reads (Wish Rework, spec §9)

## The people this director appointed in its setup(): the collectors (Wish Rework C14).
func appointed() -> Array[Person]:
	var out: Array[Person] = []
	for q in quarries:
		var t: Variant = q.target
		if t != null and is_instance_valid(t):
			out.append(t as Person)
	return out


## House `s`'s coin went into a collector's satchel: its source is emptied and still open (a lost source has its cap set to 0).
func collected(s: Structure) -> bool:
	var id: Variant = _id_of.get(s.get_instance_id() if is_instance_valid(s) else 0)
	return id != null and ledger.units(id) == 0 and ledger.cap(id) > 0


## A collector still on his round has house `s` ahead of him (the door he knocks at included), and it still holds coin.
func due(s: Structure) -> bool:
	if not is_instance_valid(s) or house_coin(s) <= 0:
		return false
	for q in quarries:
		if on_round(q) and q.stops.find(s, q.leg) >= 0:
			return true
	return false


## House `s`'s coin was lost because the house burned, fell or rotted (not shut, not sealed, not lost with the last collector).
func harmed_lost(s: Structure) -> bool:
	var id: Variant = _id_of.get(s.get_instance_id() if is_instance_valid(s) else 0)
	return id != null and _lost_why.get(id, "") == B_LOST


## `q` is off his round and not dead: out of the walls, or sent home sick (or a body freed: he got away).
func removed_alive(q: Quarry) -> bool:
	return _removed.has(q.index) and not q.dead


## The coin `q` secured at the Treasury (0 for one who has not reached it, or came empty-handed).
func secured_by(q: Quarry) -> int:
	return int(_secured_by.get(q.index, 0))


## A door lies within the circle of a live, sealed Leaving Is Prohibited (TR-7).
func door_sealed(door: Vector2) -> bool:
	for v: Variant in _noleave:
		if is_instance_valid(v) and (v as NoLeaveFx).sealed and not (v as NoLeaveFx).finished \
				and door.distance_to((v as NoLeaveFx).origin) <= (v as NoLeaveFx).lv_radius:
			return true
	return false


# ---------------------------------------------------------------- the knock

func _knock_begin(q: Quarry) -> bool:
	var s := q.stops[q.leg]
	var id: Variant = _id_of.get(s.get_instance_id())
	if id == null or ledger.units(id) <= 0:
		return false  # nothing to take: the door is paid or lost already
	var door: Vector2 = q.stop_doors[q.leg]
	if door_sealed(door):
		_lose_house(id, B_SEALED)
		return false
	_rings.move_spot(q.index, door)
	_ringed[q.index] = true
	return true


func _knock_done(q: Quarry) -> void:
	var id: Variant = _id_of.get(q.stops[q.leg].get_instance_id())
	if id != null:
		ledger.carry(id, q.index, ledger.units(id))


## A house's coin is lost (once): the ledger, the count and the banner.
func _lose_house(id: Variant, banner: String) -> void:
	if ledger.lose_source(id) > 0:
		lost_houses += 1
		_lost_why[id] = banner
		var s: Variant = _house_of[id]
		var owner := -1
		for q in collectors():
			if is_instance_valid(s) and q.stops.find(s, q.leg) >= 0:
				owner = q.index
		_talk_note({B_SHUT: &"shut", B_SEALED: &"sealed", B_LOST: &"ruined"}[banner], _door_of[id], owner)
		rules.banner.emit(banner)


func _reach_safe(q: Quarry) -> void:
	q.state = State.SAFE
	q.inside_of = null
	_sound(&"msn_door", q.target.ground_pos)
	_take_inside(q.target, null)
	_done[q.index] = true
	var n := ledger.secure(q.index)
	_secured_by[q.index] = n
	if n > 0:
		_talk_note(&"secured", safe_at, -1)
	rules.banner.emit(B_IN if n > 0 else B_EMPTY)


## The body is gone (Crowd.escape(), a freed body): removed like a death (TR-5).
func _lost(q: Quarry) -> void:
	q.state = State.OUT
	q.died_at = _clock
	q.inside_of = null
	_remove(q)


# ---------------------------------------------------------------- the step

func step(delta: float) -> void:
	_check_removals()
	_house_losses()
	_watch_knocks()
	_watch_walkers()
	super(delta)
	_sync_rings()
	_rings.step(delta)
	for q in quarries:
		if not _removed.has(q.index) and _alive(q.target):
			_where[q.index] = q.target.ground_pos


## Whoever fell, was stopped out of the walls or lies sick abed is removed, once (TR-5).
func _check_removals() -> void:
	for q in quarries:
		if _removed.has(q.index) or _done.has(q.index):
			continue  # (final review) one already in the Treasury is done for the night: a later death there removes nothing and banners nothing
		if q.dead and q.state != State.OUT and _guard_takes_over(q):
			continue
		if q.dead or q.state == State.OUT:
			_remove(q)
		elif q.state != State.SAFE and _alive(q.target) and q.target.home_sick:
			q.state = State.OUT
			q.died_at = _clock
			q.inside_of = null
			if timeline != null and q.index + 1 < quarries.size():
				timeline.expect("out_%d" % (q.index + 1), out_at(q.index + 1))
			_remove(q, true)


## A collector killed in his guard's sight (Mission Cards R10 c, "limited replacements"): the guard takes up the satchel and finishes the round, once per team. The guard
## becomes a collector of his own (a new quarry, tagged and ringed like the rest) with the fallen man's unvisited houses and his coin; true when one did. A guard who did
## not see it, who fell with him, or a team that was replaced already, changes nothing: the ordinary removal follows.
func _guard_takes_over(q: Quarry) -> bool:
	if guards_per_collector <= 0 or q.index >= _teams_at_start or _replaced.has(q.index):
		return false
	var at: Vector2 = _where.get(q.index, safe_at)
	var guard: Person = null
	for g: Variant in q.guards:
		if _alive(g) and not (g as Person).inside and (g as Person).ground_pos.distance_to(at) <= crowd.witness_reach(g as Person, true):
			guard = g
			break
	if guard == null:
		return false
	var stops: Array[Structure] = []
	var doors: Array[Vector2] = []
	for i in range(q.leg, q.stops.size()):
		var s := q.stops[i]
		if is_instance_valid(s) and house_coin(s) > 0:
			stops.append(s)
			doors.append(q.stop_doors[i])
	if stops.is_empty() and ledger.carried_by(q.index) <= 0:
		return false  # nothing left to carry on
	_removed[q.index] = true
	_replaced[q.index] = true
	_talk_note(&"one_down", at, -1)
	var nq := _add_quarry("DEPUTY", 0.0, stops, 0)
	nq.scheduled = false
	nq.stop_doors = doors
	nq.target = guard
	nq.state = State.WALKING
	ledger.hand_over(q.index, nq.index)
	_where[nq.index] = guard.ground_pos
	_rings.move_spot(nq.index, guard.ground_pos)
	guard.go_duty(_leg_goal(nq))
	rules.banner.emit(B_GUARD)
	return true


## `q` is out of the night: his satchel is lost; his unvisited houses pass to the nearest collector still on his round, or all coin is lost with the last (TR-3, TR-4).
func _remove(q: Quarry, sick := false) -> void:
	_removed[q.index] = true
	ledger.lose_carried(q.index)
	var from: Vector2 = q.target.ground_pos if is_instance_valid(q.target) else _where.get(q.index, safe_at)
	_talk_note(&"one_down", from, -1)
	var passed: Array[Array] = []
	for i in range(q.leg, q.stops.size()):
		var s := q.stops[i]
		if is_instance_valid(s) and house_coin(s) > 0:
			passed.append([s, q.stop_doors[i]])
	var taker: Quarry = null
	var best := INF
	for o in quarries:
		if o == q or _removed.has(o.index) or not on_round(o):
			continue
		var d := from.distance_to(o.target.ground_pos)
		if d < best:
			best = d
			taker = o
	if taker == null:
		for id in ledger.sources():
			if ledger.lose_source(id) > 0:
				lost_houses += 1
		rules.banner.emit(B_LAST)
		return
	for row in passed:
		taker.stops.append(row[0] as Structure)
		taker.stop_doors.append(row[1] as Vector2)
	if not passed.is_empty():
		_talk_news.back()["who"] = taker.index
		rules.banner.emit(B_TAKEN)
	elif sick:
		rules.banner.emit(B_SICK)


## A house with coin that burns, falls or rots before it is collected loses its coin (any house, any time).
func _house_losses() -> void:
	for id in ledger.sources():
		if ledger.units(id) <= 0:
			continue
		var s: Variant = _house_of[id]
		if not is_instance_valid(s) or (s as Structure).destroyed or _burning(s as Structure) or (s as Structure).blighted:
			_lose_house(id, B_LOST)


## A collector knocking at a door: confused, the debtor shuts it; frightened, his satchel falls and the knock is off; a sealed law over the door closes it.
func _watch_knocks() -> void:
	for q in quarries:
		if not knocking(q) or not _alive(q.target):
			continue
		var id: Variant = _id_of.get(q.stops[q.leg].get_instance_id())
		if q.target.mind == Person.Mind.CONFUSED:
			if id != null:
				_lose_house(id, B_SHUT)
			q.leg += 1
			q.state = State.WALKING
		elif q.target.mind in FRIGHT:
			_drop(q)
			q.state = State.WALKING  # the door is still due: he comes back to it when the fright is over
		elif door_sealed(q.stop_doors[q.leg]):
			if id != null:
				_lose_house(id, B_SEALED)
			q.leg += 1
			q.state = State.WALKING
			q.target.go_duty(_leg_goal(q))


## A collector in a fright (PANIC, FLEE, SHELTER) drops what he carries (TR-9).
func _watch_walkers() -> void:
	for q in quarries:
		if q.state == State.WALKING and not _removed.has(q.index) and _alive(q.target) and q.target.mind in FRIGHT:
			_drop(q)


func _drop(q: Quarry) -> void:
	if ledger.lose_carried(q.index) > 0:
		dropped += 1
		_talk_note(&"dropped", q.target.ground_pos if is_instance_valid(q.target) else _where.get(q.index, safe_at), -1)
		rules.banner.emit(B_DROP)


## The hush is let go the moment a knock is over, however it ended.
func _sync_rings() -> void:
	for q in quarries:
		if _ringed.get(q.index, false) and not knocking(q):
			_ringed[q.index] = false
			_rings.move_spot(q.index, _rings.spot(q.index))


func busy(p: Person) -> bool:
	return super(p) or _rings.busy(p)


func teardown() -> void:
	_rings.teardown()
	super()


## Blight sends a board collector home sick, which removes him (TR-5): he is no quarry that is only ill.
func quarry(_p: Person) -> bool:
	return false


func _judge(q: Quarry) -> void:
	var at := q.fell_at
	super(q)
	if not q.unseen:
		_talk_note(&"murder", at, -1)


# ---------------------------------------------------------------- Mission Talk

func talk_rows() -> Array:
	return TributeScenes.ROWS


## Mission Talk: who is who tonight and which of TALK_MOMENTS are true now. Read only; MissionTalk adds its own moments.
func talk_cast(cast: TalkCast) -> void:
	if quarries.is_empty():
		return
	# The last word of a lost night: by the Treasury, or, when the player looks elsewhere, by where he looks (only one he sees is heard).
	var at_gate := cast.eye == Vector2.INF or cast.eye.distance_to(safe_at) <= MissionTalk.WITNESS_REACH
	cast.near[&"witness"] = safe_at if at_gate else cast.eye
	var live := collectors()
	var there: Array[Quarry] = []
	for q in live:
		cast.places.append(q.target.ground_pos)
		if _talk_there(q.target):
			there.append(q)
	var knocks: Array[Quarry] = []
	for q in there:
		if q.state == State.WALKING and q.leg >= q.stops.size() and satchel(q) > 0:
			cast.now[&"homeward"] = true
			cast.put(&"homeward", q.target)
		if knocking(q) and is_instance_valid(q.stops[q.leg]) and not q.stops[q.leg].destroyed:
			knocks.append(q)
		if q.label == "DEPUTY":
			cast.now[&"deputy"] = true
			cast.put(&"deputy", q.target)
		_talk_escort(cast, q)
	_talk_collectors(cast, there)
	_talk_knock(cast, knocks)
	_talk_home(cast)
	_talk_events(cast, live)
	_talk_street(cast)


## The soldier who walks with `q` (Tier 2): not one who has taken up a satchel himself.
func _talk_escort(cast: TalkCast, q: Quarry) -> void:
	for g: Variant in q.guards:
		if _talk_there(g) and not _is_collector(g as Person) and (g as Person).ground_pos.distance_to(q.target.ground_pos) <= TALK_ESCORT:
			cast.now[&"escorted"] = true
			cast.put(&"escort", g)


## Who says a collector's line, and whether the lines of the round and of the bag are true of him. While a loss is news, only the one it
## happened to (his door, or the fallen man's doors), of the newest such news. Else those with a door left, while any has one (the others
## are bound for the Treasury); of them, while anybody carries coin, those who do.
func _talk_collectors(cast: TalkCast, there: Array[Quarry]) -> void:
	var owner := -1
	for news: Dictionary in _talk_news:
		if int(news.who) >= 0 and _talk_fresh(news):
			owner = int(news.who)
	var doors := there.filter(func(q: Quarry) -> bool: return q.leg < q.stops.size())
	var pool: Array = there.filter(func(q: Quarry) -> bool: return q.index == owner) if owner >= 0 else (doors if not doors.is_empty() else there)
	var carriers := pool.filter(func(q: Quarry) -> bool: return satchel(q) > 0)
	if not carriers.is_empty():
		cast.now[&"carry"] = true
	if (pool if owner >= 0 else there).any(func(q: Quarry) -> bool: return q.state == State.WALKING and q.leg < q.stops.size()):
		cast.now[&"round"] = true
	# (once the night is lost any of them may have the last word: the one the player sees)
	for q: Quarry in (there if ledger.lost() else (carriers if not carriers.is_empty() else pool)):
		cast.put(&"collector", q.target)


## The knock nearest the eye: the collector at the door and the voice behind it.
func _talk_knock(cast: TalkCast, knocks: Array[Quarry]) -> void:
	if knocks.is_empty():
		return
	var doors: Array[Vector2] = []
	for q in knocks:
		doors.append(q.stop_doors[q.leg])
	var door := cast.voice_near(&"debtor", doors)
	cast.now[&"knock"] = true
	cast.put(&"knocker", knocks[doors.find(door)].target)


## A voice behind a debtor's door nobody knocks at now: a door still to come; after the win, any that still has its coin at home.
func _talk_home(cast: TalkCast) -> void:
	var over := rules.main_done or rules.won
	var knocked: Array[Structure] = []
	for q in quarries:
		if knocking(q):
			knocked.append(q.stops[q.leg])
	var doors: Array[Vector2] = []
	for id: Variant in ledger.sources():
		var s: Variant = _house_of[id]
		if not is_instance_valid(s) or (s as Structure).destroyed or _burning(s as Structure) or knocked.has(s):
			continue
		if (not collected(s) and not harmed_lost(s)) if over else due(s):
			doors.append(_door_of[id])
	cast.voice_near(&"home", doors)


func _talk_events(cast: TalkCast, live: Array[Quarry]) -> void:
	if not _removed.is_empty():
		cast.now[&"one_down"] = true
		if live.size() == 1 and _done.is_empty():
			cast.now[&"last_one"] = true
	for why: String in _lost_why.values():
		if why != B_LOST:
			cast.now[{B_SHUT: &"shut", B_SEALED: &"sealed"}[why]] = true


## The town has one street for a scene of bystanders alone, so of what they speak of (the coin in, a death seen, a satchel dropped, a house
## lost) only the newest is true, and they are sought where it happened; after the win, by the Treasury or a debtor's door nearest the eye.
func _talk_street(cast: TalkCast) -> void:
	var heard := _talk_news.filter(func(n: Dictionary) -> bool: return n.moment in [&"secured", &"murder", &"dropped", &"ruined"])
	if not heard.is_empty():
		cast.now[heard.back().moment] = true
	if not (rules.main_done or rules.won):
		if not heard.is_empty():
			cast.near[&"bystander"] = heard.back().at
		return
	var best := safe_at
	if cast.eye != Vector2.INF:
		for door: Vector2 in _door_of.values():
			if door.distance_squared_to(cast.eye) < best.distance_squared_to(cast.eye):
				best = door
	cast.near[&"bystander"] = best


func _talk_note(moment: StringName, at: Vector2, who: int) -> void:
	_talk_news.append({"moment": moment, "at": at, "who": who, "clock": _clock})


func _talk_fresh(news: Dictionary) -> bool:
	return _clock - float(news.clock) <= mission_delta(TALK_NEWS)


# ---------------------------------------------------------------- tags and phases

## The night's done once the ledger has a verdict.
func _decided() -> bool:
	return ledger.won() or ledger.lost()


func current() -> Quarry:
	for q in quarries:
		if on_round(q):
			return q
	return null


func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if _decided():
		return out
	var live := collectors()
	for q in live:
		out.append(_collector_tag(q))
	for id in ledger.sources():
		var s: Variant = _house_of[id]
		if ledger.units(id) > 0 and is_instance_valid(s):
			out.append(MapTag.place((s as Structure).center(), MARK_PLACE, "DEBTOR - %d" % ledger.units(id), (s as Structure).height, false))
	out.append(MapTag.place(safe_at, MARK_WATCHED, TREASURY_LABEL, 0.0, false))
	for q in live:
		if q.target.inside:
			continue
		for p in witnesses(q):
			out.append(MapTag.person(p, MARK_WATCHED))
	return out


func _collector_tag(q: Quarry) -> MapTag:
	var words := "%s - SATCHEL %d - " % [q.label, satchel(q)]
	if knocking(q):
		words += "KNOCKS " + UiTheme.clock(knock_left(q))
	elif q.leg >= q.stops.size():
		words += "TREASURY " + UiTheme.clock(minf(next_eta(q), 5999.0))
	else:
		words += "NEXT DOOR " + UiTheme.clock(minf(next_eta(q), 5999.0))
	return MapTag.person(q.target, MARK_TARGET, words, true)


func hint_phase() -> String:
	if _decided():
		return ""
	var live := collectors()
	if live.is_empty():
		return ""
	var carrying := false
	var bound := false
	for q in live:
		if knocking(q):
			return "knocking"
		bound = bound or q.leg >= q.stops.size()
		carrying = carrying or satchel(q) > 0
	if bound:
		return "treasury"
	return "carrying" if carrying else "round"


func hint_phases() -> PackedStringArray:
	return PackedStringArray(["", "round", "knocking", "carrying", "treasury"])


## The soonest knock left (mission seconds) in "knocking"; 0 otherwise.
func hint_seconds() -> float:
	if hint_phase() != "knocking":
		return 0.0
	var best := INF
	for q in quarries:
		if knocking(q):
			best = minf(best, knock_left(q))
	return best if best < INF else 0.0


func safe_threats() -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	return none  # the objective decides the night, not a collector's arrival


# ---------------------------------------------------------------- why-not banners

## What a cast of `key` at `at` does to the board night, honestly (Mission clarity): "" when it counts, a banner when it reaches a collector or a house and will not.
## Only reads.
func why_not(key: String, at: Vector2) -> String:
	if _decided():
		return ""
	var verbs := MissionVerbs.verbs_of(key)
	var reached: Array[Quarry] = []
	for q in collectors():
		if not q.target.inside and _cast_reaches(key, at, q.target.ground_pos):
			reached.append(q)
	var open_house := false
	var paid_house := false
	for id in ledger.sources():
		var s: Variant = _house_of[id]
		if not is_instance_valid(s) or not _cast_hits_house(key, at, id, verbs):
			continue
		if ledger.units(id) > 0:
			open_house = true
		else:
			paid_house = true
	var house_verb := "burn" in verbs or "rot" in verbs or "strike" in verbs or "seal" in verbs
	if open_house and house_verb:
		return ""
	var killed: Array[Quarry] = []
	var stops := false
	var empty := false
	for q in reached:
		if "kill" in verbs and _may_kill(key, at, q.target.ground_pos):
			killed.append(q)
			continue
		if "banish" in verbs or "rot" in verbs:
			return ""  # outside the walls, or sent home sick: he is removed
		match _effect_on(q, verbs, at):
			"counts":
				return ""
			"stops":
				stops = true
			"empty":
				empty = true
	if "burn" in verbs and not reached.is_empty():
		var bodies: Array = []
		for q in reached:
			bodies.append(q.target)
		var burn := burn_why(key, at, bodies, func() -> bool: return not killed.is_empty())
		if burn != "":
			return burn
	if not killed.is_empty():
		for q in killed:
			if satchel(q) > 0:
				return ""  # his satchel is lost with him: it counts
		for q in collectors():
			if not killed.has(q):
				return WHY_PASS
		return ""
	if stops:
		return WHY_STOPS
	if empty:
		return WHY_EMPTY
	if reached.is_empty() and paid_house and house_verb and not open_house:
		return WHY_PAID
	return ""


## Whether a cast of `key` at `at` reaches house `id`: its walls for a fire, a bolt or a rot, its door for a seal.
func _cast_hits_house(key: String, at: Vector2, id: Variant, verbs: PackedStringArray) -> bool:
	var s := _house_of[id] as Structure
	if "seal" in verbs:
		return _cast_reaches(key, at, _door_of[id])
	return _cast_reaches(key, at, s.center()) or s.distance_to(at) <= Crowd._cast_radius(key) + WHY_MARGIN


## What a cast that does not kill does to collector `q`: "counts", "stops" (he is held a while and keeps what he carries), "empty" (nothing to take) or "".
func _effect_on(q: Quarry, verbs: PackedStringArray, at: Vector2) -> String:
	if "confuse" in verbs:
		return "counts" if knocking(q) else ("stops" if satchel(q) > 0 else "")
	if "scare" in verbs:
		return "counts" if satchel(q) > 0 else "empty"
	if "lead" in verbs:
		var led := _whispered_at(at)
		if led != null and led == q.target and led.goal() != Vector2.INF and Walls.outside(led.goal()):
			return "counts"
		return "stops" if satchel(q) > 0 else ""
	if "hold" in verbs or "lure" in verbs:
		return "stops" if satchel(q) > 0 else ""
	return ""


## The results' report: the base's keys (the target word says how the ledger stands), and the ledger's own.
func report() -> Dictionary:
	var out := super()
	out["target"] = "secured" if ledger.lost() else ("stopped" if ledger.won() else "open")
	out["secured"] = ledger.secured
	out["attainable"] = ledger.attainable()
	out["lost_houses"] = lost_houses
	out["dropped"] = dropped
	out["removed"] = _removed.size()
	return out


## The tour: the three starts and the Treasury.
func tour() -> Array:
	var out := []
	for i in _start_pts.size():
		out.append([_start_pts[i], "A collector sets out from here at the start and walks his round of three debtors." if i == 0
			else "Another collector walks his own round from here."])
	if safe_at != Vector2.INF:
		out.append([safe_at, "The Treasury. A collector whose round is done secures his satchel here."])
	return out


## Where an info card's picture looks (Mission Info Panel): "collector:<i>" (collector i, gold, while he walks his round), "debtor" (the first house
## still holding coin, orange), "treasury" (red). Only what the tags mark; {} when the night is decided or the thing is gone.
func info_spot(key: String) -> Dictionary:
	if _decided():
		return {}
	if key.begins_with("collector:"):
		var i := int(key.get_slice(":", 1))
		if i < 0 or i >= quarries.size() or not on_round(quarries[i]):
			return {}
		var p: Person = quarries[i].target
		return {"at": p.ground_pos, "people": [p], "color": MARK_TARGET}
	if key == "debtor":
		for s in houses():
			return {"at": s.center(), "people": [], "color": MARK_PLACE}
		return {}
	if key == "treasury" and safe_at != Vector2.INF:
		return {"at": safe_at, "people": [], "color": MARK_WATCHED}
	return super(key)
