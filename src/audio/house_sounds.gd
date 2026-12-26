class_name HouseSounds
extends Node2D
const BPX3 := preload("res://src/core/bench_prof.gd")
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md, section 8): house sounds. Town.attach_houses() makes and
## adds one in the DAY and NIGHT looks. It follows FireSounds' pool model: the VOICES lived-in houses (half or full of people, a
## dwelling or a shelter) nearest the screen's centre, within REACH (a share of its centre-to-corner), each get a quiet loop
## (house_voices: muffled voices and a soft hearth) at the house. A voice's level follows inside / capacity, from QUIET_DB for a house
## a third full up to the catalog's level for a full one, and an empty house has none. A house in its fear dark (Structure.house_fear,
## set by HouseLife) hushes its voice, which comes back with the windows. A trapped ruin's dust puff (HouseLife.dust_puffed) is
## answered by a faint knock (rubble_knock, its takes never the same twice running).
## It only reads the registry and the house_* fields and changes nothing, so behaviour is the same with or without it. Silent in
## FLOW, --capture and headless runs, as the music is (`on`): then it makes no player and plays nothing.

const VOICES := 3
const TICK := 0.4
## Within this share of the screen's centre-to-corner a lived-in house has a voice.
const REACH := 1.2
## A knock sounds from a puff within this share of it.
const KNOCK_REACH := 1.6
## A voice's level (dB) for a house that is a third full (the quietest that has one), against a full house at 0.
const QUIET_DB := -10.0
const KNOCK_DB := -6.0
## How fast a voice fades in or out (linear gain a second).
const EASE := 1.5

## Whether anything sounds: off in FLOW, --capture and headless runs.
static var on := HouseSounds.default_on()

var registry: HouseRegistry
var town: Town
var _voices: Array[AudioStreamPlayer2D] = []
var _on: Array = []  ## per voice: the Structure it follows, or null
var _gain: Array[float] = []
var _want: Array[float] = []
var _db: Array[float] = []
var _tick := 0.0
var _rng := RandomNumberGenerator.new()
var _linked: HouseLife


## `on`'s default: off under --flow-test or --capture, and headless (as the music).
static func default_on() -> bool:
	var args := OS.get_cmdline_user_args()
	return not ("--flow-test" in args or "--capture" in args or DisplayServer.get_name() == "headless")


func setup(reg: HouseRegistry, town_: Town) -> HouseSounds:
	registry = reg
	town = town_
	name = "HouseSounds"
	_rng.randomize()
	for i in VOICES:
		_on.append(null)
		_gain.append(0.0)
		_want.append(0.0)
		_db.append(QUIET_DB)
	if town != null and town.house_life != null:
		_linked = town.house_life
		_linked.dust_puffed.connect(_on_dust)
	return self


## A house's loop level for how full it is (inside / capacity, 0..1), with the catalog's level.
static func voice_db(share: float) -> float:
	var t := clampf((share - 1.0 / 3.0) / (2.0 / 3.0), 0.0, 1.0)
	return lerpf(QUIET_DB, 0.0, t) + float(Sfx.CATALOG[&"house_voices"].get("db", 0.0))


## Whether a house in `state` is lived in enough to have a voice (half full or full).
static func has_voice(state: int) -> bool:
	return state == HouseRegistry.State.HALF or state == HouseRegistry.State.FULL


func _process(delta: float) -> void:
	var t__ := BPX3.begin()
	_process__raw(delta)
	BPX3.add(&"p:house_sounds", t__)


func _process__raw(delta: float) -> void:
	step(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		for p in _voices:
			p.stream_paused = what == NOTIFICATION_PAUSED


func step(delta: float) -> void:
	if not on or registry == null:
		if not _voices.is_empty():
			stop()
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = TICK
		_assign()
	for i in _voices.size():
		_gain[i] = move_toward(_gain[i], _want[i], EASE * delta)
		var p := _voices[i]
		if _gain[i] <= 0.001:
			if p.playing:
				p.stop()
			if _want[i] <= 0.0:
				_on[i] = null
			continue
		p.volume_db = _db[i] + linear_to_db(_gain[i])
		if not p.playing and p.is_inside_tree():
			p.play(_rng.randf() * p.stream.get_length())


func stop() -> void:
	for i in _voices.size():
		_voices[i].stop()
		_gain[i] = 0.0
		_want[i] = 0.0
		_on[i] = null


## The houses the voices follow now, and the target gain (0 while hushed) of each.
func following() -> Array[Structure]:
	var out: Array[Structure] = []
	for i in _voices.size():
		var s: Variant = _on[i]
		if s != null and is_instance_valid(s):
			out.append(s)
	return out


## The loop level (dB) of the voice that follows `s`, or INF if none does.
func level_of(s: Structure) -> float:
	for i in _voices.size():
		if _on[i] == s:
			return _db[i]
	return INF


## How loud (0..1) the voice that follows `s` is heading, or -1 if none does: 0 while it is hushed.
func want_of(s: Structure) -> float:
	for i in _voices.size():
		if _on[i] == s:
			return _want[i]
	return -1.0


func _assign() -> void:
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam == null:
		_want.fill(0.0)
		return
	var centre := cam.get_screen_center_position()
	var reach := maxf((get_viewport().get_visible_rect().size * 0.5 / cam.zoom).length(), 1.0)
	assign(centre, reach)


## Gives the voices to the nearest lived-in houses to `centre` (a screen point) within REACH of `reach` (its centre-to-corner).
func assign(centre: Vector2, reach: float) -> void:
	if not on or registry == null:
		return
	_ensure_voices()
	var near: Array = []  # [screen distance, structure, share]
	for s in registry.houses():
		if not is_instance_valid(s) or s.destroyed or not has_voice(registry.state(s)):
			continue
		var d := (Iso.ground_to_screen(s.center()) - centre).length() / maxf(reach, 1.0)
		if d < REACH:
			near.append([d, s, float(registry.inside(s)) / float(registry.capacity(s))])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var chosen := {}
	for k in mini(VOICES, near.size()):
		chosen[near[k][1]] = float(near[k][2])
	for i in VOICES:
		var s: Variant = _on[i]
		if s != null and is_instance_valid(s) and chosen.has(s):
			_give(i, s, chosen[s])
			chosen.erase(s)
		else:
			_want[i] = 0.0
	for s: Structure in chosen:
		for i in VOICES:
			if _on[i] == null and _gain[i] <= 0.001:
				_on[i] = s
				_give(i, s, chosen[s])
				_voices[i].position = Iso.ground_to_screen(s.center())
				_voices[i].bus = town.sfx.bus_for(_voices[i].position) if town != null and town.sfx != null else Sfx.BUS
				break


## Voice `i` follows `s`, a house `share` full: its level, and hushed (0) while the house is in its fear dark.
func _give(i: int, s: Structure, share: float) -> void:
	_want[i] = 0.0 if s.house_fear > 0.0 else 1.0
	_db[i] = voice_db(share)


func _ensure_voices() -> void:
	if not _voices.is_empty():
		return
	for i in VOICES:
		var p := AudioStreamPlayer2D.new()
		p.bus = Sfx.BUS
		p.max_distance = Sfx.MAX_DISTANCE
		p.attenuation = 1.0
		p.stream = Sfx.load_stream(&"house_voices", _rng)
		add_child(p)
		_voices.append(p)


## A trapped ruin sent up dust at ground point `at`: a faint knock from under it.
func _on_dust(_s: Structure, at: Vector2) -> AudioStreamPlayer2D:
	return knock(at)


## The knock itself (null while silent, with no Sfx, or for a puff off screen).
func knock(at: Vector2) -> AudioStreamPlayer2D:
	if not on or town == null or town.sfx == null:
		return null
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam != null:
		var reach := maxf((get_viewport().get_visible_rect().size * 0.5 / cam.zoom).length(), 1.0)
		if (Iso.ground_to_screen(at) - cam.get_screen_center_position()).length() / reach > KNOCK_REACH:
			return null
	return town.sfx.play(&"rubble_knock", at, KNOCK_DB)
