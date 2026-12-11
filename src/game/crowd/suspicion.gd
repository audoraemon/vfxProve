class_name Suspicion
extends RefCounted
## How strange the town finds this night (Town Suspicion). One value, 0..100: witnessed casts that look like weather or
## accident raise it, more when they repeat or differ, and it fades while the town is left in peace. At 100, or when
## something unnatural is seen, the town KNOWS a god is here (a latch). No randomness: the same run gives the same value.

## The value or the state moved.
signal changed
## The value passed UNEASY_AT on its way up (once per rise).
signal uneasy
## The town came to know, once, with the reason.
signal became_known(reason: String)

## A power no weather explains: the town knows at once.
const UNNATURAL := &"unnatural"
## A power with no look at all: it proves nothing.
const NONE := &""
## An unnatural power heard but not seen: a strange noise, no proof (Suspicion Calm, 2026-11-29).
const NOISE := &"noise"
## What a first sign of each natural look adds (wary 1.0, nothing else in memory).
const BASE := {&"lightning": 20.0, &"fire": 20.0, &"storm": 25.0, &"quake": 30.0, &"flood": 30.0, &"miasma": 30.0,
	NOISE: 30.0}
## The kinds of death each natural look excuses (a cast of that look; every natural look also excuses a collapse).
const EXCUSES := {&"lightning": [&"lightning"], &"fire": [&"fire"], &"storm": [&"wind", &"lightning"], &"quake": [&"pit"],
	&"flood": [&"water"], &"miasma": [&"choke"]}
## Seconds a natural-looking cast excuses its kinds of death, from the cast.
const EXCUSE_SECONDS := 90.0
## The value from which the town is uneasy.
const UNEASY_AT := 40.0
## The value at which the town knows.
const KNOWN_AT := 100.0
## Seconds a sign stays in memory (it counts for "again" and "different").
const MEMORY := 60.0
## Seconds after the last sign before the value starts to fall (Suspicion Calm: 15 -> 10, nights are about 5 minutes).
const CALM_DELAY := 10.0
## How fast the value falls, per second (Suspicion Calm: 0.4 -> 1.0; 40 to 0 in 40 s).
const FADE := 1.0
## What a sign only heard counts, against one seen.
const HEARD := 0.5
## A cast's size (size_of()) is held to this range.
const SIZE_MIN := 0.5
const SIZE_MAX := 1.5
## A cast's size by its level, 1 to 5: a small power is noticed less, a great one more.
const LEVEL_SIZE := [0.75, 0.875, 1.0, 1.25, 1.5]
## Extra weight of each distinct other look in memory.
const OTHER_LOOKS := 0.5
## What a watched target's death by an explained kind adds (AssassinateDirector).
const TARGET_SIGN := 40.0
## How far a quiet power's sign (Ember) is seen.
const QUIET_SIGN_SIGHT := 5.0
## The reason given when the value itself reaches KNOWN_AT.
const REASON_SIGNS := "too many strange signs"

## 0..100.
var value := 0.0
## The town knows a god is here; latched until reset().
var known := false
## Why the town knows; "" until it does.
var reason := ""
## The town's readiness (ResponseProfile.wary): how much every rise is multiplied by.
var wary := 1.0
## A pocket's crowd (the Cube) has no town to doubt: every sign, add and know does nothing.
var off := false

## Signs in memory: [look, time], oldest first.
var _memory: Array = []
## The clock, in seconds of advance().
var _clock := 0.0
## Seconds since the last sign or add.
var _idle := 0.0
## True while the value is at or past UNEASY_AT, so the uneasy signal fires once per rise.
var _is_uneasy := false
## Kind of death -> the clock until which a natural-looking cast excuses it.
var _excused: Dictionary = {}


## How big a cast of `level` (1..5) and `scale` (a charged cast's growth, Smite's Gathered Storm) is to the town: what its sign
## is multiplied by, within SIZE_MIN..SIZE_MAX.
static func size_of(level: int, scale := 1.0) -> float:
	return clampf(float(LEVEL_SIZE[clampi(level, 1, LEVEL_SIZE.size()) - 1]) * scale, SIZE_MIN, SIZE_MAX)


## One witnessed cast of `look`, `size` (size_of(); HEARD x that for a sign only heard) times its weight. Returns what it added
## to the value (0 for NONE; UNNATURAL knows at once, whatever its size, and returns the rise to 100). `scale` (a Civilization
## Trait's, Crowd._sign()) multiplies the rise after the size clamp, so x2 is never capped at SIZE_MAX; 0 adds nothing.
func sign(look: StringName, size := 1.0, scale := 1.0) -> float:
	if off or known or look == NONE:
		return 0.0
	if look == UNNATURAL:
		var rise := KNOWN_AT - value
		know("an unnatural power")
		return rise
	if not BASE.has(look):
		return 0.0
	var same := 0
	var others := {}
	for e in _memory:
		if e[0] == look:
			same += 1
		else:
			others[e[0]] = true
	var added: float = BASE[look] * (1 + same) * (1.0 + OTHER_LOOKS * others.size()) * wary * clampf(size, SIZE_MIN * HEARD, SIZE_MAX) * scale
	_memory.append([look, _clock])
	_rise(added)
	return added


## Whether a sign of `look` would add to the value now, before any trait's scale (sign()'s own rules): the town does not know yet, and
## the look is UNNATURAL or a natural look it weighs. Only reads.
func counts(look: StringName) -> bool:
	return not off and not known and (look == UNNATURAL or (BASE.has(look) and wary > 0.0))


## A flat rise of `points` (x wary), with no memory entry. The town knows at KNOWN_AT.
func add(points: float) -> void:
	if off or known:
		return
	_rise(points * wary)


## The town knows, now: value 100, the first reason wins.
func know(why: String) -> void:
	if off or known:
		return
	known = true
	reason = why
	value = KNOWN_AT
	_is_uneasy = true
	changed.emit()
	became_known.emit(why)


## The clock: memory forgets, and the value falls once the town has been left alone for CALM_DELAY.
func advance(delta: float) -> void:
	_clock += delta
	while not _memory.is_empty() and _clock - _memory[0][1] > MEMORY:
		_memory.pop_front()
	if known or value <= 0.0:
		return
	var before := _idle
	_idle += delta
	var fading := _idle - maxf(before, CALM_DELAY)
	if fading <= 0.0:
		return
	var was := int(value)
	value = maxf(0.0, value - fading * FADE)
	if value < UNEASY_AT:
		_is_uneasy = false
	if int(value) != was:
		changed.emit()


## True while the value is falling: the town does not know, the value is above 0 and it has been left alone for CALM_DELAY.
func falling() -> bool:
	return not known and value > 0.0 and _idle > CALM_DELAY


## &"calm", &"uneasy" (value at UNEASY_AT or more), or &"known".
func state() -> StringName:
	if known:
		return &"known"
	return &"uneasy" if value >= UNEASY_AT else &"calm"


## The signs in memory, newest last: [[look, seconds ago]].
func recent() -> Array:
	var out := []
	for e in _memory:
		out.append([e[0], _clock - e[1]])
	return out


## A cast of `look` was made, seen or not: its kinds of death (and collapses) are excused for EXCUSE_SECONDS from now, a later cast
## extending them. NONE and UNNATURAL excuse nothing.
func excuse(look: StringName) -> void:
	if not EXCUSES.has(look):
		return
	var until := _clock + EXCUSE_SECONDS
	for kind: StringName in EXCUSES[look] + [&"collapse"]:
		_excused[kind] = until


## True when a death of `kind` is explained by weather or accident: the town does not know and a natural-looking cast excuses
## the kind now. With no such cast in the run nothing is explained.
func explains(kind: StringName) -> bool:
	return not known and float(_excused.get(kind, -1.0)) >= _clock


## Back to a calm town that knows nothing (R restart, Crowd.clear()).
func reset() -> void:
	value = 0.0
	known = false
	reason = ""
	_memory.clear()
	_clock = 0.0
	_idle = 0.0
	_is_uneasy = false
	_excused.clear()
	changed.emit()


## Raises the value by `points` and restarts the fade's wait; the town knows if that reaches KNOWN_AT.
func _rise(points: float) -> void:
	_idle = 0.0
	if value + points >= KNOWN_AT:
		know(REASON_SIGNS)
		return
	value += points
	if value >= UNEASY_AT and not _is_uneasy:
		_is_uneasy = true
		changed.emit()
		uneasy.emit()
		return
	changed.emit()
