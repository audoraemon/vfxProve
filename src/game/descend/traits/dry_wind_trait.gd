class_name DryWindTrait
extends CivTrait
## Dry Wind (Civilization Traits §5.5): a dust-laden wind. Fire spreads fast and far (use it); the brigade turns out from Concern
## with two more responders, and the fire goes where it likes, wish houses and DO NOT KILL targets included (lose to it).
## Gain: a building caught from a neighbour. Cost: a fire the brigade put out. The trait itself never starts a fire.

## The factors fire_scale() gives FireManager: building spread x2, reach 1.5 -> 2.25, ground patches x2.
const SPREAD := 2.0
const GROW := 1.0
const REACH := 1.5
const PATCH := 2.0
## More responders to a fire, and the alarm stage the brigade turns out from.
const CREW_MORE := 2
const BRIGADE_FROM := AlarmManager.Stage.CONCERN
## The wind bed: the Tornado's wind loop, quietly (dB under its own level).
const WIND_CUE := &"tn_wind"
const WIND_DB := -16.0
## The dust blown across the town: streaks from the Tempest's gathering wind (pixels per second, particles per second).
const DUST_RATE := 24.0
const DUST_SPEED := Vector2(110, 0)

var _voice: AudioStreamPlayer2D
var _dust: PixelParticles


func apply_profile(profile: ResponseProfile) -> void:
	profile.fire_from = BRIGADE_FROM
	profile.fire_crew += CREW_MORE


func fire_scale() -> Dictionary:
	return {"spread": SPREAD, "grow": GROW, "reach": REACH, "patch": PATCH}


func setup(crowd: Crowd, _town: Town, _director: MissionDirector, _rng: RandomNumberGenerator) -> void:
	if DisplayServer.get_name() == "headless" or not crowd.is_inside_tree():
		return
	var centre := crowd._field.bounds.get_center()
	if crowd.sfx != null and is_instance_valid(crowd.sfx):
		_voice = crowd.sfx.play(WIND_CUE, centre, WIND_DB)
	var layer: Node = crowd._env.fx_back if crowd._env != null else null
	if layer != null and is_instance_valid(layer):
		_dust = PixelParticles.new()
		_dust.shape = PixelParticles.Shape.STREAK
		_dust.ramp = PackedColorArray(FxParts.DUST_LIFE)
		_dust.rate = DUST_RATE
		_dust.spec = {"radius": 900.0, "velocity": DUST_SPEED, "life": Vector2(0.6, 1.4), "size": Vector2(1, 1), "alt": Vector2(0, 8)}
		_dust.drag = 0.2
		_dust.auto_free = false
		_dust.emitting = true
		_dust.position = Iso.ground_to_screen(centre)
		layer.add_child(_dust)


func on_fire(event: StringName, _s: Structure) -> void:
	if event == &"spread":
		gain += 1
	elif event == &"doused":
		cost += 1  # (&"died_alone" also tells of a doused fire that caught nothing: only &"doused" counts here, ruling R7)


func release() -> void:
	if _voice != null and is_instance_valid(_voice):
		_voice.stop()
	_voice = null
	if _dust != null and is_instance_valid(_dust):
		_dust.queue_free()
	_dust = null


func gain_text() -> String:
	return "%d buildings caught on the wind" % gain


func cost_text() -> String:
	return "%d fires put out by the brigade" % cost
