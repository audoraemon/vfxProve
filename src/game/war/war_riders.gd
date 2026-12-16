class_name WarRiders
extends RefCounted
## Halcyon's riders' entry (Crusade War 2 spec 6.4, CW2-21): pure data. Six light horse ride in at RIDERS_AT seconds from the map edge opposite the knights' flank
## (no new draw: the flank is the night's), down a lane to our side.
##
## The lane is one straight run at RIDER_ENTRY_X, and that x is measured, not chosen: the farm's solids (WarFarm: a haystack, a stone wall, the barn, the farmhouses) close
## the field at x 22 on both edges (the spec's first number), so the lane runs between our two tents on each edge (x 26.4..28.2 and x 30.6..32.4), the one gap in the field's
## east that is clear of every blocker, the hill and the wood in all 72 layouts. It ends at our flank, LANE_END_Y off the road's line, level with our line's front.

const RIDERS_AT := 120.0
const RIDER_ENTRY_X := 29.4
## The edge point is this far inside the map's edge (a body's width and a little more).
const EDGE_INSET := 0.6
## Where the lane ends: the ground our line stands on, at the road's side.
const LANE_END_Y := 9.0
## Seconds the horn and the banner come before they ride (CW-M-3's telegraph).
const TELEGRAPH := 8.0


## The entry for the drawn field: {"edge": "NORTH"/"SOUTH", "from": the map-edge point, "lane": PackedVector2Array from the edge to our side}.
static func entry(field: WarField) -> Dictionary:
	var north := not field.flank_north()  # the edge opposite the knights' flank
	var sign := -1.0 if north else 1.0
	var edge_y := field.map().position.y + EDGE_INSET if north else field.map().end.y - EDGE_INSET
	var from := Vector2(RIDER_ENTRY_X, edge_y)
	var mid := Vector2(RIDER_ENTRY_X, sign * 16.0)
	var end := Vector2(RIDER_ENTRY_X, sign * LANE_END_Y)
	return {"edge": "NORTH" if north else "SOUTH", "from": from, "lane": PackedVector2Array([from, mid, end])}


## The banner's words ("RIDERS ON THE NORTH EDGE").
static func banner_words(field: WarField) -> String:
	return "RIDERS ON THE %s EDGE" % String(entry(field).edge)
