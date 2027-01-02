class_name Ambience
extends Node
## The town's own sound between the events (natural sound pass 2): a looped bed for the time of day -- by day the town at
## a distance, birds and a breeze; by night crickets, wind and the town far off -- a fire bed that swells with how much
## of the town is burning, and now and then a call somewhere near the camera, a bird by day, by night a call or a
## creaking tree. Without it every sound starts from silence and sounds pasted on.
##
## The crowd in a panic is three beds too (pass 3): an uneasy murmur once the first people run, then running and
## yelling, then the whole town in chaos, each a long loop with no voice in it that stands out -- and on top of them
## single cries, a scream or a man's yell from a running citizen near the camera, more often the more the town panics,
## each heard at its own distance and side. Before, one short loop with the same screams in it played every few seconds.
## Pass 4 made the beds full range and drier, with the feet of the running crowd under them for weight.
## Pass 5 added the soldiers' march, since removed (the user found it grating); their blows and orders are
## SoldierVoices, the animals AnimalVoices.
## Pass 6 lets a dog or cat near the camera call now and then (_animal_call()), by day and by night, and places fire
## where it burns (FireSounds): the town-wide fire bed is now the far-off part of it.
## The town's children (Children) are heard too: a frightened child's cry is its own (cry_cue()), and by day one at play
## near the camera laughs or shrieks now and then (_child_call()).
##
## A light rain (TownAir) has a bed of its own that comes and goes with it; the birds keep quiet meanwhile. A storm's is louder (HARD_RAIN),
## and its thunder rolls far off (amb_thunder), seconds after the sky lit up.
##
## The town's mood is heard (docs/superpowers/specs/2026-12-31-power-sounds.md): under TownMood's light the calm bed, the birds, the animals and the
## children give way to a wrong wind, then to a storm with something low under it, then to a town coming down; the aftermath has wind over the ruins,
## small fires, crows and one far bell. A great blow that shook the town (Sfx.shook) is answered: shutters, tiles and panes near it, then a dog far off.
##
## It only listens: it reads the town's look (TownLook.active), the fires (Crowd.fires), who is running (Crowd.citizens)
## and how much the town panics (Crowd.panic_level()), and never touches the world; its numbers come from its own rng.
## Crowd makes it when the mission's sound starts, and pauses and stops it. The beds play on the Ambience bus, which
## feeds SFX, so the Sounds slider rules them too.

const BUS := &"Ambience"
## The town at rest: these beds sink and go dull where Veil's shadow falls (VeilHush), on a bus of their own that feeds this one.
const HUSHED: Array[StringName] = [&"amb_day", &"amb_night", &"amb_autumn", &"amb_winter", &"amb_rain"]
## Gain a second the beds ease by, so a change of look or a fire dying swells or fades instead of jumping.
const EASE := 0.35
## The crowd's beds follow the panic faster: it already eases (Crowd.BED_EASE), and a stampede must be heard at once.
const CROWD_EASE := 1.5
## How far the time-of-day bed dips while the town panics: the panic bed takes over.
const PANIC_DIP := 0.6
## Summed fire intensity at which the fire bed is full (Crowd.fires: 1 is one building fully ablaze).
const FIRE_FULL := 3.0
## Panic level at which each crowd bed comes in and is full: the murmur first, the running crowd next, chaos last.
## The murmur thins as chaos takes over, by up to UNREST_DIP.
const UNREST_IN := Vector2(0.0, 0.3)
const PANIC_IN := Vector2(0.15, 0.65)
const CHAOS_IN := Vector2(0.55, 1.0)
const UNREST_DIP := 0.5
## Seconds between cries from the running crowd: CRY_SLOW when the panic has just begun (at CRY_FROM), CRY_FAST when
## the whole town runs; each gap varies by CRY_SPREAD either way. A cry comes from the nearest of CRY_PICKS running
## people drawn at random, so most are near the camera and some further off.
const CRY_FROM := 0.08
const CRY_SLOW := 2.6
const CRY_FAST := 0.35
const CRY_SPREAD := 0.4
const CRY_PICKS := 5
## Seconds between calls, by day and by night; none while the town panics past CALL_QUIET.
const DAY_CALLS := Vector2(5.0, 14.0)
const NIGHT_CALLS := Vector2(8.0, 20.0)
const CALL_QUIET := 0.35
## How far from the screen's centre a call can be, in screen pixels at zoom 1.
const CALL_SPREAD := Vector2(300.0, 170.0)
## The town's dogs and cats (natural sound pass 6): every ANIMAL_DAY (by night ANIMAL_NIGHT) seconds one of the
## ANIMAL_PICKS animals nearest the screen's centre, at random, barks or meows (AnimalVoices.Act.CALL), if it is within
## ANIMAL_REACH of the screen (a share of its centre-to-corner; a little past the edge is heard far off, muffled). None
## while the town panics past CALL_QUIET: the animals have their own cries then.
const ANIMAL_DAY := Vector2(6.0, 15.0)
const ANIMAL_NIGHT := Vector2(8.0, 18.0)
const ANIMAL_PICKS := 3
const ANIMAL_REACH := 1.3
## The children at play (Children): by day only, every CHILD_EVERY seconds one of the CHILD_PICKS children at play nearest
## the screen's centre, at random, laughs or shrieks (child_play), if it is within CHILD_REACH of the screen. None while
## the town panics past CALL_QUIET.
const CHILD_EVERY := Vector2(7.0, 16.0)
const CHILD_PICKS := 3
const CHILD_REACH := 1.3
## No bird calls while it rains harder than this (TownAir.falling, 0-1).
const BIRDS_HUSH := 0.3
## How many of the year's birds are left to call, by TownSeason; and what the snow leaves of the day's and the night's own bed, whose birds and
## crickets are gone with the summer.
const BIRDS_LEFT := [1.0, 0.6, 0.2]
const WINTER_LEFT := 0.4
## How much louder a storm's rain is (dB).
const HARD_RAIN := 4.0
## The mood (TownMood, 0-3) over which each of its beds comes in; the wrong wind and the storm thin out as the next takes over, to these shares. The calm
## bed gives up to MOOD_DIP of itself, and from CALM_ENDS on no bird, animal or child is heard at rest.
const UNEASY_IN := Vector2(0.4, 1.0)
const UNEASY_OUT := Vector2(1.5, 2.2)
const UNEASY_LEFT := 0.35
const STORM_IN := Vector2(1.2, 2.0)
const STORM_OUT := Vector2(2.4, 3.0)
const STORM_LEFT := 0.5
const RUIN_IN := Vector2(2.2, 3.0)
const MOOD_DIP := 0.7
const CALM_ENDS := 1.5
## The aftermath's bed over a town hardly touched, a share of what it is over one in ruins; seconds between crows; how grim it is when the bell tolls.
const AFTER_LEAST := 0.4
const CROW_EVERY := Vector2(0.6, 1.9)
const BELL_AT := 0.4
## What the town answers a great blow with: seconds until the rattle and until the dog, how far from the blow the rattle is (ground units), how far off
## the dog (a share of the screen's centre-to-corner), how often there is one, and the rest between two answers.
const RATTLE_IN := Vector2(0.25, 0.6)
const DOG_IN := Vector2(1.1, 2.2)
const RATTLE_NEAR := 5.0
const DOG_FAR := Vector2(1.1, 1.6)
const DOG_CHANCE := 0.7
const ANSWER_REST := 6.0

var _crowd: Crowd
var _players := {}
var _gain := {"amb_day": 0.0, "amb_night": 0.0, "amb_fire": 0.0, "amb_rain": 0.0, "amb_autumn": 0.0, "amb_winter": 0.0, "crowd_unrest": 0.0, "crowd_panic": 0.0, "crowd_chaos": 0.0,
	"mood_uneasy": 0.0, "mood_storm": 0.0, "mood_ruin": 0.0, "after_bed": 0.0}
var _rng := RandomNumberGenerator.new()
var _next_call := 3.0
var _next_cry := 0.0
var _next_animal := 4.0
var _next_child := 6.0
var _thunders := 0
var _stopped := false
var _answers: Array = []  ## [seconds left, cue, ground point] of the town's answer still to come
var _answer_rest := 0.0
var _next_crow := 0.8
var _tolled := false
## Fire where it burns (pass 6): the nearest burning buildings' own crackle, catching, cracking and dousing.
var _fire: FireSounds
var _hush := VeilHush.new()


func setup(crowd: Crowd) -> Ambience:
	_crowd = crowd
	_rng.randomize()
	for cue: StringName in _gain:
		var p := AudioStreamPlayer.new()
		p.bus = VeilHush.BUS if cue in HUSHED and AudioServer.get_bus_index(VeilHush.BUS) >= 0 else BUS
		p.stream = Sfx.load_stream(cue)
		p.volume_db = -80.0
		add_child(p)
		_players[cue] = p
	_fire = FireSounds.new().setup(crowd)
	add_child(_fire)
	if crowd.sfx is Sfx:
		(crowd.sfx as Sfx).shook.connect(_on_shook)
	return self


## What each bed is heading for: the time of day's bed (dipped under panic and as the mood darkens) and the year's wind over it, the fire bed, the rain's (dipped too), the crowd's
## three, the mood's three and the aftermath's, which silences the crowd and the moods.
static func targets(night: bool, panic: float, fire: float, rain := 0.0, mood := 0.0, after := 0.0, grim := 0.0, season := TownSeason.SUMMER) -> Dictionary:
	panic = clampf(panic, 0.0, 1.0)
	var calm := 1.0 - PANIC_DIP * panic
	var chaos := smoothstep(CHAOS_IN.x, CHAOS_IN.y, panic)
	var on := 1.0 - clampf(after, 0.0, 1.0)
	var bed := calm * (1.0 - MOOD_DIP * smoothstep(UNEASY_IN.x, STORM_OUT.x, mood)) * on
	var winter := season == TownSeason.WINTER
	var left := WINTER_LEFT if winter else 1.0
	return {"amb_day": 0.0 if night else bed * left, "amb_night": bed * left if night else 0.0,
		"amb_autumn": bed if season == TownSeason.AUTUMN else 0.0, "amb_winter": bed if winter else 0.0,
		"amb_fire": clampf(fire / FIRE_FULL, 0.0, 1.0) * (1.0 - 0.5 * (1.0 - on)), "amb_rain": clampf(rain, 0.0, 1.0) * calm,
		"crowd_unrest": smoothstep(UNREST_IN.x, UNREST_IN.y, panic) * (1.0 - UNREST_DIP * chaos) * on,
		"crowd_panic": smoothstep(PANIC_IN.x, PANIC_IN.y, panic) * on, "crowd_chaos": chaos * on,
		"mood_uneasy": smoothstep(UNEASY_IN.x, UNEASY_IN.y, mood) * lerpf(1.0, UNEASY_LEFT, smoothstep(UNEASY_OUT.x, UNEASY_OUT.y, mood)) * on,
		"mood_storm": smoothstep(STORM_IN.x, STORM_IN.y, mood) * lerpf(1.0, STORM_LEFT, smoothstep(STORM_OUT.x, STORM_OUT.y, mood)) * on,
		"mood_ruin": smoothstep(RUIN_IN.x, RUIN_IN.y, mood) * on,
		"after_bed": clampf(after, 0.0, 1.0) * lerpf(AFTER_LEAST, 1.0, clampf(grim, 0.0, 1.0))}


## Whether the town is at ease enough for a bird, an animal or a child at rest to be heard.
static func at_ease(mood: float, after: float) -> bool:
	return mood < CALM_ENDS and after <= 0.0


## The cry of a running person: a child's own, or a grown-up's.
static func cry_cue(child: bool) -> StringName:
	return &"child_cry" if child else &"crowd_cry"


## Whether `p` is one of the town's children at play: alive, calm and out of doors where it can be seen.
static func at_play(p: Person) -> bool:
	return is_instance_valid(p) and p.is_alive() and p.is_child() and p.mind == Person.Mind.CALM and not p.inside and p.visible


## Seconds until the next cry at this panic level, before its random spread; none (INF) below CRY_FROM.
static func cry_gap(panic: float) -> float:
	if panic < CRY_FROM:
		return INF
	return lerpf(CRY_SLOW, CRY_FAST, inverse_lerp(CRY_FROM, 1.0, minf(panic, 1.0)))


func pause(paused: bool) -> void:
	for p: AudioStreamPlayer in _players.values():
		p.stream_paused = paused
	if _fire != null:
		_fire.pause(paused)


## Silence for good (the mission is quitting): nothing restarts it.
func stop() -> void:
	_stopped = true
	for p: AudioStreamPlayer in _players.values():
		p.stop()
	if _fire != null:
		_fire.stop()
	_hush.stop()


func _exit_tree() -> void:
	_hush.stop()


func _process(delta: float) -> void:
	if _stopped or _crowd == null:
		return
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam != null:
		_hush.step(delta, _crowd, cam.get_screen_center_position(), get_viewport().get_visible_rect().size * 0.5 / cam.zoom)
	var night: bool = TownLook.active == Town.Look.NIGHT
	var fire := 0.0
	if _crowd.fires != null:
		for f: Dictionary in _crowd.fires.fires.values():
			fire += float(f.get("intensity", 0.0))
	var want := targets(night, _crowd.panic_level(), fire, TownAir.falling, TownMood.heard_mood, TownMood.heard_after, TownMood.heard_grim, TownSeason.now if TownSounds.wanted() else TownSeason.SUMMER)
	var city := City.current()
	var town := city == null or city.town_ambience()
	if not town:
		want["amb_day"] = 0.0
		want["amb_night"] = 0.0
		want["amb_autumn"] = 0.0
		want["amb_winter"] = 0.0
	for cue: StringName in _gain:
		_gain[cue] = move_toward(_gain[cue], want[cue], (CROWD_EASE if String(cue).begins_with("crowd_") else EASE) * delta)
		var p: AudioStreamPlayer = _players[cue]
		if _gain[cue] <= 0.001:
			if p.playing:
				p.stop()
			continue
		if not p.playing and not p.stream_paused:
			# Start somewhere in the loop, so a fresh mission does not always open on the same second of it.
			p.play(_rng.randf() * p.stream.get_length())
		p.volume_db = float(Sfx.CATALOG[cue].get("db", 0.0)) + linear_to_db(_gain[cue]) + (HARD_RAIN * TownAir.hard if cue == &"amb_rain" else 0.0) + (VeilHush.bed_db() if cue in HUSHED else 0.0)
	if TownMood.heard_after <= 0.0:
		_cries(delta, _crowd.panic_level())
	_answer(delta)
	if _fire != null:
		_fire.step(delta)
	if not town:
		return
	if TownAir.thunders > _thunders and _crowd.sfx != null:
		_call(&"amb_thunder")
	_thunders = TownAir.thunders
	if TownMood.heard_after > 0.0:
		_mourning(delta, TownMood.heard_after, TownMood.heard_grim)
	if not at_ease(TownMood.heard_mood, TownMood.heard_after) or VeilHush.now > VeilHush.STILL:
		return
	_animal_call(delta, night)
	_child_call(delta, night)
	_next_call -= delta
	if _next_call <= 0.0:
		var span := NIGHT_CALLS if night else DAY_CALLS
		_next_call = _rng.randf_range(span.x, span.y)
		if _crowd.panic_level() < CALL_QUIET and _crowd.sfx != null and (night or TownAir.falling < BIRDS_HUSH) and birds_call(night):
			_call(&"amb_night_call" if night else &"amb_bird")


## Whether a bird due to call is there to do so: fewer in autumn, few in winter; the night's are the year round's.
func birds_call(night: bool) -> bool:
	return night or not TownSounds.wanted() or _rng.randf() < float(BIRDS_LEFT[TownSeason.now])


## Now and then one of the running people cries out, more often the more the town panics.
func _cries(delta: float, panic: float) -> void:
	var gap := cry_gap(panic)
	if gap == INF or _crowd.sfx == null:
		_next_cry = 0.0
		return
	_next_cry -= delta
	if _next_cry > 0.0:
		return
	_next_cry = gap * _rng.randf_range(1.0 - CRY_SPREAD, 1.0 + CRY_SPREAD)
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var centre := Iso.screen_to_ground(cam.get_screen_center_position())
	var running: Array[Person] = []
	for p in _crowd.citizens:
		if is_instance_valid(p) and p.is_alive() and (p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE):
			running.append(p)
	if running.is_empty():
		return
	var who: Person = null
	for i in CRY_PICKS:
		var p: Person = running[_rng.randi() % running.size()]
		if who == null or p.ground_pos.distance_squared_to(centre) < who.ground_pos.distance_squared_to(centre):
			who = p
	_crowd.sfx.play(cry_cue(who.is_child()), who.ground_pos)


## By day, now and then a child at play near the camera laughs or shrieks.
func _child_call(delta: float, night: bool) -> void:
	_next_child -= delta
	if _next_child > 0.0:
		return
	_next_child = _rng.randf_range(CHILD_EVERY.x, CHILD_EVERY.y)
	if night or _crowd.sfx == null or _crowd.panic_level() >= CALL_QUIET:
		return
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var centre := cam.get_screen_center_position()
	var reach := maxf((get_viewport().get_visible_rect().size * 0.5 / cam.zoom).length(), 1.0)
	var near: Array = []  # [screen distance, child]
	for p in _crowd.citizens:
		if not at_play(p):
			continue
		var d := (Iso.ground_to_screen(p.ground_pos) - centre).length() / reach
		if d < CHILD_REACH:
			near.append([d, p])
	if near.is_empty():
		return
	near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var who: Person = near[_rng.randi() % mini(CHILD_PICKS, near.size())][1]
	_crowd.sfx.play(&"child_play", who.ground_pos)


## Now and then a dog barks or a cat meows near the camera.
func _animal_call(delta: float, night: bool) -> void:
	_next_animal -= delta
	if _next_animal > 0.0:
		return
	var span := ANIMAL_NIGHT if night else ANIMAL_DAY
	_next_animal = _rng.randf_range(span.x, span.y)
	if _crowd.sfx == null or _crowd.animals == null or _crowd.panic_level() >= CALL_QUIET:
		return
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var pool := _crowd.animals.living()
	if pool.is_empty():
		return
	var centre := cam.get_screen_center_position()
	var reach := maxf((get_viewport().get_visible_rect().size * 0.5 / cam.zoom).length(), 1.0)
	var near: Array = []  # [screen distance, animal]
	for a in pool:
		var d := (Iso.ground_to_screen(a.ground_pos) - centre).length() / reach
		if d < ANIMAL_REACH and not a.hypnotized():
			near.append([d, a])
	if near.is_empty():
		return
	near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var who: Animal = near[_rng.randi() % mini(ANIMAL_PICKS, near.size())][1]
	_crowd.animals.voices.say(_crowd.sfx, who, AnimalVoices.Act.CALL)


## A great blow at `at` shook the town: it answers, unless it just did.
func _on_shook(at: Vector2) -> void:
	var city := City.current()
	if _stopped or not (city == null or city.town_ambience()) or TownMood.heard_after > 0.0:
		return
	shaken(at, _crowd != null and _crowd.animals != null and not _crowd.animals.living().is_empty())


## Queues the answer to a blow at `at`: the rattle near it, and with `dogs` in the town now and then one far off.
func shaken(at: Vector2, dogs: bool) -> void:
	if _answer_rest > 0.0:
		return
	_answer_rest = ANSWER_REST
	_answers.append([_rng.randf_range(RATTLE_IN.x, RATTLE_IN.y), &"town_rattle", at + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, RATTLE_NEAR)])
	if dogs and _rng.randf() < DOG_CHANCE:
		_answers.append([_rng.randf_range(DOG_IN.x, DOG_IN.y), &"dog_bark", Vector2.INF])


func _answer(delta: float) -> void:
	_answer_rest = maxf(_answer_rest - delta, 0.0)
	for a: Array in _answers.duplicate():
		a[0] = float(a[0]) - delta
		if float(a[0]) > 0.0:
			continue
		_answers.erase(a)
		if _crowd.sfx == null:
			continue
		if a[2] != Vector2.INF:
			_crowd.sfx.play(a[1], a[2])
			continue
		var cam := get_viewport().get_camera_2d()
		if cam != null:
			var reach := (get_viewport().get_visible_rect().size * 0.5 / cam.zoom).length() * _rng.randf_range(DOG_FAR.x, DOG_FAR.y)
			_crowd.sfx.play(a[1], Iso.screen_to_ground(cam.get_screen_center_position() + Vector2.from_angle(_rng.randf() * TAU) * reach))


## The aftermath: crows over the ruins, and one stroke of a far bell once the light has turned; neither over a town hardly touched.
func _mourning(delta: float, after: float, grim: float) -> void:
	if _crowd.sfx == null or grim < Aftermath.HARDLY:
		return
	_next_crow -= delta
	if _next_crow <= 0.0:
		_next_crow = _rng.randf_range(CROW_EVERY.x, CROW_EVERY.y) / maxf(grim, 0.35)
		_call(&"after_crow")
	if not _tolled and after >= 1.0 and grim >= BELL_AT:
		_tolled = true
		_call(&"after_bell")


## A call somewhere near the camera, so it is heard at its distance and side.
func _call(cue: StringName) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var off := Vector2(_rng.randf_range(-1.0, 1.0) * CALL_SPREAD.x, _rng.randf_range(-1.0, 1.0) * CALL_SPREAD.y) / cam.zoom
	_crowd.sfx.play(cue, Iso.screen_to_ground(cam.get_screen_center_position() + off))
