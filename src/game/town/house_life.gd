class_name HouseLife
extends Node2D
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md): show, without numbers, which dwellings and shelters have
## people inside and how many (windows, smoke, doors), and tell each family's story. Town.attach_houses() adds one in the DAY and
## NIGHT looks while `on`, once the crowd has spawned; CURRENT never has one, so it draws exactly as before.
## Each step it steps the HouseRegistry, then sets every dwelling's and shelter's Structure.house_* fields (windows lit, fear,
## shadow, boost, fast flicker, door, day) and its ChimneySmoke level; TownPools reads house_lit for its window pools. The windows
## themselves are drawn by the sprite shader and Structure (they read the fields). This node draws only the doors (night: a lit
## slit and a wedge of light on the street; day and the dead and fled families: a dark gap) and the trapped ruins' dust, each in a
## small node sorted just after its house, made the first time that house needs one and hidden while it has nothing to show.
## Visual only: every timer is hashed per house (ArtKit.hash01), never drawn from the crowd's random numbers.

## Off: the DAY and NIGHT houses look as they do today (no registry, no house nodes).
static var on := true
## Off: the routine sends nobody indoors to rest, in every look (spec 3a).
static var rest_indoors := true
## Whether anything moves (timers, sweeps, flickers): off in FLOW, --capture and headless runs, where each state still shows as at t = 0.
static var moving := HouseLife.motion_default()

## The share of home stays spent resting indoors (spec 3a).
const REST_INSIDE := 0.6
## Fear at night (spec 5.6): a danger reaches the lived-in houses within its radius plus FEAR_REACH; their windows go dark for
## FEAR_DARK seconds (hashed per house), then one candle burns for FEAR_CANDLE, then a window more every FEAR_RETURN_STEP.
const FEAR_REACH := 6.0
const FEAR_DARK := Vector2(1.5, 3.0)
const FEAR_CANDLE := 2.0
const FEAR_RETURN_STEP := 0.5
## Seconds a door stands open when someone goes in or comes out.
const DOOR_OPEN := 0.6
## The DAY look's windows, as a share of their night strength.
const DAY_WINDOW := 0.6
## The cathedral glows (all lit, boosted) from this share of its capacity.
const CATHEDRAL_FULL := 0.75
## Seconds between shadows crossing a full house's window, and between a trapped ruin's dust puffs.
const SHADOW_EVERY := Vector2(6.0, 12.0)
const DUST_EVERY := Vector2(1.5, 2.5)
## A house resting people collapses on them: they die or are trapped as in a shelter (spec 3a ruling).
const REST_COLLAPSE_KILLS := true

## Windows lit when a house's slot count is not known yet (house_slots 0: no slotted mask loaded): lit() over this many.
const DEFAULT_SLOTS := 3
## Comfort: a house's windows change at most once in this many seconds (3 a second).
const LIGHT_GAP := 1.0 / 3.0
## house_fear while the one candle burns (1 in the dark, 0 once the windows come back).
const CANDLE_FEAR := 0.5
## house_boost of the full cathedral.
const CATHEDRAL_BOOST := 1.0
## Seconds a shadow takes to cross a full house's window (house_shadow 0 -> 1).
const SHADOW_SWEEP := 1.2
## A dust puff's life (s) and rise (px).
const DUST_LIFE := 1.2
const DUST_RISE := 10.0
## The door opening by house_door (shut, ajar, wide open, opening): width (screen px along the wall) and height (px), sized to read
## at zoom 0.5 (a dead family's ajar slit 2 px on screen, a fled family's wide black opening 4 px); the night wedge's strength.
const DOOR_W := [0, 4, 8, 2]
const DOOR_H := [0, 10, 11, 7]
const WEDGE_ALPHA := 0.35
## A fled family's open door by day: the floor inside, seen through it, this many px from the sill (light, in the sun).
const DOOR_FLOOR := 2
## At NIGHT a dark gap vanishes into a dark wall, so a dead or fled family's door gets a 1 px moonlit frame (posts and lintel,
## MOON_RIM) and a fled family's open door shows the floor inside in moonlight (MOON_FLOOR: sill, then the floor), not the sun's.
const MOON_RIM := Color("a9b4cc")
const MOON_FLOOR: Array[Color] = [Color("56607a"), Color("7d89a6")]
## The door and dust nodes redraw in stepped frames, as the smoke does.
const DRAW_STEP := 0.125
## A mark node sorts just after its house (TownLookDecor.SORT_AFTER).
const SORT_AFTER := 0.01

## A trapped ruin sent up a dust puff at ground point `at` (HouseSounds knocks with it).
signal dust_puffed(s: Structure, at: Vector2)

var registry: HouseRegistry
var town: Town
var _recs: Array[Rec] = []
## Structure -> Rec.
var _by := {}
var _poll := 0.0
var _draw_in := 0.0
var _day := false


## What HouseLife keeps per house: the live state sampled from the registry at its rate, and the timers.
class Rec:
	var s: Structure
	var seed := 0
	var state := 0
	## The windows its people light (registry.lit()), all of them for the full cathedral, 0 for a ruin, a dead or fled family.
	var live := 0
	var cathedral := false
	var trapped := 0
	var fright := false
	## The windows shown (house_lit): live, under fear, never changing faster than LIGHT_GAP.
	var shown := -1
	var since := 0.0
	var door := 0
	var door_left := 0.0
	## Fear: seconds since the danger landed (-1: none), how long the dark lasts, and how many fears it had (the hash's salt).
	var fear_t := -1.0
	var fear_dark := 0.0
	var fear_n := 0
	var shadow_t := -1.0
	var shadow_wait := -1.0
	var shadow_n := 0
	var dust_wait := 0.0
	var dust_n := 0
	## Rising puffs: [ground point, age].
	var dust: Array = []
	var mark: Mark
	var drawn_door := -1

## DAY's window strength at the active hour: an evening's and a dawn's lamps show more (TownHour).
static func day_window() -> float:
	return TownHour.pick(TownLook.active, &"window", DAY_WINDOW)


## The node a house's door and dust are drawn in, sorted just after it.
class Mark extends Node2D:
	var life: HouseLife
	var rec: Rec

	func _draw() -> void:
		life._draw_mark(self, rec)


func setup(reg: HouseRegistry, town_: Town) -> HouseLife:
	registry = reg
	town = town_
	y_sort_enabled = true
	_day = town != null and town.look == Town.Look.DAY
	if registry == null:
		return self
	for s in registry.houses():
		_add(s)
	registry.went_in.connect(_on_moved)
	registry.came_out.connect(_on_moved)
	if is_instance_valid(registry.crowd):
		registry.crowd.danger_landed.connect(_on_danger)
	var env: EnvironmentField = registry.env
	if is_instance_valid(env):
		env.structure_destroyed.connect(_on_destroyed)
		env.structure_restored.connect(_on_restored)
		env.structure_removed.connect(_on_removed)
	# Every field set at t = 0 (a capture shows each state from the start).
	_poll = 1.0 / HouseRegistry.HZ
	for r in _recs:
		_sample(r)
		_tick(r, 0.0)
	return self


## `moving`'s default: off under --flow-test or --capture, and headless.
static func motion_default() -> bool:
	var args := OS.get_cmdline_user_args()
	return not ("--flow-test" in args or "--capture" in args or DisplayServer.get_name() == "headless")


## A house's window slots for lit(): its house_slots once known, else DEFAULT_SLOTS.
static func slots_of(s: Structure) -> int:
	return s.house_slots if s.house_slots > 0 else DEFAULT_SLOTS


## The share of its window pool's strength a house shows (TownPools): its windows lit over its slots, 0 when none is; 1 while
## house_lit is -1 (as today).
static func pool_share(s: Structure) -> float:
	if s.house_lit < 0:
		return 1.0
	return clampf(float(s.house_lit) / slots_of(s), 0.0, 1.0)


## Puffs rising now, over every ruin.
func dust_count() -> int:
	var n := 0
	for r in _recs:
		n += r.dust.size()
	return n


func _process(delta: float) -> void:
	step(delta)


## Steps the registry, samples every house at the registry's rate (and a house at once when someone goes in or out of it), then
## runs the timers and sets the fields. While `moving` is off no timer runs: each house shows its state as at t = 0 (a door does
## not open, a fear stays dark, a trapped ruin shows its first puff).
func step(dt: float) -> void:
	if registry == null:
		return
	registry.step(dt)
	_poll -= dt
	if _poll <= 0.0:
		_poll = 1.0 / HouseRegistry.HZ
		for r in _recs:
			_sample(r)
	var mdt := dt if moving else 0.0
	_draw_in -= mdt
	var frame := _draw_in <= 0.0
	if frame:
		_draw_in = DRAW_STEP
	for r in _recs:
		_tick(r, mdt)
		_update_mark(r, frame)


func _add(s: Structure) -> void:
	if not is_instance_valid(s) or _by.has(s):
		return
	var r := Rec.new()
	r.s = s
	r.seed = int(s.footprint.position.x * 97.0) * 31 + int(s.footprint.position.y * 89.0)
	_recs.append(r)
	_by[s] = r


## The live state of `r` from the registry.
func _sample(r: Rec) -> void:
	var s := r.s
	if not is_instance_valid(s):
		return
	r.state = registry.state(s)
	r.cathedral = false
	if s.destroyed or r.state == HouseRegistry.State.DEAD or r.state == HouseRegistry.State.FLED:
		r.live = 0
	elif _is_cathedral(s) and float(registry.inside(s)) >= CATHEDRAL_FULL * registry.capacity(s):
		r.live = slots_of(s)
		r.cathedral = true
	else:
		r.live = registry.lit(s, slots_of(s))
	r.trapped = registry.trapped(s) if s.destroyed else 0
	r.fright = not s.destroyed and registry.frightened(s)


static func _is_cathedral(s: Structure) -> bool:
	return s.role == &"temple" or s.kind == Structure.Kind.TEMPLE


## A hashed span within `range_` for house `r` (salt picks the draw).
static func _span(r: Rec, range_: Vector2, salt: int) -> float:
	return lerpf(range_.x, range_.y, ArtKit.hash01(r.seed, salt))


## The timers of `r` advanced by `dt`, then its Structure fields and smoke level set.
func _tick(r: Rec, dt: float) -> void:
	var s := r.s
	if not is_instance_valid(s):
		return
	# Fear (spec 5.6): at night the windows go dark, then one candle, then back a window every FEAR_RETURN_STEP; by day the
	# smoke thins a level for the dark and the candle instead.
	var cap := -1
	var fear := 0.0
	var thin := false
	if r.fear_t >= 0.0:
		var t1 := r.fear_dark + FEAR_CANDLE
		if _day:
			thin = r.fear_t < t1
		elif r.fear_t < r.fear_dark:
			cap = 0
			fear = 1.0
		elif r.fear_t < t1:
			cap = 1
			fear = CANDLE_FEAR
		else:
			cap = 2 + int((r.fear_t - t1) / FEAR_RETURN_STEP)
		if (_day and not thin) or (not _day and cap > 1 and cap >= r.live):
			r.fear_t = -1.0
			cap = -1
		else:
			r.fear_t += dt
	var target := r.live if cap < 0 else mini(r.live, cap)
	if target != r.shown and (r.shown < 0 or not moving or r.since >= LIGHT_GAP):
		r.shown = target
		r.since = 0.0
	r.since += dt
	s.house_lit = r.shown
	s.house_fear = fear
	s.house_day = _day
	s.house_fast = r.fright
	s.house_boost = CATHEDRAL_BOOST if r.cathedral and cap < 0 else 0.0
	# The door: a dead family's ajar, a fled family's wide open, else open DOOR_OPEN after someone goes in or out.
	var door := 0
	if not s.destroyed:
		if r.state == HouseRegistry.State.DEAD:
			door = 1
		elif r.state == HouseRegistry.State.FLED:
			door = 2
		elif r.door_left > 0.0:
			door = 3
	r.door_left = maxf(r.door_left - dt, 0.0)
	r.door = door
	s.house_door = door
	# A shadow crosses a window of a full house, every SHADOW_EVERY (start to start).
	if r.state == HouseRegistry.State.FULL and not s.destroyed and r.live > 0 and r.shown == r.live:
		if r.shadow_wait < 0.0:
			r.shadow_n += 1
			r.shadow_wait = _span(r, SHADOW_EVERY, 100 + r.shadow_n)
		if r.shadow_t >= 0.0:
			r.shadow_t += dt / SHADOW_SWEEP
			if r.shadow_t >= 1.0:
				r.shadow_t = -1.0
		r.shadow_wait -= dt
		if r.shadow_wait <= 0.0 and dt > 0.0:
			r.shadow_t = 0.0
			r.shadow_n += 1
			r.shadow_wait += _span(r, SHADOW_EVERY, 100 + r.shadow_n)
	else:
		r.shadow_t = -1.0
		r.shadow_wait = -1.0
	s.house_shadow = r.shadow_t
	# Smoke by state: none for the empty, the dead and the fled, then thin, normal, thick.
	var level := 0
	match r.state:
		HouseRegistry.State.FEW:
			level = 1
		HouseRegistry.State.HALF:
			level = 2
		HouseRegistry.State.FULL:
			level = 3
	if thin:
		level = maxi(level - 1, 0)
	var smoke := town.smoke if town != null else null
	if smoke != null and int(smoke.levels.get(s, -9)) != level:
		smoke.levels[s] = level
	# Dust from a ruin someone is trapped under: a puff at once, then every DUST_EVERY.
	if r.trapped > 0 and s.destroyed:
		r.dust_wait -= dt
		if r.dust_wait <= 0.0:
			_puff(r)
			r.dust_wait += _span(r, DUST_EVERY, 500 + r.dust_n)
	else:
		r.dust_wait = 0.0
	for i in range(r.dust.size() - 1, -1, -1):
		r.dust[i][1] += dt
		if float(r.dust[i][1]) >= DUST_LIFE:
			r.dust.remove_at(i)


func _puff(r: Rec) -> void:
	var f := r.s.footprint
	r.dust_n += 1
	var at := Vector2(lerpf(f.position.x, f.end.x, ArtKit.hash01(r.seed, 600 + r.dust_n)),
		lerpf(f.position.y, f.end.y, ArtKit.hash01(r.seed, 700 + r.dust_n)))
	r.dust.append([at, 0.0])
	dust_puffed.emit(r.s, at)


## Shows, hides or redraws the mark of `r`: made the first time its house has a door open or dust to show.
func _update_mark(r: Rec, frame: bool) -> void:
	var want := r.door != 0 or not r.dust.is_empty()
	if not want:
		if r.mark != null and r.mark.visible:
			r.mark.visible = false
			r.drawn_door = -1
		return
	if r.mark == null:
		r.mark = Mark.new()
		r.mark.life = self
		r.mark.rec = r
		add_child(r.mark)
	r.mark.position = r.s.position + Vector2(0.0, SORT_AFTER)
	if not r.mark.visible:
		r.mark.visible = true
	if r.door != r.drawn_door or (frame and not r.dust.is_empty()):
		r.drawn_door = r.door
		r.mark.queue_redraw()


## A house's door and dust, in the mark's space.
func _draw_mark(c: Node2D, r: Rec) -> void:
	var s := r.s
	if not is_instance_valid(s):
		return
	var o := c.position
	if r.door != 0 and not s.destroyed:
		# Where the door is painted (HouseDoors): in the front, or in the wall that rises to the right.
		var side := HouseDoors.on() and HouseDoors.in_side(s.footprint)
		var g := HouseDoors.in_wall(s.footprint, side)
		var lit := r.door == 3 and not _day
		if lit:
			var along := Vector2(0.0, -1.0) if side else Vector2(1.0, 0.0)
			var out := Vector2(0.8, 0.0) if side else Vector2(0.0, 0.8)
			var wedge := PackedVector2Array([Iso.ground_to_screen(g - along * 0.1) - o, Iso.ground_to_screen(g + along * 0.1) - o,
				Iso.ground_to_screen(g + along * 0.35 + out) - o, Iso.ground_to_screen(g - along * 0.35 + out) - o])
			c.draw_colored_polygon(wedge, Color(ArtKit.GLOW, WEDGE_ALPHA))
		var moon := not _day and (r.door == 1 or r.door == 2)
		_draw_door(c, (Iso.ground_to_screen(g) - o).round(), r.door, ArtKit.GLOW_RIM if lit else ArtKit.VOID,
			r.door == 2, moon, side)
	if r.dust.is_empty():
		return
	var amb := 1.0
	if registry != null and is_instance_valid(registry.env) and registry.env.lights != null:
		amb = maxf(registry.env.lights.ambient, 0.3)
	for d: Array in r.dust:
		var t := float(d[1]) / DUST_LIFE
		var p := ((Iso.ground_to_screen(d[0]) - o) + Vector2(0.0, -t * DUST_RISE)).round()
		var size := roundf(lerpf(2.0, 5.0, t))
		var col := ArtKit.STONE_TOP.lerp(ArtKit.PLINTH[0], t) * amb
		col.a = 0.7 * (1.0 - t)
		c.draw_rect(Rect2(p - Vector2(size, size) * 0.5, Vector2(size, size)), col)


## The door opening of state `door` standing on the wall line through `base` (the front wall, its ground edge 1 px down for every
## 2 px along; the `side` wall 1 px up): one whole-pixel column per screen px, so the edges step as the art's do. `floor_in`: the bottom DOOR_FLOOR rows
## inside the side posts show the floor (a fled family's open door), lit by the sun or, with `moon`, the moon. `moon` (NIGHT, a
## dead or fled family): a 1 px MOON_RIM frame round the opening, posts one column out and the lintel one row up.
func _draw_door(c: Node2D, base: Vector2, door: int, col: Color, floor_in: bool, moon := false, side := false) -> void:
	var w: int = DOOR_W[door]
	var h: int = DOOR_H[door]
	var x0 := -int(w / 2.0)
	var floors: Array = MOON_FLOOR if moon else [ArtKit.SANDSTONE[1], ArtKit.SANDSTONE[0]]
	var edge := 1 if moon else 0
	for i: int in range(-edge, w + edge):
		var x: int = x0 + i
		var foot := base + Vector2(x, -floorf(float(x) * 0.5) if side else floorf(float(x) * 0.5))
		if i < 0 or i >= w:
			c.draw_rect(Rect2(foot + Vector2(0.0, -h - 1), Vector2(1.0, h + 1)), MOON_RIM)  # a post
			continue
		c.draw_rect(Rect2(foot + Vector2(0.0, -h), Vector2(1.0, h)), col)
		if moon:
			c.draw_rect(Rect2(foot + Vector2(0.0, -h - 1), Vector2(1.0, 1.0)), MOON_RIM)  # the lintel
		if floor_in and (moon or i > 0 and i < w - 1):
			c.draw_rect(Rect2(foot + Vector2(0.0, -DOOR_FLOOR), Vector2(1.0, 1.0)), floors[0])
			c.draw_rect(Rect2(foot + Vector2(0.0, 1 - DOOR_FLOOR), Vector2(1.0, DOOR_FLOOR - 1)), floors[1])


func _on_moved(s: Structure, _p: Person) -> void:
	var r: Rec = _by.get(s)
	if r == null:
		return
	if moving:
		r.door_left = DOOR_OPEN
	_sample(r)


## A power landed: every lived-in house within its radius plus FEAR_REACH of a point is frightened (spec 5.6).
func _on_danger(_key: String, points: Array, radius: float) -> void:
	for r in _recs:
		var s := r.s
		if not is_instance_valid(s) or s.destroyed:
			continue
		if not r.state in [HouseRegistry.State.FEW, HouseRegistry.State.HALF, HouseRegistry.State.FULL]:
			continue
		for g: Vector2 in points:
			var q := Vector2(clampf(g.x, s.footprint.position.x, s.footprint.end.x),
				clampf(g.y, s.footprint.position.y, s.footprint.end.y))
			if q.distance_to(g) <= radius + FEAR_REACH:
				r.fear_n += 1
				r.fear_dark = _span(r, FEAR_DARK, 300 + r.fear_n)
				r.fear_t = 0.0
				break


## Fallen or rebuilt: its passing timers end and it shows its state again at once.
func _on_destroyed(s: Structure, _kind = null) -> void:
	_reset(s)


func _on_restored(s: Structure) -> void:
	_reset(s)


func _reset(s: Structure) -> void:
	var r: Rec = _by.get(s)
	if r == null:
		return
	r.fear_t = -1.0
	r.door_left = 0.0
	r.shadow_t = -1.0
	r.shadow_wait = -1.0
	r.dust_wait = 0.0
	r.dust.clear()
	r.since = LIGHT_GAP
	_sample(r)
	_tick(r, 0.0)
	_update_mark(r, true)


func _on_removed(s: Structure) -> void:
	var r: Rec = _by.get(s)
	if r == null:
		return
	_by.erase(s)
	_recs.erase(r)
	if r.mark != null:
		r.mark.queue_free()
	if town != null and town.smoke != null:
		town.smoke.levels.erase(s)
