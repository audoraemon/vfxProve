class_name WarFieldScenery
extends RefCounted
## The fences along the War Field's edges and the reeds in its river (its woods and stones are WarCountry's). Pure data, a function of the field only
## (no random draw: hashes of the place). An item is {set, at} (its foot in ground units), a fence a run along x: {set, from, to, y}. The fences stand
## just past the map and the reeds in the river, where nobody walks.

const REEDS := ["reeds_1", "reeds_2"]
## Nothing of the field's stands east of this x: the wall stands from about 34.7 and a tree there would hide it.
const EAST_LIMIT := 33.0
const FENCE_Y := 0.35


static func _h(a: int, b: int) -> int:
	return TownFloor._hash(a, b)


static func _unit(h: int, salt := 0) -> float:
	return float((h * 7 + salt * 131) % 100) / 100.0


## The fences, as runs along x just past the map's north and south edge: {set: "fence_x", from, to, y}.
static func fences() -> Array[Dictionary]:
	var m := WarField.MAP
	var out: Array[Dictionary] = []
	for run: Array in [[-27.0, -14.5, -1], [-5.5, 11.5, -1], [19.0, 32.0, -1], [-38.0, -28.5, 1], [-6.0, 4.0, 1], [14.0, 32.0, 1]]:
		var y := m.position.y - FENCE_Y if int(run[2]) < 0 else m.end.y + FENCE_Y
		out.append({"set": "fence_x", "from": float(run[0]), "to": float(run[1]), "y": y})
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

