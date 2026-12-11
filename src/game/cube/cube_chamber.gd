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
var switch_cost := 10
var light_seconds := 3.0
var spawn_gap := 0.5
var pace := 0.62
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
