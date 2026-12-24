class_name WarField
extends RefCounted
## The War Field's layout (Crusade War spec §9, CW17): pure data. Halcyon's camp on the west edge, a road from it over a stream
## (crossed at one ford) to our town's wall and gate on the east edge; our archers' hill north of the road, a wood south of it.
## What the night draws (NightVariety, in this order, at setup): the road's bend, the ford, the knights' flank, how the priests and
## bearers are spread over the squads, and which end of the camp the Champion waits at. Every choice is vetted fair: it changes
## where, never whether a god can win. The tests walk all 72 combinations.

## The ground, in ground units (80 x 48).
const MAP := Rect2(-40.0, -24.0, 80.0, 48.0)
const CAMP := Rect2(-40.0, -20.0, 12.0, 40.0)
## The stream: a vertical band the whole map high; the ford is the one gap in it.
const STREAM_X := -12.0
const STREAM_W := 3.0
const FORD_W := 4.0
const HILL := Rect2(2.0, -20.0, 14.0, 8.0)
## The wood is solid ground (a rect no one enters): an open inside no one can reach would be a pocket for WalkGrid to carve.
const WOOD := Rect2(-6.0, 13.0, 26.0, 9.0)
const WALL := Rect2(35.0, -24.0, 5.0, 48.0)
const GATE_AT := Vector2(35.0, 0.0)
const GATE_FRONT := Vector2(33.5, 0.0)
## Crusade War 4 (A4): Halcyon's later waves come on from beyond the map. ENTRY_X is the road's west end, off the map, where the columns of ranks alone begin; a column with figures in it begins at EDGE_X, the
## first ground of the walk grid (its rear ranks reach back past the edge). GATEWAY is half the width of the way through the camp that no tent, fire or block of the camp stands in.
const ENTRY_X := -44.0
const EDGE_X := -39.5
const GATEWAY := 2.0

## The road from the camp's edge to the ford's near bank is fixed; ROADS bend it between the ford's far bank and the gate (interior
## points, west to east). Each leaves the hill (north) and the wood (south) clear.
const ROADS := [
	[Vector2(4.0, -4.0), Vector2(18.0, -6.0)],
	[Vector2(6.0, 0.0), Vector2(20.0, 0.0)],
	[Vector2(4.0, 4.0), Vector2(18.0, 6.0)],
]
## The ford's centre line (y): both put the crossing well off the map's edges.
const FORDS := [-8.0, 8.0]
## The knights' flank: 0 north (they ride up to the hill), 1 south (round the wood's top edge to the archers' side).
const KNIGHT_FLANKS := [0, 1]
## Which squads carry the War Priests and Standard Bearers (squad indices into squad_starts(): column * 6 + row) and how far a priest
## stands behind his squad and a bearer in front of it. Never two within 3.2 of each other (Silent Doom's night radius).
const PRIEST_FORMATIONS := [
	{"priests": [0, 8, 4, 11], "bearers": [7, 3, 10], "depth": 1.5},
	{"priests": [6, 2, 10, 5], "bearers": [1, 9, 8], "depth": 1.8},
	{"priests": [7, 3, 10, 5], "bearers": [0, 8, 11], "depth": 1.2},
]
## Where the Champion waits at the camp's rear: its north end or its south end.
const CHAMPION_REARS := [Vector2(-37.0, -17.0), Vector2(-37.0, 17.0)]
## Where Halcyon's tents stand (blockers): the camp's west edge, the great pavilion (the third) at its south end so the road runs through the camp (Crusade War 4).
const TENTS: Array[Rect2] = [Rect2(-39.6, -11.0, 1.8, 1.8), Rect2(-39.6, -6.0, 1.8, 1.8), Rect2(-39.6, 13.6, 1.8, 1.8),
	Rect2(-39.6, 4.0, 1.8, 1.8), Rect2(-39.6, 9.0, 1.8, 1.8)]
## Where our militia's camp stands (blockers too): two tents in each of the field's far corners by the wall, clear of every road, the
## hill, the wood and the spear line (x 31), so the camp is solid ground the art can stand on and no layout is touched.
const OUR_TENTS: Array[Rect2] = [Rect2(26.4, -22.6, 1.8, 1.8), Rect2(30.6, -20.2, 1.8, 1.8), Rect2(26.4, 20.8, 1.8, 1.8), Rect2(30.6, 18.4, 1.8, 1.8)]
## Crusade War 4 (B3): the timber piles a bridge's crew fetches planks from: Halcyon's by their camp's road, ours by the wall (both clear of the tents, the hill and the wood).
const TIMBER := Vector2(-26.0, 4.0)
const TIMBER_OURS := Vector2(29.0, 12.0)
const SQUAD_COLS := [-35.0, -31.0]
const SQUAD_ROWS := [-10.0, -6.0, -2.0, 2.0, 6.0, 10.0]

## The indices drawn: [road, ford, flank, formation, rear].
var _picks: Array[int] = [0, 0, 0, 0, 0]


## The field a night draws: from `v` in the fixed order road, ford, flank, formation, rear.
static func drawn(v: NightVariety) -> WarField:
	var f := WarField.new()
	f._picks = [int(v.pick(range(ROADS.size()))), int(v.pick(range(FORDS.size()))), int(v.pick(range(KNIGHT_FLANKS.size()))),
		int(v.pick(range(PRIEST_FORMATIONS.size()))), int(v.pick(range(CHAMPION_REARS.size())))]
	return f


## The field of explicit choices (tests, tools): indices, missing or out of range ones 0.
static func fixed(picks: Array) -> WarField:
	var f := WarField.new()
	var sizes := [ROADS.size(), FORDS.size(), KNIGHT_FLANKS.size(), PRIEST_FORMATIONS.size(), CHAMPION_REARS.size()]
	for i in 5:
		var p := int(picks[i]) if i < picks.size() else 0
		f._picks[i] = p if p >= 0 and p < sizes[i] else 0
	return f


## Every combination, for the tests that walk them all.
static func combinations() -> Array:
	var out: Array = []
	for r in ROADS.size():
		for fo in FORDS.size():
			for fl in KNIGHT_FLANKS.size():
				for pf in PRIEST_FORMATIONS.size():
					for ch in CHAMPION_REARS.size():
						out.append([r, fo, fl, pf, ch])
	return out


## The look a crusade rolls (user Q6, CW17): DAY or NIGHT 50/50 from a generator of its own seeded by the god's seed, its night and the
## town: stable across a quit and a return, and it consumes no other stream. GodNight.look_for() answers with it for the crusade.
static func look_roll(god_seed: int, night: int, town: String) -> Town.Look:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([god_seed, night, town, "crusade", "look"])
	return Town.Look.DAY if rng.randf() < 0.5 else Town.Look.NIGHT


func picks() -> Array[int]: return _picks.duplicate()
func map() -> Rect2: return MAP
func west_edge() -> float: return MAP.position.x
func camp() -> Rect2: return CAMP
func hill() -> Rect2: return HILL
func wood() -> Rect2: return WOOD
func wall() -> Rect2: return WALL
func gate_at() -> Vector2: return GATE_AT
func gate_front() -> Vector2: return GATE_FRONT
## The gate's opening in the wall (ground units): the ram's breach clears it in the WalkGrid, the wall stays solid round it.
func gate_rect() -> Rect2: return Rect2(WALL.position.x, GATE_AT.y - 2.0, WALL.size.x, 4.0)
func tents() -> Array[Rect2]: return TENTS.duplicate()
func our_tents() -> Array[Rect2]: return OUR_TENTS.duplicate()
## "NORTH" or "SOUTH": the knights' banner reads it (never a fixed word for a drawn place).
func flank_name() -> String: return "NORTH" if KNIGHT_FLANKS[_picks[2]] == 0 else "SOUTH"
func flank_north() -> bool: return KNIGHT_FLANKS[_picks[2]] == 0
func ford_y() -> float: return FORDS[_picks[1]]
func formation() -> Dictionary: return PRIEST_FORMATIONS[_picks[3]]


## The road: camp edge, the ford's near bank, its far bank, the drawn bend, the gate's front.
func road() -> PackedVector2Array:
	var fy := ford_y()
	var out := PackedVector2Array([Vector2(-29.0, 0.0), Vector2(STREAM_X - 3.0, fy), Vector2(STREAM_X + STREAM_W + 3.0, fy)])
	for p: Vector2 in ROADS[_picks[0]]:
		out.append(p)
	out.append(GATE_FRONT)
	return out


## Where Halcyon's host comes from: the road's west end, off the map (Crusade War 4).
func entry_point() -> Vector2:
	return Vector2(ENTRY_X, road()[0].y)


## The ford: the one gap in the stream.
func ford() -> Rect2:
	return Rect2(STREAM_X, ford_y() - FORD_W * 0.5, STREAM_W, FORD_W)


## The water: the stream's two halves either side of the ford (blockers).
func stream() -> Array[Rect2]:
	var f := ford()
	var out: Array[Rect2] = []
	out.append(Rect2(STREAM_X, MAP.position.y, STREAM_W, f.position.y - MAP.position.y))
	out.append(Rect2(STREAM_X, f.end.y, STREAM_W, MAP.end.y - f.end.y))
	return out


## Our spear line across the road, east of the ford.
func host_line() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-4.0, -10.0), Vector2(-4.0, 10.0)])


## Twelve squad starts in the camp: two columns of six, indexed column * 6 + row.
func squad_starts() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for x: float in SQUAD_COLS:
		for y: float in SQUAD_ROWS:
			out.append(Vector2(x, y))
	return out


## Where each War Priest and Standard Bearer of the drawn formation stands at the start: a priest behind his squad, a bearer in front.
func priest_starts() -> Array[Vector2]:
	var f := formation()
	var s := squad_starts()
	var out: Array[Vector2] = []
	for i: int in f.priests:
		out.append(s[i] + Vector2(-float(f.depth), 0.0))
	return out


func bearer_starts() -> Array[Vector2]:
	var f := formation()
	var s := squad_starts()
	var out: Array[Vector2] = []
	for i: int in f.bearers:
		out.append(s[i] + Vector2(float(f.depth), 0.0))
	return out


func champion_start() -> Vector2:
	return CHAMPION_REARS[_picks[4]]


## The knights' charge: from the camp over the ford, then up to the hill (north) or along the wood's top edge (south).
func knight_line() -> PackedVector2Array:
	var fy := ford_y()
	var north := flank_north()
	var out := PackedVector2Array([Vector2(-29.0, -12.0 if north else 12.0), Vector2(STREAM_X - 3.0, fy),
		Vector2(STREAM_X + STREAM_W + 3.0, fy)])
	out.append(Vector2(4.0, -13.0) if north else Vector2(4.0, 11.0))
	return out
