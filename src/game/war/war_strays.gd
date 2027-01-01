class_name WarStrays
extends Node
## Who crosses the Crusade's field without fighting (WarFight): the horse of about every second rider whom a blade or an arrow kills, which bolts for the nearest free edge, and at most two pairs of
## helpers a side with a stretcher, who fetch the fallen from where nobody fights any more. For the eye alone: they stand in the sorted world but in no list of the battle's, push nobody, are seen
## by nobody, and take only bodies which the ledger (Remains) has let go of. Nothing is drawn by lot from the battle's dice.

const HORSES := 6
const PAIRS := 2
const GALLOP := 5.2
const REARS := 0.12
const PACE := 1.35
## The ground one picture of the gallop, or of a helper's walk, covers.
const HORSE_STEP := 0.25
const WALK_STEP := 0.0625
## How near men at the blade the helpers go, and how long they kneel by a body.
const QUIET := 3.0
const LIFTS := 2.2
const NEXT := Vector2(5.0, 11.0)
const LOOK := 1.0
const FADE := 0.5
## Half the length of a stretcher, from its middle to either helper (ground units).
const HALF := 0.42
const HELPERS := {1: ["laborer", "farmer"], 2: ["clergy", "clergy"]}
const HORSE_CELL := 78.0
const HORSE_FOOT := Vector2(39.0, 62.0)
const HORSE_SCALE := 0.8
const BEARS := Vector2(60.0, 56.0)
const BEARS_MIDDLE := Vector2(30.0, 30.0)
const BEARS_SCALE := 0.65

enum Does { RUNS, GOES, LIFTS_HIM, BRINGS, LEAVES }


class Stray:
	extends Node2D
	var at := Vector2.ZERO
	var way := Vector2.LEFT
	var front := Vector2.LEFT  # the way a pair is drawn: along one of the ground's two axes, as every figure is
	var does := Does.RUNS
	var horse := true
	var knights := false  # (in its long cloth)
	var side := 0
	var gone := 0.0  # the ground covered: the picture shown
	var wait := 0.0
	var left := 1.0  # of his fade
	var road := PackedVector2Array()
	var body := Vector2.INF
	var home := Vector2.INF
	var look_in := 0.0
	var stuck := 0.0
	var lit_in := 0

	func _draw() -> void:
		if horse:
			_horse()
		else:
			_pair()

	func _horse() -> void:
		var s := Iso.ground_to_screen(way)
		var k := HORSE_SCALE
		draw_rect(Rect2(-9.0, -2.0, 19.0, 3.0), DummyEnemy.COL_SHADOW)
		draw_rect(Rect2(-7.0, -3.0, 15.0, 5.0), DummyEnemy.COL_SHADOW)
		var src := Rect2(float(int(gone / HORSE_STEP) % 8) * HORSE_CELL, ((2.0 if knights else 0.0) + (0.0 if s.y >= 0.0 else 1.0)) * HORSE_CELL, HORSE_CELL, HORSE_CELL)
		var dst := Rect2(-HORSE_FOOT * k, Vector2(HORSE_CELL, HORSE_CELL) * k)
		if s.x < 0.0:
			dst.position.x = (HORSE_FOOT.x - HORSE_CELL) * k
			dst.size.x = -dst.size.x
		draw_texture_rect_region(WarStrays.sheet(), dst, src, Color.WHITE, false, false)

	func _pair() -> void:
		if way.dot(front) < 0.6:
			front = Vector2(signf(way.x), 0.0) if absf(way.x) >= absf(way.y) else Vector2(0.0, signf(way.y))
		var along := Iso.ground_to_screen(front * HALF)
		var kneels := does == Does.LIFTS_HIM
		var back_first := along.y >= 0.0  # (who is farther up the screen is drawn first)
		_helper(-along if back_first else along, 0 if back_first else 1, kneels)
		if not kneels:
			var n := 0 if does != Does.BRINGS else side
			var src := Rect2(float(n) * BEARS.x, HORSE_CELL * 4.0, BEARS.x, BEARS.y)
			var dst := Rect2(-BEARS_MIDDLE * BEARS_SCALE - Vector2(0.0, 7.0 + float(int(gone / WALK_STEP) / 2 % 2)), BEARS * BEARS_SCALE)
			if along.x * along.y < 0.0:
				dst.size.x = -dst.size.x
			draw_texture_rect_region(WarStrays.sheet(), dst, src, Color.WHITE, false, false)
		_helper(along if back_first else -along, 1 if back_first else 0, kneels)

	func _helper(px: Vector2, which: int, kneels: bool) -> void:
		var design: String = HELPERS[side][which]
		var s := Iso.ground_to_screen(front)
		var face := (0 if s.x >= 0.0 else 1) + (0 if s.y >= 0.0 else 2)
		if kneels and which == 1:
			face = (face & 2) | (1 - (face & 1))  # (they face each other over him)
		px = px.round()
		draw_rect(Rect2(px + Vector2(-4.0, -1.0), Vector2(9.0, 2.0)), DummyEnemy.COL_SHADOW)
		var src := Person.sprite_src(design, 1, face, int(gone / WALK_STEP) + which * 4)
		if kneels:
			src = Person.sprite_src(design, 3, face, 3)
		draw_texture_rect_region(PeopleArt.info(design)[6], Person.sprite_dst(design, px), src, Color.WHITE, false, false)


static var _sheet: Texture2D

var strays: Array[Stray] = []
## How many horses ran and how many bodies were fetched in this battle (the tests read it).
var horses := 0
var fetched := 0

## The bodies on the field.
var scars: WarScars

var _dref: WeakRef
var _holder: Node2D
var _next := {1: 20.0, 2: 24.0}
var _dust_in := 0.0
var _turn := 0
## The bodies of men as a horse sees them (x, y, how many), told anew every CROWDS seconds while one runs.
var _crowds: Array[Vector3] = []
var _crowds_in := 0.0
const CROWDS := 0.5
## Farther off a horse minds no men.
const SEES := 16.0
## So many of the fallen are looked at when helpers may set out.
const ASKED := 14
## Our helpers' small doors in the wall: this one, and its like on the gate's other side.
const DOOR := Vector2(33.9, 7.0)


static func sheet() -> Texture2D:
	if _sheet == null:
		_sheet = load(PeopleArt.HD_DIR + "strays.png")
	return _sheet


func setup(d: CrusadeDirector, who_lies: WarScars) -> WarStrays:
	name = "WarStrays"
	_dref = weakref(d)
	scars = who_lies
	return self


func _director() -> CrusadeDirector:
	return _dref.get_ref() as CrusadeDirector if _dref != null else null


func _exit_tree() -> void:
	if is_instance_valid(_holder):
		_holder.queue_free()


## A rider dies by a blade or an arrow: his horse may live. Then he lies there alone, as a man on foot of his side does, and it bolts.
func unhorse(p: Person) -> void:
	if p.deck_h <= 0.0 and not p.design_worn().ends_with("_captain") and bolts(p.get_parent(), p.ground_pos, p.remain_facing(), p.design_worn()):
		p.design_wanted = on_foot(p.ground_pos)
		p._reel_at = minf(p._reel_at, p._life_t)  # (out of the saddle at once: nobody stands there on foot till the blade is down)


## Whether the horse of a rider (`design`, drawn facing `face`, a PeopleArt.Facing) who was killed at `at` lives; then it runs from there.
func bolts(world: Node, at: Vector2, face: int, design: String) -> bool:
	if absi(hash(Vector2i((at * 64.0).round()))) % 2 == 1 or world == null or not WarFight.rides(design) or _count(true) >= HORSES:
		return false
	var s := _add(world, at)
	s.knights = PeopleArt.plain(design) == "holy_knight"
	s.wait = REARS
	s.way = [Vector2.RIGHT, Vector2.DOWN, Vector2.UP, Vector2.LEFT][face]
	horses += 1
	return true


## What such a rider lies there as.
func on_foot(at: Vector2) -> String:
	return PeopleArt.look_name("crusader_footman", absi(hash(Vector2i((at * 64.0).round()))) / 2 % PeopleArt.looks_of("crusader_footman"))


func _count(horse: bool, side := 0) -> int:
	var n := 0
	for s in strays:
		n += int(s.horse == horse and (side == 0 or s.side == side))
	return n


func _add(world: Node, at: Vector2) -> Stray:
	if not is_instance_valid(_holder):
		_holder = Node2D.new()
		_holder.name = "WarStrays"
		_holder.y_sort_enabled = true
		world.add_child(_holder)
	var s := Stray.new()
	s.at = at
	s.material = WarPalette.material()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = Iso.ground_to_screen(at).round()
	_holder.add_child(s)
	strays.append(s)
	return s


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	var d := _director()
	if d == null:
		return
	if d.phase == CrusadeDirector.Phase.BATTLE:
		for side: int in _next:
			_next[side] = float(_next[side]) - delta
			if float(_next[side]) <= 0.0:
				_next[side] = NEXT.x + (NEXT.y - NEXT.x) * float(posmod(fetched * 7 + side * 5 + int(d.elapsed), 11)) / 10.0
				if _count(false, side) < PAIRS:
					_send(d, side)
	_crowds_in -= delta
	_dust_in -= delta
	var puffs := _dust_in <= 0.0
	if puffs:
		_dust_in = 0.16
	for i in range(strays.size() - 1, -1, -1):
		var s := strays[i]
		if not is_instance_valid(s):
			strays.remove_at(i)
			continue
		if d.phase != CrusadeDirector.Phase.BATTLE:
			s.does = Does.LEAVES
		if s.horse:
			_run(d, s, delta)
			if puffs and s.wait <= 0.0 and is_instance_valid(d.dust):
				d.dust.add(s.at - s.way * 0.4)
		else:
			_bear(d, s, delta)
		if s.does == Does.LEAVES:
			s.left -= delta / FADE
			if s.left <= 0.0:
				s.queue_free()
				strays.remove_at(i)
				continue
		_show(d, s)


func _show(d: CrusadeDirector, s: Stray) -> void:
	s.position = Iso.ground_to_screen(s.at).round()
	s.lit_in -= 1
	if s.lit_in <= 0 and d.crowd != null and is_instance_valid(d.crowd._field):
		s.lit_in = 10
		var l: LightField = d.crowd._field.lights
		if l != null:
			s.modulate = DummyEnemy.lit(l.sample(s.at), maxf(l.ambient, 0.01), l.tint)
	s.modulate.a = clampf(s.left, 0.0, 1.0)
	s.queue_redraw()


func _blocked(d: CrusadeDirector, g: Vector2) -> bool:
	if not WarField.MAP.has_point(g):
		return false
	var grid: WalkGrid = d.crowd._grid if d.crowd != null else null
	return grid != null and not grid.walkable(g) or d.over_hole(g)


# --- the horse -------------------------------------------------------------------------------------------------------------------------------------------------------------------

func _run(d: CrusadeDirector, s: Stray, delta: float) -> void:
	if s.wait > 0.0:
		s.wait -= delta
		if s.wait <= 0.0:
			s.way = _way_off(d, s.at, s.way)
		return
	s.look_in -= delta
	if s.look_in <= 0.0:
		s.look_in = 0.4
		s.way = s.way.slerp(_way_off(d, s.at, s.way), 0.6).normalized()
	var far := GALLOP * minf(0.45 + s.gone * 0.3, 1.0) * delta
	if _blocked(d, s.at + s.way * (far + 0.5)):
		if s.look_in <= 0.2:
			s.look_in = 0.4
			s.way = _way_off(d, s.at, s.way)
		if _blocked(d, s.at + s.way * (far + 0.3)):
			s.stuck += delta
			if s.stuck > 1.0:
				s.does = Does.LEAVES  # (shut in)
			return
	s.at += s.way * far
	s.gone += far
	if not WarField.MAP.grow(-0.8).has_point(s.at):
		s.does = Does.LEAVES


## The way to the field's edge with the fewest men and the least water in it. Not to the east: there is the wall.
func _way_off(d: CrusadeDirector, at: Vector2, now: Vector2) -> Vector2:
	var best := now
	var best_cost := INF
	if _crowds_in <= 0.0:
		_crowds_in = CROWDS
		_crowds.clear()
		for list: Array in [d.halcyon, d.ours]:
			for sq: WarSquad in list:
				var n := sq.alive_count()
				if n > 0:
					var c := sq.lead()  # (never centre(): it moves the ranks' clock on)
					_crowds.append(Vector3(c.x, c.y, float(n)))
	var near: Array[Vector3] = []
	for c in _crowds:
		if Vector2(c.x, c.y).distance_squared_to(at) < SEES * SEES:
			near.append(c)
	for k in 12:
		var way := Vector2.from_angle(TAU * float(k) / 12.0)
		if way.x > 0.75:
			continue
		var cost := 0.6 * (1.0 - way.dot(now))
		for j in range(1, 9):
			var g := at + way * float(j) * 2.5
			if not WarField.MAP.has_point(g):
				break
			cost += 0.12
			if _blocked(d, g):
				cost += 6.0 / float(j)
			for c in near:
				var off := Vector2(c.x, c.y).distance_squared_to(g)
				if off < 16.0:
					cost += c.z * 0.012 * (1.0 - off / 16.0)
		if cost < best_cost:
			best_cost = cost
			best = way
	return best


# --- the stretcher ---------------------------------------------------------------------------------------------------------------------------------------------------------------

## Where the helpers of `side` come from and go home to, for a body at `near`. Ours have a small door on each side of the gate: the wall stands between it and our eye there, and before the
## gate itself whoever walks is drawn over the wall (WarFieldArt: for the ram's sake).
func _home(d: CrusadeDirector, side: int, near := Vector2.ZERO) -> Vector2:
	return Vector2(DOOR.x, DOOR.y if near.y >= 0.0 else -DOOR.y) if side == WarSquad.SIDE_OURS else d.field.road()[0]


## Where the men of both sides are who are at the blade.
func _fighting(d: CrusadeDirector) -> PackedVector2Array:
	var out := PackedVector2Array()
	for list: Array in [d.halcyon, d.ours]:
		for sq: WarSquad in list:
			for p in sq.members():
				if p.mind == Person.Mind.FIGHT:
					out.append(p.ground_pos)
	return out


## Whether none of `fighting` is near `g`.
func _quiet(fighting: PackedVector2Array, g: Vector2) -> bool:
	for at in fighting:
		if at.distance_squared_to(g) < QUIET * QUIET:
			return false
	return true


## Two helpers of `side` set out for the body nearest to their home that lies where it is quiet.
func _send(d: CrusadeDirector, side: int) -> void:
	if not is_instance_valid(scars):
		return
	var world: Node = null
	for sq: WarSquad in d.ours + d.halcyon:
		for p in sq.members():
			world = p.get_parent()
			break
		if world != null:
			break
	if world == null:
		return
	var home := _home(d, side)
	var best := Vector2.INF
	var lie := scars.lying(side)
	var fighting := _fighting(d) if not lie.is_empty() else PackedVector2Array()
	for k in mini(ASKED, lie.size()):
		_turn += 1
		var at := lie[_turn % lie.size()]
		if (best == Vector2.INF or at.distance_to(home) < best.distance_to(home)) and not _taken(at) and not d.over_hole(at) and _quiet(fighting, at):
			best = at
	if best == Vector2.INF:
		_next[side] = minf(float(_next[side]), 2.0)  # (nobody yet: they look again soon)
		return
	home = _home(d, side, best)
	var road := _road(d, side, home, best)
	if road.is_empty():
		return
	var s := _add(world, home)
	s.horse = false
	s.side = side
	s.does = Does.GOES
	s.road = road
	s.home = home
	s.body = best
	s.left = 1.0


func _taken(at: Vector2) -> bool:
	for s in strays:
		if not s.horse and s.body == at:
			return true
	return false


## From `home` to `to`, over the ford if the river lies between them.
func _road(d: CrusadeDirector, side: int, home: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	if side == WarSquad.SIDE_HALCYON:
		for p in d.field.road():
			if p.x > home.x and p.x < to.x - 1.0 and p.x <= WarField.STREAM_X + WarField.STREAM_W + 3.5:
				out.append(p)
	elif to.x < WarField.STREAM_X + WarField.STREAM_W:
		return PackedVector2Array()  # (ours do not cross the river)
	out.append(to)
	return out


func _bear(d: CrusadeDirector, s: Stray, delta: float) -> void:
	match s.does:
		Does.LIFTS_HIM:
			s.wait -= delta
			if s.wait <= 0.0:
				var there := is_instance_valid(scars) and scars.lift(s.body)
				s.does = Does.BRINGS if there else Does.GOES
				fetched += int(there)
				s.road = _road(d, s.side, s.home, s.at)
				s.road.reverse()
				s.road.remove_at(0)
				s.road.append(s.home)
				if not there:
					s.body = Vector2.INF
			return
		Does.LEAVES:
			return
	if s.road.is_empty():
		if s.does == Does.GOES and s.body != Vector2.INF:
			s.does = Does.LIFTS_HIM
			s.wait = LIFTS
		else:
			s.does = Does.LEAVES
		return
	s.look_in -= delta
	if s.look_in <= 0.0:
		s.look_in = LOOK
		if s.does == Does.GOES and s.body != Vector2.INF and not _quiet(_fighting(d), s.at + s.way):
			s.body = Vector2.INF  # (the fight has come this way: home again)
			s.road = PackedVector2Array([s.home])
	var to := s.road[0]
	var want := to - s.at
	var far := PACE * delta * (1.0 if s.does != Does.BRINGS else 0.85)
	if want.length() <= maxf(far, 0.05):
		s.road.remove_at(0)
		return
	want = want.normalized()
	var way := Vector2.ZERO
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var try := want.rotated(turn)
		if not _blocked(d, s.at + try * 0.6) and not _blocked(d, s.at + try * 0.2):
			way = try
			break
	if way == Vector2.ZERO:
		s.stuck += delta
		if s.stuck > 2.0:
			s.does = Does.LEAVES
		return
	s.way = s.way.slerp(way, minf(delta * 5.0, 1.0)).normalized() if s.way.dot(way) > -0.95 else way
	s.at += way * far
	s.gone += far
