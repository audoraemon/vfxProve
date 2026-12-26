class_name HarvestBoardDirector
extends HarvestDirector
## The Broken Harvest on the Tier 1 board (Tier 1 rework, design Revision 1, rulings H-B1..H-B6): the crown's grain is a ledger, not a schedule.
## From 0:00 each of the three granaries is full and can be spoiled; its next load stands at the door as a stack of sacks (Decor goods, so
## Skylift can lift it and Windfall can crush it). Its carter stands at the door too: LOAD_TIME seconds of loading, then the haul to the
## Citadel's gate, where the load is secured; he walks back and the next load, staged the moment he took the last, is his to take. The god wins
## the moment the reserve can no longer reach QUOTA (QuotaLedger.attainable() < quota) and loses once QUOTA is secured, or at dawn.
##
## The ledger keeps two sources a granary, `store_<i>` (the grain inside) and `sacks_<i>` (the staged load, no map point), and one carrier a
## granary, `cart_<i>`. Every unit change goes through it. Restaging moves units store -> sacks with no dip in attainable() (H-B2: fill the
## sacks, then carry the same units off the store under `stage_<i>` and lose them from there).
##
## What spoils grain, and what it costs (the Harvest's counters C1-C9):
##  - rot (C1): Blight lands on a granary not yet spoiled, guarded or not (T1-R7); ROT seconds later its store and sacks are lost. A load the
##    carter takes meanwhile is his (H-B3).
##  - fall (C2): the granary is brought down. Its store is lost; the staged sacks stay, and the carter may still take them.
##  - burn (C3): burned SPOIL_SECONDS in all (the watchmen beat out a fire as ever). Store and sacks are lost.
##  - sacks (C4): the staged stack is lifted or crushed. That load only; the next is staged at once.
##  - seal (C5), out (C6), fright (C7), sick (C8): the granary's grain, a load on the road with it.
##  - kill (C9): the carter dies. His load only; a new carter sets out RELIEF_AFTER later (H5).
## A carter confused, whispered or frightened without a load only loses time: his loading clock waits.
## Never redeclare BURN_BANNER, DREAMT or watcher_gone here (MissionDirector's).

## The grain each granary holds (its store and its first staged load together) and the load its carter takes, in the order of `targets`
## (STORE_SPOTS: south-west, south-east, north-east). First guesses, tunable.
const STOCK := [40, 30, 30]
const LOAD := [20, 15, 15]
## The reserve the crown needs secured to win its night.
const QUOTA := 60
## Seconds a granary's grain takes to rot once Blight has landed on it; seconds a carter loads at the door.
const ROT := 8.0
const LOAD_TIME := 10.0
## The share of his pace a carter keeps while he hauls a load (H-B8: the sacks are heavy); empty-handed he walks at his own. Held through
## Person.hold_pace() under this director's id, lifted when he unloads, drops, dies or goes home.
const HAUL_PACE := 0.4
## The staged stack's pieces (Decor goods) and where they lie from the granary's door (the first of SACK_SPOTS, a night's default).
const SACK_KINDS: Array[Decor.Kind] = [Decor.Kind.CRATES, Decor.Kind.BARREL]
const SACK_OFFS := [Vector2(-0.3, 0.55), Vector2(0.3, 0.55)]
## Night-to-night variety (T1-R14, ruling H-B14), drawn once at _begin from NightVariety.of(crowd, "spoiled_harvest"), in this order, each
## by pick() so a test can walk every choice with NightVariety.fixed(). Every choice is fair: each keeps the three routes open from 0:00
## and each god's proven route (tests/test_broken_harvest_rework.gd, _variety; the gate's seeds 1-3).
##  1. RICH_CHOICES: which granary holds the big store (STOCK[0] / LOAD[0]); the others hold the rest of STOCK / LOAD in turn.
##  2. CREW_CHOICES: how many carters each granary has, 3 or 4 in all. A second carter waits at the door and takes over at once when the first
##     falls or is turned away; he is the granary's carter for every counter too.
##  3. SACK_SPOTS, once for each granary: where by its door the next load is staged (its name is the tour's word for it).
const RICH_CHOICES := [0, 1, 2]
const CREW_CHOICES := [[1, 1, 1], [2, 1, 1], [1, 2, 1], [1, 1, 2]]
const SACK_SPOTS := [
	{"name": "before the door", "offs": [Vector2(-0.3, 0.55), Vector2(0.3, 0.55)]},
	{"name": "left of the door", "offs": [Vector2(-1.1, 0.45), Vector2(-0.7, 0.75)]},
	{"name": "right of the door", "offs": [Vector2(0.7, 0.75), Vector2(1.1, 0.45)]},
]
## The words of the counters (the single-star ones are the base's).
const ROT_BANNER := "THE GRAIN ROTS"
const FALL_BANNER := "THE GRANARY FALLS"
const BURN_DOWN_BANNER := "THE GRANARY BURNS"
const SACKS_BANNER := "THE SACKS ARE GONE"
const SEAL_BANNER := "THE LAW SEALS THE GRANARY"
const LOAD_LOST_BANNER := "THE LOAD IS LOST"
## Powers that make a man sick (C8 spoils the granary) and the ones that act on the staged sacks (why_not).
const SICKENING := ["pestilence", "pale", "walker", "windfall"]
const SACK_KEYS := ["skylift", "windfall", "mirror"]
## The tag's gold for the sacks' pip, drawn smaller than a place.
const SACKS_SIZE := 3.0

## A tool's override (behaviour_check --layout=<i>, Tier 2 gate): the night plays crew_choices[i] with the first granary rich; -1 draws from NightVariety.
static var forced_layout := -1

## The reserve's ledger (QuotaObjective reads it through quota_ledger()).
var ledger := QuotaLedger.new(QUOTA)
## The reserve the crown needs secured: QUOTA, or a Tier 2 night's tuned number (Mission Cards §6.3). Set before _begin by ScaleBook's knobs.
var quota := QUOTA
## The sets of carters a granary each a night draws from: CREW_CHOICES, or a Tier 2 night's four-granary sets (tuned).
var crew_choices: Array = CREW_CHOICES
## The grain each granary holds and the load its carter takes, in the order of `targets`: STOCK / LOAD, or a Tier 2 night's four-granary tables (tuned: the fourth granary has its own).
var stock_table: Array = STOCK
var load_table: Array = LOAD
## Structure -> the staged stack's Decor pieces (untyped: a piece may be freed by Skylift).
var _staged := {}
## Structure -> seconds its grain has rotted (Blight landed); gone once the granary is spoiled.
var _rot := {}
## Structure -> seconds its carter has loaded at the door (waits while he is held off it).
var _loading := {}
## Structure -> the carter who took the load now on the road (the ledger's `cart_<i>`).
var _haul_by := {}
## Structure -> the instance id the load's carter had when he took it (his `_hauling` entry, kept if his body is freed).
var _haul_id := {}
## Structure -> true while a spoiled granary's carter is still to finish a load (or take the last staged one) before he goes home.
var _orphan := {}
## Instance id of an orphan carter held by a NO LEAVING law -> seconds held (the clock of C5 for a load the granary no longer owns).
var _orphan_held := {}
## The night's variety stream (H-B14). Null until _begin draws from NightVariety.of(); a test sets it before setup() to force a layout.
var variety: NightVariety
## What the night drew (H-B14): the rich granary's index, each granary's carters, each granary's sack spot (Structure -> SACK_SPOTS entry).
var rich := 0
var crew_sizes: Array = [1, 1, 1]
var sack_spot := {}

## Mission Talk: the moments and roles of the written words (HarvestScenes).
const TALK_MOMENTS: Array[StringName] = [&"loading", &"watch", &"haul", &"back", &"half_fed", &"fire", &"burnt", &"rot", &"spoiled",
	&"spoiled_twice", &"no_carter", &"new_carter", &"one_keeper"]
const TALK_ROLES: Array[StringName] = [&"carter", &"keeper", &"hauler", &"returner", &"jobless", &"newcarter", &"witness"]
## The real seconds an event stays news (the reaction to it is that old at most), and how near its granary's door a relief carter is "there".
const TALK_NEWS := MissionTalk.REACT_WAIT
const TALK_ARRIVE := 5.0
## Only the talk reads these. What befell a granary, as {"moment", "s", "clock"}; each granary's state at the last step; the carter walking back
## from the Citadel; the granaries whose relief carter has taken no load yet.
var _talk_news: Array[Dictionary] = []
var _talk_seen := {}
var _talk_back := {}
var _talk_relief := {}


func _begin() -> void:
	while grain_at.size() < store_spots.size():  # (the base wants a grain time a granary; the board runs no grain timeline)
		grain_at = grain_at + [grain_at.back()]
	super()
	timeline = null  # no grain schedule: every granary is full from 0:00
	ledger.quota = quota
	if variety == null:
		variety = NightVariety.of(crowd, "spoiled_harvest")
		if forced_layout >= 0:
			variety = NightVariety.fixed([0, forced_layout], crowd._seed if crowd != null else 0, "spoiled_harvest")
	rich = int(variety.pick(RICH_CHOICES))
	crew_sizes = variety.pick(crew_choices)
	for s in targets:
		sack_spot[s] = variety.pick(SACK_SPOTS)
	for i in targets.size():
		var s := targets[i]
		grain[s] = true
		carting.append(s)
		loads[s] = 0  # (the base's last-load warning reads it: nothing here empties a granary)
		var st := stock_of(i)
		var ld := load_of(i)
		ledger.add_source(store_key(i), st - ld, st - ld, s.center())
		ledger.add_source(sacks_key(i), ld, ld)
		_spawn_sacks(s)
		_place_carter(s)


## The grain granary `i` holds at 0:00, and the load its carter takes (a town with more granaries repeats the list); the drawn rich granary
## takes the first entry (H-B14).
func stock_of(i: int) -> int:
	return int(stock_table[posmod(i - rich, stock_table.size())])


func load_of(i: int) -> int:
	return int(load_table[posmod(i - rich, load_table.size())])


## How many carters granary `i` has (H-B14).
func crew_of(i: int) -> int:
	return int(crew_sizes[i % crew_sizes.size()]) if not crew_sizes.is_empty() else CARTERS


## Where granary `s`'s staged pieces lie from its door, and the spot's name (H-B14).
func sack_offs(s: Structure) -> Array:
	return (sack_spot.get(s, SACK_SPOTS[0]) as Dictionary)["offs"]


func sack_spot_name(s: Structure) -> String:
	return (sack_spot.get(s, SACK_SPOTS[0]) as Dictionary)["name"]


func store_key(i: int) -> String:
	return "store_%d" % i


func sacks_key(i: int) -> String:
	return "sacks_%d" % i


func cart_key(i: int) -> String:
	return "cart_%d" % i


func quota_ledger() -> QuotaLedger:
	return ledger


## --- read-only accessors for the wishes (Wish Rework spec §9; WR-7): nothing here changes the night ---

## The three granaries, in the order of `targets` (a copy).
func granaries() -> Array[Structure]:
	var out: Array[Structure] = []
	out.assign(targets)
	return out


## The wishes' focus (Shared Wish Pool): each granary's door, in granary order.
func wish_focus() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for s in granaries():
		out.append(KeepPlaceWish.door_of(s))
	return focus_clean(out)


## The units secured at the Citadel so far, and the units the quota can still reach (the ledger's words).
func secured() -> int:
	return ledger.secured


func attainable() -> int:
	return ledger.attainable()


## Granary `s` has been ruined as a building would be: its rot has begun (Blight landed), or it fell, burned down or rotted. A granary whose
## grain was only stopped (a carter held, sent out, frightened or sick) is not ruined: it stands whole.
func ruined(s: Structure) -> bool:
	return _rot.has(s) or String(spoiled_by.get(s, "")) in ["blight", "fall", "fire"]


## The people this director appointed in its setup(): each granary's carters and watchmen (a wish heard after it never takes one for its
## wisher). Carters and watchmen set down later (a relief carter, a relieving watchman) are not listed.
func appointed() -> Array[Person]:
	var out: Array[Person] = []
	for p: Variant in _busy():
		if is_instance_valid(p) and p is Person and not out.has(p):
			out.append(p as Person)
	return out


## The carter set down at his granary's door at 0:00, as the watchmen are: the lay citizen nearest it not already at work.
func _place_carter(s: Structure) -> void:
	_out_at[s] = 0.0
	_carter_fallen[s] = 0.0
	var crew := _lay_near(doors[s], crew_of(targets.find(s)), _busy())
	carters[s] = crew
	for c in crew:
		_set_down(c, _walkable(doors[s]))


func teardown() -> void:
	for s in targets:
		_clear_sacks(s)
		for c: Variant in carters.get(s, []):
			if _alive(c):
				(c as Person).free_pace(get_instance_id())  # (the town outlives the night: a hauling carter has his own pace back)
		var h: Variant = _haul_by.get(s)
		if _alive(h):
			(h as Person).free_pace(get_instance_id())
	_staged.clear()
	super()


## --- the staged sacks ---

## Where the staged stack lies for granary `s`.
func sacks_at(s: Structure) -> Vector2:
	var offs := sack_offs(s)
	return (doors[s] as Vector2) + (offs[0] as Vector2).lerp(offs[1], 0.5)


## The stack of sacks for granary `s`'s next load stands at its door (Decor goods through the environment, as the town's own are).
func _spawn_sacks(s: Structure) -> void:
	_clear_sacks(s)
	var env: EnvironmentField = town._env
	var pieces := []
	var offs := sack_offs(s)
	for k in SACK_KINDS.size():
		var d := Decor.new().setup(SACK_KINDS[k], (doors[s] as Vector2) + (offs[k] as Vector2), Vector2.ZERO, 11 + k)
		env.add_decor(d)
		town._decor.append(d)
		if town._decor_layer != null:
			town._decor_layer.add_child(d)
		pieces.append(d)
	_staged[s] = pieces


## The staged stack is taken away: its pieces leave the town (a piece Skylift already took is skipped).
func _clear_sacks(s: Structure) -> void:
	var env: EnvironmentField = town._env if is_instance_valid(town) else null
	for d: Variant in _staged.get(s, []):
		if env != null and is_instance_valid(d) and env.decor().has(d):
			env.remove_decor(d as Decor)
	_staged.erase(s)


## Whether granary `s`'s staged stack stands whole: every piece is there and upright.
func sacks_stand(s: Structure) -> bool:
	var env: EnvironmentField = town._env
	var pieces: Array = _staged.get(s, [])
	if pieces.is_empty():
		return false
	for d: Variant in pieces:
		if not is_instance_valid(d) or (d as Decor).down or not env.decor().has(d):
			return false
	return true


## Moves granary `i`'s next load from its store to its sacks, without attainable() dipping (H-B2), and sets the stack out. False when there is
## nothing to stage or a load is staged already.
func _restage(s: Structure) -> bool:
	var i := targets.find(s)
	var n := mini(load_of(i), ledger.units(store_key(i)))
	if n <= 0 or ledger.units(sacks_key(i)) > 0:
		return false
	ledger.fill(sacks_key(i), n)
	ledger.carry(store_key(i), "stage_%d" % i, n)
	ledger.lose_carried("stage_%d" % i)
	_spawn_sacks(s)
	return true


## C4: the staged stack was lifted or crushed: that load only is lost, and the next is staged at once while the store holds grain.
func _sacks_look(s: Structure) -> void:
	var i := targets.find(s)
	if ledger.units(sacks_key(i)) <= 0 or sacks_stand(s):
		return
	_clear_sacks(s)
	_spill(i)
	_loading[s] = 0.0
	rules.banner.emit(SACKS_BANNER)
	_sound(&"msn_rot", doors[s])
	_restage(s)


## The staged load of granary `i` is destroyed for good, the granary going on (H-B2's spill).
func _spill(i: int) -> int:
	var n := ledger.carry(sacks_key(i), "spill_%d" % i, ledger.units(sacks_key(i)))
	ledger.lose_carried("spill_%d" % i)
	return n


## --- the carter ---

## The living carter of `s`, or null.
func carter_of(s: Structure) -> Person:
	for c: Variant in carters.get(s, []):
		if _alive(c):
			return c as Person
	return null


## Whether `s`'s carter has a load on the road (the ledger's word).
func hauling_for(s: Structure) -> bool:
	return ledger.carried_by(cart_key(targets.find(s))) > 0


## Whether carter `p` can work the load now: out of doors, going about his errand or calm. A frightened, confused or whispered carter pauses.
func _working(p: Person) -> bool:
	return not p.inside and (p.mind == Person.Mind.DUTY or p.mind in WarningDirector.RESUMABLE)


## The carter at the door loads for LOAD_TIME (waiting while he is held off it), then takes the sacks and sets out; the next load is staged at once.
func _load_look(s: Structure, delta: float) -> void:
	var i := targets.find(s)
	var c := carter_of(s)
	if c == null or hauling_for(s) or ledger.units(sacks_key(i)) <= 0 or not sacks_stand(s):
		return
	if not _working(c) or c.ground_pos.distance_to(doors[s]) > TAKE_REACH:
		return
	_loading[s] = float(_loading.get(s, 0.0)) + delta
	if float(_loading[s]) < LOAD_TIME:
		return
	_loading[s] = 0.0
	_talk_back.erase(s)
	_talk_relief.erase(s)
	ledger.carry(sacks_key(i), cart_key(i), ledger.units(sacks_key(i)))
	_clear_sacks(s)
	_haul_by[s] = c
	_haul_id[s] = c.get_instance_id()
	_hauling[c.get_instance_id()] = true
	c.hold_pace(get_instance_id(), HAUL_PACE)
	_sound(&"msn_grain", doors[s])
	if not razed(s):
		_restage(s)


## The load reaches the Citadel's gate: secured. A carter killed on the road loses his load only (C9). A spoiled granary's carter goes home when
## his work is done.
func _haul_look(s: Structure) -> void:
	var i := targets.find(s)
	var key := cart_key(i)
	if ledger.carried_by(key) > 0:
		var c: Variant = _haul_by.get(s)
		if not _alive(c):
			_hauling.erase(_haul_id.get(s, 0))
			ledger.lose_carried(key)
			_haul_by.erase(s)
			rules.banner.emit(LOAD_LOST_BANNER)
			_sound(&"msn_rot", citadel_door)
		elif (c as Person).ground_pos.distance_to(citadel_door) <= TAKE_REACH and not (c as Person).inside and _may_deliver(c as Person):
			_hauling.erase((c as Person).get_instance_id())
			(c as Person).free_pace(get_instance_id())
			ledger.secure(key)
			_haul_by.erase(s)
			_talk_back[s] = c
			_sound(&"msn_cart", citadel_door)
	if _orphan.has(s) and not hauling_for(s) and ledger.units(sacks_key(i)) <= 0:
		_dismiss(s)


## Ruling (confused carter at the gate): a carter the god holds blind (confused, whispered) or compelled at the Citadel's gate does not hand his load in
## until he is himself again, as the single-star carter takes and leaves nothing while he is held; a frightened one delivers it (the fright is judged
## by _dropped_look(), which clears it at the gate).
func _may_deliver(p: Person) -> bool:
	return not (p.mind in BLIND or p.mind == Person.Mind.COMPELLED)


## The load of granary `s` is lost with the road under it (a spoiled granary's carter frightened or held by the law): the carter goes home.
func _drop_load(s: Structure, words: String) -> void:
	var i := targets.find(s)
	var c: Variant = _haul_by.get(s)
	rules.banner.emit(words)
	ledger.lose_carried(cart_key(i))
	_haul_by.erase(s)
	if _alive(c):
		_hauling.erase((c as Person).get_instance_id())
		(c as Person).free_pace(get_instance_id())
		if (c as Person).mind == Person.Mind.DUTY:
			crowd.off_duty(c as Person)


## A load the spoiled granary no longer owns is still the carter's to lose to a fright, Blight's ill or the law, like any (the base's drop and hold
## looks skip spoiled granaries). Not at the Citadel's gate: he has delivered.
func _orphan_look(delta: float) -> void:
	var now := {}
	for s: Variant in _orphan.keys():
		var c: Variant = _haul_by.get(s)
		if not hauling_for(s as Structure) or not _alive(c) or (c as Person).inside:
			continue
		var p := c as Person
		if p.ground_pos.distance_to(citadel_door) <= TAKE_REACH:
			continue
		if Walls.outside(p.ground_pos):
			_drop_load(s as Structure, "THE CARTER LEAVES TOWN - THE GRAIN ROTS")
			send_off(p)
		elif p.sick_left > 0.0:
			_drop_load(s as Structure, "THE PLAGUE SPOILS THE GRAIN")
		elif _frightened(p) or p.home_sick:
			_drop_load(s as Structure, DROP_BANNER)
		elif not crowd.laws.is_empty() and crowd.in_law(p, LawZone.NO_LEAVING):
			var id := p.get_instance_id()
			now[id] = float(_orphan_held.get(id, 0.0)) + delta
			if float(now[id]) >= HELD_SPOIL - HELD_SLACK:
				now.erase(id)
				_drop_load(s as Structure, SEAL_BANNER)
	_orphan_held = now


## A spoiled granary's carter has nothing left to carry: he goes home.
func _dismiss(s: Structure) -> void:
	_orphan.erase(s)
	for c: Variant in carters.get(s, []):
		if _alive(c):
			(c as Person).free_pace(get_instance_id())
		if _alive(c) and (c as Person).mind == Person.Mind.DUTY:
			crowd.off_duty(c as Person)
	carters[s] = []


## Every look: a carter off his errand (and not held by the god) is sent for his goal -- the Citadel's gate with a load, the door without. A
## spoiled granary's carter with no load has no errand.
func _orders(s: Structure) -> void:
	var c := carter_of(s)
	_spare_orders(s, c)
	if c == null or not _working(c):
		return
	if _orphan.has(s) and not hauling_for(s) and not _sacks_left(s):
		return
	var goal: Vector2 = citadel_door if hauling_for(s) else (doors[s] as Vector2)
	if _needs_orders(c, goal):
		c.go_duty(goal)


## A granary's second carter (H-B14) waits at its door while the first works, to take over at once; with nothing left to take he has no errand.
func _spare_orders(s: Structure, first: Person) -> void:
	if _orphan.has(s) and not _sacks_left(s):
		return
	for c: Variant in carters.get(s, []):
		if c == first or not _alive(c) or not _working(c as Person):
			continue
		if _needs_orders(c as Person, doors[s]):
			(c as Person).go_duty(doors[s])


## Whether granary `s` still has a staged load a carter can take.
func _sacks_left(s: Structure) -> bool:
	return ledger.units(sacks_key(targets.find(s))) > 0 and sacks_stand(s)


## One step: the night's judging, the leavers, the holds, the rot, then each granary's carter and watch.
func step(delta: float) -> void:
	_clock += delta
	_talk_watch()
	_judge_targets(delta)
	_step_leaving()
	_tick_in -= delta
	var looking := _tick_in <= 0.0
	if looking:
		_tick_in = TICK
	_held_look(delta)
	_dropped_look()
	_rot_look(delta)
	_orphan_look(delta)
	for s in targets:
		_haul_look(s)
		if razed(s):
			if not _orphan.has(s):
				continue
			_sacks_look(s)  # (a fallen granary's staged sacks may still be taken, or lifted)
			_load_look(s, delta)
			if not _sacks_left(s):
				continue
		else:
			_watch(s, delta, looking)
			_sacks_look(s)
			_load_look(s, delta)
		if carter_of(s) != null:
			_carter_fallen[s] = 0.0
		else:
			_carter_fallen[s] = float(_carter_fallen.get(s, 0.0)) + delta
			if looking and float(_carter_fallen[s]) >= RELIEF_AFTER:
				_send_carter(s)
				_talk_relief[s] = true
				_loading[s] = 0.0
				rules.banner.emit("A NEW CARTER SETS OUT")
	if not looking:
		return
	_seize_look()
	for s in targets:
		if razed(s):
			continue
		_out_look(s)
		if not razed(s):
			_sick_look(s)
	for s in targets:
		_orders(s)


## --- Mission Talk ---

func talk_rows() -> Array:
	return HarvestScenes.ROWS


## Mission Talk: who is who tonight and which of TALK_MOMENTS are true now. Read only; MissionTalk adds its own moments.
func talk_cast(cast: TalkCast) -> void:
	if targets.is_empty():
		return
	cast.near[&"witness"] = citadel_door
	for s in targets:
		if not razed(s):
			cast.places.append(doors[s])
	_talk_watchers(cast)
	_talk_carters(cast)
	_talk_haulers(cast)
	_talk_grain(cast)
	_talk_street(cast)


## The watchmen on guard. While something that befell a granary is news, only its own speak; after a spoiling, its watchmen are the jobless.
func _talk_watchers(cast: TalkCast) -> void:
	var standing: Array[Structure] = []
	for s in targets:
		if razed(s):
			continue
		standing.append(s)
		var n := guards(s).size()
		if n >= WATCHMEN:
			cast.now[&"watch"] = true
		elif n == 1:
			cast.now[&"one_keeper"] = true
		if carter_of(s) == null:
			cast.now[&"no_carter"] = true
	var hit := _talk_latest([&"fire", &"after_fire", &"rot", &"one_keeper", &"no_carter"], standing)
	for s: Structure in (hit if not hit.is_empty() else standing):
		_talk_put(cast, &"keeper", guards(s))
	var fallen := targets.filter(razed)
	var last := -1.0
	for s: Structure in fallen:
		last = maxf(last, spoiled_at[targets.find(s)])
	for s: Structure in fallen:
		if not _talk_fresh(last) or spoiled_at[targets.find(s)] == last:
			_talk_put(cast, &"jobless", watchmen(s))


## The carter loading at each door; while a rot is news, the carter at that door, loading or not. And a relief carter come to his granary.
func _talk_carters(cast: TalkCast) -> void:
	var rotting: Array[Structure] = []
	for s: Variant in _rot.keys():
		rotting.append(s)
	var hit := _talk_latest([&"rot"], rotting)
	for s in targets:
		var c := carter_of(s)
		if c == null or hauling_for(s) or not _talk_there(c):
			continue
		var from := c.ground_pos.distance_to(doors[s])
		var at_door := from <= TAKE_REACH and _working(c)
		var loads_now := at_door and float(_loading.get(s, 0.0)) > 0.0 and ledger.units(sacks_key(targets.find(s))) > 0 and not razed(s)
		if loads_now:
			cast.now[&"loading"] = true
		if hit.has(s) and at_door or hit.is_empty() and loads_now:
			cast.put(&"carter", c)
		if _talk_relief.has(s) and from <= TALK_ARRIVE and not razed(s):
			cast.now[&"new_carter"] = true
			cast.put(&"newcarter", c)


## The carters on the road: with a load, and on the way back from the Citadel. While a second spoiling is news and more than one granary still
## stands, no hauler speaks: none of them is "hauling the last of it".
func _talk_haulers(cast: TalkCast) -> void:
	var newest := -1.0
	for at in spoiled_at:
		newest = maxf(newest, at)
	var mute := razed_count() >= 2 and targets.size() - razed_count() > 1 and _talk_fresh(newest)
	for s in targets:
		var c: Variant = _haul_by.get(s)
		if hauling_for(s) and _talk_there(c) and _working(c as Person):
			cast.now[&"haul"] = true
			if not mute:
				cast.put(&"hauler", c)
		var b: Variant = _talk_back.get(s)
		if not hauling_for(s) and (carters.get(s, []) as Array).has(b) and _talk_there(b) and _working(b as Person) \
				and (b as Person).ground_pos.distance_to(doors[s]) > TAKE_REACH:
			cast.now[&"back"] = true
			cast.put(&"returner", b)


func _talk_grain(cast: TalkCast) -> void:
	if ledger.secured * 2 >= ledger.quota:
		cast.now[&"half_fed"] = true
	if razed_count() >= 1:
		cast.now[&"spoiled"] = true
	if razed_count() >= 2:
		cast.now[&"spoiled_twice"] = true
	for s in targets:
		if String(spoiled_by.get(s, "")) == "fire":
			cast.now[&"burnt"] = true
		if razed(s):
			continue
		if burning(s):
			cast.now[&"fire"] = true
		if _rot.has(s):
			cast.now[&"rot"] = true


## Where a scene of bystanders alone is sought: by a burning granary, else by the one just spoiled, else at any granary's door or the Temple's;
## of several, the one nearest the eye.
func _talk_street(cast: TalkCast) -> void:
	var spots: Array[Vector2] = []
	for s in targets:
		if not razed(s) and burning(s):
			spots.append(doors[s])
	if spots.is_empty():
		for s in targets:
			if razed(s) and _talk_fresh(spoiled_at[targets.find(s)]):
				spots.append(doors[s])
	if spots.is_empty():
		for s in targets:
			spots.append(doors[s])
		var temple := Places.rect(&"temple")
		spots.append(Vector2(temple.get_center().x, temple.end.y + 0.6))
	var best := spots[0]
	if cast.eye != Vector2.INF:
		for spot in spots:
			if spot.distance_squared_to(cast.eye) < best.distance_squared_to(cast.eye):
				best = spot
	cast.near[&"bystander"] = best


## Of `among`, the granaries of the newest news of one of `moments`; none when nothing of it is news.
func _talk_latest(moments: Array[StringName], among: Array[Structure]) -> Array[Structure]:
	var out: Array[Structure] = []
	var newest := -1.0
	for news in _talk_news:
		if not news.moment in moments or not among.has(news.s) or not _talk_fresh(news.clock) or float(news.clock) < newest:
			continue
		if float(news.clock) > newest:
			out.clear()
			newest = news.clock
		out.append(news.s)
	return out


func _talk_fresh(at: float) -> bool:
	return at >= 0.0 and _clock - at <= mission_delta(TALK_NEWS)


## Notes for the talk what has just befallen each granary: a fire and its end, a rot, a watchman or the carters missing.
func _talk_watch() -> void:
	for s in targets:
		if razed(s):
			continue
		var was: Dictionary = _talk_seen.get(s, {})
		var now := {"fire": burning(s), "rot": _rot.has(s), "guards": guards(s).size(), "carter": carter_of(s) != null}
		_talk_seen[s] = now
		if was.is_empty():
			continue
		if now.fire != was.fire:
			_talk_note(&"fire" if now.fire else &"after_fire", s)
		if now.rot and not was.rot:
			_talk_note(&"rot", s)
		if now.guards == 1 and was.guards >= WATCHMEN:
			_talk_note(&"one_keeper", s)
		if was.carter and not now.carter:
			_talk_note(&"no_carter", s)


func _talk_note(moment: StringName, s: Structure) -> void:
	_talk_news.append({"moment": moment, "s": s, "clock": _clock})


## C8: a sick carter -- sick (Pestilence) or sent home sick (Blight's ill) -- with no watchman of his granary on guard spoils it. With one on
## guard (H-B11) the watch turns the cart away: he goes home, any load he carries is lost like a kill (C9), and a relief comes RELIEF_AFTER later.
func _sick_look(s: Structure) -> void:
	for c: Variant in carters.get(s, []):
		if not _alive(c) or (c as Person).inside or ((c as Person).sick_left <= 0.0 and not (c as Person).home_sick):
			continue
		if guarding(s):
			var p := c as Person
			rules.banner.emit("THE WATCH TURNS THE SICK CART AWAY")
			_sound(&"msn_cart", p.ground_pos)
			if hauling_for(s):
				_hauling.erase(_haul_id.get(s, 0))
				ledger.lose_carried(cart_key(targets.find(s)))
				_haul_by.erase(s)
				rules.banner.emit(LOAD_LOST_BANNER)
			p.free_pace(get_instance_id())
			if p.mind == Person.Mind.DUTY:
				crowd.off_duty(p)
			carters[s] = []
			_loading[s] = 0.0
			continue
		rules.banner.emit("THE PLAGUE SPOILS THE GRAIN")
		_sound(&"msn_rot", s.center())
		_spoil(s, "plague")
		return


## M2: a carter taken off the map by any way spoils his granary (the base) and the player is told; an orphan's load goes with him.
func _on_left(p: Person) -> void:
	for s in targets:
		for c: Variant in carters.get(s, []):
			if c != p:
				continue
			if razed(s):
				if hauling_for(s) and _haul_by.get(s) == p:
					_drop_load(s, "THE CARTER LEAVES TOWN - THE GRAIN ROTS")
			else:
				rules.banner.emit("THE CARTER LEAVES TOWN - THE GRAIN ROTS")
				_spoil(s, "out")
			return


## Ruling (sheltering carter): the base clears a frightened carter's load at the gate as delivered; one who is indoors then (sheltering in the
## Citadel) has not secured it, so his haul stays under C7 (the fright rule) until he does.
func _dropped_look() -> void:
	for s in targets:
		if hauling_for(s) and _haul_id.has(s):
			_hauling[_haul_id[s]] = true
	super()


## C5's words.
func _held_words() -> String:
	return SEAL_BANNER


## --- rot, fall, burn: how a granary is spoiled, and what it costs ---

## Blight rots any granary not yet spoiled, whatever its watch (T1-R7), and not one already rotting. Only reads.
func blight_takes(at: Vector2) -> bool:
	var i := _blight_granary(at)
	return i >= 0 and not _rot.has(targets[i])


## Blight landed (C1): the grain begins to rot, ROT seconds to spoil it. The watchmen cannot stop it.
func blighted(at: Vector2) -> bool:
	var i := _blight_granary(at)
	_blight_said = _blight_words_now(at)
	if not blight_takes(at):
		return false
	_rot[targets[i]] = 0.0
	return true


func _blight_words_now(at: Vector2) -> String:
	var i := _blight_granary(at)
	if i < 0:
		return ""
	return "IT IS ROTTING ALREADY" if _rot.has(targets[i]) else "BLIGHT - THE GRAIN ROTS"


## Seconds of rot left on granary `s` (ROT while none is running). Only reads.
func rot_left(s: Structure) -> float:
	return maxf(ROT - float(_rot[s]), 0.0) if _rot.has(s) else ROT


func _rot_look(delta: float) -> void:
	for s: Variant in _rot.keys():
		if razed(s as Structure):
			_rot.erase(s)
			continue
		_rot[s] = float(_rot[s]) + delta
		if float(_rot[s]) >= ROT:
			_rot.erase(s)
			_spoil(s as Structure, "blight")


## A granary is spoiled (C1-C8): the ledger takes what the way of it costs, the carter keeps or loses his load, the watchmen go home.
func _on_razed(s: Structure) -> void:
	if not spoiled_by.has(s):
		spoiled_by[s] = "fall" if not is_instance_valid(s) or s.destroyed else "fire"
	var how: String = spoiled_by[s]
	var i := targets.find(s)
	spoiled_at[i] = _clock
	_rot.erase(s)
	ledger.lose_source(store_key(i))
	match how:
		"fall":
			rules.banner.emit(FALL_BANNER)
			_orphan[s] = true  # the staged sacks stand: the carter may still take them
		"blight", "fire":
			rules.banner.emit(ROT_BANNER if how == "blight" else BURN_DOWN_BANNER)
			_lose_sacks(s, i)
			_orphan[s] = true  # a load he has taken is his
		_:
			_lose_sacks(s, i)
			ledger.lose_carried(cart_key(i))
			_haul_by.erase(s)
	for c: Variant in carters.get(s, []):
		if _alive(c):
			var p := c as Person
			if not _orphan.has(s):
				p.free_pace(get_instance_id())
				_hauling.erase(p.get_instance_id())
				if p.mind == Person.Mind.DUTY:
					crowd.off_duty(p)
	if not _orphan.has(s):
		carters[s] = []
	for w: Watch in watch_posts.get(s, []):
		_release(w)
	_loading[s] = 0.0
	_haul_look(s)


## The staged sacks of granary `i` go with it (the stack leaves the town).
func _lose_sacks(s: Structure, i: int) -> void:
	_clear_sacks(s)
	ledger.lose_source(sacks_key(i))


## --- tags, phases, text, report ---

func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	for i in targets.size():
		var s := targets[i]
		if razed(s) or not is_instance_valid(s):
			continue
		var held := ledger.units(store_key(i)) + ledger.units(sacks_key(i))
		var ring := clampf(float(held) / float(stock_of(i)), 0.0, 1.0)
		var t: MapTag
		if burning(s):
			t = MapTag.place(s.center(), MARK_BURNING, "GRANARY - BURNING %d" % ceili(maxf(spoil_seconds - burned(s), 0.0)), s.height, true)
		elif _rot.has(s):
			t = MapTag.place(s.center(), MARK_BURNING, "GRANARY - ROTS %d" % ceili(rot_left(s)), s.height, true)
		else:
			t = MapTag.place(s.center(), MARK_TARGET, "GRANARY - %d" % held, s.height, true)
		t.ring = ring * (rot_left(s) / ROT if _rot.has(s) else 1.0)
		out.append(t)
	for i in targets.size():
		var s := targets[i]
		if ledger.units(sacks_key(i)) > 0 and _staged.has(s) and (not razed(s) or _orphan.has(s)):
			var pip := MapTag.place(sacks_at(s), MARK_TARGET, "SACKS %d" % ledger.units(sacks_key(i)), 0.0, false)
			pip.size = SACKS_SIZE
			out.append(pip)
	for s in targets:
		if razed(s):
			continue
		for w: Watch in watch_posts[s]:
			if not _alive(w.man) or (w.man as Person).inside:
				continue
			var p := w.man as Person
			if _on_guard(s, w):
				out.append(MapTag.person(p, MARK_WATCHED, "WATCHMAN"))
			else:
				out.append(MapTag.pip(p, MARK_WATCHED))
	for i in targets.size():
		var s := targets[i]
		if razed(s) and not _orphan.has(s):
			continue
		var carried := ledger.carried_by(cart_key(i))
		var label := "CARTER - %d" % carried if carried > 0 else "CARTER"
		if carried <= 0 and float(_loading.get(s, 0.0)) > 0.0 and ledger.units(sacks_key(i)) > 0:
			label = "LOADING %d" % ceili(maxf(LOAD_TIME - float(_loading[s]), 0.0))  # (H-B12: the clock the Skylift and the seal race)
		for c: Variant in carters.get(s, []):
			if _alive(c) and not (c as Person).inside:
				out.append(MapTag.person((c as Person), MARK_CARTER, label, true))
	return out


## The loss warning: a carter hauling the load that makes the reserve secured. Only reads.
func threats() -> Array[Dictionary]:
	var out := super()
	if ledger.secured + ledger.carried() < ledger.quota:
		return out
	for i in targets.size():
		var c: Variant = _haul_by.get(targets[i])
		if ledger.carried_by(cart_key(i)) > 0 and _alive(c):
			var eta := walk_left(c as Person, citadel_door) * mission_delta(1.0)
			out.append(NightThreat.make(StringName("reserve_%d" % i), "THE RESERVE IS SECURED", "STOP THE CARTER", eta, (c as Person).ground_pos))
	return out


## The night is lost through the ledger; the base's reason is the emptied granary, which cannot happen here.
func lost_reason() -> String:
	return ""


## The hint's phase: "alight" while a granary burns with no watchman on guard, "watched" while one burns under a watchman's eye, "carrying" while a
## load is on the road, else "stores". ("alight", not the single-star "burning": the text files may not reuse a single-star key, H-B7.) Only reads.
func hint_phase() -> String:
	var phase := ""
	for s in targets:
		if razed(s) or not burning(s):
			continue
		if not guarding(s):
			return "alight"
		phase = "watched"
	if phase != "":
		return phase
	return "carrying" if _road_decides() else "stores"


## H-B10: the road decides the night: a load on it would make the reserve (as threats() reads it), or no granary is left to act on.
func _road_decides() -> bool:
	if ledger.carried() <= 0:
		return false
	return ledger.secured + ledger.carried() >= ledger.quota or razed_count() >= targets.size()


func hint_phases() -> PackedStringArray:
	return PackedStringArray(["stores", "watched", "alight", "carrying"])


## The task line's and the hint's count: in "alight", the seconds the soonest burning granary has left (the `{n}` and the "s" counter), else 0. Only reads.
func step_seconds() -> float:
	if hint_phase() != "alight":
		return 0.0
	var left := INF
	for s in targets:
		if not razed(s) and burning(s) and not guarding(s):
			left = minf(left, maxf(spoil_seconds - burned(s), 0.0))
	return left if left != INF else 0.0


func hint_seconds() -> float:
	return step_seconds()


## Mission clarity (design §6): why a cast that reaches a granary, its sacks or its carter does not count; "" when it counts or reaches none.
##  - Burn on a granary a watchman guards: `THEIR WATCH BEATS IT OUT`.
##  - Kill on a carter with a load on the road: `THE LOAD IS LOST, NOT THE GRANARY`; kill or fright on one with no load yet: `HE CARRIES NOTHING YET`.
##  - Lead, confuse or hold on a carter: `HE STOPS, BUT TAKES IT ON` (time only).
##  - Skylift or Windfall at a door whose sacks are not there: `THE SACKS ARE ALREADY GONE`.
## A power that banishes or seals counts on a carter (out of the walls, the law's six seconds), and a cast that may kill a man of the granary's watch
## is left alone (I6: the kill may have counted). Rot says nothing: BlightFx puts its own words up. Only reads, draws no RNG.
func why_not(key: String, at: Vector2) -> String:
	var verbs := MissionVerbs.verbs_of(key)
	if "hold" in verbs and key == "belllies":
		return ""  # silent in every mode: in guard mode it may seize the cart (H4), and why_not() cannot see the mode
	for i in targets.size():
		var s := targets[i]
		if not is_instance_valid(s):
			continue
		var men := _men_of(s)
		if "burn" in verbs and _reached(key, at, s) and guarding(s):
			return "" if _kills_near(key, at, men) else "THEIR WATCH BEATS IT OUT"
		if ("banish" in verbs or "lure" in verbs or "strike" in verbs) and sacks_stand(s) and _cast_reaches(key, at, sacks_at(s)):
			return ""  # a lift, a Windfall or a stone takes the staged sacks: it counts
		# A cast that also reaches the granary and counts (a fire nobody beats out, a blow, rot) says nothing about its carter.
		var hits_granary := _reached(key, at, s) and (("burn" in verbs and not guarding(s)) or "strike" in verbs or "rot" in verbs)
		var near_carter := false
		for c: Variant in carters.get(s, []):
			if not _alive(c) or (c as Person).inside:
				continue
			var p := c as Person
			if not _cast_reaches(key, at, p.ground_pos):
				continue
			near_carter = true
			if razed(s):
				return ""  # a spoiled granary's orphan carter: his last sacks may still be lost to it, so say nothing
			if hits_granary or "banish" in verbs or "seal" in verbs or key in SICKENING or p.sick_left > 0.0 or p.home_sick:
				return ""  # it counts: the granary, out of the walls, the law's six seconds, or sickness (C8)
			var watch := men.filter(func(m: Variant) -> bool: return m != c and _kills_near(key, at, [m]))
			if not watch.is_empty():
				return ""
			var loaded := ledger.carried_by(cart_key(i)) > 0
			if "kill" in verbs and _may_kill(key, at, p.ground_pos):
				return "THE LOAD IS LOST, NOT THE GRANARY" if loaded else "HE CARRIES NOTHING YET"
			if "scare" in verbs and not loaded:
				return "HE CARRIES NOTHING YET"
			if loaded and "scare" in verbs:
				return ""  # a frightened carter drops his load: the granary's grain is lost
			for v in ["lead", "confuse", "hold"]:
				if v in verbs:
					return "HE STOPS, BUT TAKES IT ON"
		if not near_carter and key in SACK_KEYS and ledger.units(sacks_key(i)) <= 0 and not sacks_stand(s) and _cast_reaches(key, at, sacks_at(s)) 				and not _kills_near(key, at, men):
			return "THE SACKS ARE ALREADY GONE"
	return ""


func tour() -> Array:
	var out := []
	for i in targets.size():
		var two := crew_of(i) > 1
		out.append([doors[targets[i]], "The %s granary. It holds %d of the crown's grain; %s %d at a time, from the sacks %s. Its watchmen put out fires, never the rot." % [
			store_names[i], stock_of(i), "its carter (a second waits by the door) takes" if two else "its carter takes", load_of(i), sack_spot_name(targets[i])]])
	if citadel_door != Vector2.INF:
		out.append([citadel_door, "The Citadel. Carts bring the grain here, and the crown needs %d of it secured. Spoil enough of it first." % quota])
	return out


func report() -> Dictionary:
	return {"spoiled": razed_count(), "emptied": false, "secured": ledger.secured, "attainable": ledger.attainable()}


## Where an info card's picture looks (Mission Info Panel): "granary:<i>", "sacks:<i>" (granary i's staged load), "carter:<i>" (its carter, if out of
## doors) and "watchman:<i>" (a watchman of its, out of doors). Colours as the tags': gold, blue, red.
func info_spot(key: String) -> Dictionary:
	var kind := key.get_slice(":", 0)
	var i := int(key.get_slice(":", 1)) if key.contains(":") else -1
	if i < 0 or i >= targets.size() or not kind in ["granary", "sacks", "carter", "watchman"]:
		return super(key)
	var s := targets[i]
	match kind:
		"granary":
			if is_instance_valid(s) and not razed(s):
				return {"at": s.center(), "people": [], "color": MARK_BURNING if burning(s) or _rot.has(s) else MARK_TARGET}
		"sacks":
			if ledger.units(sacks_key(i)) > 0 and _staged.has(s) and (not razed(s) or _orphan.has(s)):
				return {"at": sacks_at(s), "people": [], "color": MARK_TARGET}
		"carter":
			if not razed(s) or _orphan.has(s):
				for c: Variant in carters.get(s, []):
					if _alive(c) and not (c as Person).inside:
						return {"at": (c as Person).ground_pos, "people": [c], "color": MARK_CARTER}
		"watchman":
			if not razed(s):
				for w: Watch in watch_posts[s]:
					if _alive(w.man) and not (w.man as Person).inside:
						return {"at": (w.man as Person).ground_pos, "people": [w.man], "color": MARK_WATCHED}
	return {}
