class_name PlagueManager
extends RefCounted
## Pestilence (v0.06): the sick (Person.sick_left) die PLAGUE_LIFE after they caught it, and every SPREAD_EVERY seconds
## each one gives it to each healthy person within SPREAD_R (1.5 since v0.09.1, from 1.0: it jumps through crowds, yet
## dies out in thin streets) with SPREAD_CHANCE -- so a packed gate queue, the dock's crowd or a full shelter spreads it
## fast -- up to PLAGUE_MAX sick at once. People sheltering together pass it on
## inside; one who dies in there is carried out first, to be seen. Soldiers catch it too (v0.07.1). A plague death is an
## ordinary death (damage kind plague): it counts, raises the alarm and is an incident.
## Looks (v0.07.1): the sick are tinted by stage (Person.sick_color()), a glow pulses under each (draw_ground()), and
## each infection passed on raises a green puff.

const PLAGUE_LIFE := 5.0
const SPREAD_EVERY := 1.0
## How near a healthy person must be to a sick one to catch it (ground units; 1.5 since v0.09.1).
const SPREAD_R := 1.5
const SPREAD_CHANCE := 0.3
const PLAGUE_MAX := 60
## How often the town is searched for the newly sick (the effect's infections); the sick list itself is kept every frame.
## Short, because someone the cast infects only starts their PLAGUE_LIFE once a scan adds them to the list.
const SCAN_EVERY := 0.1
## The sick's glow (v0.07.1): a filled ellipse this many ground units round under each, with a rim, of so many segments,
## pulsing so many times a second.
const GLOW_R := 0.42
const GLOW_SEGMENTS := 12
const GLOW_PULSE_HZ := 3.0
## The glow's alpha at the pulse's trough (x) and crest (y): the fill, and the brighter rim round it.
const GLOW_FILL_ALPHA := Vector2(0.30, 0.50)
const GLOW_RIM_ALPHA := Vector2(0.65, 1.0)
## The rim's width, in canvas units.
const GLOW_RIM_WIDTH := 2.0
## Spread puffs (v0.07.1): this many particles each, and at most PUFF_MAX alive at once.
const PUFF_PARTICLES := 6
const PUFF_MAX := 40
## Foul spots (Pestilence, level 5): how long one lies, how far it reaches, how many it infects in all.
const FOUL_LIFE := 15.0
const FOUL_R := 1.2
const FOUL_MOST := 3

var sick: Array[Person] = []
var deaths := 0
## Foul Dead (Pestilence, level 5; shared hook, inert while empty): the plague sources (Person.plague_src, a cast's instance id)
## whose dead leave a foul spot. {source id: true}; foul_from() adds one.
var foul := {}
## The foul spots: {"pos": ground, "left": seconds, "most": infections still to give, "src": plague_src}.
var foul_spots: Array[Dictionary] = []
var _crowd: Crowd
var _field: EnemyField
var _rng := RandomNumberGenerator.new()
var _spread_in := SPREAD_EVERY
var _scan_in := 0.0
var _puffs: Array = []
## The puffs' own randomness, so drawing them never changes who catches it.
var _fx_rng := RandomNumberGenerator.new()


func setup(crowd: Crowd, field: EnemyField, seed_value: int) -> PlagueManager:
	_crowd = crowd
	_field = field
	_rng.seed = seed_value
	_fx_rng.seed = seed_value + 1
	_spread_in = SPREAD_EVERY / _crowd.spread_scale
	return self


func step(delta: float) -> void:
	_scan_in -= delta
	var scanning := _scan_in <= 0.0
	_collect(scanning)
	if scanning:
		_scan_in = SCAN_EVERY
	if not foul_spots.is_empty():
		_step_spots(delta, scanning)
	if sick.is_empty():
		_spread_in = SPREAD_EVERY / _crowd.spread_scale
		return
	var dying: Array[Person] = []
	for p in sick:
		if _crowd.rescue != null and _crowd.rescue.holds(p):
			continue  # the sickness waits under the rubble (v0.07): it neither runs down nor is cured
		p.sick_left -= delta
		if p.sick_left <= 0.0:
			dying.append(p)
	for p in dying:
		sick.erase(p)
		p.sick_left = 0.0
		if p.inside and _crowd.shelters != null:
			_crowd.shelters.release(p)
		if p.inside:
			continue  # aboard a boat: it sails away with the others
		var src := p.plague_src
		if _field.kill(p, &"plague"):
			deaths += 1
			if src != 0 and foul.has(src):
				foul_spots.append({"pos": p.ground_pos, "left": FOUL_LIFE, "most": FOUL_MOST, "src": src})
		else:
			p.plague_src = 0  # spared (Deathless): the sickness is over, and no later sickness inherits this foulness
	_spread_in -= delta
	if _spread_in <= 0.0:
		_spread_in = SPREAD_EVERY / _crowd.spread_scale
		_spread()


## Pestilence's Foul Dead: the dead of plague source `src` (a level-5 cast's instance id) leave a foul spot.
func foul_from(src: int) -> void:
	if src != 0:
		foul[src] = true


## Ages the foul spots and, on a scan, infects the nearest healthy people out of doors in each (nearest first, ties by instance id:
## no random number), counting its `most` down. A victim carries the spot's source, so it is foul in turn.
func _step_spots(delta: float, scanning: bool) -> void:
	var kept: Array[Dictionary] = []
	for s in foul_spots:
		s["left"] = float(s["left"]) - delta
		if float(s["left"]) <= 0.0 or int(s["most"]) <= 0:
			continue
		if scanning:
			var at: Vector2 = s["pos"]
			var near: Array[Person] = []
			for e in _field.in_radius(at, FOUL_R):
				var q := e as Person
				if q != null and q.is_alive() and not q.inside and q.sick_left <= 0.0:
					near.append(q)
			near.sort_custom(func(a: Person, b: Person) -> bool:
				var da := a.ground_pos.distance_squared_to(at)
				var db := b.ground_pos.distance_squared_to(at)
				return da < db if da != db else a.get_instance_id() < b.get_instance_id())
			for q in near:
				if int(s["most"]) <= 0:
					break
				if q.infect(PLAGUE_LIFE):
					q.plague_src = int(s["src"])
					s["most"] = int(s["most"]) - 1
					if not sick.has(q):
						sick.append(q)
					_puff(q)
		if int(s["most"]) > 0:
			kept.append(s)
	foul_spots = kept


## The sick list: the dead, the freed and the escaped leave it; on a scan, the effect's newly infected join it.
func _collect(scan: bool) -> void:
	var kept: Array[Person] = []
	for p in sick:
		if is_instance_valid(p) and p.is_alive() and p.sick_left > 0.0:
			kept.append(p)
	sick = kept
	if not scan or sick.size() >= PLAGUE_MAX:
		return
	for p in _crowd.citizens + _crowd.soldiers:
		if is_instance_valid(p) and p.is_alive() and p.sick_left > 0.0 and not sick.has(p):
			sick.append(p)


func _spread() -> void:
	var fresh: Array[Person] = []
	var fresh_src: Array[int] = []  # who gave it to each (Person.plague_src)
	for p in sick:
		var near: Array = []
		if p.inside:
			if _crowd.shelters != null:
				near = _crowd.shelters.occupants_with(p)
		else:
			near = _field.in_radius(p.ground_pos, SPREAD_R)
		for e in near:
			if sick.size() + fresh.size() >= PLAGUE_MAX:
				break
			var q := e as Person
			if q != null and q != p and q.is_alive() and q.sick_left <= 0.0 and not fresh.has(q) \
					and _rng.randf() < SPREAD_CHANCE:
				fresh.append(q)
				fresh_src.append(p.plague_src)
	if not fresh.is_empty():
		_puffs = _puffs.filter(func(x) -> bool: return is_instance_valid(x))  # the finished ones, once for all of them
	for k in fresh.size():
		var q := fresh[k]
		q.infect(PLAGUE_LIFE)
		q.plague_src = fresh_src[k]
		sick.append(q)
		_puff(q)
	_heard(fresh)


## The spread heard (skill-tree sound pass; sound only): one wet cough where it was just passed on, out of doors and not
## hushed -- once a spread (SPREAD_EVERY), however many caught it.
func _heard(fresh: Array[Person]) -> void:
	if _crowd.sfx == null or _crowd.is_hushed():
		return
	for q in fresh:
		if not q.inside and not _crowd.is_hushed_at(q.ground_pos):
			_crowd.sfx.play(&"plague_catch", q.ground_pos, -4.0)
			return


## A green smoke puff where the plague was just passed on (v0.07.1), in the cast's colours, on the crowd's overlay.
func _puff(p: Person) -> void:
	var layer := _crowd.overlay()
	if _puffs.size() >= PUFF_MAX or layer == null or p.inside:
		return
	var puff := PixelParticles.new()
	puff.rng.seed = _fx_rng.randi()
	puff.shape = PixelParticles.Shape.PUFF
	puff.ramp = PackedColorArray(PestilenceFx.MIASMA)
	puff.position = p.foot_px()
	puff.drag = 1.4
	puff.gravity = -14.0
	layer.add_child(puff)
	puff.burst(PUFF_PARTICLES, {"radius": 4.0, "speed": Vector2(4, 12), "alt": Vector2(2, 10),
		"alt_speed": Vector2(2, 8), "life": Vector2(0.5, 0.9), "size": Vector2(2, 3), "size_end_mul": 1.8})
	_puffs.append(puff)


## Whether any of the sick is out in the open to be seen (v0.07.1): not sheltering or aboard a boat, not hidden under
## rubble. Only these have a glow, so the drawers need to show for no one else.
func any_in_open() -> bool:
	for p in sick:
		if is_instance_valid(p) and p.is_alive() and not p.inside and p.visible:
			return true
	return false


## How many spread puffs are still alive (the F4 overlay shows it).
func puffs_alive() -> int:
	var n := 0
	for x in _puffs:
		if is_instance_valid(x):
			n += 1
	return n


## The sick's glow (v0.07.1): a pulsing filled ellipse with a rim under each sick person out in the open, in its
## sickness's colour. Into `ci` (the crowd's ground drawer, under the people), world space, in two canvas commands in
## all, however many are sick: every fill as one triangle array, every rim as one multiline.
func draw_ground(ci: CanvasItem) -> void:
	for s in foul_spots:
		var c: Color = PestilenceFx.MIASMA[1]
		var k := 0.4 + 0.6 * clampf(float(s["left"]) / FOUL_LIFE, 0.0, 1.0)
		var pts := PackedVector2Array()
		var centre := Iso.ground_to_screen(s["pos"])
		for j in GLOW_SEGMENTS + 1:
			var a := TAU * float(j) / float(GLOW_SEGMENTS)
			pts.append(Iso.ground_to_screen(s["pos"] + Vector2(cos(a), sin(a)) * FOUL_R))
		ci.draw_polyline(pts, Color(c, 0.7 * k), GLOW_RIM_WIDTH)
		ci.draw_circle(centre, 3.0, Color(PestilenceFx.MIASMA[2], 0.5 * k))
	if sick.is_empty():
		return
	var glow := build_glow(0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.001 * TAU * GLOW_PULSE_HZ))
	var fill_pts: PackedVector2Array = glow.fill_pts
	if fill_pts.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), glow.fill_idx, fill_pts, glow.fill_cols)
	ci.draw_multiline_colors(glow.rim_pts, glow.rim_cols, GLOW_RIM_WIDTH)


## The glow's rim points in screen space, relative to its centre: Iso.ground_to_screen() is linear, so one ellipse is
## worked out once and moved to each person. Built on first use.
static var _ring_offsets := PackedVector2Array()


static func _glow_ring() -> PackedVector2Array:
	if _ring_offsets.is_empty():
		for k in GLOW_SEGMENTS:
			var a := TAU * float(k) / float(GLOW_SEGMENTS)
			_ring_offsets.append(Iso.ground_to_screen(Vector2(cos(a), sin(a)) * GLOW_R))
	return _ring_offsets


## The geometry of draw_ground() at pulse `pulse` (0 the trough, 1 the crest): `fill_pts`/`fill_cols`/`fill_idx`, a
## triangle fan (centre, then GLOW_SEGMENTS rim points) for each of the sick in the open, all in one array, and
## `rim_pts`/`rim_cols`, the rim's segments as point pairs with a colour each.
func build_glow(pulse: float) -> Dictionary:
	var fill_pts := PackedVector2Array()
	var fill_cols := PackedColorArray()
	var fill_idx := PackedInt32Array()
	var rim_pts := PackedVector2Array()
	var rim_cols := PackedColorArray()
	var fill_a := lerpf(GLOW_FILL_ALPHA.x, GLOW_FILL_ALPHA.y, pulse)
	var rim_a := lerpf(GLOW_RIM_ALPHA.x, GLOW_RIM_ALPHA.y, pulse)
	var ring := _glow_ring()
	for p in sick:
		if not is_instance_valid(p) or not p.is_alive() or p.inside or not p.visible:
			continue
		var c := p.sick_color()
		var base := fill_pts.size()
		var centre := p.foot_px()
		fill_pts.append(centre)
		fill_cols.append(Color(c, fill_a))
		for k in GLOW_SEGMENTS:
			fill_pts.append(centre + ring[k])
			fill_cols.append(Color(c, fill_a))
			fill_idx.append(base)
			fill_idx.append(base + 1 + k)
			fill_idx.append(base + 1 + (k + 1) % GLOW_SEGMENTS)
		# The rim is the fan's outer edge, each segment ending where the next begins.
		for k in GLOW_SEGMENTS:
			rim_pts.append(fill_pts[base + 1 + k])
			rim_pts.append(fill_pts[base + 1 + (k + 1) % GLOW_SEGMENTS])
			rim_cols.append(Color(c, rim_a))
	return {"fill_pts": fill_pts, "fill_cols": fill_cols, "fill_idx": fill_idx, "rim_pts": rim_pts, "rim_cols": rim_cols}


func clear() -> void:
	sick.clear()
	foul.clear()
	foul_spots.clear()
	_puffs.clear()
	deaths = 0
	_spread_in = SPREAD_EVERY / _crowd.spread_scale
	_scan_in = 0.0
