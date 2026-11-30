class_name NightVariety
extends RefCounted
## What changes from one night to the next on a Tier 1 board (Tier 1 rework, the user's ask 2026-11-30: "every mission ... procedurally random
## some position or number ... so the player does not do the same task in the same place every time").
##
## How a mission uses it:
##  1. In its board apply / director setup, make ONE stream: `var v := NightVariety.of(crowd, "<mission id>")`.
##  2. Draw each varied thing from a list of FAIR choices the mission vets (never a free random spot): `v.pick(START_SPOTS)`,
##     `v.count(3, 5)`, `v.order(HOUSES)`, `v.some(SPOTS, 2)`.
##  3. Draw in a fixed order, all at setup, never during the night, so a seed always gives the same layout.
##
## Rules (binding for every mission that varies):
##  - Fair by construction: every choice in a list keeps all three routes open from 0:00 and every god's proven route. The mission's
##    tests walk every choice (`NightVariety.fixed(...)`) or a spread of seeds and prove it.
##  - Its own stream: the seed is the crowd's night seed mixed with the mission id, so drawing never moves the crowd's rng, the plague's,
##    the fires' or anyone's walk. A mission that draws nothing changes nothing.
##  - Live play gets a new seed each night (Mission.start takes the clock); the gate's runs use seeds 1-3, so every god is proven on three
##    layouts; references use fixed seeds and stay exact.
##  - Text never names a varied place by a fixed word: steps and hints read the drawn choice's name, or use a verb only.

var _rng := RandomNumberGenerator.new()
## Forced picks for tests (`fixed`): index i of every pick() call in turn, or -1 for a random one.
var _forced: Array = []
var _calls := 0


## The night's variety stream for `mission_id`, seeded from the crowd's night seed (Crowd._seed, set in Crowd.setup from Mission.start).
static func of(c: Crowd, mission_id: String) -> NightVariety:
	return seeded((c._seed if c != null else 0), mission_id)


## The same stream from a bare seed (tests, tools).
static func seeded(seed_value: int, mission_id: String) -> NightVariety:
	var v := NightVariety.new()
	v._rng.seed = hash("%d:%s:variety" % [seed_value, mission_id])
	return v


## A stream whose pick() calls return the given indices in turn (-1 = draw as usual): a test walks every fair choice with it.
static func fixed(picks: Array, seed_value := 0, mission_id := "test") -> NightVariety:
	var v := seeded(seed_value, mission_id)
	v._forced = picks.duplicate()
	return v


## One of `choices` (each one fair). An empty list gives null.
func pick(choices: Array) -> Variant:
	if choices.is_empty():
		return null
	var i := -1
	if _calls < _forced.size():
		i = int(_forced[_calls])
	_calls += 1
	if i < 0 or i >= choices.size():
		i = _rng.randi_range(0, choices.size() - 1)
	return choices[i]


## A whole number from lo to hi, both included.
func count(lo: int, hi: int) -> int:
	return _rng.randi_range(mini(lo, hi), maxi(lo, hi))


## A number from lo to hi.
func amount(lo: float, hi: float) -> float:
	return _rng.randf_range(minf(lo, hi), maxf(lo, hi))


## The same items in a drawn order (a copy; the list given is never changed).
func order(items: Array) -> Array:
	var out := items.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


## `n` different items of `items` (all of them when n >= the size), in drawn order.
func some(items: Array, n: int) -> Array:
	return order(items).slice(0, clampi(n, 0, items.size()))
