class_name CubeCity
extends CityDef
## The Cube's Tier 1 ground as a pocket city (Cube Awaken §4): the 64 x 64 map, nobody in it, always night. The maze's walls and the
## cloud void beyond it are WalkGrid blockers, never Structures, so no power can break one; the gate stones are grid stamps made
## by the mission's director. The art is CubeArt (stand-in).

## Where the tree's trunk stands solid (a little more than the trunk), in the middle of the court.
const TREE_BLOCK := 1.2

var chamber: CubeChamber
var maze: CubeMaze


func _init(chamber_id := CubeChamber.T1) -> void:
	chamber = CubeChamber.for_id(chamber_id)
	maze = CubeMaze.of(chamber)


func id() -> StringName: return StringName(chamber.id)
func pocket() -> bool: return true
func fixed_look() -> int: return Town.Look.NIGHT
func map() -> Rect2: return chamber.map
## The maze's outer square.
func town() -> Rect2: return maze_rect()
func citizens() -> int: return 0
func soldiers() -> int: return 0
func wishes() -> bool: return false
func exits() -> Array[Vector2]: return []
## A step that would overshoot a waypoint by its arrival lands on it (the capital's rule): without it a marcher whose step is longer than the 0.05 he must be
## within rocks about a waypoint for ever (Task 7: a party at pace 0.9 stood still on a corner).
func long_steps() -> bool: return true
func districts() -> Array: return []
func structures() -> Array[Dictionary]: return []
func border() -> float: return 0.0
func pocket_art() -> Node2D: return CubeArt.new().setup(maze)
## The Cube's night (art round B, the concept's moonlit cloister): the town's NIGHT grade darkens and blues everything to about
## half; the Cube keeps its marble pale and warm under a navy sky, its lanterns, braziers and tree lighting it gold.
func look_grade() -> Dictionary:
	return {"lift": Vector3(0.0, 0.01, 0.04), "gain": Vector3(0.74, 0.74, 0.86), "warm": Vector3(1.05, 1.0, 0.95),
		"cool": Vector3(0.96, 0.99, 1.06), "calm": 0.0, "vignette": 0.55}
func look_lights() -> Array[Dictionary]: return CubeArt.lights(maze)
## No crickets, birds or town far off in the Cube: its atmosphere is its own (CubeSound's wind and hum).
func town_ambience() -> bool: return false


## The walls, the tree's block and the cloud void: every solid cell of the Cube's ground.
func blockers() -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.append_array(maze.walls())
	out.append(Rect2(maze.tree_at() - Vector2.ONE * TREE_BLOCK * 0.5, Vector2.ONE * TREE_BLOCK))
	out.append_array(void_rects())
	return out


## The maze's outer square (the outer wall's centre lines).
func maze_rect() -> Rect2:
	var half := chamber.cells * chamber.pitch * 0.5
	return Rect2(-half, -half, half * 2.0, half * 2.0)


## The map beyond the maze that is no ground: the strips north and south, and each side's strip outside the lane walls. Each ends
## inside a wall's thickness, so it leaves no open sliver (WalkGrid must find one region, nothing carved).
func void_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var m := chamber.map
	var r := maze_rect()
	out.append(Rect2(m.position.x, m.position.y, m.size.x, r.position.y - m.position.y))
	out.append(Rect2(m.position.x, r.end.y, m.size.x, m.end.y - r.end.y))
	var spawns := maze.entrance_spawns()
	for which in 2:
		var x0 := m.position.x if which == 0 else r.end.x
		var w := (r.position.x - m.position.x) if which == 0 else (m.end.x - r.end.x)
		var sy := spawns[which].y
		out.append(Rect2(x0, r.position.y, w, (sy - 8.0) - r.position.y))
		out.append(Rect2(x0, sy + 8.0, w, r.end.y - (sy + 8.0)))
	return out


func place(name: StringName) -> Vector2:
	match name:
		&"tree": return maze.tree_at()
		&"stone": return maze.stone_at()
		&"entrance_0": return maze.entrance_spawns()[0]
		&"entrance_1": return maze.entrance_spawns()[1]
	return Vector2.INF
