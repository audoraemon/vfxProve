class_name TownSounds
extends Node2D
## The living town (docs/superpowers/specs/2027-01-01-living-town-sound.md): what stands, runs and works in the town is heard from where it is.
## Three kinds of sound. The water, the mills, the carts on the stones and the voices of the market (LOOPS) each have a voice of their own at the nearest point of the nearest one: the river, the west
## branch's fall, the fountains, a mill's wheel or its sails, the quay, and in the rain the drops on the river and on the nearest roof. Work (WORK) is
## heard at the very frame the picture strikes: the smith's hammer, the axe, the hoe, the broom, the oars of a boat and the hooves of a donkey. The farm animals (CALLS)
## call now and then, the nearest first: hens in their yards, a cock at dawn, the sheep and the cows; a duck is heard when its head goes under; and a
## herd or a flock that takes fright is heard doing so.
## Nearer is louder: by the distance on the screen, and by how near the camera is (zoom_db()). Far off it is muffled (Sfx's three buses), sooner so in
## the snow. A panic, a dark mood and the aftermath take the water down (hush()) and silence the animals; the work stops by itself, for they run.
## It only reads the town and changes nothing, with random numbers of its own. DAY and NIGHT looks only, and silent in FLOW, --capture and headless
## runs, as the house sounds are. `--town-sound=off`: the town as it was.

signal sounded(cue: StringName, at: Vector2)

## So many of the town's people are looked at a frame, for who is at work: the whole town in about a third of a second. The loops are gone over one a
## frame too, so that no frame bears it all.
const LOOKED_AT := 16
## How fast a voice fades (linear gain a second), and how fast one slides to another place of its water (px a second).
const EASE := 0.8
const SLIDE := 700.0
## Voices of each loop, how far off it is still given one (a share of the screen's centre-to-corner), and its level at night, when the town is quiet.
const LOOPS := {
	&"river_loop": {"voices": 1, "reach": 1.5, "night": 1.5},
	&"fall_loop": {"voices": 1, "reach": 1.8, "night": 1.5},
	&"fountain_loop": {"voices": 2, "reach": 1.1, "night": 1.5},
	&"watermill_loop": {"voices": 1, "reach": 1.2, "night": -2.0},
	&"windmill_loop": {"voices": 1, "reach": 1.2, "night": -2.0},
	&"quay_loop": {"voices": 1, "reach": 1.2, "night": 1.0},
	&"rain_river": {"voices": 1, "reach": 1.3, "night": 0.0},
	&"rain_roof": {"voices": 2, "reach": 0.9, "night": 0.0},
	&"cart_loop": {"voices": 2, "reach": 0.95, "night": 0.0},
	&"market_loop": {"voices": 1, "reach": 1.2, "night": -4.0},
	&"street_lute": {"voices": 1, "reach": 0.95, "night": -2.0},
	&"street_fiddle": {"voices": 1, "reach": 0.95, "night": -2.0},
	&"street_drum": {"voices": 1, "reach": 0.95, "night": -2.0},
}
## What plays the music of the street (StreetLife.shows()): the act, and its tune.
const TUNES := {&"lute": &"street_lute", &"fiddle": &"street_fiddle", &"drum": &"street_drum", &"ring": &"street_drum"}
## The market is heard from the middle of its people, when this many stand calm before its stalls or behind them; within so far of a stall.
const MARKET_FROM := 6
const MARKET_NEAR := 1.6
## A donkey's hooves are heard within this; four beats to its walk (CartTraffic.stride_of()), and one so softer than the next (dB).
const HOOF_REACH := 0.8
const HOOF_REST := 0.09
const RAINS := [&"rain_river", &"rain_roof"]
## The move and the design (its first letters; "" for any) -> the frame in which the tool strikes, and what is heard.
const WORK := [
	[&"trade", "craft_a", 4, &"anvil_hit"],
	[&"trade", "farmer", 3, &"hoe_dig"],
	[&"trade", "bellkeeper", 3, &"broom_sweep"],
	[&"sweep", "", 3, &"broom_sweep"],
	[&"chop", "", 4, &"axe_split"],
]
## So many of those at work are listened to, this far off; the same work of two people is not heard closer together than this (seconds).
const HANDS := 6
const WORK_REACH := 1.15
const WORK_REST := 0.16
## A blow is up to this much quieter than the hardest (dB): no two alike.
const BLOW_SPREAD := 5.0
const UNSEEN := -1
## The ear gets used to one who works on and on: each blow of theirs is so much softer than the one before (dB), down to this much.
const USED_TO := 0.35
const USED_MOST := 6.0
## Boats listened to within this, and how much softer a barge's pole is than an oar (dB).
const BOAT_REACH := 0.95
const POLE_DB := -5.0
## Each animal: seconds between two calls by day and by night (0, 0: silent then), and how far off it is heard.
const CALLS := {
	&"hen_cluck": {"day": Vector2(5.0, 13.0), "night": Vector2.ZERO, "reach": 0.9},
	&"rooster_crow": {"day": Vector2(55.0, 120.0), "night": Vector2.ZERO, "reach": 2.2},
	&"sheep_baa": {"day": Vector2(5.0, 14.0), "night": Vector2(25.0, 60.0), "reach": 1.3},
	&"cow_moo": {"day": Vector2(9.0, 24.0), "night": Vector2(40.0, 90.0), "reach": 1.4},
	&"goose_honk": {"day": Vector2(9.0, 26.0), "night": Vector2.ZERO, "reach": 1.1},
	&"goat_bleat": {"day": Vector2(8.0, 22.0), "night": Vector2(50.0, 110.0), "reach": 1.1},
	&"pig_grunt": {"day": Vector2(4.0, 11.0), "night": Vector2(30.0, 80.0), "reach": 0.8},
	&"raven_caw": {"day": Vector2(12.0, 34.0), "night": Vector2.ZERO, "reach": 1.3},
	&"dove_coo": {"day": Vector2(6.0, 18.0), "night": Vector2.ZERO, "reach": 0.8},
	&"kids_play": {"day": Vector2(3.0, 8.0), "night": Vector2.ZERO, "reach": 1.0},
}
## Whose call it is (Critters.KINDS).
const CRIES := {&"goose_honk": "goose", &"goat_bleat": "goat", &"pig_grunt": "pig", &"raven_caw": "raven", &"dove_coo": "pigeon"}
## Birds that fly up together are heard once, and what it sounds like.
const RISES := {"pigeon": &"pigeon_flush", "raven": &"raven_caw"}
const CHEER_REACH := 1.2
## A duck that dips its head is heard within this, and not another for so many seconds.
const DIP_REACH := 0.8
const DIP_REST := 1.6
## At dawn the cock crows so often.
const DAWN_CROW := Vector2(7.0, 19.0)
## One of so many of the nearest calls.
const PICKS := 3
const FRIGHT_REST := 4.0
## Cows that bolt, and sheep that do.
const BOLTS := [&"herd_bolt", &"flock_bolt"]
## Over this much panic no animal calls at ease (Ambience.CALL_QUIET).
const PANIC_LEFT := 0.45
const MOOD_LEFT := 0.6
const AFTER_LEFT := 0.6
## The zoom at which a sound has its own level, and how far closer and farther change it (dB).
const ZOOM_EVEN := 1.3
const ZOOM_DB := Vector2(-4.0, 3.0)
## In the snow everything is heard as from this much farther off, and softer (dB).
const SNOW_FAR := 1.45
const SNOW_DB := -2.0

## Whether anything sounds: as the house sounds, and `--town-sound=off`.
static var on := HouseSounds.default_on() and wanted()


## `--town-sound=off`: neither these sounds nor the year's own wind (Ambience).
static func wanted() -> bool:
	return not ("--town-sound=off" in OS.get_cmdline_user_args())


class Voice:
	var cue: StringName
	var player: AudioStreamPlayer2D
	## Which source it follows ("" when free), where that is on the screen, and its gain now and wanted.
	var source := ""
	var at := Vector2.ZERO
	var gain := 0.0
	var want := 0.0


var town: Town
var _crowd: Crowd
var _voices: Array[Voice] = []
var _rng := RandomNumberGenerator.new()
var _turn := 0
## Where the look at the people has got to, and those found at work so far.
var _at := 0
var _found: Array = []
var _cues: Array = LOOPS.keys()
var _clock := 0.0
var _waters: Array[Rect2] = []
## The structures that sound (they may be freed): cue -> Array of them.
var _stands := {}
## The nearest at work: [Person, its WORK row, how many blows it had struck when last looked at (UNSEEN: not yet), and how many of
## them were heard].
var _hands: Array = []
## The moves of WORK (places in PeopleArt.ANIMS).
var _anims := {}
var _last := {}
var _next := {}
var _beats := {}
## How many hoofbeats each donkey has gone (by its cart).
var _steps := {}
var _yards: Array[Vector2] = []
var _bolting := {}
var _flushed := false
var _risen := {}
## Who was last asked for the street's cheers.
var _street: StreetLife
## The ducks that have their heads under now (instance ids).
var _dipped := {}


func setup(crowd: Crowd, town_: Town) -> TownSounds:
	town = town_
	_crowd = crowd
	name = "TownSounds"
	_rng.randomize()
	for row: Array in WORK:
		_anims[PeopleArt.ANIMS.find(row[0])] = true
	for cue: StringName in CALLS:
		_next[cue] = _rng.randf_range(1.0, 1.0 + (CALLS[cue].day as Vector2).x)
	if TownHour.active == TownHour.DAWN:
		_next[&"rooster_crow"] = _rng.randf_range(2.0, 6.0)
	_waters = TownMist.water_rects()
	if HouseYards.on():
		for g in City.current().gardens():
			if HouseYards.kind_at(g.position) == HouseYards.HENS:
				_yards.append(g.get_center())
	return self


## The structures of the town that sound, read once it stands: its fountains (a well is still) and its mills.
func _survey() -> void:
	_stands = {&"fountain_loop": [], &"watermill_loop": [], &"windmill_loop": []}
	if _crowd == null or _crowd._env == null:
		return
	for s in _crowd._env.structures():
		if s.kind == Structure.Kind.FOUNTAIN and s.art_tag != &"well":
			_stands[&"fountain_loop"].append(s)
		elif s.art_tag == &"watermill":
			_stands[&"watermill_loop"].append(s)
		elif s.art_tag == &"windmill":
			_stands[&"windmill_loop"].append(s)


## The level (dB) for how near the camera is.
static func zoom_db(zoom: float) -> float:
	return clampf(5.0 * log(maxf(zoom, 0.01) / ZOOM_EVEN) / log(2.0), ZOOM_DB.x, ZOOM_DB.y)


## What is left (0-1) of the water and the mills under a panic (0-1), a dark mood (0-3) and in the aftermath (0-1): less, and never nothing.
static func hush(panic: float, mood: float, after: float) -> float:
	return lerpf(1.0, PANIC_LEFT, clampf(panic, 0.0, 1.0)) * lerpf(1.0, MOOD_LEFT, smoothstep(0.5, 3.0, mood)) * lerpf(1.0, AFTER_LEFT, clampf(after, 0.0, 1.0))


## Whether an animal calls at ease.
static func calm(panic: float, mood: float, after: float) -> bool:
	return panic < Ambience.CALL_QUIET and Ambience.at_ease(mood, after)


## The WORK row of one drawn as `design` in the move `anim` (its PeopleArt.ANIMS index), or [].
static func work_of(design: String, anim: int) -> Array:
	for row: Array in WORK:
		if PeopleArt.ANIMS.find(row[0]) == anim and design.begins_with(row[1]):
			return row
	return []


static func snowed() -> bool:
	return TownSeason.now == TownSeason.WINTER


func _process(delta: float) -> void:
	step(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		for v in _voices:
			v.player.stream_paused = what == NOTIFICATION_PAUSED


func step(delta: float) -> void:
	if not on or _crowd == null or not City.current().town_ambience():
		stop()
		return
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam == null:
		return
	hear(delta, cam.get_screen_center_position(), maxf((get_viewport().get_visible_rect().size * 0.5 / cam.zoom).length(), 1.0), cam.zoom.x)


## The town as heard from `centre` (a screen point) with `reach` px to the screen's corner at `zoom`.
func hear(delta: float, centre: Vector2, reach: float, zoom: float) -> void:
	_clock += delta
	if _crowd.street != _street:
		_street = _crowd.street
		if is_instance_valid(_street):
			_street.cheered.connect(_on_cheered)
	_turn = (_turn + 1) % (_cues.size() + 1)
	if _turn < _cues.size():
		_assign(_cues[_turn], centre, reach)
	else:
		_frights(centre, reach, zoom)
	_gather(centre, reach)
	_loops(delta, centre, reach, zoom)
	_work(zoom)
	_oars(centre, reach, zoom)
	_hooves(centre, reach, zoom)
	if calm(_crowd.panic_level(), TownMood.heard_mood, TownMood.heard_after) and VeilHush.now <= VeilHush.STILL:
		_calls(delta, centre, reach, zoom)


func stop() -> void:
	for v in _voices:
		v.player.stop()
		v.gain = 0.0
		v.want = 0.0
		v.source = ""


# ---- the water and the mills ----

## Every source of `cue`: [its name, where it is on the screen], the river's at the point of it nearest to ground point `g`.
func sources(cue: StringName, g: Vector2) -> Array:
	var out: Array = []
	match cue:
		&"river_loop", &"rain_river":
			if cue == &"rain_river" and TownAir.falling <= 0.05:
				return out
			# One voice for all the water: a river and its branch are one sound, and it slides from the one to the other.
			var best := Vector2.INF
			for r in _waters:
				var p := g.clamp(r.position, r.end)
				if best == Vector2.INF or p.distance_squared_to(g) < best.distance_squared_to(g):
					best = p
			if best != Vector2.INF:
				out.append(["water", Iso.ground_to_screen(best)])
		&"fall_loop":
			var b := City.current().landmark(&"river_west")
			if b.has_area() and TownFall.on():
				out.append(["fall", Iso.ground_to_screen(Vector2(b.position.x + b.size.x * TownFall.AT, b.position.y))])
		&"quay_loop":
			var d := City.current().landmark(&"dock")
			if d.has_area():
				out.append(["quay", Iso.ground_to_screen(d.get_center())])
		&"rain_roof":
			if TownAir.falling > 0.05 and _crowd._env != null:
				for s in _crowd._env.near(g, 7.0):
					if not s.destroyed and s.kind == Structure.Kind.HOUSE:
						out.append([str(s.get_instance_id()), Iso.ground_to_screen(s.center())])
		&"cart_loop":
			if is_instance_valid(_crowd.carts):
				for c in _crowd.carts.carts:
					if CartTraffic.rolls(c):
						out.append([str(c.get_instance_id()), Iso.ground_to_screen(c.at)])
		&"market_loop":
			var there := market()
			if there != Vector2.INF:
				out.append(["market", Iso.ground_to_screen(there)])
		&"street_lute", &"street_fiddle", &"street_drum":
			if is_instance_valid(_crowd.street):
				for s: Array in _crowd.street.shows():
					if TUNES.get(s[0], &"") == cue:
						out.append(["%s %s" % s, Iso.ground_to_screen(s[1])])
		_:
			for s: Variant in _stands.get(cue, []):
				if is_instance_valid(s) and not s.destroyed:
					out.append([str(s.get_instance_id()), Iso.ground_to_screen(s.center())])
	return out


## Where the market is heard from: the middle of those who buy and sell there in peace; Vector2.INF when there are too few.
func market() -> Vector2:
	var stalls := City.current().stalls()
	if stalls.is_empty():
		return Vector2.INF
	var all: Rect2 = stalls[0]
	for r: Rect2 in stalls:
		all = all.merge(r)
	all = all.grow(MARKET_NEAR)
	var sum := Vector2.ZERO
	var n := 0
	for one: Variant in _crowd.citizens:
		if is_instance_valid(one) and one.is_alive() and not one.inside and one.visible and one.mind == Person.Mind.CALM and all.has_point(one.ground_pos) \
				and one.last_place in [RoutineManager.Place.ERRAND, RoutineManager.Place.WORK]:
			sum += one.ground_pos
			n += 1
	return sum / n if n >= MARKET_FROM else Vector2.INF


## Gives the voices of `cue` to its nearest sources; one that has none any more, or none in reach, fades.
func _assign(cue: StringName, centre: Vector2, reach: float) -> void:
	if _stands.is_empty():
		_survey()
	_ensure_voices()
	var near: Array = []
	for s: Array in sources(cue, Iso.screen_to_ground(centre)):
		var d := (s[1] as Vector2).distance_to(centre) / reach
		if d < float(LOOPS[cue].reach):
			near.append([d, s[0], s[1]])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var chosen := {}
	for k in mini(int(LOOPS[cue].voices), near.size()):
		chosen[near[k][1]] = near[k][2]
	var free: Array[Voice] = []
	for v in _voices:
		if v.cue != cue:
			continue
		if chosen.has(v.source):
			v.at = chosen[v.source]
			v.want = 1.0
			chosen.erase(v.source)
		else:
			v.want = 0.0
			if v.gain <= 0.001:
				free.append(v)
	for source: String in chosen:
		if free.is_empty():
			break
		var v: Voice = free.pop_back()
		v.source = source
		v.at = chosen[source]
		v.want = 1.0
		v.player.position = v.at


func _loops(delta: float, centre: Vector2, reach: float, zoom: float) -> void:
	var left := hush(_crowd.panic_level(), TownMood.heard_mood, TownMood.heard_after)
	var night: bool = TownLook.active == Town.Look.NIGHT
	for v in _voices:
		var want := v.want * left * (clampf(TownAir.falling, 0.0, 1.0) if v.cue in RAINS else 1.0)
		v.gain = move_toward(v.gain, want, EASE * delta)
		var p := v.player
		if v.gain <= 0.001:
			if p.playing:
				p.stop()
			if v.want <= 0.0:
				v.source = ""
			continue
		p.position = p.position.move_toward(v.at, SLIDE * delta)
		var row: Dictionary = LOOPS[v.cue]
		p.volume_db = float(Sfx.CATALOG[v.cue].get("db", 0.0)) + linear_to_db(v.gain) + zoom_db(zoom) + (float(row.night) if night else 0.0) + (SNOW_DB if snowed() else 0.0) + VeilHush.town_db()
		var bus := bus_of(p.position.distance_to(centre) / reach)
		if p.bus != bus:
			p.bus = bus
		if not p.playing and not p.stream_paused and p.is_inside_tree():
			p.play(_rng.randf() * p.stream.get_length())


## The bus for something `share` of the way to the screen's corner; the snow takes the edge off it sooner.
static func bus_of(share: float) -> StringName:
	return Sfx.bus_at(share * (SNOW_FAR if snowed() else 1.0) * VeilHush.further())


func _ensure_voices() -> void:
	if not _voices.is_empty():
		return
	for cue: StringName in LOOPS:
		for i in int(LOOPS[cue].voices):
			var v := Voice.new()
			v.cue = cue
			v.player = AudioStreamPlayer2D.new()
			v.player.bus = Sfx.BUS
			v.player.max_distance = Sfx.MAX_DISTANCE
			v.player.attenuation = 1.0
			v.player.stream = Sfx.load_stream(cue, _rng)
			add_child(v.player)
			_voices.append(v)


## How loud (0-1) `cue` is heading, its loudest voice.
func want_of(cue: StringName) -> float:
	var most := 0.0
	for v in _voices:
		if v.cue == cue:
			most = maxf(most, v.want)
	return most


## The sources the voices of `cue` follow.
func following(cue: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	for v in _voices:
		if v.cue == cue and v.want > 0.0:
			out.append(v.source)
	return out


# ---- work ----

## Looks at the next few of the town's people; once round, the nearest found at a work that is heard are those listened to.
func _gather(centre: Vector2, reach: float) -> void:
	var last := mini(_at + LOOKED_AT, _crowd.citizens.size())
	for i in range(_at, last):
		var one: Variant = _crowd.citizens[i]
		if not is_instance_valid(one):
			continue
		var p: Person = one
		if not p.is_alive() or p.inside or not p.visible or p.mind != Person.Mind.CALM:
			continue
		var d := Iso.ground_to_screen(p.ground_pos).distance_to(centre) / reach
		if d > WORK_REACH:
			continue
		var anim := p._sprite_pose_code() >> 2 & 31
		if not _anims.has(anim):
			continue
		var row := work_of(p.design_worn(), anim)
		if not row.is_empty():
			_found.append([d, p, row])
	_at = last
	if _at < _crowd.citizens.size():
		return
	_at = 0
	_found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var was := {}
	for h: Array in _hands:
		if is_instance_valid(h[0]):
			was[h[0].get_instance_id()] = h
	_hands.clear()
	for k in mini(HANDS, _found.size()):
		var p: Variant = _found[k][1]
		if is_instance_valid(p):
			_hands.append(was.get(p.get_instance_id(), [p, _found[k][2], UNSEEN, 0]))
			_hands[-1][1] = _found[k][2]
	_found.clear()


## Each blow at the frame it is seen in. A person's frames count on and on (they wrap only where they are drawn), so a clip's blows are counted too:
## one more than when he was last looked at, and he has just struck.
func _work(zoom: float) -> void:
	for h: Array in _hands:
		var p: Variant = h[0]
		if not is_instance_valid(p) or not p.is_alive() or p.inside:
			continue
		var blows := blows_of(p, h[1])
		if blows > int(h[2]) and int(h[2]) > UNSEEN:
			_strike(h[1][3], p.ground_pos, zoom_db(zoom) - _rng.randf() * BLOW_SPREAD - minf(int(h[3]) * USED_TO, USED_MOST), WORK_REST)
			h[3] = int(h[3]) + 1
		h[2] = blows


## How many blows of the work `row` the move he shows has had since it began (0 when he shows another).
static func blows_of(p: Person, row: Array) -> int:
	var code := p._sprite_pose_code()
	var anim := code >> 2 & 31
	if anim != PeopleArt.ANIMS.find(row[0]):
		return 0
	var n: int = PeopleArt.info(p.design_worn())[4][code & 127]
	return maxi(0, floori(float((code >> 7) - int(row[2])) / float(maxi(n, 1))) + 1)


## The oars' blades and the bargeman's pole as they go into the water.
func _oars(centre: Vector2, reach: float, zoom: float) -> void:
	var river: Variant = town.river_life if town != null else null
	if not is_instance_valid(river):
		return
	var now := {}
	for b: RiverLife.Boat in river.boats:
		if b.way == 0 or b.sunk >= 0.0:
			continue
		var beat := int(b.t / (RiverLife.PUSH if b.poled() else RiverLife.STROKE))
		var id := b.get_instance_id()
		now[id] = beat
		if beat != int(_beats.get(id, beat)) and Iso.ground_to_screen(b.at).distance_to(centre) / reach < BOAT_REACH:
			_strike(&"oar_stroke", b.at, zoom_db(zoom) + (POLE_DB if b.poled() else 0.0), WORK_REST)
	_beats = now


## The hooves of the donkeys that walk before their carts.
func _hooves(centre: Vector2, reach: float, zoom: float) -> void:
	var now := {}
	if is_instance_valid(_crowd.carts):
		for c in _crowd.carts.carts:
			if c.kind != CartTraffic.Kind.DONKEY or not c.walks:
				continue
			var beat := int(c.walked / CartTraffic.stride_of(c) * 4.0)
			var id := c.get_instance_id()
			now[id] = beat
			if beat != int(_steps.get(id, beat)) and Iso.ground_to_screen(c.beast).distance_to(centre) / reach < HOOF_REACH:
				_strike(&"donkey_hoof", c.beast, zoom_db(zoom) - (3.0 if beat % 2 == 0 else 0.0) - _rng.randf() * 2.0, HOOF_REST)
	_steps = now


## Plays `cue` at ground point `at`, unless it was heard less than `rest` seconds ago.
func _strike(cue: StringName, at: Vector2, db: float, rest: float) -> void:
	if _clock - float(_last.get(cue, -INF)) < rest:
		return
	_last[cue] = _clock
	sounded.emit(cue, at)
	if _crowd.sfx != null:
		_crowd.sfx.play(cue, at, db + (SNOW_DB if snowed() else 0.0) + VeilHush.town_db())


# ---- the animals ----

## Where those are who may call with `cue`, in ground points.
func callers(cue: StringName) -> PackedVector2Array:
	var out := PackedVector2Array()
	match cue:
		&"hen_cluck", &"rooster_crow":
			for y in _yards:
				out.append(y)
			if _has_critters():
				out.append_array(town.critters.where("hen" if cue == &"hen_cluck" else "cock"))
		&"kids_play":
			if is_instance_valid(_crowd.street):
				out.append_array(_crowd.street.playing())
		&"sheep_baa", &"cow_moo":
			if town != null and is_instance_valid(town.herds):
				for b in town.herds.beasts():
					if b.cow == (cue == &"cow_moo") and b.state < Herds.BOLTING:
						out.append(b.at)
		_:
			if CRIES.has(cue) and _has_critters():
				out.append_array(town.critters.where(CRIES[cue]))
	return out


func _has_critters() -> bool:
	return town != null and is_instance_valid(town.critters)


## The street cheers when a show it liked is over.
func _on_cheered(at: Vector2) -> void:
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if not on or cam == null:
		return
	var reach := maxf((get_viewport().get_visible_rect().size * 0.5 / cam.zoom).length(), 1.0)
	if Iso.ground_to_screen(at).distance_to(cam.get_screen_center_position()) / reach < CHEER_REACH:
		_strike(&"street_cheer", at, zoom_db(cam.zoom.x), 0.5)


static func gap(cue: StringName, night: bool, hour: int) -> Vector2:
	if cue == &"rooster_crow" and hour == TownHour.DAWN and not night:
		return DAWN_CROW
	return CALLS[cue].night if night else CALLS[cue].day


func _calls(delta: float, centre: Vector2, reach: float, zoom: float) -> void:
	var night: bool = TownLook.active == Town.Look.NIGHT
	for cue: StringName in CALLS:
		var span := gap(cue, night, TownHour.active)
		if span == Vector2.ZERO:
			continue
		_next[cue] = float(_next[cue]) - delta
		if float(_next[cue]) > 0.0:
			continue
		_next[cue] = _rng.randf_range(span.x, span.y)
		var near := _nearest(callers(cue), centre, reach, float(CALLS[cue].reach))
		if not near.is_empty():
			_strike(cue, near[_rng.randi() % mini(PICKS, near.size())], zoom_db(zoom), 0.0)


## Those of `points` within `most` of the screen, the nearest first.
static func _nearest(points: PackedVector2Array, centre: Vector2, reach: float, most: float) -> PackedVector2Array:
	var near: Array = []
	for g in points:
		var d := Iso.ground_to_screen(g).distance_to(centre) / reach
		if d < most:
			near.append([d, g])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out := PackedVector2Array()
	for n: Array in near:
		out.append(n[1])
	return out


## A herd that bolts and a flock that takes off are heard, once each time; and a duck's head going under.
func _frights(centre: Vector2, reach: float, zoom: float) -> void:
	if town == null:
		return
	for cue: StringName in BOLTS:
		var run := PackedVector2Array()
		if is_instance_valid(town.herds):
			for b in town.herds.beasts():
				if b.state == Herds.BOLTING and b.cow == (cue == &"herd_bolt"):
					run.append(b.at)
		run = _nearest(run, centre, reach, 1.5)
		if not run.is_empty() and not _bolting.get(cue, false):
			_strike(cue, run[0], zoom_db(zoom), FRIGHT_REST)
		_bolting[cue] = not run.is_empty()
	var up := PackedVector2Array()
	var dips := {}
	if is_instance_valid(town.river_life):
		for d in town.river_life.ducks:
			if d.fear > 0.0:
				up.append(d.at)
			elif d.col == RiverLife.Col.DIP or d.col == RiverLife.Col.TAIL:
				dips[d.get_instance_id()] = true
				if not _dipped.has(d.get_instance_id()) and Iso.ground_to_screen(d.at).distance_to(centre) / reach < DIP_REACH:
					_strike(&"duck_dabble", d.at, zoom_db(zoom), DIP_REST)
	_dipped = dips
	up = _nearest(up, centre, reach, 1.3)
	if not up.is_empty() and not _flushed:
		_strike(&"duck_flush", up[0], zoom_db(zoom), FRIGHT_REST)
	_flushed = not up.is_empty()
	if _has_critters():
		for kind: String in RISES:
			var risen := _nearest(town.critters.rising(kind), centre, reach, 1.1)
			if not risen.is_empty() and not _risen.get(kind, false):
				_strike(RISES[kind], risen[0], zoom_db(zoom), FRIGHT_REST)
			_risen[kind] = not risen.is_empty()
