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


## The shrine's prayer on the board is PRAY seconds (FirstPrayersDirector's _init() seeded read_seconds from its own PRAY_SECONDS).
func _init() -> void:
	read_seconds = PRAY


func _begin() -> void:
	_draw_variety()
	super()
	one_at_a_time = false  # FirstPrayers' shrine took one at a time: the board's takes them together
	rules.cast_made.connect(_on_cast)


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


## The night's opening banner: nobody walks in; the poor wait to be answered.
func _opening_banner() -> String:
	return "THE POOR WAIT FOR A SIGN"


## Wishes keep off the well's doorstep (readable before setup: the shrine's own spot).
func wish_keepout() -> Array[Vector3]:
	return QuietRings.keepout_of([shrine_at], RING_R)


# --- the people ---

## Two guards at the door, the drawn number of doubters in the market, two afraid in the drawn quarter each with his brother, all chosen nearest-first with no RNG.
func _choose_people() -> void:
	var lay: Array[Person] = []
	var clergy: Array[Person] = []
	_sort_citizens(clergy, lay)
	var all: Array[Person] = []
	all.append_array(clergy)
	all.append_array(lay)
	_by_distance(all, door)
	var taken: Array = []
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
	var mine := func(p: Person) -> bool: return guards.has(p) or doubters.has(p) or afraid.has(p) or brothers.has(p)
	_door_ring.held_by = func() -> Array[int]:
		var out: Array[int] = []
		if not burning and not roof_fallen:
			out.append(0)
		return out
	_door_ring.is_mine = mine
	_door_ring.setup(self, [door] as Array[Vector2], RING_R)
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
	return super(p) or guards.has(p) or brothers.has(p) or _door_ring.busy(p) or _pair_rings.busy(p)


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
	if p.ground_pos.distance_to(post_of(p)) > POST_R:
		return false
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
	return FEW_REASON if live < need else ""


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


# --- the step ---

func step(delta: float) -> void:
	_t += delta
	if not _set_up:
		_set_up = true
		_open_rings()
	timeline.step(delta)
	gaze.judge_deaths(crowd)
	_wonders_step()
	_guards_step()
	_afraid_step(delta)
	_candidates_step()
	_doors()
	_read(delta)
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
	for i in guards.size():
		var g := guards[i]
		if not _alive(g):
			continue
		if _dreamt.has(g):
			continue  # one who forgot the watch is let go (his stay was freed when he did), not held at the well again
		g.stay_left = NightRules.HOLD_STAY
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
	if near and door_seen():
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
	if burning or roof_fallen:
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


# --- tags, hints ---

## What the well's tag says: the prayer's seconds, or that some wait below.
func _house_label() -> String:
	if not _below.is_empty():
		return "PRAYED - WAITS BELOW"
	var left := praying_left()
	return "OLD WELL SHRINE" if left == INF else "PRAYING %d" % ceili(left)


## The tags, most important first: the well, its door, a report's runner (and the Temple), each guard, then the four and the brothers.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if house != null and not house.destroyed:
		var h := MapTag.place(house.center(), MARK_HOUSE, _house_label(), house.height)
		h.outline = house.footprint
		out.append(h)
	var open := not burning and not roof_fallen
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
			out.append(MapTag.person(g, MARK_WATCHED, _guard_label(g), look_left(g) > 0.0))
	for p in candidates():
		if _alive(p) and not p.inside and state_of(p) != Need.LOST:
			var label := _poor_label(p)
			out.append(MapTag.person(p, MARK_BELIEVER if believers.has(p) else MARK_GRIEVING, label, state_of(p) == Need.READY or _shepherded.has(afraid.find(p))))
	for b in brothers:
		if _alive(b) and not b.inside and not _lost.has(afraid[brothers.find(b)]):
			out.append(MapTag.person(b, MARK_WATCHED, "BROTHER", false))
	return out


func _guard_label(g: Person) -> String:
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
	return PackedStringArray(["needs", "guarded", "waiting", "praying", "below", "report"])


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
		"door":
			if not burning and not roof_fallen:
				return {"at": door, "people": [], "color": MARK_WATCHED if door_seen() else MARK_CLEAR}
		"guard":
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
