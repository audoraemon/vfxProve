class_name WarFieldScenery
extends RefCounted
## What stands on the War Field besides its camps and its wall (Crusade War dressing pass): the trees, bushes, rocks and fences round its
## edge, the wood's trees and the stream's reeds. Pure data, a function of the field only (no random draw: hashes of the place), so the
## tests can walk every prop and the art can place them. Every item is {set, at} (a DecorSprites set and its foot in ground units), runs
## {set, from, to, y} (a fence along x).
##
## Where a prop may stand is the rule that keeps the art in step with WalkGrid:
##   - round the edge, past the map (north and west: behind everyone, south: in front of everyone), nobody can walk there;
##   - in the wood and in the stream, which are the field's own solid blockers;
##   - never east of EAST_LIMIT (it would stand in front of the wall and hide it), and never on the battle lane.

const TREES := ["forest_oak_1", "forest_oak_2", "forest_oak_3", "forest_pine_1", "forest_pine_2"]
const BUSHES := ["bush_1", "bush_2", "bush_3"]
const ROCKS := ["rock_1", "rock_2", "rock_3"]
const REEDS := ["reeds_1", "reeds_2"]
## The edge's new standing pieces (CW3 Task 5): a lone oak, a birch, a pine and a dead tree for the rows' trees, boulders for their rocks (stand-ins until the art lands).
const NEW_TREES := ["tree_lone_oak", "tree_birch", "tree_lone_pine", "tree_dead"]
const NEW_ROCKS := ["boulder_1", "boulder_2", "boulder_3"]
## The edge rows: how far past the map's edge the first row stands, the row gap, and the column step along the edge.
const ROW_FIRST := 1.4
const ROW_GAP := 2.9
const COL_STEP := 3.3
const ROWS := 2
## Nothing stands east of this x: the wall's sprites stand from about 34.7 and a tree there would hide them.
const EAST_LIMIT := 33.0
const WEST_REACH := -49.0
## The stream's band (x), where no edge tree stands: the stream runs on through the woods.
const STREAM_BAND := Vector2(-13.6, -7.4)
const FENCE_Y := 0.35
## How far off the road's middle the west edge's trees keep where Halcyon's columns come on (Crusade War 4).
const ROAD_CLEAR := 2.6


static func _h(a: int, b: int) -> int:
	return TownFloor._hash(a, b)


static func _unit(h: int, salt := 0) -> float:
	return float((h * 7 + salt * 131) % 100) / 100.0


static func _stream_x(x: float) -> bool:
	return x > STREAM_BAND.x and x < STREAM_BAND.y


## One edge row's trees and bushes: along x at `y0` (north rows go outward to -y, south rows to +y), step COL_STEP, jittered.
static func _row(out: Array[Dictionary], y0: float, row: int, salt: int) -> void:
	var x := WEST_REACH + float(row) * 1.1
	var i := 0
	while x < EAST_LIMIT:
		var h := _h(i * 31 + salt, row * 17 + salt)
		var at := Vector2(x + (_unit(h) - 0.5) * 2.0, y0 + (_unit(h, 1) - 0.5) * 1.4)
		i += 1
		x += COL_STEP + (_unit(h, 2) - 0.5) * 0.8
		if _stream_x(at.x) or h % 13 == 0:
			continue
		if h % 7 == 0:
			out.append({"set": NEW_ROCKS[h % NEW_ROCKS.size()] if h % 3 == 0 else ROCKS[h % ROCKS.size()], "at": at})
			continue
		out.append({"set": NEW_TREES[(h / 5) % NEW_TREES.size()] if h % 6 == 1 else TREES[h % TREES.size()], "at": at})
		if h % 5 < 2:
			out.append({"set": BUSHES[(h / 3) % BUSHES.size()], "at": at + Vector2(0.9 + _unit(h, 3), 0.5)})


## The behind-everyone edge: two rows north of the map, three columns west of it.
static func back() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var m := WarField.MAP
	for r in ROWS:
		_row(out, m.position.y - ROW_FIRST - float(r) * ROW_GAP, r, 3)
	for c in 3:
		var x := m.position.x - 1.6 - float(c) * 3.0
		var y := m.position.y + 0.8
		var i := 0
		while y < m.end.y:
			var h := _h(i * 29 + c * 7, c * 13 + 5)
			i += 1
			var at := Vector2(x + (_unit(h) - 0.5) * 1.4, y + (_unit(h, 1) - 0.5) * 1.2)
			y += COL_STEP + (_unit(h, 2) - 0.5) * 0.8
			if h % 11 == 0 or absf(at.y) < ROAD_CLEAR:
				continue
			if h % 9 == 0:
				out.append({"set": NEW_ROCKS[h % NEW_ROCKS.size()] if h % 2 == 0 else ROCKS[h % ROCKS.size()], "at": at})
			else:
				out.append({"set": NEW_TREES[(h / 5) % NEW_TREES.size()] if h % 6 == 1 else TREES[h % TREES.size()], "at": at})
	# the windmill behind the hill, with the trees that stood there cleared
	out = out.filter(func(d: Dictionary) -> bool: return (d.at as Vector2).distance_to(WarFarm.WINDMILL) > WarFarm.WINDMILL_CLEAR)
	out.append({"set": "windmill", "at": WarFarm.WINDMILL})
	return out


## The in-front-of-everyone edge: two rows south of the map.
static func front() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var m := WarField.MAP
	for r in ROWS:
		_row(out, m.end.y + ROW_FIRST + float(r) * ROW_GAP, r, 9)
	return out


## The fences, as runs along x just past the map's north and south edge: {set: "fence_x", from, to, y}.
static func fences() -> Array[Dictionary]:
	var m := WarField.MAP
	var out: Array[Dictionary] = []
	for run: Array in [[-27.0, -14.5, -1], [-5.5, 11.5, -1], [19.0, 32.0, -1], [-38.0, -28.5, 1], [-6.0, 4.0, 1], [14.0, 32.0, 1]]:
		var y := m.position.y - FENCE_Y if int(run[2]) < 0 else m.end.y + FENCE_Y
		out.append({"set": "fence_x", "from": float(run[0]), "to": float(run[1]), "y": y})
	return out


## The wood's trees: rows through its rect (the wood is solid, nobody enters), each a sorted prop.
static func wood() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var w := WarField.WOOD
	var row_y := [w.position.y + 1.4, w.position.y + 3.6, w.position.y + 5.8, w.position.y + 7.9]
	for r in row_y.size():
		var x := w.position.x + 1.0 + float(r % 2) * 1.3
		var i := 0
		while x < w.end.x - 0.8:
			var h := _h(i * 37 + r * 11, r * 19 + 7)
			i += 1
			var at := Vector2(x + (_unit(h) - 0.5) * 1.0, row_y[r] + (_unit(h, 1) - 0.5) * 0.9)
			x += 2.6 + (_unit(h, 2) - 0.5) * 0.6
			at = Vector2(clampf(at.x, w.position.x + 0.6, w.end.x - 0.6), clampf(at.y, w.position.y + 0.5, w.end.y - 0.4))
			out.append({"set": TREES[h % TREES.size()], "at": at})
	# Rocks and bushes at its front edge (still inside the rect: the edge of the solid, not the road).
	for x: float in [-3.0, 8.5, 17.2]:
		var h := _h(int(x * 10.0), 77)
		out.append({"set": ROCKS[h % ROCKS.size()], "at": Vector2(x, w.position.y + 0.55)})
	return out


## Reeds standing in the stream's two edges (the stream is solid water: no one walks into them), away from the ford. The east bank's are staggered between the west's.
static func reeds(f: WarField) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var fy := f.ford_y()
	var i := 0
	for y: float in [-21.0, -17.5, -14.0, -11.0, -4.5, -1.5, 3.5, 6.0, 12.0, 15.5, 18.5, 21.5]:
		if absf(y - fy) < 3.4:
			continue
		var h := _h(i * 53, 91)
		i += 1
		var at := Vector2(WarField.STREAM_X + 0.35, y + (_unit(h) - 0.5) * 0.8)
		out.append({"set": REEDS[h % REEDS.size()], "at": at})
		var ye := y + 1.6 + (_unit(h, 4) - 0.5) * 0.8
		if absf(ye - fy) >= 3.4:
			out.append({"set": REEDS[(h / 2) % REEDS.size()], "at": Vector2(WarField.STREAM_X + WarField.STREAM_W - 0.35, ye)})
	return out


## Every ground point a prop of the field's edge or interior stands on (the tests read this): all of them off the walkable ground.
static func all_feet(f: WarField) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for list: Array[Dictionary] in [back(), front(), wood(), reeds(f)]:
		for d: Dictionary in list:
			out.append(d.at)
	return out
