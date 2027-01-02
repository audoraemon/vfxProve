class_name WarTale
extends RefCounted
## Which part of the battle it is, for the ear alone (docs/superpowers/specs/2027-01-02-war-sound-in-a-mans-ears.md): men who wait, arrows, the lines meeting, the long grind, one side breaking, and the
## quiet after. Plain arithmetic on what WarEar counts: no scene, no dice, nothing here is read by a rule.

enum Part { WAITING, ARROWS, CLASH, GRIND, BREAKING, SILENCE }

## So many at the blade are a fight; fewer are stragglers.
const FIGHT := 8
## The lines have met when a fight begins after so many seconds without one, and the meeting lasts so long.
const REST := 12.0
const CLASH_FOR := 4.5
## So many shots within SHOTS_IN seconds are a rain of arrows.
const SHOTS := 5
const SHOTS_IN := 2.5
## One side breaks when so many squads run while men still fight, and it is told for at least so long.
const BREAK_FOR := 7.0
## After a fight the field lies quiet for so long before the next wait begins; when the battle is over, the cheer goes first.
const QUIET_FOR := 22.0
const CHEER := 5.0
## The lines hold their breath when they are so near to each other (ground units) and still coming, for so long at the most.
const BREATH_GAP := 8.0
const BREATH_FOR := 3.0
## And from here on, nearer and nearer, fear grows in the man who waits.
const DREAD_GAP := 22.0

## What is heard now and then, and how many seconds lie between two of a kind at the least and at the most.
const RARE := {
	Part.WAITING: {&"war_gear": Vector2(1.6, 4.0), &"war_cough": Vector2(8.0, 18.0), &"war_prayer": Vector2(12.0, 26.0), &"war_snort": Vector2(6.0, 14.0), &"war_draw": Vector2(7.0, 16.0), &"war_call": Vector2(16.0, 34.0)},
	Part.ARROWS: {&"war_gear": Vector2(3.0, 7.0), &"war_snort": Vector2(8.0, 18.0), &"war_call": Vector2(9.0, 20.0)},
	Part.CLASH: {},
	Part.GRIND: {&"war_strain": Vector2(3.0, 7.0), &"war_call": Vector2(7.0, 16.0), &"war_neigh": Vector2(10.0, 24.0)},
	Part.BREAKING: {&"war_call": Vector2(4.0, 9.0), &"war_neigh": Vector2(8.0, 18.0)},
	Part.SILENCE: {&"war_raven": Vector2(5.0, 12.0), &"war_dying": Vector2(7.0, 15.0), &"war_sob": Vector2(14.0, 30.0), &"war_neigh": Vector2(20.0, 45.0)},
}
## How afraid the man beside us is (0-1).
const FEAR := {Part.WAITING: 0.25, Part.ARROWS: 0.55, Part.CLASH: 1.0, Part.GRIND: 0.75, Part.BREAKING: 0.85, Part.SILENCE: 0.2}

var part := Part.WAITING
## How long this part lasts already.
var since := 0.0
## Whether the lines are about to meet and nobody makes a sound.
var held := false
## How afraid the man beside us should be now (0-1): FEAR's, and more as they come.
var fear := 0.0

var _clock := 0.0
var _fought_at := -INF
var _broke_at := -INF
var _over_at := INF
var _held_for := 0.0
var _gap := INF
var _shots: Array[float] = []


## A shot left the string.
func shot() -> void:
	_shots.append(_clock)


## `delta` seconds went by; `fighting` are at the blade, `broken` squads run, `gap` is how near (ground) the two sides' nearest squads are to each other while one still comes on (INF: none does), `over` when the
## battle is decided. Returns the part.
func tell(delta: float, fighting: int, broken: int, gap: float, over: bool) -> Part:
	_clock += delta
	since += delta
	while not _shots.is_empty() and _clock - _shots[0] > SHOTS_IN:
		_shots.remove_at(0)
	var fight := fighting >= FIGHT
	var fresh := fight and _clock - _fought_at > REST
	if broken > 0 and (fight or _clock - _fought_at < BREAK_FOR):
		_broke_at = _clock
	if over and _over_at == INF:
		_over_at = _clock
	elif not over:
		_over_at = INF
	_breath(delta, fighting, gap, over)
	_gap = gap
	var next := part
	if over:
		next = Part.BREAKING if _clock - _over_at < CHEER else Part.SILENCE
	elif fresh:
		next = Part.CLASH
	elif part == Part.CLASH and since < CLASH_FOR:
		next = Part.CLASH
	elif _clock - _broke_at < BREAK_FOR:
		next = Part.BREAKING
	elif fight:
		next = Part.GRIND
	elif _shots.size() >= SHOTS:
		next = Part.ARROWS
	elif _clock - _fought_at < 2.0 and part == Part.GRIND:
		next = Part.GRIND  # (a fight that catches its breath is not over)
	elif _clock - _fought_at < QUIET_FOR:
		next = Part.SILENCE
	else:
		next = Part.WAITING
	if fight:
		_fought_at = _clock
	if next != part:
		part = next
		since = 0.0
	fear = float(FEAR[part])
	if held:
		fear = 1.0
	elif part == Part.WAITING or part == Part.ARROWS:
		fear = maxf(fear, 1.0 - _gap / DREAD_GAP)
	return part


func _breath(delta: float, fighting: int, gap: float, over: bool) -> void:
	if over or fighting > 0 or gap > BREATH_GAP or _clock - _fought_at < REST:
		held = false
		if gap > BREATH_GAP * 1.5:
			_held_for = 0.0  # they drew apart: the next meeting has its own
		return
	_held_for += delta
	held = _held_for <= BREATH_FOR


## The beds in this part, each as a share (0-1) of what WarEar would have: {field, host, roar, after}.
func beds() -> Dictionary:
	var out := {"field": 1.0, "host": 1.0, "roar": 1.0, "after": 0.0}
	match part:
		Part.ARROWS:
			out.host = 0.8
		Part.CLASH, Part.GRIND:
			out.host = 0.6
		Part.SILENCE:
			out.host = 0.35
			out.field = 0.4
			out.after = 1.0
	if held:
		out.host = 0.08
		out.field = 0.5
	return out
