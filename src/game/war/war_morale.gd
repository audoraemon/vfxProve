class_name WarMorale
extends RefCounted
## Both hosts' morale on the War Field (Crusade War spec 6.2, CW12, CW28). Pure arithmetic, no node, no RNG, no regeneration.
##
## Each side starts at 100. A death takes an even share of what breaks that side: a crusader's death is 100 / (THEIRS_BREAK x C) (the
## spec's "60 / C": killing 60% of the host breaks it on its own), a militia death 100 / (OURS_BREAK x H) (all of ours). The fixed
## blows (bearer, priest, Prophet, ram, gate, Champion, a god's kill) are in points. A fleeing figure counts half a death while he
## runs and gives it back when he rallies. 0 = routed.

const START := 100.0
## The Great Host (Crusade War 4): the share of a host that breaks it. A death is an even share of that, over the whole host (fighters and ranks).
const THEIRS_BREAK := 0.35
## Z1 (after the wrap): 0.8, was 0.6. Halcyon's overhang now goes round our line's ends, and at the ford our host broke at 110-170 s while the god held Halcyon's spirit
## at its floor (it could not break then before 168 s, when wave 3 was on the field); with 0.8 it stands to the Champion.
## Battle Line (Task 10): 1.0. Our whole host stands before the gate from the start and its men fall from 90 s on: at 0.8 it broke too soon in 27 of the 219 battles a god played. So a death is a
## man's share and no more. With the foot and the Prophet gone the archers on the wall hold out as long as they live while points are left (what the god's kills gave back): up to 17 s in the gate's
## battles without a god, up to 41 s with one, who can still win from there. With less than a point left our host is routed (OURS_EMPTY).
const OURS_BREAK := 1.0
const BEARER := 4.0
const PRIEST := 2.0
const PROPHET := 25.0
const RAM_WRECKED := 8.0
const GATE_BLOW := 3.0
## Crusade War 2 (CW2-19, CW2-20): the siege tower docking shakes our host; the tower and the catapult wrecked shake Halcyon's.
const TOWER_SHOCK := 10.0
const TOWER_WRECKED := 6.0
const CATAPULT_WRECKED := 4.0
## Seeing a whole squad defect to the god breaks Halcyon's spirit, on top of the fled count (CW-W9c).
const DEFECTION_SHOCK := 10.0
## The Champion felled is a great blow to Halcyon's spirit, never a win by itself (CW-P18).
const CHAMPION_FELLED := 40.0
## The Champion within 6 of our line costs this much a second.
const CHAMPION_PER_SECOND := 0.5
## A crusader killed by a god power within 10 of our host gives this back (capped at START).
const GOD_KILL_GIVES := 0.5
## One cast of a power takes at most this much from Halcyon's spirit by its deaths, and gives our host at most GOD_KILL_CAP by its kills near it (a hundred ranks fall to one cast: the god's mercy
## does not decide the battle). Deaths with no cast to name (a blade, a bolt, a stone) are never capped.
## Z1: 25 and 10, were 15 and 5. A breath in the amber that chokes sixty took 15 and left Halcyon standing at the Champion's hour.
const CAST_CAP := 25.0
const GOD_KILL_CAP := 10.0
const WAVER_AT := 40.0
const BREAK_AT := 20.0
const WAVER_WORDS := "OUR HOST WAVERS"
const BREAK_WORDS := "OUR HOST WILL BREAK"
## A bar this low is empty (float dust).
const EMPTY := 0.01
## The climax (2026-12-28): from the start of the battle Halcyon's spirit cannot fall below LOCK_FLOOR; once his knights strike our line (CrusadeDirector asks WarLastCharge) the lock opens, and the floor
## falls evenly to nothing in LOCK_OPENS_IN seconds, so no single power ends the battle the moment they arrive.
const LOCK_FLOOR := 20.0
const LOCK_OPENS_IN := 15.0
## Ours is empty below one whole point (Ruling BL-45): the war bar rounds up, so its last word is 1 %, and a host with less than that has nothing left the player can read.
const OURS_EMPTY := 1.0

## Lab only (never merged): --climax=<lock floor>,<opens in>,<call spirit>,<after second>,<owed share>.
static var lab := _lab()
static func _lab() -> Array:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--climax="):
			return Array(a.trim_prefix("--climax=").split(",")).map(func(x: String) -> float: return float(x))
	return [LOCK_FLOOR, LOCK_OPENS_IN, 50.0, 8.0, 1.0, 1.0]

var ours := START
var theirs := START
## Halcyon's spirit cannot fall below this: LOCK_FLOOR from lock() on, falling to 0 after open_lock().
var theirs_floor := 0.0
## What the lock held back of the Champion's fall: taken as it opens. (Only his fall is owed; any other loss under the lock is cut.)
var owed := 0.0
## Seconds Halcyon's spirit has stood at the shut lock (the bar does not move): the gate measures it.
var held := 0.0
var _opening := false
## What one death takes from each side, set by setup().
var per_crusader := 0.0
var per_militia := 0.0
## What each cast has taken so far (cast number -> points of death, points of gift), made by `cast_began`.
var _cast_taken := {}
var _cast_gave := {}


## The sizes of the two hosts: `host` of ours, `crusade` of theirs (at least 1 each, so a bar can always break).
func setup(host: int, crusade: int) -> WarMorale:
	ours = START
	theirs = START
	per_crusader = START / (THEIRS_BREAK * float(maxi(crusade, 1)))
	per_militia = START / (OURS_BREAK * float(maxi(host, 1)))
	theirs_floor = 0.0
	owed = 0.0
	held = 0.0
	_opening = false
	_cast_taken.clear()
	_cast_gave.clear()
	return self


## Halcyon's spirit holds at LOCK_FLOOR from now on.
func lock() -> void:
	theirs_floor = float(lab[0])
	owed = 0.0
	_opening = false


## The lock gives way from now on (step); a second call changes nothing.
func open_lock() -> void:
	_opening = true


## Whether Halcyon's spirit cannot reach nothing now.
func locked() -> bool:
	return theirs_floor > EMPTY


## Cast number `cast_no` begins: its tallies start at nothing.
func cast_began(cast_no: int) -> void:
	_cast_taken.erase(cast_no)
	_cast_gave.erase(cast_no)


## A crusader died. `cast` is the number of the power cast that killed him (0: a blade, a bolt, a stone, nothing to cap): one cast's deaths take at most CAST_CAP between them.
func crusader_died(cast := 0) -> void:
	if cast <= 0:
		_theirs(per_crusader)
		return
	var taken: float = _cast_taken.get(cast, 0.0)
	var by := minf(per_crusader, CAST_CAP - taken)
	if by <= 0.0:
		return
	_cast_taken[cast] = taken + by
	_theirs(by)


func militia_died() -> void:
	_ours(per_militia)


func bearer_fell() -> void:
	_theirs(BEARER)


func priest_fell() -> void:
	_theirs(PRIEST)


func prophet_fell() -> void:
	_ours(PROPHET)


func ram_wrecked() -> void:
	_theirs(RAM_WRECKED)


func tower_docked() -> void:
	_ours(TOWER_SHOCK)


func tower_wrecked() -> void:
	_theirs(TOWER_WRECKED)


func catapult_wrecked() -> void:
	_theirs(CATAPULT_WRECKED)


func defection() -> void:
	_theirs(DEFECTION_SHOCK)


func champion_felled() -> void:
	_theirs(CHAMPION_FELLED, 1.0)


func gate_struck() -> void:
	_ours(GATE_BLOW)


## The Champion stands within 6 of our line for `delta` seconds.
func champion_near(delta: float) -> void:
	_ours(CHAMPION_PER_SECOND * delta)


## A crusader killed by a god power within 10 of our host: the host sees its god fight beside it.
func god_kill_near_host(cast := 0) -> void:
	if cast > 0:
		var gave: float = _cast_gave.get(cast, 0.0)
		if gave + GOD_KILL_GIVES > GOD_KILL_CAP + 0.0001:
			return
		_cast_gave[cast] = gave + GOD_KILL_GIVES
	ours = minf(ours + GOD_KILL_GIVES, START)


## `n` figures start to flee (half a death each); `our_side` for the militia's own.
func fled(n: int, our_side := false) -> void:
	if our_side:
		_ours(0.5 * per_militia * float(n))
	else:
		_theirs(0.5 * per_crusader * float(n))


## `n` figures rallied: the half death comes back.
func rallied(n: int, our_side := false) -> void:
	if our_side:
		ours = minf(ours + 0.5 * per_militia * float(n), START)
	else:
		theirs = minf(theirs + 0.5 * per_crusader * float(n), START)


## Nothing regenerates (CW12: no waiting game). A lock that opens gives way by `delta`, and what is owed is taken down to where it holds now.
func step(delta: float) -> void:
	if not _opening:
		if locked() and theirs <= theirs_floor + EMPTY and owed >= theirs_floor:  # (nothing left to win before the knights come)
			held += delta
		return
	theirs_floor = maxf(theirs_floor - float(lab[0]) / float(lab[1]) * delta, 0.0)
	if not locked():
		theirs_floor = 0.0
		_opening = false
	if owed > 0.0:
		var by := clampf(theirs - theirs_floor, 0.0, owed)
		theirs -= by
		owed = owed - by if locked() else 0.0


func routed_theirs() -> bool:
	return theirs <= EMPTY


func routed_ours() -> bool:
	return ours < OURS_EMPTY


## The words for our host's morale now: "" above WAVER_AT, then WAVER_WORDS, then BREAK_WORDS at BREAK_AT. The director repeats them every 10 s.
func warning() -> String:
	if ours <= BREAK_AT:
		return BREAK_WORDS
	if ours <= WAVER_AT:
		return WAVER_WORDS
	return ""


func _ours(by: float) -> void:
	ours = maxf(ours - by, 0.0)


func _theirs(by: float, share := float(lab[4])) -> void:
	var was := theirs
	theirs = maxf(theirs - by, minf(theirs, theirs_floor))  # (the floor stops a fall; it never lifts the bar)
	if locked():
		owed += (by - (was - theirs)) * share
