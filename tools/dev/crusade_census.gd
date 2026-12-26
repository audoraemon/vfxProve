class_name CrusadeCensus
extends RefCounted
## The count of who fights (Crusade War 4 round 2, Battle Line Task 1). `read` looks at a battle once; `note` and `summary` sum the looks up.
## Reading changes nothing in the battle: a rank's place is worked out here and never asked of the squad, whose own query moves the ranks' frame.

## The roles of ours that stand on foot in the line's fight (fighters, resting men and ranks of them).
const OURS_ROLES: Array[String] = ["line", "gate", "charge"]
## The roles of Halcyon's bodies whose coming within NEAR_R of ours makes a row "near", and those of them that could walk through our line (`through`: the
## men behind it whose body never went round one of its ends).
const NEAR_ROLES: Array[String] = CrusadeDirector.BODY_ROLES
const FOOT_ROLES: Array[String] = ["line", "hold", "vanguard"]
const NEAR_R := 7.0
## A man this far behind our rear row is through it.
const THROUGH_BY := 0.5

var _noted := false
var _last_t := 0.0
var _share_sum := 0.0
var _rows := 0
var _idle := 0.0
var _idle_max := 0.0
var _home_max := 0.0
var _through := 0
var _lone := 0.0
var _lone_max := 0.0
var _wall := 0.0
var _wall_max := 0.0


static func read(d: CrusadeDirector) -> Dictionary:
	var ours := 0
	var fighting := 0
	var theirs := 0
	var theirs_fighting := 0
	var near := false
	var blades := 0
	var at_front := false
	var cells := {}  # our men by square of NEAR_R (looked up only, never walked)
	for sq in d.ours:
		if sq.offstage or d._turned.has(sq) or not OURS_ROLES.has(String(d._role.get(sq, ""))):
			continue
		fighting += sq.fighting()
		for at in _places(sq):
			ours += 1
			var cell := Vector2i((at / NEAR_R).floor())
			if not cells.has(cell):
				cells[cell] = PackedVector2Array()
			cells[cell].append(at)
	var line := _line_ends(d)
	var through := 0
	var round_us := _went_round(d)
	for sq in d.halcyon:
		if sq.offstage:
			continue
		theirs_fighting += sq.fighting()
		if String(d._role.get(sq, "")) != "shoot":
			blades += sq.fighting()
		var counts_near := NEAR_ROLES.has(String(d._role.get(sq, "")))
		var foot := not line.is_empty() and FOOT_ROLES.has(String(d._role.get(sq, ""))) and not d._turned.has(sq) and not round_us.has(sq.get_instance_id())
		for at in _places(sq):
			if at.x <= WarField.EDGE_X:
				continue  # (still on the road off the map)
			theirs += 1
			if foot and at.x > float(line.back) and at.y >= float(line.lo) and at.y <= float(line.hi):
				through += 1
			if counts_near and not near:
				near = _near(cells, at)
			if counts_near and not at_front:
				at_front = _at_front(d, at)
	return {"t": d.elapsed, "ours": ours, "fighting": fighting, "theirs": theirs, "theirs_fighting": theirs_fighting, "near": near, "home_max": _from_home(d), "through": through,
		"at_front": at_front, "blades": blades, "prophet": is_instance_valid(d.prophet) and d.prophet.is_alive()}


## Whether `at` lies within NEAR_R of our front as it stands now, between the line's ends.
static func _at_front(d: CrusadeDirector, at: Vector2) -> bool:
	if d._anchors.is_empty():
		return false
	var off := at - d.line_front()
	return absf(off.dot(d._anchors.facing)) <= NEAR_R and absf(off.dot(WarDeploy.side_of(d._anchors.facing))) <= float(d._anchors.line_span)


## How far the farthest of our companies' leads is from its home (a broken squad's flight is no part of it).
static func _from_home(d: CrusadeDirector) -> float:
	var most := 0.0
	for c in d._companies:
		for sq in (c.squads as Array[WarSquad]):
			if sq.alive_count() > 0 and not sq.broken():
				most = maxf(most, sq.lead().distance_to(c.home))
	return most


## The ground behind our line, whose front faces west: "back", the x behind its rear row, and "lo" and "hi", its two ends (the companies that stand in it). Empty once the centre is broken or gone.
static func _line_ends(d: CrusadeDirector) -> Dictionary:
	var lo := INF
	var hi := -INF
	var centre := false
	for i in d._battle_companies.size():
		var c := d._battle_companies[i]
		if c.broken or c.alive <= 0 or not d.battle_line().in_line(i):
			continue
		centre = centre or c.name == "centre"
		lo = minf(lo, c.home.y - c.half)
		hi = maxf(hi, c.home.y + c.half)
	if not centre:
		return {}
	return {"back": d.line_front().x + WarFormation.BLOCK_GAP_Y * float(WarBattleLine.ROWS - 1) + THROUGH_BY, "lo": lo, "hi": hi}


## The squads (by instance id) that were ever sent round one of our ends: they stand behind our line because they went round it (ruling BL-R4).
static func _went_round(d: CrusadeDirector) -> Dictionary:
	var out := {}
	for w in d.wrap_log:
		for id: int in w.get("who", []):
			out[id] = true
	return out


## Where every living man of `sq` stands: its Persons (a resting man at his rest row) and its ranks.
static func _places(sq: WarSquad) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in sq.members():
		out.append(_row_at(sq, sq.rest, sq.rest_row(p)) if sq.resting(p) else p.ground_pos)
	if sq.ranks != null:
		for i in sq.ranks.size():
			if sq.ranks.is_living(i):
				out.append(_row_at(sq, sq.ranks, i))
	return out


## Row `i` of a rank store of `sq`, as the store would place it now, without touching it.
static func _row_at(sq: WarSquad, r: WarRanks, i: int) -> Vector2:
	if r._from_trail:
		return r.pos[i]
	if i < r.loose.size() and r.loose[i] != 0:
		return r.own[i]
	var lead := r._free_lead if r._free else sq.lead()
	var facing := r._free_facing if r._free else sq.facing
	var l := r.cur[i]
	return lead + Vector2(-facing.y, facing.x) * l.x - facing * l.y


static func _near(cells: Dictionary, at: Vector2) -> bool:
	var mid := Vector2i((at / NEAR_R).floor())
	for x in range(mid.x - 1, mid.x + 2):
		for y in range(mid.y - 1, mid.y + 2):
			for q: Vector2 in cells.get(Vector2i(x, y), PackedVector2Array()):
				if at.distance_squared_to(q) <= NEAR_R * NEAR_R:
					return true
	return false


## One look, a second after the last (`t` says when; a row without it counts as one second).
func note(row: Dictionary) -> void:
	var t := float(row.get("t", _last_t + 1.0))
	var dt := t - _last_t if _noted else 1.0
	_noted = true
	_last_t = t
	var near := bool(row.near) and int(row.ours) > 0
	if near:
		_rows += 1
		_share_sum += float(row.fighting) / float(row.ours)
	_idle = _idle + dt if near and int(row.fighting) == 0 else 0.0
	_idle_max = maxf(_idle_max, _idle)
	_home_max = maxf(_home_max, float(row.get("home_max", 0.0)))
	_through = maxi(_through, int(row.get("through", 0)))
	# Our foot gone and his bodies at our front, none of them striking (his crossbows may shoot): how long before our Prophet, and how long before the archers on the wall alone (Task 13).
	var stands := int(row.ours) == 0 and bool(row.get("at_front", false)) and int(row.get("blades", 0)) == 0
	var lone := stands and bool(row.get("prophet", false))
	_lone = _lone + dt if lone else 0.0
	_lone_max = maxf(_lone_max, _lone)
	_wall = _wall + dt if stands and not lone else 0.0
	_wall_max = maxf(_wall_max, _wall)


func summary() -> Dictionary:
	return {"share": _share_sum / float(maxi(_rows, 1)), "idle_max": _idle_max, "home_max": _home_max, "through": _through, "rows": _rows, "lone_max": _lone_max, "wall_max": _wall_max}
