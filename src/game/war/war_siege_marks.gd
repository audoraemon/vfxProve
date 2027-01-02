class_name WarSiegeMarks
extends Node2D
## What the siege does to the town's wall and gate, for the eye alone (docs/superpowers/specs/2027-01-02-kak-war-siege-life-look-design.md): a catapult's stone on the walk
## knocks a merlon off, a second one near it takes the parapet down to the walk; the siege tower's bridge crushes the battlements where it falls; a stone among the men
## lies there broken in its hollow; the ram's blows shake dust out of the gate's arch and jolt the barricade piled up inside it, and the gate that breaks throws it aside.
## Told by the director and by the signals of the catapult and the tower. Nothing reads it: who stands where, and what a stone does to him, is not decided here. Nothing heals.
## The broken wall is drawn out of tools/dev/landmarks/war_wall_hurt.py's patches: a run of wall gets a picture of its own at its first hit, and every notch's patch is laid into it.

const SHEET := "res://assets/pixellab/warfield/siege.png"
const MAP := "res://assets/pixellab/warfield/siege.json"
## The sheet's left half has the colours, its right half the masks.
const HALF := 512
## Two hits nearer to each other than this (ground units along the wall) are one notch, and the later one makes it worse.
const SAME := 0.8
const WORST := 2
## The middles of the merlons lie this far apart along the wall, one of them at FIRST_MERLON; the wall's pictures repeat every run.
const MERLON := 0.5
const FIRST_MERLON := 0.25
## A place on the walk (WarWallWalk) is drawn on the wall this much farther north than its ground point says: its men are drawn WarWallWalk.WALK_H px up, the walk lies WALK px up.
const WALK_SHIFT := (WarWallWalk.WALK_H - WarCurtain.WALK) / 32.0
## North of this the houses' roofs stand before the street: what falls there stays by the wall.
const HOUSES := -1.5
## The militia's tent inside the wall (WarTown).
const TENT := Rect2(37.5, 2.6, 2.8, 2.7)
## The tower's bridge, as it is drawn, lies so far south of the dock's own y on the wall.
const BRIDGE := 0.45
## A run's own picture reaches so far below the atlas's: the heaps at the wall's foot.
const BELOW := 44
const STONES := 24
## The barricade inside the gate: its line, and how long a blow jolts it.
const BARS := [Vector2(37.05, -1.15), Vector2(37.05, 1.15)]
const JOLT := 0.28
const DUST := Color(0.74, 0.70, 0.66)
const WOOD := Color(0.47, 0.33, 0.20)

static var on := not "--siege=old" in OS.get_cmdline_user_args()

## The broken places: [the merlon's middle (y), 1 or WORST, which of the two ways it is drawn].
var notches: Array[Dictionary] = []
## Where the stones that fell among the men lie (ground), and which picture each has.
var stones: Array[Dictionary] = []
var gate_left := WarFieldArt.GATE_BLOWS
## Told when a stone strikes the wall or the ground, or the gate breaks: (what, ground point). The people of the town look up.
signal struck(what: StringName, at: Vector2)

var _art: WarFieldArt
var _dust: WarDust
var _map := {}
var _new: Image
var _mask: Image
var _shards: Texture2D
## A struck run's anchor (screen) -> its own picture, [image, texture].
var _own := {}
var _fall: Fall
var _lying: Lying
var _bars: WarWorkRow
var _jolt := 0.0
var _hits := 0


## Blocks, splinters and dust on their way down: each goes its way by its age alone. Over the men on the walk, for the second that it lasts.
class Fall extends Node2D:
	enum Kind { BLOCK, SPLINTER, PUFF }
	const LIES := 7.0
	var things: Array[Dictionary] = []
	var clock := 0.0

	func throw_(kind: Kind, from: Vector2, to: Vector2, up: float, seconds: float, size: float, tint: Color, wait := 0.0) -> void:
		things.append({"kind": kind, "from": from, "to": to, "up": up, "s": seconds, "size": size, "tint": tint, "at": clock + wait, "n": things.size()})
		set_process(true)

	func _process(delta: float) -> void:
		step(delta)

	func step(delta: float) -> void:
		clock += delta
		for i in range(things.size() - 1, -1, -1):
			var t := things[i]
			if clock - float(t.at) > float(t.s) + (0.0 if t.kind == Kind.PUFF else LIES):
				things.remove_at(i)
		queue_redraw()
		if things.is_empty():
			set_process(false)

	func _draw() -> void:
		for t in things:
			var age := clock - float(t.at)
			if age < 0.0:
				continue
			var k := minf(age / float(t.s), 1.0)
			var at: Vector2 = (t.from as Vector2).lerp(t.to, k)
			if t.kind == Kind.PUFF:
				if not PuffArt.on():
					continue
				PuffArt.draw_puff(self, at.round(), float(t.size) * (1.0 + 0.9 * sqrt(k)), fposmod(float(t.n) * 0.37, 1.0), k, Color(t.tint, float(t.up) * minf(k * 8.0, 1.0) * pow(1.0 - k, 0.8)))
				continue
			at.y -= 4.0 * float(t.up) * k * (1.0 - k)
			at = at.round()
			var fade := clampf((float(t.s) + LIES - age) / 1.5, 0.0, 1.0)
			var s := float(t.size)
			if t.kind == Kind.SPLINTER:
				var turn := int(float(t.n) + (age if k < 1.0 else float(t.s)) * 11.0) % 4
				var way: Vector2 = [Vector2(1.0, -0.5), Vector2(1.0, 0.0), Vector2(1.0, 0.5), Vector2(0.5, 1.0)][turn]
				for i in int(s):
					var q := (at + way * float(i)).round()
					draw_rect(Rect2(q + Vector2(0.0, 1.0), Vector2.ONE), Color((t.tint as Color).darkened(0.45), fade))
					draw_rect(Rect2(q, Vector2.ONE), Color(t.tint, fade))
				continue
			var tex := WarFolk.art()
			if tex == null:
				continue
			var r: Array = WarFolk._map["chunk_%d" % clampi(int(s) - 3 + 3 * (int(t.n) % 2), 0, 5)]
			draw_texture_rect_region(tex, Rect2(at - Vector2(r[2] / 2, r[3]), Vector2(r[2], r[3])), Rect2(r[0], r[1], r[2], r[3]), Color(1.0, 1.0, 1.0, fade))


## The catapult's stones where they fell among the men, flat under everyone.
class Lying extends Node2D:
	var marks: WarSiegeMarks

	func _draw() -> void:
		if marks._shards == null:
			return
		for s in marks.stones:
			var e: Dictionary = marks._map["stone_" + String(s.way)]
			var r: Array = e.rect
			draw_texture_rect_region(marks._shards, Rect2(Iso.ground_to_screen(s.at).round() - Vector2(e.foot[0], e.foot[1]), Vector2(r[2], r[3])), Rect2(r[0], r[1], r[2], r[3]))


func setup(art: WarFieldArt, dust: WarDust) -> WarSiegeMarks:
	name = "WarSiegeMarks"
	y_sort_enabled = true
	_art = art
	_dust = dust
	_fall = Fall.new()
	_fall.name = "Fall"
	_fall.z_index = 1
	add_child(_fall)
	_fall.set_process(false)
	_lying = Lying.new()
	_lying.name = "Lying"
	_lying.marks = self
	_lying.z_index = WarFieldArt.FLAT_Z + 3
	add_child(_lying)
	_load()
	if not WarEngineArt.works().is_empty():
		_bars = WarWorkRow.new().setup(BARS[0], BARS[1], 3, 2).put_all(&"bar")
		add_child(_bars)
	return self


func _ready() -> void:
	set_process(false)


func _load() -> void:
	if FileAccess.file_exists(MAP):
		_map = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	if DisplayServer.get_name() == "headless" or _map.is_empty() or not ResourceLoader.exists(SHEET):
		return
	_cut((load(SHEET) as Texture2D).get_image())


## The sheet's colours and masks.
func _cut(all: Image) -> void:
	if all.is_compressed():
		all.decompress()
	all.convert(Image.FORMAT_RGBA8)
	_new = all.get_region(Rect2i(0, 0, HALF, all.get_height()))
	_mask = all.get_region(Rect2i(HALF, 0, HALF, all.get_height()))
	var first: Array = _map["stone_a"].rect
	_shards = ImageTexture.create_from_image(_new.get_region(Rect2i(0, 0, HALF, int(first[1]) + 40)))


# --- what the director tells ---------------------------------------------------------------------------------------------------------------------------------------------

func watch_catapult(c: WarCatapult) -> void:
	c.stone_landed.connect(stone_fell)


func watch_tower(t: WarTower) -> void:
	t.ramp_down.connect(func() -> void: bridge_fell(WarTower.TOWER_DOCK))


## A stone came down at `to`: on the walk it breaks the wall, elsewhere it lies there.
func stone_fell(to: Vector2) -> void:
	_hits += 1
	if WarWallWalk.on_walk(to):
		_break_wall(to.y - WALK_SHIFT, 1)
		struck.emit(&"wall", to)
		return
	if WarField.MAP.has_point(to) and not WarLand.wet(to):
		stones.append({"at": to, "way": "abc"[_hits % 3]})
		if stones.size() > STONES:
			stones.remove_at(0)
		_lying.queue_redraw()
		if is_instance_valid(_art) and is_instance_valid(_art.scars):
			_art.scars.hollow(to)
		if is_instance_valid(_dust):
			_dust.clods(to, 10)
			for i in 5:
				_dust.add(to + Vector2.from_angle(TAU * float(i) / 5.0) * 0.35, true)
	struck.emit(&"ground", to)


## The tower's bridge fell on the wall by its dock.
func bridge_fell(dock: Vector2) -> void:
	_hits += 1
	_break_wall(dock.y + BRIDGE, WORST)
	struck.emit(&"wall", dock)


## The gate took a blow and has `left` to break.
func gate_blow(left: int) -> void:
	var broke := left <= 0 and gate_left > 0
	gate_left = left
	_jolt = JOLT
	set_process(true)
	if _bars != null and left > 0:
		_bars.put_all(&"bar" if left > WarFieldArt.GATE_BLOWS / 2 else &"bar_hurt")
	elif _bars != null and broke:
		for i in 3:
			_bars.put(i, &"bar_down" if i != 1 else &"")
	_shake_gate(broke)
	if broke:
		struck.emit(&"gate", Vector2(WarCurtain.FACE, 0.0))


# --- the wall ------------------------------------------------------------------------------------------------------------------------------------------------------------

## The middle of the merlon nearest to `y` on the wall.
static func merlon(y: float) -> float:
	return FIRST_MERLON + MERLON * roundf((y - FIRST_MERLON) / MERLON)


## Which of a run's six merlons the one at `y` is (war_wall_hurt.py counts them from 1.25 north of the run's south end).
static func merlon_no(y: float) -> int:
	return posmod(roundi((WarCurtain.LONG * 0.5 - 1.25 - y) / MERLON), 6)


func _break_wall(y: float, level: int) -> void:
	y = merlon(y)
	var hit: Dictionary = {}
	for n in notches:
		if absf(float(n.y) - y) <= SAME and (hit.is_empty() or absf(float(n.y) - y) < absf(float(hit.y) - y)):
			hit = n
	if hit.is_empty():
		hit = {"y": y, "level": level, "way": "ab"[_hits % 2]}
		notches.append(hit)
	else:
		hit.level = WORST
	_blocks(hit.y, hit.level)
	if _new != null:
		var mid := Iso.ground_to_screen(Vector2(WarCurtain.FACE, hit.y))
		for p: Array in WarCurtain.beside_gate() + WarCurtain.pieces():
			if String(p[0]) in WarCurtain.RUNS and absf((p[1] as Vector2).x + 48.0 - mid.x) < 48.0 + 150.0:
				_paint(p[0], p[1])


## The run `set` whose anchor is at the screen point `at`, with every notch that touches it: the lighter ones first, so that a deep one is not filled again.
func _paint(set: String, at: Vector2) -> void:
	var e: Dictionary = _map[set]
	var org := at - Vector2(e.foot[0], e.foot[1])
	var img := Image.create_empty(int(e.rect[2]), int(e.rect[3]) + BELOW, false, Image.FORMAT_RGBA8)
	img.blit_rect(_new, Rect2i(e.rect[0], e.rect[1], e.rect[2], e.rect[3]), Vector2i.ZERO)
	var touched := false
	for level in range(1, WORST + 1):
		for n in notches:
			if int(n.level) != level:
				continue
			var p: Dictionary = _map["hurt%d_%d%s" % [level, merlon_no(n.y), n.way]]
			var to := Vector2i((Iso.ground_to_screen(Vector2(WarCurtain.FACE, n.y)).round() - Vector2(p.foot[0], p.foot[1]) - org).round())
			if to.x < img.get_width() and to.x + int(p.rect[2]) > 0:
				img.blit_rect_mask(_new, _mask, Rect2i(p.rect[0], p.rect[1], p.rect[2], p.rect[3]), to)
				touched = true
	if not touched:
		return
	if _own.has(at):
		(_own[at][1] as ImageTexture).update(img)
		_own[at][0] = img
	else:
		_own[at] = [img, ImageTexture.create_from_image(img)]
	if is_instance_valid(_art):
		_art.redraw_wall()


## Draws the run of wall `set` at `at` on `ci`, whose own place is `org`. False: nothing struck it.
func draw_run(ci: CanvasItem, set: String, at: Vector2, org: Vector2) -> bool:
	if not _own.has(at) or not set in WarCurtain.RUNS:
		return false
	var e: Dictionary = _map[set]
	ci.draw_texture(_own[at][1], at - Vector2(e.foot[0], e.foot[1]) - org)
	return true


# --- what flies ----------------------------------------------------------------------------------------------------------------------------------------------------------

## A share of chance, the same every time: no number is drawn from the battle's dice.
func _share(i: int, salt: int) -> float:
	return float(hash(Vector3i(_hits, i, salt)) & 0xffff) / 65536.0


func _blocks(y: float, level: int) -> void:
	var top := Iso.ground_to_screen(Vector2(WarCurtain.FACE - WarCurtain.THICK + 0.2, y)) - Vector2(0.0, WarCurtain.WALK + 10.0)
	var n := 7 if level < WORST else 12
	for i in n:
		var far := 0.2 + (0.75 if y < HOUSES else 1.3) * _share(i, 1)
		var to := Vector2(WarCurtain.FACE + far, y + 3.0 * (_share(i, 2) - 0.5))
		if TENT.has_point(to):
			to.x = TENT.position.x  # (before the tent, not on it)
		elif WarCurtain.on_stairs(to):
			to.x = WarCurtain.FACE + WarCurtain.STAIR_OUT + 0.15 + 0.3 * _share(i, 8)  # (before the stairs, not on their steps)
		var size := 3.0 + roundf(2.0 * _share(i, 3))
		_fall.throw_(Fall.Kind.BLOCK, top + Vector2(18.0 * (_share(i, 4) - 0.5), -4.0 * _share(i, 5)), Iso.ground_to_screen(to), 14.0 + 26.0 * _share(i, 6), 0.55 + 0.45 * _share(i, 7), size, Color.WHITE)
		_fall.throw_(Fall.Kind.PUFF, Iso.ground_to_screen(to), Iso.ground_to_screen(to) - Vector2(-3.0, 5.0), 0.35, 0.9, 4.0 + size, DUST, 0.55 + 0.45 * _share(i, 7))
	for i in n + 3:
		var at := top + Vector2(44.0 * (_share(i, 11) - 0.5), 16.0 * (_share(i, 12) - 0.3))
		_fall.throw_(Fall.Kind.PUFF, at, at + Vector2(10.0 + 8.0 * _share(i, 13), -10.0 + 22.0 * _share(i, 14)), 0.5, 1.1 + 1.1 * _share(i, 15), 7.0 + 8.0 * _share(i, 16), DUST, 0.16 * _share(i, 17))


## The ram's blow: dust and mortar out of the arch. The last: the leaves and the barricade fly.
func _shake_gate(broke: bool) -> void:
	_hits += 1
	for i in 16 if broke else 7:
		var along := 1.1 * (_share(i, 1) * 2.0 - 1.0)
		var at := Iso.ground_to_screen(Vector2(WarCurtain.FACE, along)) - Vector2(0.0, 40.0 * sqrt(maxf(1.21 - along * along, 0.0)) / 1.1 + 2.0)
		_fall.throw_(Fall.Kind.PUFF, at, at + Vector2(7.0, 24.0), 0.42, 1.0 + 0.8 * _share(i, 3), 4.0 + 5.0 * _share(i, 4) + (6.0 if broke else 0.0), DUST, 0.2 * _share(i, 5))
		if i % 2 == 0:
			_fall.throw_(Fall.Kind.BLOCK, at, Iso.ground_to_screen(Vector2(WarCurtain.FACE + 0.2 + 0.5 * _share(i, 6), along + 0.3)), 2.0, 0.45 + 0.2 * _share(i, 7), 3.0, Color.WHITE, 0.1 * _share(i, 8))
	if broke:
		for i in 18:
			var from := Iso.ground_to_screen(Vector2(WarCurtain.FACE + 0.3, 1.6 * (_share(i, 21) - 0.5))) - Vector2(0.0, 26.0 * _share(i, 22))
			var side := 1.0 if i % 2 == 0 else -1.0
			var to := Vector2(WarCurtain.FACE + 0.8 + 2.4 * _share(i, 23), side * (0.9 + 1.5 * _share(i, 24)))
			_fall.throw_(Fall.Kind.SPLINTER, from, Iso.ground_to_screen(to), 18.0 + 22.0 * _share(i, 25), 0.5 + 0.4 * _share(i, 26), 4.0 + 7.0 * _share(i, 27), WOOD.lightened(0.2 * _share(i, 28)))


func _process(delta: float) -> void:
	_jolt = maxf(_jolt - delta, 0.0)
	if _bars != null:
		var far := 2.0 * _jolt / JOLT
		_bars.position = (Vector2(far, far * 0.5) if int(_jolt * 30.0) % 2 == 0 else Vector2(-far * 0.5, 0.0)).round()
	if _jolt <= 0.0:
		set_process(false)
