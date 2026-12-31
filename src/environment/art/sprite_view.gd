class_name SpriteView
extends Node2D
## One building sprite (SpriteArt) on a Structure: a still, or a frame of its idle strip, drawn with the footprint's
## front corner at this node's origin through structure_sprite.gdshader, which lights, chars and frosts it like the
## procedural art and clips it along the footprint's ground line for a collapse or a laser cut. A deep footprint shows a
## wide sprite mirrored (scale.x = -1); the clip works in the sprite's own pixels, so it mirrors with it.

const SHADER := preload("res://src/environment/art/structure_sprite.gdshader")
## Clip modes (the shader's cut_mode): everything, what is above the cut line, or what is below it.
const KEEP_ALL := 0
const KEEP_ABOVE := 1
const KEEP_BELOW := -1
## The shared idle clock's shader global (project.godot [shader_globals]): seconds of game time, wrapped every
## IDLE_WRAP seconds (a whole number of loops for every strip in the manifest: 4-8 frames at 3-21 fps).
const IDLE_TIME := &"idle_time"
const IDLE_WRAP := 1440.0
## ArtKit.hash01 salt for a view's idle phase, from its structure's seed.
const SALT_PHASE := 95
## How far a lit window's brightness wavers (structure_sprite.gdshader's window_amp): +-15%. The masks (Task 5) hold
## whole panes, their lamp-bright cores (R 240-255, mostly held by the clamp) and their mid tones (which brighten
## freely). With cores only, 0.12 was barely readable and 0.2 needed; with whole panes 0.2 stepped a pane by up to 59
## levels at dusk, more than a lamp gutters, and 0.15 steps it by up to 48: plain at dusk, a faint shimmer by day.
## The clamp keeps every channel under max(r, g, b) * 1.15 and white.
const WINDOW_AMP := 0.15

## The idle clock: game seconds. The world's EnvironmentField steps it from its _process delta (tick_clock()), so
## time scale, hit-stop, a paused tree and a frozen mission (Mission.set_frozen() disables its subtree) hold every
## idle strip, as when each view stepped its own.
static var idle_time := 0.0
## The EnvironmentField that steps the clock: the first to tick, until it leaves the tree or is freed (release_clock()).
## One owner, so two fields alive at once never step it twice a frame.
static var _clock_owner: Object = null

var sprite := {}
var still := &"intact"
var frame := 0
## The draw's modulate: the blight's tint, a fade.
var color := Color.WHITE
## The stills whose shape is no longer the standing building's: its coat goes by colour alone there (BuildingCoat).
const LOOSE := [&"ruins", &"collapse"]
var _mat: ShaderMaterial
## The clip last handed to the shader (set_cut()); NAN until the first.
var _cut := [NAN, NAN, NAN]
## Playing the intact still's idle strip (play_idle()): the shader steps its frames from the shared idle clock
## (IDLE_TIME) and this view's phase, so neither the view nor the Structure under it processes (Structure._can_idle()).
var playing := false
## Where in its loop this view's strip runs, in frames [0, frames): from its structure's seed, so neighbours (a forest's
## trees) do not sway in step.
var phase := 0.0
## The window flicker last handed to the shader (_set_flicker()): on for the intact still or its strip with a mask.
var _flicker := false
## How far lit windows (the glow mask) are pushed toward a hot lamp colour in every view made from now on: 0 in CURRENT
## (the shader's path is then unchanged); the town's DAY and NIGHT looks set it (TownLook.window_boost) for their build.
static var window_boost := 0.0
## The town look's other sprite-shader settings for every view made from now on (round 3, TownLook.sprite_params(): the
## windows' hot core and halo, the rim light): {uniform name: value}. Empty in CURRENT, so no parameter is ever set and
## the shader runs its defaults (off).
static var look_params := {}
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md section 6): every view with a window mask
## standing on a Structure (registered on its first still, dropped when freed). In the DAY and NIGHT looks sync_houses() hands each one's shader its
## Structure's house_* fields (who is inside: lit_slots, fear_dark, shadow_t, the cathedral's boost, fast_flicker,
## day_strength), a uniform only when its value changed. A Structure whose house_lit is -1 (HouseLife never set it, and
## always in CURRENT) gets none of them, so its shader runs today's path.
static var _houses := {}
var _registered := false
## The house fields last handed over: [lit, fear, shadow, boost, fast, day]; empty while none is.
var _house := []
## The look's window boost and hot core this view was made with (setup()): the cathedral's boost adds to them.
var _base_boost := 0.0
var _base_hot := 0.0
## Whether it knows which way its walls face (setup()), and how many powers' lights fall on it now (set_power()).
var has_face := false
var power_count := 0


## `left` and `right`: the footprint's left and right corners relative to its front corner, in the structure's space
## (Structure._s[3] and _s[1]).
func setup(sprite_set: Dictionary, left: Vector2, right: Vector2) -> SpriteView:
	sprite = sprite_set
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat
	PixelAa.blend(self)
	var m := -1.0 if sprite.mirror else 1.0
	scale = Vector2(m, 1.0)
	# In the sprite's own pixels a mirrored right corner is the left one.
	var a := Vector2(left.x * m, left.y)
	var b := Vector2(right.x * m, right.y)
	_mat.set_shader_parameter("corner_left", a if a.x < b.x else b)
	_mat.set_shader_parameter("corner_right", b if a.x < b.x else a)
	_mat.set_shader_parameter("anchor", sprite.anchor)
	_mat.set_shader_parameter("window_amp", WINDOW_AMP)
	_mat.set_shader_parameter("frame_size", sprite.size)
	if window_boost > 0.0:
		_mat.set_shader_parameter("window_boost", window_boost)
	_base_boost = window_boost
	_base_hot = float(look_params.get("window_hot", 0.0))
	for k: String in look_params:
		_mat.set_shader_parameter(k, look_params[k])
	if look_params.has("rim_amt"):
		# Toward the sun (up-left on screen): in a mirrored sprite's own texels that is up-right.
		_mat.set_shader_parameter("rim_dir", Vector2(-m, -1.0))
	# DAY and NIGHT: the walls turned to a power's light take it (a set worn at another size has no such map).
	if not look_params.is_empty() and not sprite.has("fit") and TownRelief.on():
		var face := TownRelief.face_of(sprite.name)
		if face != null and not TownSeason.bare(sprite.name):  # the map is of the crown, and that is gone
			_mat.set_shader_parameter("face_map", face)
			_mat.set_shader_parameter("face_mirror", bool(sprite.mirror))
			_mat.set_shader_parameter("use_face", true)
			_mat.set_shader_parameter("plot", String(sprite.name).begins_with("field_"))
			_mat.set_shader_parameter("face_run", (sprite.get("region", Rect2()) as Rect2).has_area())
			_mat.set_shader_parameter("face_deck", TownRelief.deck_of(sprite.name))
			has_face = true
			var coat: Dictionary = sprite.get("coat", {})
			for k: String in coat:
				_mat.set_shader_parameter(k, coat[k])
			if not coat.is_empty():
				_mat.set_shader_parameter("coat_windows", SpriteArt.window_mask(sprite))
	return self


## Show `st` (&"intact", &"damaged", &"ruins", or &"collapse", the set's generated collapse), and stop playing the idle
## strip (play_idle()). The intact still shows its idle strip's `frame_index` when the set has one; the collapse holds
## its last frame. Redraws only on a change.
func show_still(st: StringName, frame_index := 0) -> void:
	_stop()
	_show(st, frame_index)


## The clock's step from `field` (EnvironmentField._process): it takes the clock when no live field holds it, and
## only the holder advances it.
static func tick_clock(field: Object, delta: float) -> void:
	if not is_instance_valid(_clock_owner):
		_clock_owner = field
	if _clock_owner == field:
		advance(delta)
		sync_houses()


## House Life: hand every house's fields to its views' shaders and redraw the procedural houses whose windows changed
## (HouseArt.sync_all()). Nothing in CURRENT.
static func sync_houses() -> void:
	if TownLook.active == Town.Look.CURRENT:
		return
	for v in _houses.keys():
		if not is_instance_valid(v):
			_houses.erase(v)
			continue
		(v as SpriteView)._sync_house()
	HouseArt.sync_all()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _registered:
		_houses.erase(self)


## This view's shader takes its Structure's house_* fields (see _houses).
func _sync_house() -> void:
	var host := get_parent() as Structure
	if host == null:
		return
	if host.house_lit < 0:
		if not _house.is_empty():
			# HouseLife let go: today's path again.
			_house = []
			_mat.set_shader_parameter("lit_slots", -1)
			_mat.set_shader_parameter("fear_dark", 0.0)
			_mat.set_shader_parameter("shadow_t", -1.0)
			_mat.set_shader_parameter("fast_flicker", false)
			_mat.set_shader_parameter("day_strength", 0.0)
			_mat.set_shader_parameter("window_boost", _base_boost)
			_mat.set_shader_parameter("window_hot", _base_hot)
		return
	var now := [host.house_lit, host.house_fear, host.house_shadow, host.house_boost, host.house_fast, host.house_day]
	if now == _house:
		return
	var was := _house if not _house.is_empty() else [-2, NAN, NAN, NAN, null, null]
	_house = now
	if now[0] != was[0]:
		_mat.set_shader_parameter("lit_slots", now[0])
	if now[1] != was[1]:
		_mat.set_shader_parameter("fear_dark", now[1])
	if now[2] != was[2]:
		_mat.set_shader_parameter("shadow_t", now[2])
	if now[3] != was[3]:
		# The full cathedral (spec 5.3): its windows pushed all the way to the hot lamp colour, with the hot core and halo.
		var b: float = now[3]
		_mat.set_shader_parameter("window_boost", clampf(_base_boost + b, 0.0, 1.0))
		_mat.set_shader_parameter("window_hot", maxf(_base_hot, b))
	if now[4] != was[4]:
		_mat.set_shader_parameter("fast_flicker", now[4])
	if now[5] != was[5]:
		_mat.set_shader_parameter("day_strength", HouseLife.day_window() if now[5] else 0.0)


## A house that is only a picture (FarFarms) has no Structure to say who is in: `slots` of its windows are lit, by day at
## the hour's share.
func light_windows(slots: int) -> void:
	_mat.set_shader_parameter("lit_slots", slots)
	_mat.set_shader_parameter("day_strength", HouseLife.day_window() if TownLook.active == Town.Look.DAY else 0.0)


## `field` gives up the clock (it left the tree): the next field to tick takes it.
static func release_clock(field: Object) -> void:
	if _clock_owner == field:
		_clock_owner = null


## Advance the shared idle clock by `delta` game seconds and hand it to the shaders.
static func advance(delta: float) -> void:
	idle_time = fmod(idle_time + delta, IDLE_WRAP)
	RenderingServer.global_shader_parameter_set(IDLE_TIME, idle_time)


## Play the intact still's idle strip: the shader picks the frame from the shared idle clock (advance()) plus this
## view's phase, its structure's seed hashed (SALT_PHASE), so the view needs no processing at all. `_t` (the structure's
## time) is kept for callers; the clock is shared. A set without an idle strip just shows its intact still.
func play_idle(_t := 0.0) -> void:
	if frame_count(&"intact") <= 1:
		show_still(&"intact")
		return
	if playing and still == &"intact":
		return
	var host := get_parent() as Structure
	phase = ArtKit.hash01(host.rng.seed, SALT_PHASE) * float(sprite.frames) if host != null else 0.0
	_show(&"intact", 0)
	playing = true
	_set_idle(int(sprite.frames))


## The frame the shader shows now: the playing strip's from the idle clock and phase, else the still's.
func shown_frame() -> int:
	if not playing:
		return frame
	return posmod(int(floor(idle_time * float(sprite.fps) + phase)), int(sprite.frames))


func _set_idle(frames: int) -> void:
	_mat.set_shader_parameter("idle_frames", frames)
	if frames > 1:
		_mat.set_shader_parameter("idle_fps", float(sprite.fps))
		_mat.set_shader_parameter("idle_phase", phase)
		_mat.set_shader_parameter("frame_w", float((sprite.size as Vector2).x))


## Lit windows flicker (the shader's window_flicker) on the intact still or its idle strip of a set with a glow mask.
## Only a change reaches the material: a structure syncs its sprite every frame.
func _set_flicker(on: bool) -> void:
	if on == _flicker:
		return
	_flicker = on
	if on:
		_mat.set_shader_parameter("glow_mask", SpriteArt.window_mask(sprite))
	_mat.set_shader_parameter("window_flicker", on)


func _stop() -> void:
	if playing:
		playing = false
		_set_idle(1)


func _show(st: StringName, frame_index: int) -> void:
	# Only a view with a window mask can show its windows by slot: walls, trees and stalls never join the sync.
	if not _registered and get_parent() is Structure and SpriteArt.window_mask(sprite) != null:
		_registered = true
		_houses[self] = true
	_set_flicker(st == &"intact" and SpriteArt.window_mask(sprite) != null)
	var n := frame_count(st)
	var f := 0
	if n > 1:
		f = clampi(frame_index, 0, n - 1) if st == &"collapse" else frame_index % n
	if st == still and f == frame:
		return
	if has_face and (st in LOOSE) != (still in LOOSE):
		_mat.set_shader_parameter("coat_loose", st in LOOSE)
	still = st
	frame = f
	queue_redraw()


## Frames the still `st` steps through (1 for a plain still).
func frame_count(st: StringName) -> int:
	if st == &"collapse":
		return maxi(int(sprite.collapse_frames), 1)
	if st == &"intact" and sprite.idle != null:
		return int(sprite.frames)
	return 1


func set_color(c: Color) -> void:
	if c != color:
		color = c
		queue_redraw()


## Clip along the ground line raised by `lift` px (see the shader); `molten` lights a stump's cut edge.
func set_cut(mode: int, lift: float, molten := 0.0) -> void:
	# An animated sprite syncs every frame (Structure._sync_sprite()), and a parameter set reaches the renderer even
	# when its value is the same, so only a change is passed on.
	if _cut[0] == float(mode) and _cut[1] == lift and _cut[2] == molten:
		return
	_cut = [float(mode), lift, molten]
	_mat.set_shader_parameter("cut_mode", mode)
	_mat.set_shader_parameter("cut_lift", lift)
	_mat.set_shader_parameter("molten", molten)


## The powers' lights near it (TownPowerLight): `n` of them, `at` from the front corner and `col` (structure_sprite.gdshader), and the
## building's footprint.
func set_power(n: int, at: PackedVector4Array, col: PackedVector4Array, fp: Vector2) -> void:
	if not has_face:
		return
	power_count = n
	_mat.set_shader_parameter("power_count", n)
	if n > 0:
		_mat.set_shader_parameter("power_at", at)
		_mat.set_shader_parameter("power_col", col)
		_mat.set_shader_parameter("face_fp", fp)


## `dir`: toward the light, ground units (LightField.sample_dir()).
func set_light(light: Color, ambient: float, scorch: float, frost: float, tint: Color, dir := Vector2.ZERO) -> void:
	_mat.set_shader_parameter("light_dir", dir)
	_mat.set_shader_parameter("light_col", Vector3(light.r, light.g, light.b))
	_mat.set_shader_parameter("ambient", ambient)
	_mat.set_shader_parameter("scorch", scorch)
	_mat.set_shader_parameter("frost", frost)
	_mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))


func _draw() -> void:
	var size: Vector2 = sprite.size
	var at: Vector2 = sprite.anchor
	var tex: Texture2D
	if still == &"collapse":
		tex = sprite.collapse
	elif still == &"intact" and sprite.idle != null:
		tex = sprite.idle
	else:
		tex = sprite.stills[still]
	var origin := Vector2(frame * size.x, 0.0)
	var src := Rect2(origin, size)
	# A strip piece draws only its stretch of the strip (SpriteArt.strip_piece); strips have no idle or collapse, so
	# its frame is always 0.
	var region: Rect2 = sprite.get("region", Rect2())
	if region.has_area():
		src = region
	_mat.set_shader_parameter("frame_origin", origin)
	# A set worn at another size (a pile of law rubble: SpriteArt.rubble_of) is drawn scaled about its anchor; the shader
	# reads its texels, so it lights and clips them the same.
	var fit := float(sprite.get("fit", 1.0))
	draw_texture_rect_region(tex, Rect2((src.position - origin - at) * fit, src.size * fit), src, color)
