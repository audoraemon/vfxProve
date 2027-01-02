class_name WarDust
extends MultiMeshInstance2D
## What feet, hooves and wheels throw up on the War Field: dust off dry ground, clods where men fight in mud, water where they wade. WarTread tells it
## of every man who walks, fights or wades; without it (a test) a squad on the march leaves a trail behind its last rank. All of it lies
## under the figures, so it never hides a man. A puff is written once, when it is born: war_dust.gdshader moves, frays and fades it from its clock, so
## hundreds cost no more than one. No random number is drawn: everything comes of a puff's serial. Ground points in, screen drawn (Iso).

enum Kind { PUFF, CLOD, DROP, RING }

const CAP := 1200
## A puff of a dust bank (WarArrival) is this many px wide at most: fract(size / WIDEST) has to hold it.
const CLOUD_MOST := 40.0
## The longest that anything lives.
const LIFE := 3.4
## A squad leaves a puff this often (seconds) when no feet are told; a charge or a mounted squad twice as often.
const EMIT := 0.24
## The share of a walking man's counts that raise dust off dry earth, and a horse's. One puff in HANGS is a wide thin one that hangs in the air.
const FOOT := 0.30
const HORSE := 0.70
const HANGS := 4
## The dust of a dry day and of a night field; clods; the river's drops.
const DAY_DUST := Color(0.86, 0.77, 0.62)
const NIGHT_DUST := Color(0.55, 0.52, 0.52)
const CLOD_COL := Color(0.30, 0.22, 0.15)
## What flies off a gate that gives way.
const WOOD_CHIP := Color(0.42, 0.30, 0.18)
## How far from the bridge's deck a ring lies clear of its wall: behind it, where the wall stands before the water, and before it.
const BEHIND_WALL := 0.8
const BEFORE_WALL := 0.4
## And how far from the far bank.
const OFF_BANK := 0.6
const DROP_COL := Color(0.80, 0.91, 0.95)
## The clock the shader reads goes round after this long: a MultiMesh keeps its numbers in 16 bits, fine enough only while they are small.
const ROUND := 64.0
## Every slot is looked at once in this long, and wiped if what it held is over: when the clock comes round it would play again.
const SWEEP := 16.0
## A size goes to the shader as a share of this, behind the kind.
const WIDEST := 64.0
## What a slot tells the shader that holds nothing.
const OVER := Color(-1000.0, 1.0, 0.0, 0.0)

var colour := DAY_DUST
## Whether feet are told one by one (WarTread).
var fed := false
var _born := PackedFloat32Array()
var _life := PackedFloat32Array()
var _head := 0
var _count := 0
var _clock := 0.0
var _serial := 0
var _swept := 0
var _to_sweep := 0.0
## squad -> the clock second of its next puff.
var _next := {}
var _d: CrusadeDirector
var _floor: WarFieldFloor
## How much it holds at once.
var _cap := CAP


func _init(cap := CAP) -> void:
	_cap = cap
	_born.resize(_cap)
	_life.resize(_cap)
	if DisplayServer.get_name() == "headless" or not PuffArt.on():
		return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = _cap
	for i in _cap:
		multimesh.set_instance_custom_data(i, OVER)
	texture = PuffArt.sheet
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/war/war_dust.gdshader")
	mat.set_shader_parameter("cells", PuffArt.cells())
	material = mat
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-4096.0, -2048.0, 8192.0, 4096.0))


func setup(d: CrusadeDirector, night: bool, floor_node: WarFieldFloor = null) -> WarDust:
	_d = d
	_floor = floor_node
	colour = NIGHT_DUST if night else DAY_DUST
	return self


## One thing born at screen point `at` in `wait` seconds: `size` px (a puff's radius, a clod's side, a ring's last radius), `tint` its colour, `life` seconds.
func _put(kind: Kind, at: Vector2, size: float, tint: Color, life: float, wait := 0.0) -> void:
	_serial += 1
	_born[_head] = _clock + wait
	_life[_head] = life
	if multimesh != null:
		multimesh.set_instance_transform_2d(_head, Transform2D(0.0, at.round()))
		multimesh.set_instance_color(_head, tint)
		multimesh.set_instance_custom_data(_head, Color(fposmod(_clock + wait, ROUND), life, float(posmod(_serial * 167, 997)) / 997.0, float(kind) + size / WIDEST))
	_head = (_head + 1) % _cap
	_count = mini(_count + 1, _cap)


func _share(salt: int) -> float:
	return float(posmod((_serial + salt * 31) * 379 + salt * 7919, 1009)) / 1009.0


## A puff at ground point `at`, `big` for a charge's or a rider's.
func add(at: Vector2, big := false) -> void:
	var jitter := Vector2(float(posmod(_serial * 37, 11)) - 5.0, float(posmod(_serial * 53, 7)) - 3.0) * 0.06
	_put(Kind.PUFF, Iso.ground_to_screen(at + jitter), 9.0 if big else 6.0, Color(colour, 0.50), 1.5)


## A wide soft puff at the screen point `at`, as thick as `thick`: one of a dust bank (WarArrival).
func cloud(at: Vector2, size: float, thick: float, life: float, wait := 0.0) -> void:
	_put(Kind.PUFF, at, minf(size, CLOUD_MOST), Color(colour, thick), life, wait)


## A wave is on its way: dust goes up at ground point `at` for `seconds`.
func plume(at: Vector2, seconds: float) -> void:
	var n := maxi(int(seconds / 0.3), 3)
	for i in n:
		var p := Iso.ground_to_screen(at + Vector2(_share(1) * 4.0 - 2.0, _share(2) * 7.0 - 3.5))
		_put(Kind.PUFF, p - Vector2(0.0, 6.0 * _share(3)), 12.0 + 9.0 * _share(4), Color(colour, 0.38), LIFE, seconds * float(i) / float(n))


## The gate has given way at `at`: dust, and splinters of it.
func burst(at: Vector2) -> void:
	for i in 16:
		var p := Iso.ground_to_screen(at + Vector2(_share(1) * 3.0 - 1.5, _share(2) * 5.0 - 2.5))
		_put(Kind.PUFF, p - Vector2(0.0, 12.0 * _share(3)), 9.0 + 9.0 * _share(4), Color(colour, 0.55), 1.8 + 1.2 * _share(5), 0.25 * _share(6))
		_put(Kind.CLOD, p, 2.0 + float(_serial % 2), WOOD_CHIP.lightened(0.2 * _share(2)), 1.0)


## A man (or a horse) walked to `at`, where the ground is worn `worn`: dust where it is dry.
func walked(at: Vector2, way: Vector2, horse: bool, worn: float) -> void:
	var dry := _floor.dry(at) if _floor != null else 1.0
	if dry <= 0.0:
		return
	if worn > 0.60:
		dry = minf(dry, 0.35)
		if horse:
			clods(at, 2)
	elif worn > 0.27:
		dry = maxf(dry, 0.9)
	_serial += 1
	if _share(1) >= dry * (HORSE if horse else FOOT):
		return
	var g := at - way * _share(2)
	var p := Iso.ground_to_screen(g) + Vector2(_share(3) * 10.0 - 5.0, _share(4) * 4.0 - 1.0)
	if _serial % HANGS == 0:
		_put(Kind.PUFF, p - Vector2(0.0, 4.0), 14.0 + 8.0 * _share(5), Color(colour, 0.30), LIFE)
	else:
		_put(Kind.PUFF, p, (8.0 if horse else 5.0) + 4.0 * _share(5), Color(colour, 0.60 if horse else 0.52), 1.2 + 0.8 * _share(6))


## A man fights on the spot at `at`, where the ground is worn `worn`: earth flies once it is cut up.
func fought(at: Vector2, worn: float) -> void:
	_serial += 1
	if worn > 0.40 and _share(1) < 0.22:
		clods(at, 2)


func clods(at: Vector2, n: int) -> void:
	for k in n:
		var p := Iso.ground_to_screen(at) + Vector2(_share(2) * 12.0 - 6.0, _share(3) * 5.0 - 2.0)
		_put(Kind.CLOD, p, 2.0 + float(_serial % 3 == 0), CLOD_COL.lightened(0.18 * _share(4)), 1.0)


## Someone stands in the river at `at`, or wades on (`moves`): a ring on the water, and drops round his legs if he moves (the water lies lower than
## the meadow: WarLand.dip()). None close to the bridge, whose wall hides the water there, and none on the banks.
func splash(at: Vector2, moves := true) -> void:
	if WarLand.here != null:
		var off := at.y - WarLand.here.ford_y()
		if absf(off) < WarLand.DECK_HALF + (BEHIND_WALL if off < 0.0 else BEFORE_WALL):
			return
		if WarLand.dip(at) < WarLand.SINK or at.x - WarLand.banks(WarLand.here, at.y).x < OFF_BANK:
			return
	var p := Iso.ground_to_screen(at) + Vector2(0.0, WarLand.dip(at))
	_put(Kind.RING, p, (10.0 if moves else 7.0) + 5.0 * _share(1), Color(DROP_COL, 0.60 if moves else 0.40), 1.1)
	if not moves:
		return
	for k in 3:
		_put(Kind.DROP, p + Vector2(_share(2) * 8.0 - 4.0, 0.0), 1.0 + float(k == 0), Color(DROP_COL, 0.9), 0.5)


## Age everything, and let each marching squad leave its trail when nobody tells of feet.
func step(delta: float) -> void:
	_clock += delta
	_to_sweep = minf(_to_sweep + delta / SWEEP * float(_cap), float(_cap))
	while _to_sweep >= 1.0:
		_to_sweep -= 1.0
		_wipe(_swept)
		_swept = (_swept + 1) % _cap
	if multimesh != null:
		(material as ShaderMaterial).set_shader_parameter("clock", fposmod(_clock, ROUND))
	if _d == null or fed:
		return
	for list: Array in [_d.halcyon, _d.ours]:
		for sq: WarSquad in list:
			if _clock < float(_next.get(sq, 0.0)):
				continue  # (its next puff is not due: where it would rise is not asked, a walk down a column's trail. dust_point() is a pure read)
			var at := sq.dust_point()
			if at == Vector2.INF:
				continue
			var charge := sq.current_order == WarSquad.Order.CHARGE or sq.mounted()
			_next[sq] = _clock + (EMIT * 0.5 if charge else EMIT)
			add(at, charge)


## Slot `i` holds nothing any more, if what it held is over.
func _wipe(i: int) -> void:
	if _life[i] == 0.0 or _clock - _born[i] < _life[i]:
		return
	_life[i] = 0.0
	if multimesh != null:
		multimesh.set_instance_custom_data(i, OVER)


func _process(delta: float) -> void:
	step(delta)


## How many puffs, clods and drops are alive now.
func live() -> int:
	var n := 0
	for i in _count:
		if _clock - _born[i] < _life[i]:
			n += 1
	return n
