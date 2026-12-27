class_name GriefPlaces
extends Node2D
## Where somebody died: passers-by leave flowers there, and by night first a candle. Under the people and over the night's
## dim, everything in one batch from one small atlas. Shown only: it moves and changes nobody, and draws every random
## number from its own generator.

## Deaths this near one another share a place, and there are at most so many.
const SHARE := 2.0
const MAX := 12
const DOOR_CLEAR := 0.8
## The first is laid this long after the death, the next this long after the last, by one who passes this near.
const FIRST_AFTER := 20.0
const LAY_APART := 15.0
const NEAR := 1.5
const PER_PLACE := 3
## A place whose flowers were taken away may be filled again after this.
const REFILL := 20.0
## A building fallen this near a place lies over it.
const COVER := 0.5
const FLICKER := 0.4
## Above the night's dim and the lamps' pools, under everybody.
const Z := -1
const SEED_OFFSET := 7717
## Where the things of one place lie about it, in world pixels.
const SPOTS: Array[Vector2] = [Vector2(-9.0, 1.0), Vector2(8.0, -2.0), Vector2(1.0, 6.0)]
## What is laid: the three flowers, then the candle. Its two frames are the atlas's last two regions.
const CANDLE := 3
const REGIONS: Array[Rect2] = [Rect2(0, 0, 13, 9), Rect2(14, 0, 13, 9), Rect2(28, 0, 13, 9), Rect2(42, 0, 19, 17),
	Rect2(62, 0, 19, 17)]
## A bunch laid down, per flower: 11 x 7, with the outline 13 x 9.
const BUNCH_ART := [
	["..yY.......", ".yYwyg.....", "yYywYgg....", ".ywYygdd...", "..gygdrdds.", "....gddrsds", "......ss.s."],
	[".......Pp..", ".....gpPwp.", "....ggPwpPp", "...ddgpPpw.", ".sddrdgpg..", "sdsrddg....", ".s.ss......"],
	["..Bw.......", ".bBwbg.....", "wBbwBgg....", ".bwBbgdd...", "..gbgdrdds.", "....gddrsds", "......ss.s."],
]
const OUTLINE := Color(Color("1d2a1a"), 0.6)
## The candle's foot within its region.
const CANDLE_FOOT := Vector2(9.0, 13.0)
const CANDLE_ART := [
	["...f...", "..fcf..", "..ofo..", "...k...", "..www..", "..wws..", "..wws..", "..sss.."],
	["....f..", "...cf..", "..ofo..", "...k...", "..www..", "..wws..", "..wws..", "..sss.."],
]
const INK := {"f": Color("ffd36a"), "c": Color("fff4cc"), "o": Color("ff8f2e"), "k": Color("3a2a20"),
	"w": Color("eadfc4"), "s": Color("b3a283")}
const BUNCH_INK := {"g": Color("5f9e3a"), "d": Color("3f7030"), "s": Color("2c5226"), "r": Color("d9c9a0"), "y": Color("f2c14a"),
	"Y": Color("ffe48a"), "p": Color("d8648c"), "P": Color("f3a6bd"), "b": Color("7fa3dc"), "B": Color("b9d0f4"),
	"w": Color("f2ece0"), "W": Color("cfc6b8"), "k": Color("1d2a1a")}
const GLOW := Color(1.0, 0.68, 0.3)

static var _atlas: ImageTexture

## Each {"at": Vector2, "age": float, "laid": Array of {"art", "slot"}, "since": float, "by": Array of the instance ids of those
## who laid them}, the oldest first. Slot -1 is the place itself.
var places: Array = []
## Things laid this night.
var laid := 0
## The candles' frame.
var frame := 0

var _crowd: Crowd
var _env: EnvironmentField
var _night := false
var _rng := RandomNumberGenerator.new()
var _doors: Array[Vector2] = []
## The next citizen to be looked at.
var _cursor := 0
var _frames := 0
var _owed := 0.0
var _flicker := 0.0
## The light on the flowers as last drawn.
var _light := Color.WHITE


func setup(crowd: Crowd, env: EnvironmentField, night: bool, seed_value: int) -> GriefPlaces:
	name = "GriefPlaces"
	z_index = Z
	_crowd = crowd
	_env = env
	_night = night
	_rng.seed = seed_value + SEED_OFFSET
	for s in env.structures():
		if s.kind == Structure.Kind.GATE:
			_doors.append(s.center())
		elif s.kind in [Structure.Kind.HOUSE, Structure.Kind.TEMPLE, Structure.Kind.BARRACKS] \
				or s.role in [&"house", CapitalPlots.ROLE] or ShelterManager.is_shelter(s):
			_doors.append(Vector2(s.center().x, s.footprint.end.y + HouseRegistry.FRONT))
	crowd.danger_landed.connect(_on_danger)
	env.structure_destroyed.connect(_on_fallen)
	return self


## Nothing is listened to any more.
func leave_town() -> void:
	clear()
	if is_instance_valid(_crowd) and _crowd.danger_landed.is_connected(_on_danger):
		_crowd.danger_landed.disconnect(_on_danger)
	if is_instance_valid(_env) and _env.structure_destroyed.is_connected(_on_fallen):
		_env.structure_destroyed.disconnect(_on_fallen)
	_crowd = null
	_env = null


func clear() -> void:
	places.clear()
	_cursor = 0
	queue_redraw()


## Somebody died at `at`.
func add(at: Vector2) -> void:
	if not is_instance_valid(_crowd) or _quiet():
		return
	for place: Dictionary in places:
		if place.at.distance_to(at) <= SHARE:
			return
	var grid := _crowd.walk_grid()
	if grid != null and not grid.walkable(at):  # water and buildings too
		return
	for door in _doors:
		if door.distance_to(at) <= DOOR_CLEAR:
			return
	if places.size() >= MAX:
		var bare := places.find_custom(func(place: Dictionary) -> bool: return (place.laid as Array).is_empty())
		if bare < 0:
			return
		places.remove_at(bare)
	places.append({"at": at, "age": 0.0, "laid": [], "since": LAY_APART, "by": []})


## Town talk is off, or the town is leaving: nothing new.
func _quiet() -> bool:
	return not Settings.live_talk or _crowd.alarms.stage >= AlarmManager.Stage.EVACUATION


func _process(delta: float) -> void:
	_owed += delta
	_frames += 1
	if _frames < TownTalk.STEP_FRAMES:
		return
	var due := _owed
	_frames = 0
	_owed = 0.0
	step(due)


## `delta` seconds of everything.
func step(delta: float) -> void:
	if not is_instance_valid(_crowd):
		return
	visible = Settings.live_talk  # the Options box hides what lies there with the rest of grief
	if places.is_empty():
		return
	var waiting: Array = []
	for place: Dictionary in places:
		place.age += delta
		place.since += delta
		if place.age >= FIRST_AFTER and place.since >= LAY_APART and (place.laid as Array).size() < PER_PLACE:
			waiting.append(place)
	if not waiting.is_empty() and not _quiet():
		_look(waiting)
	_step_candles(delta)
	if _lit() != _light:
		queue_redraw()


## The next slice of the citizens: one who passes a waiting place leaves something there.
func _look(waiting: Array) -> void:
	var all: Array = _crowd.citizens
	if _cursor >= all.size():
		_cursor = 0
	var end := mini(_cursor + TownTalk.SCAN_SLICE, all.size())
	for i in range(_cursor, end):
		var one: Variant = all[i]
		if not is_instance_valid(one) or not _passes(one):
			continue
		var p: Person = one
		var id := p.get_instance_id()
		for place: Dictionary in waiting:
			if p.ground_pos.distance_to(place.at) <= NEAR and not (place.by as Array).has(id):  # one thing each
				place.by.append(id)
				_lay(place)
				waiting.erase(place)
				break
	_cursor = end


## A grown-up, calm, out of doors and on their feet. One on their knees is not passing.
static func _passes(p: Person) -> bool:
	return p.is_alive() and not p.soldier and not p.is_child() and p.mind == Person.Mind.CALM and not p.inside and not p.parked \
		and not p.kept and p.state == DummyEnemy.State.WANDER and not p.is_down() and not p.is_frozen()


func _lay(place: Dictionary) -> void:
	var things: Array = place.laid
	var free: Array = range(SPOTS.size())
	for one: Dictionary in things:
		free.erase(one.slot)
	var art := CANDLE if _night and things.is_empty() else _rng.randi_range(0, CANDLE - 1)
	var grid := _crowd.walk_grid()
	if grid != null:  # nothing lies on water or in a wall
		free = free.filter(func(slot: int) -> bool:
			return grid.walkable(Iso.screen_to_ground(_spot(place, {"slot": slot}))))
	things.append({"art": art, "slot": -1 if free.is_empty() else free[_rng.randi_range(0, free.size() - 1)]})
	place.since = 0.0
	laid += 1
	queue_redraw()


## Takes what lies there away.
func _take(place: Dictionary) -> void:
	(place.laid as Array).clear()
	(place.by as Array).clear()
	place.since = LAY_APART - REFILL
	queue_redraw()


func _on_danger(_key: String, points: Array[Vector2], radius: float) -> void:
	for place: Dictionary in places:
		if points.any(func(point: Vector2) -> bool: return point.distance_to(place.at) <= radius):
			_take(place)


func _on_fallen(s: Structure, _kind: StringName) -> void:
	var over := s.footprint.grow(COVER)
	for place: Dictionary in places:
		if over.has_point(place.at):
			_take(place)


## Where the thing `one` of `place` lies, in world pixels.
static func _spot(place: Dictionary, one: Dictionary) -> Vector2:
	var aside: Vector2 = Vector2.ZERO if one.slot < 0 else SPOTS[one.slot]
	return (Iso.ground_to_screen(place.at) + aside).round()


## The candles change frame only while one of them is on the screen.
func _step_candles(delta: float) -> void:
	_flicker += delta
	if _flicker < FLICKER:
		return
	_flicker = 0.0
	for place: Dictionary in places:
		for one: Dictionary in place.laid:
			if one.art == CANDLE and (not Person.view.has_area() or Person.view.has_point(_spot(place, one))):
				frame = 1 - frame
				queue_redraw()
				return


## The light the flowers lie in, as the decor's (Town.DecorLayer).
func _lit() -> Color:
	var lights: LightField = _env.lights if is_instance_valid(_env) else null
	if lights == null:
		return Color.WHITE
	return Color(lights.ambient * lights.tint.r, lights.ambient * lights.tint.g, lights.ambient * lights.tint.b)


func _draw() -> void:
	_light = _lit()
	var all: Array = []  # [where, art]
	for place: Dictionary in places:
		for one: Dictionary in place.laid:
			all.append([_spot(place, one), one.art])
	if all.is_empty():
		return
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
	var texture := atlas()
	for one: Array in all:
		var at: Vector2 = one[0]
		if one[1] == CANDLE:  # its own light: the night does not dim it
			var region := REGIONS[CANDLE + frame]
			draw_texture_rect_region(texture, Rect2(at - CANDLE_FOOT, region.size), region)
		else:
			var region: Rect2 = REGIONS[one[1]]
			var foot := Vector2(floorf(region.size.x * 0.5), region.size.y - 2.0)
			draw_texture_rect_region(texture, Rect2(at - foot, region.size), region, _light)


## The three bunches and the candle's two frames, painted once.
static func atlas() -> ImageTexture:
	if _atlas != null:
		return _atlas
	var image := Image.create_empty(int(REGIONS[-1].end.x), int(REGIONS[-1].size.y), false, Image.FORMAT_RGBA8)
	for i in BUNCH_ART.size():
		_paint_bunch(image, Vector2i(REGIONS[i].position), BUNCH_ART[i])
	for i in CANDLE_ART.size():
		_paint_candle(image, Vector2i(REGIONS[CANDLE + i].position), i)
	_atlas = ImageTexture.create_from_image(image)
	return _atlas


## The flowers of `rows`, one pixel in from `corner`, and a dark line of one pixel round them.
static func _paint_bunch(image: Image, corner: Vector2i, rows: Array) -> void:
	var inked := {}  # Vector2i -> Color
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if BUNCH_INK.has(row[x]):
				inked[Vector2i(x + 1, y + 1)] = BUNCH_INK[row[x]]
	var size := Vector2i(REGIONS[0].size)
	for at: Vector2i in inked:
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + side
			if not inked.has(next) and Rect2i(Vector2i.ZERO, size).has_point(next):
				image.set_pixelv(corner + next, OUTLINE)
		image.set_pixelv(corner + at, inked[at])


## A soft glow round the flame, weaker in the second frame, and the candle over it.
static func _paint_candle(image: Image, corner: Vector2i, which: int) -> void:
	var size := Vector2i(REGIONS[CANDLE + which].size)
	var rows: Array = CANDLE_ART[which]
	var top := Vector2i(CANDLE_FOOT) - Vector2i(3, rows.size() - 1)
	var flame := Vector2(top) + Vector2(3.5, 1.5)
	var reach := 9.0 - which
	for y in size.y:
		for x in size.x:
			var near := 1.0 - (Vector2(x + 0.5, y + 0.5) - flame).length() / reach
			if near > 0.0:
				image.set_pixelv(corner + Vector2i(x, y), Color(GLOW, near * near * (0.6 - 0.1 * which)))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if INK.has(row[x]):
				image.set_pixelv(corner + top + Vector2i(x, y), INK[row[x]])
