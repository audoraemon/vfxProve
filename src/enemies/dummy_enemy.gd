class_name DummyEnemy
extends Node2D
const BPFdummy_enemy := preload("res://src/core/bench_prof.gd")
const BPX9 := preload("res://src/core/bench_prof.gd")
## Placeholder sci-fi trooper. Simulates in ground units, draws itself as pixel art.
## Death reads differently per damage type: blasts throw and char, gravity stretches into the core,
## lasers cut the body apart into embers.

enum State { WANDER, KNOCKBACK, PULLED, DEAD }
enum Look { TROOPER, ORC }

const WALK_SPEED := 0.6
## Close enough to its target to count as there.
const ARRIVE := 0.05
const KNOCK_DECAY := 8.0
const MIN_PULL_DIST := 0.15
const DEATH_FADE := 1.6
## How long one killed by a Death Mark, or by one of Decree's laws, lies where it fell before it fades, for the town to
## find (and for Death's powers to use: Remains).
const BODY_HOLD := 20.0
## The kinds of death whose body lies BODY_HOLD before it fades: the Death Mark's; and Decree's, whose dead are left
## whole -- choked (Breathing Is Prohibited), struck by the Sealed Verdict, killed by the bond (Bound in Law), crushed by
## the Closing Cage or the fold of Erasing Distance. Each is a whole body (Remains.BODY_KINDS).
const HELD_KINDS: Array[StringName] = [&"deathmark", &"choke", &"verdict", &"bound", &"crushed"]
## How often a unit re-reads the light around it. Pixel art tints in steps anyway, and with 160 people this
## sampling was the biggest thing left in the crowd's frame.
const LIGHT_HZ := 20.0
## How strongly the light of torches and effects shows on a unit.
const LIGHT_GAIN := 2.5
## Lamplight on a figure is eased from LIGHT_KNEE toward LIGHT_TOP (its brightest channel, the hue kept), and only LIGHT_HUE of the lamp's own colour is laid on:
## past that a face or a robe under a lamp burned out to flat yellow-white.
const LIGHT_KNEE := 1.05
const LIGHT_TOP := 1.3
const LIGHT_HUE := 0.6
## False: the light as it was, unlimited (for before-and-after pictures).
static var light_limited := true
const BenchProf := preload("res://src/core/bench_prof.gd")


const COL_SHADOW := Color(0, 0, 0, 0.4)
const COL_DARK := Color("1c1f2a")
const COL_ARMOR := Color("4b5566")
const COL_ARMOR_HI := Color("75839a")
const COL_HELMET := Color("333a48")
const COL_VISOR := Color("ff4a2a")
const COL_CHAR := Color("16100e")
const COL_EMBER := Color("ff8a2a")
const COL_HOT := Color("ffd27a")
const COL_VOID := Color("b98cff")
const COL_ICE := Color("b8e6ff")
const COL_ICE_DEEP := Color("5aa0e8")
const COL_ICE_HI := Color("f4fcff")
## Gone through a door of stars (The Far Gate, kind gone): the starlight it fades into, and how long the figure takes.
const COL_STAR := Color("e4eaff")
const GONE_FADE := 0.7
## The light one gone (kind gone) fades into: starlight (COL_STAR) unless the power that takes it sets its own before the
## kill (Heaven's Door: white-gold).
var gone_light := COL_STAR
## Orc horde skin: dark iron armor, red cloth, green skin.
const ORC_DARK := Color("1e1a1c")
const ORC_ARMOR := Color("4a3f3e")
const ORC_ARMOR_HI := Color("75625a")
const ORC_CLOTH := Color("9a2420")
const ORC_SKIN := Color("5f7a3a")
const ORC_EYE := Color("ffd23a")
const ORC_HORN := Color("c8b89a")
const ORC_BLADE := Color("8c929c")
const ORC_HAFT := Color("5a4a3a")

var ground_pos := Vector2.ZERO
var state := State.WANDER
var bounds := Rect2(-50, -50, 100, 100)
var rng := RandomNumberGenerator.new()
## Optional: effect lights tint the trooper; blocked(ground_pos) -> bool keeps walkers out of buildings.
var lights: LightField
var blocked: Callable
## The field `blocked` asks, when there is one: called directly, the walk's check skips a Callable per step.
var block_env: EnvironmentField
var look := Look.TROOPER
## Height in px a pulled enemy is hoisted to (a tornado carries them up its funnel).
var lift_target := 3.0
## Ground units per second while wandering; a brain raises it to run (Person's flee speed).
var walk_speed := WALK_SPEED
## How far from a building's footprint a step keeps (_step_blocked(), through block_env): a body's margin. A brain may
## drop it to 0.0 a moment (Person's stuck watchdog): footprints only, it may brush a wall but never walk into one.
const STEP_MARGIN := 0.15
var step_margin := STEP_MARGIN

var _velocity := Vector2.ZERO
var _target := Vector2.ZERO
var _idle := 0.0
var _flash := 0.0
var _anim := 0.0
var _dead_time := 0.0
var _lift := 0.0
## Standing on a raised deck (the Trial's platform, t2review D): the body is drawn this many px higher, its feet unmoved.
var deck_h := 0.0
var _facing := 1
var _kind := &""
## Screen-space death motion.
var _fly := Vector2.ZERO
var _fly_vel := Vector2.ZERO
var _alt := 0.0
var _valt := 0.0
var _rot := 0.0
var _spin := 0.0
var _char := 0.0
var _toward := Vector2.ZERO
var _embers: Array[Vector3] = []
var _frozen := 0.0
## Called with this enemy when its ice runs out (e.g. to burst it).
var _on_thaw := Callable()
## Ice shards for the shatter death: x, y position; z, w velocity.
var _shards: Array[Vector4] = []
## Last drawn art signature; -1 forces the first draw.
var _drawn_art := -1
## A signature no drawing has: the unit redraws on its next frame in view.
const UNDRAWN := -0x7fffffffffffffff
## The top of a grown body's head, world px above its feet (the people sprites: 17-19 for citizens, 20-21 for soldiers).
const TAG_HEAD := 18.0
## Screen pixels added to this unit's y-sort key without moving where it is drawn. Zero except for the town's
## people, who use it to sort in front of a long building they stand in front of (Person.sort_bias_for).
var sort_bias := 0.0
## Where drawing starts relative to the node: the sort bias drawn back out, so the body stays on its feet.
var _draw_origin := Vector2.ZERO
## Town Talk: pixels the unit is drawn aside from where it stands, so two on one spot are seen side by side. Drawing
## only; _sync_position() adds it.
var draw_shift := Vector2.ZERO
## Elbow room (ElbowRoom): pixels the whole unit, its place in the draw order with it, is moved aside on the screen so that nobody is
## drawn on top of another. Drawing only, set by ElbowRoom alone; zero in every run nobody watches.
var elbow := Vector2.ZERO
## Where he would be drawn without it (his own draw-order bias in it): what the rules may ask, for they must not know of elbow room.
var stand_px := Vector2.ZERO
var stand_bias := 0.0
## Seconds until the next light reading; spread across units so they do not all sample on the same frame.
var _light_in := 0.0


## People (enemies, citizens, soldiers) are drawn with nearest filtering so their pixel art stays sharp in a hosted world,
## whose viewport defaults to linear (WorldView: the rest of the world may soften). Drawing only: the simulation never reads it.
func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	_light_in = float(get_instance_id() % 16) / (LIGHT_HZ * 16.0)
	_pick_target()
	_sync_position()


func _process(delta: float) -> void:
	var t__ := BPX9.begin()
	_process__raw(delta)
	BPX9.add(&"p:dummy_enemy", t__)


func _process__raw(delta: float) -> void:
	tick(delta)
	_refresh(delta)


## After a tick: the light on the unit, and a redraw if what it shows changed.
func _refresh(delta: float) -> void:
	var t__ := BPFdummy_enemy.begin()
	_refresh__dummy_enemy(delta)
	BPFdummy_enemy.add(&"f:dummy_enemy._refresh", t__)
	BPFdummy_enemy.count(&"nf:dummy_enemy._refresh")


func _refresh__dummy_enemy(delta: float) -> void:
	if not _in_view():
		# Nobody sees the light on it or its stride: read the light and redraw the moment it comes into view.
		_light_in = 0.0
		_drawn_art = UNDRAWN
		return
	_light_in -= delta
	if lights != null and _light_in <= 0.0:
		_light_in = 1.0 / LIGHT_HZ
		take_light()
	# Pixel art changes a few times a second, not every frame: redraw only when something visible moved.
	var sig := _art_signature()
	if sig != _drawn_art:
		_drawn_art = sig
		queue_redraw()


## The light where it stands, taken now.
func take_light() -> void:
	var t__ := BPFdummy_enemy.begin()
	take_light__dummy_enemy()
	BPFdummy_enemy.add(&"f:dummy_enemy.take_light", t__)
	BPFdummy_enemy.count(&"nf:dummy_enemy.take_light")


func take_light__dummy_enemy() -> void:
	var l := lights.sample(ground_pos)
	var amb := lights.ambient
	var t := lights.tint
	modulate = Color(lit(l, amb, t), modulate.a)


## The colour a figure is multiplied by under the light `l` (LightField.sample()), the world's ambient `amb` and its tint `t`.
static func lit(l: Color, amb: float, t: Color) -> Color:
	var c := Color((amb + l.r * LIGHT_GAIN) * t.r, (amb + l.g * LIGHT_GAIN) * t.g, (amb + l.b * LIGHT_GAIN) * t.b)
	var top := maxf(c.r, maxf(c.g, c.b))
	if not light_limited or top <= LIGHT_KNEE:
		return c
	var room := LIGHT_TOP - LIGHT_KNEE
	var eased := LIGHT_KNEE + room * (1.0 - exp(-(top - LIGHT_KNEE) / room))
	var own := Color(t.r, t.g, t.b) * (eased / maxf(t.r, maxf(t.g, t.b)))
	return Color(own.lerp(c * (eased / top), LIGHT_HUE), 1.0)


## Whether anyone can see the unit: always, unless a subclass knows what the camera shows (Person.view).
func _in_view() -> bool:
	return true


## Everything the unit's drawing depends on, quantized to what a pixel can show. Equal signatures draw
## identically, so the frame can be skipped. `modulate` is deliberately absent: the renderer applies it
## without a redraw.
func _art_signature() -> int:
	if state == State.DEAD:
		# Death animations move every frame; let them redraw.
		return int(_dead_time * 1000.0) + 1
	var walk := int(_anim * _walk_rate()) % 2
	# Folded with multiplies rather than hash([...]), which would allocate an array every frame per unit.
	var sig := walk * 2 + (1 if _facing > 0 else 0)
	# A hoisted body tumbles with _anim, so the angle itself has to count; eight steps per radian reads smooth.
	sig = sig * 1024 + (int(_anim * 1.4 * 8.0) % 1024 if _lift > 8.0 else 0)
	# Rounded exactly like the draw site, or the body sits a pixel stale while _lift eases.
	sig = sig * 97 + int(round(_lift + deck_h))
	sig = sig * 97 + int(_frozen * 8.0)
	sig = sig * 97 + int(_flash * 40.0)
	sig = sig * 97 + int(state)
	# Where the body is drawn from moves with the sort bias; a stale draw would sit that far off its feet.
	sig = sig * 131 + int(_draw_origin.y) + 64
	return sig * 7 + _pose_signature()


## What a subclass draws differently that the signature above cannot see (a person running or stumbling).
func _pose_signature() -> int:
	return 0


## Leg steps per unit of _anim. A person running steps faster (Task 4); the signature samples the same rate,
## or a redraw would only happen on the slower cycle and the legs would stutter.
func _walk_rate() -> float:
	return 5.0 if look == Look.ORC else 6.0


func tick(delta: float) -> void:
	var t__ := BPFdummy_enemy.begin()
	tick__dummy_enemy(delta)
	BPFdummy_enemy.add(&"f:dummy_enemy.tick", t__)
	BPFdummy_enemy.count(&"nf:dummy_enemy.tick")


func tick__dummy_enemy(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
	if _frozen > 0.0 and state != State.DEAD:
		_frozen = maxf(_frozen - delta, 0.0)
		_sync_position()
		if _frozen <= 0.0 and _on_thaw.is_valid():
			var cb := _on_thaw
			_on_thaw = Callable()
			cb.call(self)
		return
	match state:
		State.WANDER:
			_anim += delta
			if _idle > 0.0:
				_idle -= delta
			else:
				var to := _target - ground_pos
				var reach := to.length()
				if reach < ARRIVE:
					_idle = rng.randf_range(0.3, 1.6)
					_pick_target()
				else:
					var span := walk_speed * delta
					# In a city with the rule (CityDef.long_steps(): the capital's) a step that would overshoot the
					# target by ARRIVE or more lands on it instead: stepping past by that much each way, a walker rocks
					# about its target for ever (a long step: an off-screen person at 30 fps steps a tenth of a second
					# at once). Aldermere's walkers never had the rule, so they walk as in v0.11 whatever the frame time.
					if _long_steps():
						_move(to if span - reach >= ARRIVE else to.normalized() * walk_speed * delta, to)
					else:
						_move(to.normalized() * walk_speed * delta)
		State.KNOCKBACK:
			_move(_velocity * delta)
			_velocity = _velocity.move_toward(Vector2.ZERO, KNOCK_DECAY * delta)
			if _velocity == Vector2.ZERO:
				state = State.WANDER
				_pick_target()
		State.PULLED:
			_anim += delta * 3.0
			_lift = move_toward(_lift, lift_target, maxf(12.0, lift_target * 3.0) * delta)
		State.DEAD:
			_tick_death(delta)
	if _lift != 0.0 and state != State.PULLED:
		_lift = move_toward(_lift, 0.0, 20.0 * delta)
	_sync_position()


func _tick_death(delta: float) -> void:
	_dead_time += delta
	match _kind:
		&"nova", &"orbital", &"lightning", &"cinder", &"stone", &"water", &"wind":
			_fly += _fly_vel * delta
			_fly_vel *= maxf(1.0 - (0.6 if _alt > 0.0 else 6.0) * delta, 0.0)
			_valt -= 520.0 * delta
			_alt = maxf(_alt + _valt * delta, 0.0)
			if _alt > 0.0:
				_rot += _spin * delta
			else:
				_rot = lerp_angle(_rot, PI * 0.5 * signf(_spin), minf(12.0 * delta, 1.0))
			if _kind != &"stone" and _kind != &"water" and _kind != &"wind":
				_char = minf(_char + delta * 3.5, 1.0)
		&"fire":
			_char = minf(_char + delta * 2.2, 1.0)
			for i in _embers.size():
				var e := _embers[i]
				_embers[i] = Vector3(e.x + sin(_dead_time * 9.0 + i) * 6.0 * delta, e.y - 22.0 * delta, e.z - delta * 0.8)
		&"gravity":
			_char = minf(_char + delta * 6.0, 1.0)
		&"ice":
			for i in _shards.size():
				var s := _shards[i]
				_shards[i] = Vector4(s.x + s.z * delta, s.y + s.w * delta, s.z * 0.96, s.w + 260.0 * delta)
		&"laser":
			_fly += Vector2(_facing * 10.0, 6.0) * delta * clampf(0.4 - _dead_time, 0.0, 0.4) * 10.0
			for i in _embers.size():
				var e := _embers[i]
				_embers[i] = Vector3(e.x + sin(_dead_time * 9.0 + i) * 6.0 * delta, e.y - 18.0 * delta, e.z - delta)
		&"solaris":
			# Ash drawn up the pillar, faster the higher it gets.
			for i in _embers.size():
				var e := _embers[i]
				_embers[i] = Vector3(e.x + sin(_dead_time * 11.0 + i) * 8.0 * delta, e.y - (40.0 + 160.0 * _dead_time) * delta,
					e.z - delta * 1.1)
		&"pit":
			_char = minf(_char + delta * 0.9, 1.0)
		&"gone":
			_char = minf(_char + delta / GONE_FADE, 1.0)
			for i in _embers.size():
				var e := _embers[i]
				_embers[i] = Vector3(e.x + sin(_dead_time * 5.0 + i) * 5.0 * delta, e.y - 14.0 * delta, e.z - delta * 0.9)
		_:
			pass
	var fade_start := 0.25 if _kind == &"gravity" else (0.35 if _kind == &"ice" else (1.0 if _kind == &"pit" else 0.6))
	# The marked, and the law's dead, lie there a while first.
	var hold := BODY_HOLD if HELD_KINDS.has(_kind) else 0.0
	modulate.a = clampf(1.0 - (_dead_time - hold - fade_start) / (DEATH_FADE - fade_start), 0.0, 1.0)
	if _kind == &"gravity" and _dead_time > 0.3:
		modulate.a = 0.0
	if _dead_time >= DEATH_FADE + hold and is_inside_tree():
		queue_free()


## Encase in ice for `seconds`: no walking, pull or knockback until it thaws.
func freeze(seconds: float, on_thaw := Callable()) -> void:
	if state == State.DEAD:
		return
	if on_thaw.is_valid():
		_on_thaw = on_thaw
	if state == State.PULLED or state == State.KNOCKBACK:
		state = State.WANDER
	_velocity = Vector2.ZERO
	_frozen = maxf(_frozen, seconds)


func is_frozen() -> bool:
	return _frozen > 0.0 and state != State.DEAD


func knock(v: Vector2) -> void:
	if state == State.DEAD or is_frozen():
		return
	state = State.KNOCKBACK
	_velocity = v


func pull_step(center: Vector2, strength: float, swirl: float, delta: float) -> void:
	if state == State.DEAD or is_frozen():
		return
	state = State.PULLED
	var to := center - ground_pos
	var d := to.length()
	if d <= MIN_PULL_DIST:
		return
	var dir := to / d
	var speed := strength * (0.5 + 0.5 * clampf(1.0 - d / 5.0, 0.0, 1.0))
	var tangential := dir.orthogonal() * swirl * strength * 0.5 * clampf(d / 2.0, 0.0, 1.0)
	var step := (dir * speed + tangential) * delta
	ground_pos += step.limit_length(d - MIN_PULL_DIST)


func release() -> void:
	if state == State.PULLED:
		state = State.WANDER
		lift_target = 3.0
		_pick_target()


## source: ground position the damage came from (INF = none).
func die(kind: StringName, source := Vector2.INF) -> void:
	_frozen = 0.0
	state = State.DEAD
	_kind = kind
	_flash = 0.1
	_dead_time = 0.0
	var away := Vector2.RIGHT.rotated(rng.randf() * TAU)
	if source != Vector2.INF and ground_pos.distance_to(source) > 0.01:
		away = (Iso.ground_to_screen(ground_pos) - Iso.ground_to_screen(source)).normalized()
	match kind:
		&"nova", &"orbital":
			var power := 1.0 if kind == &"nova" else 0.7
			_fly_vel = away * rng.randf_range(60.0, 150.0) * power
			_valt = rng.randf_range(90.0, 190.0) * power
			_alt = 1.0
			_spin = rng.randf_range(8.0, 16.0) * (1.0 if away.x >= 0.0 else -1.0)
		&"lightning", &"cinder", &"stone", &"water", &"wind":
			# power, lift, spin per type: wind flings high and spins, water sweeps along the ground.
			var cfg: Array = {&"lightning": [0.6, 0.8, 1.0], &"cinder": [0.8, 1.0, 1.0], &"stone": [0.9, 0.9, 0.7],
				&"water": [1.3, 0.35, 0.6], &"wind": [0.7, 2.2, 2.2]}[kind]
			_fly_vel = away * rng.randf_range(60.0, 150.0) * cfg[0]
			_valt = rng.randf_range(90.0, 190.0) * cfg[1]
			# Enemies already hoisted (tornado) launch from where they are.
			_alt = maxf(1.0, _lift)
			_spin = rng.randf_range(8.0, 16.0) * cfg[2] * (1.0 if away.x >= 0.0 else -1.0)
			if kind == &"lightning":
				_flash = 0.18
		&"fire":
			_flash = 0.05
			for i in 14:
				_embers.append(Vector3(rng.randf_range(-5, 5), rng.randf_range(-15, -2), rng.randf_range(0.5, 1.3)))
		&"gravity":
			_toward = -away
		&"ice":
			_flash = 0.05
			for i in 14:
				var a := rng.randf() * TAU
				var sp := rng.randf_range(20.0, 75.0)
				_shards.append(Vector4(rng.randf_range(-4, 4), rng.randf_range(-14, -2), cos(a) * sp, sin(a) * sp * 0.6 - 60.0))
		&"laser":
			_flash = 0.06
			for i in 10:
				_embers.append(Vector3(rng.randf_range(-4, 4), rng.randf_range(-12, -2), rng.randf_range(0.4, 1.0)))
		&"solaris":
			_flash = 0.14
			for i in 16:
				_embers.append(Vector3(rng.randf_range(-4, 4), rng.randf_range(-15, -1), rng.randf_range(0.5, 1.2)))
		&"gone":
			# No body: the figure pales into starlight where it stands, and the light drifts up off it.
			for i in 12:
				_embers.append(Vector3(rng.randf_range(-4, 4), rng.randf_range(-16, -1), rng.randf_range(0.5, 1.2)))
		&"choke", &"verdict":
			# No blow lands (Breathing Is Prohibited; the Sealed Verdict): no flash, only the quiet collapse every plain death has.
			_flash = 0.0
		&"pit":
			# Drawn down toward the hole's middle (the source) as it falls, up to a body's reach away.
			_fly = Vector2.ZERO
			if source != Vector2.INF:
				_fly = (Iso.ground_to_screen(source) - Iso.ground_to_screen(ground_pos)).limit_length(26.0)
			_spin = rng.randf_range(2.0, 4.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	# Those thrown stay in the draw order; so does one falling into the pit, which is drawn over the hole (SolarisPit).
	# So is one gone through a door of stars: it fades on its feet at the threshold, in front of the door or behind it.
	z_index = 0 if kind in [&"nova", &"orbital", &"lightning", &"cinder", &"stone", &"water", &"wind", &"pit", &"gone"] else -1


func is_alive() -> bool:
	return state != State.DEAD


## How far above its feet the top of its head is drawn, in world px, standing (a map tag sits just over it: tag_top()).
func tag_head() -> float:
	return TAG_HEAD


## The top of its head as drawn, in its canvas's (the world's) coordinates: the drawn feet (position and the sort bias drawn back out)
## raised by tag_head() and by how far a power has lifted the body (2026-11-17 tag fix). Drawing only.
func tag_top() -> Vector2:
	return get_global_transform() * (_draw_origin - Vector2(0.0, tag_head() + roundf(_lift + deck_h)))


## The player can see its body (2026-11-17 tag fix): visible and not faded out. A map tag shows only while this holds. A body out of the
## tree (a model world the tests build, with no screen) counts as drawn, so its tags are what the director made.
func tag_drawn() -> bool:
	return not is_inside_tree() or (is_visible_in_tree() and modulate.a > 0.05)


func flash(seconds: float) -> void:
	_flash = maxf(_flash, seconds)


## Mirrorfold Passage: set down at `to` in mid-stride and none the wiser -- still walking the way it was. False when
## `to` is no ground to stand on, and it stays where it is.
func fold(to: Vector2) -> bool:
	if state == State.DEAD or (block_env != null and block_env.blocked(to)):
		return false
	_target += to - ground_pos
	ground_pos = to
	_sync_position()
	return true


## Space folded under it (The Folded Ward): set down at `to` -- ground its caller has found open -- and it walks on as
## though it had never moved, its step carried along with it (`walk_on`), or, with `walk_on` false, simply stopped there
## (its walk goes on from `to`). A throw flies on from `to`. False when it is dead or frozen, and it stays where it is.
func wrap_to(to: Vector2, walk_on := true) -> bool:
	if state == State.DEAD or is_frozen():
		return false
	if walk_on:
		_target += to - ground_pos
	ground_pos = to
	_sync_position()
	return true


## Where it means to be (Person: its goal, or its anchor): a plain unit, the spot it walks to.
func bound_for() -> Vector2:
	return _target


## Turned away from a place `r` for `seconds` (Person.hold_off()). A plain unit knows no place to be held off: false.
func hold_off(_r: Rect2, _seconds: float, _heading: Vector2, _walk_away: float, _path_too := false) -> bool:
	return false


## Let in again (Person.end_hold_off()): nothing for a plain unit.
func end_hold_off() -> void:
	pass


## Whether the active city lands long steps (CityDef.long_steps()), read again whenever the city changes.
static var _long_of: CityDef
static var _long_rule := false


static func _long_steps() -> bool:
	if City.active != _long_of:
		_long_of = City.current()
		_long_rule = _long_of.long_steps()
	return _long_rule


## `to`, when walking to a target in a city with long steps: how far off it is (a slide stops on its line, see below).
func _move(step: Vector2, to := Vector2.INF) -> void:
	var t__ := BPFdummy_enemy.begin()
	_move__dummy_enemy(step, to)
	BPFdummy_enemy.add(&"f:dummy_enemy._move", t__)
	BPFdummy_enemy.count(&"nf:dummy_enemy._move")


func _move__dummy_enemy(step: Vector2, to := Vector2.INF) -> void:
	if absf(step.x - step.y) > 0.0001:
		_facing = 1 if step.x - step.y > 0.0 else -1
	var hit := _step_blocked(step)
	if hit and to != Vector2.INF and to.length() <= step.length() and not _step_blocked(to):
		# (god T1R follow-up) A step past a target it could stand on, with the overshoot in a margin: it stops on the target. Sliding
		# instead, a step shorter than the long-step rule below (under twice ARRIVE) rocked to and fro across the target for ever
		# (the Capital's Tax deputy, seed 2). Only the capital's walkers pass `to`.
		ground_pos = (ground_pos + to).clamp(bounds.position, bounds.end)
		return
	if hit:
		# Slide along what is in the way: a path's diagonal can clip a building's corner margin (the walk grid only
		# looks at cell centres), and without sliding a walker pinned there never moves again.
		# The full step's length along each axis the step leans, the larger lean first: a walker grazing a margin's
		# edge has almost nothing to spare on one axis and would inch along it for ever.
		var span := step.length()
		var axes := [Vector2(signf(step.x) * span, 0.0), Vector2(0.0, signf(step.y) * span)]
		if to != Vector2.INF and span >= ARRIVE * 2.0:
			# A long step (an off-screen person at 30 fps steps a tenth of a second at once) slid to and fro across
			# the line of a target it could not reach for the margin in the way, never running out of slide to fall
			# through to the next target below. A slide that would carry it past that line by ARRIVE or more stops on
			# it. Only a step of twice ARRIVE (0.1) or more can do that both ways; shorter ones slide as they always
			# did. Only the capital's walkers pass `to` (Aldermere's never do).
			if span - absf(to.x) >= ARRIVE:
				axes[0] = Vector2(to.x, 0.0)
			if span - absf(to.y) >= ARRIVE:
				axes[1] = Vector2(0.0, to.y)
		if absf(step.y) > absf(step.x):
			axes.reverse()
		for along: Vector2 in axes:
			if along.length_squared() > 0.0 and not _step_blocked(along):
				ground_pos = (ground_pos + along).clamp(bounds.position, bounds.end)
				return
	if hit:
		_velocity = Vector2.ZERO
		_idle = rng.randf_range(0.1, 0.5)
		_pick_target()
		return
	ground_pos += step
	ground_pos = ground_pos.clamp(bounds.position, bounds.end)


## Whether a step would take it into a building's margin. One already inside a margin (put there by a spawn, a
## shove, a building going up) may step anyway: its path runs through walkable cells and out.
func _step_blocked(step: Vector2) -> bool:
	if block_env != null:
		return block_env.blocked(ground_pos + step, step_margin) and not block_env.blocked(ground_pos, step_margin)
	return blocked.is_valid() and blocked.call(ground_pos + step) and not blocked.call(ground_pos)


func _pick_target() -> void:
	var offset := Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5))
	_target = (ground_pos + offset).clamp(bounds.position, bounds.end)


## Where its feet are drawn, in world pixels: what a mark on it, a puff at its feet or a line to it is drawn at.
func foot_px() -> Vector2:
	return Iso.ground_to_screen(ground_pos) + elbow


## The ground point its feet are drawn at: what the player sees and points at.
func seen_ground() -> Vector2:
	return ground_pos if elbow == Vector2.ZERO else ground_pos + Iso.screen_to_ground(elbow)


func _sync_position() -> void:
	var t__ := BPFdummy_enemy.begin()
	_sync_position__dummy_enemy()
	BPFdummy_enemy.add(&"f:dummy_enemy._sync_position", t__)
	BPFdummy_enemy.count(&"nf:dummy_enemy._sync_position")


func _sync_position__dummy_enemy() -> void:
	# (Everybody, every tick: Iso.ground_to_screen(), foot_px() and _sync_drawn() written out, the same sums.)
	var feet := Vector2((ground_pos.x - ground_pos.y) * 32.0, (ground_pos.x + ground_pos.y) * 16.0)
	stand_px = feet.round() + Vector2(0.0, roundf(stand_bias))
	var bias := roundf(sort_bias)
	var at := (feet + elbow).round() + Vector2(0.0, bias)
	if at != position:
		position = at
	_draw_origin = Vector2(0.0, -bias) + draw_shift


## Only where he is drawn (ElbowRoom moved him): the rules hear nothing of it.
func _sync_drawn() -> void:
	var bias := roundf(sort_bias)
	var at := foot_px().round() + Vector2(0.0, bias)
	# Setting position always re-sends the node's transform to the renderer, even unchanged; most units stand
	# still most frames.
	if at != position:
		position = at
	_draw_origin = Vector2(0.0, -bias) + draw_shift


func _tint(c: Color) -> Color:
	if _flash > 0.0:
		if _kind == &"lightning" and int(_flash * 40.0) % 2 == 0:
			return Color("5aa8ff")
		return Color.WHITE
	if is_frozen():
		# Colors wash to pale ice; in the last second before thawing the original shows through.
		var k := clampf(_frozen, 0.0, 1.0)
		return c.lerp(COL_ICE_DEEP.lerp(COL_ICE, clampf(c.get_luminance() * 1.6, 0.0, 1.0)), 0.75 * k)
	if _kind == &"gravity" and state == State.DEAD:
		return c.lerp(COL_VOID, _char * 0.8)
	if _kind == &"gone" and state == State.DEAD:
		return c.lerp(gone_light, _char * 0.9)
	return c.lerp(COL_CHAR, _char * 0.85)


## The unit's ground shadow; a subclass drawn from a texture draws it from the same one (Person and the people atlas),
## so the shadow does not cost the crowd its shared draw batch.
func _draw_shadow(r: Rect2, c: Color) -> void:
	draw_rect(r, c)


func _px(x: int, y: int, w: int, h: int, c: Color) -> void:
	if w < 0:
		x += w
		w = -w
	draw_rect(Rect2(x, y, w, h), _tint(c))


func _draw() -> void:
	var t__ := BPX9.begin()
	_draw__raw()
	BPX9.add(&"d:dummy_enemy", t__)
	BPX9.count(&"nd:dummy_enemy")


func _draw__raw() -> void:
	if BenchProf.on:
		var t0 := BenchProf.begin()
		_draw_all()
		BenchProf.add(&"people_draw", t0)
		BenchProf.count(&"people_drawn")
		return
	_draw_all()


func _draw_all() -> void:
	draw_set_transform(_draw_origin)
	if state == State.DEAD:
		match _kind:
			&"nova", &"orbital", &"lightning", &"cinder", &"stone", &"water", &"wind":
				_draw_thrown()
			&"fire":
				_draw_burn()
			&"gravity":
				_draw_stretched()
			&"laser":
				_draw_cut()
			&"ice":
				_draw_shatter()
			&"solaris":
				_draw_ashed()
			&"pit":
				_draw_fallen()
			&"gone":
				_draw_gone()
			_:
				_draw_corpse()
		return
	if _lift > 8.0:
		# Hoisted and tumbling.
		_draw_shadow(Rect2(-4, -1, 9, 2), Color(0, 0, 0, 0.35 * clampf(1.0 - _lift / 80.0, 0.2, 1.0)))
		draw_set_transform(_draw_origin + Vector2(0, -_lift - 7.0).round(), _anim * 1.4)
		_draw_body(7, 0)
		draw_set_transform(_draw_origin)
		return
	_draw_shadow(Rect2(-4, -1 - roundf(deck_h), 9, 2), COL_SHADOW)  # (a figure on a raised deck or the wall walk casts his shadow up there, not on the ground below)
	_draw_body(-int(round(_lift + deck_h)), 0)
	if is_frozen():
		_draw_ice_shell()


## bottom_clip: skip rows below this offset from feet (0 = whole body). Used for the laser cut.
func _draw_body(lift: int, top_only: int) -> void:
	if look == Look.ORC:
		_draw_orc(lift, top_only)
		return
	var step := int(_anim * _walk_rate()) % 2 if state != State.DEAD and not is_frozen() else 0
	var f := _facing
	if top_only == 0:
		_px(-3, -5 + lift, 2, 5 - step, COL_DARK)
		_px(1, -5 + lift, 2, 4 + step, COL_DARK)
	_px(-4, -11 + lift, 8, 6, COL_ARMOR)
	_px(-4, -11 + lift, 8, 1, COL_ARMOR_HI)
	_px(-5, -11 + lift, 1, 3, COL_HELMET)
	_px(4, -11 + lift, 1, 3, COL_HELMET)
	_px(-3, -15 + lift, 6, 4, COL_HELMET)
	_px(-3, -15 + lift, 6, 1, COL_ARMOR_HI)
	if state != State.DEAD or _char < 0.5:
		_px(-1 if f > 0 else -2, -13 + lift, 3, 1, COL_VISOR)
	_px(2 * f, -8 + lift, 5 * f, 1, COL_DARK)


func _draw_thrown() -> void:
	var shadow_a := 0.35 * clampf(1.0 - _alt / 60.0, 0.2, 1.0)
	_draw_shadow(Rect2(_fly.round() + Vector2(-4, -1), Vector2(9, 2)), Color(0, 0, 0, shadow_a))
	var center := (_fly + Vector2(0, -_alt - 7.0)).round()
	draw_set_transform(_draw_origin + center, _rot)
	_draw_body(7, 0)
	# Smouldering while charred.
	if _char > 0.4 and _dead_time < 1.1:
		var ember := COL_EMBER
		ember.a = 1.0 - _dead_time / 1.1
		draw_rect(Rect2(-2, -4, 1, 1), ember)
		draw_rect(Rect2(1, 0, 1, 1), COL_HOT if _dead_time < 0.4 else ember)
		draw_rect(Rect2(-3, 2, 1, 1), ember)
	draw_set_transform(_draw_origin)


## Spaghettified: squeezed thin and dragged toward the singularity, then gone.
func _draw_stretched() -> void:
	var k := clampf(_dead_time / 0.3, 0.0, 1.0)
	var pull := _toward * 26.0 * k * k
	var squash := lerpf(1.0, 0.25, k)
	draw_set_transform(_draw_origin + pull.round(), _toward.angle() + PI * 0.5, Vector2(squash, 1.0 + 1.8 * k))
	_draw_body(0, 0)
	draw_set_transform(_draw_origin)


## Cut by the laser: legs drop, torso slides off along a glowing cut, then burns away into embers.
func _draw_cut() -> void:
	var burn := clampf(_dead_time / 0.8, 0.0, 1.0)
	if burn < 1.0:
		# Legs stay put.
		_px(-3, -5, 2, 5, COL_DARK)
		_px(1, -5, 2, 5, COL_DARK)
		draw_set_transform(_draw_origin + _fly.round())
		_draw_body(0, 1)
		draw_set_transform(_draw_origin)
		# Molten cut line.
		var cut := COL_HOT if _dead_time < 0.25 else COL_EMBER
		cut.a = 1.0 - burn
		draw_rect(Rect2(Vector2(-4, -6) + _fly.round() * 0.5, Vector2(9, 1)), cut)
	for e in _embers:
		if e.z > 0.0:
			var c := COL_HOT if e.z > 0.6 else COL_EMBER
			c.a = clampf(e.z, 0.0, 1.0)
			draw_rect(Rect2(Vector2(e.x, e.y).round(), Vector2.ONE), c)


## Bulky orc raider: horned iron helm, red cloth, green arms, cleaver.
func _draw_orc(lift: int, top_only: int) -> void:
	var step := int(_anim * 5.0) % 2 if state != State.DEAD and not is_frozen() else 0
	var f := _facing
	if top_only == 0:
		_px(-4, -5 + lift, 3, 5 - step, ORC_DARK)
		_px(1, -5 + lift, 3, 4 + step, ORC_DARK)
	_px(-5, -12 + lift, 10, 7, ORC_ARMOR)
	_px(-5, -12 + lift, 10, 1, ORC_ARMOR_HI)
	_px(-3, -7 + lift, 6, 2, ORC_CLOTH)
	_px(-6, -11 + lift, 1, 4, ORC_SKIN)
	_px(5, -11 + lift, 1, 4, ORC_SKIN)
	_px(-3, -16 + lift, 6, 4, ORC_ARMOR)
	_px(-3, -16 + lift, 6, 1, ORC_ARMOR_HI)
	_px(-4, -18 + lift, 1, 3, ORC_HORN)
	_px(3, -18 + lift, 1, 3, ORC_HORN)
	if state != State.DEAD or _char < 0.5:
		_px(-1 if f > 0 else -2, -14 + lift, 3, 1, ORC_EYE)
	_px(5 * f, -13 + lift, 1, 6, ORC_HAFT)
	_px(5 * f + (1 if f > 0 else -2), -14 + lift, 2, 3, ORC_BLADE)


## Translucent ice block around the frozen body, with facet highlights and frost at the feet.
func _draw_ice_shell() -> void:
	var a := 0.55 * clampf(_frozen / 0.6, 0.0, 1.0)
	var body := PackedVector2Array([Vector2(-7, 1), Vector2(-8, -9), Vector2(-5, -20), Vector2(1, -22),
		Vector2(7, -17), Vector2(8, -6), Vector2(6, 1)])
	draw_colored_polygon(body, Color(COL_ICE.r, COL_ICE.g, COL_ICE.b, a * 0.55))
	var outline := body.duplicate()
	outline.append(body[0])
	draw_polyline(outline, Color(COL_ICE_HI, minf(a * 1.4, 1.0)), -1.0)
	draw_line(Vector2(-5, -19), Vector2(-6, -8), Color(COL_ICE_HI, minf(a * 1.6, 1.0)), -1.0)
	draw_line(Vector2(2, -21), Vector2(6, -16), Color(COL_ICE_HI, minf(a * 1.2, 1.0)), -1.0)
	draw_rect(Rect2(-9, -1, 18, 2), Color(COL_ICE_DEEP, a))
	if fmod(_frozen * 2.3 + float(rng.seed % 7), 1.6) < 0.1:
		draw_rect(Rect2(-5, -19, 1, 1), COL_ICE_HI)


func _draw_shatter() -> void:
	if _dead_time < 0.06:
		_draw_body(0, 0)
		return
	for s in _shards:
		if s.y < 0.0:
			draw_rect(Rect2(Vector2(s.x, s.y).round(), Vector2(2, 1)), COL_ICE_HI if int(absf(s.x) * 3.0) % 2 == 0 else COL_ICE)
		else:
			draw_rect(Rect2(Vector2(s.x, 0).round(), Vector2(1, 1)), COL_ICE_DEEP)


## Burned by dragon fire: blackens where it stands, crumbles to ash with rising embers.
func _draw_burn() -> void:
	var k := clampf((_dead_time - 0.5) / 0.8, 0.0, 1.0)
	if k < 1.0:
		draw_set_transform(_draw_origin + Vector2(0, roundf(k * 8.0)), 0.0, Vector2(1.0, 1.0 - k * 0.8))
		_draw_body(0, 0)
		draw_set_transform(_draw_origin)
	draw_rect(Rect2(-5, -2, 10, 2), COL_CHAR)
	for e in _embers:
		if e.z > 0.0:
			var c := COL_HOT if e.z > 0.8 else COL_EMBER
			c.a = clampf(e.z, 0.0, 1.0)
			draw_rect(Rect2(Vector2(e.x, e.y).round(), Vector2.ONE), c)


## Burned away by the Light of Solaris: a white shape drawn thin up the pillar, then only ash rising.
func _draw_ashed() -> void:
	var k := clampf(_dead_time / 0.22, 0.0, 1.0)
	if k < 1.0:
		draw_set_transform(_draw_origin + Vector2(0, -roundf(k * 10.0)), 0.0, Vector2(1.0 - k * 0.75, 1.0 + k * 1.6))
		_draw_body(0, 0)
		draw_set_transform(_draw_origin)
	for e in _embers:
		if e.z > 0.0:
			var c := COL_HOT if e.z > 0.7 else (COL_EMBER if e.z > 0.35 else COL_CHAR)
			c.a = clampf(e.z * 1.5, 0.0, 1.0)
			draw_rect(Rect2(Vector2(e.x, e.y).round(), Vector2.ONE), c)


## Gone through a door of stars (The Far Gate): no body. The figure stands as it was, pales into starlight and thins
## to nothing over GONE_FADE, and its light drifts up off it a moment longer.
func _draw_gone() -> void:
	var k := clampf(_dead_time / GONE_FADE, 0.0, 1.0)
	if k < 1.0:
		draw_set_transform(_draw_origin + Vector2(0, -roundf(k * 4.0)), 0.0, Vector2(1.0 - k * 0.7, 1.0 + k * 0.3))
		_draw_body(0, 0)
		draw_set_transform(_draw_origin)
	for e in _embers:
		if e.z > 0.0:
			draw_rect(Rect2(Vector2(e.x, e.y).round(), Vector2.ONE), Color(gone_light, clampf(e.z, 0.0, 1.0)))


## Fallen into the Light of Solaris's pit: the hole takes it. It is drawn in toward the hole's middle and down, turning
## over, and smaller and smaller the farther it falls -- ever darker, until it is a speck and then nothing.
func _draw_fallen() -> void:
	var k := clampf(_dead_time / 1.4, 0.0, 1.0)
	if k >= 1.0:
		return
	# Slow to go over the edge, then away ever faster: the depth is in the shrinking, not the drop.
	var fall := k * k
	var size := 1.0 - 0.95 * pow(k, 2.2)
	var at := _fly * minf(fall * 1.3, 1.0) + Vector2(0, 10.0 * fall)
	var turn := _spin * fall + 0.2 * sin(_dead_time * 18.0) * (1.0 - k)
	draw_set_transform(_draw_origin + at.round(), turn, Vector2.ONE * size)
	_draw_body(0, 0)
	draw_set_transform(_draw_origin)


func _draw_corpse() -> void:
	var c := Color.WHITE if _flash > 0.0 else COL_CHAR
	draw_rect(Rect2(-5, -2, 10, 2), c)
	draw_rect(Rect2(-3, -3, 5, 1), c)
