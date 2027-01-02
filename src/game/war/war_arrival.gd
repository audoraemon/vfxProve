class_name WarArrival
extends Node2D
## The host's arrival (docs/superpowers/specs/2027-01-02-war-drama.md): an army on its way is seen before its men are. While part of Halcyon's host is still to come, a bank of dust stands over the road
## at the map's west edge, and the men come out of it. Over those already on the field hangs the dust they raise, and by day the sun flashes on helmets and blades. Both grow thin as they near our line, and where men fight there is neither. WarTread tells it of each of Halcyon's squads twice a second; it picks a few men of it by dice of its
## own and only looks. `--arrival=off`: without.

## A man is this much closer to our line than THIN (ground units): no more dust from him and no flash; from FULL on, all of it.
const THIN := 5.0
const FULL := 13.0
## One puff for so many men each time a squad is told, and one flash for so many.
const MEN_A_PUFF := 4.5
const MEN_A_FLASH := 3.0
## Men who stand flash this much less.
const STILL := 0.35
## At most so many of either for one squad.
const MOST := 30
## A puff's radius (px), how high over the men's feet it is born, how long it lives, and how thick it is by day and by night.
const SIZE := Vector2(12.0, 20.0)
const HIGH := 110.0
const LIFE := 4.6
const THICK := 0.66
const THICK_NIGHT := 0.36
## The last men of a column walk in the dust of the others: a share of the puffs, thinner, is drawn over them.
const OVER := 0.25
const OVER_THICK := 0.34
## Slower than this (ground units a second) a squad stands.
const MOVES := 0.06
## Men this near beyond the map's edge (ground units) raise their dust over it.
const AHEAD := 9.0
## A flash: seconds, and how high over the feet.
const FLASH := 0.5
const HEAD := 15.0
const RIDER := 24.0

## The bank at the map's edge: so many puffs a second, over this ground, this high, this thick; the share of them before the men.
const BANK := 46.0
const BANK_AT := Rect2(-45.0, -13.0, 11.0, 26.0)
const BANK_HIGH := 150.0
const BANK_THICK := 0.72
const BANK_THICK_NIGHT := 0.42
const BANK_OVER := 0.45
## It comes and goes in this many seconds.
const BANK_TURN := 5.0
## Where it is seen (world px).
const BANK_VIEW := Rect2(-1900.0, -1130.0, 1270.0, 840.0)

static var on := not "--arrival=off" in OS.get_cmdline_user_args()

var under: WarDust
var above: WarDust
var glints: Glints
## How much of the bank there is now (0-1), and whether part of the host is still to come.
var bank := 1.0
var awaited := true
var _ask := 0.0
var _due := 0.0
var _away := LIFE  # seconds since it was last in the picture (it hangs there when the battle begins, and whenever one looks that way)
## The war's mood: under a closed sky steel does not flash (null without).
var mood: WarMood
var _d: WeakRef
var _rng := RandomNumberGenerator.new()
var _night := false
var _ranks: WarRanks
var _roster: Array = []


## The sun's flashes: one batch of little stars that open and close (war_glint.gdshader).
class Glints extends MultiMeshInstance2D:
	const CAP := 160
	const ROUND := 64.0
	var clock := 0.0
	## How many there have been (a test reads it).
	var flashed := 0
	var _next := 0
	var _grain := 0.0
	var _dark := 0.0  # seconds since the last was told

	func _init() -> void:
		name = "Glints"
		z_index = 3
		if DisplayServer.get_name() == "headless":
			return
		var quad := QuadMesh.new()
		quad.size = Vector2(13.0, 13.0)
		multimesh = MultiMesh.new()
		multimesh.use_custom_data = true
		multimesh.mesh = quad
		multimesh.instance_count = CAP
		for i in CAP:
			multimesh.set_instance_custom_data(i, Color(-1000.0, 1.0, 0.0, 0.0))
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://src/game/war/war_glint.gdshader")
		mat.set_shader_parameter("life", FLASH)
		material = mat
		RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-4096.0, -2048.0, 8192.0, 4096.0))

	func flash(at: Vector2, wait: float, big: float) -> void:
		flashed += 1
		_dark = 0.0
		if multimesh == null:
			return
		multimesh.set_instance_transform_2d(_next, Transform2D(0.0, at.round() + Vector2(0.5, 0.5)))
		multimesh.set_instance_custom_data(_next, Color(fposmod(clock + wait, ROUND), big, 0.0, 0.0))
		_next = (_next + 1) % CAP

	func _process(delta: float) -> void:
		clock += delta
		if clock >= ROUND:  # (what flashed a round ago would flash again)
			clock -= ROUND
			for i in CAP if multimesh != null else 0:
				multimesh.set_instance_custom_data(i, Color(-1000.0, 1.0, 0.0, 0.0))
		_dark += delta
		visible = _dark < 2.0 * FLASH + 0.1  # (each waits half a second at most)
		if material == null or not visible:
			return
		(material as ShaderMaterial).set_shader_parameter("clock", clock)
		var grain := clampf(roundf(1.0 / maxf(get_viewport().get_canvas_transform().get_scale().x, 0.1)), 1.0, 3.0)
		if grain != _grain:
			_grain = grain
			(material as ShaderMaterial).set_shader_parameter("grain", grain)


func setup(d: CrusadeDirector, by_night: bool) -> WarArrival:
	name = "WarArrival"
	_d = weakref(d)
	_night = by_night
	_rng.seed = 20270102
	under = WarDust.new(900).setup(null, by_night)
	under.z_index = WarFieldArt.FLAT_Z + 1  # (as all dust: under every figure)
	add_child(under)
	above = WarDust.new(420).setup(null, by_night)
	above.z_index = 2
	add_child(above)
	if not by_night:
		glints = Glints.new()
		add_child(glints)
	return self


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_ask -= delta
	if _ask <= 0.0:
		_ask = 0.5
		var d: CrusadeDirector = _d.get_ref() if _d != null else null
		awaited = d != null and d.phase != CrusadeDirector.Phase.WON and d.phase != CrusadeDirector.Phase.LOST and d.halcyon.any(func(sq: WarSquad) -> bool: return sq.offstage or sq.coming())
	bank = move_toward(bank, 1.0 if awaited else 0.0, delta / BANK_TURN)
	if bank <= 0.01:
		return
	if Person.view.has_area() and not Person.view.intersects(BANK_VIEW):
		_away += delta
		return
	var fill := minf(_away, LIFE)
	_away = 0.0
	_due += BANK * bank * (delta + fill)
	while _due >= 1.0:
		_due -= 1.0
		var g := Vector2(_rng.randf_range(BANK_AT.position.x, BANK_AT.end.x), _rng.randf_range(BANK_AT.position.y, BANK_AT.end.y))
		var up := BANK_HIGH * _rng.randf() * _rng.randf()
		var over := _rng.randf() < BANK_OVER
		var thick := (BANK_THICK_NIGHT if _night else BANK_THICK) * bank * (1.0 - 0.4 * up / BANK_HIGH) * (0.6 if over else 1.0)
		(above if over else under).cloud(Iso.ground_to_screen(g) - Vector2(0.0, up), _rng.randf_range(SIZE.x, SIZE.y), thick, LIFE, -fill * _rng.randf())


func _sun() -> float:
	return mood.sun() if is_instance_valid(mood) else 1.0


## How much of the arrival is seen of a man `far` ground units before our line.
static func share(far: float) -> float:
	return smoothstep(THIN, FULL, far)


## Halcyon's squad `sq` is on its way (WarTread, twice a second).
func passed(sq: WarSquad) -> void:
	var d: CrusadeDirector = _d.get_ref() if _d != null else null
	if d == null or sq.side != WarSquad.SIDE_HALCYON or d.phase != CrusadeDirector.Phase.BATTLE:
		return
	var line := d.line_front().x
	if share(line - sq.lead().x) <= 0.0:
		return
	# A few of its men by chance, so a great column costs no more to look at than a small one; the dead and those still beyond the veil give nothing.
	_ranks = sq.ranks
	_roster = sq.roster()
	var n := _roster.size() + (_ranks.size() if _ranks != null else 0)
	if n == 0:
		return
	var rider := sq.mounted()
	var see := Person.view.grow(90.0)
	var few := float(n) * (3.0 if rider else 1.0)
	var walks := sq.lead_speed_now() >= MOVES
	for k in mini(_times(few / MEN_A_PUFF), MOST) if walks else 0:
		var g := _one(_rng.randi() % n, true)
		if g == Vector2.INF:
			continue
		g += Vector2(_rng.randf_range(-1.6, 0.2), _rng.randf_range(-0.8, 0.8))
		var much := share(line - g.x)
		var at := Iso.ground_to_screen(g)
		if much <= 0.0:
			continue
		var over := _rng.randf() < OVER
		# (low down it is thick, high up there is little of it)
		var up := HIGH * _rng.randf() * _rng.randf()
		var thick := (OVER_THICK if over else THICK) * (THICK_NIGHT / THICK if _night else 1.0) * much * (1.0 - 0.5 * up / HIGH)
		(above if over else under).cloud(at - Vector2(0.0, up), _rng.randf_range(SIZE.x, SIZE.y), thick, LIFE, 0.5 * _rng.randf())
	var sun := _sun()
	if glints == null or sun <= 0.02:
		return
	for k in mini(_times(few / MEN_A_FLASH * sun * (1.0 if walks else STILL)), MOST):
		var g := _one(_rng.randi() % n, false)
		if g == Vector2.INF or _rng.randf() >= share(line - g.x):
			continue
		var at := Iso.ground_to_screen(g) - Vector2(_rng.randf_range(-4.0, 4.0), (RIDER if rider else HEAD) + _rng.randf_range(-3.0, 3.0))
		if see.has_point(at):
			glints.flash(at, 0.5 * _rng.randf(), 1.0 if _rng.randf() < 0.3 else 0.0)


## Where man `i` of the squad told last stands (its figures first, then its ranks); INF if he is not to be seen. With `beyond`, one who is still on his way to the map's edge counts as if he stood
## on it: his dust is seen before he is.
func _one(i: int, beyond: bool) -> Vector2:
	if i < _roster.size():
		var p: Variant = _roster[i]
		return p.ground_pos if is_instance_valid(p) and p.is_alive() else Vector2.INF
	i -= _roster.size()
	if i >= _ranks.pos.size() or not _ranks.is_living(i):
		return Vector2.INF
	var at := _ranks.pos[i]
	if at.x >= _ranks.veil_x:
		return at
	return Vector2(_ranks.veil_x + 0.6 * _rng.randf(), at.y) if beyond and _ranks.veil_x - at.x < AHEAD else Vector2.INF


## A whole number that is `x` on average.
func _times(x: float) -> int:
	return int(x) + int(_rng.randf() < x - floorf(x))
