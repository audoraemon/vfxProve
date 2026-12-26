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
## The doors in the outer wall, in entrance order (west 0, east 1, north 2, south 3 in every chamber): `side`, and `at`, the row of its corridor
## (the column for north and south).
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
	if chamber_id == T1:
		return CubeChamber.new()
	return null


func party_at(n: int) -> Dictionary:
	return parties[n % parties.size()]


## Wave `n`'s groups in the order they come in: [{"entrance", "soldiers", "after"}], the first `after` 0.
func groups_at(n: int) -> Array[Dictionary]:
	var first := party_at(n)
	var out: Array[Dictionary] = [{"entrance": int(first.entrance), "soldiers": int(first.soldiers), "after": 0.0}]
	for f: Dictionary in first.get("follow", []):
		out.append({"entrance": int(f.get("entrance", first.entrance)), "soldiers": int(f.soldiers), "after": float(f.after)})
	return out


## Growth (percent of the tree) per second per chanter: a full ring of seats ripens the tree in `full_seconds`.
func per_chanter() -> float:
	return 100.0 / (float(seats) * full_seconds)
