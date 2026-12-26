class_name PrayersBoardDirector
extends FirstPrayersDirector
## First Prayers on the Tier 1 board (Tier 1 rework, design first-prayers.md Revision 1; plan P-R1..P-R4): the poor are answered, not waited for.
## Four or five of the poor have a need and nobody walks to the well on his own. Two or three doubters want a sign (any wonder within SIGN_R that does not touch them); two afraid
## are kept by a zealous brother (anything that stops the brother's watch frees them, and at SHEPHERD_AT the brother takes them to the Temple). Two guards stand
## at the well's door from 0:00 and see the door only while they are on watch: a wonder near a guard turns him away for LOOK seconds, a fire near the door keeps him
## turned while it burns, a gawker at a body or a light is not watching, and one confused at his post forgets the watch for the night. A ready poor man waits at the
## ring's edge while the door is watched, goes down when it is not, prays PRAY seconds, waits below until it is unseen again and comes up a Believer: nobody is
## ever seen going in or coming up. Only a lead or lure INTO a watched door is reported. It replaces the single-star night's flow wholesale (no walkers, windows,
## brambles or D34): MissionBook.first_prayers() keeps FirstPrayersDirector. Every number is a first guess (g), tuned in this order: LOOK, PRAY, SHEPHERD_AT, SIGN_R/LOOK_R.

## One wonder's landing answered these doubters at once (Wish Rework P3, Divine Proof): `people` are the doubters it signed, `at` where it fell. Emitted where
## _wonder() marks a doubter answered; it moves nobody and a night with no listener plays exactly as before.
signal signed(people: Array, at: Vector2)

## What each of the four candidates is doing (state_of()).
enum Need { NEED, READY, WAITING, PRAYING, BELOW, BELIEVER, LOST }

## Night-to-night variety (T1-R14, rulings P-V1..P-V4), drawn once at _begin from NightVariety.of(crowd, "first_prayers"), in this order, each by pick() so a test can walk
## every choice with NightVariety.fixed(). Every choice is fair: each keeps the three routes open from 0:00 and each god's proven route (tests/test_first_prayers_rework.gd, _variety; the gate's seeds 1-3).
## 1. Where the guards stand: both posts GUARD_GAP apart and centred on the door (so one Skylift beam at the door's middle takes both), along `dir` (Aldermere only).
const POST_LAYOUTS := [
	{"name": "either side of the door", "dir": Vector2(1.0, 0.0)},
	{"name": "before and behind the door", "dir": Vector2(0.0, 1.0)},
	{"name": "slanted across the door", "dir": Vector2(-0.5, 0.8660254)},
]
## 2. Where the poor wait (Aldermere only: a town whose overrides name their own poor_spot keeps it, and its own name): the afraid pairs are found nearest `spot`.
const QUARTERS := [
	{"name": "south-west quarter", "spot": Vector2(-11.0, 12.0)},
	{"name": "south-east quarter", "spot": Vector2(10.0, 13.5)},
	{"name": "north-west quarter", "spot": Vector2(-9.0, -8.0)},
]
## 3. How many doubters want a sign (the afraid are two; three must pray whichever is drawn).
const DOUBTER_CHOICES := [2, 3]

## The well guards: two Faithful posted GUARD_GAP apart at the door, and how far from his post a guard may stand and still keep the watch (g).
const GUARDS := 2
const GUARD_GAP := 2.8
const POST_R := 2.5
## The quiet ring at the well's door (the QuietRings default), and the small ring round each pair of the afraid and his brother (g).
const RING_R := 3.0
const PAIR_RING_R := 2.2
## The doubters stand this far from the door (outside every 3.0 ring), and the brother this far from his afraid (g).
const DOUBTER_NEAR := Vector2(3.5, 5.0)
const PAIR_GAP := 3.0
## How far a wonder is seen by a doubter (SIGN_R), and how far a guard turns to look at it (LOOK_R); how long he looks (LOOK) (g).
const SIGN_R := 6.0
const LOOK_R := 6.0
const LOOK := 10.0
## How long a poor man prays below (g).
const PRAY := 20.0
## A ready poor man waits this far from the door while a guard watches it: the ring's 3.0 and its margin, and he waits too where the way stops short of it (g).
const WAIT_R := 3.6
const STALL_SECONDS := 2.0
## A brother keeps his watch on his afraid within this (g).
const BROTHER_R := 6.0
## The seconds into the night each brother sets off with his afraid for the Temple (g), and how near its door the afraid is taken in.
const SHEPHERD_AT := [60.0, 90.0]
const TEMPLE_REACH := 1.5
## How often the led afraid is aimed at his brother again.
const FOLLOW_EVERY := 0.5
## A wonder lands some seconds after its cast (g): a bolt falls, a load drops, a wall rises.
const WONDERS := {"smite": 0.35, "ember": 0.0, "blight": 0.0, "windfall": 0.8, "breath": 0.0, "noleave": 0.6, "raise": 0.0}
## Nobody walks into the air Breathing Is Prohibited has taken, nor comes up into it (P-T6-D): an air laid within this of the door (past its own radius) holds the poor where they stand until it lifts.
const AIR_KEEP := 1.5
## The word a death is filed under (it is a wonder at the body).
const DEATH := "death"
const SIGN_BANNER := "A SIGN - THE POOR HAVE SEEN IT"
const TAKEN_BANNER := "ONE OF THE POOR IS TAKEN TO THE TEMPLE"
const FEW_REASON := "TOO FEW OF THE POOR REMAIN"

## --- Tier 2 (Mission Cards §6.5, "establish a secret shrine"): the knobs below are Tier 1's own values by default; ScaleBook's Tier 2 row sets them
## (MissionDef.tune, before _begin). With `shrine_raised_at_start` false there is no shrine at 0:00: a shrine-keeper (DO NOT KILL) walks from the old well to
## the first of three drawn hidden spots and raises it there (RAISE seconds at the spot); the poor go down only at a raised shrine. Instead of the two
## guards posted at the door, `shrine_patrol` Faithful walk a beat through the old well and the three spots. A patrol guard who keeps the watch and sees the
## shrine in use (someone praying or waiting below) for TEAR seconds tears it down: those inside run out unconverted (still answered), and the keeper raises
## it once more (`rebuilds`) at the next spot. The keeper's death while a shrine is still to be raised, or a tear-down with no rebuild left, loses the night,
## plainly warned: the keeper's tag, a banner as a patrol nears a shrine in use (PATROL_WARN seconds out), and the loss warning on the last one.
## Where the hidden shrines may stand (Aldermere ground, vetted by tests/test_first_prayers_rework.gd _t2_spots: walkable, a free ring round the door, burnable
## houses within FIRE_PULL for a fire's cover, each a keeper's walk of at most KEEPER_WALK seconds from the old well, away from the drawn quarters' afraid).
const HIDDEN_SPOTS := [Vector2(4.0, 8.0), Vector2(-14.0, 4.0), Vector2(10.2, -8.8), Vector2(0.5, 13.0)]
## The drawn sets (indices into HIDDEN_SPOTS, in the order the keeper raises them; spots 0 and 3 lie too near each other to share a set), the night's
## fourth draw at Tier 2 (Tier 1 draws three, as before).
const SPOT_SETS := [[0, 1, 2], [1, 2, 3], [2, 3, 1], [3, 1, 2]]
## The keeper's walk is at most this (spec §6.5), and the raising takes RAISE seconds within RAISE_REACH of the spot's door (at most 20).
const KEEPER_WALK := 30.0
const RAISE := 15.0
const RAISE_REACH := 1.0
## Where the keeper stands at the old well between raisings (from its door).
const KEEPER_HOME := Vector2(0.0, 1.4)
## A patrol guard stops PATROL_DWELL seconds at each point of his beat; a watching one within NEAR_R of the shrine's door keeps the poor from going down;
## one who sees the shrine in use for TEAR seconds tears it down; the banner (and the loss warning) runs PATROL_WARN seconds before he sees it.
const PATROL_DWELL := 4.0
const NEAR_R := 6.0
const TEAR := 3.0
const PATROL_WARN := 10.0
const ARRIVE := 0.6
const KEEPER_REASON := "THE SHRINE-KEEPER IS DEAD"
const TORN_REASON := "THE SHRINE IS TORN DOWN FOR GOOD"
const KEEPER_TAG := "KEEPER - DO NOT KILL"
const KEEPER_BANNER := "THE KEEPER GOES TO RAISE THE SHRINE - DO NOT KILL HIM"
const RAISED_BANNER := "THE SHRINE IS RAISED"
const TORN_BANNER := "THE PATROL TEARS DOWN THE SHRINE"
const AGAIN_BANNER := "THE KEEPER GOES TO RAISE IT AGAIN"
const NEAR_BANNER := "A PATROL NEARS THE SHRINE - TURN HIM AWAY"
const LAST_BANNER := "A PATROL NEARS THE LAST SHRINE - IF HE SEES IT, ALL IS LOST"
const SEES_BANNER := "THE PATROL SEES THE SHRINE - TURN HIM AWAY NOW"
const WHY_KEEPER := "THE KEEPER IS IN IT"
## Review fix 1: a shrine destroyed by fire counts as a tear-down (the rebuild, or the loss); a burn aimed at it is warned. patrol_eta() looks a guard's way
## up at most every ETA_EVERY seconds (4 Hz).
const BURNED_BANNER := "THE SHRINE BURNS DOWN"
const WHY_SHRINE_BURNS := "THE SHRINE WOULD BURN"
const ETA_EVERY := 0.25

## Mission Talk: the moments and roles talk_cast() answers with (PrayersScenes). Not TALK_MOMENTS: MirasHouseDirector has those names.
const PRAYERS_TALK_MOMENTS: Array[StringName] = [&"need", &"kept", &"led", &"taken", &"guard", &"look", &"dreamt", &"patrol", &"raising",
	&"raised", &"torn", &"answered", &"waits", &"below", &"first", &"second", &"report"]
const PRAYERS_TALK_ROLES: Array[StringName] = [&"doubter", &"afraid", &"brother", &"guard", &"looker", &"dreamer", &"patrol", &"keeper",
	&"comer", &"below", &"believer", &"runner", &"witness"]

## The night's variety stream (P-V1). Null until _begin draws from NightVariety.of(); a test sets it before setup() to force a layout.
var variety: NightVariety
## What was drawn: the posts' layout name and its axis, and how many doubters.
var post_layout := ""
var post_dir := Vector2.RIGHT
var doubter_count := 2
## The poor's spot and name as the town set them, before the first draw.
var _town_poor_spot := Vector2.INF
var _town_poor_name := ""

## The two guards, where each stands, and the first-step ring set-up flag.
var guards: Array[Person] = []
var guard_posts: Array[Vector2] = []
## The two doubters (want a sign), the two afraid and each one's brother.
var doubters: Array[Person] = []
var afraid: Array[Person] = []
var brothers: Array[Person] = []
## Person -> true: answered (set out for the well); at the ring's edge waiting for the door to be unseen; praying below done and waiting for the door; taken in by the shepherding.
var _ready_set := {}
var _waiting := {}
var _below := {}
var _lost := {}
## Person -> {at, since}: where a walker last moved from and the night second he came to rest there.
var _still := {}
## Guard -> the night second (_t) his look ends; guards who forgot the watch for the night (dreamt).
var _look_until := {}
var _dreamt := {}
## The afraid index being led to the Temple now (afraid i -> true), and the clock of his last aim at his brother.
var _shepherded := {}
var _follow_in := 0.0
## Wonders cast and not yet landed: {key, at, due}.
var _pending: Array[Dictionary] = []
## Breathing Is Prohibited casts whose air still holds near the door: {at, until} (the night second it lifts).
var _airs: Array[Dictionary] = []
## A delivered report (Unseen is lost: unseen_lost()).
var _delivered := false
var _set_up := false
var _door_ring := QuietRings.new()
var _pair_rings := QuietRings.new()

## The Tier 2 knobs (Mission Cards §6.5; Tier 1's values by default). `shrine_spots` [] draws one of SPOT_SETS; a tuned list of points is used as given.
var shrine_raised_at_start := true
var shrine_spots: Array = []
var shrine_patrol := 0
var rebuilds := 0
## A test or a tool (behaviour_check --layout=<i>) plays SPOT_SETS[forced_layout] at Tier 2 (-1: the night's draw); Tier 1 never reads it.
static var forced_layout := -1
## The shrine-keeper, the spots (each spot's ground and the door the poor go down at), the one being raised or standing, the seconds of raising left,
## the rebuilds left and the tear-downs so far; the old well's door (where the keeper sets out from and waits) and the night's Tier 2 loss.
var keeper: Person
var spot_centres: Array[Vector2] = []
var spot_doors: Array[Vector2] = []
var spot_i := 0
var raise_left := RAISE
var rebuilds_left := 0
var torn := 0
var market_door := Vector2.INF
var _t2_lost := ""
## The patrol's beat (the old well's door, then each spot's), each guard's leg (index of the point he walks to) and his seconds stopped there, the seconds
## each has seen the shrine in use, and the guards already warned of on this approach.
var beat: Array[Vector2] = []
var _leg := {}
var _dwell := {}
var _seeing := {}
var _warned := {}
var _evacuating := false
var _delta := 0.0
## patrol_eta()'s cache: guard -> [night second, eta, the door it was for].
var _eta_cache := {}


## The shrine's prayer on the board is PRAY seconds (FirstPrayersDirector's _init() seeded read_seconds from its own PRAY_SECONDS).
func _init() -> void:
	super()  # (Mission Cards §6.5) FirstPrayersDirector's own seeds `need` (tuned or default) as well
	read_seconds = PRAY


func _begin() -> void:
	_draw_variety()
	super()
	one_at_a_time = false  # FirstPrayers' shrine took one at a time: the board's takes them together
	rules.cast_made.connect(_on_cast)
	if tier2():
		rebuilds_left = rebuilds
		rules.banner.emit(KEEPER_BANNER)


func teardown() -> void:
	if is_instance_valid(rules) and rules.cast_made.is_connected(_on_cast):
		rules.cast_made.disconnect(_on_cast)
	_door_ring.teardown()
	_pair_rings.teardown()
	if is_instance_valid(crowd):
		crowd.wish_keepout = [] as Array[Vector3]
	super()


## Draws the night's three varied things, once, in the fixed order (never during the night): the guards' posts, the poor's quarter, the number of doubters.
func _draw_variety() -> void:
	if _town_poor_name == "":  # the town's own poor, noted once before any draw overwrites them
		_town_poor_spot = poor_spot
		_town_poor_name = poor_quarter
	if variety == null:
		variety = NightVariety.of(crowd, "first_prayers")
	var layout: Dictionary = variety.pick(POST_LAYOUTS)
	var quarter: Dictionary = variety.pick(QUARTERS)
	var own_town := _town_poor_spot != POOR_SPOT or _town_poor_name != POOR_QUARTER  # a town that set its own poor keeps its streets: the plain posts, its own quarter
	if own_town:
		layout = POST_LAYOUTS[0]
		poor_spot = _town_poor_spot
		poor_quarter = _town_poor_name
	else:
		poor_spot = quarter.spot as Vector2
		poor_quarter = String(quarter.name)
	post_layout = String(layout.name)
	post_dir = layout.dir as Vector2
	doubter_count = int(variety.pick(DOUBTER_CHOICES))
	if tier2():
		_draw_spots()


## Tier 2 (Mission Cards §6.5): the fourth draw, after Tier 1's three (so a Tier 1 night's stream never moves), picks the night's hidden spots, unless
## `shrine_spots` was tuned to a list of its own; forced_layout overrides the pick (the draw is still made).
func _draw_spots() -> void:
	var set_i := SPOT_SETS.find(variety.pick(SPOT_SETS))
	if forced_layout >= 0 and forced_layout < SPOT_SETS.size():
		set_i = forced_layout
	if shrine_spots.is_empty():
		for k: int in SPOT_SETS[set_i]:
			shrine_spots.append(HIDDEN_SPOTS[k])
	spot_centres.clear()
	spot_doors.clear()
	for at: Vector2 in shrine_spots:
		var c := _walkable(at)
		spot_centres.append(c)
		spot_doors.append(_walkable(c + Vector2(0.0, BrokenLanternsDirector.SHRINE_SIZE.y * 0.5 + 0.5)))


## Tier 2: the night began with no shrine (shrine_raised_at_start off).
func tier2() -> bool:
	return not shrine_raised_at_start


## No shrine at 0:00 at Tier 2 (the keeper raises it); Tier 1's old well otherwise.
func _find_house() -> Structure:
	return super() if shrine_raised_at_start else null


## The night's opening banner: nobody walks in; the poor wait to be answered.
func _opening_banner() -> String:
	return "THE POOR WAIT FOR A SIGN"


## Wishes keep off the well's doorstep (readable before setup: the shrine's own spot); at Tier 2 off every hidden spot too.
func wish_keepout() -> Array[Vector3]:
	if tier2():
		var spots: Array = [shrine_at]
		spots.append_array(HIDDEN_SPOTS)
		return QuietRings.keepout_of(spots, RING_R)
	return QuietRings.keepout_of([shrine_at], RING_R)


# --- the people ---

## Two guards at the door, the drawn number of doubters in the market, two afraid in the drawn quarter each with his brother, all chosen nearest-first with no RNG.
## Tier 2 (Mission Cards §6.5): the people are chosen round the old well's door as at Tier 1 (the doubters in the market), the patrol in the guards' place
## walking its beat, and the keeper the next lay man nearest the well; then the door is the first hidden spot's (the poor go there).
func _choose_people() -> void:
	if tier2():
		market_door = _walkable(_walkable(shrine_at) + Vector2(0.0, BrokenLanternsDirector.SHRINE_SIZE.y * 0.5 + 0.5))
		door = market_door
		beat.assign([market_door] + spot_doors)
	var lay: Array[Person] = []
	var clergy: Array[Person] = []
	_sort_citizens(clergy, lay)
	var all: Array[Person] = []
	all.append_array(clergy)
	all.append_array(lay)
	_by_distance(all, door)
	var taken: Array = []
	if tier2():
		_choose_patrol(all, taken)
	else:
		var posts: Array[Vector2] = []
		for k in GUARDS:
			posts.append(_walkable(door + post_dir * ((float(k) - 0.5) * GUARD_GAP)))
		for k in mini(GUARDS, all.size()):
			var g := all[k]
			taken.append(g)
			guards.append(g)
			guard_posts.append(posts[k])
			_make_faithful(g)
			_set_down(g, posts[k])
			g.go_duty(posts[k])
			g.answers_lure = true  # a Death Mark's body or a light draws him off his post, and he goes back when it ends
	var spots: Array[Vector2] = []
	for p in all:
		if doubters.size() >= doubter_count:
			break
		if taken.has(p) or clergy.has(p):
			continue
		var at := _market_spot(p.ground_pos, spots)
		if at == Vector2.INF:
			continue
		taken.append(p)
		spots.append(at)
		doubters.append(p)
		_set_down(p, at)
	var south: Array[Person] = []
	for p in lay:
		if not taken.has(p):
			south.append(p)
	_by_distance(south, poor_spot)
	for p in south:
		if afraid.size() >= 2:
			break
		if afraid.size() == 1 and p.ground_pos.distance_to(afraid[0].ground_pos) < 7.0:
			continue
		afraid.append(p)
		taken.append(p)
	for a in afraid:
		var mate: Person = null
		for p in south:
			if not taken.has(p) and (mate == null or p.ground_pos.distance_to(a.ground_pos) < mate.ground_pos.distance_to(a.ground_pos)):
				mate = p
		if mate == null:
			continue
		taken.append(mate)
		brothers.append(mate)
		_make_faithful(mate)
		_set_down(a, a.ground_pos)
		_set_down(mate, _brother_spot(a.ground_pos))
	for p in doubters:
		p.profile.faith = CitizenProfile.Faith.GRIEVING
		grieving.append(p)
	for p in afraid:
		p.profile.faith = CitizenProfile.Faith.GRIEVING
		grieving.append(p)
	venn = null
	if tier2():
		_choose_keeper(lay, taken)
		door = spot_doors[0]


## Tier 2: the `shrine_patrol` nearest the old well walk the beat, spread round it (guard k starts at point k * size / n and walks to the next).
func _choose_patrol(all: Array[Person], taken: Array) -> void:
	for k in mini(shrine_patrol, all.size()):
		var g := all[k]
		var from := (k * beat.size()) / maxi(shrine_patrol, 1)
		taken.append(g)
		guards.append(g)
		_make_faithful(g)
		_set_down(g, beat[from])
		_leg[g] = (from + 1) % beat.size()
		_dwell[g] = 0.0
		g.go_duty(beat[_leg[g]])
		g.answers_lure = true  # a body or a light draws him off his beat, and he takes it up again when it ends


## Tier 2: the shrine-keeper, the lay man not yet taken nearest the old well, set down by it and sent to the first spot.
func _choose_keeper(lay: Array[Person], taken: Array) -> void:
	var free: Array[Person] = []
	for p in lay:
		if not taken.has(p):
			free.append(p)
	_by_distance(free, market_door)
	if free.is_empty():
		return
	keeper = free[0]
	taken.append(keeper)
	_set_down(keeper, keeper_home())
	keeper.go_duty(spot_doors[0])


## Where the keeper waits between raisings: by the old well.
func keeper_home() -> Vector2:
	return _walkable(market_door + KEEPER_HOME)


## `list` sorted nearest `at` first, then by instance (no RNG).
func _by_distance(list: Array[Person], at: Vector2) -> void:
	list.sort_custom(func(a: Person, b: Person) -> bool:
		var da := a.ground_pos.distance_to(at)
		var db := b.ground_pos.distance_to(at)
		return a.get_instance_id() < b.get_instance_id() if is_equal_approx(da, db) else da < db)


## A doubter's place: walkable ground DOUBTER_NEAR from the door, outside every guard's 3.0 and each doubter's own, the nearest to `from`; INF for none.
func _market_spot(from: Vector2, taken: Array[Vector2]) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	for r: float in [4.2, 4.6, 4.0, 4.9]:
		for a in 24:
			var v := door + Vector2.RIGHT.rotated(TAU * float(a) / 24.0) * r
			if crowd._grid != null and not crowd._grid.walkable(v):
				continue
			var gap := v.distance_to(door)
			if gap < DOUBTER_NEAR.x or gap > DOUBTER_NEAR.y:
				continue
			var clear := true
			for post in guard_posts:
				clear = clear and v.distance_to(post) >= RING_R
			for t in taken:
				clear = clear and v.distance_to(t) >= 2.0
			if clear and v.distance_to(from) < best_d:
				best = v
				best_d = v.distance_to(from)
	return best


## Where a brother stands: PAIR_GAP from his afraid on the side nearest the well's door, on walkable ground.
func _brother_spot(at: Vector2) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	for r: float in [PAIR_GAP, PAIR_GAP - 0.3, PAIR_GAP + 0.3]:
		for a in 16:
			var v := at + Vector2.RIGHT.rotated(TAU * float(a) / 16.0) * r
			if crowd._grid != null and not crowd._grid.walkable(v):
				continue
			if v.distance_to(door) < best_d:
				best = v
				best_d = v.distance_to(door)
		if best != Vector2.INF:
			return best
	return _walkable(at + Vector2(PAIR_GAP, 0.0))


## The two timed events (mission seconds): each brother sets off with his afraid.
func _add_events() -> void:
	for i in SHEPHERD_AT.size():
		timeline.add(float(SHEPHERD_AT[i]), "shepherd_%d" % i, "A brother takes his own to the Temple", func() -> void: _shepherd(i),
			func() -> bool: return i < afraid.size() and state_of(afraid[i]) == Need.NEED and i < brothers.size() and _brother_watching(i))


## The rings, set up on the first step (the town is its own by then): one at the door, one round each pair.
func _open_rings() -> void:
	var mine := func(p: Person) -> bool: return guards.has(p) or doubters.has(p) or afraid.has(p) or brothers.has(p) or (p != null and p == keeper)
	_door_ring.held_by = func() -> Array[int]:
		var out: Array[int] = []
		if not burning and not roof_fallen and _t2_lost == "":
			out.append(spot_i if tier2() else 0)  # (Tier 2: the spot being raised or standing; a torn one is let go)
		return out
	_door_ring.is_mine = mine
	var ring_spots: Array[Vector2] = [door]
	if tier2():
		ring_spots = spot_doors.duplicate()
	_door_ring.setup(self, ring_spots, RING_R)
	var centres: Array[Vector2] = []
	for i in mini(afraid.size(), brothers.size()):
		centres.append(_walkable((afraid[i].ground_pos + brothers[i].ground_pos) * 0.5))
	_pair_rings.held_by = func() -> Array[int]:
		var out: Array[int] = []
		for i in centres.size():
			if state_of(afraid[i]) == Need.NEED and _alive(brothers[i]):
				out.append(i)
		return out
	_pair_rings.is_mine = mine
	_pair_rings.setup(self, centres, PAIR_RING_R)


## `p` is a man the rings hold, or one of the night's own: no town duty takes him.
func busy(p: Person) -> bool:
	return super(p) or guards.has(p) or brothers.has(p) or (p != null and p == keeper) or _door_ring.busy(p) or _pair_rings.busy(p)


# --- reading the night ---

## What `p`, one of the four, is doing now.
func state_of(p: Variant) -> int:
	if not _alive(p) or _lost.has(p):
		return Need.LOST
	if believers.has(p):
		return Need.BELIEVER
	if _below.has(p):
		return Need.BELOW
	if _reading.has(p):
		return Need.PRAYING
	if _waiting.has(p):
		return Need.WAITING
	if _ready_set.has(p):
		return Need.READY
	return Need.NEED


## The four candidates, doubters first.
func candidates() -> Array[Person]:
	var out: Array[Person] = []
	out.append_array(doubters)
	out.append_array(afraid)
	return out


## Where guard `g` stands his post.
func post_of(g: Person) -> Vector2:
	var i := guards.find(g)
	return guard_posts[i] if i >= 0 else Vector2.INF


## Seconds guard `g` still looks away at a wonder (0 when not).
func look_left(g: Variant) -> float:
	return maxf(float(_look_until.get(g, 0.0)) - _t, 0.0)


## Whether guard `g` is turned off the watch by something near: a wonder he looks at, a fire by the door, or a body or light that has drawn him (OBSERVE).
func guard_distracted(g: Variant) -> bool:
	return look_left(g) > 0.0 or _burning_near_door() != null or (_alive(g) and (g as Person).mind == Person.Mind.OBSERVE)


## Whether guard `g` keeps the watch now: alive, on duty at his post, not held by the god (confused, whispered, lured, held), not frightened, not sick or sent home, not
## blind, not one who forgot it for the night (dreamt), not off the map, and not distracted. Only reads.
func guard_watching(g: Variant) -> bool:
	if not _alive(g) or _dreamt.has(g) or is_leaving(g):
		return false
	var p := g as Person
	if p.inside or p.mind != Person.Mind.DUTY or p.held_by_god() or p.shaken() or p.veil_blind() or p.home_sick or p.sick_left > 0.0 or p.ill_left() > 0.0:
		return false
	if not tier2() and p.ground_pos.distance_to(post_of(p)) > POST_R:  # (a Tier 2 patrol keeps the watch anywhere on his beat)
		return false
	if tier2() and Walls.outside(p.ground_pos):
		return false  # (review fix 1) set down past the walls he keeps no watch, even where no way off the map takes him away
	return not guard_distracted(g)


## Some guard sees the door.
func door_seen() -> bool:
	return faithful_seeing(door, SIGHT) != null


## Only the guards see the door, and only while they keep the watch (P-T1-8): a brother never counts for it.
func _sees(f: Variant, at: Vector2, reach: float, exclude: Variant) -> bool:
	if not _alive(f) or not guards.has(f) or not guard_watching(f):
		return false
	return super(f, at, reach, exclude)


## Whether the brother of afraid `i` still keeps him in his eye: alive, out of doors and inside the walls, near (BROTHER_R), not frightened, not sick, not held by the god, not blind.
func _brother_watching(i: int) -> bool:
	if i >= brothers.size() or not _alive(brothers[i]):
		return false
	var b := brothers[i]
	if b.inside or is_leaving(b) or Walls.outside(b.ground_pos) or b.ground_pos.distance_to(afraid[i].ground_pos) > BROTHER_R:
		return false
	if b.mind in [Person.Mind.PANIC, Person.Mind.FLEE] or b.shaken() or b.home_sick or b.sick_left > 0.0 or b.ill_left() > 0.0:
		return false
	return not b.held_by_god() and not b.veil_blind()


## The seconds to the brother's set-off with afraid `i` (mission seconds); 0 once it has come or been dropped.
func shepherd_left(i: int) -> float:
	return timeline.seconds_to("shepherd_%d" % i)


## Afraid `i` is being led to the Temple now.
func is_shepherded(i: int) -> bool:
	return _shepherded.has(i)


## The night is lost when fewer than NEED of the four can still pray (the Believers count).
func lost_reason() -> String:
	if grieving.is_empty():
		return ""
	var live := 0
	for p in candidates():
		live += 0 if state_of(p) == Need.LOST else 1
	if live < need:
		return FEW_REASON
	return _t2_lost


## A delivered report loses the shared Unseen mark.
func unseen_lost() -> bool:
	return _delivered


## Whether the brother of afraid `i` still keeps him in his eye (read-only, for the scripted player).
func brother_watching(i: int) -> bool:
	return _brother_watching(i)


## The people this night's setup appointed (Wish Rework C14): the guards, the doubters, the afraid and their brothers. No wish takes one as its wisher.
func appointed() -> Array[Person]:
	var out: Array[Person] = []
	for group: Array[Person] in [guards, doubters, afraid, brothers]:
		for p in group:
			if not out.has(p):
				out.append(p)
	if keeper != null and not out.has(keeper):
		out.append(keeper)
	return out


## `p`, one of the four, has come up a Believer (Wish Rework P1/P4/P5). Read-only.
func believed(p: Variant) -> bool:
	return p != null and believers.has(p)


## A report run has begun (Wish Rework P2, the Hidden Faith): a guard saw a poor man go down. Read-only.
func report_started() -> bool:
	return reports_started > 0


## The old well shrine (Wish Rework P2). Read-only.
func shrine() -> Structure:
	return house


## Whether guard `g` forgot the watch for the night (confused at his post). Read-only.
func dreamt(g: Variant) -> bool:
	return _dreamt.has(g)


## Whether a cast of `key` at `at` reaches the ground `pos` (the sign's own test). Read-only.
func reaches(key: String, at: Vector2, pos: Vector2) -> bool:
	return _cast_reaches(key, at, pos)


## Whether the air of a Breathing Is Prohibited lies over the door now (or will within moments): a cast within its radius + AIR_KEEP of the door, from the cast until the air lifts. Read-only.
func airless_door() -> bool:
	_airs = _airs.filter(func(a: Dictionary) -> bool: return _t < float(a.until))
	for a in _airs:
		if _t < float(a.until) and (a.at as Vector2).distance_to(door) <= BreathFx.RADIUS + AIR_KEEP:
			return true
	return false


## The walkable ground nearest `at`. Read-only.
func walkable(at: Vector2) -> Vector2:
	return _walkable(at)


## The buildings standing near `at` (within `r`), for a policy's aim (Mission Cards §6.5: the Tier 2 policies read no private member). Read-only.
func buildings_near(at: Vector2, r: float) -> Array[Structure]:
	var out: Array[Structure] = []
	if crowd != null and crowd._env != null:
		out.assign(crowd._env.near(at, r))
	return out


# --- the step ---

func step(delta: float) -> void:
	_t += delta
	_delta = delta
	if not _set_up:
		_set_up = true
		_open_rings()
	timeline.step(delta)
	gaze.judge_deaths(crowd)
	_wonders_step()
	_guards_step()
	_keeper_step(delta)
	_afraid_step(delta)
	_candidates_step()
	_doors()
	_read(delta)
	_patrol_step(delta)
	if tier2() and _t2_lost == "" and house != null and house.destroyed:
		_tear_down(true)  # (review fix 1) burned or broken: a tear-down, before Mira's _flush() could close the night for good
	_step_reports(delta)
	_step_events(delta)
	_step_leaving()
	if rules.lantern == null and crowd.bell != null and crowd.bell.state == BellNetwork.State.RUNG:
		gaze.fill()
	if rules.time_left <= 0.0 and not roof_fallen:
		_roof()
	_door_ring.step(delta)
	_pair_rings.step(delta)


## Each report runs on; one delivered fills the Gaze and loses the Unseen mark.
func _step_reports(delta: float) -> void:
	for r in reports:
		r.step(delta, crowd)
		if r.delivered:
			_delivered = true
			gaze.fill()
			_sound(&"msn_knock", r.door)
	reports.assign(reports.filter(func(r: TempleReport) -> bool: return r.is_open()))


# --- wonders ---

func _on_cast(_slot: int, key: String, at: Vector2) -> void:
	if key == "breath":
		_airs.append({"at": at, "until": _t + BreathFx.T_LAND + BreathFx.HOLD_TIME + 0.5})
	if not WONDERS.has(key):
		return
	var delay := float(WONDERS[key])
	if delay <= 0.0:
		_wonder(key, at)
	else:
		_pending.append({"key": key, "at": at, "due": _t + delay})


## A death is a wonder at the body (the base's note for the Gaze first).
func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	super(e, kind)
	_wonder(DEATH, e.ground_pos)


func _wonders_step() -> void:
	if _pending.is_empty():
		return
	var keep: Array[Dictionary] = []
	for w in _pending:
		if float(w.due) <= _t:
			_wonder(String(w.key), w.at as Vector2)
		else:
			keep.append(w)
	_pending = keep


## A wonder lands at `at`: each doubter within SIGN_R whom the cast does not reach is answered; each guard within LOOK_R looks away for LOOK seconds.
func _wonder(key: String, at: Vector2) -> void:
	var said := false
	var answered: Array[Person] = []
	for d in doubters:
		if state_of(d) != Need.NEED or d.inside or d.ground_pos.distance_to(at) > SIGN_R:
			continue
		if key != DEATH and _cast_reaches(key, at, d.ground_pos):
			continue
		_ready_set[d] = true
		answered.append(d)
		said = true
	for g in guards:
		if _alive(g) and g.ground_pos.distance_to(at) <= LOOK_R:
			_look_until[g] = maxf(float(_look_until.get(g, 0.0)), _t + LOOK)
	if said:
		rules.banner.emit(SIGN_BANNER)
		signed.emit(answered, at)


# --- the guards ---

## Guards: one confused at his post forgets the watch for the night (T1-R2); one out of the walls is sent off; one back on his feet goes back to his post.
func _guards_step() -> void:
	send_off_watchers(guards)
	var evacuating := _evacuation_began()
	_evacuating = evacuating
	for i in guards.size():
		var g := guards[i]
		if not _alive(g):
			continue
		if _dreamt.has(g):
			continue  # one who forgot the watch is let go (his stay was freed when he did), not held at the well again
		g.stay_left = NightRules.HOLD_STAY
		if tier2():
			_patrol_walk(g, evacuating)
			continue
		if confused_at(g, guard_posts[i], POST_R):
			_dreamt[g] = true
			g.stay_left = 0.0
			rules.banner.emit(DREAMT % "GUARD")
			continue
		if not is_leaving(g) and not _carrying(g) and not g.home_sick and not g.held_by_god() and g.mind != Person.Mind.OBSERVE:
			_recall_to(g, guard_posts[i], evacuating)


# --- the afraid ---

## Afraid whose brother has stopped watching are ready for good; a led one follows his brother, and is taken in at the Temple's door.
func _afraid_step(delta: float) -> void:
	_follow_in -= delta
	for i in afraid.size():
		var a := afraid[i]
		if not _alive(a) or _lost.has(a):
			continue
		if state_of(a) != Need.NEED:
			if _shepherded.has(i) and i < brothers.size() and _alive(brothers[i]) and brothers[i].mind == Person.Mind.DUTY:
				brothers[i].leave_shelter(false)  # his afraid is answered: he stops leading and goes back to his day
			_shepherded.erase(i)
			continue
		if i >= brothers.size() or not _brother_watching(i):
			_ready_set[a] = true
			if _shepherded.has(i) and i < brothers.size() and _alive(brothers[i]) and brothers[i].mind == Person.Mind.DUTY:
				brothers[i].leave_shelter(false)
			_shepherded.erase(i)
			continue
		a.stay_left = NightRules.HOLD_STAY
		brothers[i].stay_left = NightRules.HOLD_STAY
		if _shepherded.has(i):
			_lead(i, a)
	if _follow_in <= 0.0:
		_follow_in = FOLLOW_EVERY


## The brother sets off with his afraid for the Temple.
func _shepherd(i: int) -> void:
	_shepherded[i] = true
	_follow_in = 0.0
	brothers[i].go_duty(temple_door)
	afraid[i].go_duty(brothers[i].ground_pos)


## One step of the led pair: the brother waits for a straggler; the afraid is aimed at his brother again every FOLLOW_EVERY; at the Temple's door he is taken in.
func _lead(i: int, a: Person) -> void:
	var b := brothers[i]
	if a.ground_pos.distance_to(temple_door) <= TEMPLE_REACH:
		_taken_in(i)
		return
	if a.ground_pos.distance_to(b.ground_pos) > PAIR_GAP + 0.5:
		if b.mind == Person.Mind.DUTY and b.has_goal():
			b.go_duty(b.ground_pos)
	elif b.mind == Person.Mind.DUTY and not b.has_goal() and b.ground_pos.distance_to(temple_door) > TEMPLE_REACH:
		b.go_duty(temple_door)
	if _follow_in <= 0.0 and a.mind in [Person.Mind.DUTY, Person.Mind.CALM, Person.Mind.RECOVER, Person.Mind.OBSERVE, Person.Mind.REGROUP]:
		a.go_duty(b.ground_pos)


## Afraid `i` is taken in at the Temple: no longer one who can pray.
func _taken_in(i: int) -> void:
	var a := afraid[i]
	_lost[a] = true
	_shepherded.erase(i)
	a.leave_shelter(false)
	brothers[i].leave_shelter(false)
	rules.banner.emit(TAKEN_BANNER)


# --- the candidates ---

## Each answered poor man walks to the door, waits at the ring's edge while it is watched, and goes on when it is not. One set down in the door's ring by the god is answered.
func _candidates_step() -> void:
	for p in grieving:
		var st := state_of(p)
		if st == Need.LOST or st == Need.BELIEVER or st == Need.PRAYING or st == Need.BELOW or p.inside:
			continue
		p.stay_left = NightRules.HOLD_STAY
		if st == Need.NEED:
			if p.ground_pos.distance_to(door) <= RING_R and not _shepherded.has(afraid.find(p)):
				_ready_set[p] = true  # lead or banish: set down in the ring (a poor man led past it by his brother is not)
			else:
				continue
		if p.mind == Person.Mind.WHISPERED:
			_waiting.erase(p)
			continue
		_walk_to_door(p)


func _walk_to_door(p: Person) -> void:
	if airless_door():
		_waiting[p] = true  # he waits where he stands until the air lifts
		if p.mind == Person.Mind.DUTY and p.has_goal():
			p.go_duty(p.ground_pos)
		return
	var near := p.ground_pos.distance_to(door) <= WAIT_R or _stalled(p)
	if near and (door_seen() or patrol_near() or (tier2() and house == null)):  # (Tier 2: no shrine standing yet, or a patrol close by: he waits)
		if not _waiting.has(p):
			_waiting[p] = true
			if p.mind == Person.Mind.DUTY:
				p.go_duty(p.ground_pos)
		return
	_waiting.erase(p)
	if p.mind == Person.Mind.DUTY:
		if not p.has_goal() and p.ground_pos.distance_to(door) > DOOR_REACH:
			p.go_duty(door)
		elif p.anchor.distance_to(door) > 0.3:
			p.go_duty(door)
	elif p.mind in Person.LURABLE and not p.held_by_god():
		p.go_duty(door)


## A poor man who has not moved for STALL_SECONDS on his way to the door, within a few steps of the ring (a way that stops short of it).
func _stalled(p: Person) -> bool:
	var rec: Dictionary = _still.get(p, {})
	if rec.is_empty() or p.ground_pos.distance_to(rec.at as Vector2) > 0.2:
		_still[p] = {"at": p.ground_pos, "since": _t}
		return false
	return _t - float(rec.since) >= STALL_SECONDS and p.ground_pos.distance_to(door) <= WAIT_R + 2.0 and p.has_goal()


# --- the door ---

## An answered poor man at the door goes down if no guard sees it; a poor man whispered or lured to it under a guard's eyes is turned away and reported (a walker just waits).
func _doors() -> void:
	if burning or roof_fallen or (tier2() and house == null):  # (Tier 2: worship only at a raised shrine)
		return
	for p in grieving:
		if not _alive(p) or p.inside or _reading.has(p) or believers.has(p) or _lost.has(p):
			continue
		if not _brought(p):
			_turned.erase(p)
			continue
		if _turned.has(p):
			if p.mind != Person.Mind.DUTY:
				continue  # still held by the whisper or the light that brought him: turned away
			_turned.erase(p)  # the hold over, he is a walker like any other: waits while watched, goes down when not
		var seer := faithful_seeing(door, SIGHT, null, p)
		if seer != null:
			if p.mind != Person.Mind.DUTY:  # led or lured in by the god (a walker is never reported: he waits)
				_turned[p] = true
				_ready_set[p] = true
				_report(seer, temple_door)
			continue
		if p.mind == Person.Mind.DUTY and patrol_near():
			continue  # (Tier 2) a walker waits while a patrol is close by
		_enter(p)


## Brought to the door: a walker on duty at it, a poor man whispered to the house, or one lured to a light by it.
func _brought(p: Person) -> bool:
	if believers.has(p) or _reading.has(p):
		return false
	match p.mind:
		Person.Mind.DUTY:
			return _ready_set.has(p) and (p.ground_pos.distance_to(door) <= DOOR_REACH or _near_house(p.ground_pos, DOOR_REACH))
		Person.Mind.WHISPERED:
			return _near_house(p.ground_pos, DOOR_REACH)
		Person.Mind.OBSERVE:
			# only the god's lure (a light by the well) brings him; one who stops by himself to look at a fire or a body is not brought
			return p.lured() and p._threat != Vector2.INF and _near_house(p._threat, LURE_REACH) and _near_house(p.ground_pos, LURE_REACH)
	return false


func _enter(p: Person) -> void:
	_waiting.erase(p)
	_ready_set.erase(p)
	super(p)


## The shrine burns or its roof falls: those inside, praying or waiting below, run out unseen (the base would leave a man below on the books, and its exit reports one a guard sees).
func _flush() -> void:
	_below.clear()
	super()


## A man comes out at the door and is never reported for it (a seen exit is not a thing on the board: he comes up only when no guard sees the door, and a fire drives him out unseen).
func _exit(p: Person) -> void:
	p.inside = false
	p.visible = true
	p.ground_pos = door
	crowd._field.add(p)
	p.leave_shelter(false)
	if door_heard:
		_sound(&"msn_door", door)


## Prayers: each counts PRAY down, then waits below until no guard sees the door, and comes up a Believer (nobody sees him).
func _read(delta: float) -> void:
	for p: Variant in _reading.keys():
		if not is_instance_valid(p):
			_reading.erase(p)
			_below.erase(p)
			continue
		if not _below.has(p):
			_reading[p] = float(_reading[p]) - delta
			if float(_reading[p]) > 0.0:
				continue
			_below[p] = true
		if not door_seen() and not airless_door():
			_come_up(p)


func _come_up(p: Person) -> void:
	_reading.erase(p)
	_below.erase(p)
	if not believers.has(p):
		believers.append(p)
		p.profile.faith = CitizenProfile.Faith.BELIEVER
		journal = p
		rules.banner.emit("%d BELIEVE" % believers.size())
	_exit(p)


## The seconds the soonest prayer still has (those who have finished and wait below do not count); INF for none.
func praying_left() -> float:
	var least := INF
	for p: Variant in _reading.keys():
		if is_instance_valid(p) and not _below.has(p):
			least = minf(least, float(_reading[p]))
	return least


func reading_left() -> float:
	return praying_left()


## (The roof does not fall on the shrine here: dawn only stops new prayers.)
func _roof() -> void:
	roof_fallen = true


# --- Tier 2: the keeper and the patrol (Mission Cards §6.5) ---

## A shrine stands now (Tier 1's always does, till dawn or a fire).
func shrine_up() -> bool:
	return house != null and not house.destroyed


## Someone prays or waits below at the shrine.
func in_use() -> bool:
	return shrine_up() and not _reading.is_empty()


## The keeper still has a shrine to raise: none stands and the night can still have one.
func raise_due() -> bool:
	return tier2() and not shrine_up() and _t2_lost == "" and spot_i < spot_doors.size()


## Tier 2: a patrol guard who keeps the watch stands within NEAR_R of the shrine's door (the poor do not go down). False at Tier 1.
func patrol_near() -> bool:
	if not tier2():
		return false
	for g in guards:
		if guard_watching(g) and g.ground_pos.distance_to(door) <= NEAR_R:
			return true
	return false


## The seconds of looking `g` has seen the shrine in use (he tears it down at TEAR).
func seeing_for(g: Variant) -> float:
	return float(_seeing.get(g, 0.0))


## The point patrol guard `g` walks to now (INF for one not on the patrol).
func beat_target(g: Variant) -> Vector2:
	return beat[int(_leg[g])] if _leg.has(g) and not beat.is_empty() else Vector2.INF


## Seconds until patrol guard `g` sees the shrine's door if nothing stops him: 0 while he does, else along his way to his beat point and (after his stop
## there) on to the next, at his walking pace, and never before a look he is giving a wonder ends; INF for one who will not (dead, gone, held, frightened,
## one who forgot the watch) or whose next two legs never come within SIGHT of it. Only reads.
## Cached (review fix 1): a guard's way is looked up at most every ETA_EVERY seconds of the night; between looks the eta counts down.
func patrol_eta(g: Variant) -> float:
	if not tier2() or not _alive(g) or _dreamt.has(g) or is_leaving(g) or not _leg.has(g) or door == Vector2.INF:
		return INF
	var rec: Array = _eta_cache.get(g, [])
	if not rec.is_empty() and _t - float(rec[0]) < ETA_EVERY and (rec[2] as Vector2) == door:
		return maxf(float(rec[1]) - (_t - float(rec[0])), 0.0) if float(rec[1]) < INF else INF
	var eta := _patrol_eta_now(g)
	_eta_cache[g] = [_t, eta, door]
	return eta


## patrol_eta() looked up now (grid paths).
func _patrol_eta_now(g: Variant) -> float:
	var p := g as Person
	if p.inside or p.held_by_god() or p.home_sick or Walls.outside(p.ground_pos) or not (p.mind == Person.Mind.DUTY or p.mind == Person.Mind.OBSERVE):
		return INF
	var wait := look_left(g)
	if p.ground_pos.distance_to(door) <= SIGHT:
		return wait
	var pace := maxf(Person.PANIC_SPEED * p.pace, 0.05)
	var leg := int(_leg[g])
	var to := beat[leg]
	var along := _sight_along(p.ground_pos, crowd._grid.path(p.ground_pos, to))
	if along >= 0.0:
		return maxf(along / pace, wait)
	var first := road_len(p.ground_pos, to)
	var nxt := beat[(leg + 1) % beat.size()]
	along = _sight_along(to, crowd._grid.path(to, nxt))
	if along < 0.0:
		return INF
	return maxf((first + along) / pace + maxf(PATROL_DWELL - float(_dwell.get(g, 0.0)), 0.0), wait)


## How far along the way from `from` (then `way`'s points) a walker first comes within SIGHT of the shrine's door; -1 for never.
func _sight_along(from: Vector2, way: PackedVector2Array) -> float:
	var gone := 0.0
	var prev := from
	for pt in way:
		var seg := prev.distance_to(pt)
		var steps := maxi(1, ceili(seg / 0.25))
		for k in steps + 1:
			var at := prev.lerp(pt, float(k) / float(steps))
			if at.distance_to(door) <= SIGHT - 0.1:
				return gone + seg * float(k) / float(steps)
		gone += seg
		prev = pt
	return -1.0


## The patrol guard walks his beat: to each point, a stop of PATROL_DWELL, then on to the next; one back on his feet takes it up again. One confused anywhere
## on it forgets the watch for the night (Tier 1's rule at the post).
func _patrol_walk(g: Person, evacuating: bool) -> void:
	if g.mind == Person.Mind.CONFUSED:
		_dreamt[g] = true
		g.stay_left = 0.0
		rules.banner.emit(DREAMT % "PATROL")
		return
	if is_leaving(g) or _carrying(g) or g.home_sick or g.held_by_god() or g.mind == Person.Mind.OBSERVE:
		return
	var to := beat_target(g)
	if g.mind == Person.Mind.DUTY and g.ground_pos.distance_to(to) <= ARRIVE:
		_dwell[g] = float(_dwell.get(g, 0.0)) + _delta
		if float(_dwell[g]) >= PATROL_DWELL:
			_dwell[g] = 0.0
			_leg[g] = (int(_leg[g]) + 1) % beat.size()
			g.go_duty(beat_target(g))
		return
	_recall_to(g, to, evacuating)


## The keeper: to the spot while a shrine is due, raising it there while on his feet and within RAISE_REACH; home by the old well once it stands. A death
## while a shrine is due loses the night.
func _keeper_step(delta: float) -> void:
	if not tier2() or burning or roof_fallen or _t2_lost != "":
		return
	if not _alive(keeper):
		if raise_due():
			_lose(KEEPER_REASON)
		return
	keeper.stay_left = NightRules.HOLD_STAY
	if raise_due():
		if keeper.mind == Person.Mind.DUTY and keeper.ground_pos.distance_to(door) <= RAISE_REACH:
			raise_left -= delta
			if raise_left <= 0.0:
				_raise()
			return
		_recall_to(keeper, door, _evacuating)
		return
	_recall_to(keeper, keeper_home(), _evacuating)


## The shrine stands at the spot: its post built, the door the poor go down at, the keeper home.
func _raise() -> void:
	house = _build_shrine(spot_centres[spot_i])
	door = _door_of(house)
	raise_left = RAISE
	rules.banner.emit(RAISED_BANNER)
	_sound(&"msn_chant", door)
	if _alive(keeper):
		keeper.go_duty(keeper_home())


## Each step: a patrol guard who keeps the watch and sees the shrine in use counts up, and at TEAR tears it down (SEES_BANNER at once); one coming within
## PATROL_WARN seconds of seeing it is announced once per approach (the last shrine's own words).
func _patrol_step(delta: float) -> void:
	if not tier2() or _t2_lost != "":
		return
	var use := in_use()
	for g in guards:
		var sees := use and guard_watching(g) and _sees(g, door, SIGHT, null)
		if not sees:
			_seeing.erase(g)
		else:
			if not _seeing.has(g):
				rules.banner.emit(SEES_BANNER)
			_seeing[g] = seeing_for(g) + delta
			if seeing_for(g) >= TEAR:
				_tear_down()
				return
		var eta := patrol_eta(g) if use else INF
		if eta <= PATROL_WARN:
			if not _warned.has(g):
				_warned[g] = true
				rules.banner.emit(LAST_BANNER if last_shrine() else NEAR_BANNER)
		elif eta > PATROL_WARN + 4.0:
			_warned.erase(g)


## A tear-down now would lose the night: no rebuild left, or no keeper to raise it.
func last_shrine() -> bool:
	return rebuilds_left <= 0 or not _alive(keeper) or spot_i + 1 >= spot_doors.size()


## The patrol tears the shrine down: those below run out unconverted (still answered: they go to the next), the post falls; the keeper goes to raise it
## again at the next spot, or the night is lost.
func _tear_down(burned := false) -> void:
	var at := door
	var last := last_shrine()
	torn += 1
	for p: Variant in _reading.keys():
		_reading.erase(p)
		_below.erase(p)
		if not is_instance_valid(p):
			continue
		var q := p as Person
		q.inside = false
		q.visible = true
		q.ground_pos = at
		crowd._field.add(q)
		q.leave_shelter(false)
		q.panic(at, 2.0)
		_ready_set[q] = true
	_seeing.clear()
	_warned.clear()
	var old := house
	house = null
	old.destroy(old.center(), &"blow")
	rules.banner.emit(BURNED_BANNER if burned else TORN_BANNER)
	_sound(&"msn_bolt", at)
	if last:
		_lose(TORN_REASON)
		return
	rebuilds_left -= 1
	spot_i += 1
	door = spot_doors[spot_i]
	raise_left = RAISE
	_eta_cache.clear()
	rules.banner.emit(AGAIN_BANNER)
	keeper.go_duty(door)


func _lose(reason: String) -> void:
	_t2_lost = reason
	rules.banner.emit(reason)


## The loss warning (Mission Cards §6.5): while the last shrine is in use, each patrol guard coming to see it.
func threats() -> Array[Dictionary]:
	var out := super()
	if not tier2() or not in_use() or not last_shrine():
		return out
	for i in guards.size():
		var eta := patrol_eta(guards[i])
		if eta < INF:
			out.append(NightThreat.make(StringName("patrol_%d" % i), "THE PATROL TEARS DOWN THE SHRINE", "TURN HIM AWAY",
				eta + maxf(TEAR - seeing_for(guards[i]), 0.0), guards[i].ground_pos))
	return out


# --- tags, hints ---

## What the well's tag says: the prayer's seconds, or that some wait below.
func _house_label() -> String:
	if not _below.is_empty():
		return "PRAYED - WAITS BELOW"
	var left := praying_left()
	if left == INF:
		return "SECRET SHRINE" if tier2() else "OLD WELL SHRINE"
	return "PRAYING %d" % ceili(left)


## The tags, most important first: the well, its door, a report's runner (and the Temple), each guard, then the four and the brothers.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if house != null and not house.destroyed:
		var h := MapTag.place(house.center(), MARK_HOUSE, _house_label(), house.height)
		h.outline = house.footprint
		out.append(h)
	elif raise_due() and not burning and not roof_fallen:
		var raising := _alive(keeper) and keeper.ground_pos.distance_to(door) <= RAISE_REACH and raise_left < RAISE
		out.append(MapTag.place(spot_centres[spot_i], MARK_HOUSE, "RAISING %d" % ceili(raise_left) if raising else "THE SHRINE GOES HERE", 0.0))
	if tier2() and _alive(keeper) and not keeper.inside and _t2_lost == "":
		out.append(MapTag.person(keeper, LegendPanel.CHARGE, KEEPER_TAG, true))
	var open := not burning and not roof_fallen and (shrine_up() or not tier2())
	if open:
		var watched := door_seen()
		out.append(MapTag.place(door, MARK_WATCHED if watched else MARK_CLEAR, "DOOR - WATCHED" if watched else "DOOR - CLEAR", 0.0, false))
	var running := false
	for r in reports:
		if r.is_open() and _alive(r.carrier):
			out.append(MapTag.person(r.carrier, MARK_WATCHED, "TO THE TEMPLE", true))
			running = true
	if running:
		out.append(MapTag.place(temple_door, MARK_WATCHED, "TEMPLE"))
	for g in guards:
		if _alive(g) and not g.inside:
			out.append(MapTag.person(g, MARK_WATCHED, _guard_label(g), look_left(g) > 0.0 or tier2()))  # (a Tier 2 patrol moves: always pointed at)
	for p in candidates():
		if _alive(p) and not p.inside and state_of(p) != Need.LOST:
			var label := _poor_label(p)
			out.append(MapTag.person(p, MARK_BELIEVER if believers.has(p) else MARK_GRIEVING, label, state_of(p) == Need.READY or _shepherded.has(afraid.find(p))))
	for b in brothers:
		if _alive(b) and not b.inside and not _lost.has(afraid[brothers.find(b)]):
			out.append(MapTag.person(b, MARK_WATCHED, "BROTHER", false))
	return out


func _guard_label(g: Person) -> String:
	if tier2():
		if seeing_for(g) > 0.0:
			return "PATROL - SEES THE SHRINE"
		if guard_watching(g):
			return "PATROL"
		if _dreamt.has(g):
			return "PATROL - FORGOT"
		var away := look_left(g)
		return "PATROL - LOOKS AWAY %s" % UiTheme.clock(away) if away > 0.0 else "PATROL - LOOKS AWAY"
	if guard_watching(g):
		return "WATCHING"
	var left := look_left(g)
	return "LOOKS AWAY %s" % UiTheme.clock(left) if left > 0.0 else "LOOKS AWAY"


func _poor_label(p: Person) -> String:
	match state_of(p):
		Need.NEED:
			var i := afraid.find(p)
			if i < 0:
				return "WANTS A SIGN"
			if _shepherded.has(i):
				return "AFRAID - TAKEN TO THE TEMPLE"
			return "AFRAID - SHEPHERDED IN %s" % UiTheme.clock(shepherd_left(i))
		Need.READY:
			return "GOES TO THE WELL"
		Need.WAITING:
			return "WAITING"
		Need.BELIEVER:
			return "BELIEVER"
	return ""


## The hint's phase, the most urgent first: report, below, praying, waiting, guarded (answered and walking in under a guard's eyes), else needs.
## ("guarded", not "watched": the single-star night's "first_prayers.watched" line is a shared key a text file may not reuse.)
func hint_phase() -> String:
	if tier2():
		return _hint_phase_t2()
	for r in reports:
		if r.is_open() and _alive(r.carrier):
			return "report"
	if not _below.is_empty():
		return "below"
	if not _reading.is_empty():
		return "praying"
	var ready := false
	for p in candidates():
		match state_of(p):
			Need.WAITING:
				return "waiting"
			Need.READY:
				ready = true
	if ready and door_seen():
		return "guarded"
	return "needs"


func hint_phases() -> PackedStringArray:
	if tier2():
		return PackedStringArray(PHASES_T2)
	return PackedStringArray(["needs", "guarded", "waiting", "praying", "below", "report"])


## Tier 2's own phases (review fix 1): the night has no well and no posted guards, so its lines and steps ("first_prayers.t2_*", the "board_t2" list) speak of
## the keeper, the shrine and the patrol.
const PHASES_T2 := ["t2_needs", "t2_keeper", "t2_waiting", "t2_praying", "t2_patrol", "t2_report"]


## Tier 2's phase, the most urgent first: a report; a patrol guard about to see (or seeing) the shrine in use; praying (or waiting below: at Tier 2 only a patrol
## that sees the door, or an air over it, keeps them below); the poor answered and waiting (for the shrine to stand: the keeper; for the patrol to pass: waiting);
## else the needs.
func _hint_phase_t2() -> String:
	for r in reports:
		if r.is_open() and _alive(r.carrier):
			return "t2_report"
	if in_use():
		for g in guards:
			if seeing_for(g) > 0.0 or patrol_eta(g) <= PATROL_WARN:
				return "t2_patrol"
	if not _reading.is_empty():
		return "t2_praying"
	for p in candidates():
		if state_of(p) in [Need.READY, Need.WAITING]:
			return "t2_waiting" if shrine_up() else "t2_keeper"
	return "t2_needs"


## The seconds the phase's line counts down: the prayer's, else the next brother's set-off (mission seconds).
func hint_seconds() -> float:
	var left := praying_left()
	if left < INF and _below.is_empty():
		return left
	var best := INF
	for i in afraid.size():
		var t := shepherd_left(i)
		if t > 0.0:
			best = minf(best, t)
	return best if best < INF else 0.0


## The why-not banners (design §6; only words, they never act). A cast the town will not read as the player means it:
## a quiet cast near a doubter is no wonder; a distraction ends before the poor man can cross; a seal does not blind a guard the wonder cannot reach;
## a kill that takes one of the poor; a lead into a watched door.
const WHY_NO_SIGN := "NO ONE SEES IT"
const WHY_LOOK_BACK := "THEY LOOK BACK IN %d"
const WHY_STILL_WATCHES := "HE STILL WATCHES"
const WHY_POOR_IN_IT := "THE POOR ARE IN IT"
const WHY_SEE_THEM := "HE WILL SEE THEM GO IN"


## Mission clarity (T3): the banner for a cast of `key` at `at`, or "" when nothing is wrong or it is not sure. Only reads (no RNG, nothing written).
func why_not(key: String, at: Vector2) -> String:
	if crowd == null or guards.is_empty() or door == Vector2.INF:
		return ""
	var verbs := MissionVerbs.verbs_of(key)
	var text := _why_poor_in_it(key, at, verbs)
	if text == "" and tier2() and "kill" in verbs and _alive(keeper) and not keeper.inside and _may_kill(key, at, keeper.ground_pos):
		text = WHY_KEEPER  # (Tier 2) the keeper must live while a shrine may still be raised
	if text == "" and tier2() and "burn" in verbs and shrine_up() and _cast_reaches(key, at, house.center()):
		text = WHY_SHRINE_BURNS  # (review fix 1) a burned shrine is a tear-down
	if text == "":
		text = _why_see_them(at, verbs)
	if text == "":
		text = _why_still_watches(key, at, verbs)
	if text == "":
		text = _why_look_back(key, at)
	return text if text != "" else _why_no_sign(key, at, verbs)


## A kill that reaches one of the poor who can still pray (not one already below the floor).
func _why_poor_in_it(key: String, at: Vector2, verbs: PackedStringArray) -> String:
	if not "kill" in verbs:
		return ""
	for p in candidates():
		if _alive(p) and not p.inside and not believers.has(p) and not _lost.has(p) and _may_kill(key, at, p.ground_pos):
			return WHY_POOR_IN_IT
	return ""


## A lead (a Mind Whisper just sent) that brings one of the poor to the door while a guard keeps the watch. A set-down is only answered and waits, so it says nothing.
func _why_see_them(at: Vector2, verbs: PackedStringArray) -> String:
	if not "lead" in verbs:
		return ""
	var w := _whispered_at(at)
	if w == null or not candidates().has(w) or believers.has(w) or not door_seen():
		return ""
	return WHY_SEE_THEM if _near_house(w.goal() if w.has_goal() else w.ground_pos, DOOR_REACH) else ""


## A seal whose reach takes a guard that keeps the watch while the wonder it makes cannot turn him (he stands beyond LOOK_R of it: only a widened cast does).
## A seal that does turn him is a wonder and says nothing; a hold takes his post away (held_by_god), so only the seal can still leave him watching.
func _why_still_watches(key: String, at: Vector2, verbs: PackedStringArray) -> String:
	if not "seal" in verbs:
		return ""
	for g in guards:
		if guard_watching(g) and _cast_reaches(key, at, g.ground_pos) and g.ground_pos.distance_to(at) > LOOK_R:
			return WHY_STILL_WATCHES
	return ""


## A wonder that turns every guard who sees the door (each stands within LOOK_R of it) but whose look ends before the nearest poor man ready to go in can reach the door.
## Asked at the cast, a wonder that lands at once has already turned them (look_left is LOOK): such a guard counts as the one it just turned.
func _why_look_back(key: String, at: Vector2) -> String:
	if not WONDERS.has(key):
		return ""
	var back := INF
	for g in guards:
		if not _alive(g):
			continue
		var near := g.ground_pos.distance_to(at) <= LOOK_R
		if guard_watching(g):
			if not near:
				return ""  # one still watches: the door stays seen whatever the look
			back = minf(back, float(WONDERS[key]) + LOOK)
		elif look_left(g) > 0.0:
			back = minf(back, maxf(look_left(g), float(WONDERS[key]) + LOOK) if near else look_left(g))
	if back == INF:
		return ""
	var cross := INF
	for p in candidates():
		if _alive(p) and not p.inside and state_of(p) in [Need.READY, Need.WAITING]:
			cross = minf(cross, maxf(p.ground_pos.distance_to(door) - DOOR_REACH, 0.0) / maxf(p.walk_speed, 0.2))
	return WHY_LOOK_BACK % roundi(back) if cross < INF and cross > back else ""


## A quiet cast meant as a sign: no wonder (not a death, not a wonder's power), aimed within SIGN_R of a doubter who still wants one, and reaching no one of the night.
func _why_no_sign(key: String, at: Vector2, verbs: PackedStringArray) -> String:
	if WONDERS.has(key) or "kill" in verbs or not PowerBook.is_quiet(key):
		return ""
	var near := false
	for d in doubters:
		if state_of(d) == Need.NEED and not d.inside and d.ground_pos.distance_to(at) <= SIGN_R:
			near = true
	if not near:
		return ""
	for p in candidates() + guards + brothers:
		if _alive(p) and _cast_reaches(key, at, p.ground_pos):
			return ""
	return WHY_NO_SIGN


## Where an info card's picture looks (Mission Info Panel): "shrine" (gold), "door" (green while unwatched, else red), "guard" (red), "doubter" and
## "afraid" (the poor's colour), "brother" (red). Only what the tags mark.
func info_spot(key: String) -> Dictionary:
	match key:
		"shrine":
			if house != null and not house.destroyed:
				return {"at": house.center(), "people": [], "color": MARK_HOUSE}
			if raise_due():
				return {"at": spot_centres[spot_i], "people": [], "color": MARK_HOUSE}
		"keeper":
			if tier2() and _alive(keeper) and not keeper.inside:
				return {"at": keeper.ground_pos, "people": [keeper], "color": LegendPanel.CHARGE}
		"door":
			if not burning and not roof_fallen and (shrine_up() or not tier2()):
				return {"at": door, "people": [], "color": MARK_WATCHED if door_seen() else MARK_CLEAR}
		"guard", "patrol":
			for g in guards:
				if _alive(g) and not g.inside:
					return {"at": g.ground_pos, "people": [g], "color": MARK_WATCHED}
		"doubter", "afraid":
			for p in (doubters if key == "doubter" else afraid):
				if _alive(p) and not p.inside and state_of(p) != Need.LOST:
					return {"at": p.ground_pos, "people": [p], "color": MARK_BELIEVER if believers.has(p) else MARK_GRIEVING}
		"brother":
			for b in brothers:
				if _alive(b) and not b.inside and not _lost.has(afraid[brothers.find(b)]):
					return {"at": b.ground_pos, "people": [b], "color": MARK_WATCHED}
		_:
			return super(key)
	return {}


func talk_rows() -> Array:
	return PrayersScenes.ROWS


## Mission Talk: who is who tonight and which of PRAYERS_TALK_MOMENTS are true now. Read only; MissionTalk adds its own moments.
func talk_cast(cast: TalkCast) -> void:
	if door == Vector2.INF:
		return
	cast.near[&"witness"] = door
	cast.places.append(door)
	_talk_poor(cast)
	_talk_shepherds(cast)
	_talk_watch(cast)
	for r in reports:
		if r.is_open() and _talk_there(r.carrier):
			cast.put(&"runner", r.carrier)
			cast.now[&"report"] = true
	if not _reading.is_empty():
		cast.now[&"below"] = true
		cast.voice_near(&"below", [door] as Array[Vector2])
	var out_now := 0
	for v: Variant in believers:
		if _talk_there(v):
			cast.put(&"believer", v)
			out_now += 1
	if out_now >= 1:
		cast.now[&"first"] = true
	if out_now >= 2:
		cast.now[&"second"] = true
	if not _lost.is_empty():
		cast.now[&"taken"] = true
	if not tier2():
		return
	if _talk_there(keeper):
		cast.put(&"keeper", keeper)
		if raise_due():
			cast.now[&"raising"] = true
	if shrine_up():
		cast.now[&"raised"] = true
	if torn > 0:
		cast.now[&"torn"] = true


## The doubters in need, and those answered: on the way, or else waiting (one who walks is not told to wait, nor one who waits sent off).
func _talk_poor(cast: TalkCast) -> void:
	for v: Variant in doubters:
		if _talk_there(v) and state_of(v) == Need.NEED:
			cast.put(&"doubter", v)
			cast.places.append((v as Person).ground_pos)
			cast.now[&"need"] = true
	var walking: Array = []
	var waiting: Array = []
	for v: Variant in candidates():
		if not _talk_there(v):
			continue
		var st := state_of(v)
		if st == Need.READY:
			walking.append(v)
		elif st == Need.WAITING:
			waiting.append(v)
	if not walking.is_empty():
		cast.now[&"answered"] = true
	elif not waiting.is_empty():
		cast.now[&"waits"] = true
	for v: Variant in walking if not walking.is_empty() else waiting:
		cast.put(&"comer", v)


## The afraid and their brothers: while one is led to the Temple, only those led speak as brother and afraid.
func _talk_shepherds(cast: TalkCast) -> void:
	var pairs: Array = []
	var led: Array = []
	for i in afraid.size():
		var a: Variant = afraid[i]
		var there := _talk_there(a) and state_of(a) == Need.NEED
		if there:
			cast.places.append((a as Person).ground_pos)
		var b: Variant = brothers[i] if i < brothers.size() else null
		# (the brother of one taken in stands by, and may still be heard once no other is kept)
		if not _talk_there(b) or not (_lost.has(a) or (there and _brother_watching(i))):
			b = null
		var pair := [a if there else null, b]
		pairs.append(pair)
		if there and b != null and is_shepherded(i):
			led.append(pair)
	var said: Array = led if not led.is_empty() else pairs
	var kept := led.is_empty() and said.any(func(pair: Array) -> bool: return pair[0] != null and pair[1] != null)
	for pair: Array in said:
		cast.put(&"afraid", pair[0])
		# (while another is kept, one with nobody by him would be told to stay close)
		if pair[0] != null or not kept:
			cast.put(&"brother", pair[1])
	if kept:
		cast.now[&"kept"] = true
	if not led.is_empty():
		cast.now[&"led"] = true


## The two at the door (or on their beat): watching, turned to a wonder, or one who forgot why he stands there.
func _talk_watch(cast: TalkCast) -> void:
	var watching := 0
	var patrol := 0
	for v: Variant in guards:
		if not _talk_there(v) or _carrying(v as Person):
			continue
		if _dreamt.has(v):
			cast.put(&"dreamer", v)
			cast.now[&"dreamt"] = true
			continue
		if tier2():
			cast.put(&"patrol", v)
			patrol += 1
		if look_left(v) > 0.0:
			cast.put(&"looker", v)
			cast.now[&"look"] = true
		elif guard_watching(v):
			cast.put(&"guard", v)
			watching += 1
	if not tier2() and watching >= 2:
		cast.now[&"guard"] = true
	if patrol >= 2:
		cast.now[&"patrol"] = true

