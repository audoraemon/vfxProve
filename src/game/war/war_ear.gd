class_name WarEar
extends Node2D
## The battlefield as it is heard from where the camera stands (docs/superpowers/specs/2027-01-01-battle-sound.md). Near, single blows at the very frame the blade is down: steel on steel, a blade in a board,
## an arrow that leaves, one that strikes, a man who falls. Far, one great roar that grows with the men who fight. Under both lie the beds (BEDS): the open field's wind, the host on its way in its harness,
## the thick of the fight, the horses, the tower's wheels; each is one voice that follows the nearest of its kind. Since docs/superpowers/specs/2027-01-02-war-sound-in-a-mans-ears.md the battle has
## parts (WarTale: the wait, the arrows, the meeting, the grind, the breaking, the quiet), each host its own voices, and the camera a man beside it (WarMan). What is near goes through the bus WarNear, the
## beds through WarBed, which leaves a gap for it and gives way under each blow.
## It reads the battle and changes nothing in it, with random numbers of its own. WarSound owns it, and it is silent on the bench. No marching steps.

## The beds: how far off each is heard (screen px at zoom 1), how fast it swells and dies down (linear gain a second), whether it goes dull when its source is off the screen.
const BEDS := {
	&"war_field": {"far": INF, "up": 0.25, "down": 0.25, "dulls": false},
	&"war_after": {"far": INF, "up": 0.16, "down": 0.3, "dulls": false},
	&"war_host": {"far": 2200.0, "up": 0.3, "down": 0.25, "dulls": false},
	&"war_roar": {"far": 3200.0, "up": 0.34, "down": 0.16, "dulls": false},
	&"war_fray": {"far": 1000.0, "up": 0.6, "down": 0.45, "dulls": true},
	&"war_gallop": {"far": 2600.0, "up": 0.6, "down": 0.6, "dulls": true},
	&"war_tower_roll": {"far": 1300.0, "up": 0.8, "down": 1.2, "dulls": true},
}
const BUS_BED := &"WarBed"
## When the lines hold their breath every bed sinks this fast.
const HUSH := 1.6
## The music lies so much lower (dB) while the fight is at its full.
const MUSIC_UNDER := -4.0
## A bed slides to where its source now is at so many px a second.
const SLIDE := 900.0
## The roar is at its full with so many at the blade, the fray with so many within FRAY_NEAR (ground) of the nearest of them, the host with so many on their way, the horses with so many at a ride.
const ROAR_FROM := 3
const ROAR_FULL := 90
const FRAY_FULL := 22
const FRAY_NEAR := 5.0
const HOST_FULL := 420
const RIDE_FULL := 44
## What is left of the field's wind and of the host when the roar is at its full, and of the host when it stands.
const FIELD_LEFT := 0.45
const HOST_LEFT := 0.3
const HOST_STANDS := 0.45
## Faster than this (ground a second) a squad or an engine is on its way, and a rider rides.
const MOVES := 0.06
const RIDES := 1.6

## The swing is in the file: a blow's sound begins so long before the blade is down (tools/audio/battle.py, LEAD).
const LEAD := 0.11
## What is heard of a blow, by what it met. A knight's and the Champion's blow on steel is the heavy one. One blow in MAIL on steel or cloth finds rings of mail.
const MET := {WarFight.Hit.STEEL: &"war_steel", WarFight.Hit.WOOD: &"war_board", WarFight.Hit.CLOTH: &"war_body"}
## The gates: so many seconds at the least and at the most between two of a kind. Of all that fell due meanwhile the nearest is heard, if it is not older than LATE.
const GATES := {
	&"blow": Vector2(0.12, 0.3), &"voice": Vector2(0.7, 1.7), &"fall": Vector2(1.1, 2.6), &"loose": Vector2(0.09, 0.22), &"by": Vector2(0.5, 1.3), &"in": Vector2(0.09, 0.24),
	&"scream": Vector2(9.0, 16.0), &"dying": Vector2(14.0, 24.0), &"horse": Vector2(6.0, 12.0),
}
const LATE := 0.07
## While men fight hand to hand, arrows that leave and come down are heard so many times more seldom: the blades need the room.
const ARROWS_REST := 3.0
## Blows come in bursts: after so many of them there is a gap of so many seconds more, in which a man is heard.
const PAUSE := 0.2
const PAUSE_FOR := Vector2(0.25, 0.6)
## Not every blow is beside the ear: up to so much softer (dB), most of them little.
const DEPTH := 8.0
## Who falls is heard alone: no other voice for so long.
const FALL_ALONE := 1.0
const MAIL := 0.3
## Of all blows so many draw a grunt from him who struck, and so many a cry from him who was struck; so many who fall scream, and so many are heard dying a little later. So many arrows are heard going by, and
## so many horses struck at scream.
const GRUNT := 0.32
const HURT := 0.22
const SCREAM := 0.3
const DYING := 0.5
const SHRIEK := 0.25
const BY := 0.4
## Each host has its own voices: ours (and the town's), and Halcyon's, deeper.
const VOICES := {
	&"effort": [&"war_effort", &"war_effort_host"], &"hurt": [&"war_hurt", &"war_hurt_host"], &"fall": [&"war_fall", &"war_fall_host"], &"call": [&"war_call", &"war_call_host"],
	&"cry": [&"war_cry", &"war_cry_host"],
}
## What is heard now and then (WarTale.RARE) comes from about here: men who stand, men who fight, horses, or where the last fight was.
const FROM_HORSES := [&"war_snort", &"war_neigh"]
const FROM_DEAD := [&"war_dying", &"war_sob", &"war_raven"]
const ABOUT := 2.5
## Single blows are heard at their own level at this zoom, so much softer a halving farther off (dB), no louder than the last, and not at all under BLOWS_FROM.
const ZOOM_EVEN := 1.0
const ZOOM_STEP := 8.0
const ZOOM_MOST := 3.0
const BLOWS_FROM := 0.5
## So many looses within WINDOW are a company's volley, heard as one; and not two volleys closer than VOLLEY_REST.
const VOLLEY := 4
const WINDOW := 0.25
const VOLLEY_REST := 1.1
## The lines meet: so many come to blows after REST seconds without as many. And a cry goes up when so many more join within RISE seconds.
const MEET := 8
const REST := 12.0
const JOIN := 16
const RISE := 6.0
const CRY_REST := 22.0

## It listens so often (seconds): every picture at 60 a second, every other one at 120.
const EVERY := 0.016
## The battle's own files lie here. They are loaded on other threads while the host is still far off: a first roar read from the disk held up a frame by 28 ms.
const FILES := "res://assets/audio/war/"

## Whether the beds sound: as the house sounds (silent in FLOW, --capture and headless runs).
static var on := HouseSounds.default_on()


class Bed:
	var cue: StringName
	var player: Node  # an AudioStreamPlayer2D; the field's own an AudioStreamPlayer, for it is everywhere
	var at := Vector2.INF  # (on the screen's ground)
	var want := 0.0
	var gain := 0.0


## Where the camera is ([centre on the screen, reach in px to its corner, zoom]); a test sets it.
var view := []
## How many are at the blade, where their middle is and where the nearest of them.
var fighting := 0
var middle := Vector2.INF
var nearest := Vector2.INF

var _dref: WeakRef
var _play := Callable()
var _rng := RandomNumberGenerator.new()
var _beds := {}
var _clock := 0.0
var _waited := 0.0
## The blows on their way: [when it is heard, its gate, cue, ground point, dB].
var _due: Array = []
var _open := {}
var _loosed: Array[Vector2] = []
var _loosed_from := 0.0
var _volley_at := -INF
var _turn := 0
var _look := {}
var _engine_was := {}
var _engine_in := 0.0
var _horses := 0
var _fought_at := -INF
var _cry_at := -INF
var _was := PackedInt32Array()
var _was_in := 0.0
## Files still on their way, and those that are here (held, so that the first play finds them).
var _coming := PackedStringArray()
var _here: Array[Resource] = []
## Which part of the battle it is, and the man beside the camera.
var tale := WarTale.new()
var man: WarMan
## Where the last fight was, when each rare sound is next due, and how long ago all squads were last looked at.
var _dead_at := Vector2.INF
var _rare_at := {}
var _told_at := 0.0
var _gap := INF
var _host_at := Vector2.INF
var _host_side := 0
var _horse_at := Vector2.INF


## `play` is WarSound's: play(cue, ground point, dB).
func setup(d: CrusadeDirector, play: Callable) -> WarEar:
	name = "WarEar"
	_dref = weakref(d)
	_play = play
	_rng.randomize()
	_begin_look()
	man = WarMan.new().setup(on)
	add_child(man)
	if on:
		_send_for_files()
	return self


## The beds last: they are fetched first (_fetch takes from the end).
func _send_for_files() -> void:
	for loops in [false, true]:
		for cue: StringName in Sfx.CATALOG:
			if bool(Sfx.CATALOG[cue].get("loop", false)) != loops or not String(Sfx.CATALOG[cue].path).begins_with(FILES):
				continue
			for path in Sfx.paths_for(cue):
				if ResourceLoader.load_threaded_request(path) == OK:
					_coming.append(path)


## One file a frame.
func _fetch() -> void:
	if _coming.is_empty():
		return
	var path := _coming[-1]
	var how := ResourceLoader.load_threaded_get_status(path)
	if how == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	if how == ResourceLoader.THREAD_LOAD_LOADED:
		_here.append(ResourceLoader.load_threaded_get(path))
	_coming.remove_at(_coming.size() - 1)


func _exit_tree() -> void:
	for path in _coming:
		ResourceLoader.load_threaded_get(path)
	_coming.clear()
	Music.set_under(0.0)


func _director() -> CrusadeDirector:
	return _dref.get_ref() as CrusadeDirector if _dref != null else null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		for b: Bed in _beds.values():
			b.player.stream_paused = what == NOTIFICATION_PAUSED


func _process(delta: float) -> void:
	_waited += delta
	if _waited >= EVERY:
		step(_waited)
		_waited = 0.0


func step(delta: float) -> void:
	var d := _director()
	if d == null or d.benching:
		hush()
		return
	_clock += delta
	_fetch()
	if is_inside_tree():
		var cam := get_viewport().get_camera_2d()
		if cam != null:
			view = [cam.get_screen_center_position(), maxf((get_viewport().get_visible_rect().size * 0.5 / cam.zoom).length(), 1.0), cam.zoom.x]
	if view.is_empty():
		return
	_look_on(d)
	_engines(d, delta)
	_volleys()
	_now_and_then()
	_sound_due()
	_sound_beds(delta)
	man.step(delta, tale.fear, tale.held, _men_here(), view[2], tale.part == WarTale.Part.WAITING or tale.part == WarTale.Part.ARROWS)


## Everything stops at once.
func hush() -> void:
	_due.clear()
	_loosed.clear()
	man.hush()
	Music.set_under(0.0)
	for b: Bed in _beds.values():
		b.player.stop()
		b.gain = 0.0
		b.want = 0.0


# ---- what the fight tells ----

## A blow was struck on him who stands at `at`: heard when the blade is down. `hit` is what it met, as the sparks show it; `by` the side of him who struck, `on_side` of him who was struck, `ridden` whether he sits
## on a horse.
func blow(at: Vector2, arm: WarFight.Arm, hit: WarFight.Hit, by := WarSquad.SIDE_OURS, on_side := WarSquad.SIDE_HALCYON, ridden := false) -> void:
	if arm == WarFight.Arm.NONE:
		return
	var cue: StringName = &"war_heavy" if arm == WarFight.Arm.HEAVY and hit == WarFight.Hit.STEEL else MET[hit]
	if cue != &"war_heavy" and hit != WarFight.Hit.WOOD and _rng.randf() < MAIL:
		cue = &"war_mail"
	_later(WarFight.BLADE_DOWN - LEAD, &"blow", cue, at, 0.0 if arm != WarFight.Arm.POINT else -2.0)
	var who := _rng.randf()
	if who < GRUNT:
		_later(WarFight.BLADE_DOWN - 0.1, &"voice", voice_of(&"effort", by), at)
	elif who < GRUNT + HURT:
		_later(WarFight.BLADE_DOWN + 0.05, &"voice", voice_of(&"hurt", on_side), at)
	if ridden and _rng.randf() < SHRIEK:
		_later(WarFight.BLADE_DOWN + 0.1, &"horse", &"war_shriek", at)


## The voice of `kind` (VOICES) of a man of `side`.
static func voice_of(kind: StringName, side: int) -> StringName:
	return VOICES[kind][1 if side == WarSquad.SIDE_HALCYON else 0]


## Someone of `side` died at `at`, by a blade or an arrow: his cry cut short, now and then a scream instead, and now and then one hears him a while longer.
func fell(at: Vector2, side := WarSquad.SIDE_OURS) -> void:
	_dead_at = at
	if _rng.randf() < SCREAM and _clock >= float(_open.get(&"scream", -INF)):
		_later(WarFight.BLADE_DOWN + 0.06, &"scream", &"war_scream", at)
	else:
		_later(WarFight.BLADE_DOWN + 0.06, &"fall", voice_of(&"fall", side), at)
	if _rng.randf() < DYING:
		_later(_rng.randf_range(1.8, 3.5), &"dying", &"war_dying", at)


## A great thing came down at `at` (a stone, the gate): whoever stands beside it hears nothing for a moment.
func struck(at: Vector2) -> void:
	if not view.is_empty():
		man.stunned(_off(at), view[2])


## A shot left the string at `from` and comes down at `to` in `seconds`.
func loosed(from: Vector2, to: Vector2, bolt: bool, seconds: float) -> void:
	if _loosed.is_empty():
		_loosed_from = _clock
	_loosed.append(from)
	tale.shot()
	_later(0.0, &"loose", &"war_xbow" if bolt else &"war_bow", from)
	if seconds > 0.35 and _rng.randf() < BY:
		_later(seconds * 0.55, &"by", &"war_arrow_by", from.lerp(to, 0.6))


## An arrow struck at `to`: the ground, if nobody tells otherwise (arrow_met) in the same moment.
func arrow_in(to: Vector2) -> void:
	_later(0.04, &"in", &"war_arrow_in", to)


## An arrow struck a man of `side` at `at`, who has `meets` before him.
func arrow_met(at: Vector2, meets: WarFight.Hit, side: int) -> void:
	_later(0.0, &"in", &"war_arrow_man" if meets == WarFight.Hit.CLOTH else &"war_arrow_shield", at)
	if meets == WarFight.Hit.CLOTH and _rng.randf() < HURT:
		_later(0.08, &"voice", voice_of(&"hurt", side), at)


func _later(wait: float, gate: StringName, cue: StringName, at: Vector2, db := 0.0) -> void:
	if view.is_empty() or float(view[2]) < BLOWS_FROM or not _seen(at):
		return
	_due.append([_clock + wait, gate, cue, at, db])


## Whether men stand or fight about the middle of the screen: then there is one beside the camera.
func _men_here() -> bool:
	return (nearest != Vector2.INF and _off(nearest) < 0.6) or (_host_at != Vector2.INF and _off(_host_at) < 0.6) or (tale.part == WarTale.Part.SILENCE and _dead_at != Vector2.INF and _off(_dead_at) < 0.6)


## The small things of this part of the battle, each when its time has come and from where it would come.
func _now_and_then() -> void:
	if tale.held:
		return
	var rows: Dictionary = WarTale.RARE[tale.part]
	for cue: StringName in rows:
		var rest: Vector2 = rows[cue]
		if not _rare_at.has(cue):
			_rare_at[cue] = _clock + _rng.randf_range(0.3, 1.0) * rest.y
		if _clock < float(_rare_at[cue]):
			continue
		_rare_at[cue] = _clock + _rng.randf_range(rest.x, rest.y)
		var at := _host_at
		if FROM_HORSES.has(cue):
			at = _horse_at
		elif FROM_DEAD.has(cue):
			at = _dead_at
		elif tale.part == WarTale.Part.GRIND or tale.part == WarTale.Part.BREAKING:
			at = nearest
		if at == Vector2.INF:
			continue
		at += Vector2(_rng.randf_range(-ABOUT, ABOUT), _rng.randf_range(-ABOUT, ABOUT))
		if _off(at) < 1.1 and float(view[2]) >= BLOWS_FROM:
			_play.call(voice_of(&"call", _host_side) if cue == &"war_call" else cue, at, zoom_db(view[2]) - 4.0 * clampf(_off(at), 0.0, 1.0))


## Whether the ground point `at` is on the screen or close by.
func _seen(at: Vector2) -> bool:
	return _off(at) < 1.1


## How far the ground point `at` is from the middle of the screen, as a share of the way to its corner.
func _off(at: Vector2) -> float:
	return Iso.ground_to_screen(at).distance_to(view[0]) / float(view[1])


## The level (dB) of a single blow for how near the camera is.
static func zoom_db(zoom: float) -> float:
	return minf(ZOOM_STEP * log(maxf(zoom, 0.01) / ZOOM_EVEN) / log(2.0), ZOOM_MOST)


## Of what is due behind each gate that stands open, the nearest is heard and the rest let go.
func _sound_due() -> void:
	if _due.is_empty():
		return
	var best := {}
	for i in range(_due.size() - 1, -1, -1):
		var row: Array = _due[i]
		if _clock < float(row[0]):
			continue
		if _clock < float(_open.get(row[1], -INF)):
			if _clock - float(row[0]) > LATE:
				_due.remove_at(i)
			continue
		_due.remove_at(i)
		if not best.has(row[1]) or _off(row[3]) < _off(best[row[1]][3]):
			best[row[1]] = row
	for gate: StringName in best:
		var row: Array = best[gate]
		var rest: Vector2 = GATES[gate]
		_open[gate] = _clock + _rng.randf_range(rest.x, rest.y) * (ARROWS_REST if (gate == &"in" or gate == &"loose") and fighting >= WarTale.FIGHT else 1.0)
		var deep := 0.0
		if gate == &"blow":
			deep = DEPTH * pow(_rng.randf(), 1.5)
			if _rng.randf() < PAUSE:
				_open[gate] += _rng.randf_range(PAUSE_FOR.x, PAUSE_FOR.y)
		elif gate == &"fall" or gate == &"scream":
			_open[&"voice"] = maxf(float(_open.get(&"voice", 0.0)), _clock + FALL_ALONE)
			_open[&"fall"] = maxf(float(_open.get(&"fall", 0.0)), _clock + FALL_ALONE)
		_play.call(row[2], row[3], float(row[4]) - deep + zoom_db(view[2]) - 4.0 * clampf(_off(row[3]), 0.0, 1.0))


## Many strings at once are one volley, heard from their middle; and from farther off than a single bow.
func _volleys() -> void:
	if _loosed.is_empty() or _clock - _loosed_from < WINDOW:
		return
	if _loosed.size() >= VOLLEY and _clock - _volley_at >= VOLLEY_REST:
		_volley_at = _clock
		var sum := Vector2.ZERO
		for at in _loosed:
			sum += at
		_play.call(&"war_volley", sum / float(_loosed.size()), zoom_db(maxf(view[2], 0.85)) + minf(float(_loosed.size() - VOLLEY) * 0.25, 4.0))
		_open[&"loose"] = _clock + 0.35
	_loosed.clear()


# ---- the looks at the field ----

func _begin_look() -> void:
	_look = {"n": 0, "sum": Vector2.ZERO, "off": INF, "at": Vector2.INF, "thick": 0, "men": 0.0, "host_off": INF, "host": Vector2.INF, "side": 0, "horse_off": INF, "horse": Vector2.INF, "broken": 0, "ours": PackedVector2Array(), "theirs": PackedVector2Array(), "comes": false, "ride": 0, "ride_off": INF, "ride_at": Vector2.INF}


## One squad a frame: who of them fights, whether they are on their way, and whether they ride. When all were looked at, the beds are told.
func _look_on(d: CrusadeDirector) -> void:
	var i := _turn
	_turn += 1
	for list: Array[WarSquad] in [d.halcyon, d.ours]:
		if i < list.size():
			_look_at(list[i])
			return
		i -= list.size()
	_turn = 0
	_told(d)
	_begin_look()


func _look_at(sq: WarSquad) -> void:
	if sq == null or sq.offstage:
		return
	var eye := Iso.screen_to_ground(view[0])
	var rider := Vector2.INF
	var live := 0
	for p in sq.members():
		live += 1
		if rider == Vector2.INF and WarFight.rides(p.design_worn()):
			rider = p.ground_pos
		if p.mind != Person.Mind.FIGHT:
			continue
		_look.n += 1
		_look.sum += p.ground_pos
		var far := p.ground_pos.distance_squared_to(eye)
		if far < float(_look.off):
			_look.off = far
			_look.at = p.ground_pos
		if nearest != Vector2.INF and p.ground_pos.distance_squared_to(nearest) < FRAY_NEAR * FRAY_NEAR:
			_look.thick += 1
	var speed := sq.lead_speed_now()
	if live > 0 and sq.broken():
		_look.broken += 1
	elif live > 0:
		_look["theirs" if sq.side == WarSquad.SIDE_HALCYON else "ours"].append(sq.lead())
		_look.comes = _look.comes or speed > MOVES
	if rider != Vector2.INF:
		if rider.distance_squared_to(eye) < float(_look.horse_off):
			_look.horse_off = rider.distance_squared_to(eye)
			_look.horse = rider
		if speed > RIDES:
			_look.ride += live
			if rider.distance_squared_to(eye) < float(_look.ride_off):
				_look.ride_off = rider.distance_squared_to(eye)
				_look.ride_at = rider
		return
	var men := sq.alive_count()
	if men == 0:
		return
	_look.men += float(men) * (1.0 if speed > MOVES else HOST_STANDS)
	var far_host := sq.lead().distance_squared_to(eye)
	if far_host < float(_look.host_off):
		_look.host_off = far_host
		_look.host = sq.lead()
		_look.side = sq.side


## All were looked at: what each bed is to be, and whether the lines have just met.
func _told(d: CrusadeDirector) -> void:
	fighting = _look.n
	middle = _look.sum / float(fighting) if fighting > 0 else Vector2.INF
	nearest = _look.at
	if nearest != Vector2.INF:
		_dead_at = nearest
	_host_at = _look.host
	_host_side = _look.side
	_horse_at = _look.horse
	_gap = gap_between(_look.ours, _look.theirs) if _look.comes else INF
	tale.tell(_clock - _told_at, fighting, _look.broken, _gap, d.phase != CrusadeDirector.Phase.BATTLE)
	_told_at = _clock
	var bed := tale.beds()
	var roar := roar_of(fighting) * float(bed.roar)
	Music.set_under(MUSIC_UNDER * roar)
	_want(&"war_field", (1.0 - (1.0 - FIELD_LEFT) * roar) * float(bed.field), Vector2.ZERO)
	_want(&"war_after", (1.0 - roar) * float(bed.after), Vector2.ZERO)
	_want(&"war_roar", roar, middle)
	_want(&"war_fray", share(int(_look.thick), FRAY_FULL) if fighting >= ROAR_FROM else 0.0, nearest)
	_want(&"war_host", clampf(sqrt(float(_look.men) / float(HOST_FULL)), 0.0, 1.0) * (1.0 - (1.0 - HOST_LEFT) * roar) * float(bed.host), _look.host)
	_want(&"war_gallop", share(int(_look.ride), RIDE_FULL), _look.ride_at)
	if d.strays != null and is_instance_valid(d.strays):
		if d.strays.horses > _horses and not d.strays.strays.is_empty():
			_play.call(&"war_ride_by", d.strays.strays.back().at, -7.0 + zoom_db(view[2]))
			_play.call(&"war_shriek" if _rng.randf() < 0.5 else &"war_neigh", d.strays.strays.back().at, -3.0 + zoom_db(view[2]))
		_horses = d.strays.horses
	if d.phase == CrusadeDirector.Phase.BATTLE:
		_meet()


## How near (ground) the nearest two of these places are to each other; INF when a side has none.
static func gap_between(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var least := INF
	for x in a:
		for y in b:
			least = minf(least, x.distance_squared_to(y))
	return sqrt(least) if least < INF else INF


## The roar (0-1) of `n` at the blade.
static func roar_of(n: int) -> float:
	return 0.0 if n < ROAR_FROM else clampf(sqrt(float(n) / float(ROAR_FULL)), 0.0, 1.0)


static func share(n: int, full: int) -> float:
	return clampf(sqrt(float(n) / float(full)), 0.0, 1.0)


func _meet() -> void:
	if fighting >= MEET:
		if _clock - _fought_at > REST:
			_play.call(&"war_meet", nearest, 0.0)
			_cry(nearest)
			_play.call(&"war_cry_host", nearest, -1.0)
		_fought_at = _clock
	if _clock >= _was_in:
		_was_in = _clock + 1.0
		_was.append(fighting)
		if _was.size() > int(RISE):
			if fighting - _was[0] >= JOIN:
				_cry(middle)
			_was.remove_at(0)


func _cry(at: Vector2) -> void:
	if _clock - _cry_at >= CRY_REST:
		_cry_at = _clock
		_play.call(&"war_cry", at, 0.0)


## The tower and the ram on their way: the nearer of those that roll.
func _engines(d: CrusadeDirector, delta: float) -> void:
	_engine_in -= delta
	if _engine_in > 0.0:
		return
	var past := 0.3 - _engine_in
	_engine_in = 0.3
	var best := Vector2.INF
	var loud := 0.0
	for e: Variant in [d.tower, d.ram]:
		if not is_instance_valid(e):
			continue
		var now: Vector2 = e.ground_pos
		var was: Vector2 = _engine_was.get(e.get_instance_id(), now)
		_engine_was[e.get_instance_id()] = now
		if now.distance_to(was) > MOVES * past and (best == Vector2.INF or _off(now) < _off(best)):
			best = now
			loud = 1.0 if e is WarTower else 0.6
	_want(&"war_tower_roll", loud, best)


# ---- the beds ----

func _want(cue: StringName, share_: float, at: Vector2) -> void:
	if not _beds.has(cue):
		if not _coming.is_empty() and _coming.has(String(Sfx.CATALOG[cue].path)):
			return
		var b := Bed.new()
		b.cue = cue
		if BEDS[cue].far == INF:
			b.player = AudioStreamPlayer.new()
		else:
			b.player = AudioStreamPlayer2D.new()
			b.player.max_distance = BEDS[cue].far
			b.player.attenuation = 1.0
		b.player.bus = BUS_BED
		if on:
			b.player.stream = Sfx.load_stream(cue, _rng)
		add_child(b.player)
		_beds[cue] = b
	var bed: Bed = _beds[cue]
	bed.want = share_ if at != Vector2.INF else 0.0
	if bed.want > 0.0:
		var to := Iso.ground_to_screen(at)
		if bed.at == Vector2.INF or bed.gain <= 0.001:
			bed.player.set(&"position", to)
		bed.at = to


func _sound_beds(delta: float) -> void:
	for cue: StringName in _beds:
		var b: Bed = _beds[cue]
		b.gain = move_toward(b.gain, b.want, (float(BEDS[cue].up) if b.want > b.gain else maxf(float(BEDS[cue].down), HUSH if tale.held else 0.0)) * delta)
		if not on:
			continue
		if b.gain <= 0.001:
			if b.player.playing:
				b.player.stop()
			continue
		b.player.volume_db = bed_db(cue, b.gain, view[2])
		if b.player is AudioStreamPlayer2D:
			b.player.position = b.player.position.move_toward(b.at, SLIDE * delta)
			if BEDS[cue].dulls:
				var bus := Sfx.BUS_FAR if b.player.position.distance_to(view[0]) > Sfx.FAR * float(view[1]) else BUS_BED
				if b.player.bus != bus:
					b.player.bus = bus
		if not b.player.playing and not b.player.stream_paused and b.player.is_inside_tree():
			b.player.play(_rng.randf() * b.player.stream.get_length())


## The level (dB) of a bed at `gain` (0-1) and `zoom`. The roar is what one hears from afar: it gives way as the camera comes down into the fight, where the single blows are; the horses and the wheels come up.
static func bed_db(cue: StringName, gain: float, zoom: float) -> float:
	var near := zoom_db(zoom)
	var by_zoom := 0.0
	match cue:
		&"war_roar":
			by_zoom = clampf(-1.5 * near, -5.0, 2.0)
		&"war_field", &"war_after":
			by_zoom = clampf(-0.35 * near, -2.0, 2.0)
		&"war_fray":
			by_zoom = near if near < 0.0 else 0.0
		_:
			by_zoom = clampf(0.5 * near, -5.0, 2.0)
	return float(Sfx.CATALOG[cue].get("db", 0.0)) + linear_to_db(maxf(gain, 0.0001)) + by_zoom


## How loud (0-1) a bed is now and how loud it is to be (tests).
func heard_of(cue: StringName) -> Vector2:
	return Vector2(_beds[cue].gain, _beds[cue].want) if _beds.has(cue) else Vector2.ZERO
