class_name CubeChamber
extends RefCounted
## One chamber of the Cube (Cube Awaken §8): the numbers of a Tier 1 ritual round one sacred tree, as plain data. The layout itself
## (walls, gate slots, seats) is CubeMaze's; the clock, the schedule of parties and the growth rate are read from here, so a later tier
## is one more row. Nothing here is random: a chamber is the same every time.

const T1 := "cube_t1"
const STAGES := ["Sapling", "Young Tree", "Elder Tree", "Ancient Tree", "World Tree"]

var id := T1
var level := 10
var stage := "Sapling"
var map := Rect2(-32, -32, 64, 64)
var cells := 12
var pitch := 4.5
var wall := 1.0
## The first seed (from 20261211 upward) whose layout passes CubeMaze's checks; pinned by test_cube_maze.
var maze_seed := 20261211
var seats := 8
var reserve := 12
var replace_gap := 4.0
var stones := 3
var dawn := 360.0
var full_seconds := 210.0
## Might the Believer Gate switch costs in the Fight (§6.4): 3, so a level-10 Tier 1 god (6 Might) can reach the escape twice over a night.
var switch_cost := 3
var light_seconds := 3.0
var spawn_gap := 0.5
## The march pace of every member of a party (a multiplier of the people's run, Person.PANIC_SPEED; a marcher covers about 0.72 of that along the
## road, 1.27 units a second at 1.1). The spike's 0.62 is far too slow here: with the longest legal gate set the west road to the stone is 240 units,
## over 210 s at 0.9 and so the tree ripens before the first inquisitor arrives and doing nothing would win (Task 7, `test_cube_party._none_loses`).
var pace := 1.1
var stuck_seconds := 8.0
## Soldiers per party and the entrance they come in by (0 = west, 1 = east); the list repeats (§6.2).
var parties: Array[Dictionary] = [
	{"entrance": 0, "soldiers": 3}, {"entrance": 1, "soldiers": 4}, {"entrance": 0, "soldiers": 4}, {"entrance": 1, "soldiers": 5}]


static func for_id(chamber_id: String) -> CubeChamber:
	if chamber_id == T1:
		return CubeChamber.new()
	return null


func party_at(n: int) -> Dictionary:
	return parties[n % parties.size()]


## Growth (percent of the tree) per second per chanter: a full ring of seats ripens the tree in `full_seconds`.
func per_chanter() -> float:
	return 100.0 / (float(seats) * full_seconds)
