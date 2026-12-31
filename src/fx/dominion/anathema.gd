class_name AnathemaFx
extends FxTimeline
## Anathema (Dominion, Tier IV): the district is told what its buildings are. Every standing building within RADIUS of
## the click (MARKED roles; never the Citadel) is marked for SPAN (Crowd.mark_structure()), T_CAST after the cast. The
## mark is the cast's mode:
##   CURSED    the buildings are damned. Nobody will be inside one: a shelter among them empties, its people running,
##             and takes nobody in (ShelterManager); a fire on one is left to burn (FireManager: no crew turns out, the
##             crew at it stands down); the keeper will not climb a cursed Bell Tower (BellNetwork); and whoever stands
##             idle within SHUN_R of one walks away from it.
##   HALLOWED  the buildings are holy, and everyone must be inside. Each citizen within RADIUS goes into the nearest
##             hallowed building that takes people (ShelterManager.send_in(): past its capacity) and stays there
##             whatever happens to it -- struck, burning, the town evacuating -- until the mark lifts or it falls on
##             them; with no such building in the district they crowd its nearest door instead.
## The god touches no stone: the buildings are whole, and what they are for is gone, or is a tomb. Quiet, but for the
## book entry's "alarm". The cast locks the other slots until the marks are laid.

const RADIUS := 6.0
const SPAN := 40.0
const T_CAST := 1.0
const SHUN_R := 1.2
const SHUN_EVERY := 1.0
const SHUN_WALK := 2.5
## Spreading Mark (level 5): a building this near a marked one's footprint takes the mark SPREAD_AT s after.
const SPREAD_R := 3.0
const SPREAD_AT := 20.0
const MARKED := [&"house", &"tower", &"temple", &"barracks", &"market", &"dock", &"farm"]
const CURSED := &"cursed"
const HALLOWED := &"hallowed"
const CURSE := Color("9a5cff")
const HALLOW := Color("ffe9a8")
## What lifts off a cursed house: ash, hardly coloured.
const ASH := [Color(0.74, 0.71, 0.78, 0.9), Color(0.55, 0.52, 0.60, 0.9), Color(0.36, 0.33, 0.41, 0.8), Color(0.18, 0.16, 0.22, 0.6)]
## The dust its wave rolls out: the same, five tones.
const ASHEN := [Color(0.20, 0.18, 0.24, 0.35), Color("4a4452"), Color("7a7384"), Color("a59fae"), Color("cfcad6")]
const SH_BLIGHT := preload("res://shaders/cursed_ground.gdshader")
## How far from a cursed house's walls its shade reaches (ground units).
const BLIGHT_ROOM := 1.6
## The curse's sign: a cross struck through.
const DAMNED: Array[int] = [0b10001, 0b01010, 0b00100, 0b01010, 0b10001]

var mark := CURSED
## The buildings marked, and how many people it moved (shunned off, or sent in).
var buildings: Array[Structure] = []
var moved := 0
## Level 5 (Spreading Mark): the buildings the mark spread to.
var spread: Array[Structure] = []

var _window: WindowLight
var _ash: PixelParticles
var _ash_in := 0.0
var _looks := RandomNumberGenerator.new()
var _shun_in := 0.0
var _motes_in := 0.0
## This cast's district and span at its ability level (RADIUS and SPAN at level 1).
var lv_radius := RADIUS
var lv_span := SPAN
var _twist := false


## The buildings a cast at `at` would mark.
static func marked_at(env: EnvironmentField, at: Vector2, r := RADIUS) -> Array[Structure]:
	var out: Array[Structure] = []
	for s in env.near(at, r):
		if is_instance_valid(s) and not s.destroyed and s.role in MARKED and s.center().distance_to(at) <= r:
			out.append(s)
	return out


func _build() -> void:
	lv_radius = float(PowerBook.stat(extra, "anathema", "RADIUS", RADIUS))
	lv_span = float(PowerBook.stat(extra, "anathema", "SPAN", SPAN))
	_twist = PowerBook.twist_at(extra, "anathema")
	mark = HALLOWED if String(extra.get("mode", "cursed")) == "hallowed" else CURSED
	duration = T_CAST + lv_span + 0.5
	busy = T_CAST
	at(T_CAST, _lay)
	if _twist:
		at(T_CAST + SPREAD_AT / (ctx.crowd.spread_scale if ctx.crowd != null else 1.0), _spread)
	if mark == HALLOWED:
		ctx.play(&"dom_hallowed", origin)
	else:
		ctx.play(&"q_anathema", origin)
	if not DominionParts.staged(self):
		return
	_looks.seed = hash(origin)
	# The light of a lattice window over the district: gold, or a winter's grey.
	_window = WindowLight.fall(self, origin, Vector2.ONE * lv_radius, WindowLight.Kind.QUARRIES, WindowLight.GOLD if mark == HALLOWED else WindowLight.COLD, 200.0)
	_window.put("gain", 0.85)
	_window.drive("reveal", 0.0, 1.0, T_CAST * 0.95, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)


func _lay() -> void:
	buildings = marked_at(ctx.env, origin, lv_radius)
	if ctx.crowd != null:
		for s in buildings:
			ctx.crowd.mark_structure(s, mark, lv_span)
		if mark == HALLOWED:
			_gather(buildings, DominionParts.near(ctx.field, origin, lv_radius))
	ctx.play(&"dom_mark", origin)
	if not DominionParts.staged(self):
		return
	var col := HALLOW if mark == HALLOWED else CURSE
	if mark == HALLOWED:
		_window.ground.tween_param("gain", 1.4, 0.8, 1.6, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
		_window.air.tween_param("gain", 2.0, 0.6, 1.8, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
		_window.close(1.6, 1.4)
	else:
		# Pane by pane the light dies, and the shade between them deepens before it lifts.
		var night := WindowLight.by_night()
		_window.drive("dead", 0.0, 1.0, 1.7, 0.15)
		_window.ground.tween_param("shade", 0.16 if night else 0.34, 0.26 if night else 0.44, 1.2)  # (by night a deeper shade would hide the people)
		_window.close(1.8, 2.2)
		_ash = PixelParticles.new()
		_ash.ramp = PackedColorArray(ASH)
		_ash.rng.seed = _looks.randi()
		_ash.gravity = -5.0
		_ash.drag = 0.5
		_ash.wind = 9.0
		_ash.auto_free = false
		_ash.z_index = 6
		track(_ash, ctx.overhead)
	for s in buildings:
		_show(s, lv_span)
	WindowLight.glow(self, origin, lv_radius, col, 0.7, 1.5)
	_window.give_way(1.5)
	var wave := FxParts.shockwave(self, origin, lv_radius, VoiceOfGodFx.SOLAR if mark == HALLOWED else ASHEN)
	wave.set_param("thickness", 0.06)
	wave.tween_param("progress", 0.05, 1.0, 0.7, 0.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	wave.tween_param("fade", 1.0, 0.0, 0.3, 0.45)
	wave.life = 0.8


## The mark shown on one building: a shaft of sunlight that rests on it, or the shade that creeps from its walls; and its small sign.
func _show(s: Structure, life: float) -> void:
	var col := HALLOW if mark == HALLOWED else CURSE
	var glyph: Array[int] = []
	glyph.assign(DominionParts.HALO if mark == HALLOWED else DAMNED)
	if mark == HALLOWED:
		var w := WindowLight.fall(self, s.center(), s.footprint.size * 0.5 + Vector2.ONE * 0.55, WindowLight.Kind.HALL, WindowLight.GOLD, s.height + 130.0)
		w.ground.set_param("gain", 1.0 if WindowLight.by_night() else 1.25)
		w.air.set_param("gain", 0.75 if WindowLight.by_night() else 0.42)
		if not WindowLight.by_night():
			w.air.set_param("veil", 0.12)
			w.air.set_param("shade", 0.0)
		w.drive("reveal", 0.0, 1.0, 1.0, 0.2, Tween.TRANS_QUAD, Tween.EASE_IN)
		w.close(1.0, life - 0.6)
	else:
		var q := FxParts.quad(self, SH_BLIGHT, s.footprint.size + Vector2.ONE * BLIGHT_ROOM * 2.0, ctx.ground)
		q.position = s.center()
		q.z_index = 3
		q.set_param("half_size", s.footprint.size * 0.5)
		q.set_param("room", BLIGHT_ROOM)
		q.set_param("seed", fposmod(s.center().x * 3.7 + s.center().y * 1.9, 40.0))
		q.tween_param("grow", 0.0, 1.0, 2.6, 0.3, Tween.TRANS_SINE, Tween.EASE_OUT)
		q.tween_param("fade", 1.0, 0.0, 1.0, life - 0.6)
		q.life = life + 0.45
	DominionParts.icon(self, s.center(), glyph, col, life, s.height + 16.0)


## Spreading Mark (level 5): once, SPREAD_AT after the marks are laid, every standing building of a marked role that is
## not marked yet and lies within SPREAD_R of a marked one's footprint takes the same mark for what is left of the
## span. The spread ones do not spread. HALLOWED: the citizens near them are sent in.
func _spread() -> void:
	var first := buildings.duplicate()
	var fresh: Array[Structure] = []
	for m in first:
		if not is_instance_valid(m) or m.destroyed:
			continue
		for s in ctx.env.structures():
			if not is_instance_valid(s) or s.destroyed or not s.role in MARKED or buildings.has(s) or fresh.has(s):
				continue
			if m.footprint.grow(SPREAD_R).intersects(s.footprint):
				fresh.append(s)
	if fresh.is_empty():
		return
	var left := maxf(T_CAST + lv_span - t, 0.5)
	for s in fresh:
		buildings.append(s)
		spread.append(s)
		if ctx.crowd != null:
			ctx.crowd.mark_structure(s, mark, left)
	if mark == HALLOWED and ctx.crowd != null:
		var folk: Array[Person] = []
		for e in ctx.field.alive():
			var p := e as Person
			if p == null or p.inside:
				continue
			for s in fresh:
				if s.distance_to(p.ground_pos) <= SPREAD_R:
					folk.append(p)
					break
		_gather(fresh, folk)
	if not DominionParts.staged(self):
		return
	for s in fresh:
		_show(s, left)
	WindowLight.glow(self, origin, lv_radius + SPREAD_R, HALLOW if mark == HALLOWED else CURSE, 0.5, 1.0)


## HALLOWED: every citizen among `folk` is sent into the nearest of `among` that takes people; with none, to the
## nearest door.
func _gather(among: Array[Structure], folk: Array) -> void:
	var houses: Array[Structure] = []
	for s in among:
		if ctx.crowd.shelters != null and ctx.crowd.shelters.shelters.has(s):
			houses.append(s)
	for p: Person in folk:
		if p.soldier or p.resists_mind():
			continue
		var best: Structure = null
		for s in houses if not houses.is_empty() else among:
			if best == null or s.distance_to(p.ground_pos) < best.distance_to(p.ground_pos):
				best = s
		if best == null:
			continue
		if not houses.is_empty():
			ctx.crowd.shelters.send_in(p, best)
		else:
			var away := p.ground_pos - best.center()
			var door := best.center() + (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * (best.footprint.size.length() * 0.5 + 0.4)
			p.compel(door, maxf(T_CAST + lv_span - t, 0.5), 0.8, HALLOW, true, &"kneel", DominionParts.HALO)
		moved += 1


## Whether the marks hold now.
func holding() -> bool:
	return t >= T_CAST and t < T_CAST + lv_span


func _fx_process(delta: float) -> void:
	if not holding():
		return
	if mark == CURSED:
		# Whoever stands idle by a cursed wall walks away from it.
		_shun_in -= delta
		if _shun_in <= 0.0:
			_shun_in = SHUN_EVERY
			for s in buildings:
				if not is_instance_valid(s) or s.destroyed:
					continue
				for e in ctx.field.in_radius(s.center(), s.footprint.size.length() * 0.5 + SHUN_R):
					var p := e as Person
					if p == null or p.inside or p.soldier or p.resists_mind():
						continue
					if not (p.mind == Person.Mind.CALM or p.mind == Person.Mind.RECOVER or p.mind == Person.Mind.OBSERVE):
						continue
					if s.distance_to(p.ground_pos) > SHUN_R:
						continue
					var away := p.ground_pos - s.center()
					var to := p.ground_pos + (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * SHUN_WALK
					if p.grid != null:
						var w := p.grid.nearest_walkable(to)
						if w != Vector2.INF:
							to = w
					if p.compel(to, 3.0, 0.5, CURSE, false, &"", DAMNED):
						moved += 1
	if not DominionParts.staged(self):
		return
	_motes_in -= delta
	if _motes_in <= 0.0:
		_motes_in = 0.6
		if not buildings.is_empty():
			var s := buildings[ctx.rng.randi() % buildings.size()]
			if is_instance_valid(s) and not s.destroyed:
				var c := s.center() + Vector2(ctx.rng.randf_range(-0.5, 0.5), ctx.rng.randf_range(-0.5, 0.5)) * s.footprint.size
				DominionParts.motes(self, c, DominionParts.GOLD_LIFE if mark == HALLOWED else ASH, 5)
	_ash_in -= delta
	if _ash_in <= 0.0 and is_instance_valid(_ash) and not buildings.is_empty():
		_ash_in = 0.9 / buildings.size()
		var s := buildings[_looks.randi() % buildings.size()]
		if is_instance_valid(s) and not s.destroyed:
			# Off the foot of its walls, somewhere round it.
			var half := s.footprint.size * 0.5 + Vector2.ONE * 0.15
			var side := Vector2.from_angle(_looks.randf() * TAU)
			side /= maxf(absf(side.x), absf(side.y))
			_ash.burst(2, {"offset": Iso.ground_to_screen(s.center() + side * half), "radius": 5.0, "speed": Vector2(1, 5), "alt": Vector2(0, 14),
				"alt_speed": Vector2(7, 20), "life": Vector2(1.4, 3.0), "size": Vector2(1, 1.6)})
