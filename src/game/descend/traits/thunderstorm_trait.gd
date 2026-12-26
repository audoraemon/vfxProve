class_name ThunderstormTrait
extends CivTrait
const BPX114 := preload("res://src/core/bench_prof.gd")
## Thunderstorm (Civilization Traits §5.4): rain all night, with a distant flash now and then (light and sound only: no strike, no
## death, no sign). A lightning or storm look seen in the rain counts half (use it); a sign only heard counts nothing (use it); fires
## drown (lose to it: spread x0.25, growth x0.5, ground patches never spread). The crowd does not run for shelter (the Tempest's
## shelter call is not used). Gain: signs the storm softened or silenced, while the town did not already know (rulings R18, R18a). Cost:
## fires that went out unspread with their building standing (&"died_alone", rulings R7 and R20).

## What a seen lightning or storm look is multiplied by.
const STORM_LOOK := 0.5
## The factors fire_scale() gives FireManager.
const SPREAD := 0.25
const GROW := 0.5
const REACH := 1.0
const PATCH := 0.0
## Seconds between the distant flashes, how long a flash lasts, and how strong it lights the sky (0..1).
const FLASH_EVERY := 20.0
const FLASH_TIME := 0.5
const FLASH_LIGHT := 0.35
const FLASH_CUE := &"sky_roll"
const FLASH_DB := -6.0
const RAIN_DB := -6.0

## The flashes the night has had.
var flashes := 0
var _clock := 0.0
var _flash_left := 0.0
var _crowd: Crowd
var _voice: AudioStreamPlayer2D
var _rain: PixelParticles
var _dim: StormDim


func fire_scale() -> Dictionary:
	return {"spread": SPREAD, "grow": GROW, "reach": REACH, "patch": PATCH}


func sign_scale(_witness: Person, _points: Array[Vector2], look: StringName, heard: bool) -> float:
	if heard:
		return 0.0
	if look == &"lightning" or look == &"storm":
		return STORM_LOOK
	return 1.0


## A sign the rain softened (it still added suspicion) or silenced (`added` 0, told to this trait alone when the town would have counted it,
## ruling R18a) gains one. A sign another trait silenced, or one the town already knew of, never reaches here.
func on_sign(witness: Person, points: Array[Vector2], look: StringName, heard: bool, _added: float) -> void:
	if sign_scale(witness, points, look, heard) < 1.0:
		gain += 1


func setup(crowd: Crowd, _town: Town, _director: MissionDirector, _rng: RandomNumberGenerator) -> void:
	_crowd = crowd
	if DisplayServer.get_name() == "headless" or not crowd.is_inside_tree():
		return
	var centre := crowd._field.bounds.get_center()
	if crowd.sfx != null and is_instance_valid(crowd.sfx):
		_voice = crowd.sfx.play(TempestFx.RAIN_CUE, centre, RAIN_DB)
	var layer: Node = crowd._env.fx_parent if crowd._env != null else null
	if layer != null and is_instance_valid(layer):
		var at := Iso.ground_to_screen(centre)
		_rain = PixelParticles.new()
		_rain.shape = PixelParticles.Shape.STREAK
		_rain.ramp = PackedColorArray(TempestFx.RAIN)
		_rain.rate = TempestFx.RAIN_RATE
		_rain.spec = TempestFx.rain_spec()
		_rain.auto_free = false
		_rain.emitting = true
		_rain.position = at + Vector2(0, -200)
		TempestFx.rain_look(_rain)
		layer.add_child(_rain)
		_dim = StormDim.new()
		_dim.trait_ = self
		_dim.z_index = 9
		layer.add_child(_dim)


func step(_rules: Rules, delta: float) -> void:
	_clock += delta
	_flash_left = maxf(_flash_left - delta, 0.0)
	if _clock >= FLASH_EVERY * (flashes + 1):
		flashes += 1
		_flash_left = FLASH_TIME
		if _crowd != null and is_instance_valid(_crowd) and _crowd.sfx != null and is_instance_valid(_crowd.sfx):
			_crowd.sfx.play(FLASH_CUE, _crowd._field.bounds.get_center(), FLASH_DB)


## The sky's flash, 0..1 (fading over FLASH_TIME).
func flash() -> float:
	return _flash_left / FLASH_TIME


## A fire drowned: it went out having caught no neighbour (&"died_alone", ruling R7) with its building standing. One whose building burned
## to the ground went out with it, not in the rain (ruling R20).
func on_fire(event: StringName, s: Structure) -> void:
	if event == &"died_alone" and is_instance_valid(s) and not s.destroyed:
		cost += 1


func release() -> void:
	if _voice != null and is_instance_valid(_voice):
		_voice.stop()
	_voice = null
	if _rain != null and is_instance_valid(_rain):
		_rain.queue_free()
	_rain = null
	if _dim != null and is_instance_valid(_dim):
		_dim.queue_free()
	_dim = null


func gain_text() -> String:
	return "%d signs passed as weather" % gain


func cost_text() -> String:
	return "%d fires drowned" % cost


## The storm's cold cast over the town, paled for a moment by each distant flash (light only).
class StormDim extends Node2D:
	var trait_: ThunderstormTrait

	func _process(_delta: float) -> void:
		var t__ := BPX114.begin()
		_process__raw(_delta)
		BPX114.add(&"p:thunderstorm_trait/in", t__)


	func _process__raw(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t__ := BPX114.begin()
		_draw__raw()
		BPX114.add(&"d:thunderstorm_trait/in", t__)
		BPX114.count(&"nd:thunderstorm_trait/in")


	func _draw__raw() -> void:
		if trait_ == null:
			return
		draw_rect(Rect2(-6000, -6000, 12000, 12000), TempestFx.dim_color(1.0, trait_.flash()))
		var f := trait_.flash()
		if f > 0.0:
			draw_rect(Rect2(-6000, -6000, 12000, 12000), Color(0.85, 0.92, 1.0, FLASH_LIGHT * f))
