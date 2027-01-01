class_name PeopleArt
extends RefCounted
## People sprites (PixelLab people; docs/superpowers/specs/2026-10-03-pixellab-people-design.md): which design a
## citizen or soldier wears, and where each animation frame sits in the shared atlas (assets/pixellab/people/atlas.png,
## packed by tools/dev/make_people_atlas.py from the PixelLab frames). The atlas also holds a white silhouette of every
## frame: Person draws it over the sprite to tint it (char, ice, flash, sickness) with no shader of its own, so every
## person stays in one draw batch. Shown while SpriteArt.on(): F7 and `-- --art=procedural` switch people too.

const DIR := "res://assets/pixellab/people/"
## The second atlas (tools/dev/make_people_atlas.py): the designs bigger than the people's 24 px cell, on 48 px cells, and the
## Battering Ram's object sheet (manifest "ram"). Its designs are found by has(), info(), frame_rect() and the rest like any other.
const WAR_DIR := "res://assets/pixellab/war/"
## The sharper people (2026-12-25; docs/superpowers/specs/2026-12-25-people-hd-pilot-design.md): figures 22 px tall on 32 px cells,
## drawn on the houses' own pixel grid. Packed by tools/dev/make_people_hd.py. Worn while `hd` is on (the default since the user's
## yes, 2026-12-25; `-- --sprites=today` goes back to the people atlas), and only by the
## designs its manifest holds: everyone else keeps the people atlas.
const HD_DIR := "res://assets/pixellab/people_hd/"
const ANIMS := [&"idle", &"walk", &"run", &"stumble", &"death", &"scream", &"lurch", &"swing", &"getup", &"pray",
	&"point", &"lookup", &"cower", &"talk", &"work", &"dig", &"douse", &"push", &"haul", &"load", &"trade",
	&"chop", &"sweep", &"crook", &"lean", &"sit", &"cart"]
## Frames a second per animation.
const FPS := {&"idle": 4.0, &"walk": 8.0, &"run": 12.0, &"stumble": 10.0, &"death": 12.0, &"scream": 8.0,
	&"lurch": 8.0, &"swing": 12.0, &"getup": 10.0, &"pray": 8.0, &"point": 10.0, &"lookup": 6.0, &"cower": 10.0,
	&"talk": 8.0, &"work": 8.0, &"dig": 10.0, &"douse": 10.0, &"push": 8.0, &"haul": 8.0, &"load": 8.0, &"trade": 7.0, &"chop": 8.0, &"sweep": 7.0, &"crook": 8.0, &"lean": 4.0, &"sit": 6.0, &"cart": 8.0}
## FPS by ANIMS index.
const FPS_AT: Array[float] = [4.0, 8.0, 12.0, 10.0, 12.0, 8.0, 8.0, 12.0, 10.0, 8.0, 10.0, 6.0, 10.0, 8.0, 8.0, 10.0, 10.0, 8.0, 8.0, 8.0, 7.0, 8.0, 7.0, 8.0, 4.0, 6.0, 8.0]
## The animations that play once and hold their last frame.
const ONCE: Array[StringName] = [&"stumble", &"death", &"scream", &"swing", &"getup", &"pray", &"point", &"lookup",
	&"cower", &"douse", &"load", &"chop"]
## ONCE by ANIMS index, for the per-frame pose code.
const ONCE_AT: Array[bool] = [false, false, false, true, true, true, false, true, true, true, true, true, true, false, false, false, true, false, false, true, false, true, false, false, false, false, false]
## The diagonals, in atlas order: front-right, front-left, back-right, back-left.
enum Facing { SE, SW, NE, NW }
const DIR_NAMES := ["south-east", "south-west", "north-east", "north-west"]
## Each citizen role's designs, in CitizenProfile.Role order: one look, or two picked by the person's look. The
## capital's roles wear existing designs: the baker a merchant's, the washer a commoner's (a resident's), the dockworker
## the labourer's, the monk the priest's, the beggar the plainer resident look (no ragged design yet).
const CITIZEN := [["resident_a", "resident_b"], ["merchant_a", "merchant_b"], ["craft_a", "craft_b"], ["laborer"],
	["clergy"], ["caregiver_a", "caregiver_b"], ["farmer"], ["bellkeeper"], ["engineer"], ["watchman"],
	["mayor"], ["noble"], ["merchant_a", "merchant_b"], ["resident_a", "resident_b"], ["laborer"], ["clergy"],
	["resident_b"], ["child_a", "child_b", "child_c", "child_d"]]
## Designs not generated yet that wear another's until they are: the watchman (v0.08) the bellkeeper's dark navy coat
## and cap, the nearest to his dark cloak (Person draws his lantern over it); the Mayor (v0.09) a merchant's, with
## Person's gold chain over it, and the Prince's noble a resident's, with its crown; and the Lantern Knight (v0.10 M3)
## an escort's white tabard until M5's PixelLab pass.
## The children (Children) wear the residents' looks until their own designs are in the atlas; Person then draws the
## stand-in smaller (Person.CHILD_STAND_IN_SCALE).
## The Crusade War's 13 named figures (spec 10, CW22) have their own art now (Task 12): eleven in the people atlas beside the
## town's blocks and the mounted knight and the Champion in the war atlas (WAR_DIR, 48 px cells), so they need no stand-in.
const STAND_INS := {"watchman": "bellkeeper", "mayor": "merchant_a", "noble": "resident_a", "knight": "escort",
	"child_a": "resident_a", "child_b": "resident_b", "child_c": "resident_a", "child_d": "resident_b"}
## Each soldier's design, in Person.Corps order.
const SOLDIER := ["guard", "marshal", "escort", "rescue", "knight"]
## Stand-ins while a design is not generated yet.
const FALLBACK_CITIZEN := "resident_a"
const FALLBACK_SOLDIER := "guard"

## What people carry in their arms (tools/dev/make_town_life.py's LOADS, in this order), painted small into the sharper people's own atlas: a load is
## one more picture from the sheet a figure is drawn from. What the old art has none of, nobody carries.
const LOADS: Array[StringName] = [&"bread", &"greens", &"covered", &"water", &"apples", &"fish", &"cloth", &"jug", &"sack", &"wood", &"pots", &"meat"]
## Where the middle of a load's lower edge is held, in the figures' own px from the feet: before the belly of one who comes toward us, and past the
## side of one who goes away (it is drawn behind him then); and where it stands when it is put down beside him.
const HELD_FRONT := Vector2(3.0, -4.0)
const HELD_BACK := Vector2(5.0, -5.0)
const PUT_DOWN := Vector2(9.0, 1.0)
const PUT_BY_SEAT := Vector2(14.0, 2.0)

static var _manifest := {}
static var _loaded := false
static var _atlas: Texture2D
static var _war_manifest := {}
static var _war_atlas: Texture2D
## The sharper people on, unless the command line asks for the old art (`-- --sprites=today`); set_hd() changes it.
static var hd := not "--sprites=today" in OS.get_cmdline_user_args()
## How large the sharper people are drawn: at 0.75 a resident's 22 pixels stand as tall as the people atlas's 17, and a door still fits him (at 1, one art
## pixel to one world pixel, he read as a giant). The world is drawn at the screen's own resolution, so the smaller figure keeps its pixels.
## `-- --sprite-scale=1` tries another size.
const HD_SCALE := 0.75
static var hd_scale := _scale_arg()
## Clothes in other colours (docs/superpowers/specs/2026-12-26-clothes-colours.md): a town of 260 has 16 looks, so three in ten people had their double
## beside them. A townsman's design may name a dye after a "#" ("resident_b#moss"): his body is drawn as it is and his clothes, which the sharper people's
## atlas holds once more in greys, over it in that colour (draw_cloth()). Dyes that stand out from the tan streets (a brown vanishes on them); the soldiers'
## navy and steel, the clergy's white and red and the bell keeper's navy stay theirs. In "own" a design keeps the colours it was painted in. Off headless,
## so that a suite meets the plain designs; `-- --clothes=own` turns it off in the game.
const DYES := {"own": Color.WHITE, "madder": Color8(208, 64, 52), "moss": Color8(116, 166, 74), "linen": Color8(234, 222, 190), "woad": Color8(94, 134, 206),
	"orange": Color8(228, 130, 54), "plum": Color8(170, 90, 152), "teal": Color8(66, 160, 150), "weld": Color8(234, 188, 74), "rose": Color8(220, 128, 136)}
static var dyes := DisplayServer.get_name() != "headless" and not "--clothes=own" in OS.get_cmdline_user_args()
## More faces (docs/superpowers/specs/2027-01-01-town-folk.md): of the people of a role who would wear a look, so many in a hundred wear one of these
## instead, by the same number their dye goes by, so that nobody's look, place or day is drawn anew. Off headless, as the dyes are, so that a suite meets
## the plain designs; `-- --folk=off` turns them off in the game. {role (CitizenProfile.Role): {the look: [[the other look, in a hundred], ...]}}
const FOLK := {
	0: {"resident_a": [["youth", 24], ["elder_a", 20], ["pedlar", 5], ["juggler", 6]], "resident_b": [["maiden", 28], ["elder_b", 20]]},
	1: {"merchant_a": [["pedlar", 22], ["innkeeper", 22]]},
	2: {"craft_a": [["youth", 15]], "craft_b": [["juggler", 14]]},
	3: {"laborer": [["youth", 22]]},
	5: {"caregiver_b": [["elder_b", 25]]},
	6: {"farmer": [["farmwife", 42]]},
	12: {"merchant_a": [["innkeeper", 60]]},
	13: {"resident_a": [["youth", 30]], "resident_b": [["maiden", 50]]},
	14: {"laborer": [["youth", 20]]},
	16: {"resident_b": [["elder_a", 40], ["elder_b", 40]]},
}
static var folk_on := DisplayServer.get_name() != "headless" and not "--folk=off" in OS.get_cmdline_user_args()
static var _acts := {}
static var _hd_designs := {}
static var _hd_cell := Vector2(32, 32)
static var _hd_atlas: Texture2D
static var _hd_white := Rect2()
## The loads in the atlas: {at, cell, count}.
static var _hd_loads := {}
## The war's big figures in the sharper art (the mounted knight, the riders and their captain, the Champion): their own texture and larger cells, and only the rows of the moves
## they have (a design's "rows"), as the full table of a cell this size would be three times the memory.
static var _hd_big_cell := Vector2(78, 78)
static var _hd_big: Texture2D
static var _hd_big_white := Rect2()
## The Crusade War's foot soldiers are not all alike (docs/superpowers/specs/2026-12-31-kak-war-men-look-design.md): each kind in several looks (head, shield, cloth, height) on a sheet of its own
## (looks.png, tools/dev/men/make_looks.py). A design may name one after a "~" ("militia_spear~3"): his frames, silhouettes and cheers are that look's, all else is his kind's. Read when the
## first of them is asked for: a town has none. Off only in the test that the looks change no battle.
static var war_looks := true
static var _looks := {}
static var _looks_atlas: Texture2D
static var _looks_white := Rect2()
## Where the stains on a hurt man's cloth lie on the sheet: one every STAIN px, each followed by itself mirrored.
static var _stains := Vector2.ZERO
const STAIN := 4.0
static var _looks_read := false
## What a man of the looks does standing, beside his breath (frames 0..3): he looks round, shifts his feet, lifts his weapon, holds his shield over his head (or ducks, who has none).
enum Alive { LOOK = 4, SHIFT, LIFT, COVER }
## The walk under arrows lies in the row of a move no soldier has.
const UNDER_ARROWS := 12  # cower
## So does the walk of a soldier who is badly hurt (WarFight).
const LIMP := 24  # lean
## When he does it: a round of STAND_ROUND quarter seconds for each of eight kinds of men, everybody somewhere else in it.
const STAND_ROUND := 256
static var _stand := PackedByteArray()
## ready(), worked out once per manifest load: every person asks it every frame.
static var _ready := false
## Each design's frame table, read out of the manifest once (info()), and the manifest's load count, so a person that
## cached one can tell a reload made it stale.
static var _info := {}
static var generation := 0


static func manifest() -> Dictionary:
	if not _loaded:
		_loaded = true
		_manifest = {}
		var path := DIR + "manifest.json"
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				_manifest = parsed
		if ResourceLoader.exists(DIR + "atlas.png"):
			_atlas = load(DIR + "atlas.png")
		_ready = not _manifest.is_empty() and _atlas != null
		_war_manifest = {}
		_war_atlas = null
		if FileAccess.file_exists(WAR_DIR + "manifest.json") and ResourceLoader.exists(WAR_DIR + "atlas.png"):
			var war: Variant = JSON.parse_string(FileAccess.get_file_as_string(WAR_DIR + "manifest.json"))
			if war is Dictionary:
				_war_manifest = war
				_war_atlas = load(WAR_DIR + "atlas.png")
		_load_hd()
	return _manifest


## Turn the sharper people on or off. (Not through reload(): called on the class it is Script.reload(), which runs every static
## initializer again and so puts `hd` back to the command line's.)
static func set_hd(on: bool) -> void:
	hd = on
	_loaded = false
	_info = {}
	generation += 1


## The sharper people's manifest and atlas, while `hd` is on.
static func _load_hd() -> void:
	_hd_designs = {}
	_acts = {}
	_hd_loads = {}
	_hd_atlas = null
	_hd_big = null
	_looks = {}
	_looks_atlas = null
	_looks_read = false
	if not hd or not FileAccess.file_exists(HD_DIR + "manifest.json") or not ResourceLoader.exists(HD_DIR + "atlas.png"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(HD_DIR + "manifest.json"))
	if parsed is Dictionary:
		_hd_designs = parsed.designs
		_hd_cell = Vector2(parsed.cell[0], parsed.cell[1])
		_hd_atlas = load(HD_DIR + "atlas.png")
		_hd_white = Rect2(Vector2(parsed.white[0], parsed.white[1]) + Vector2(3, 3), Vector2.ONE)
		_hd_loads = parsed.get("loads", {})
		var big: Dictionary = parsed.get("big", {})
		_hd_big = load(HD_DIR + "big.png") if not big.is_empty() and ResourceLoader.exists(HD_DIR + "big.png") else null
		if _hd_big != null:
			_hd_designs = _hd_designs.merged(big.designs)
			_hd_big_cell = Vector2(big.cell[0], big.cell[1])
			_hd_big_white = Rect2(Vector2(big.white[0], big.white[1]) + Vector2(3, 3), Vector2.ONE)


## The design without its dye.
static func plain(design: String) -> String:
	var at := design.find("#")
	if at < 0:
		at = design.find("~")
	return design if at < 0 else design.left(at)


## The table of the looks, read once: a town at peace never asks.
static func _read_looks() -> void:
	manifest()
	if _looks_read:
		return
	_looks_read = true
	if _hd_designs.is_empty() or not FileAccess.file_exists(HD_DIR + "looks.json") or not ResourceLoader.exists(HD_DIR + "looks.png"):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(HD_DIR + "looks.json"))
	if parsed is Dictionary:
		_looks = parsed.designs
		_looks_atlas = load(HD_DIR + "looks.png")
		_looks_white = Rect2(Vector2(parsed.white[0], parsed.white[1]) + Vector2(3, 3), Vector2.ONE)
		_stains = Vector2(parsed.stains[0], parsed.stains[1])


## How many looks men of the design have (1: they are all alike).
static func looks_of(design: String) -> int:
	if not war_looks:
		return 1
	_read_looks()
	return (_looks[plain(design)].looks as Array).size() if _looks.has(plain(design)) else 1


## `design` as the man of number `look` (0..255, WarRanks.look_for; under 0: no number) wears it.
static func look_name(design: String, look: int) -> String:
	var n := looks_of(design) if look >= 0 else 1
	return design if n == 1 else "%s~%d" % [plain(design), look % n]


## The look a design names ({} when it names none).
static func _look_in(design: String) -> Dictionary:
	var at := design.find("~")
	if at < 0:
		return {}
	_read_looks()
	return _looks[design.left(at)].looks[int(design.substr(at + 1))] if _looks.has(design.left(at)) else {}


## Where each look of the design starts on the sheet, against the first (empty: they are all alike).
static func looks_at(design: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	if looks_of(design) > 1:
		var all: Array = _looks[plain(design)].looks
		for l: Dictionary in all:
			out.append(Vector2(l.block[0] - all[0].block[0], l.block[1] - all[0].block[1]))
	return out


## The frame of his idle row that the man of number `look` shows standing, `beat` quarter seconds on in his own time: mostly his breath, and now and then an Alive.
static func stand_frame(look: int, beat: int) -> int:
	if _stand.is_empty():
		_make_stand()
	return _stand[(look & 7) * STAND_ROUND + ((beat + look * 37) & (STAND_ROUND - 1))]


static func stand_table() -> PackedByteArray:
	if _stand.is_empty():
		_make_stand()
	return _stand


static func _make_stand() -> void:
	var out := PackedByteArray()
	for man in 8:
		var at := 0
		var n := 0
		while at < STAND_ROUND:
			var h := absi((man * 73856093) ^ (n * 19349663) ^ 83492791) % 1009
			for k in mini(14 + h % 23, STAND_ROUND - at):  # (three and a half to nine seconds of nothing but breath)
				out.append(at & 3)
				at += 1
			var does: int = [Alive.LOOK, Alive.SHIFT, Alive.LOOK, Alive.LIFT, Alive.SHIFT][h / 23 % 5]
			for k in mini({Alive.LOOK: 5 + h % 4, Alive.SHIFT: 3 + h % 3, Alive.LIFT: 3}[does], STAND_ROUND - at):
				out.append(does)
				at += 1
			n += 1
	_stand = out


## `design` in the clothes of its `n`-th wearer: people who come one after another are given colours far apart. A design without clothes of its own to
## dye stays as it is.
static func dyed(design: String, n: int) -> String:
	if not dyes or not in_hd(design) or not _hd_designs[design].has("cloth"):
		return design
	var dye: String = DYES.keys()[n * 3 % DYES.size()]
	return design if dye == "own" else design + "#" + dye


## The look of the `n`-th person of `role` who would wear `design`: it, or one of the faces of FOLK.
static func folk(design: String, role: int, n: int) -> String:
	if not folk_on or not FOLK.has(role):
		return design
	var at := int(ArtKit.hash01(n, 41) * 100.0)
	for other: Array in FOLK[role].get(design, []):
		at -= int(other[1])
		if at < 0:
			return other[0] if in_hd(other[0]) else design
	return design


## An act of `design` (a move outside ANIMS: tools/dev/make_folk_acts.json), [] when it has none of that name: [where its pictures start, its cell, its
## foot, pictures in a row, how many from the front, how many from behind, pictures a second, the one it goes back to after its last (-1: it holds that),
## where its clothes start (Vector2.INF: none), its dye].
static func act_of(design: String, act: StringName) -> Array:
	var key := [design, act]
	if _acts.has(key):
		return _acts[key]
	var made := []
	var a: Dictionary = _hd_designs[plain(design)].get("acts", {}).get(String(act), {}) if in_hd(design) else {}
	if not a.is_empty():
		var dye := design.get_slice("#", 1) if "#" in design else ""
		var worn: bool = a.has("cloth") and DYES.has(dye)
		made = [Vector2(a.at[0], a.at[1]), Vector2(a.cell[0], a.cell[1]), Vector2(a.foot[0], a.foot[1]), int(a.cols), int(a.frames[0]), int(a.frames[1]),
			float(a.fps), int(a.from), Vector2(a.cloth[0], a.cloth[1]) if worn else Vector2.INF, DYES[dye] if worn else Color.WHITE]
	_acts[key] = made
	return made


## Whether `design` is drawn in `act`, seen from the side `facing` shows.
static func has_act(design: String, act: StringName, facing := Facing.SE) -> bool:
	var a := act_of(design, act)
	return not a.is_empty() and int(a[5 if facing >= Facing.NE else 4]) > 0


## Which picture of `act` shows `t` seconds into it.
static func act_frame(a: Array, facing: int, t: float) -> int:
	var n: int = maxi(a[5 if facing >= Facing.NE else 4], 1)
	var i := int(t * float(a[6]))
	if i < n:
		return i
	var back := int(a[7])
	return n - 1 if back < 0 or back >= n else back + (i - n) % (n - back)


## Draws picture `frame` of the act `a` (act_of()) with the feet at `at`, `k` canvas px to a pixel: mirrored where it looks west, its clothes over it.
static func draw_act(on: CanvasItem, design_info: Array, a: Array, frame: int, facing: int, at: Vector2, k: float, tint := Color.WHITE) -> void:
	var cell: Vector2 = a[1]
	var foot_at: Vector2 = a[2]
	var i: int = frame + (int(a[4]) if facing >= Facing.NE else 0)
	var cut := Vector2(float(i % int(a[3])) * cell.x, float(i / int(a[3])) * cell.y)
	var west := facing & 1 == 1
	var dst := Rect2(at + Vector2(-(cell.x - foot_at.x) if west else -foot_at.x, -foot_at.y) * k, cell * k)
	if west:
		dst.size.x = -dst.size.x  # (drawn mirrored in the same place)
	on.draw_texture_rect_region(design_info[6], dst, Rect2((a[0] as Vector2) + cut, cell), tint, false, false)
	if a[8] != Vector2.INF:
		on.draw_texture_rect_region(design_info[6], dst, Rect2((a[8] as Vector2) + cut, cell), (a[9] as Color) * tint, false, false)


## Whether the design is drawn from the sharper people's atlas now.
static func in_hd(design: String) -> bool:
	manifest()
	return _hd_designs.has(plain(design))


## Whether the design is one of the sharper art's big figures (its own texture, larger cells).
static func is_big(design: String) -> bool:
	return in_hd(design) and _hd_designs[plain(design)].has("rows")


## How many pixels taller than the people atlas's figure the design stands: what is drawn over a head (marks, a crown) is raised by it.
static func extra_height(design: String) -> int:
	return maxi(roundi((FIGURE_H + float(_hd_designs[plain(design)].get("taller", 0))) * scale_of(design) - FIGURE_H), 0) if in_hd(design) else 0


## The people atlas's own figure, feet to crown: what "taller" is measured from.
const FIGURE_H := 17.0


## How large `design` is drawn against its own pixels: the war's foot soldiers a little smaller than the town (0.65), as they stand in ranks (user, 2026-12-25).
static func scale_of(design: String) -> float:
	return hd_scale * float(_hd_designs[plain(design)].get("size", 1.0)) if in_hd(design) else 1.0


## Where a frame of the design `info` is of (info()) is drawn with its feet on `at`.
static func dst(design_info: Array, at: Vector2) -> Rect2:
	var k: float = design_info[7]
	return Rect2(at - (design_info[2] as Vector2) * k, (design_info[3] as Vector2) * k)


## How far above its feet the top of the design's cell is drawn: what a shimmer or a grey reads as its height.
static func head_y(design: String) -> float:
	return foot(design).y * scale_of(design)


## Every man of a kind in his own look, or all in one (tests and photographs: what is drawn already keeps what it has).
static func set_war_looks(on: bool) -> void:
	war_looks = on
	generation += 1


static func set_hd_scale(s: float) -> void:
	hd_scale = s
	_info = {}
	generation += 1


static func _scale_arg() -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sprite-scale="):
			return clampf(float(a.trim_prefix("--sprite-scale=")), 0.5, 1.0)
	return HD_SCALE


static func reload() -> void:
	_loaded = false
	_info = {}
	generation += 1


## The atlas and its manifest are there (else people keep their procedural bodies).
static func ready() -> bool:
	if not _loaded:
		manifest()
	return _ready


static func atlas() -> Texture2D:
	manifest()
	return _atlas


static func has(wanted_design: String) -> bool:
	var design := plain(wanted_design)
	return manifest().get("designs", {}).has(design) or _in_war(design) or _hd_designs.has(design)


## Whether the design is one of the war atlas's (48 px cells).
static func _in_war(dyed_design: String) -> bool:
	var design := plain(dyed_design)
	return _war_atlas != null and _war_manifest.get("designs", {}).has(design)


## The design's manifest entry, from whichever atlas holds it.
static func _entry(dyed_design: String) -> Dictionary:
	var design := plain(dyed_design)
	var d: Dictionary = manifest().get("designs", {})
	if _hd_designs.has(design):
		return _hd_designs[plain(design)]
	return d[design] if d.has(design) else _war_manifest.designs[design]


## The people atlas's cell (24 x 24).
static func cell() -> Vector2:
	var c: Array = manifest().get("cell", [24, 24])
	return Vector2(c[0], c[1])


## The cell the design is drawn on: the people atlas's, or the war atlas's 48 px.
static func cell_of(design: String) -> Vector2:
	if in_hd(design):
		return _hd_big_cell if is_big(design) else _hd_cell
	if _in_war(design) and not manifest().get("designs", {}).has(plain(design)):
		var c: Array = _war_manifest.get("cell", [48, 48])
		return Vector2(c[0], c[1])
	return cell()


## The texture the design's frames and silhouettes are in.
static func atlas_for(design: String) -> Texture2D:
	if in_hd(design):
		return _hd_big if is_big(design) else _hd_atlas
	return _war_atlas if _in_war(design) and not _manifest.get("designs", {}).has(plain(design)) else _atlas


## The war atlas's texture (null when it is not there) and its Battering Ram sheet ({} when there is none).
static func war_atlas() -> Texture2D:
	manifest()
	return _war_atlas


static func ram_sheet() -> Dictionary:
	manifest()
	return _war_manifest.get("ram", {}) if _war_atlas != null else {}


## The Crusade War 2 siege tower's and catapult's object sheets ({} when there are none): {origin, sil, cell, foot, rows {clip: {frames, se, sw}}}.
static func tower_sheet() -> Dictionary:
	manifest()
	return _war_manifest.get("tower", {}) if _war_atlas != null else {}


static func catapult_sheet() -> Dictionary:
	manifest()
	return _war_manifest.get("catapult", {}) if _war_atlas != null else {}


## The design a person should wear: its role's (its look, 0..1, picks between two), or its corps'.
static func wanted(soldier: bool, role: int, corps: int, look: float) -> String:
	if soldier:
		return SOLDIER[clampi(corps, 0, SOLDIER.size() - 1)]
	var looks: Array = CITIZEN[clampi(role, 0, CITIZEN.size() - 1)]
	return looks[mini(int(look * looks.size()), looks.size() - 1)]


## The design a person wears: the one it should, else the design standing in for it (STAND_INS), else its role's
## first look, else the stand-in.
static func design_for(soldier: bool, role: int, corps: int, look: float) -> String:
	var d := wanted(soldier, role, corps, look)
	if has(d):
		return d
	if STAND_INS.has(d) and has(STAND_INS[d]):
		return STAND_INS[d]
	if not soldier:
		var first: String = CITIZEN[clampi(role, 0, CITIZEN.size() - 1)][0]
		if has(first):
			return first
	return FALLBACK_SOLDIER if soldier else FALLBACK_CITIZEN


## The design a person wears when a director names one (Person.design_wanted): that design if the atlas has it, else the one
## standing in for it (STAND_INS), else the soldier's or citizen's fallback.
static func design_named(wanted_name: String, soldier: bool) -> String:
	if has(wanted_name):
		return wanted_name
	if STAND_INS.has(wanted_name) and has(STAND_INS[wanted_name]):
		return STAND_INS[wanted_name]
	return FALLBACK_SOLDIER if soldier else FALLBACK_CITIZEN


static func frame_count(design: String, anim: StringName, facing: int) -> int:
	var d: Dictionary = _entry(design)
	var frames: Dictionary = d.frames
	if not frames.has(String(anim)):
		# A design the atlas has no row of this move for (push, haul and load before their art is imported): the work row's count, which a person draws instead.
		return int(frames[String(&"work")][DIR_NAMES[facing]])
	return int(frames[String(anim)][DIR_NAMES[facing]])


## Whether the design has art of its own for the move (ANIMS index): its manifest row exists and is not its idle standing in. Person draws `work` where it has not.
## `facing`: also of that view of it (a move of the annex may be drawn from the front only).
static func has_anim(design: String, anim: int, facing := Facing.SE) -> bool:
	if anim < 0 or anim >= ANIMS.size() or not has(design):
		return false
	var d: Dictionary = _entry(design)
	if facing >= Facing.NE and int((d.get("annex", {}) as Dictionary).get(String(ANIMS[anim]), [0, 4])[1]) < 4:
		return false
	return d.frames.has(String(ANIMS[anim])) and (int(d.get("own", 0)) >> anim) & 1 == 1


## A design's frame table for drawing every frame of every person: [where its frames start, where its silhouettes
## start, its foot, the cell, its frame counts by ANIMS index * 4 + facing, its own-art bitmask (bit = ANIMS index: the row
## is the design's own art, generated or mirrored, not its idle standing in), the texture it is all in (the people atlas, or
## the war atlas for a 48 px design), how large it is drawn (scale_of()), what its flat shapes are painted from (paint_of()), the atlas row of each ANIMS index * 4 + facing
## (rows_of()), where its clothes start (Vector2.INF: nothing to dye), the row of its clothes for each ANIMS index, its dye, where its feet are
## (by the same rows), how wide its shadow is (under()), the frames on the sheet by the same rows: as many as the counts, but
## that a soldier's idle row holds his Alive frames behind his breath, for those who know of them, and how far the head sinks in
## each frame of the walk, from the front and from behind, and only for a soldier with a look of his own: his blood (draw_blood())]. The same numbers as frame_rect(),
## silhouette_rect(), foot() and frame_count(), which look them up in the manifest's dictionaries call by call (and
## allocate their defaults): a person on screen needs them a few times a second, a crowd ~0.4 ms a frame.
static func info(design: String) -> Array:
	var got: Variant = _info.get(design)
	if got != null:
		return got
	var d: Dictionary = _entry(design)
	var counts := PackedInt32Array()
	for anim in ANIMS:
		for f in DIR_NAMES.size():
			counts.append(frame_count(design, anim, f))
	var made := [Vector2(d.block[0], d.block[1]), Vector2(d.sil[0], d.sil[1]), foot(design), cell_of(design), counts,
		int(d.get("own", 0)), atlas_for(design), scale_of(design), paint_of(design), rows_of(design),
		Vector2.INF, PackedInt32Array(), Color.WHITE, PackedFloat32Array(), 0.0, counts, d.get("bob", [])]
	for x: float in d.get("feet", []):
		made[13].append(x * (made[7] as float))
	made[14] = float(d.get("under", 0.0)) * (made[7] as float)
	var look := _look_in(design)
	if not look.is_empty():
		_wear_look(made, look, _looks[plain(design)].rows)
	var dye := design.get_slice("#", 1) if "#" in design else ""
	if d.has("cloth") and DYES.has(dye):
		made[10] = Vector2(d.cloth.at[0], d.cloth.at[1])
		made[11] = PackedInt32Array(d.cloth.rows)
		made[12] = DYES[dye]
	_info[design] = made
	return made


## Load `i` (LOADS) in the atlas; Rect2() when the people drawn now have none.
static func load_rect(i: int) -> Rect2:
	if _hd_loads.is_empty() or not hd or i < 0 or i >= int(_hd_loads.count):
		return Rect2()
	var cell := float(_hd_loads.cell)
	return Rect2(Vector2(_hd_loads.at[0] + i * cell, _hd_loads.at[1]), Vector2(cell, cell))


## The sheet the loads are in (the sharper people's).
static func hd_atlas() -> Texture2D:
	manifest()
	return _hd_atlas


## So far behind the lowest pixels of a foot its shadow begins: they are its front, and a shadow that begins before them leaves it in the air.
const SHOE := 1.5


## The shadow a figure throws on the ground, in its own shape: frame `frame` of row `row` of `design_info`, laid down from its feet at `at` toward where
## the sun throws it (`fall`: how far a pixel of height lands, TownHour.sun_fall()). Only what is above the feet. `back`: the item's transform afterwards.
static func draw_shadow(ci: CanvasItem, design_info: Array, row: int, frame: int, at: Vector2, fall: Vector2, colour: Color, back := Vector2.ZERO, k := 1.0) -> void:
	var cell: Vector2 = design_info[3]
	var foot: Vector2 = design_info[2]
	var sk: float = (design_info[7] as float) * k
	var n: int = maxi(1, design_info[4][row])
	var size := Vector2(cell.x, foot.y)
	ci.draw_set_transform_matrix(Transform2D(Vector2.RIGHT, -fall, back + at - Vector2(0.0, SHOE)))
	ci.draw_texture_rect_region(design_info[6], Rect2(-foot * sk, size * sk), Rect2((design_info[1] as Vector2) + Vector2((frame % n) * cell.x, design_info[9][row] * cell.y), size), colour, false, false)
	ci.draw_set_transform(back)


## The same for a picture that has no silhouette beside it (the animals'): `src` of `tex`, its feet at `foot` in it, drawn at scale `k`, mirrored if
## `facing` is -1. The shadow's colour is so dark that the beast's own colours do not show in it.
static func draw_cast(ci: CanvasItem, tex: Texture2D, src: Rect2, foot: Vector2, k: float, facing: int, at := Vector2.ZERO, back := Vector2.ZERO) -> void:
	ci.draw_set_transform_matrix(Transform2D(Vector2(facing, 0.0), -TownHour.sun_fall(), back + at - Vector2(0.0, SHOE)))
	ci.draw_texture_rect_region(tex, Rect2(-foot * k, Vector2(src.size.x, foot.y) * k), Rect2(src.position, Vector2(src.size.x, foot.y)), TownLook.shadow_colour(TownLook.active), false, false)
	ci.draw_set_transform(back)


## Whether shadows have the shape of who throws them now (Person.shaped, in the looks that have a sun).
static func casts() -> bool:
	return Person.shaped and not Structure.cast_shadows


## The table `made` of a kind becomes that of one of its looks: his frames on their own sheet, a row a move he has; every other move is his idle.
static func _wear_look(made: Array, look: Dictionary, moves: Array) -> void:
	made[0] = Vector2(look.block[0], look.block[1])
	made[1] = Vector2(look.sil[0], look.sil[1])
	made[6] = _looks_atlas
	made[8] = [_looks_atlas, _looks_white]
	var rows := PackedInt32Array()
	var counts: PackedInt32Array = (made[4] as PackedInt32Array).duplicate()
	var feet: PackedFloat32Array = (made[13] as PackedFloat32Array).duplicate()
	for a in ANIMS.size():
		var move := String(ANIMS[a])
		var row := moves.find("walk" if move == "run" else move)
		if a == UNDER_ARROWS:
			row = maxi(moves.find("under"), moves.find("walk"))
		elif a == LIMP:
			row = moves.find("limp")
		for f in DIR_NAMES.size():
			rows.append(maxi(row, 0) * 4 + f)
			if a == UNDER_ARROWS or a == LIMP:  # (it is his walk but for his arms, or for his knee)
				counts[a * 4 + f] = counts[4 + f]
				if feet.size() > a * 4 + f:
					feet[a * 4 + f] = feet[4 + f]
	made[4] = counts
	made[9] = rows
	made[13] = feet
	var held := counts.duplicate()
	for f in DIR_NAMES.size():
		held[f] = Alive.COVER + 1
	made[15] = held
	made.append([int(look.stain), (look.spots as String).to_ascii_buffer()])


## The blood on the cloth of a hurt soldier (WarFight): one small spot over the frame of `row` and `frame` that `draw` has just put at `dst` (his whole cell). From his own sheet: still one run of draws.
static func draw_blood(on: CanvasItem, design_info: Array, row: int, frame: int, dst: Rect2, tint := Color.WHITE) -> void:
	if design_info.size() < 18:
		return
	var spots: PackedByteArray = design_info[17][1]
	var at := (int(design_info[9][row]) * 8 + frame) * 2
	if at + 1 >= spots.size() or spots[at] == 126:
		return
	var k := dst.size.x / (design_info[3] as Vector2).x
	var src := Rect2(_stains + Vector2(STAIN * float(int(design_info[17][0]) * 2 + (row & 1)), 0.0), Vector2(3.0, 3.0))
	on.draw_texture_rect_region(design_info[6], Rect2(dst.position + Vector2(spots[at] - 48, spots[at + 1] - 48) * k, src.size * k), src, tint, false, false)


## The shadow under the design `design_info` is of, in the move and facing of `row` (ANIMS index * 4 + facing): `r`, the one shadow every figure had
## (DummyEnemy), laid under his own feet, as wide as he is, and a little further back, for his shoes' lowest pixels are their front. One that lies
## beside or before the feet makes him float. Art that does not say where its feet are keeps `r`.
static func under(design_info: Array, row: int, r: Rect2) -> Rect2:
	var feet: PackedFloat32Array = design_info[13]
	if feet.is_empty():
		return r
	var wide: float = design_info[14]
	var high := r.size.y + (1.0 if wide > 12.0 else 0.0)  # (a horse's)
	return Rect2(r.position.x + r.size.x * 0.5 - 0.5 + feet[row] - wide * 0.5, r.end.y - 0.5 - high, wide, high)


## The design's cheer clip ({} when it has none): {at, cell, foot, frames} in its own atlas, a row a facing and a column a frame (tools/dev/war_cheer_art.py; the Crusade War's ending draws it).
static func cheer_of(design: String) -> Dictionary:
	var look := _look_in(design)
	if look.has("cheer"):
		return look.cheer
	return _hd_designs[plain(design)].get("cheer", {}) if in_hd(design) else {}


## The hat a man of that look can throw, its rect in his standing frame for the facing (no area: his look has none to throw); `ever` is what his kind's has when it names no look.
static func hat_of(design: String, facing: int, ever: Array) -> Rect2:
	if "~" in design:
		var hat: Array = _look_in(design).get("hat", [])
		return Rect2(hat[facing][0], hat[facing][1], hat[facing][2], hat[facing][3]) if not hat.is_empty() else Rect2()
	return ever[facing]


## The dyed clothes over a body just drawn on `dst` from the design's table `design_info`: the same frame (`row` = ANIMS index * 4 + facing), as high as
## the body was cut (`high` pixels of the cell; 0: all of it), in the light and the fade the body had (`tint`). The atlas holds them facing right only.
## Drawn, like every picture from the people's and the war's sheets, with clip_uv off: Godot holds a rect's edges to half precision there, in a sheet 13 000
## pixels high 3 rows off, and drew the lowest row of some figures' boots four times over (found 2026-12-26). Nearest sampling needs no clipping.
static func draw_cloth(on: CanvasItem, design_info: Array, row: int, frame: int, dst: Rect2, tint := Color.WHITE, high := 0.0) -> void:
	var from: Vector2 = design_info[10]
	if from == Vector2.INF:
		return
	var c: Vector2 = design_info[3]
	var src := Rect2(from + Vector2(frame * c.x, (design_info[11][row >> 2] * 2 + (row >> 1 & 1)) * c.y), Vector2(c.x, high if high > 0.0 else c.y))
	if row & 1 == 1:
		dst.size.x = -dst.size.x  # (drawn mirrored in the same place)
	on.draw_texture_rect_region(design_info[6], dst, src, (design_info[12] as Color) * tint, false, false)


## A person seen through a gap in what stands before them (a seller between the stall's canopy and its wares: Trades.window()): the frame `src` at `dst`,
## the clothes over it, column by column. `gap`: {x, rows}, from `from` on the canvas item.
static func draw_through(on: CanvasItem, design_info: Array, row: int, frame: int, src: Rect2, dst: Rect2, tint: Color, gap: Dictionary, from: Vector2) -> void:
	var c: Vector2 = design_info[3]
	var cloth: Vector2 = design_info[10]
	var worn := cloth + Vector2(frame * c.x, (design_info[11][row >> 2] * 2 + (row >> 1 & 1)) * c.y) if cloth != Vector2.INF else cloth
	var k := src.size / dst.size
	var rows: PackedVector2Array = gap.rows
	var left := from.x + float(gap.x)
	for i in range(maxi(ceili(dst.position.x - left), 0), mini(floori(dst.end.x - left), rows.size())):
		var top := maxf(from.y + rows[i].x, dst.position.y)
		var low := minf(from.y + rows[i].y, dst.end.y)
		if low - top < 1.0:
			continue
		var part := Rect2(left + i, top, 1.0, low - top)
		var at := Rect2((part.position - dst.position) * k, part.size * k)
		on.draw_texture_rect_region(design_info[6], part, Rect2(src.position + at.position, at.size), tint, false, false)
		if cloth == Vector2.INF:
			continue
		if row & 1 == 1:  # (one picture of the clothes for both sides: read from its other end)
			at.position.x = c.x - at.position.x - at.size.x
			part.size.x = -part.size.x  # (drawn mirrored in the same place)
		on.draw_texture_rect_region(design_info[6], part, Rect2(worn + at.position, at.size), (design_info[12] as Color) * tint, false, false)


## Which row of the design's block holds each move and facing (by ANIMS index * 4 + facing): the same number, but a big figure's block holds only the moves it has, and a move
## it has not shows its idle.
static func rows_of(design: String) -> PackedInt32Array:
	var rows := PackedInt32Array()
	var held := PackedStringArray(_hd_designs[plain(design)].rows) if is_big(design) else PackedStringArray(ANIMS)
	# A townsman's own trade lies in the row of a move only soldiers have ("moved": move -> row), so that the atlas is no larger for it.
	var moved: Dictionary = _entry(design).get("moved", {})
	# And a few designs have moves under the atlas ("annex": move -> [its row, counted on from the block's, how many facings it is drawn in]): one drawn
	# only from the front shows that whichever way he is turned.
	var annex: Dictionary = _entry(design).get("annex", {})
	for anim in ANIMS:
		for f in DIR_NAMES.size():
			if annex.has(String(anim)):
				rows.append(int(annex[String(anim)][0]) + f % int(annex[String(anim)][1]))
				continue
			rows.append(int(moved.get(String(anim), maxi(held.find(String(anim)), 0))) * 4 + f)
	return rows


## A reaper's own moves with his scythe ({} when the design has none): {at, cloth (the same frames' clothes, in greys), cell, foot, frames (how many a
## row)}, its rows Reap (tools/dev/make_people_hd.py's REAP). Only the far fields draw them (FarFolk).
enum Reap { MOW, CARRY_SE, CARRY_NE }
static func reap_of(design: String) -> Dictionary:
	return _hd_designs[plain(design)].get("reap", {}) if in_hd(design) else {}


static func _cell_offset(design: String, anim: StringName, facing: int, frame: int, n: int) -> Vector2:
	var c := cell_of(design)
	return Vector2((frame % n) * c.x, info(design)[9][ANIMS.find(anim) * 4 + facing] * c.y)


## The frame's rect in the atlas (frames wrap).
static func frame_rect(design: String, anim: StringName, facing: int, frame: int) -> Rect2:
	var d: Dictionary = _entry(design)
	var b := Vector2(d.block[0], d.block[1])
	return Rect2(b + _cell_offset(design, anim, facing, frame, frame_count(design, anim, facing)), cell_of(design))


## The same frame's white silhouette.
static func silhouette_rect(design: String, anim: StringName, facing: int, frame: int) -> Rect2:
	var d: Dictionary = _entry(design)
	var b := Vector2(d.sil[0], d.sil[1])
	return Rect2(b + _cell_offset(design, anim, facing, frame, frame_count(design, anim, facing)), cell_of(design))


## A pixel of the atlas's white square: flat shapes (a person's shadow) drawn from it, tinted, share the crowd's
## texture, so they do not break its draw batch the way an untextured rect does.
static func white_rect() -> Rect2:
	var w: Array = manifest().get("white", [0, 0])
	return Rect2(Vector2(w[0], w[1]) + Vector2(3, 3), Vector2.ONE)


## What a design's flat shapes (his shadow, his rank) are painted from, [texture, white pixel]: the atlas his body is in, so a crowd stays one draw
## batch. The war atlas has no white square: its designs use the people atlas's.
static func paint_of(design: String) -> Array:
	if is_big(design):
		return [_hd_big, _hd_big_white]
	return [_hd_atlas, _hd_white] if in_hd(design) else [atlas(), white_rect()]


## Where the feet are in a cell: drawn at -foot, the feet stand on the person's ground point.
static func foot(design: String) -> Vector2:
	var f: Array = _entry(design).foot
	return Vector2(f[0], f[1])
