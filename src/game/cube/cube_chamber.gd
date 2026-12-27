class_name CubeChamber
extends RefCounted
## One chamber of the Cube (Cube Awaken §8): the numbers of a Tier 1 ritual round one sacred tree, as plain data. The layout itself
## (walls, gate slots, seats) is CubeMaze's; the clock, the schedule of parties and the growth rate are read from here, so a later tier
## is one more row (for_id()). The number in an id is the god's tier when it plays the rite: cube_t2 is The Young Tree, played by a Tier 2 god.
## City, chamber and mission share the id. Nothing here is random: a chamber is the same every time.

const T1 := "cube_t1"
const T2 := "cube_t2"
const T3 := "cube_t3"
const T4 := "cube_t4"
const IDS := [T1, T2, T3, T4]
const STAGES := ["Sapling", "Young Tree", "Elder Tree", "Ancient Tree", "World Tree"]

var id := T1
var level := 10
## The god's tier when it plays the rite.
var tier := 1
var stage := "Sapling"
var map := Rect2(-32, -32, 64, 64)
var cells := 12
var pitch := 4.5
var wall := 1.0
## The first seed (from 20261211 upward) whose layout passes CubeMaze's checks; pinned by test_cube_maze.
var maze_seed := 20261211
var seats := 8
var reserve := 16
## Replacements come out together: up to `replace_group` of them, every `replace_gap` seconds while a seat is empty (third review: one every 4 s
## walked out alone, straight onto a waiting soldier's blade).
var replace_gap := 10.0
var replace_group := 4
## They wait inside while a soldier who can strike stands within this of the open gate.
var gate_watch := 4.0
var stones := 4
## Gate slots (first review, 2026-12-24: seven, was four): the shortcuts a raised gate closes, and one on each entrance's own way.
var shortcuts := 5
var route_slots := 2
## How far south of the tree the counter-ritual stone stands.
var stone_south := 3.4
## The layout's demand (CubeMaze._valid()). true (The Sapling): some legal set of stones makes every road long. false: each road can be made
## long, and no legal set makes all of them long at once.
var every_road_long := true
## A party behind a sealed road waits for it to open instead of leaving.
var wait_at_seals := false
## The longest a power's seal stands in the maze, in seconds; 0: a seal keeps its own time.
var seal_life := 0.0
## The higher rites' new rules: &"bearer", &"breaker", &"gaze".
var rules: Array[StringName] = []
## The doors in the outer wall, in entrance order (west 0, east 1, north 2, south 3 in every chamber): `side`, and `at`, the row of its corridor
## (the column for north and south).
## One door a side at most: CubeCity.void_rects() cuts the cloud void round one door per side only.
var entrances: Array[Dictionary] = [{"side": &"west", "at": 2}, {"side": &"east", "at": 9}]
var dawn := 360.0
var full_seconds := 240.0
## Might the Believer Gate switch costs in the Fight (§6.4): 3, so a level-10 Tier 1 god (6 Might) can reach the escape twice over a night.
var switch_cost := 3
var light_seconds := 3.0
var spawn_gap := 0.5
## The march pace of every member of a party (a multiplier of the people's run, Person.PANIC_SPEED; a marcher covers about 0.72 of that along the
## road, 1.27 units a second at 1.1). The spike's 0.62 is far too slow here: with the longest legal gate set the west road to the stone is 240 units,
## over 210 s at 0.9 and so the tree (210 s then) ripens before the first inquisitor arrives and doing nothing would win (Task 7, `test_cube_party._none_loses`).
var pace := 1.1
var stuck_seconds := 8.0
## Seconds a broken wave's last soldiers still run before they are gone and the Plan returns (first review: one straggler left alive held the Plan off
## while the tree grew for free).
var rout_seconds := 8.0
## Each Begin's wave (first review, 2026-12-24: one party alone was too easy): the first group's soldiers and the entrance it comes in by (0 = west,
## 1 = east), then the groups that `follow` it, each an inquisitor of its own and `soldiers`, `after` seconds of the Fight behind the first (by the
## same entrance unless it names one). West, then east, then both sides at once: no set of stones lengthens both roads. The list repeats (§6.2).
var parties: Array[Dictionary] = [
	{"entrance": 0, "soldiers": 3, "follow": [{"after": 14.0, "entrance": 0, "soldiers": 3}, {"after": 28.0, "entrance": 0, "soldiers": 3}]},
	{"entrance": 1, "soldiers": 3, "follow": [{"after": 14.0, "entrance": 1, "soldiers": 3}, {"after": 28.0, "entrance": 1, "soldiers": 3}]},
	{"entrance": 0, "soldiers": 3, "follow": [{"after": 14.0, "entrance": 1, "soldiers": 3}, {"after": 28.0, "entrance": 0, "soldiers": 3}]},
	{"entrance": 1, "soldiers": 4, "follow": [{"after": 14.0, "entrance": 0, "soldiers": 3}, {"after": 28.0, "entrance": 1, "soldiers": 3}, {"after": 42.0, "entrance": 0, "soldiers": 3}]}]


static func for_id(chamber_id: String) -> CubeChamber:
	match chamber_id:
		T1: return CubeChamber.new()
		T2: return _t2()
		T3: return _t3()
		T4: return _t4()
	return null


## What the three higher chambers share.
static func _higher(chamber_id: String) -> CubeChamber:
	var c := CubeChamber.new()
	c.id = chamber_id
	c.every_road_long = false
	c.wait_at_seals = true
	c.seal_life = 60.0
	return c


## The Young Tree.
static func _t2() -> CubeChamber:
	var c := _higher(T2)
	c.level = 20
	c.tier = 2
	c.stage = STAGES[1]
	c.entrances = [{"side": &"west", "at": 2}, {"side": &"east", "at": 9}, {"side": &"north", "at": 9}]
	c.shortcuts = 5
	c.route_slots = 3
	c.stones = 4
	c.seats = 10
	c.reserve = 20
	c.full_seconds = 255.0
	c.dawn = 390.0
	c.switch_cost = 4
	c.rules = [&"bearer"]
	c.maze_seed = 20261211
	c.parties = _waves(["W Wb N", "E Nb E N", "N Wb E W", "W Eb N W E"])
	return c


## The Elder Tree.
static func _t3() -> CubeChamber:
	var c := _higher(T3)
	c.level = 30
	c.tier = 3
	c.stage = STAGES[2]
	c.cells = 14
	c.map = Rect2(-37, -37, 74, 74)
	c.entrances = [{"side": &"west", "at": 2}, {"side": &"east", "at": 11}, {"side": &"north", "at": 11}]
	c.shortcuts = 6
	c.route_slots = 3
	c.stones = 5
	c.seats = 12
	c.reserve = 24
	c.stone_south = 3.6
	c.full_seconds = 270.0
	c.dawn = 420.0
	c.switch_cost = 5
	c.rules = [&"bearer", &"breaker"]
	c.maze_seed = 20261215
	c.parties = _waves(["W Nb Wk N", "E Wb Ek N", "N Eb W Nk E", "W Eb Nk W N"])
	return c


## The Ancient Tree.
static func _t4() -> CubeChamber:
	var c := _higher(T4)
	c.level = 40
	c.tier = 4
	c.stage = STAGES[3]
	c.cells = 14
	c.map = Rect2(-37, -37, 74, 74)
	c.entrances = [{"side": &"west", "at": 2}, {"side": &"east", "at": 11}, {"side": &"north", "at": 11}, {"side": &"south", "at": 2}]
	c.shortcuts = 5
	c.route_slots = 4
	c.stones = 5
	c.seats = 12
	c.reserve = 28
	c.stone_south = 3.6
	c.full_seconds = 285.0
	c.dawn = 450.0
	c.switch_cost = 6
	c.rules = [&"bearer", &"breaker", &"gaze"]
	c.maze_seed = 20261215
	c.parties = _waves(["W Sb Nk W", "E Nb Sk E N", "S Wb Ek S W", "N Sb Wk E N S"])
	# Tuned (Task 18, round 1): this chamber's groups come 18 s apart, not 14: death, decree and dominion lost every night.
	for wave in c.parties:
		for i in (wave.follow as Array).size():
			wave.follow[i]["after"] = 18.0 * (i + 1)
	return c


## Waves of the higher chambers from short words, one a wave: each group's door (W, E, N, S: entrance 0 to 3) in the order they come, 14 s
## apart, three soldiers each; `b` marks the group with the lantern bearer, `k` the one with the stone-breaker.
static func _waves(rows: Array[String]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in rows:
		var wave: Dictionary = {}
		var follow: Array[Dictionary] = []
		var words := row.split(" ")
		for i in words.size():
			var group := {"entrance": "WENS".find(words[i][0]), "soldiers": 3, "bearer": words[i].contains("b"), "breaker": words[i].contains("k")}
			if i == 0:
				wave = group
			else:
				group["after"] = 14.0 * i
				follow.append(group)
		wave["follow"] = follow
		out.append(wave)
	return out


func party_at(n: int) -> Dictionary:
	return parties[n % parties.size()]


## Wave `n`'s groups in the order they come in: [{"entrance", "soldiers", "after", "bearer", "breaker"}], the first `after` 0.
func groups_at(n: int) -> Array[Dictionary]:
	var first := party_at(n)
	var out: Array[Dictionary] = [_group(first, int(first.entrance), 0.0)]
	for f: Dictionary in first.get("follow", []):
		out.append(_group(f, int(f.get("entrance", first.entrance)), float(f.after)))
	return out


static func _group(spec: Dictionary, entrance: int, after: float) -> Dictionary:
	return {"entrance": entrance, "soldiers": int(spec.soldiers), "after": after,
		"bearer": bool(spec.get("bearer", false)), "breaker": bool(spec.get("breaker", false))}


## The index of the wave that brings the most people (soldiers and their inquisitors); the later one on a tie.
func largest_wave() -> int:
	var best := 0
	var most := 0
	for n in parties.size():
		var people := 0
		for g in groups_at(n):
			people += int(g.soldiers) + 1
		if people >= most:
			most = people
			best = n
	return best


## Growth (percent of the tree) per second per chanter: a full ring of seats ripens the tree in `full_seconds`.
func per_chanter() -> float:
	return 100.0 / (float(seats) * full_seconds)
