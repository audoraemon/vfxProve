class_name WarMoments
extends Node2D
## The Crusade's big moments and living feedback, seen (polish lane M; WarSound is the same moments heard): it answers the director's `cue(kind, at)` signal
## and the field's blows, and owns the two pooled drawing nodes (WarFx: sparks, dust, rings, motes; WarFlags: banners). Look and feel only: it reads the
## battle and never changes it, draws no number from the crowd, and the camera's shake, kick and hit-stop (everything that touches how the world is
## stepped) are used only when the run is real play (Impact.hitstop_enabled; a gate or routes run turns it off), so a replay's checksum cannot move.
##   - a wave's telegraph (`horn`): a dust plume from the camp for TELEGRAPH_SECONDS and a nudge of the view toward it;
##   - the Champion's entrance (`champion`): a short slow-down and a sting;
##   - a ram blow (`ram`) and the gate giving way (`gate_break`): a shake and a short hit-stop, the gate's dust;
##   - blades and arrows: sparks; a squad's rout (`rout`): its banner dropped; the god's cast (`cast`): the militia's cheer motes;
##   - a priest's ring: a chant pulse every PULSE_EVERY seconds;
##   - the ending (`win`, `lose`): the survivors raise the god's banner, or Halcyon's sun banner rises over the gate, and the view glides to it.

const TELEGRAPH_SECONDS := 8.0
const PULSE_EVERY := 5.0
## The nudge toward a wave, px, and the shake a ram blow and the gate's fall add (CameraShake trauma 0..1).
const NUDGE_PX := 26.0
const SHAKE_RAM := 0.42
const SHAKE_GATE := 0.9
## Crusade War 3 (CW3-7): the shake of a member of our line breaking (as a ram blow, real play only).
const SHAKE_LINE := 0.42
const STOP_RAM := Vector2(0.06, 0.05)
const STOP_GATE := Vector2(0.16, 0.04)
const STOP_CHAMPION := Vector2(1.0, 0.22)
## A blow's sparks come from one blow in this many (a melee of two hundred is a hail of them), and no clash is spawned off the screen.
const CLASH_EVERY := 3
const GLIDE_SECONDS := 1.6
## An arrow that comes down has the men within COVER_REACH hold their shields up, or duck, for about COVER_SECONDS. Who stands beside one is looked up every COVER_LOOK seconds for all that fell
## since (COVERS_A_LOOK at most): asked arrow by arrow, a volley cost more than drawing the men.
const COVER_REACH := 1.5
## An arrow that burns in an engine's wood burns this high over the ground, px.
const IN_WOOD := 14.0
const COVER_SECONDS := 1.5
const COVER_LOOK := 0.12
const COVERS_A_LOOK := 8
## A god's power that lands frightens men at so many places at once at most; who stands out of the ranks ducks this far beyond its reach, for so long.
const FEARS_AT_ONCE := 6
const FEAR_DUCKS := 4.0
const FEAR_SECONDS := 2.2
## Whose front is further off than this has nobody beside it (a front's men stand within half of it).
const COVER_FAR := 16.0
## A won battle's view stays on our line until FOLLOW_FROM real seconds after the win, and by FOLLOW_TO has the fleeing host's rear third as near the middle as it may: it stops where our line's front
## is still in the view, FRONT_MARGIN px inside its edge. FOLLOW_EASE (a second) smooths the goal as men leave the field.
const FOLLOW_FROM := 3.0
const FOLLOW_TO := 7.0
const FOLLOW_EASE := 3.0
const FRONT_MARGIN := Vector2(90.0, 80.0)

var fx: WarFx
var flags: WarFlags
## What flies of a blow (WarFight).
var sparks: WarSparks
## The kinds of cue answered, newest last (a test reads it).
var heard: Array[StringName] = []

static var fear := not "--fear=off" in OS.get_cmdline_user_args()

var _dref: WeakRef
var _ctx: FxContext
var _clash_n := 0
var _fell := PackedVector2Array()
var _look_in := 0.0
var _pulse := {}
## The camera's moves of a moment: [{to, dur}] one after another (the Champion's entrance goes out, holds, comes back; the ending goes out and stays), from `_glide_from`.
var _glide: Array[Dictionary] = []
var _glide_from := Vector2.INF
var _glide_t := 0.0
## The ending's view (a won battle): real seconds since the win, where the view set out from, the eased goal and what was last written.
var _follow := false
var _follow_t := 0.0
var _follow_from := Vector2.INF
var _follow_goal := Vector2.INF
var _follow_at := Vector2.INF
var _stop_in := -1.0
var _field_ref: WeakRef


func setup(d: CrusadeDirector, ctx: FxContext) -> WarMoments:
	name = "WarMoments"
	_dref = weakref(d)
	_ctx = ctx
	fx = WarFx.new()
	fx.name = "WarFx"
	add_child(fx)
	sparks = WarSparks.new()
	add_child(sparks)
	flags = WarFlags.new()
	flags.name = "WarFlags"
	flags.z_index = 3
	flags.material = WarNight.cloth()
	flags.gone = func(at: Vector2) -> bool:
		var dd := _director()
		return dd != null and dd.over_hole(at)
	add_child(flags)
	d.cue.connect(_on_cue)
	if d.shots != null:
		d.shots.landed = _arrow_landed
	if d.crowd != null and is_instance_valid(d.crowd._field):
		_field_ref = weakref(d.crowd._field)
		d.crowd._field.enemy_struck.connect(_on_struck)
		d.crowd.danger_landed.connect(_feared)
	return self


func _director() -> CrusadeDirector:
	return _dref.get_ref() as CrusadeDirector if _dref != null else null


## Real play: the run's hit-stop is on. A gate or routes run, and a test with no context, are not. `--war-scenes` (a capture aid, user args) turns the camera
## moments on for a scripted windowed run, so a win can be photographed without playing it.
func _real() -> bool:
	if _ctx == null or _ctx.impact == null:
		return false
	return _ctx.impact.hitstop_enabled or "--war-scenes" in OS.get_cmdline_user_args() or "--war-ending" in OS.get_cmdline_user_args()


func _arrow_landed(from: Vector2, to: Vector2, kind: int) -> void:
	var d := _director()
	if not WarFight.on:
		fx.arrow_hit(to, kind == WarShots.Kind.BOLT)
	elif not WarLand.wet(to):
		sparks.struck(to, WarWallWalk.deck_h(to.y) if WarWallWalk.on_walk(to) else 0.0)
		_clash_n += 1
		if d != null and is_instance_valid(d.dust) and _clash_n % CLASH_EVERY == 0 and not WarWallWalk.on_walk(to):
			d.dust.add(to)
	if d != null and is_instance_valid(d._snd):
		d._snd.ear.arrow_in(to)
	var burns := d != null and is_instance_valid(d.torches) and d.shots != null and d.shots.volley != null and d.shots.volley.last_burnt
	if d != null and d.arrow_in_engine(from, to):
		if burns:
			d.torches.stuck(to, IN_WOOD, d.struck_wood)
		return
	if PeopleArt.war_looks and _fell.size() < COVERS_A_LOOK:
		_fell.append(to)
	if d != null and is_instance_valid(d._art) and d._art.arrows != null:
		var stands: Vector2 = d._art.arrows.land(from, to, kind == WarShots.Kind.BOLT)
		if burns and stands != Vector2.INF:
			d.torches.stuck(stands)


## The men the arrows came down among cover themselves for a moment. For the eye alone.
func _cover(d: CrusadeDirector) -> void:
	var fallen := _fell
	_fell = PackedVector2Array()
	for list: Array in [d.halcyon, d.ours, d.host_reserve, d.wall_archers]:
		for sq: WarSquad in list:
			var ranked := is_instance_valid(sq.rank_layer)
			var resting := is_instance_valid(sq.rest_layer)
			var lead := sq.lead()
			var near := PackedVector2Array()
			for at in fallen:
				if ranked:
					sq.rank_layer.cover_at(at, COVER_REACH, COVER_SECONDS)
				if resting:
					sq.rest_layer.cover_at(at, COVER_REACH, COVER_SECONDS)
				if lead.distance_squared_to(at) <= COVER_FAR * COVER_FAR:
					near.append(at)
			if not near.is_empty():
				sq.cover_near(near, COVER_REACH, COVER_SECONDS)


## A god's power has landed (Crowd.danger_landed): who lives round it is thrown down, driven back or stares at it (WarRankLayer.fright_at()), and men out of the ranks duck. For the eye alone.
## `--fear=off`: they stand as before.
func _feared(_key: String, points: Array[Vector2], radius: float) -> void:
	var d := _director()
	if d == null or not PeopleArt.war_looks or not fear:
		return
	var at := PackedVector2Array()
	for g in points:
		if at.size() < FEARS_AT_ONCE and not (not at.is_empty() and at[-1].distance_to(g) < radius):
			at.append(g)
	for list: Array in [d.halcyon, d.ours, d.host_reserve]:
		for sq: WarSquad in list:
			var theirs := sq.side == WarSquad.SIDE_HALCYON
			for g in at:
				if is_instance_valid(sq.rank_layer):
					sq.rank_layer.fright_at(g, radius, theirs)
				if is_instance_valid(sq.rest_layer):
					sq.rest_layer.fright_at(g, radius, theirs)
			sq.cover_near(at, radius + FEAR_DUCKS, FEAR_SECONDS)


func _on_struck(e: DummyEnemy, by: DummyEnemy) -> void:
	var a := e as Person
	var b := by as Person
	if a == null or b == null or a.side == 0 or b.side == 0 or a.side == b.side:
		return
	if WarFight.on:
		_blow(a, b)
		return
	_clash_n += 1
	if _clash_n % CLASH_EVERY != 0:
		return
	fx.clash((a.ground_pos + b.ground_pos) * 0.5)


## `b` has struck `a`: what flies of it, where the camera sees it. An arrow tells for itself (_arrow_landed).
func _blow(a: Person, b: Person) -> void:
	if not a._in_view():
		return
	if b.shoots():
		var he := _director()
		if he != null and is_instance_valid(he._snd):
			he._snd.ear.arrow_met(a.ground_pos, WarFight.meets(a.design_worn()), a.side)
		return
	var design := b.design_worn()
	var met := sparks.blow(b.ground_pos, a.ground_pos, WarFight.arm_of(design), WarFight.meets(a.design_worn()), maxf(a.deck_h, b.deck_h))
	var d := _director()
	if d != null and is_instance_valid(d._snd):
		d._snd.ear.blow(a.ground_pos, WarFight.arm_of(design), met, b.side, a.side, WarFight.rides(a.design_worn()))
	if d == null or not is_instance_valid(d.dust) or a.deck_h > 0.0 or WarLand.wet(a.ground_pos):
		return
	_clash_n += 1
	if WarFight.rides(design):
		d.dust.clods(a.ground_pos, 4)
		d.dust.add(a.ground_pos, true)
	elif _clash_n % CLASH_EVERY == 0:
		d.dust.add(a.ground_pos)


func _on_cue(kind: StringName, at: Vector2) -> void:
	heard.append(kind)
	var d := _director()
	if d == null or at == Vector2.INF:
		return
	match kind:
		&"horn":
			if _by_night(d):
				d.dust.plume(_on_horizon(at), TELEGRAPH_SECONDS)
			else:
				fx.plume(_on_horizon(at), TELEGRAPH_SECONDS)
			_nudge_toward(at)
		&"champion":
			if _real() and not d.benching and not GreatMoment.on():  # (else it is a great moment, with its own view and clock)
				_stop_in = 0.7  # the slow-down starts as the view arrives on him
				_shot(at, [0.7, 1.0, 0.7], true)
			if not d.benching:
				Music.sting(&"music_sting_start")
		&"ram":
			_shake(at, SHAKE_RAM, STOP_RAM)
		&"gate_break":
			if _by_night(d):
				d.dust.burst(at)
			else:
				fx.burst(at)
			_shake(at, SHAKE_GATE, STOP_GATE)
		&"rout":
			flags.drop(at, WarPalette.HALCYON_GOLD)
		&"line_breaks":
			_shake(at, SHAKE_LINE, STOP_RAM)
		&"cast":
			fx.cheer(at, WarPalette.god_colour().lightened(0.35))
		&"herald":
			fx.ring(at, 2.2, Color(WarPalette.HALCYON_GOLD, 0.95))
		&"prophet":
			fx.ring(at, 2.2, WarPalette.god_colour().lightened(0.3))
		&"win":
			var home := d.ours_centre()
			var spot := home if home != Vector2.INF else at
			flags.raise_god(spot, WarPalette.god_colour())
			_shot(spot, [GLIDE_SECONDS], false)
			_follow = true
			_follow_t = 0.0
			_follow_from = Vector2.INF
		&"lose":
			flags.raise_sun(at)
			_shot(at, [GLIDE_SECONDS], false)


## By night the great dust is WarDust's, which has the night's colour (WarNight).
func _by_night(d: CrusadeDirector) -> bool:
	return is_instance_valid(d.torches) and is_instance_valid(d.dust)


## The view is pushed toward `at` and springs back (CameraShake.kick), as a hand nudges a map.
func _nudge_toward(at: Vector2) -> void:
	var d := _director()
	if not _real() or d == null or d.benching or _ctx.shake == null:
		return
	var dir := Iso.ground_to_screen(at) - _view_centre()
	if dir.length() < 8.0:
		return
	_ctx.shake.kick(dir.normalized() * NUDGE_PX)


## A blow's shake and stop, only for what is near the view (the gate far off the screen is heard, not felt).
func _shake(at: Vector2, trauma: float, stop: Vector2) -> void:
	var d := _director()
	if not _real() or d == null or d.benching or _ctx.shake == null:
		return
	if not _in_view(at):
		return
	_ctx.shake.add_trauma(trauma)
	_ctx.impact.hitstop(stop.x, stop.y)


func _view_centre() -> Vector2:
	var cam := _ctx.shake
	return cam.get_screen_center_position() if cam.is_inside_tree() else cam.position


## Whether ground point `at` is within a third more than the view (a camera out of the tree, as in a test, sees everywhere).
func _in_view(at: Vector2) -> bool:
	var cam := _ctx.shake
	if not cam.is_inside_tree():
		return true
	var half := cam.get_viewport_rect().size * 0.5 / maxf(cam.zoom.x, 0.05)
	var off := (Iso.ground_to_screen(at) - _view_centre()).abs()
	return off.x <= half.x * 1.3 and off.y <= half.y * 1.3


## The view goes to ground point `at` and holds, in the durations given (out, hold, back: the last returns to where it was when `back`), unless a pan key is pressed.
func _shot(at: Vector2, durations: Array, back: bool) -> void:
	var d := _director()
	if not _real() or d == null or d.benching or _ctx.shake == null:
		return
	var cam := _ctx.shake
	var size := cam.get_viewport_rect().size if cam.is_inside_tree() else Vector2(1280.0, 720.0)
	var goal := Mission.clamp_view(Iso.ground_to_screen(at).round(), cam.zoom.x, size)
	_glide_from = cam.position
	_glide.clear()
	for i in durations.size():
		var to := _glide_from if (back and i == durations.size() - 1) else goal
		_glide.append({"to": to, "dur": float(durations[i])})
	_glide_t = 0.0


## Where a far moment shows in the view: itself when it is on screen, else the point at the screen's edge toward it (dust on the horizon, rolling in).
func _on_horizon(at: Vector2) -> Vector2:
	if _ctx == null or _ctx.shake == null or not _ctx.shake.is_inside_tree():
		return at
	var cam := _ctx.shake
	return horizon(at, _view_centre(), cam.get_viewport_rect().size * 0.5 / maxf(cam.zoom.x, 0.05) * 0.8)


## Ground point `at` if its screen point is within `half` of the view's centre `c` (screen px), else the point on that box's edge toward it.
static func horizon(at: Vector2, c: Vector2, half: Vector2) -> Vector2:
	var v := Iso.ground_to_screen(at) - c
	if absf(v.x) <= half.x and absf(v.y) <= half.y:
		return at
	var k := minf(half.x / maxf(absf(v.x), 0.001), half.y / maxf(absf(v.y), 0.001))
	return Iso.screen_to_ground(c + v * k)


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.05)
	if not _glide.is_empty() and _ctx != null and _ctx.shake != null:
		if Battlefield.key_pan_dir() != Vector2.ZERO:
			_glide.clear()  # the player's own hand on the camera wins
		else:
			_glide_t += real
			var leg: Dictionary = _glide[0]
			var k := clampf(_glide_t / float(leg.dur), 0.0, 1.0)
			_ctx.shake.position = _glide_from.lerp(leg.to, k * k * (3.0 - 2.0 * k)).round()
			if _glide_t >= float(leg.dur):
				_glide_from = leg.to
				_glide_t = 0.0
				_glide.remove_at(0)
	if _follow:
		_follow_host(real)
	if _stop_in >= 0.0:
		_stop_in -= real
		if _stop_in < 0.0 and _real():
			_ctx.impact.hitstop(STOP_CHAMPION.x, STOP_CHAMPION.y)
	var d := _director()
	_look_in -= delta
	if d != null and _look_in <= 0.0 and not _fell.is_empty():
		_look_in = COVER_LOOK
		_cover(d)
	if d == null or d.phase != CrusadeDirector.Phase.BATTLE:
		return
	_pulses(d, delta)


## The view goes after the fleeing host (Crusade War climax): a pan key, or anything else that moves it, ends that for good.
func _follow_host(real: float) -> void:
	var d := _director()
	if Battlefield.key_pan_dir() != Vector2.ZERO:
		_follow = false
		return
	_follow_t += real
	if _follow_t < FOLLOW_FROM or not _glide.is_empty() or d == null or d.rout == null or not _real() or _ctx.shake == null:
		return
	var cam := _ctx.shake
	if _follow_from != Vector2.INF and cam.position != _follow_at:
		_follow = false  # the player's hand
		return
	var rear := d.rout.rear()
	var front := d.rout.front()
	var size := cam.get_viewport_rect().size if cam.is_inside_tree() else Vector2(1280.0, 720.0)
	if rear != Vector2.INF and front != Vector2.INF:
		var goal := follow_goal(Iso.ground_to_screen(rear), Iso.ground_to_screen(front), size * 0.5 / maxf(cam.zoom.x, 0.05))
		goal = Mission.clamp_view(goal, cam.zoom.x, size)
		_follow_goal = goal if _follow_from == Vector2.INF else _follow_goal.lerp(goal, 1.0 - exp(-FOLLOW_EASE * real))
	if _follow_goal == Vector2.INF:
		return
	if _follow_from == Vector2.INF:
		_follow_from = cam.position
	var k := smoothstep(FOLLOW_FROM, FOLLOW_TO, _follow_t)
	_follow_at = _follow_from.lerp(_follow_goal, k).round()
	cam.position = _follow_at
	_follow_at = cam.position


## Where the view's middle goes (screen px): the host's rear, held near enough to `front`, our line's, to keep it in a view of half size `half`.
static func follow_goal(rear: Vector2, front: Vector2, half: Vector2) -> Vector2:
	var room := (half - FRONT_MARGIN).max(Vector2.ZERO)
	return front + (rear - front).clamp(-room, room)


## A priest's ring pulses with his chant: a ring of gold widening from its middle, a soft chant with it.
func _pulses(d: CrusadeDirector, delta: float) -> void:
	var seen := {}
	for r in d.sanctum.rings():
		var key := Vector2i(r.at)
		seen[key] = true
		var left: float = _pulse.get(key, PULSE_EVERY * 0.5) - delta
		if left <= 0.0:
			left = PULSE_EVERY
			fx.ring(r.at, float(r.r), Color(WarPalette.HALCYON_GOLD, 0.85))
			d.cue.emit(WarSound.PULSE, r.at)
		_pulse[key] = left
	for key: Vector2i in _pulse.keys():
		if not seen.has(key):
			_pulse.erase(key)


func teardown() -> void:
	var f: Object = _field_ref.get_ref() if _field_ref != null else null
	if f != null and (f as EnemyField).enemy_struck.is_connected(_on_struck):
		(f as EnemyField).enemy_struck.disconnect(_on_struck)
	var d := _director()
	if d != null and d.shots != null and is_instance_valid(d.shots):
		d.shots.landed = Callable()
	_glide.clear()
