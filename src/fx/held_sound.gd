class_name HeldSound
extends RefCounted
## A loop that is heard for as long as a power stands (docs/superpowers/specs/2027-01-02-veil-power-sounds.md). The sound pool may hand its voice to
## another cue meanwhile: from then on it is no longer this one's to move, slow or fade. Sound only: it reads where the camera is and nothing else.

var _ctx: FxContext
var _cue: StringName
var _voice: Variant = null


static func start(ctx: FxContext, cue: StringName, at: Vector2) -> HeldSound:
	var h := HeldSound.new()
	h._ctx = ctx
	h._cue = cue
	h._voice = ctx.play(cue, at) if ctx != null else null
	return h


## Whether the voice it was given still plays its cue.
func sounding() -> bool:
	return _voice != null and is_instance_valid(_voice) and (_voice as Node).get_meta(&"cue", &"") == _cue


## Slower and lower (1: as recorded).
func slow(mul: float) -> void:
	if sounding() and _ctx.sfx != null and is_instance_valid(_ctx.sfx) and _ctx.sfx.has_method(&"set_voice_pitch"):
		_ctx.sfx.set_voice_pitch(_voice, mul)


## Fades out over `seconds` and is done with. Safe to call twice, and with the stage torn down.
func let_go(seconds: float) -> void:
	if sounding():
		if _ctx.sfx != null and is_instance_valid(_ctx.sfx):
			_ctx.fade_out(_voice, seconds)  # Sfx stops it at once when it is off the tree
		elif _voice is AudioStreamPlayer2D:
			(_voice as AudioStreamPlayer2D).stop()
	_voice = null


## The ground in the middle of the screen: where a sound that is everywhere is heard from. `otherwise` without a camera.
static func middle(ctx: FxContext, otherwise: Vector2) -> Vector2:
	var s: Variant = ctx.sfx if ctx != null else null
	if s == null or not is_instance_valid(s) or not (s as Node).is_inside_tree():
		return otherwise
	var cam := (s as Node).get_viewport().get_camera_2d()
	return Iso.screen_to_ground(cam.get_screen_center_position()) if cam != null else otherwise


## Of many things that happen in one moment, the one that is heard: the nearest to the middle of the screen. `points` has at least one.
static func nearest(ctx: FxContext, points: Array[Vector2]) -> Vector2:
	var ear := middle(ctx, points[0])
	var best := points[0]
	for g in points:
		if g.distance_squared_to(ear) < best.distance_squared_to(ear):
			best = g
	return best
