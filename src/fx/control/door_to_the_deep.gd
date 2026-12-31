class_name DoorToTheDeepFx
extends FxTimeline
## Door to the Deep (Passage, Tier II): a door opens in the ground and a whirlpool turns round it, drawing people in
## until the door takes them. The click is the door (`mouth`; a Mirrorfold way in carries it to its way out,
## EnemyField.through()). It takes T_OPEN to open; then black water runs out over a circle that grows from the mouth
## to RADIUS in SPREAD seconds, turns for SPAN, and drains back into the door over DRAIN.
##
## The torrent: every frame, everyone standing in the water -- citizen or soldier, walking, standing or lying; not
## those indoors -- is carried by it: slowly inward toward the door, PULL_RIM a second at the rim rising evenly to
## PULL_CORE at the mouth (pull_speed(): 0.75 - 0.15 * d, for one d from the door), and round the door at SWIRL a
## second, always the same way (clockwise on screen). Both are weaker while the water spreads and drains, by the
## share of RADIUS it reaches (force()). It is a carry, not a
## hold: they keep their mind and keep walking, and the water moves them as well. Nobody is carried through a wall or
## into a building: a step that would end in one is not taken -- the inward part alone is tried, then the turn alone,
## else they stay where they are, held against the wall by the water for as long as it stands (it is being soaked).
## Nothing is carried while time stands still (Crowd.is_frozen()).
##
## The maw: whoever is in the water within MAW of the mouth is dragged under and through the door (a death of kind
## pit, drawn down into it), from the moment it opens -- someone standing on the door when it opens is gone at once.
##
## Every TICK while there is water: everyone in it walks at SLOW of their pace (Person.statuses "slow"; their pace is
## theirs again the moment they are out of it, or when it drains, or when the act ends); every fire on a building in
## it is doused a bucket's worth (FireManager.douse: a fire goes out in a few ticks, and a puff of steam goes up);
## every building in it takes SOAK of water damage (damage kind water: nothing catches, nothing is scorched when it
## falls).
##
## Who gets out (at full flood): the pull has to be outwalked at SLOW of one's pace, so it depends on how far in one
## is and how fast one goes. A calm stroller (0.6 a second: 0.198 wading) can wade out only from the outer third of a
## unit (more than about 3.7 from the door); one fleeing (1.2: 0.40 wading) from more than about 2.3; one in a panic
## (1.6: 0.53 wading) from more than about 1.5. Within about 1.5 of the door nobody gets out. One standing still at
## the rim is under in about 10 seconds, one standing 2.0 from the door in about 2.4.
##
## The circle is a danger the town knows (a water threat on it from T_OPEN, for the span): people run from it and go
## round it. Loud: the door's crash is seen and heard (PowerBook.REACH), from the opening.
##
## Levels (PowerBook "deep"): the circle (RADIUS), the time it turns (SPAN) and the pull at the door (PULL_CORE) grow,
## read once at the cast into lv_radius, lv_span and lv_pull_core; level 1 is the constants. Level 5's twist, Standing
## Water: when the door has shut, its water does not run back into it -- the circle lies flooded STAND seconds more,
## calm (no torrent: nobody is drawn in or taken any more, no wall soaks), and soaks away over its last STAND_FADE.
## Whoever is in it walks at STAND_SLOW of their pace, and for SOAKED_FOR after they leave it (or it is gone); every
## fire on a building in it is still doused.

const T_OPEN := 0.8
const RADIUS := 4.0
const SPREAD := 2.0
const SPAN := 25.0
const DRAIN := 2.0
const TICK := 0.5
const SLOW := 0.33
const SOAK := 1.5
## The torrent: how fast it carries people toward the door at the rim and at the mouth, how fast round it (ground
## units a second), and how near the mouth the door takes them.
const PULL_RIM := 0.15
const PULL_CORE := 0.75
const SWIRL := 0.8
const MAW := 0.7
## Standing Water (level 5): how long the flood lies after the door has shut, how long it takes to soak away at the
## end, how slow it makes those in it, and how long they stay soaked after they leave it.
const STAND := 20.0
const STAND_FADE := 2.0
const STAND_SLOW := 0.5
const SOAKED_FOR := 6.0
## The danger the town sees on the circle: how grave, and from how far it is seen and heard.
const THREAT := 0.6
const THREAT_SIGHT := 6.0
const THREAT_SOUND := 9.0
## The carry is taken in steps no longer than this, each with the water as it stood then, so a long frame (or a
## test's long step) carries people along the same path as many short ones.
const CARRY_STEP := 1.0 / 30.0
## The water as it first runs from the door, and the door's own size (ground units).
const FIRST_REACH := 0.8
const MOUTH_R := 0.9
## A ripple runs in to the door every RIPPLE_EVERY seconds; a drip is heard every DRIP_EVERY; the door is heard
## swallowing at most once every GULP_EVERY.
const RIPPLE_EVERY := 1.5
const DRIP_EVERY := 4.0
const GULP_EVERY := 0.6
const SH_DEEP := preload("res://shaders/deep_water.gdshader")
const SH_SPLASH := preload("res://shaders/sea_splash.gdshader")
## The sky in the water, on the walls that stand round it.
const SHEEN := Color(0.20, 0.32, 0.42)
const STEAM := [Color(0.96, 0.98, 1.0, 0.85), Color(0.86, 0.9, 0.95, 0.6), Color(0.75, 0.8, 0.88, 0.3), Color(0.7, 0.75, 0.82, 0.0)]
const GLINT := [Color("eaf6ff"), Color("c5e0e4"), Color(0.659, 0.859, 0.847, 0.6), Color(0.58, 0.73, 0.78, 0.0)]

## Where the door is: the click, or where a Mirrorfold carries it.
var mouth := Vector2.ZERO
## How many fires the water put out, and how much water damage it did to buildings.
var doused := 0
var soaked_damage := 0.0
## How many the torrent ever had hold of (distinct people), and how many the door took.
var caught := 0
var drowned := 0
## The level's numbers (PowerBook.stat(), read once at the cast), and whether the water stays (Standing Water).
var lv_radius := RADIUS
var lv_span := SPAN
var lv_pull_core := PULL_CORE
var standing := false

## Whoever is standing in the water, by instance id -> [Person, the "slow" they had before the water, if any, and --
## out of the standing water -- when their soaking wears off (INF while they are in it)].
var _soaked := {}
## Ticks run: the next is at T_OPEN + TICK * _ticks (counted, not summed, so the last lands on the drain's end).
var _ticks := 0
var _flooded := false
var _caught := {}
var _gulp_at := -INF
var _roar: Node
var _water: QuadFx
## The seconds the torrent has turned (they stand still when it does), and how far the paving has been wetted.
var _run := 0.0
var _wetted := 0.0
var _glints: PixelParticles
var _spray: PixelParticles


## How far the water reaches from the door at `now`: nothing before the door is open, out to RADIUS over SPREAD,
## RADIUS for the span, and back to nothing over DRAIN. Standing Water: it stays at RADIUS once the door has shut, and
## soaks away over the last STAND_FADE of STAND.
func reach(now: float) -> float:
	if now < T_OPEN:
		return 0.0
	if now < T_OPEN + SPREAD:
		return lerpf(FIRST_REACH, lv_radius, (now - T_OPEN) / SPREAD)
	if now <= T_OPEN + lv_span:
		return lv_radius
	if standing:
		var left := stand_end() - now
		return lv_radius * clampf(left / STAND_FADE, 0.0, 1.0) if left > 0.0 else 0.0
	return lv_radius * maxf(1.0 - (now - T_OPEN - lv_span) / DRAIN, 0.0)


## When the door is shut: the end of the drain.
func shut_at() -> float:
	return T_OPEN + lv_span + DRAIN


## When the standing water is gone (Standing Water; else the door's shutting).
func stand_end() -> float:
	return shut_at() + (STAND if standing else 0.0)


## Whether the water stands still at `now`: the door shut, its flood left lying (Standing Water).
func stands(now: float) -> bool:
	return standing and now >= shut_at() and now < stand_end()


## Whether `g` is under water now.
func wet(g: Vector2) -> bool:
	return g.distance_to(mouth) <= reach(t)


## How hard the torrent runs at `now`, 0..1: the share of RADIUS the water reaches (weaker while it spreads and drains).
## Standing Water: the water stays as the door shuts, but the torrent dies with the door, over DRAIN.
func force(now: float) -> float:
	if standing and now > T_OPEN + lv_span:
		return clampf(1.0 - (now - T_OPEN - lv_span) / DRAIN, 0.0, 1.0)
	return clampf(reach(now) / lv_radius, 0.0, 1.0)


## How fast the torrent in full flood carries someone `d` from the door toward it: PULL_RIM at the rim, rising evenly
## to PULL_CORE at the mouth (a level's circle and pull: `radius`, `core`).
static func pull_speed(d: float, radius := RADIUS, core := PULL_CORE) -> float:
	return lerpf(PULL_RIM, core, clampf(1.0 - d / radius, 0.0, 1.0))


## How far the door is open, 0..1: it opens over T_OPEN and closes as the water drains.
func opening() -> float:
	var k := clampf(t / T_OPEN, 0.0, 1.0)
	var o := 1.0 - pow(1.0 - k, 3.0)
	if t > T_OPEN + lv_span:
		o *= 1.0 - clampf((t - T_OPEN - lv_span) / DRAIN, 0.0, 1.0)
	return o


## When the pieces drawn for the water are done with: the drain's end, or the standing water's.
func visuals_end() -> float:
	return stand_end() + 0.1


func _build() -> void:
	lv_radius = float(PowerBook.stat(extra, "deep", "RADIUS", RADIUS))
	lv_span = float(PowerBook.stat(extra, "deep", "SPAN", SPAN))
	lv_pull_core = float(PowerBook.stat(extra, "deep", "PULL_CORE", PULL_CORE))
	standing = PowerBook.twist_at(extra, "deep")
	mouth = ctx.field.through(origin)
	duration = T_OPEN + lv_span + DRAIN + 0.3
	if standing:
		duration = stand_end() + SOAKED_FOR + 0.3
	busy = T_OPEN
	at(T_OPEN, _open)
	at(T_OPEN + 0.3, func(): ctx.play(&"deep_spread", mouth, -3.0))
	at(T_OPEN + 0.5, func(): _roar = ctx.play(&"deep_swirl", mouth, -2.0))
	var drip := T_OPEN + DRIP_EVERY
	while drip < T_OPEN + lv_span:
		at(drip, func(): ctx.play(&"deep_gulp", mouth, 0.0))
		drip += DRIP_EVERY
	if standing:
		# The flood lying still: a drip now and then, until it has soaked away.
		drip = shut_at() + DRIP_EVERY
		while drip < stand_end() - STAND_FADE:
			at(drip, func(): ctx.play(&"ts_drip", mouth, -4.0))
			drip += DRIP_EVERY
	at(T_OPEN + lv_span, _drain)
	ctx.play(&"deep_open", mouth, -2.0)
	if not DominionParts.staged(self):
		return
	var sp := Iso.ground_to_screen(mouth)
	# The hole in the paving, the water and the wet it leaves: one picture, driven each frame (_flow).
	_water = PassageParts.well(self, mouth, MOUTH_R, SH_DEEP)
	_water.size = Vector2.ONE * (lv_radius + 1.0) * 2.0
	_water.z_index = 2
	_water.set_param("below", Vector3(0.25, 0.45, 0.55))
	_water.set_param("full", lv_radius)
	_water.tween_param("loose", 0.0, 1.0, T_OPEN * 0.6)
	_water.tween_param("fade", 1.0, 0.0, 0.3, duration - 0.3)
	PassageParts.dice(ctx, 0, 2)
	PassageParts.dice(ctx, 1)
	PassageParts.stones(self, mouth, MOUTH_R * 0.8, 12, 3, Vector2(50, 150))
	# The sky it gives back, on the walls about the water.
	var light := PassageParts.light(self, mouth, lv_radius * 1.1, SHEEN)
	light.tween_param("intensity", 0.0, 0.22, SPREAD, T_OPEN)
	if standing:
		# The standing water keeps a fainter sheen of sky, gone as it soaks away.
		light.tween_param("intensity", 0.22, 0.1, DRAIN, T_OPEN + lv_span)
		light.tween_param("intensity", 0.1, 0.0, STAND_FADE, stand_end() - STAND_FADE)
	else:
		light.tween_param("intensity", 0.22, 0.0, DRAIN, T_OPEN + lv_span)
	_glints = FxParts.emitter(self, ctx.overhead_back, sp, PixelParticles.Shape.SQUARE, GLINT, 16.0, lv_span + DRAIN, {
		"radius": 0.0, "speed": Vector2(0, 3), "alt": Vector2(0, 1), "alt_speed": Vector2(0, 2), "life": Vector2(0.25, 0.6),
		"size": Vector2(1, 1)})
	_glints.emitting = false
	# Spray thrown up where the water goes over the door's lip.
	_spray = FxParts.emitter(self, ctx.overhead_back, sp, PixelParticles.Shape.SQUARE, Set2Parts.FOAM_LIFE, 22.0, lv_span + DRAIN, {
		"radius": FxParts.particle_radius(MOUTH_R), "speed": Vector2(4, 14), "dir": PixelParticles.Dir.INWARD,
		"alt": Vector2(0, 2), "alt_speed": Vector2(14, 42), "life": Vector2(0.25, 0.5), "size": Vector2(1, 1)})
	_spray.gravity = 220.0
	_spray.emitting = false
	_flow(0.0)


## The door is open: the water bursts out of it and begins to turn, and the circle is a danger the town knows.
func _open() -> void:
	ctx.play(&"deep_burst", mouth, 0.0)
	if ctx.crowd != null:
		ctx.crowd.threats.register(mouth, lv_radius, THREAT, lv_span, THREAT_SIGHT, THREAT_SOUND, &"water")
	if not DominionParts.staged(self):
		return
	ctx.shake.add_trauma(0.3)
	ctx.flash.call(Color(0.1, 0.2, 0.4, 0.12), 0.2)
	if is_instance_valid(_glints):
		_glints.emitting = true
	if is_instance_valid(_spray):
		_spray.emitting = true
	var sp := Iso.ground_to_screen(mouth)
	_splash(sp + Vector2(-20, 4), 120.0, 66.0, 0.9)
	_splash(sp + Vector2(18, 14), 140.0, 84.0, 1.0)
	var spray := FxParts.particles(self, ctx.overhead, sp, PixelParticles.Shape.SQUARE, Set2Parts.FOAM_LIFE)
	spray.gravity = 320.0
	spray.drag = 0.6
	spray.burst(70, {"radius": FxParts.particle_radius(MOUTH_R), "speed": Vector2(20, 90), "dir": PixelParticles.Dir.OUTWARD,
		"alt": Vector2(0, 10), "alt_speed": Vector2(60, 200), "life": Vector2(0.5, 1.1), "size": Vector2(1, 2)})
	PassageParts.dice(ctx, 1)


## Water thrown up at `at_px`, `wide` px across and `tall` px high: up in a third of `seconds`, and down again.
func _splash(at_px: Vector2, wide: float, tall: float, seconds: float) -> void:
	var q := FxParts.standing(self, SH_SPLASH, wide, tall * 1.25, ctx.world)
	q.position = at_px.round()
	q.set_param("size_px", q.size)
	q.set_param("seed", fposmod(at_px.x * 0.13 + at_px.y * 0.37, 10.0))
	q.tween_param("grow", 0.0, 1.0, seconds * 0.4, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	q.set_param("fall", 0.0)
	q.tween_param("fall", 0.0, 1.0, seconds * 0.65, seconds * 0.35, Tween.TRANS_QUAD, Tween.EASE_IN)
	q.life = seconds


## The water as it stands now, handed to its picture.
func _flow(delta: float) -> void:
	if not is_instance_valid(_water):
		return
	var r := reach(t)
	_run += delta * force(t)
	_wetted = maxf(_wetted, r + 0.3 if r > 0.0 else 0.0)
	_water.set_param("open", opening())
	_water.set_param("reach", r)
	_water.set_param("wet", _wetted)
	_water.set_param("force", force(t))
	_water.set_param("run", _run)


## The span is over: the water runs back into the door, and the torrent's roar dies with it.
func _drain() -> void:
	ctx.play(&"deep_drain", mouth, -4.0)
	_hush(DRAIN)
	if not DominionParts.staged(self):
		return
	ctx.shake.add_trauma(0.12)
	if is_instance_valid(_glints):
		_glints.emitting = false
	if is_instance_valid(_spray):
		_spray.emitting = false


## The roar (a looping cue) fades over `seconds`, if it is still this door's to fade.
func _hush(seconds: float) -> void:
	if _roar != null and is_instance_valid(_roar) and _roar.get_meta(&"cue", &"") == &"deep_swirl":
		ctx.fade_out(_roar, seconds)
	_roar = null


func _fx_process(delta: float) -> void:
	# The rules run on their own clock, a tick at a time, so a long frame (or a test's long step) misses none.
	while t >= T_OPEN + TICK * float(_ticks):
		_tick(T_OPEN + TICK * float(_ticks))
		_ticks += 1
	# Time stands still: the torrent with it.
	if delta > 0.0 and not (ctx.crowd != null and ctx.crowd.is_frozen()):
		var steps := maxi(ceili(delta / CARRY_STEP - 0.001), 1)
		var h := delta / float(steps)
		for k in steps:
			_carry(t - delta + h * float(k + 1), h)
	if not DominionParts.staged(self):
		return
	var r := reach(t)
	if is_instance_valid(_glints):
		_glints.spec["radius"] = FxParts.particle_radius(maxf(r - 0.3, 0.0))
	_flow(delta)


## One step of the torrent, `h` seconds ending at `now`: everyone in the water is carried toward the door and round
## it, and whoever is within MAW of the mouth -- there already, or carried there -- goes under.
func _carry(now: float, h: float) -> void:
	var r := reach(now)
	if r <= 0.001:
		return
	var share := force(now)
	if share <= 0.0:
		return  # Standing Water: the door is shut; the water lies still
	for e in ctx.field.in_radius(mouth, r):
		var p := e as Person
		if p == null or p.inside or p.is_frozen():
			continue
		var id := p.get_instance_id()
		if not _caught.has(id):
			_caught[id] = true
			caught += 1
		var rel := p.ground_pos - mouth
		var d := rel.length()
		if d <= MAW:
			_take(p)
			continue
		# Nearer by the pull, and turned by the swirl (a turn about the door keeps the distance: clockwise on screen
		# is the positive way round on the ground).
		var nearer := rel * ((d - minf(pull_speed(d, lv_radius, lv_pull_core) * share * h, d)) / d)
		var turn := SWIRL * share * h / d
		for spot: Vector2 in [mouth + nearer.rotated(turn), mouth + nearer, mouth + rel.rotated(turn)]:
			if _open_ground(spot):
				p.ground_pos = spot
				break
		p._sync_position()
		if p.ground_pos.distance_to(mouth) <= MAW:
			_take(p)


## Whether the water may set someone down at `g`: on the map, and not in a wall or a building. A maze's walls are no building
## (Crowd.send_rule set): there the walk grid is asked too.
func _open_ground(g: Vector2) -> bool:
	if ctx.crowd != null and ctx.crowd.send_rule.is_valid() and ctx.crowd.walk_grid() != null and not ctx.crowd.walk_grid().walkable(g):
		return false
	return ctx.field.bounds.has_point(g) and not ctx.env.blocked(g)


## The door takes `p`: dragged under and through it.
func _take(p: Person) -> void:
	var from := p.ground_pos
	if not ctx.field.kill(p, &"pit", mouth):
		return
	drowned += 1
	if t >= _gulp_at:
		_gulp_at = t + GULP_EVERY
		ctx.play(&"deep_take", mouth, -3.0)
	if not DominionParts.staged(self):
		return
	# Where they went over the lip: a splash.
	var sp := Iso.ground_to_screen(from)
	_splash(sp + Vector2(0, 5), 46.0, 40.0, 0.7)
	var splash := FxParts.particles(self, ctx.overhead, sp, PixelParticles.Shape.SQUARE, Set2Parts.FOAM_LIFE)
	splash.gravity = 300.0
	splash.drag = 0.5
	splash.burst(26, {"radius": 3.0, "speed": Vector2(8, 40), "dir": PixelParticles.Dir.OUTWARD, "alt": Vector2(0, 4),
		"alt_speed": Vector2(50, 150), "life": Vector2(0.35, 0.8), "size": Vector2(1, 2)})
	ctx.shake.add_trauma(0.08)


## One tick of the water at `now`: who is in it is slowed, who has left it has their pace back, every fire in it is
## doused a bucket's worth, every building in it takes SOAK. Once the door has shut over standing water, the
## standing water's tick instead.
func _tick(now: float) -> void:
	if standing and now >= shut_at():
		_tick_standing(now)
		return
	var r := reach(now)
	if r <= 0.001:
		if _flooded:
			_dry_all()
			_flooded = false
		return
	_flooded = true
	var in_water := {}
	for e in ctx.field.in_radius(mouth, r):
		var p := e as Person
		if p == null or p.inside or not p.is_alive():
			continue
		var id := p.get_instance_id()
		in_water[id] = true
		if not _soaked.has(id):
			_soaked[id] = [p, null]
			p.hold_pace(get_instance_id(), SLOW)
	for id in _soaked.keys():
		if not in_water.has(id):
			_dry(id)
	var fires: FireManager = ctx.crowd.fires if ctx.crowd != null else null
	for s in ctx.env.near(mouth, r):
		if not is_instance_valid(s) or s.destroyed or s.distance_to(mouth) > r:
			continue
		if fires != null and fires.is_burning(s):
			fires.douse(s)
			if not fires.is_burning(s):
				doused += 1
				_steam(s)
		s.damage(SOAK, mouth, &"water")
		soaked_damage += SOAK


## One tick of the standing water at `now` (Standing Water): whoever is in it walks at STAND_SLOW; whoever has left it
## (or whom it has soaked away from) is soaked SOAKED_FOR more, then has their pace back; every fire in it is doused.
## Nobody is carried and no wall takes water any more.
func _tick_standing(now: float) -> void:
	var r := reach(now)
	var in_water := {}
	if r > 0.001:
		_flooded = true
		for e in ctx.field.in_radius(mouth, r):
			var p := e as Person
			if p == null or p.inside or not p.is_alive():
				continue
			var id := p.get_instance_id()
			in_water[id] = true
			if not _soaked.has(id):
				_soaked[id] = [p, null, INF]
			var held: Array = _soaked[id]
			if held.size() < 3:
				held.append(INF)
			held[2] = INF
			if not is_equal_approx(float(p.pace_holds.get(get_instance_id(), -1.0)), STAND_SLOW):
				p.hold_pace(get_instance_id(), STAND_SLOW)
	for id in _soaked.keys():
		if in_water.has(id):
			continue
		var held: Array = _soaked[id]
		if held.size() < 3:
			held.append(INF)
		if held[2] == INF:
			held[2] = now + SOAKED_FOR
		elif now >= float(held[2]) - 0.001:
			_dry(id)
	if r <= 0.001:
		_flooded = false
		return
	var fires: FireManager = ctx.crowd.fires if ctx.crowd != null else null
	if fires == null:
		return
	for s in ctx.env.near(mouth, r):
		if not is_instance_valid(s) or s.destroyed or s.distance_to(mouth) > r or not fires.is_burning(s):
			continue
		fires.douse(s)
		if not fires.is_burning(s):
			doused += 1
			_steam(s)


## Whether `p` is soaked by the water now: in it, or out of the standing water but not yet dry.
func soaks(p: Person) -> bool:
	return _soaked.has(p.get_instance_id())


## The one remembered under `id` is out of the water: their pace is theirs again.
func _dry(id: int) -> void:
	var held: Array = _soaked[id]
	_soaked.erase(id)
	# Untyped until checked: one who left the town (Crowd.escape) or was taken "gone" by another power is freed, and
	# assigning a freed one to a Person errors.
	var p = held[0]
	if not is_instance_valid(p):
		return
	(p as Person).free_pace(get_instance_id())


func _dry_all() -> void:
	for id in _soaked.keys():
		_dry(id)


## A fire put out: steam off the building.
func _steam(s: Structure) -> void:
	if not DominionParts.staged(self):
		return
	var sp := Iso.ground_to_screen(s.center()) + Vector2(0, -s.height * 0.4)
	FxParts.smoke(self, sp, 10.0, 22.0, 0.9, Vector2(25, 60), Vector2(3, 6), Vector2(0.8, 1.5), Color(0, 0, 0, 0), STEAM)


## Cut short (the act ends): nobody is left slowed, and the roar stops.
func end_now() -> void:
	_dry_all()
	_hush(0.3)
	super.end_now()


## Over (its time run out, or cut short): nobody it soaked is left slowed.
func _finish() -> void:
	_dry_all()
	super()


## Freed without _finish (Battlefield.clear_effects() on a restart): nobody it soaked is left slowed and the roar is
## stopped at once (no fade made: the sound's own parents may be mid-teardown). After _finish there is nothing left to do.
func _exit_tree() -> void:
	_dry_all()
	if _roar != null and is_instance_valid(_roar) and _roar.get_meta(&"cue", &"") == &"tn_wind" and _roar is AudioStreamPlayer2D:
		(_roar as AudioStreamPlayer2D).stop()
	_roar = null
	super()
