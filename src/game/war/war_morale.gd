class_name WarMorale
extends RefCounted
## Both hosts' morale on the War Field (Crusade War spec 6.2, CW12, CW28). Pure arithmetic, no node, no RNG, no regeneration.
##
## Each side starts at 100. A death takes an even share of what breaks that side: a crusader's death is 100 / (THEIRS_BREAK x C) (the
## spec's "60 / C": killing 60% of the host breaks it on its own), a militia death 100 / (OURS_BREAK x H) (70% of ours). The fixed
## blows (bearer, priest, Prophet, ram, gate, Champion, a god's kill) are in points. A fleeing figure counts half a death while he
## runs and gives it back when he rallies. 0 = routed.

const START := 100.0
const THEIRS_BREAK := 1.0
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
const WAVER_AT := 40.0
const BREAK_AT := 20.0
const WAVER_WORDS := "OUR HOST WAVERS"
const BREAK_WORDS := "OUR HOST WILL BREAK"
## A bar this low is empty (float dust).
const EMPTY := 0.01

var ours := START
var theirs := START
## Halcyon's spirit cannot fall below this (CW-P21: 1 until wave 3 is on the field, so nothing breaks it before the Champion arrives; 0 after).
var theirs_floor := 0.0
## What one death takes from each side, set by setup().
var per_crusader := 0.0
var per_militia := 0.0


## The sizes of the two hosts: `host` of ours, `crusade` of theirs (at least 1 each, so a bar can always break).
func setup(host: int, crusade: int) -> WarMorale:
	ours = START
	theirs = START
	per_crusader = START / (THEIRS_BREAK * float(maxi(crusade, 1)))
	per_militia = START / (OURS_BREAK * float(maxi(host, 1)))
	return self


func crusader_died() -> void:
	_theirs(per_crusader)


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
	_theirs(CHAMPION_FELLED)


func gate_struck() -> void:
	_ours(GATE_BLOW)


## The Champion stands within 6 of our line for `delta` seconds.
func champion_near(delta: float) -> void:
	_ours(CHAMPION_PER_SECOND * delta)


## A crusader killed by a god power within 10 of our host: the host sees its god fight beside it.
func god_kill_near_host() -> void:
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


## Nothing regenerates (CW12: no waiting game).
func step(_delta: float) -> void:
	pass


func routed_theirs() -> bool:
	return theirs <= EMPTY


func routed_ours() -> bool:
	return ours <= EMPTY


## The words for our host's morale now: "" above WAVER_AT, then WAVER_WORDS, then BREAK_WORDS at BREAK_AT. The director repeats them every 10 s.
func warning() -> String:
	if ours <= BREAK_AT:
		return BREAK_WORDS
	if ours <= WAVER_AT:
		return WAVER_WORDS
	return ""


func _ours(by: float) -> void:
	ours = maxf(ours - by, 0.0)


func _theirs(by: float) -> void:
	theirs = maxf(theirs - by, theirs_floor)
