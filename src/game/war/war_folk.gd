class_name WarFolk
extends Node2D
## Who lives behind the Crusade's battle (docs/superpowers/specs/2027-01-02-kak-war-siege-life-look-design.md): the townspeople in the street and the square inside the wall, who bring water to the
## gate and arrows and stones to the archers, work, tend the wounded and look up at the noise; and the servants of Halcyon's camp, in its south and north corner where nobody of the army walks.
## For the eye alone. They are no Persons: no list of the crowd's or the battle's has them, nobody sees them, they push nobody and stand in nobody's way, and nothing here is drawn from the battle's
## dice. They read the battle (a stone that strikes, the gate that breaks, a power, the end) and nothing reads them. A place out of the picture is not drawn and only its clock goes on.

enum Does { JOB, DUCK, STEP, FLEE, GONE, CHEER, DOWN }

const SHEET := "res://assets/pixellab/warfield/folk.png"
const MAP := "res://assets/pixellab/warfield/folk.json"
const CARTS := "res://assets/pixellab/town_life/carts.png"
const SE := 0
const SW := 1
const NE := 2
const NW := 3
const PACE := 1.1
const RUN := 2.9
## The ground one picture of a walk, or of a run, covers.
const WALK_STEP := 0.0625
const RUN_STEP := 0.11
## Who stands nearer than this to a stone that strikes ducks, and runs a few steps (STEP units) from it; how long he cowers.
const NEAR := 4.5
const STEP := 1.3
const COWER := Vector2(0.9, 2.2)
## A power that strikes the ground nearer than FALLS kills a servant of the camp; nearer than FRIGHT they all run.
const FALLS := 1.5
const FRIGHT := 7.0
const FADE := 1.4
## How high the wall's walk is drawn over the wall's own ground (WarCurtain).
const UP := WarCurtain.WALK
## A walker is moved every other picture, a place out of sight every so many seconds.
const TURNS := 2
const UNSEEN := 0.3
## Load numbers (PeopleArt.LOADS).
const WATER := 3
const SACK := 8
const WOOD := 9
const BREAD := 0
const GREENS := 1
## Where a fire of theirs burns, its size, and how high over the ground (px): the tent's in the town, the town's forge; the camp's two kitchens' and its forge.
const FIRES: Array[Array] = [[Vector2(42.1, 5.5), 0.9, 4.0], [Vector2(42.5, 10.3), 0.6, 8.0], [Vector2(-36.4, 20.9), 1.1, 3.0], [Vector2(-35.5, -20.7), 1.0, 5.0], [Vector2(-37.2, -19.6), 0.6, 8.0]]
## Out of the town: along the street to the east, past the cathedral. Out of the camp: to the west.
const STREET := [Vector2(44.5, 0.3), Vector2(51.5, 0.2)]
const AWAY := -42.5
## Inside the gate, where they cheer.
const SQUARE := Rect2(38.4, -1.3, 4.6, 3.6)

static var on := not "--siege=old" in OS.get_cmdline_user_args()
static var _sheet: Texture2D
static var _map := {}

var people: Array[One] = []
var things: Array[Thing] = []
var _places := {}
var _dref: WeakRef
var _night := false
var _turn := 0
var _lit_next := 0
## Who carries a lantern by night (WarTorches asks).
var lamps: Array[One] = []


class One extends Node2D:
	var place := &"town"
	var design := ""
	var n := 0
	var does := Does.JOB
	var at := Vector3.ZERO  # ground x, y, and px up
	var post := Vector3.ZERO
	## One who stays: what he does there. One who walks: round and round these points, loaded from the one to the other, with a stop at some of them.
	var act := &"idle"
	var facing := 0
	var faces := 0
	var way: Array[Vector3] = []
	var full := Vector2i(-1, -1)
	var load := -1
	var stops := {}
	var leg := 0
	var clock := 0.0
	var wait := 0.0
	var gone := 0.0
	var road: Array[Vector2] = []
	var left := 1.0
	var lamp := false
	var hurt := false  # he lies on a blanket; when all must run he gets up
	var hop := 0.0
	# what is shown
	var row := 0
	var frame := 0
	var held := -1

	func loaded() -> bool:
		return load >= 0 and does == Does.JOB and (way.is_empty() or (leg >= full.x and leg < full.y))

	func _draw() -> void:
		var info := PeopleArt.info(design)
		draw_rect(Rect2(-4.0, -1.0, 9.0, 2.0), DummyEnemy.COL_SHADOW)
		var back := row % 4 >= NE
		if held >= 0 and back:
			_draw_load(info)
		var dst := Person.sprite_dst(design, Vector2(0.0, -hop))
		draw_texture_rect_region(info[6], dst, Person.sprite_src(design, row >> 2, row % 4, frame), Color.WHITE, false, false)
		PeopleArt.draw_cloth(self, info, row, frame, dst)
		if held >= 0 and not back:
			_draw_load(info)

	func _draw_load(info: Array) -> void:
		var from := PeopleArt.load_rect(held)
		var f := row % 4
		var hold := PeopleArt.HELD_BACK if f >= NE else PeopleArt.HELD_FRONT
		hold.x *= 1.0 if f == SE or f == NE else -1.0
		draw_texture_rect_region(info[6], Rect2((hold - Vector2(from.size.x * 0.5, from.size.y)) * float(info[7]), from.size * float(info[7])), from, Color.WHITE, false, false)


## A thing that stands there, or a horse at its line: a picture of WarFolk's own sheet, of the field's, or a cart.
class Thing extends Node2D:
	var kind := ""
	var flat := false
	var horse := ""
	var side := 1
	var frame := 0
	var clock := 0.0

	func _draw() -> void:
		if horse != "":
			draw_rect(Rect2(-9.0, -2.0, 19.0, 4.0), DummyEnemy.COL_SHADOW)
			Critters.paint(self, horse, Vector2i(Critters.row(horse, "idle", false).x, frame), side, float(Critters.KINDS.horse.k), 0.0, false, Vector2.ZERO)
		elif kind.begins_with("cart:"):
			draw_texture_rect_region(load(WarFolk.CARTS), Rect2(-25.5, -26.0, 51.0, 36.0), Rect2(0.0, float(int(kind.trim_prefix("cart:"))) * 48.0, 68.0, 48.0))
		elif WarFolk._map.has(kind):
			var r: Array = WarFolk._map[kind]
			draw_texture_rect_region(WarFolk._sheet, Rect2(r[4], r[5], r[2], r[3]), Rect2(r[0], r[1], r[2], r[3]))
		else:
			WarFieldAtlas.draw(self, kind, Vector2.ZERO)


## The fires as WarFire and the light map want them: {g (ground), size, up (px)}.
static func fires() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if on:
		for f in FIRES:
			out.append({"g": f[0], "size": f[1], "up": f[2]})
	return out


static func art() -> Texture2D:
	if _map.is_empty() and FileAccess.file_exists(MAP):
		_map = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	if _sheet == null and ResourceLoader.exists(SHEET):
		_sheet = load(SHEET)
	return _sheet


func setup(d: CrusadeDirector, night: bool) -> WarFolk:
	name = "WarFolk"
	_dref = weakref(d)
	_night = night
	WarFolk.art()
	for p: StringName in [&"town", &"south", &"north"]:
		var h := Node2D.new()
		h.name = String(p).capitalize()
		h.y_sort_enabled = true
		h.z_index = 1 if p == &"town" else 0  # (the wall is drawn last of all that stands on the field: who is inside it is drawn over it)
		h.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(h)
		_places[p] = {"node": h, "seen": true, "owed": 0.0, "box": Rect2()}
	_town()
	_camp_south()
	_camp_north()
	for o in people:
		_lay(o, true)
		if o.lamp and night:
			lamps.append(o)
	for p: StringName in _places:
		var box := Rect2()
		for c: Node2D in (_places[p].node as Node2D).get_children():
			box = Rect2(c.position, Vector2.ZERO) if box.size == Vector2.ZERO and box.position == Vector2.ZERO else box.expand(c.position)
		_places[p].box = box.grow(90.0)
	return self


# --- who does what ------------------------------------------------------------------------------------------------------------------------------------------------------------------

func _one(place: StringName, design: String, at: Vector3) -> One:
	var o := One.new()
	o.place = place
	o.design = design
	o.n = people.size()
	o.at = at
	o.post = at
	o.clock = float(posmod(o.n * 37, 50)) * 0.1
	o.material = WarPalette.material()
	(_places[place].node as Node2D).add_child(o)
	people.append(o)
	return o


func _stay(place: StringName, design: String, at: Vector2, act: StringName, facing: int) -> One:
	var o := _one(place, design, Vector3(at.x, at.y, 0.0))
	var no := PeopleArt.ANIMS.find(act)
	if facing >= NE and not PeopleArt.has_anim(design, no, facing):
		facing -= 2  # (many a craft is drawn from the front alone)
	o.act = act if PeopleArt.has_anim(design, no, facing) else &"idle"
	o.facing = facing
	o.faces = facing
	return o


## One who goes round `way`, loaded from its point `full.x` to its point `full.y`; he begins `phase` (0 to 1) of the way round. `stops`: point -> how long he stays there.
func _round(place: StringName, design: String, way: Array[Vector3], load: int, full: Vector2i, phase: float, stops := {}) -> One:
	var whole := 0.0
	for i in way.size():
		whole += _far(way[i], way[(i + 1) % way.size()])
	var to := whole * phase
	var leg := 0
	while to > _far(way[leg], way[(leg + 1) % way.size()]):
		to -= _far(way[leg], way[(leg + 1) % way.size()])
		leg += 1
	var a := way[leg]
	var b := way[(leg + 1) % way.size()]
	var o := _one(place, design, a.lerp(b, to / maxf(_far(a, b), 0.01)))
	o.way = way
	o.leg = leg
	o.load = load
	o.full = full
	o.stops = stops
	return o


static func _far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) + absf(a.z - b.z) / 32.0


func _put(place: StringName, kind: String, at: Vector2, flat := false) -> Thing:
	var t := Thing.new()
	t.kind = kind
	t.position = Iso.ground_to_screen(at).round()
	t.flat = flat
	if flat:
		t.z_as_relative = false
		t.z_index = WarFieldArt.FLAT_Z + 3
	(_places[place].node as Node2D).add_child(t)
	things.append(t)
	return t


func _town() -> void:
	var p := &"town"
	# water from the well to the barrels by the gate: in case they fire it
	var water: Array[Vector3] = [Vector3(42.9, 4.1, 0), Vector3(41.7, 2.2, 0), Vector3(38.7, 1.5, 0), Vector3(38.5, 2.1, 0), Vector3(41.3, 2.8, 0), Vector3(42.4, 4.4, 0)]
	for i in 7:
		var o := _round(p, ["resident_b#madder", "laborer", "resident_a#woad", "caregiver_a", "resident_b#weld", "maiden", "resident_a#moss"][i], water, WATER, Vector2i(0, 2), float(i) / 7.0, {0: 1.6, 2: 1.3})
		o.lamp = i % 3 == 0
	_put(p, "yard_barrel_1", Vector2(38.15, 1.75))
	_put(p, "yard_barrel_1", Vector2(38.4, 1.45))
	# arrows and stones from the cart up the stairs, and laid down behind the archers
	_put(p, "cart:4", Vector2(38.7, 7.5))
	_put(p, "stones", Vector2(37.8, 6.3))
	_put(p, "sheaf", Vector2(38.45, 6.5))
	for i in 4:
		var far := 5.2 + 1.3 * float(i)
		var up: Array[Vector3] = [Vector3(38.1, 7.85, 0), Vector3(37.35, 7.1, 0), Vector3(36.85, 4.35, 0), Vector3(36.7, 2.75, UP), Vector3(36.22, 2.55, UP), Vector3(36.22, far, UP), Vector3(36.22, 2.75, UP),
			Vector3(36.85, 2.95, UP), Vector3(37.0, 4.35, 0), Vector3(37.8, 7.2, 0)]
		_round(p, ["laborer", "craft_b", "youth", "resident_a"][i], up, [WOOD, SACK, WOOD, SACK][i], Vector2i(0, 5), 0.06 + 0.25 * float(i), {0: 1.8, 5: 1.6})
	# the smith, who mends blades, and his boy at the fire
	_put(p, "forge", Vector2(42.5, 10.4))
	_put(p, "anvil", Vector2(41.75, 10.75))
	_stay(p, "craft_a", Vector2(41.95, 11.15), &"trade", NW)
	_stay(p, "youth", Vector2(43.0, 10.95), &"work", NW)
	# wood for stakes
	_put(p, "logs_1", Vector2(43.45, 8.55))
	_put(p, "logs_pile", Vector2(42.85, 8.2))
	_stay(p, "laborer", Vector2(43.0, 8.9), &"chop", SE)
	# new arrows
	_put(p, "table", Vector2(43.5, 6.9))
	_put(p, "sheaf", Vector2(42.85, 6.55))
	_stay(p, "craft_b", Vector2(43.05, 7.3), &"work", NE)
	_stay(p, "resident_b#linen", Vector2(43.95, 7.35), &"work", NW)
	# the wounded by the tent, and the fire where water boils
	_put(p, "camp_fire", Vector2(42.1, 5.55))
	for i in 3:
		var bed: Vector2 = [Vector2(40.15, 4.35), Vector2(41.1, 4.0), Vector2(41.0, 5.05)][i]
		_put(p, "blanket_" + "abc"[i], bed, true)
		var o := _stay(p, ["militia_spear", "militia_archer", "militia_spear"][i], bed + Vector2(0.06, 0.06), &"death", SE)
		o.hurt = true
		o.does = Does.DOWN
		o.clock = 60.0
	_stay(p, "caregiver_b", Vector2(40.5, 4.65), &"pray", NW)
	_stay(p, "clergy", Vector2(41.55, 4.6), &"pray", NW)
	_round(p, "caregiver_a", [Vector3(41.5, 3.5, 0), Vector3(42.6, 3.4, 0)] as Array[Vector3], WATER, Vector2i(1, 2), 0.3, {0: 3.0, 1: 2.0})
	# the street by the gate: they look up, point, and talk
	_stay(p, "elder_a", Vector2(39.0, -0.9), &"point", NW).lamp = true
	_stay(p, "child_a", Vector2(39.55, -0.75), &"lookup", NW)
	_stay(p, "child_b", Vector2(39.3, -0.35), &"lookup", NW)
	_stay(p, "resident_b#teal", Vector2(40.9, -1.15), &"talk", SE)
	_stay(p, "merchant_a", Vector2(41.5, -0.95), &"talk", NW)
	_stay(p, "resident_a#plum", Vector2(41.1, -0.5), &"talk", NE)
	_stay(p, "resident_a", Vector2(37.75, -2.8), &"lookup", NW)
	_stay(p, "resident_b#orange", Vector2(38.35, -2.95), &"talk", NW)
	_round(p, "farmer", [Vector3(44.3, 0.6, 0), Vector3(40.2, 0.35, 0), Vector3(40.4, 0.75, 0), Vector3(47.5, 0.9, 0)] as Array[Vector3], SACK, Vector2i(0, 1), 0.1, {1: 2.5})
	_round(p, "farmwife", [Vector3(46.5, -0.4, 0), Vector3(42.4, 0.1, 0), Vector3(42.6, 0.4, 0)] as Array[Vector3], BREAD, Vector2i(0, 1), 0.5, {1: 4.0, 0: 2.0})


func _camp_south() -> void:
	var p := &"south"
	for t: Array in [["halcyon_pavilion_b", -39.0, 20.2], ["halcyon_pavilion_a", -39.2, 23.4], ["cauldron", -36.4, 20.8], ["table", -37.5, 22.1], ["bench", -36.9, 22.3],
			["bench", -35.5, 21.6], ["sacks", -35.5, 20.2], ["yard_barrel_3", -35.1, 20.6], ["gpt_wagon", -34.1, 22.9], ["yard_crates_4", -36.5, 23.7], ["logs_pile", -37.6, 18.95], ["haystack_2", -36.9, 18.3],
			["trough", -34.3, 19.75], ["yard_crates_2", -37.2, 23.5]]:
		_put(p, t[0], Vector2(t[1], t[2]))
	_stay(p, "innkeeper", Vector2(-36.0, 20.35), &"work", SW).lamp = true
	_stay(p, "laborer", Vector2(-38.0, 18.6), &"chop", SE)
	_stay(p, "farmer", Vector2(-36.75, 21.75), &"talk", NE)
	_stay(p, "resident_a#linen", Vector2(-37.35, 21.35), &"talk", SE)
	_stay(p, "craft_b", Vector2(-35.55, 21.15), &"idle", SW)
	_stay(p, "resident_a#weld", Vector2(-38.1, 22.5), &"talk", NE)
	_stay(p, "clergy", Vector2(-38.0, 20.9), &"talk", SE)
	_round(p, "farmwife", [Vector3(-34.9, 20.9, 0), Vector3(-35.9, 20.05, 0), Vector3(-35.2, 19.9, 0)] as Array[Vector3], GREENS, Vector2i(0, 1), 0.2, {0: 1.5, 1: 2.5})
	for i in 3:
		_round(p, ["laborer", "farmer", "laborer"][i], [Vector3(-35.2, 22.4, 0), Vector3(-36.9, 23.1, 0), Vector3(-36.1, 23.5, 0), Vector3(-34.9, 22.9, 0)] as Array[Vector3], SACK, Vector2i(0, 1), 0.33 * float(i), {0: 1.6, 1: 1.3})
	for i in 3:
		var x := -35.3 + 1.15 * float(i)
		_put(p, "line", Vector2(x - 0.55, 18.5))
		_horse(p, ["horse", "horse", "horse_grey"][i], Vector2(x, 19.15), 1 if i != 1 else -1)
	_round(p, "youth", [Vector3(-35.7, 19.15, 0), Vector3(-34.5, 19.5, 0), Vector3(-32.9, 19.5, 0), Vector3(-33.1, 19.8, 0), Vector3(-35.0, 19.8, 0)] as Array[Vector3], GREENS, Vector2i(0, 2), 0.3, {0: 1.5, 2: 2.0})
	_round(p, "farmer", [Vector3(-34.0, 20.15, 0), Vector3(-36.0, 20.0, 0), Vector3(-34.4, 20.4, 0)] as Array[Vector3], WATER, Vector2i(0, 1), 0.7, {0: 2.0, 1: 2.5}).lamp = true


func _camp_north() -> void:
	var p := &"north"
	for t: Array in [["halcyon_pavilion_b", -38.9, -22.9], ["halcyon_pavilion_a", -35.6, -23.3], ["halcyon_rack", -39.0, -20.3], ["camp_fire", -35.5, -20.7], ["bench", -35.0, -21.3], ["bench", -34.9, -20.3], ["forge", -37.2, -19.7],
			["anvil", -36.5, -19.3], ["altar", -33.3, -23.1], ["cart_1", -31.6, -21.9], ["yard_crates_1", -32.4, -21.3], ["yard_barrel_1", -32.0, -20.9], ["spears_1", -37.9, -19.35], ["logs_pile", -36.3, -20.1]]:
		_put(p, t[0], Vector2(t[1], t[2]))
	for i in 7:
		_put(p, "line", Vector2(-34.35 + 1.15 * float(i), -19.9))
		_horse(p, ["horse_grey", "horse"][i % 2], Vector2(-33.8 + 1.15 * float(i), -19.35), 1 if i % 3 != 2 else -1)
	_stay(p, "craft_a", Vector2(-36.3, -18.95), &"trade", NW)
	_stay(p, "youth", Vector2(-36.75, -19.95), &"work", SW)
	_stay(p, "craft_b", Vector2(-38.4, -20.0), &"work", NW)
	_stay(p, "clergy", Vector2(-32.9, -22.6), &"pray", NW)
	_stay(p, "flagellant", Vector2(-32.3, -22.4), &"pray", NW)
	_stay(p, "farmer", Vector2(-32.9, -21.9), &"pray", NW)
	_stay(p, "resident_a#linen", Vector2(-33.5, -22.1), &"pray", NE)
	_stay(p, "laborer", Vector2(-35.0, -20.75), &"talk", NW)
	_stay(p, "resident_a#weld", Vector2(-35.9, -20.3), &"talk", SE).lamp = true
	for i in 2:
		_put(p, "blanket_" + "ac"[i], Vector2(-37.5 + 0.9 * float(i), -21.7 - 0.1 * float(i)), true)
		var o := _stay(p, ["laborer", "farmer"][i], Vector2(-37.44 + 0.9 * float(i), -21.64 - 0.1 * float(i)), &"death", SE)
		o.does = Does.DOWN
		o.clock = 60.0
	_stay(p, "clergy", Vector2(-37.0, -21.2), &"pray", NW)
	for i in 2:
		_round(p, ["laborer", "farmer"][i], [Vector3(-32.1, -21.2, 0), Vector3(-36.0, -19.6, 0), Vector3(-35.7, -19.2, 0), Vector3(-31.9, -20.6, 0)] as Array[Vector3], [WOOD, SACK][i], Vector2i(0, 1), 0.5 * float(i), {0: 1.6, 1: 1.4})


func _horse(place: StringName, coat: String, at: Vector2, side: int) -> void:
	var t := _put(place, "", at)
	t.horse = coat
	t.side = side
	t.clock = float(things.size() % 7) * 0.6


# --- what they hear of -------------------------------------------------------------------------------------------------------------------------------------------------------------

## A stone struck the wall or the ground at `at`, or the gate broke (WarSiegeMarks.struck).
func heard(what: StringName, at: Vector2) -> void:
	if what == &"gate":
		for o in people:
			if o.place == &"town":
				_flee(o)
		return
	for o in people:
		if o.place == &"town" and o.does == Does.JOB and Vector2(o.at.x, o.at.y).distance_to(at) < NEAR:
			_duck(o, at)


## A power struck at `at`. Of the town's people only those ducked who stood near; the camp's run, and who stood in it falls.
func power(key: String, at: Vector2) -> void:
	var hard := key in WarScars.FIRE_KEYS or key in WarScars.CRATER_KEYS or key in WarScars.BLIGHT_KEYS
	for o in people:
		if o.does == Does.GONE or o.does == Does.DOWN:
			continue
		var far := Vector2(o.at.x, o.at.y).distance_to(at)
		if o.place == &"town":
			if far < NEAR and hard and o.does == Does.JOB:
				_duck(o, at)
		elif hard and far < FALLS:
			o.does = Does.DOWN
			o.clock = 0.0
		elif far < FRIGHT and (hard or far < FALLS * 2.0):
			_flee(o)


## The battle is over. `won`: for the town.
func ended(won: bool) -> void:
	for o in people:
		if (o.does == Does.DOWN and not o.hurt) or (o.hurt and won):
			continue
		if (o.place == &"town") == won:
			if o.does == Does.GONE or o.does == Does.FLEE:
				o.at = Vector3(STREET[1].x, STREET[1].y + 0.14 * float(o.n % 7) - 0.4, 0.0) if o.does == Does.GONE else o.at
				if o.place != &"town":
					continue
			o.left = 1.0
			o.does = Does.CHEER
			o.clock = 0.0
			o.road.clear()
			if o.place == &"town" and o.at.z <= 0.0:
				o.road.append(SQUARE.position + Vector2(fposmod(float(o.n) * 0.7549, 1.0), fposmod(float(o.n) * 0.5698 + 0.11, 1.0)) * SQUARE.size)
		elif o.does != Does.GONE:
			_flee(o)


## An hour after the battle (WarAftermath): the square and both camps are empty, the horses are led away. What they worked at stands there still.
func gone_home() -> void:
	set_process(false)
	for o in people:
		o.visible = false
	for t in things:
		t.visible = t.visible and t.horse == ""


func _duck(o: One, from: Vector2) -> void:
	o.does = Does.DUCK
	o.wait = COWER.x + (COWER.y - COWER.x) * fposmod(float(o.n) * 0.618, 1.0)
	o.clock = 0.0
	o.road.clear()
	if o.at.z <= 0.0:
		var off := Vector2(o.at.x, o.at.y) - from
		var to := Vector2(o.at.x, o.at.y) + (off.normalized() if off.length() > 0.1 else Vector2.RIGHT) * STEP
		o.road.append(Vector2(maxf(to.x, 37.2), to.y))


func _flee(o: One) -> void:
	if o.does in [Does.GONE, Does.FLEE] or (o.does == Does.DOWN and not o.hurt):
		return
	o.does = Does.FLEE
	o.left = 1.0
	o.clock = 0.0
	o.wait = 0.5 * fposmod(float(o.n) * 0.618, 1.0) + (0.8 if o.hurt else 0.0)
	o.road.clear()
	var side := Vector2(0.0, 0.9 * (fposmod(float(o.n) * 0.382, 1.0) - 0.5))
	if o.place != &"town":
		o.road.append(Vector2(AWAY, o.at.y + side.y * 3.0))
		return
	if o.at.z > 0.0:  # (down the stairs first)
		o.road.append_array([Vector2(36.75, 2.75), Vector2(36.85, 4.3)])
	if o.at.y > 2.6 and o.at.x < 39.8:
		o.road.append_array([Vector2(39.6, 5.1), Vector2(41.3, 2.3)])  # (round the tent, which is painted on the ground)
	elif o.at.y > 2.6 and o.at.x < 43.6:
		o.road.append(Vector2(clampf(o.at.x, 39.0, 43.4), 2.2))
	o.road.append(STREET[0] + side)
	o.road.append(STREET[1] + side)


# --- each picture ------------------------------------------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_turn += 1
	var view := Rect2()
	var vp := get_viewport() if is_inside_tree() else null
	if vp != null:
		view = vp.canvas_transform.affine_inverse() * vp.get_visible_rect()
	for name_: StringName in _places:
		var p: Dictionary = _places[name_]
		var seen := vp == null or view.intersects(p.box)
		if seen != bool(p.seen):
			p.seen = seen
			(p.node as Node2D).visible = seen
		p.owed = float(p.owed) + delta
		if not seen and float(p.owed) < UNSEEN:
			continue
		var far := float(p.owed)
		p.owed = 0.0
		for o in people:
			if o.place == name_ and o.does != Does.GONE:
				_step(o, far, seen)
		if seen:
			_step_horses(far, p.node)
	if _night and not people.is_empty():
		_light(people[_turn % people.size()])


func _step_horses(delta: float, node: Node2D) -> void:
	for t in things:
		if t.horse == "" or t.get_parent() != node:
			continue
		t.clock += delta
		var n := Critters.row(t.horse, "idle", false).y
		var f := clampi(int(fmod(t.clock, float(n) / 6.0 + 2.5) * 6.0), 0, n - 1)
		if f != t.frame:
			t.frame = f
			t.queue_redraw()


func _step(o: One, delta: float, seen: bool) -> void:
	o.clock += delta
	match o.does:
		Does.JOB:
			if not o.way.is_empty():
				if o.wait > 0.0:
					o.wait -= delta
				else:
					_walk_round(o, PACE * delta)
			elif absf(o.at.x - o.post.x) + absf(o.at.y - o.post.y) > 0.01:
				_go(o, Vector2(o.post.x, o.post.y), PACE * delta)
		Does.DUCK:
			o.wait -= delta
			if o.wait <= 0.0:
				o.does = Does.STEP if not o.road.is_empty() else Does.JOB
				o.wait = 0.0
		Does.STEP:
			if o.road.is_empty() or _go(o, o.road[0], RUN * delta):
				o.does = Does.JOB
				o.road.clear()
				o.wait = 1.2 if not o.way.is_empty() else 0.0
		Does.FLEE:
			if o.wait > 0.0:
				o.wait -= delta
			elif _go(o, o.road[0], RUN * (0.65 if o.hurt else 1.0) * delta):
				o.road.remove_at(0)
				if o.road.is_empty():
					o.does = Does.GONE
			elif o.road.size() == 1 and Vector2(o.at.x, o.at.y).distance_to(o.road[0]) < FADE:
				o.left = Vector2(o.at.x, o.at.y).distance_to(o.road[0]) / FADE
		Does.CHEER:
			if not o.road.is_empty() and _go(o, o.road[0], RUN * 0.8 * delta):
				o.road.clear()
				o.facing = NW
	if seen:
		_lay(o)


## One goes `far` towards `to`; true when he is there. On the stairs he goes down with them.
func _go(o: One, to: Vector2, far: float) -> bool:
	var was := Vector2(o.at.x, o.at.y)
	var off := to - was
	var d := off.length()
	if d <= far:
		o.at.x = to.x
		o.at.y = to.y
		if to.y > 4.2:
			o.at.z = 0.0
		return true
	_turn_to(o, off)
	if o.at.z > 0.0 and to.y > was.y and to.y > 4.2:
		o.at.z = maxf(o.at.z - UP * far / 1.55, 0.0)
	o.at.x += off.x / d * far
	o.at.y += off.y / d * far
	o.gone += far
	return false


func _walk_round(o: One, far: float) -> void:
	var to := o.way[(o.leg + 1) % o.way.size()]
	var d := _far(o.at, to)
	_turn_to(o, Vector2(to.x - o.at.x, to.y - o.at.y))
	o.gone += minf(far, d)
	if d > far:
		o.at = o.at.move_toward(to, 0.0) if d <= 0.0 else o.at.lerp(to, far / d)
		return
	o.at = to
	o.leg = (o.leg + 1) % o.way.size()
	o.wait = float(o.stops.get(o.leg, 0.0))


static func _turn_to(o: One, off: Vector2) -> void:
	if off.length_squared() < 0.0001:
		return
	var s := Iso.ground_to_screen(off)
	o.facing = (0 if s.x >= 0.0 else 1) + (0 if s.y >= 0.0 else 2)


## What he shows now; drawn again only when that is another picture.
func _lay(o: One, force := false) -> void:
	var px := (Iso.ground_to_screen(Vector2(o.at.x, o.at.y)) - Vector2(0.0, o.at.z)).round()
	if o.position != px and (force or o.does != Does.JOB or (_turn + o.n) % TURNS == 0):
		o.position = px
	if o.does == Does.GONE:
		o.visible = false
		return
	o.visible = true
	o.modulate.a = o.left
	var anim := 0
	var pic := -1
	var hop := 0.0
	match o.does:
		Does.JOB:
			if (not o.way.is_empty() and o.wait <= 0.0) or (o.way.is_empty() and absf(o.at.x - o.post.x) + absf(o.at.y - o.post.y) > 0.01):
				anim = 1
				pic = int(o.gone / WALK_STEP)
			elif o.way.is_empty():
				anim = PeopleArt.ANIMS.find(o.act)
				if o.gone > 0.0:
					o.gone = 0.0
					o.facing = o.faces
		Does.DUCK:
			anim = PeopleArt.UNDER_ARROWS
		Does.STEP, Does.FLEE:
			anim = 2 if o.wait <= 0.0 else PeopleArt.ANIMS.find(&"getup" if o.hurt else &"lookup")
			pic = int(o.gone / RUN_STEP) if anim == 2 else -1
		Does.CHEER:
			if not o.road.is_empty():
				anim = 2
				pic = int(o.gone / RUN_STEP)
			else:
				var t := fposmod(o.clock + 0.37 * float(o.n), 1.1)
				hop = roundf(maxf(sin(t / 0.45 * PI), 0.0) * 4.0) if t < 0.45 else 0.0
				anim = PeopleArt.ANIMS.find(&"scream") if t < 0.7 else 0
		Does.DOWN:
			anim = 4
	var row := anim * 4 + o.facing
	var n := int(PeopleArt.info(o.design)[4][row]) if row < (PeopleArt.info(o.design)[4] as Array).size() else 0
	if n <= 0:
		row = o.facing
		n = maxi(int(PeopleArt.info(o.design)[4][row]), 1)
		anim = 0
	if pic < 0:
		var fps := PeopleArt.FPS_AT[anim]
		if anim == 4:
			pic = mini(int(o.clock * fps), n - 1)
		elif PeopleArt.ONCE_AT[anim]:
			pic = mini(int(fmod(o.clock, float(n) / fps + 1.6) * fps), n - 1)
		else:
			pic = int(o.clock * fps)
	pic = posmod(pic, n)
	var held := o.load if o.loaded() else -1
	if force or row != o.row or pic != o.frame or held != o.held or hop != o.hop:
		o.row = row
		o.frame = pic
		o.held = held
		o.hop = hop
		o.queue_redraw()


func _light(o: One) -> void:
	var d := _dref.get_ref() as CrusadeDirector
	if d == null or d.crowd == null or not is_instance_valid(d.crowd._field):
		return
	var l: LightField = d.crowd._field.lights
	if l != null:
		var c := DummyEnemy.lit(l.sample(Vector2(o.at.x, o.at.y)), maxf(l.ambient, 0.01), l.tint)
		o.modulate = Color(c, o.left)
