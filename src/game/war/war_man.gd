class_name WarMan
extends Node
## A man in the line, as he hears himself (docs/superpowers/specs/2027-01-02-war-sound-in-a-mans-ears.md): his breath, his heart when the lines are about to meet, and his ears after a stone has come down beside
## him: everything dull for three seconds, and one soft high tone. The nearer the camera, the nearer he is; from above nothing of him is heard. He is told how it stands and tells nothing back.
## The dull ears go through the War bus alone: horns of the town, powers and the interface stay clear. They and the heart belong to Options' "Great moments".

const BUS := &"War"
## He is heard from this zoom on, and is at his loudest so much nearer.
const FROM := 0.95
const RANGE := 0.9
## Level (dB) of his breath at FROM and at his loudest.
const FAINT := -14.0
const CLOSE := 0.0
## How fast his fear grows and goes (a second).
const FRIGHT := 0.5
const EASE := 0.07
## Over this he pants.
const PANTS := 0.45
## Beats a minute, calm and at the worst; the heart is heard while he waits over so much fear, when nobody makes a sound, and while his ears are dull.
const BEATS := Vector2(64.0, 138.0)
const HEARD := 0.45
## The ears: dull for so long, and not again before so long; how low the world is cut and how much softer it is at the first moment.
const DULL := 3.2
const DULL_REST := 20.0
const CUT := 650.0
const OPEN := 20000.0
const SOFTER := -7.0
## A blow is beside him when it falls within this share of the way to the screen's corner.
const BESIDE := 0.55

var fear := 0.0
## How dull his ears are (1: just now, 0: not at all).
var ears := 0.0
## Whether he may sound at all (WarEar.on), and what he played so far (tests).
var on := false
var played: Array[StringName] = []

var _clock := 0.0
var _breath_in := 1.0
var _beat_in := 0.5
var _dull_at := -INF
var _rng := RandomNumberGenerator.new()
var _mouth: AudioStreamPlayer
var _heart: AudioStreamPlayer
var _ring: AudioStreamPlayer


func setup(on_: bool) -> WarMan:
	name = "WarMan"
	on = on_
	_rng.randomize()
	for key in ["_mouth", "_heart", "_ring"]:
		var p := AudioStreamPlayer.new()
		p.bus = Sfx.BUS
		add_child(p)
		set(key, p)
	return self


func _exit_tree() -> void:
	ears = 0.0
	_dull(0.0)


func hush() -> void:
	for p: AudioStreamPlayer in [_mouth, _heart, _ring]:
		p.stop()
	fear = 0.0
	if ears > 0.0:
		ears = 0.0
		_dull(0.0)


## How near he is (0-1) at this zoom.
static func nearness(zoom: float) -> float:
	return clampf((zoom - FROM) / RANGE, 0.0, 1.0)


## `want` is how afraid he should be (WarTale.FEAR), `held` whether nobody makes a sound, `waits` whether the fight has not begun, `here` whether men stand or fight near the middle of the screen.
func step(delta: float, want: float, held: bool, here: bool, zoom: float, waits := false) -> void:
	_clock += delta
	fear = move_toward(fear, want if here else minf(want, 0.2), (FRIGHT if want > fear else EASE) * delta)
	if ears > 0.0:
		ears = maxf(ears - delta / DULL, 0.0)
		_dull(ears)
	var near := nearness(zoom)
	var heard := here and zoom >= FROM
	_breath_in -= delta
	if _breath_in <= 0.0:
		if held:
			_breath_in = 0.3  # (he holds it)
		elif not heard:
			_breath_in = 0.5
		else:
			var pants := fear > PANTS
			_sound(_mouth, &"war_pant" if pants else &"war_breath", lerpf(FAINT, CLOSE, near) + (2.0 if ears > 0.0 else 0.0))
			_breath_in = lerpf(2.1, 1.25, clampf((fear - PANTS) / (1.0 - PANTS), 0.0, 1.0)) if pants else 3.6
			_breath_in *= _rng.randf_range(0.9, 1.15)
	_beat_in -= delta
	if _beat_in <= 0.0:
		_beat_in = 60.0 / lerpf(BEATS.x, BEATS.y, fear)
		if GreatMoment.on() and heard and (held or ears > 0.05 or (waits and fear > HEARD)):
			_sound(_heart, &"war_heart", lerpf(-6.0, 0.0, maxf(near, ears)) + (0.0 if held or ears > 0.05 else lerpf(-8.0, 0.0, inverse_lerp(HEARD, 1.0, fear))))


## A stone, a gate or a wall came down, so far from the middle of the screen (a share of the way to its corner). Whether his ears are dull now.
func stunned(off: float, zoom: float) -> bool:
	if not GreatMoment.on() or off > BESIDE or zoom < FROM or _clock - _dull_at < DULL_REST:
		return false
	_dull_at = _clock
	ears = 1.0
	_dull(1.0)
	_sound(_ring, &"war_ears", lerpf(-5.0, 0.0, nearness(zoom)))
	return true


## Where the world is cut (Hz) with ears so dull: it opens slowly at first, as ears do.
static func cut_at(share: float) -> float:
	return CUT * pow(OPEN / CUT, 1.0 - clampf(share, 0.0, 1.0))


static func _dull(share: float) -> void:
	var i := AudioServer.get_bus_index(BUS)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, SOFTER * share)
	AudioServer.set_bus_effect_enabled(i, 0, share > 0.0)
	var cut := AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter
	if cut != null:
		cut.cutoff_hz = cut_at(share)


func _sound(p: AudioStreamPlayer, cue: StringName, db: float) -> void:
	played.append(cue)
	if played.size() > 64:
		played.remove_at(0)
	if not on or not p.is_inside_tree():
		return
	p.stream = Sfx.load_stream(cue, _rng)
	p.volume_db = float(Sfx.CATALOG[cue].get("db", 0.0)) + db
	p.pitch_scale = _rng.randf_range(0.96, 1.04)
	p.play()
