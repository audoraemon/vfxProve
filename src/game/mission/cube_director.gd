class_name CubeDirector
extends MissionDirector
## The Cube's Tier 1 rite (Cube Awaken §5.1, §7.1): a maze round a sacred tree. The night begins in PLAN: the dawn clock, the Might gauge and
## every cooldown stand still (Rules.advance holds them while holds_time()), no power may be cast, and the player raises or lowers gate stones
## (grid stamps on the slot rects, refused when they would leave the clearing out of reach from an entrance) while both entrances' routes are
## drawn live on the floor. Begin (Enter, Space or the button) starts the FIGHT: the clock runs and the powers open; the gates stay as they are
## (§7.1: they move only in Plan). Growth, believers and Halcyon's parties come with the later tasks; WON and LOST are theirs to set.
## No random number is drawn anywhere here (§3: no luck).

enum Phase { PLAN, FIGHT, WON, LOST }

const NO_STONES := "NO GATE STONES LEFT"
const NO_ROUTE := "THE TREE MUST STAY REACHABLE"
const PLAN_ONLY := "GATES MOVE ONLY WHILE YOU PLAN"
const PLANNING := "PLANNING - PRESS ENTER TO BEGIN"
const PLAN_BANNER := "PLAN - RAISE GATE STONES (1-4), THEN PRESS ENTER"
## The HUD's words for a power tried in Plan (Rules.cast refuses with "plan" before anything is paid).
const PLAN_REFUSED := "NO POWERS WHILE YOU PLAN - PRESS ENTER"
const TAG_IN := "IN"
const TAG_NEXT := "NEXT"
const TAG_TREE := "SAPLING"
const TAG_STONE := "LANTERN STONE"

var phase := Phase.PLAN
var chamber: CubeChamber
var maze: CubeMaze
## Whether gate slot i stands raised.
var raised: Array[bool] = []
## Halcyon's parties sent so far (Task 7); the next one's entrance is `chamber.party_at(parties_sent)`.
var parties_sent := 0
## The input and drawing layer (a child of the Cube's art), or null where there is no art (tests).
var layer: CubeLayer

var _grid: WalkGrid
var _art: CubeArt
var _routes: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]


func _begin() -> void:
	var city := City.current()
	chamber = (city as CubeCity).chamber if city is CubeCity else CubeChamber.for_id(CubeChamber.T1)
	maze = (city as CubeCity).maze if city is CubeCity else CubeMaze.of(chamber)
	raised.clear()
	for i in maze.slots().size():
		raised.append(false)
	if crowd != null:
		_grid = crowd.walk_grid()
	if town != null and town.pocket_art is CubeArt:
		_art = town.pocket_art as CubeArt
		layer = CubeLayer.new()
		layer.director = self
		_art.add_child(layer)
		if ctx != null and ctx.ground != null and ctx.ground.get_parent() is Battlefield:
			var bf := ctx.ground.get_parent() as Battlefield
			layer.mouse_ground = bf.mouse_ground
			layer.attach_button(bf.ui_parent())
	_refresh()
	if rules != null:
		rules.banner.emit(PLAN_BANNER)


func teardown() -> void:
	if is_instance_valid(layer):
		if layer.is_inside_tree():
			layer.queue_free()
		else:
			layer.free()
	layer = null


# --- the plan ------------------------------------------------------------------------------------------------------------------

## Gate stones not yet raised.
func stones_free() -> int:
	var used := 0
	for r in raised:
		if r:
			used += 1
	return chamber.stones - used


## Raise gate `i` if it is down, lower it if it is up. "" when it moved, else the refusal's words (also shown as a banner).
func toggle_gate(i: int) -> String:
	if i < 0 or i >= raised.size():
		return ""
	if phase != Phase.PLAN:
		return _refuse(PLAN_ONLY)
	if raised[i]:
		raised[i] = false
		_stamp(i, false)
		_after_gate(i)
		return ""
	if stones_free() <= 0:
		return _refuse(NO_STONES)
	var set := _raised_set()
	set.append(i)
	if not maze.reaches_with(set):
		return _refuse(NO_ROUTE)
	raised[i] = true
	_stamp(i, true)
	_after_gate(i)
	return ""


## Begin the Fight (once): the clock runs, the powers open. False when the Fight is already on or over.
func begin() -> bool:
	if phase != Phase.PLAN:
		return false
	phase = Phase.FIGHT
	if layer != null:
		layer.sync()
	return true


## Where the party of entrance `k` (0 west, 1 east) walks now: the walk grid's way from its spawn to the tree. Empty with no grid.
func route(k: int) -> PackedVector2Array:
	return _routes[k] if k >= 0 and k < _routes.size() else PackedVector2Array()


## The entrance the next party comes in by.
func next_entrance() -> int:
	return int(chamber.party_at(parties_sent).entrance)


func holds_time() -> bool:
	return phase == Phase.PLAN


func casts_open() -> bool:
	return phase == Phase.FIGHT


func refused_words(_slot: int, reason: String) -> String:
	return PLAN_REFUSED if reason == "plan" and phase == Phase.PLAN else ""


func hint_phase() -> String:
	return "plan" if phase == Phase.PLAN else ""


func hint_phases() -> PackedStringArray:
	return PackedStringArray(["plan"])


func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if maze == null:
		return out
	out.append(MapTag.place(maze.tree_at(), LegendPanel.TARGET, TAG_TREE, 0.0, true))
	out.append(MapTag.place(maze.stone_at(), LegendPanel.DANGER, TAG_STONE, 0.0, false))
	var spawns := maze.entrance_spawns()
	var next := next_entrance()
	for k in spawns.size():
		out.append(MapTag.place(spawns[k], LegendPanel.DANGER, TAG_NEXT if k == next else TAG_IN, 0.0, true))
	if phase == Phase.PLAN:
		for i in maze.slots().size():
			out.append(MapTag.place(maze.slots()[i].at, LegendPanel.PLACE, "%d%s" % [i + 1, " UP" if raised[i] else ""], 0.0, false))
	return out


func tour() -> Array:
	var out := []
	out.append([maze.tree_at(), "The Sapling. Your believers chant round it and it grows. Ripen it before dawn."])
	out.append([maze.stone_at(), "The Lantern stone. An inquisitor lights a counter-ritual here, and the tree stops growing."])
	var spawns := maze.entrance_spawns()
	out.append([spawns[0], "Halcyon's parties walk in from both ends. Raise gate stones to lengthen their road."])
	out.append([maze.believer_gates()[0], "The Believer Gates. Replacement believers step in at the open one."])
	return out


# --- internals -----------------------------------------------------------------------------------------------------------------

func _raised_set() -> Array[int]:
	var out: Array[int] = []
	for i in raised.size():
		if raised[i]:
			out.append(i)
	return out


func _refuse(words: String) -> String:
	if rules != null:
		rules.banner.emit(words)
	return words


func _after_gate(i: int) -> void:
	if _art != null:
		_art.set_gate(i, raised[i])
	_refresh()


## Gate `i`'s cells shut or open on the walk grid. Opening hands back only the corridor's own cells: the grown rect overlaps the walls it
## stands between, so every wall that touches it and every other raised gate is stamped shut again.
func _stamp(i: int, on: bool) -> void:
	if _grid == null:
		return
	_grid.stamp(_gate_cells(i), on)
	if on:
		return
	var rect := _gate_cells(i)
	for w: Rect2 in maze.walls():
		if w.grow(WalkGrid.CELL).intersects(rect):
			_grid.stamp(w.grow(WalkGrid.CELL * 0.5), true)
	for k in raised.size():
		if raised[k] and k != i:
			_grid.stamp(_gate_cells(k), true)


func _gate_cells(i: int) -> Rect2:
	return (maze.slots()[i].rect as Rect2).grow(WalkGrid.CELL * 0.5)


## The two routes drawn on the floor, from the grid as it stands.
func _refresh() -> void:
	if _grid != null and maze != null:
		var spawns := maze.entrance_spawns()
		for k in _routes.size():
			_routes[k] = _grid.path(spawns[k], maze.tree_at())
	if layer != null:
		layer.sync()
