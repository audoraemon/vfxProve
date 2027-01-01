class_name Loads
extends Node2D
## What people carry about the town (docs/superpowers/specs/2027-01-01-lively-town.md). One who leaves a stall takes home what was bought there, one who
## goes to work takes along what the trade needs, and brings home what it makes. The load is in their arms as they walk and on the ground beside them as
## they stand (Person.burden, painted by Person from the people's own sheet). Whoever is frightened lets it fall, and it lies in the street for the night:
## this node draws those things, one canvas item over the town's floor and under all that stands. Drawing only: the routine throws no dice for it, and no
## rule reads it. DAY and NIGHT. `--loads=off`: empty hands, as before.

const SHEET := "res://assets/pixellab/town_life/spills.png"
const TABLE := "res://assets/pixellab/town_life/manifest.json"
## The things that lie in the street, in the sheet's order, and what each load of PeopleArt.LOADS becomes; one that is not here lies there as it was carried.
const LYING := {&"bread": 0, &"covered": 0, &"greens": 1, &"water": 2, &"sack": 3, &"jug": 4, &"cloth": 5, &"apples": 6, &"fish": 7}
const SCALE := 0.75
## So many lie in the streets at once: the oldest goes first.
const MOST := 40
const SEED := 0x10ad5
## (Bought is what the stall sells, Trades; PURCHASES where nobody can say.)
## How many of them have something in their arms, on the way from a stall, to one, to work and home from it.
const BOUGHT := 0.85
const TO_MARKET := 0.35
const TO_WORK := 0.55
const FROM_WORK := 0.4
const PURCHASES: Array[StringName] = [&"bread", &"greens", &"apples", &"fish", &"cloth", &"jug", &"meat", &"pots", &"bread", &"covered"]
## By trade (CitizenProfile.Role): what goes to work with them, and what comes home. Who is not here goes with empty hands.
const TOOLS := {
	CitizenProfile.Role.MERCHANT: [&"cloth", &"pots", &"apples"], CitizenProfile.Role.CRAFT: [&"wood", &"sack"], CitizenProfile.Role.LABORER: [&"sack", &"wood"],
	CitizenProfile.Role.CAREGIVER: [&"water", &"covered"], CitizenProfile.Role.FARMER: [&"sack", &"covered"], CitizenProfile.Role.BAKER: [&"sack", &"wood"],
	CitizenProfile.Role.WASHER: [&"cloth"], CitizenProfile.Role.DOCKWORKER: [&"sack", &"fish"], CitizenProfile.Role.ENGINEER: [&"wood"]}
const YIELD := {
	CitizenProfile.Role.CRAFT: [&"wood"], CitizenProfile.Role.LABORER: [&"wood"], CitizenProfile.Role.CAREGIVER: [&"covered"],
	CitizenProfile.Role.FARMER: [&"greens", &"apples"], CitizenProfile.Role.BAKER: [&"bread"], CitizenProfile.Role.WASHER: [&"cloth"],
	CitizenProfile.Role.DOCKWORKER: [&"fish"]}

static var _on := -1
static var _sheet: Texture2D
static var _cell := 0

## Those with something in their arms (untyped: they may be freed), and the next to be looked at.
var carriers: Array = []
var _next := 0
## What lies in the streets, oldest first: [load (PeopleArt.LOADS), screen point, turned over].
var lying: Array = []
var _crowd: Crowd


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--loads=off" in OS.get_cmdline_user_args() else 1
	return _on == 1


func setup(crowd: Crowd, floor_node: Node = null) -> Loads:
	name = "Loads"
	_crowd = crowd
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	transform = Iso.BASIS.affine_inverse()  # (as HouseMarks: pictures in screen pixels on a plane of ground units)
	if floor_node != null and "tint" in floor_node:
		modulate = floor_node.tint
	if _sheet == null and ResourceLoader.exists(SHEET):
		_sheet = load(SHEET)
		_cell = int((JSON.parse_string(FileAccess.get_file_as_string(TABLE)) as Dictionary).spills.cell)
	if crowd.routine != null:
		crowd.routine.sent_on.connect(_on_sent)
	return self


## What `p` takes along from a stay at `from` to one at `to` (RoutineManager.Place, -1 the first of the night), on the `trip`-th way: an index of
## PeopleArt.LOADS, or -1 for empty hands. By their own seed: no dice.
static func pick(p: Person, from: int, to: int, trip: int) -> int:
	if p.soldier or p.profile == null or p.profile.role in [CitizenProfile.Role.CHILD, CitizenProfile.Role.CLERGY, CitizenProfile.Role.MONK,
			CitizenProfile.Role.BELLKEEPER, CitizenProfile.Role.WATCHMAN, CitizenProfile.Role.MAYOR, CitizenProfile.Role.NOBLE, CitizenProfile.Role.BEGGAR]:
		return -1
	var key := int(p.rng.seed) ^ SEED
	var roll := ArtKit.hash01(key, trip * 2)
	var among: Array = []
	if from == RoutineManager.Place.ERRAND:
		among = Trades.wares_at(p.anchor)
		if among.is_empty():
			among = PURCHASES
		if roll >= BOUGHT:
			among = []
	elif to == RoutineManager.Place.ERRAND:
		among = [&"covered"] if roll < TO_MARKET else []
	elif to == RoutineManager.Place.WORK:
		among = TOOLS.get(p.profile.role, []) if roll < TO_WORK else []
	elif from == RoutineManager.Place.WORK:
		among = YIELD.get(p.profile.role, []) if roll < FROM_WORK else []
	return -1 if among.is_empty() else PeopleArt.LOADS.find(among[ArtKit.pick(key, trip * 2 + 1, among.size())])


func _on_sent(p: Person, from: int, to: int) -> void:
	p.trips += 1
	if p.with_cart > 0:  # his hands are on the shafts, or the rope
		p.carry(-1)
		return
	var i := pick(p, from, to, p.trips)
	var had := p.burden >= 0
	p.carry(i)
	if i >= 0 and not had:
		carriers.append(p)


func _process(_delta: float) -> void:
	# A fright shows within four frames, whoever has it.
	for _i in ceili(carriers.size() / 4.0):
		if carriers.is_empty():
			break
		_next = (_next + 1) % carriers.size()
		var p: Variant = carriers[_next]
		if not is_instance_valid(p) or p.burden < 0:
			carriers.remove_at(_next)
		elif lets_go(p):
			drop(p)
			carriers.remove_at(_next)


## Whether `p` has other things to do than to hold on to a basket.
static func lets_go(p: Person) -> bool:
	return not p.is_alive() or p.mind in [Person.Mind.PANIC, Person.Mind.FLEE, Person.Mind.FIGHT, Person.Mind.CONFUSED, Person.Mind.COMPELLED, Person.Mind.ASLEEP] \
		or p.state != DummyEnemy.State.WANDER or p.is_down() or p.burning()


## `p` lets fall what they carry: it lies where they stood.
func drop(p: Person) -> void:
	if p.burden < 0:
		return
	if p.visible and not p.inside:
		lying.append([p.burden, (Iso.ground_to_screen(p.seen_ground()) + Vector2(3.0 if p.burden % 2 == 0 else -3.0, 1.0)).round(), p.trips % 2 == 1])
		if lying.size() > MOST:
			lying.pop_front()
		queue_redraw()
	p.carry(-1)


func _draw() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for one: Array in lying:
		var at: Vector2 = one[1]
		var i: int = LYING.get(PeopleArt.LOADS[one[0]], -1)
		if i >= 0 and _sheet != null:
			var size := Vector2(_cell, _cell) * SCALE
			draw_texture_rect_region(_sheet, Rect2(at - size * 0.5, size), Rect2(i * _cell, 0, _cell, _cell))
			continue
		var from := PeopleArt.load_rect(one[0])
		if from.size.x > 0.0:
			var size := from.size * SCALE
			draw_texture_rect_region(PeopleArt.hd_atlas(), Rect2(at - Vector2(size.x * 0.5, size.y * 0.8), size), from)
