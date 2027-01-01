class_name TownLayout
extends RefCounted
## Aldermere as pure data in ground units, laid out after concepts/TOWN REF/Town Visual and Scale Upgrade.png (the
## town scale upgrade): origin at the town centre, plan north = -y (on screen the north corner is the top, the Main
## Gate is on the lower-left wall and the Side Gate on the lower-right one). Town builds it; the Citadel's nine
## parts live in citadel.gd.
##
## Landmarks sit where the reference has them (read through a homography anchored on its corner towers); the
## Citadel, which the reference does not have, takes the north corner. The reference's walls are not a clean
## square; ours are.

const MAP := Rect2(-30, -30, 60, 60)
## Inside the town walls.
const TOWN := Rect2(-16, -16, 32, 32)
## The river across the south, and its branch up the west side to a waterfall at the map's edge.
const RIVER := Rect2(-30, 20.0, 60, 4.4)
const RIVER_WEST := Rect2(-30, -2.0, 3.6, 22.0)
const RIVERS := [RIVER, RIVER_WEST]
## Wall band thickness, inside TOWN's edge.
const WALL_T := 0.7
## Streets: the main north-south street from the cathedral through the market to the Main Gate; the main east-west
## street from the west wall to the Side Gate; a street along the cathedral's front; two long north-south streets;
## the lane from the Citadel's gate; and outside, the south road over the bridge and the east road.
const ROADS := [
	Rect2(2.0, -4.6, 1.4, 19.9), Rect2(-15.3, 8.3, 30.6, 1.4), Rect2(-15.3, -5.6, 30.6, 1.0),
	Rect2(-6.5, -15.3, 1.0, 30.6), Rect2(9.0, -15.3, 1.0, 30.6), Rect2(-11.0, -8.0, 1.0, 2.4),
	Rect2(2.0, 16.2, 1.4, 13.8), Rect2(16.2, 8.3, 13.8, 1.4),
]
const MARKET_SQUARE := Rect2(-3.5, -3.5, 8.5, 11.5)
## Market clutter, as the reference's square is busy with it: at the west rows' street ends, tables of goods and
## crate stacks with barrels; a cart by the fountain. Solid to people like the gardens (blockers()), and clear of the
## street, the aisles and the fountain.
const MARKET_PILES := [
	Rect2(0.25, -3.18, 0.5, 0.45), Rect2(0.25, -1.68, 0.5, 0.45), Rect2(0.25, -0.18, 0.5, 0.45), Rect2(0.25, 1.32, 0.5, 0.45),
	Rect2(0.25, 2.82, 0.5, 0.45), Rect2(-0.95, 4.3, 0.95, 0.5),
]
## The small plaza round the second fountain, in the north-east.
const FOUNTAIN_PLAZA := Rect2(9.8, -11.6, 3.2, 3.2)
const BARRACKS_YARD := Rect2(10.3, 6.0, 4.5, 2.1)
## The Citadel's ground (its nine parts stay inside) and its paved court, in the north corner.
const CITADEL_ORIGIN := Vector2(-10.5, -10.5)
const CITADEL_AREA := Rect2(-13.25, -12.85, 5.5, 4.7)
const CITADEL_COURT := Rect2(-13.4, -13.0, 5.8, 5.0)
## Reaching one of these means a citizen escaped: the south road and the east road at the map's edge.
const EXITS := [Vector2(2.7, 29.6), Vector2(29.6, 9.0)]

const CORNER_TOWER := 2.0
const WALL_TOWER := 1.6
## Wall towers along each run, at these offsets from its middle (gates keep their own towers).
const TOWER_AT := [-8.0, 0.0, 8.0]
## The gatehouses: a gate between two towers, the Main Gate on the south wall and the Side Gate on the east wall.
const MAIN_GATE := Rect2(1.7, 15.1, 2.0, 1.1)
const SIDE_GATE := Rect2(15.1, 8.0, 1.1, 2.0)
const GATE_TOWERS := [
	Rect2(0.1, 14.9, 1.6, 1.6), Rect2(3.7, 14.9, 1.6, 1.6),
	Rect2(14.9, 6.4, 1.6, 1.6), Rect2(14.9, 10.0, 1.6, 1.6),
]
## Ground in front of each gate kept clear of everything, where the fleeing crowd queues (up to the gatehouse's
## torches).
const GATE_PLAZAS := [Rect2(-0.6, 10.9, 6.6, 3.3), Rect2(10.6, 9.8, 3.6, 3.8)]

## The cathedral, facing the market across the street along its front.
const TEMPLE := Rect2(-1.3, -11.8, 4.2, 6.2)
const BARRACKS := Rect2(10.3, 3.9, 4.4, 1.9)
## The workshop hall and the forge, in the east quarter beside the barracks.
const WORKSHOP := Rect2(10.2, -1.3, 2.6, 1.5)
const SMITHY := Rect2(13.0, -1.6, 1.5, 1.25)
## The taverns: north (by the Citadel's lane), west of the market, and east of the market.
const TAVERNS := [Rect2(-9.6, -7.6, 2.4, 1.5), Rect2(-5.3, -0.6, 1.6, 2.4), Rect2(5.6, 2.4, 2.8, 1.8)]
const TAVERN := Rect2(5.6, 2.4, 2.8, 1.8)
## Working ground the reference fills with props: tables on the east tavern's patio, barrels and crates in the
## blacksmith's yard. People walk round them (see blockers()).
const TAVERN_PATIO := Rect2(5.8, 4.2, 2.4, 0.42)
const SMITHY_YARD := Rect2(13.1, -0.2, 1.3, 0.55)
## The carpenter's yard in the south-east corner, under the Side Gate's queue: an open timber shed, and a log pile
## on a blocker beside it.
const CARPENTER := Rect2(11.6, 13.1, 2.3, 1.15)
const CARPENTER_YARD := Rect2(10.4, 13.55, 0.9, 0.7)
const YARDS := [TAVERN_PATIO, SMITHY_YARD, CARPENTER_YARD]
const BRIDGE := Rect2(1.7, 18.4, 2.0, 7.6)
## The market fountain and the north-east plaza's (built after the Citadel so every other building keeps its seed).
const FOUNTAIN := Rect2(0.2, 5.1, 1.2, 1.2)
const FOUNTAINS := [Rect2(0.2, 5.1, 1.2, 1.2), Rect2(10.8, -10.6, 1.2, 1.2)]
## Wells: the town's water points besides the fountains (citizens gather at them; fire response draws from them
## later), in the western quarters, which have no fountain. Each stands on open ground clear of the houses, the streets
## and the gate queues, where no building in front hides it; the east has no such ground (its open spots lie behind
## the tavern or in the Side Gate's queue), and the market fountain serves it. Built after the fountains.
const WELLS := [Rect2(-11.9, -13.8, 0.5, 0.5), Rect2(-14.1, 1.6, 0.5, 0.5), Rect2(-9.1, 13.5, 0.5, 0.5)]
## The Bell Tower (v0.05): a tall stone tower with an open belfry, east of the market, where the bellkeeper spreads
## the alarm (BellNetwork). Built last, so every other building keeps its seed.
const BELL_TOWER := Rect2(7.0, 0.8, 1.1, 1.1)
const BELL_TOWER_H := 60.0
## Market stalls packed as the reference's are: rows 1.5 apart (0.8 aisles between them) of three stalls west of
## the main street, leaving a walkway along it for the piles; a column east of it; none within 0.6 of the fountain.
const STALLS := [
	Rect2(-3.3, -3.3, 0.9, 0.7), Rect2(-2.1, -3.3, 0.9, 0.7), Rect2(-0.9, -3.3, 0.9, 0.7), Rect2(-3.3, -1.8, 0.9, 0.7),
	Rect2(-2.1, -1.8, 0.9, 0.7), Rect2(-0.9, -1.8, 0.9, 0.7), Rect2(-3.3, -0.3, 0.9, 0.7), Rect2(-2.1, -0.3, 0.9, 0.7),
	Rect2(-0.9, -0.3, 0.9, 0.7), Rect2(-3.3, 1.2, 0.9, 0.7), Rect2(-2.1, 1.2, 0.9, 0.7), Rect2(-0.9, 1.2, 0.9, 0.7),
	Rect2(-3.3, 2.7, 0.9, 0.7), Rect2(-2.1, 2.7, 0.9, 0.7), Rect2(-0.9, 2.7, 0.9, 0.7), Rect2(-3.3, 4.2, 0.9, 0.7),
	Rect2(-2.1, 4.2, 0.9, 0.7), Rect2(-3.3, 5.7, 0.9, 0.7), Rect2(-2.1, 5.7, 0.9, 0.7), Rect2(-3.3, 7.2, 0.9, 0.7),
	Rect2(-2.1, 7.2, 0.9, 0.7), Rect2(-0.9, 7.2, 0.9, 0.7), Rect2(3.7, -3.3, 0.9, 0.7), Rect2(3.7, -1.8, 0.9, 0.7),
	Rect2(3.7, -0.3, 0.9, 0.7), Rect2(3.7, 1.2, 0.9, 0.7), Rect2(3.7, 2.7, 0.9, 0.7), Rect2(3.7, 4.2, 0.9, 0.7),
	Rect2(3.7, 5.7, 0.9, 0.7), Rect2(3.7, 7.2, 0.9, 0.7),
]
## For each of STALLS the step, in pixels on the screen, at which a shopper before it is seen past the next stall's awning (drawing only,
## ElbowRoom); none where he is seen as it is, or no step helps. Measured with tools/dev/stall_spots.gd: move a stall, measure again.
const STALL_STEPS: Array[Vector2] = [
	Vector2(-7, -8), Vector2(16, 3), Vector2(16, 3), Vector2(16, 3), Vector2.ZERO, Vector2(12, 6), Vector2(16, 3), Vector2.ZERO, Vector2(12, 6),
	Vector2(16, 3), Vector2(16, 3), Vector2(16, 3), Vector2(-7, -8), Vector2(16, 3), Vector2(-5, 2), Vector2(16, 3), Vector2(16, 3), Vector2.ZERO,
	Vector2.ZERO, Vector2(-5, 2), Vector2(-5, 2), Vector2(-5, 2), Vector2.ZERO, Vector2.ZERO, Vector2(16, 3), Vector2(16, 3), Vector2(16, 3),
	Vector2(16, 3), Vector2.ZERO, Vector2(-5, 2),
]
## Farm fields outside the walls: north, south of the river, and east.
const FIELDS := [
	Rect2(-24, -28, 5, 3.5), Rect2(-18, -28, 5, 3.5), Rect2(0, -28, 5, 3.5), Rect2(6, -28, 5, 3.5), Rect2(12, -27, 5, 3.5),
	Rect2(-24, 25.9, 5, 3.4), Rect2(-17, 25.9, 5, 3.4), Rect2(6, 25.9, 5, 3.4), Rect2(13, 25.9, 5, 3.4), Rect2(19, 13, 5, 3.5),
]
## The mills: a windmill among the north farms, a watermill on the south bank west of the bridge.
const WINDMILL := Rect2(-11.9, -24.9, 0.9, 0.9)
const WATERMILL := Rect2(-6.9, 25.0, 2.4, 1.9)
## Fenced pastures with sheep and cows: north, and east of the Side Gate's road.
const PASTURES := [Rect2(-9.8, -26.8, 5.8, 5.0), Rect2(18.5, 1.5, 7.0, 5.5)]
## The countryside the floor and decor dress Aldermere with (AldermereCity hands these over; they were TownFloor's and
## TownDecor's own lists until the capital).
## Decorative dirt trails through the meadow, forest and farms (ground units), all clear of the walls and the river.
const TRAILS := [
	[Vector2(-26, -19.5), Vector2(-18, -18.8), Vector2(-10, -20.2), Vector2(-2, -19.2), Vector2(6, -20.4),
		Vector2(14, -19.0), Vector2(26, -20.0)],
	[Vector2(-3.0, -19.4), Vector2(-3.5, -24.0), Vector2(-2.5, -29.5)],
	[Vector2(-14.0, -19.2), Vector2(-14.8, -23.5), Vector2(-15.5, -29.5)],
	[Vector2(-19.5, -26), Vector2(-20.2, -18), Vector2(-19.0, -10), Vector2(-20.5, -4), Vector2(-19.4, 4),
		Vector2(-20.2, 12), Vector2(-19.2, 17.5)],
	[Vector2(19.5, -26), Vector2(20.2, -18), Vector2(19.0, -10), Vector2(20.4, -2), Vector2(19.4, 0.6)],
	[Vector2(-26, 29.5), Vector2(-12, 29.0), Vector2(1.5, 29.4)],
	[Vector2(4.0, 29.4), Vector2(14, 29.0), Vector2(26, 29.6)],
	[Vector2(17.2, 11.4), Vector2(22, 11.8), Vector2(27, 11.2)],
]
## Roads outside the walls, painted as trails 0.5 wide: the south road to the bridge and on from its far end, the east
## road.
const ROAD_TRAILS := [
	[Vector2(2.7, 16.2), Vector2(2.7, 18.8)],
	[Vector2(2.7, 25.8), Vector2(2.8, 27.5), Vector2(2.6, 30.0)],
	[Vector2(16.2, 9.0), Vector2(22, 9.1), Vector2(30, 8.9)],
]
## Grey rocky outcrops in the woods, as the reference's cliffs break its forest: [centre, radius] in ground units,
## clear of the trails, fields, pastures and river.
const OUTCROPS := [
	[Vector2(-26.5, -22.0), 1.8], [Vector2(-25.5, -9.0), 2.0], [Vector2(8.5, -22.5), 1.4], [Vector2(25.0, -12.0), 2.0],
	[Vector2(26.5, 21.0), 1.6],
]
## Each gate plaza's rosette (centre, radius): inside its queue fan, where no house stands, and clear of the barracks
## yard.
const ROSETTES := [[Vector2(2.7, 12.55), 1.49], [Vector2(12.2, 9.9), 1.3]]
## Rowing boats on the rivers, the scarecrows on the field edges, the signposts by the roads and the carts by the farms.
const BOATS := [Vector2(-11.0, 21.4), Vector2(7.8, 22.6), Vector2(-20.5, 22.0), Vector2(-28.2, 9.0), Vector2(14.0, 21.2)]
const SCARECROWS := [Vector2(-16.0, -24.0), Vector2(2.5, -24.0), Vector2(8.5, 28.9), Vector2(-14.5, 28.9)]
const SIGNPOSTS := [Vector2(21.0, 10.9), Vector2(4.6, 27.0)]
const CARTS := [Vector2(-1.0, 27.6), Vector2(22.0, 12.6), Vector2(-15.5, -21.5)]
## The postern (v0.05): a small door in the south wall where the long west street meets it, the way down to the
## dock. It is the wall piece standing on this point, built as a gate instead (so every building keeps its seed),
## and open only in a town with river boats (Crowd.spawn() bars it otherwise).
const POSTERN_AT := Vector2(-5.75, 15.65)
## The dock: a pier out from the north bank below the postern, where the ship is moored -- the river boats' landing
## (v0.05). It stood on the far bank until then, where nobody from town could reach it without the bridge. Built
## last, a structure people walk onto (Kind.BRIDGE, tagged dock).
const DOCK := Rect2(-7.1, 19.6, 3.0, 1.0)
const DOCK_H := 3.0
## The bank between the postern and the dock where people wait for the boat, kept clear of decor; and where the ship
## lies moored.
const DOCK_WAIT := Rect2(-7.9, 16.6, 4.6, 3.0)
const SHIP_AT := Vector2(-5.6, 21.35)
## Farmhouses by the fields.
const BARNS := [Rect2(-12.5, -28.4, 1.3, 1.5), Rect2(18.0, -26.5, 1.3, 1.5), Rect2(-10.0, 26.2, 1.3, 1.5),
	Rect2(19.5, 17.2, 1.3, 1.5)]
## Torch posts: the market's corners, inside the Main Gate, outside the Side Gate, at the Citadel's gate and the
## cathedral's steps.
const TORCHES := [
	Vector2(-3.8, -3.8), Vector2(5.1, -3.8), Vector2(-3.8, 8.0), Vector2(5.1, 8.0),
	Vector2(1.3, 14.4), Vector2(3.9, 14.4), Vector2(16.8, 7.5), Vector2(16.8, 10.3),
	Vector2(-11.5, -7.6), Vector2(-9.9, -7.9), Vector2(-0.9, -4.3), Vector2(3.6, -4.3),
]
## Street lamps along the streets' edges.
const LAMPS := [
	Vector2(-12.5, 8.0), Vector2(-8.2, 9.8), Vector2(-4.5, 8.0), Vector2(6.8, 9.8), Vector2(11.35, 13.3),
	Vector2(-12.5, -4.4), Vector2(-8.2, -5.8), Vector2(6.8, -4.4), Vector2(12.2, -5.8),
	Vector2(-0.9, 11.2), Vector2(6.3, 11.2), Vector2(-5.3, -11.0), Vector2(-5.3, 3.5), Vector2(10.2, -2.5), Vector2(10.2, 12.5),
	# The market's walkway, at the heads of two aisles.
	Vector2(1.65, -0.8), Vector2(1.65, 3.7),
]
## Residential blocks between the streets, each filled with a loose grid of cottages (see houses()).
const DISTRICTS := [
	Rect2(-15.2, -15.2, 8.6, 9.5), Rect2(-5.4, -15.2, 4.0, 9.5), Rect2(3.0, -15.2, 5.9, 9.5), Rect2(10.1, -15.2, 5.1, 9.5),
	Rect2(-15.2, -4.5, 8.6, 12.7), Rect2(5.1, -4.5, 3.8, 12.7), Rect2(-15.2, 9.8, 8.6, 5.4), Rect2(-5.4, 9.8, 7.3, 5.4),
	Rect2(3.5, 9.8, 5.4, 5.4), Rect2(10.1, 9.8, 5.1, 5.4),
]
## Grid spacing of the cottages: the reference's cottages stand about 2 units apart.
const HOUSE_CELL := Vector2(1.75, 1.8)
## A cottage's footprint, turned either way.
const HOUSE_WIDE := Vector2(0.95, 0.75)
const HOUSE_DEEP := Vector2(0.75, 0.95)
## A two-storey townhouse's footprint, turned either way, and the share of house spots that get one: the reference's
## streets are lined with them.
const TOWNHOUSE_WIDE := Vector2(1.3, 0.95)
const TOWNHOUSE_DEEP := Vector2(0.95, 1.3)
const TOWNHOUSE_SHARE := 0.3
## Open ground kept between a cottage and any street, and between a cottage and the walls.
const STREET_CLEAR := 0.6
## The south quarter (districts from this y down to the wall) gets its corners filled (_infill()): the scan's step,
## and the open ground kept between an infill house and any other.
const SOUTH_ROW := 9.8
## Street life (street_props()): a prop every STREET_PROP_STEP along each side of the streets inside the walls, the
## two sides staggered, STREET_PROP_GAP off the street's edge in the margin before the houses (so the cells people
## walk in the street itself stay open).
const STREET_PROP_STEP := 1.75
const STREET_PROP_GAP := 0.15
enum Prop { CART, BENCH, CRATES, BARRELS, LAMP }
## Each prop's blocker: its length along the street and its depth across it. A cart stands along its street.
const PROP_SIZE := {
	Prop.CART: Vector2(1.5, 0.66), Prop.BENCH: Vector2(0.7, 0.25), Prop.CRATES: Vector2(0.55, 0.4),
	Prop.BARRELS: Vector2(0.5, 0.3), Prop.LAMP: Vector2(0.25, 0.25),
}
const INFILL_STEP := 0.25
const INFILL_GAP := 0.5
const WALL_CLEAR := 1.0
## A garden plot's sides (ground units), and the open ground kept between it and any street.
const GARDEN_LONG := 1.0
const GARDEN_SHORT := 0.45
## Gap between a garden and its cottage.
const GARDEN_GAP := 0.18
const GARDEN_STREET_CLEAR := 0.7
## The share of cottages that try for a garden.
const GARDEN_CHANCE := 0.85
const TREE_SIZE := Vector2(0.7, 0.7)
## Trees in town, between the cottages, and the share of candidate spots that get one.
const TOWN_TREE := Vector2(0.45, 0.45)
const TOWN_TREE_CHANCE := 0.8
## Street trees: spacing along each side of a street, the share of spots that get one, how far off the street's edge
## they stand, and how far they keep from any other street (a junction).
const STREET_TREE_STEP := 2.2
const STREET_TREE_CHANCE := 0.85
const STREET_TREE_GAP := 0.3
const STREET_TREE_JUNCTION := 0.9


## A wall run is built in short pieces instead of one long slab. A building sorts against the rest of the town
## by the screen point of its south-east corner, which is the corner nearest the camera -- fine for a house,
## wrong for a fifteen-unit wall, because that one corner put the whole north run in front of the north-west
## district, the market and all nine parts of the Citadel. A piece this long still sorts correctly against
## anything standing half a unit behind it, and a blast now takes a hole out of a wall instead of the side.
const WALL_PIECE := 1.2


## One wall run cut into pieces along its length. A run shorter than a piece comes back whole.
static func wall_pieces(r: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var along_x := r.size.x >= r.size.y
	var run: float = r.size.x if along_x else r.size.y
	var count := maxi(1, ceili(run / WALL_PIECE))
	var step := run / float(count)
	for i in count:
		var at := step * float(i)
		var pos: Vector2 = r.position + (Vector2(at, 0.0) if along_x else Vector2(0.0, at))
		var size: Vector2 = Vector2(step, r.size.y) if along_x else Vector2(r.size.x, step)
		out.append(Rect2(pos, size))
	return out


## The four corner towers, centred 0.3 inside each corner so they stand mostly out of it.
static func corner_towers() -> Array[Rect2]:
	return ring_corner_towers(TOWN)


## Towers along the runs, at TOWER_AT from each run's middle, moved along the wall off any street that ends there,
## and left out where a gatehouse stands.
static func wall_towers() -> Array[Rect2]:
	return ring_wall_towers(TOWN, ROADS, _gate_blocks(), TOWER_AT)


## The wall runs between the towers and gatehouses: each side's band, less whatever stands on it.
static func walls() -> Array[Rect2]:
	return ring_walls(TOWN, ROADS, _rect_array(GATE_TOWERS), _rect_array([MAIN_GATE, SIDE_GATE]), TOWER_AT)


## A town tower's art tag (ring_door_tag()) against Aldermere's two gatehouses.
static func door_tag(r: Rect2, runs: Array[Rect2]) -> StringName:
	return ring_door_tag(r, runs, _rect_array([MAIN_GATE, SIDE_GATE]))


## Aldermere's gate towers then gatehouses: what a wall tower keeps clear of.
static func _gate_blocks() -> Array[Rect2]:
	return _rect_array(GATE_TOWERS + [MAIN_GATE, SIDE_GATE])


static func _rect_array(a: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.assign(a)
	return out


# --- Wall rings: the same walls, towers and gatehouses round any rect (Aldermere's TOWN, the capital's two rings) --

## The four corner towers of the ring `ring`, centred 0.3 inside each corner so they stand mostly out of it.
static func ring_corner_towers(ring: Rect2) -> Array[Rect2]:
	var h := CORNER_TOWER * 0.5
	var out: Array[Rect2] = []
	for c: Vector2 in [ring.position, Vector2(ring.end.x, ring.position.y), ring.end, Vector2(ring.position.x, ring.end.y)]:
		var centre := c + (ring.get_center() - c).sign() * 0.3
		out.append(Rect2(centre - Vector2(h, h), Vector2(CORNER_TOWER, CORNER_TOWER)))
	return out


## Towers along the ring's runs, at `tower_at` from each run's middle, moved along the wall off any of `roads` (rects)
## that ends there, and left out where one of `gate_blocks` (gatehouses and their towers) stands, or where the offset
## would reach a corner tower (a short run).
static func ring_wall_towers(ring: Rect2, roads: Array, gate_blocks: Array[Rect2], tower_at: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var h := WALL_TOWER * 0.5
	var mid := WALL_T * 0.5
	var centre := ring.get_center()
	for off: float in tower_at:
		for side in 4:
			var half: float = (ring.size.x if side % 2 == 0 else ring.size.y) * 0.5
			if absf(off) > half - CORNER_TOWER - WALL_TOWER:
				continue
			for nudge: float in [0.0, -1.4, 1.4]:
				var o := off + nudge
				var c: Vector2 = [Vector2(centre.x + o, ring.position.y + mid), Vector2(ring.position.x + mid, centre.y + o),
					Vector2(centre.x + o, ring.end.y - mid), Vector2(ring.end.x - mid, centre.y + o)][side]
				var r := Rect2(c - Vector2(h, h), Vector2(WALL_TOWER, WALL_TOWER))
				var on_road := false
				for road: Rect2 in roads:
					on_road = on_road or road.grow(0.3).intersects(r)
				if on_road:
					continue
				var clear := true
				for g: Rect2 in gate_blocks:
					clear = clear and not g.grow(0.6).intersects(r)
				if clear:
					out.append(r)
				break
	return out


## The ring's wall runs between the towers and gatehouses: each side's band, less whatever stands on it.
static func ring_walls(ring: Rect2, roads: Array, gate_towers: Array[Rect2], gates: Array[Rect2],
		tower_at: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var blocks: Array[Rect2] = gate_towers + gates
	var blocking: Array[Rect2] = ring_corner_towers(ring) + ring_wall_towers(ring, roads, blocks, tower_at)
	for g: Rect2 in blocks:
		blocking.append(g)
	var bands := [
		Rect2(ring.position.x, ring.position.y, ring.size.x, WALL_T), Rect2(ring.position.x, ring.end.y - WALL_T, ring.size.x, WALL_T),
		Rect2(ring.position.x, ring.position.y, WALL_T, ring.size.y), Rect2(ring.end.x - WALL_T, ring.position.y, WALL_T, ring.size.y),
	]
	for band: Rect2 in bands:
		var along_x := band.size.x >= band.size.y
		var cuts: Array = []
		for b: Rect2 in blocking:
			if b.intersects(band):
				cuts.append([b.position.x, b.end.x] if along_x else [b.position.y, b.end.y])
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var at: float = band.position.x if along_x else band.position.y
		var end: float = band.end.x if along_x else band.end.y
		for c: Array in cuts:
			if c[0] - at > 0.05:
				out.append(Rect2(at, band.position.y, c[0] - at, band.size.y) if along_x \
					else Rect2(band.position.x, at, band.size.x, c[0] - at))
			at = maxf(at, c[1])
		if end - at > 0.05:
			out.append(Rect2(at, band.position.y, end - at, band.size.y) if along_x \
				else Rect2(band.position.x, at, band.size.x, end - at))
	return out


## A gatehouse in the ring's wall at `at` (a point on or near one of its sides): {gate, towers}. The gate is 2.0 along
## the wall and 1.1 across it, on the wall band's middle, between two WALL_TOWER towers (as Aldermere's Main Gate).
static func ring_gatehouse(ring: Rect2, at: Vector2) -> Dictionary:
	var mid := WALL_T * 0.5
	var d := [absf(at.y - ring.position.y), absf(at.x - ring.position.x), absf(at.y - ring.end.y), absf(at.x - ring.end.x)]
	var side := d.find(d.min())
	var t := WALL_TOWER
	var towers: Array[Rect2] = []
	var gate: Rect2
	if side % 2 == 0:
		var y: float = (ring.position.y + mid) if side == 0 else (ring.end.y - mid)
		gate = Rect2(at.x - 1.0, y - 0.55, 2.0, 1.1)
		towers.append(Rect2(at.x - 1.0 - t, y - t * 0.5, t, t))
		towers.append(Rect2(at.x + 1.0, y - t * 0.5, t, t))
	else:
		var x: float = (ring.position.x + mid) if side == 1 else (ring.end.x - mid)
		gate = Rect2(x - 0.55, at.y - 1.0, 1.1, 2.0)
		towers.append(Rect2(x - t * 0.5, at.y - 1.0 - t, t, t))
		towers.append(Rect2(x - t * 0.5, at.y + 1.0, t, t))
	return {"gate": gate, "towers": towers}


## A ring tower's art tag: which of its two visible faces a wall walk enters, so its sprite shows a doorway there.
## On screen a tower shows its south side (the left face) and its east side (the right face); walls and gates meeting
## its west or north side join hidden faces. A wall run (the postern is a piece of one) enters at the wall's walk
## height (LOW); a gatehouse (one of `gates`) at its higher walkway (HIGH, "_hi"). The tag is "door_" + the east part
## ("e" / "e_hi") then the south part ("s" / "s_hi"), joined by "_": "door_e", "door_s_hi", "door_e_s",
## "door_e_hi_s". A tower joined on no visible face keeps "". Art only: SpriteArt.name_for maps it to
## town_tower[_corner]_<suffix>.
static func ring_door_tag(r: Rect2, runs: Array[Rect2], gates: Array[Rect2]) -> StringName:
	var parts: Array[String] = []
	for face in ["e", "s"]:
		var low := false
		var high := false
		for w: Rect2 in runs:
			low = low or _meets(r, w, face)
		for g: Rect2 in gates:
			high = high or _meets(r, g, face)
		if high:
			parts.append(face + "_hi")
		elif low:
			parts.append(face)
	return &"" if parts.is_empty() else StringName("door_" + "_".join(PackedStringArray(parts)))


## A wall ring's structures, laid out as structures() lays out Aldermere's: the runs in pieces (the piece holding
## `postern_at` a postern gate), the corner towers, the wall towers, the gate towers, then the gatehouses (each tagged
## `gate_tags[i]` where given).
static func ring_structures(ring: Rect2, roads: Array, gate_towers: Array[Rect2], gates: Array[Rect2], tower_at: Array,
		postern_at := Vector2.INF, gate_tags: Array[StringName] = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var runs := ring_walls(ring, roads, gate_towers, gates, tower_at)
	for r: Rect2 in runs:
		for piece in wall_pieces(r):
			if piece.has_point(postern_at):
				_add(out, piece, 34.0, Structure.Kind.GATE, &"gate", &"postern")
			else:
				_add(out, piece, 34.0, Structure.Kind.CASTLE_WALL, &"wall")
	for r: Rect2 in ring_corner_towers(ring):
		_add(out, r, 50.0, Structure.Kind.KEEP, &"tower", ring_door_tag(r, runs, gates))
	for r: Rect2 in ring_wall_towers(ring, roads, gate_towers + gates, tower_at):
		_add(out, r, 46.0, Structure.Kind.KEEP, &"tower", ring_door_tag(r, runs, gates))
	for r: Rect2 in gate_towers:
		_add(out, r, 52.0, Structure.Kind.KEEP, &"tower", ring_door_tag(r, runs, gates))
	for i in gates.size():
		_add(out, gates[i], 34.0, Structure.Kind.GATE, &"gate", gate_tags[i] if i < gate_tags.size() else &"")
	return out


## Whether `o` stands against tower `r`'s east ("e": o starts at r's east edge, overlapping it in y) or south ("s")
## side.
static func _meets(r: Rect2, o: Rect2, face: String) -> bool:
	const EPS := 0.05
	if face == "e":
		return absf(o.position.x - r.end.x) < EPS and o.position.y < r.end.y - EPS and o.end.y > r.position.y + EPS
	return absf(o.position.y - r.end.y) < EPS and o.position.x < r.end.x - EPS and o.end.x > r.position.x + EPS


## Every building except the Citadel and the fountains, as {rect, height, kind, role, tag}.
static func structures() -> Array[Dictionary]:
	# The walls, towers and gatehouses (ring_structures(), shared with the capital's rings).
	var out := ring_structures(TOWN, ROADS, _rect_array(GATE_TOWERS), _rect_array([MAIN_GATE, SIDE_GATE]), TOWER_AT,
		POSTERN_AT)
	_add(out, TEMPLE, 56.0, Structure.Kind.TEMPLE, &"temple", &"cathedral")
	_add(out, BARRACKS, 36.0, Structure.Kind.BARRACKS, &"barracks")
	for r: Rect2 in STALLS:
		_add(out, r, 10.0, Structure.Kind.MARKET_STALL, &"market")
	var house_rects := houses()
	for i in house_rects.size():
		if is_townhouse(house_rects[i]):
			_add(out, house_rects[i], 28.0 + float(i * 7 % 3), Structure.Kind.HOUSE, &"house", &"townhouse")
		else:
			_add(out, house_rects[i], 15.0 + float(i * 7 % 5), Structure.Kind.HOUSE, &"house")
	for r: Rect2 in TAVERNS:
		_add(out, r, 30.0, Structure.Kind.HOUSE, &"house", &"tavern")
	_add(out, SMITHY, 20.0, Structure.Kind.HOUSE, &"house", &"smithy")
	_add(out, WORKSHOP, 22.0, Structure.Kind.HOUSE, &"house", &"workshop")
	_add(out, BRIDGE, 6.0, Structure.Kind.BRIDGE, &"bridge", &"stone")
	for r: Rect2 in FIELDS:
		_add(out, r, 3.0, Structure.Kind.FARM_FIELD, &"farm")
	for r: Rect2 in BARNS:
		_add(out, r, 20.0, Structure.Kind.HOUSE, &"farm")
	_add(out, WINDMILL, 60.0, Structure.Kind.HOUSE, &"farm", &"windmill")
	_add(out, WATERMILL, 34.0, Structure.Kind.HOUSE, &"farm", &"watermill")
	var tree_spots := trees()
	for i in tree_spots.size():
		_add(out, Rect2(tree_spots[i], TREE_SIZE), 26.0 + float(i % 3) * 3.0, Structure.Kind.TREE, &"decor")
	for p: Vector2 in TORCHES:
		_add(out, Rect2(p, Vector2(0.2, 0.2)), 16.0, Structure.Kind.TORCH, &"decor")
	for p: Vector2 in LAMPS:
		_add(out, Rect2(p, Vector2(0.2, 0.2)), 18.0, Structure.Kind.TORCH, &"decor", &"lamp")
	var town_trees := town_trees()
	for i in town_trees.size():
		_add(out, Rect2(town_trees[i], TOWN_TREE), 25.0 + float(i % 3) * 2.0, Structure.Kind.TREE, &"decor", &"oak")
	_add(out, CARPENTER, 20.0, Structure.Kind.HOUSE, &"house", &"carpenter")
	_add(out, BELL_TOWER, BELL_TOWER_H, Structure.Kind.KEEP, &"tower", &"bell_tower")
	_add(out, DOCK, DOCK_H, Structure.Kind.BRIDGE, &"dock", &"dock")
	return out


## Everything a cottage must keep clear of: the landmarks, yards, gate plazas and the Citadel's ground.
static func _landmarks() -> Array[Rect2]:
	var out: Array[Rect2] = [TEMPLE, BARRACKS, BARRACKS_YARD, WORKSHOP, SMITHY, CARPENTER, BELL_TOWER, MARKET_SQUARE,
		FOUNTAIN_PLAZA, CITADEL_COURT]
	for r: Rect2 in TAVERNS + YARDS:
		out.append(r)
	return out


## Cottage footprints: a loose grid in every district at the reference's density, each turned and nudged by a
## hash so the blocks are not a chessboard, kept STREET_CLEAR from every street and WALL_CLEAR inside the walls,
## and left out wherever a landmark or a yard stands or a gate's queue waits (queue_fans()). Worked out once: it takes 40 ms, and the town's
## build asks many times.
static func houses() -> Array[Rect2]:
	if _houses.is_empty():
		_houses = _plan_houses()
	return _houses.duplicate()


static var _houses: Array[Rect2] = []


static func _plan_houses() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var inner := TOWN.grow(-WALL_T - WALL_CLEAR)
	var keep_clear := _landmarks()
	var n := 0
	for d: Rect2 in DISTRICTS:
		var cols := maxi(int(d.size.x / HOUSE_CELL.x), 1)
		var rows := maxi(int(d.size.y / HOUSE_CELL.y), 1)
		var cell := Vector2(d.size.x / cols, d.size.y / rows)
		for j in rows:
			for i in cols:
				n += 1
				var c := d.position + cell * Vector2(i + 0.5, j + 0.5)
				var wide := _unit(n * 3) < 0.55
				var size: Vector2 = HOUSE_WIDE if wide else HOUSE_DEEP
				if _unit(n * 3 + 5) < TOWNHOUSE_SHARE:
					size = TOWNHOUSE_WIDE if wide else TOWNHOUSE_DEEP
				var room := (cell - size) * 0.5 - Vector2(0.25, 0.25)
				c += Vector2((_unit(n * 3 + 1) - 0.5) * 2.0 * maxf(room.x, 0.0) * 0.6,
					(_unit(n * 3 + 2) - 0.5) * 2.0 * maxf(room.y, 0.0) * 0.6)
				var h := _off_streets(Rect2(c - size * 0.5, size))
				if not inner.encloses(h):
					continue
				var clear := true
				for k in keep_clear:
					clear = clear and not h.grow(0.35).intersects(k)
				for road: Rect2 in ROADS:
					clear = clear and not h.grow(0.5).intersects(road)
				clear = clear and not in_queue_fan(h.grow(0.35))
				if clear:
					out.append(h)
	_infill(out, inner, keep_clear)
	return out


## The south quarter's corners the grid leaves empty round the gate queues, filled: a scan every INFILL_STEP over the
## southern districts, from the wall up, puts a townhouse, else a cottage, wherever one fits clear of the streets, the queues, the
## landmarks and INFILL_GAP from every other house (a cell's passage between them).
static func _infill(out: Array[Rect2], inner: Rect2, keep_clear: Array[Rect2]) -> void:
	for d: Rect2 in DISTRICTS:
		if d.position.y < SOUTH_ROW:
			continue
		# From the wall up, so the new houses line the wall's inner strip as the reference's do.
		var y := d.end.y
		while y > d.position.y:
			var x := d.position.x
			while x < d.end.x:
				for size: Vector2 in [TOWNHOUSE_WIDE, HOUSE_WIDE, HOUSE_DEEP]:
					var h := Rect2(Vector2(x, y - size.y), size)
					if _infill_fits(h, out, inner, keep_clear):
						out.append(h)
						break
				x += INFILL_STEP
			y -= INFILL_STEP


static func _infill_fits(h: Rect2, others: Array[Rect2], inner: Rect2, keep_clear: Array[Rect2]) -> bool:
	if not inner.encloses(h) or in_queue_fan(h.grow(0.35)):
		return false
	for road: Rect2 in ROADS:
		if h.grow(STREET_CLEAR).intersects(road):
			return false
	for k in keep_clear:
		if h.grow(0.35).intersects(k):
			return false
	for o in others:
		if o.grow(INFILL_GAP).intersects(h):
			return false
	return true


## Whether a house footprint from houses() is a two-storey townhouse (by its size).
static func is_townhouse(r: Rect2) -> bool:
	return r.get_area() > HOUSE_WIDE.x * HOUSE_WIDE.y * 1.4


## A cottage nudged back from every street so at least STREET_CLEAR of open ground runs beside each road: with
## less, one grid cell of passage is left and a crowd fleeing to a gate jams in it.
static func _off_streets(h: Rect2) -> Rect2:
	for road: Rect2 in ROADS:
		if not h.grow(STREET_CLEAR).intersects(road):
			continue
		if road.size.y > road.size.x:
			if h.get_center().x < road.get_center().x:
				h.position.x = minf(h.position.x, road.position.x - STREET_CLEAR - h.size.x)
			else:
				h.position.x = maxf(h.position.x, road.end.x + STREET_CLEAR)
		else:
			if h.get_center().y < road.get_center().y:
				h.position.y = minf(h.position.y, road.position.y - STREET_CLEAR - h.size.y)
			else:
				h.position.y = maxf(h.position.y, road.end.y + STREET_CLEAR)
	return h


## Fenced vegetable gardens beside the cottages, as in the reference: a plot along one of a cottage's sides (those
## facing the camera first), on the block's lawn, kept clear of the streets, the other buildings, the town's trees
## and each other. They are solid to people (WalkGrid stamps them), so decor drawn on them never has anyone
## walking through its fence.
static func gardens() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var others: Array[Rect2] = houses()
	others.append_array(_landmarks())
	others.append(SMITHY)
	var trees: Array[Rect2] = []
	for p in town_trees():
		trees.append(Rect2(p, TOWN_TREE))
	var blocks: Array[Rect2] = []
	for d: Rect2 in DISTRICTS:
		blocks.append(d.grow(-0.05))
	var hs := houses()
	for i in hs.size():
		if _unit(i * 11 + 3) > GARDEN_CHANCE:
			continue
		var h := hs[i]
		var long_x := minf(h.size.x + 0.2, GARDEN_LONG)
		var long_y := minf(h.size.y + 0.2, GARDEN_LONG)
		var sides := [
			Rect2(Vector2(h.position.x - 0.05, h.end.y + GARDEN_GAP), Vector2(long_x, GARDEN_SHORT)),
			Rect2(Vector2(h.end.x + GARDEN_GAP, h.position.y - 0.05), Vector2(GARDEN_SHORT, long_y)),
			Rect2(Vector2(h.position.x - 0.05, h.position.y - GARDEN_GAP - GARDEN_SHORT), Vector2(long_x, GARDEN_SHORT)),
			Rect2(Vector2(h.position.x - GARDEN_GAP - GARDEN_SHORT, h.position.y - 0.05), Vector2(GARDEN_SHORT, long_y)),
		]
		var order := [0, 1, 3, 2] if _unit(i * 11 + 4) < 0.5 else [1, 0, 3, 2]
		for k in 4:
			var plot: Rect2 = sides[order[k]]
			var ok := false
			for bl in blocks:
				ok = ok or bl.encloses(plot)
			for road: Rect2 in ROADS:
				ok = ok and not road.grow(GARDEN_STREET_CLEAR).intersects(plot)
			ok = ok and not in_queue_fan(plot.grow(0.1))
			for o in others:
				ok = ok and not o.grow(0.1).intersects(plot)
			for t in trees:
				ok = ok and not t.intersects(plot)
			for g in out:
				ok = ok and not g.grow(0.45).intersects(plot)
			if ok:
				out.append(plot)
				break
	return out


## queue_fans() with its default margin, worked out once (in_queue_fan() runs for every candidate house and tree).
static var _fans: Array[PackedVector2Array] = []


## Each gate's queue fan: the ground Crowd.queue_spots() lays its waiting rows on, from the doorway out to the last
## row (QUEUE_DEPTH0 + QUEUE_REACH), widening as the rows do, grown by `margin`. Nothing new may block it: a blocked
## spot is dropped, and a gate with fewer spots jams sooner.
static func queue_fans(margin := 0.3) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for gate: Rect2 in [MAIN_GATE, SIDE_GATE]:
		var c := gate.get_center()
		var dir := Vector2(signf(c.x), 0.0) if absf(c.x) > absf(c.y) else Vector2(0.0, signf(c.y))
		var side := Vector2(-dir.y, dir.x)
		var face := c - dir * (absf(gate.size.dot(dir)) * 0.5 + Crowd.GATE_DOOR)
		var far := Crowd.QUEUE_DEPTH0 + Crowd.QUEUE_REACH
		var near_half := 1.2 + margin
		var far_half := 1.2 + far * 0.6 + margin
		out.append(PackedVector2Array([face + dir * margin + side * near_half, face + dir * margin - side * near_half,
			face - dir * (far + margin) - side * far_half, face - dir * (far + margin) + side * far_half]))
	return out


## Where citizens go about their day (CitizenProfile, RoutineManager), by kind: "home" (outside each house's front),
## "stall" (in front of each market stall), "craft" (the smithy, workshop and carpenter's yards), "tavern",
## "cathedral" (its steps), "plaza" (the squares and plazas), "water" (round the fountains and wells), "field"
## (field edges), "mill", "dock", "barn" (the farmhouses, where farmers live), "bell" (the Bell Tower's foot). Raw ground points: the crowd snaps each to the nearest walkable cell. None in a
## gate's queue fan.
static func anchors() -> Dictionary:
	var out := {"home": [], "stall": [], "craft": [], "tavern": [], "cathedral": [], "plaza": [], "water": [],
		"field": [], "mill": [], "dock": [], "barn": [], "bell": []}
	for h: Rect2 in houses():
		out.home.append(Vector2(h.get_center().x, h.end.y + 0.35))
	for st: Rect2 in STALLS:
		out.stall.append(Vector2(st.get_center().x, st.end.y + 0.3))
	for r: Rect2 in [SMITHY_YARD, WORKSHOP, CARPENTER_YARD]:
		out.craft.append(Vector2(r.get_center().x, r.end.y + 0.35))
	for t: Rect2 in TAVERNS:
		out.tavern.append(Vector2(t.get_center().x, t.end.y + 0.4))
	for k in 3:
		out.cathedral.append(Vector2(TEMPLE.position.x + 0.8 + k * 1.3, TEMPLE.end.y + 0.4))
	for pl: Rect2 in [MARKET_SQUARE, FOUNTAIN_PLAZA] + GATE_PLAZAS:
		for k in 4:
			out.plaza.append(pl.position + pl.size * Vector2(0.25 + 0.5 * (k % 2), 0.25 + 0.5 * (k / 2)))
	for w: Rect2 in FOUNTAINS + WELLS:
		out.water.append(Vector2(w.get_center().x, w.end.y + 0.3))
		out.water.append(Vector2(w.end.x + 0.3, w.get_center().y))
	for f: Rect2 in FIELDS:
		out.field.append(Vector2(f.get_center().x, f.end.y + 0.3))
	for m: Rect2 in [WINDMILL, WATERMILL]:
		out.mill.append(Vector2(m.get_center().x, m.end.y + 0.4))
	out.dock.append(Vector2(DOCK.get_center().x, DOCK.position.y - 0.4))
	for b: Rect2 in BARNS:
		out.barn.append(Vector2(b.get_center().x, b.end.y + 0.4))
	out.bell.append(Vector2(BELL_TOWER.position.x - 0.45, BELL_TOWER.get_center().y))
	for k in out:
		var kept := []
		for g: Vector2 in out[k]:
			if not in_queue_fan(Rect2(g - Vector2(0.05, 0.05), Vector2(0.1, 0.1))):
				kept.append(g)
		out[k] = kept
	return out


## Whether a rect reaches into any gate's queue fan.
static func in_queue_fan(r: Rect2) -> bool:
	if _fans.is_empty():
		_fans = queue_fans()
	var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for fan in _fans:
		if not Geometry2D.intersect_polygons(poly, fan).is_empty():
			return true
	return false


## Ground people walk round besides the buildings: the gardens, the working yards and the market's piles.
static func blockers() -> Array[Rect2]:
	var out := gardens()
	for y: Rect2 in YARDS + MARKET_PILES:
		out.append(y)
	for p in street_props():
		out.append(p.rect)
	return out


## street_props(), worked out once: it lays out every house, garden and tree to keep clear of them.
static var _props: Array[Dictionary] = []


## Props lining the streets inside the walls, as the reference's streets are lined with carts, benches, crates and
## barrels: each {"rect": its blocker, "kind": a Prop, "along_y": whether its street runs north-south}. A prop keeps
## clear of junctions, squares and plazas, the gates and their queues, every building, garden, tree, lamp and torch,
## and the walls; a spot that is not clear is skipped. People walk round them (blockers()).
static func street_props() -> Array[Dictionary]:
	if not _props.is_empty():
		return _props
	var clear_of: Array[Rect2] = []
	# Houses stand STREET_CLEAR back from the streets: a prop fits in front of one, just short of its wall.
	for h: Rect2 in houses() + gardens():
		clear_of.append(h.grow(0.03))
	for r: Rect2 in _landmarks() + [CITADEL_AREA]:
		clear_of.append(r.grow(0.3))
	for p: Vector2 in town_trees():
		clear_of.append(Rect2(p, TOWN_TREE).grow(0.15))
	for p: Vector2 in TORCHES + LAMPS:
		clear_of.append(Rect2(p, Vector2(0.2, 0.2)).grow(0.3))
	for r: Rect2 in FOUNTAINS + GATE_TOWERS + [MAIN_GATE, SIDE_GATE]:
		clear_of.append(r.grow(0.5))
	var inner := TOWN.grow(-WALL_T - 0.4)
	var n := 0
	for road: Rect2 in ROADS:
		var along_y := road.size.y > road.size.x
		var r := road.intersection(inner)
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		var length := r.size.y if along_y else r.size.x
		for side in [-1.0, 1.0]:
			var k := STREET_PROP_STEP * (0.25 if side < 0.0 else 0.75)
			while k < length:
				n += 1
				var kind := _prop_kind(_unit(n * 13 + 1), along_y)
				var size: Vector2 = PROP_SIZE[kind]
				var dims := Vector2(size.y, size.x) if along_y else size
				var at: Vector2
				if along_y:
					var x := r.position.x - STREET_PROP_GAP - dims.x if side < 0.0 else r.end.x + STREET_PROP_GAP
					at = Vector2(x, r.position.y + k - dims.y * 0.5)
				else:
					var y := r.position.y - STREET_PROP_GAP - dims.y if side < 0.0 else r.end.y + STREET_PROP_GAP
					at = Vector2(r.position.x + k - dims.x * 0.5, y)
				k += STREET_PROP_STEP
				var rect := Rect2(at, dims)
				if _prop_clear(rect, road, clear_of, inner):
					_props.append({"rect": rect, "kind": kind, "along_y": along_y})
					clear_of.append(rect.grow(0.5))
	return _props


## A prop by roll: carts only along east-west streets (the cart is drawn along the ground's x axis; beside a north-south
## street it would stand across it, too long for the margin).
static func _prop_kind(roll: float, along_y: bool) -> Prop:
	if roll < 0.15:
		return Prop.BARRELS if along_y else Prop.CART
	if roll < 0.4:
		return Prop.BENCH
	if roll < 0.68:
		return Prop.CRATES
	if roll < 0.88:
		return Prop.BARRELS
	return Prop.LAMP


static func _prop_clear(rect: Rect2, road: Rect2, clear_of: Array[Rect2], inner: Rect2) -> bool:
	if not inner.encloses(rect) or in_queue_fan(rect.grow(0.3)):
		return false
	for c in clear_of:
		if c.intersects(rect):
			return false
	for other: Rect2 in ROADS:
		# Its own street is STREET_PROP_GAP away; any other street means a junction.
		if other.grow(0.05 if other == road else STREET_TREE_JUNCTION).intersects(rect):
			return false
	return true


## Tree spots between the cottages -- grid corners inside each district, kept clear of every building and street --
## then along the streets (_street_trees()).
static func town_trees() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var keep_clear: Array[Rect2] = houses()
	keep_clear.append_array(_landmarks())
	keep_clear.append(SMITHY)
	for r: Rect2 in corner_towers() + wall_towers() + walls():
		keep_clear.append(r)
	for r: Rect2 in GATE_TOWERS + [MAIN_GATE, SIDE_GATE]:
		keep_clear.append(r)
	var n := 0
	for d: Rect2 in DISTRICTS:
		var cols := maxi(int(d.size.x / HOUSE_CELL.x), 1)
		var rows := maxi(int(d.size.y / HOUSE_CELL.y), 1)
		var cell := Vector2(d.size.x / cols, d.size.y / rows)
		# Candidates at every grid corner and half-way along each cell's sides: the reference's blocks are thick
		# with trees between the cottages.
		for j in rows * 2 + 1:
			for i in cols * 2 + 1:
				if i % 2 == 1 and j % 2 == 1:
					continue
				n += 1
				if _unit(n * 5 + 7) > TOWN_TREE_CHANCE:
					continue
				var p := d.position + cell * Vector2(i, j) * 0.5 - TOWN_TREE * 0.5
				p += Vector2(_unit(n * 5 + 8) - 0.5, _unit(n * 5 + 9) - 0.5) * 0.3
				var t := Rect2(p, TOWN_TREE)
				if not TOWN.grow(-0.75).encloses(t):
					continue
				var clear := true
				for k in keep_clear:
					if k.grow(0.2).intersects(t):
						clear = false
						break
				for road: Rect2 in ROADS:
					if road.grow(0.25).intersects(t):
						clear = false
				for o: Vector2 in out:
					if Rect2(o, TOWN_TREE).grow(0.15).intersects(t):
						clear = false
				if clear and in_queue_fan(t.grow(0.2)):
					clear = false
				if clear:
					out.append(p)
	_street_trees(out, keep_clear)
	return out


## Trees lining the streets, as in the reference: on the open ground between a street and its cottages, a little
## off the street's edge, every STREET_TREE_STEP along each side (the two sides staggered) with gaps between them,
## so a crowd still crosses from the blocks to the street and walks the street itself unhindered. None stands at a
## junction, in a square or plaza, or by a lamp or torch.
static func _street_trees(out: Array[Vector2], keep_clear: Array[Rect2]) -> void:
	var clear_of := keep_clear.duplicate()
	clear_of.append(CITADEL_AREA)
	for p: Vector2 in TORCHES + LAMPS:
		clear_of.append(Rect2(p, Vector2(0.2, 0.2)).grow(0.2))
	var inner := TOWN.grow(-0.75)
	var n := 0
	for road: Rect2 in ROADS:
		var along_y := road.size.y > road.size.x
		var r := road.intersection(inner)
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		for side in [-1.0, 1.0]:
			var length := r.size.y if along_y else r.size.x
			var k := STREET_TREE_STEP * (0.5 if side > 0.0 else 0.0) + STREET_TREE_STEP * 0.5
			while k < length:
				n += 1
				var off := (_unit(n * 7 + 1) - 0.5) * 0.4
				var p: Vector2
				if along_y:
					var x := r.position.x - STREET_TREE_GAP - TOWN_TREE.x if side < 0.0 else r.end.x + STREET_TREE_GAP
					p = Vector2(x, r.position.y + k + off - TOWN_TREE.y * 0.5)
				else:
					var y := r.position.y - STREET_TREE_GAP - TOWN_TREE.y if side < 0.0 else r.end.y + STREET_TREE_GAP
					p = Vector2(r.position.x + k + off - TOWN_TREE.x * 0.5, y)
				k += STREET_TREE_STEP
				if _unit(n * 7 + 2) > STREET_TREE_CHANCE:
					continue
				var t := Rect2(p, TOWN_TREE)
				if not inner.encloses(t):
					continue
				var ok := true
				for c in clear_of:
					if c.grow(0.2).intersects(t):
						ok = false
						break
				for other: Rect2 in ROADS:
					# Its own street is STREET_TREE_GAP away; any other street means a junction.
					var reach := 0.25 if other == road else STREET_TREE_JUNCTION
					if other.grow(reach).intersects(t):
						ok = false
				for o: Vector2 in out:
					if Rect2(o, TOWN_TREE).grow(0.3).intersects(t):
						ok = false
				if ok and in_queue_fan(t.grow(0.2)):
					ok = false
				if ok:
					out.append(p)


## A stable number in [0, 1) for layout variety.
static func _unit(n: int) -> float:
	return float(absi((n * 2654435761) ^ (n * 40503 + 12345)) % 1009) / 1009.0


## Tree spots (top-left corners) standing just outside the walls, every 2.4 units round the town, leaving the
## roads, the river and the gatehouses clear and nudged a little so the forest edge does not look planted.
static func trees() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var ring := TOWN.grow(2.2)
	var n := int(ring.size.x / 2.4)
	for i in n + 1:
		var t := float(i) / n
		for p: Vector2 in [Vector2(lerpf(ring.position.x, ring.end.x, t), ring.position.y),
				Vector2(ring.position.x, lerpf(ring.position.y, ring.end.y, t)),
				Vector2(ring.end.x, lerpf(ring.position.y, ring.end.y, t))]:
			spots.append(p)
	var out: Array[Vector2] = []
	for i in spots.size():
		var p := spots[i] + Vector2(_jitter(i * 2), _jitter(i * 2 + 1))
		var t := Rect2(p, TREE_SIZE)
		var clear := true
		for road: Rect2 in ROADS:
			clear = clear and not road.grow(0.8).intersects(t)
		for r: Rect2 in RIVERS:
			clear = clear and not r.grow(0.3).intersects(t)
		for f: Rect2 in FIELDS + BARNS + PASTURES + [WINDMILL, WATERMILL]:
			clear = clear and not f.grow(0.3).intersects(t)
		for o in out:
			clear = clear and o.distance_to(p) > 1.0
		if clear:
			out.append(p)
	return out


static func _jitter(n: int) -> float:
	return (float((n * 37 + 11) % 7) / 6.0 - 0.5) * 0.6


static func _add(out: Array[Dictionary], rect: Rect2, height: float, kind: Structure.Kind, role: StringName,
		tag := &"") -> void:
	out.append({"rect": rect, "height": height, "kind": kind, "role": role, "tag": tag})
