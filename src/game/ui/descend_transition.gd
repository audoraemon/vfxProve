class_name DescendTransition
extends CanvasLayer
## The way into a night (descend transition spec, 2026-12-05): the god is pulled up through a vortex (beat 1, PULL), the sky full of painted
## clouds is the loading screen with the night's title (beat 2, SKY), and when the town is ready the clouds tear apart from the centre while
## the real town, drawn on a tilted plane, flattens into the normal view (beat 3, DIVE). Render-only: it draws over everything (layer 101,
## above the Fader) and puts a perspective shader on the world's picture for the dive, removed at the end; the camera, the mission and its
## clock are never touched. Awaitable: `await pull_up(info)`, build the town, `set_ready()`, `await dive(display)`.
##
## Drawing: the vortex, the clouds and the title are drawn in an art viewport one pixel per UI unit (the 640x360-style area), shown k times
## with nearest filtering, so every art pixel is a UI unit. A sky backdrop sits on layer -1, under the world, so the warped town has sky
## round it and no bare clear colour ever shows. The clock is real time: hit-stop and the slow-motion ending do not stretch it.
## Headless runs (the suite, references, gates) never show it: every call returns at once unless `test_force` is set.

signal phase_changed(phase: int)

enum Phase { IDLE, PULL, SKY, DIVE }

const LAYER := 101
## Beat 1: the vortex (after the Chamber's hold in the god flow).
const PULL_SECONDS := 0.9
## The God's Chamber shown whole before it tears into the vortex (god flow only).
const CHAMBER_HOLD := 0.4
## The sky fades up from the core outward over the pull's last part.
const SKY_IN := 0.2
## Beat 2: the clouds stay at least this long once fully shown (0 when short)...
const MIN_SKY := 1.0
## ...and lift by themselves this long after the pull if set_ready() never comes.
const READY_FALLBACK := 20.0
## Beat 3, everything after ready: the cover clouds tear apart from the centre (SPLIT_SECONDS), the camera falls through the cloud
## layers onto the town, and the landing settles (DIVE_SETTLE).
const DIVE_SECONDS := 2.0
const SPLIT_SECONDS := 0.5
## How far the cover halves slide out over the split (fraction of the area's width) and how much they grow as they go.
const SPLIT_OPEN := 0.75
const SPLIT_GROW := 0.15
## The sky's clearing round the far town at the end of the split (screen heights), before the fall widens it.
const SPLIT_HOLE := 0.3
## The landing: the town ends the fall at DIVE_OVERSHOOT and settles to 1 over this (no shake).
const DIVE_SETTLE := 0.12
const DIVE_OVERSHOOT := 1.03
## Short transitions: the clouds fade out over this instead of the dive.
const SHORT_FADE := 0.2
## The town far below when the dive begins: its scale and tilt (radians); both reach the iso view (scale 1, no tilt) as it lands.
const DIVE_FROM_SCALE := 0.15
const DIVE_FROM_TILT := 0.95
## The fall's shape: it accelerates through the first FALL_BRAKE_AT of the fall and brakes over the rest (pulling up over the roofs),
## the speed continuous where they meet.
const FALL_BRAKE_AT := 0.75
const FALL_POW := 1.6
## The atmosphere over the far town at the start of the dive (the sky's colour at this much), clearing as it lands.
const DIVE_HAZE := 0.7
## Each cloud layer's depth (camera units; the camera falls from 0 to CAM_END): it is drawn at scale z / (z - camera) about the screen's
## centre, so the nearest swells first and blows past the edges, and it fades out as it passes the camera. The sky is farthest of all.
const Z_NEAR := 1.0
const Z_FAR := 1.7
const Z_MIST := 2.5
const Z_SKY := 9.0
const CAM_END := 2.75
## The left/right bias of a swelling layer: it widens faster than it grows tall (4 x this per unit of extra scale), so the centre clears first.
const SPLIT_BIAS := 0.06
## The plane's start offset (screen heights, positive: down) and the camera distance (screen heights) of the dive's projection. The town
## starts far below, low in the frame where the painted sky has its faint town (day_sky's bottom centre), so the real town sits on that
## spot and the painted one never competes with it; it rises to the centre as the camera falls.
const DIVE_FROM_LIFT := 0.3
const DIVE_DIST := 1.6
## The longest step the animation takes in one frame: the frozen frame of the town's build does not jump the drift.
const MAX_STEP := 0.1

## Painted layers (Codex, fitted by tools/dev/descend_art/fit_layers.py): <art>_sky (opaque), <art>_far, <art>_near (keyed), god_rising.
const ART_DIR := "res://assets/descend/"
## Each layer is sized from its own texture: the texture covers the screen's size times this (its drift margin), whatever its pixel
## density (the clouds are painted finer than the 640x360 world grid: about 1056x594 for a 1.1 cover). Nearest filtering.
const LAYER_COVER := 1.1
## The gold god's height on screen at the start of its rise, in UI units, whatever the size of its texture.
const GOD_HEIGHT := 150.0
## The drift (sideways, slow sine: bounded, so the 20 s fallback never shows an edge) and the near layer's bob, art px and seconds.
const FAR_AMP := 8.0
const FAR_PERIOD := 22.0
const NEAR_AMP := 14.0
const NEAR_PERIOD := 15.0
const BOB_AMP := 2.0
const BOB_PERIOD := 5.0

const VIOLET := Color("8a5cff")
const GOLD := Color("ffd27a")
const NIGHT_SKY := Color("141a33")
const DAY_SKY := Color("6d8fd0")
const CORE := Color("07050e")
## Per look: the art set, the flat sky (the art's stand-in when a file is missing), the dive's haze, the plate's frame and line ink, and
## the speed lines. CURRENT uses DAY's.
const PALETTES := {
	"night": {"art": "night", "sky": NIGHT_SKY, "haze": Color("1d2548"), "frame": Color("a9b2d6"), "ink": Color("c9d2ee"),
		"streak": Color("c8d4ff")},
	"day": {"art": "day", "sky": DAY_SKY, "haze": Color("e8c9a0"), "frame": Color("e0c27a"), "ink": Color("f3e6c6"),
		"streak": Color("fff1d6")},
}
const PLATE := Color(0.075, 0.066, 0.11, 0.94)
const PLATE_EDGE := Color("07060b")
const DOT := Color("ffb347")
const TITLE_SIZE := UiTheme.TEXT_L
const LINE_SIZE := UiTheme.TEXT_S
## The plate's centre, in screen heights from the top.
const PLATE_Y := 0.34
const LINE_W := 1.0
const LINE_W2 := 2.0
const SPEED_LINES := 64
## The dive's vignette at its strongest (mid-dive).
const VIGNETTE := 0.6
const CHUNKS := 12
## Where the vortex's core opens, in uv: over the Chamber's World Table, or a little above the middle of any other screen.
const CENTRE_CHAMBER := Vector2(0.5, 0.36)
const CENTRE_SCREEN := Vector2(0.5, 0.44)
## --capture-descend: a frame to disk every this many frames.
const CAPTURE_EVERY := 5

const VORTEX_SHADER := preload("res://src/game/ui/descend_vortex.gdshader")
const SKY_SHADER := preload("res://src/game/ui/descend_sky.gdshader")
const DIVE_SHADER := preload("res://src/game/ui/descend_dive.gdshader")

## Tests only: run the phase machine headless. Always put it back.
static var test_force := false

## Tests: the clock is advanced by hand (advance()), never by _process.
var manual_clock := false
## --capture-descend: a directory (absolute or res://) to write PNG frames to while the transition plays; "" = off. `capture_prefix`
## starts each file name.
var capture_dir := ""
var capture_prefix := "descend"

var _phase := Phase.IDLE
var _t := 0.0
var _sky_wall := 0.0
var _anim := 0.0
var _ready_flag := false
var _short := false
var _info := {}
var _look := "night"
var _chamber := false
var _pull_len := PULL_SECONDS
var _dive_request := {}
var _dive_short := false
var _display: Control = null
var _saved := {}
var _seed := 0
var _cap_n := 0
var _frame_no := 0

var _built := false
var _vp: SubViewport
var _show: TextureRect
var _vortex: ColorRect
var _pull_fx: Control
var _sky: Control
var _clouds: Control
var _clouds_mat: ShaderMaterial
var _vignette: GradientTexture2D
var _top: Control
var _under: CanvasLayer
var _under_sky: Control
var _chamber_vp: SubViewport
var _chamber_pic: Control
var _source: Texture2D
var _src_scale := 1.0
var _vortex_mat: ShaderMaterial
var _sky_mat: ShaderMaterial
var _dive_mat: ShaderMaterial
var _tex := {}


func _init() -> void:
	name = "DescendTransition"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


## Whether this run plays the transition at all: never headless, unless a test forces it.
static func active() -> bool:
	return test_force or DisplayServer.get_name() != "headless"


## The line under the title: "Night · Tier 2", "Day · Tier 1 · <god name>". CURRENT (the old look) names no time of day.
static func info_line(look: int, tier: int, god_name := "") -> String:
	var parts: PackedStringArray = []
	if look == Town.Look.NIGHT:
		parts.append("Night")
	elif look == Town.Look.DAY:
		parts.append("Day")
	if tier > 0:
		parts.append("Tier %d" % tier)
	if god_name != "":
		parts.append(god_name)
	return " · ".join(parts)


## The palette key of a look: NIGHT is moonlit, DAY and CURRENT are warm gold.
static func palette_key(look: int) -> String:
	return "night" if look == Town.Look.NIGHT else "day"


static func ease_in_out_cubic(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) / 2.0


## The fall's progress (0..1) at a point x (0..1) of the fall: accelerating (x^FALL_POW) until FALL_BRAKE_AT, then an ease-out brake whose
## starting speed is the fall's speed there, so the camera pulls up just above the roofs without a jolt.
static func fall(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var b := FALL_BRAKE_AT
	# The share `a` covered before braking: the accelerating part's speed at b (a * FALL_POW / b) equals the brake's (1 - a) * 3 / (1 - b).
	var a := (3.0 / (1.0 - b)) / (FALL_POW / b + 3.0 / (1.0 - b))
	if x < b:
		return a * pow(x / b, FALL_POW)
	var y := (x - b) / (1.0 - b)
	return a + (1.0 - a) * (1.0 - pow(1.0 - y, 3.0))


## Where the fall ends in the dive (0..1; the rest is the landing's settle).
static func fall_share() -> float:
	return (DIVE_SECONDS - DIVE_SETTLE) / DIVE_SECONDS


## Where the split ends and the fall begins in the dive (0..1).
static func split_share() -> float:
	return SPLIT_SECONDS / DIVE_SECONDS


## The fall's own clock (0..1) at a point u of the dive: 0 through the split, 1 from the settle on.
static func fall_x(u: float) -> float:
	return clampf((u - split_share()) / (fall_share() - split_share()), 0.0, 1.0)


## The town's plane at a point u (0..1) of the dive: zoom, tilt, lift and haze. Through the split it waits far below (DIVE_FROM_SCALE,
## steeply tilted, hazed); the fall takes it to DIVE_OVERSHOOT flat and clear; the settle eases DIVE_OVERSHOOT to 1. u = 1 is the identity.
static func dive_pose(u: float) -> Dictionary:
	var share := fall_share()
	var f := fall(fall_x(u))
	var zoom := lerpf(DIVE_FROM_SCALE, DIVE_OVERSHOOT, f)
	if u > share:
		var y := clampf((u - share) / (1.0 - share), 0.0, 1.0)
		zoom = lerpf(DIVE_OVERSHOOT, 1.0, 1.0 - pow(1.0 - y, 3.0))
	if u >= 1.0:
		zoom = 1.0
	return {"zoom": zoom, "tilt": lerpf(DIVE_FROM_TILT, 0.0, f), "lift": lerpf(DIVE_FROM_LIFT, 0.0, f), "haze": DIVE_HAZE * (1.0 - f), "fall": f}


func phase() -> Phase:
	return _phase


## Seconds since the sky was fully shown (wall time, frozen frames included).
func sky_time() -> float:
	return _sky_wall


func is_ready_set() -> bool:
	return _ready_flag


# --- the API -------------------------------------------------------------------------------------------------------------------------------

## Beat 1. Takes the current screen (or, with info.chamber, the God's Chamber) and swirls it into the vortex; returns once the cloud sky
## fully covers the screen. info: {title: String, line: String, look: int (Town.Look), chamber: bool}. `short`: no vortex, the sky at once,
## and no minimum on the clouds. A call while the transition is already running does nothing (the caller guards against a double start).
func pull_up(info: Dictionary, short := false) -> void:
	if not active() or _phase != Phase.IDLE:
		return
	_info = info.duplicate()
	_look = palette_key(int(info.get("look", Town.Look.NIGHT)))
	_chamber = bool(info.get("chamber", false))
	_short = short
	_ready_flag = false
	_dive_request = {}
	_sky_wall = 0.0
	_anim = 0.0
	_seed = hash(String(info.get("title", "")))
	_pull_len = PULL_SECONDS + (CHAMBER_HOLD if _chamber else 0.0)
	_cap_n = 0
	if _visual():
		_build()
		_take_source()
	_set_visible(true)
	if short:
		_enter(Phase.SKY)
		return
	_enter(Phase.PULL)
	while _phase == Phase.PULL:
		await phase_changed


## The town is built, prewarmed and drawn: the clouds may leave once the minimum has passed.
func set_ready() -> void:
	_ready_flag = true


## Beat 3. Waits for set_ready() and the minimum, then falls through the clouds onto `display` (WorldView.display: drawn through the
## tilted-plane shader, its material, scale, pivot and position put back exactly as found at the end). `short`: a cloud fade, no dive.
## Returns once the transition is hidden. Does nothing when the transition is not running.
func dive(display: Control, short := false) -> void:
	if not active() or _phase == Phase.IDLE:
		return
	_dive_request = {"display": display, "short": short or _short}
	while _phase != Phase.IDLE:
		await phase_changed


## A click: during the pull, straight to the full sky; during the dive, straight to the end. The clouds still wait for the town.
func skip() -> void:
	match _phase:
		Phase.PULL:
			_enter(Phase.SKY)
		Phase.DIVE:
			_finish_dive()


## The clock: `_process` calls it with the real (time-scale-free) delta; tests call it by hand.
func advance(dt: float) -> void:
	if _phase == Phase.IDLE:
		return
	_anim += minf(dt, MAX_STEP)
	match _phase:
		Phase.PULL:
			_t += dt
			if _t >= _pull_len:
				_enter(Phase.SKY)
		Phase.SKY:
			_t += minf(dt, MAX_STEP)
			_sky_wall += dt
			if not _ready_flag and _sky_wall >= READY_FALLBACK:
				push_warning("DescendTransition: no set_ready() %.0f s after the pull; lifting the clouds" % READY_FALLBACK)
				set_ready()
				if _dive_request.is_empty():
					_dive_request = {"display": null, "short": _short}
			if may_leave() and not _dive_request.is_empty():
				_begin_dive()
		Phase.DIVE:
			_t += dt
			if _t >= _dive_len():
				_finish_dive()
	if _phase != Phase.IDLE:
		_pose()


## Whether the clouds may leave now: ready, and shown at least the minimum.
func may_leave() -> bool:
	return _ready_flag and _sky_wall >= (0.0 if _short else MIN_SKY)


func _dive_len() -> float:
	return SHORT_FADE if _dive_short else DIVE_SECONDS


func _enter(p: Phase) -> void:
	_phase = p
	_t = 0.0
	if p == Phase.SKY:
		_sky_wall = 0.0
	if p != Phase.PULL and _built:
		_chamber_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if p == Phase.IDLE:
		_set_visible(false)
	else:
		_pose()
	phase_changed.emit(p)


func _begin_dive() -> void:
	var req := _dive_request
	_dive_request = {}
	_dive_short = bool(req.get("short", false))
	var d: Control = req.get("display") as Control
	_display = d if d != null and is_instance_valid(d) else null
	_saved = {}
	if _display != null:
		_saved = {"material": _display.material, "scale": _display.scale, "pivot": _display.pivot_offset,
			"position": _display.position}
		if not _dive_short:
			if _dive_mat == null:
				_dive_mat = ShaderMaterial.new()
				_dive_mat.shader = DIVE_SHADER
			_display.material = _dive_mat
	_enter(Phase.DIVE)


func _finish_dive() -> void:
	if _display != null and is_instance_valid(_display) and not _saved.is_empty():
		_display.material = _saved.material
		_display.scale = _saved.scale
		_display.pivot_offset = _saved.pivot
		_display.position = _saved.position
	_display = null
	_saved = {}
	_enter(Phase.IDLE)


func _set_visible(on: bool) -> void:
	visible = on
	if _built:
		_under.visible = on
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		if not on:
			_chamber_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_source = null
			_vortex_mat.set_shader_parameter("source", null)
	if on and capture_dir != "" and not RenderingServer.frame_post_draw.is_connected(_capture):
		RenderingServer.frame_post_draw.connect(_capture)
	elif not on and RenderingServer.frame_post_draw.is_connected(_capture):
		RenderingServer.frame_post_draw.disconnect(_capture)


# --- frames ------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if manual_clock or _phase == Phase.IDLE:
		return
	# The delta without the time scale: hit-stop and the slow-motion ending must not stretch the transition.
	var dt := delta / Engine.time_scale if Engine.time_scale > 0.0001 else delta
	_frame_no += 1
	advance(dt)


## Any click or key while it shows: skip() (which does nothing on the clouds). The event is kept from the screen underneath.
func _input(event: InputEvent) -> void:
	if _phase == Phase.IDLE:
		return
	var press := (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
		or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo)
	if press:
		skip()
	if event is InputEventMouseButton or event is InputEventKey:
		get_viewport().set_input_as_handled()


func _visual() -> bool:
	return DisplayServer.get_name() != "headless" and is_inside_tree()


func _area() -> Vector2:
	return UiScale.area()


func _art(name_: String) -> Texture2D:
	if _tex.has(name_):
		return _tex[name_]
	var path := ART_DIR + name_ + ".png"
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_tex[name_] = t
	return t


func _pal() -> Dictionary:
	return PALETTES[_look]


func _build() -> void:
	if _built:
		_fit()
		return
	_built = true
	_under = CanvasLayer.new()
	_under.name = "SkyUnder"
	_under.layer = -1
	_under.visible = false
	add_child(_under)
	_under_sky = Control.new()
	_under_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under_sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_under_sky.draw.connect(_draw_under)
	_under.add_child(_under_sky)
	_vp = SubViewport.new()
	_vp.name = "Art"
	_vp.disable_3d = true
	_vp.transparent_bg = true
	_vp.snap_2d_vertices_to_pixel = true
	_vp.snap_2d_transforms_to_pixel = true
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_chamber_vp = SubViewport.new()
	_chamber_vp.name = "Chamber"
	_chamber_vp.disable_3d = true
	_chamber_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_chamber_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.add_child(_chamber_vp)  # inside the art viewport: a child viewport is drawn before its parent, so the first frame has it
	_chamber_pic = Control.new()
	_chamber_pic.draw.connect(_draw_chamber)
	_chamber_vp.add_child(_chamber_pic)
	_vortex = ColorRect.new()
	_vortex.name = "Vortex"
	_vortex_mat = ShaderMaterial.new()
	_vortex_mat.shader = VORTEX_SHADER
	_vortex_mat.set_shader_parameter("violet", VIOLET)
	_vortex_mat.set_shader_parameter("gold", GOLD)
	_vortex_mat.set_shader_parameter("core", CORE)
	_vortex.material = _vortex_mat
	_vp.add_child(_vortex)
	_pull_fx = Control.new()
	_pull_fx.name = "PullFx"
	_pull_fx.draw.connect(_draw_pull_fx)
	_vp.add_child(_pull_fx)
	_sky = Control.new()
	_sky.name = "Sky"
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SKY_SHADER
	_sky.material = _sky_mat
	_sky.draw.connect(_draw_sky)
	_vp.add_child(_sky)
	_clouds = Control.new()
	_clouds.name = "Clouds"
	_clouds_mat = ShaderMaterial.new()
	_clouds_mat.shader = SKY_SHADER  # the same reveal at the pull's end, never the clearing's hole: the clouds leave by depth
	_clouds.material = _clouds_mat
	_clouds.draw.connect(_draw_clouds)
	_vp.add_child(_clouds)
	_vignette = GradientTexture2D.new()
	_vignette.width = 128
	_vignette.height = 72
	_vignette.fill = GradientTexture2D.FILL_RADIAL
	_vignette.fill_from = Vector2(0.5, 0.5)
	_vignette.fill_to = Vector2(1.05, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.0, 0.0, 0.0))
	grad.set_color(1, Color(0.0, 0.0, 0.0, 1.0))
	grad.add_point(0.55, Color(0.0, 0.0, 0.0, 0.0))
	_vignette.gradient = grad
	_top = Control.new()
	_top.name = "Top"
	_top.draw.connect(_draw_top)
	_vp.add_child(_top)
	for c: Control in [_vortex, _pull_fx, _sky, _clouds, _top, _chamber_pic]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_show = TextureRect.new()
	_show.name = "Show"
	_show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_show.stretch_mode = TextureRect.STRETCH_SCALE
	_show.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_show.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_show.texture = _vp.get_texture()
	add_child(_show)
	_fit()


## Sizes everything to the UI area: on build and whenever the window changed (checked each frame, so a resize mid-transition is followed).
func _fit() -> void:
	var a := _area()
	var ai := Vector2i(a)
	var dev := ai * maxi(UiScale.k(), 1)
	if _vp.size != dev or _vp.size_2d_override != ai:
		# As WorldView: the art viewport renders at device resolution (area x k px) with its canvas in UI units, so the finer cloud
		# layers keep their detail; the vortex and the sky mask quantize themselves to the unit grid, the Chamber renders at 1 px a unit.
		_vp.size_2d_override = ai
		_vp.size_2d_override_stretch = true
		_vp.size = dev
		_chamber_vp.size = ai
	for c: Control in [_vortex, _pull_fx, _sky, _clouds, _top, _chamber_pic, _under_sky]:
		c.position = Vector2.ZERO
		c.size = a
	_show.position = Vector2.ZERO
	_show.size = a


## Takes the picture the vortex swirls: the God's Chamber composed from its layer art, or a screenshot of the screen as it is.
func _take_source() -> void:
	_source = null
	_src_scale = 1.0
	if _chamber:
		_chamber_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_chamber_pic.queue_redraw()
		_source = _chamber_vp.get_texture()
	else:
		var img := get_viewport().get_texture().get_image()
		if img != null and not img.is_empty():
			_source = ImageTexture.create_from_image(img)
			_src_scale = float(img.get_width()) / maxf(_area().x, 1.0)
	_vortex_mat.set_shader_parameter("source", _source)


## Puts every layer where the phase and its clock say: the shader uniforms, the display's warp, and a redraw.
func _pose() -> void:
	if _phase == Phase.DIVE and _display != null and is_instance_valid(_display) and not _dive_short and _display.material == _dive_mat:
		var pose := dive_pose(_t / DIVE_SECONDS)
		var pal := _pal()
		_dive_mat.set_shader_parameter("tilt", pose.tilt)
		_dive_mat.set_shader_parameter("zoom", pose.zoom)
		_dive_mat.set_shader_parameter("lift", pose.lift)
		_dive_mat.set_shader_parameter("dist", DIVE_DIST)
		_dive_mat.set_shader_parameter("area", _display.size)
		_dive_mat.set_shader_parameter("haze", pal.sky)
		# The far town is hazed toward the sky and its edges fade into it; both clear as it lands.
		_dive_mat.set_shader_parameter("haze_amount", pose.haze)
		_dive_mat.set_shader_parameter("edge_fade", 1.0 - smoothstep(0.75, 0.97, float(pose.fall)))
	if not _built or not visible:
		return
	_fit()
	var a := _area()
	var centre := CENTRE_CHAMBER if _chamber else CENTRE_SCREEN
	_vortex.visible = _phase == Phase.PULL
	_pull_fx.visible = _phase == Phase.PULL
	_vortex_mat.set_shader_parameter("progress", _vortex_progress())
	_vortex_mat.set_shader_parameter("time", _anim)
	_vortex_mat.set_shader_parameter("centre", centre)
	_vortex_mat.set_shader_parameter("area", a)
	var reveal := 10.0
	var hole := 0.0
	var mask_centre := centre
	if _phase == Phase.PULL:
		var into := _t - (_pull_len - SKY_IN)
		reveal = -1.0 if into < 0.0 else lerpf(0.0, 1.3, pow(into / SKY_IN, 0.8))
	elif _phase == Phase.DIVE:
		mask_centre = Vector2(0.5, 0.5)
		if not _dive_short:
			# The clearing in the sky round the far town (it follows the plane's centre): open behind the covers from the start of the
			# split, so the real plane is drawn over the painted sky, then widening as the camera falls.
			mask_centre.y += float(dive_pose(_t / DIVE_SECONDS).lift)
			hole = SPLIT_HOLE + (1.4 - SPLIT_HOLE) * smoothstep(0.02, 0.6, _fall())
	for m: ShaderMaterial in [_sky_mat, _clouds_mat]:
		m.set_shader_parameter("area", a)
		m.set_shader_parameter("centre", mask_centre)
		m.set_shader_parameter("reveal", reveal)
	_sky_mat.set_shader_parameter("hole", hole)
	_clouds_mat.set_shader_parameter("hole", 0.0)
	_sky.visible = reveal > 0.0
	_clouds.visible = reveal > 0.0
	_show.modulate.a = 1.0 - clampf(_t / SHORT_FADE, 0.0, 1.0) if _phase == Phase.DIVE and _dive_short else 1.0
	for c: CanvasItem in [_pull_fx, _sky, _clouds, _top, _under_sky]:
		c.queue_redraw()


## The vortex's own 0..1 (after the Chamber's hold).
func _vortex_progress() -> float:
	var start := CHAMBER_HOLD if _chamber else 0.0
	return clampf((_t - start) / PULL_SECONDS, 0.0, 1.0) if _phase == Phase.PULL else 1.0


# --- drawing ---------------------------------------------------------------------------------------------------------------------------

## The God's Chamber at rest, composed from its layer art as GodChamber lays it out (ChamberLayout's SCENERY and STATIONS, the design frame
## centred and scaled in the area, the desk stretched to the area's edges): the wall, its vignette, the stations, the desk.
func _draw_chamber() -> void:
	var c := _chamber_pic
	var a := _area()
	c.draw_rect(Rect2(Vector2.ZERO, a), ChamberArt.greybox_color("wall"))
	var f := UiScale.frame_scale_for(a)
	var off := UiScale.frame_offset_for(a)
	c.draw_set_transform(off, 0.0, Vector2(f, f))
	var back := Rect2(-off / f, a / f)
	for piece: Dictionary in ChamberLayout.SCENERY:
		if piece.name == "wall":
			ChamberArt.draw(c, "wall", piece.rect)
	var vig := ChamberArt.texture(ChamberLife.DIR + "vignette")
	if vig != null and ChamberLife.FILES.has("vignette"):
		c.draw_texture_rect(vig, ChamberLife.placed(ChamberLife.FILES["vignette"], Vector2.ZERO), false)
	for key: String in GodChamber.DRAW_ORDER:
		var st: Dictionary = ChamberLayout.STATIONS[key]
		ChamberArt.draw(c, key, st.get("art", st.rect))
	for piece: Dictionary in ChamberLayout.SCENERY:
		if piece.name == "desk":
			var r: Rect2 = piece.rect
			var left := minf(r.position.x, back.position.x)
			var right := maxf(r.end.x, back.end.x)
			ChamberArt.draw(c, "desk", Rect2(left, r.position.y, right - left, r.size.y))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## A sky layer's rect, from its own texture size: one uniform scale so the texture covers the area times LAYER_COVER on both axes (the
## margin its drift moves in), centred, snapped to device pixels.
func _layer_rect(tex: Texture2D) -> Rect2:
	var a := _area()
	var ts := tex.get_size() if tex != null else a
	var s := maxf(a.x / (ts.x / LAYER_COVER), a.y / (ts.y / LAYER_COVER))
	var size := ts * s
	return Rect2(_snap((a - size) * 0.5), size)


## A point snapped to the device pixel grid (k device px per unit).
func _snap(p: Vector2) -> Vector2:
	var kk := float(maxi(UiScale.k(), 1))
	return (p * kk).round() / kk


## The backdrop of the sky: the painted sky, or its flat colour when the file is missing.
func _draw_backdrop(c: CanvasItem) -> void:
	var tex := _art(_pal().art + "_sky")
	if tex == null:
		c.draw_rect(Rect2(Vector2.ZERO, _area()), _pal().sky)
		return
	c.draw_texture_rect(tex, _layer_rect(tex), false)


func _drift(amp: float, period: float) -> float:
	var kk := float(maxi(UiScale.k(), 1))
	return roundf(amp * sin(TAU * _anim / period) * kk) / kk


func _draw_under() -> void:
	_draw_backdrop(_under_sky)


func _draw_sky() -> void:
	_draw_backdrop(_sky)


## The fall's progress now (0 before the dive, 1 once landed).
func _fall() -> float:
	if _phase != Phase.DIVE or _dive_short:
		return 0.0
	return float(dive_pose(_t / DIVE_SECONDS).fall)


## The camera's depth in the dive.
func _cam_z() -> float:
	return _fall() * CAM_END


## The clouds, back to front: the mist (only once the camera nears it), the far band, the near masses. On the sky they drift; in the dive
## each is drawn at its depth's scale about the centre, widening faster than it grows tall, fading as it passes the camera.
func _draw_clouds() -> void:
	var c := _clouds
	var zc := _cam_z()
	var mist_tex := _art(_pal().art + "_far")
	if mist_tex != null and zc > 0.0:
		var sm := Z_MIST / maxf(Z_MIST - zc, 0.001)
		var am := smoothstep(1.25, 1.9, sm) * _pass_alpha(Z_MIST - zc) * 0.5
		if am > 0.0:
			# The mist: the far band again, mirrored and paler, a thin veil just above the roofs.
			_draw_layer(c, mist_tex, _layer_rect(mist_tex), sm, Color(1.25, 1.25, 1.35, am), true)
	for layer_name in ["far", "near"]:
		var tex := _art(_pal().art + "_" + layer_name)
		if tex == null:
			continue
		var at := _layer_rect(tex)
		if layer_name == "far":
			at.position.x += _drift(FAR_AMP, FAR_PERIOD)
		else:
			at.position.x += _drift(NEAR_AMP, NEAR_PERIOD)
			at.position.y += _drift(BOB_AMP, BOB_PERIOD)
		var z := Z_FAR if layer_name == "far" else Z_NEAR
		var left := z - zc
		var alpha := _pass_alpha(left)
		if alpha <= 0.0:
			continue
		_draw_layer(c, tex, at, z / maxf(left, 0.001), Color(1.0, 1.0, 1.0, alpha), false)
	_draw_covers(c)


## The cover walls (over the near clouds, under the title): two dense painted cloud walls from the sides (<look>_cover_left/right) that
## overlap in the centre, so the loading sky hides everything. At the split they slide out fast (ease-in) and grow a little; gone once
## the split is over.
func _draw_covers(c: CanvasItem) -> void:
	var a := _area()
	var mid := a * 0.5
	var open := 0.0
	var grow := 1.0
	if _phase == Phase.DIVE and not _dive_short:
		var us := clampf(_t / SPLIT_SECONDS, 0.0, 1.0)
		if us >= 1.0:
			return
		open = us * us
		grow = 1.0 + SPLIT_GROW * us
	for side in [-1.0, 1.0]:
		var shift := Vector2(side * open * SPLIT_OPEN * a.x, 0.0)
		var tex := _art(_pal().art + ("_cover_left" if side < 0.0 else "_cover_right"))
		if tex == null:
			continue
		var at := _layer_rect(tex)
		c.draw_texture_rect(tex, Rect2(_snap(mid + (at.position - mid) * grow + shift), at.size * grow), false)


## How visible a layer is `left` camera units in front of the camera: whole until it is close, gone as it passes.
static func _pass_alpha(left: float) -> float:
	return smoothstep(0.03, 0.25, left)


## One cloud layer at scale `sc` about the screen's centre, stretched wider than tall by SPLIT_BIAS per unit of extra scale (a left/right
## bias: its sides leave first and the centre clears, with no seam cut through a cloud). `mirror` flips it left to right.
func _draw_layer(c: CanvasItem, tex: Texture2D, at: Rect2, sc: float, mod: Color, mirror: bool, lean_k := 1.0) -> void:
	var mid := _area() * 0.5
	var stretch := Vector2(sc * (1.0 + (sc - 1.0) * SPLIT_BIAS * lean_k * 4.0), sc)
	var dst := Rect2(_snap(mid + (at.position - mid) * stretch), at.size * stretch)
	if mirror:
		c.draw_set_transform(dst.position + Vector2(dst.size.x, 0.0), 0.0, Vector2(-1.0, 1.0))
		c.draw_texture_rect(tex, Rect2(Vector2.ZERO, dst.size), false, mod)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		c.draw_texture_rect(tex, dst, false, mod)


## The chunks of the picture torn out and spiralling into the core, and the gold god pulled up into it.
func _draw_pull_fx() -> void:
	var p := _vortex_progress()
	if p <= 0.0:
		return
	var a := _area()
	var centre := (CENTRE_CHAMBER if _chamber else CENTRE_SCREEN) * a
	if _source != null:
		var rng := RandomNumberGenerator.new()
		rng.seed = _seed
		for i in CHUNKS:
			var ang0 := rng.randf() * TAU
			var r0 := rng.randf_range(0.22, 0.6) * a.y
			var side := rng.randf_range(16.0, 34.0)
			var t0 := rng.randf_range(0.06, 0.45)
			var spin := rng.randf_range(-5.0, 5.0)
			var k := clampf((p - t0) / 0.42, 0.0, 1.0)
			if k <= 0.0 or k >= 1.0:
				continue
			var origin := centre + Vector2(cos(ang0) * 1.6, absf(sin(ang0)) + 0.1) * r0  # below the core, where the room's things are
			var ang := ang0 + 2.6 * pow(k, 1.4)
			var rad := r0 * (1.0 - pow(k, 1.5))
			var at := centre + Vector2(cos(ang) * 1.6, sin(ang)) * rad
			var s := side * (1.0 - 0.75 * k)
			var src := Rect2((origin - Vector2(side, side) * 0.5) * _src_scale, Vector2(side, side) * _src_scale)
			var alpha := 1.0 - smoothstep(0.75, 1.0, k)
			_pull_fx.draw_set_transform(at.round(), spin * k, Vector2.ONE)
			var box := Rect2(-Vector2(s, s) * 0.5, Vector2(s, s))
			_pull_fx.draw_texture_rect_region(_source, box, src, Color(1.2, 1.15, 1.25, alpha))
			_pull_fx.draw_rect(box, Color(GOLD.r, GOLD.g, GOLD.b, 0.85 * alpha), false, LINE_W)
		_pull_fx.draw_set_transform_matrix(Transform2D.IDENTITY)
	var god := _art("god_rising")
	if god == null:
		return
	var g := clampf((p - 0.06) / 0.7, 0.0, 1.0)
	if g <= 0.0 or g >= 1.0:
		return
	var start := Vector2(a.x * 0.44, a.y * 0.95)
	var trail := [0.0, 0.035, 0.07, 0.105]
	for j in range(trail.size() - 1, -1, -1):
		var gj := clampf(g - float(trail[j]), 0.0, 1.0)
		var e := gj * gj * (3.0 - 2.0 * gj) * 0.35 + gj * gj * 0.65
		var pos := start.lerp(centre, e)
		var sc := lerpf(1.0, 0.25, e * e) * GOD_HEIGHT / maxf(god.get_size().y, 1.0)
		var rot := 0.14 * sin(gj * 7.0) + 0.9 * gj * gj
		var alpha := (1.0 - smoothstep(0.82, 1.0, g)) * smoothstep(0.0, 0.08, g)
		var size := god.get_size() * sc
		if j == 0:
			_pull_fx.draw_set_transform(pos.round(), rot, Vector2.ONE)
			_pull_fx.draw_texture_rect(god, Rect2(-size * 0.6, size * 1.2), false, Color(GOLD.r, GOLD.g, GOLD.b, 0.28 * alpha))
			_pull_fx.draw_texture_rect(god, Rect2(-size * 0.5, size), false, Color(1.0, 1.0, 1.0, alpha))
		else:
			_pull_fx.draw_set_transform(pos.round(), rot, Vector2.ONE)
			_pull_fx.draw_texture_rect(god, Rect2(-size * 0.5, size), false, Color(GOLD.r, GOLD.g, GOLD.b, alpha * 0.35 / float(j + 1)))
	_pull_fx.draw_set_transform_matrix(Transform2D.IDENTITY)


## Over the clouds: the title plate (shown on the sky, gone early in the dive) and the speed lines of the dive.
func _draw_top() -> void:
	var c := _top
	var a := _area()
	var plate_a := 0.0
	if _phase == Phase.SKY:
		plate_a = clampf(_t / 0.25, 0.0, 1.0)
	elif _phase == Phase.DIVE:
		plate_a = 1.0 - clampf(_t / 0.18, 0.0, 1.0)
	elif _phase == Phase.PULL:
		plate_a = clampf((_t - _pull_len + 0.08) / 0.08, 0.0, 1.0)
	if plate_a > 0.0:
		_draw_plate(c, a, plate_a)
	if _phase == Phase.DIVE and not _dive_short:
		var v := VIGNETTE * sin(PI * fall_x(_t / DIVE_SECONDS))
		if v > 0.01 and _vignette != null:
			c.draw_texture_rect(_vignette, Rect2(Vector2.ZERO, a), false, Color(1.0, 1.0, 1.0, v))
		_draw_speed_lines(c, a)


func _draw_plate(c: CanvasItem, a: Vector2, alpha: float) -> void:
	var pal := _pal()
	var title := String(_info.get("title", "")).to_upper()
	var line := String(_info.get("line", ""))
	var tw := UiTheme.width(title, TITLE_SIZE)
	var w := roundf(maxf(tw + 44.0, 160.0))
	var h := 30.0
	var cy := roundf(a.y * PLATE_Y)
	var plate := Rect2(roundf(a.x * 0.5 - w * 0.5), cy - h * 0.5, w, h)
	var frame := Color(pal.frame, alpha)
	var dark := Color(PLATE_EDGE, alpha)
	# The pointed ends (concept 2's plate): a diamond each side, then the body over them.
	for side in [-1.0, 1.0]:
		var tip := Vector2(plate.position.x - 8.0 if side < 0.0 else plate.end.x + 8.0, plate.get_center().y)
		var base_x := plate.position.x + 2.0 if side < 0.0 else plate.end.x - 2.0
		c.draw_colored_polygon(PackedVector2Array([tip, Vector2(base_x, plate.position.y + 3.0), Vector2(base_x, plate.end.y - 3.0)]), frame)
		var inner := tip + Vector2(-3.0 * side, 0.0)
		c.draw_colored_polygon(PackedVector2Array([inner, Vector2(base_x, plate.position.y + 6.0), Vector2(base_x, plate.end.y - 6.0)]), dark)
	c.draw_rect(plate, Color(PLATE, PLATE.a * alpha))
	c.draw_rect(plate.grow(1.0), dark, false, LINE_W)
	c.draw_rect(plate.grow(-2.0), frame, false, LINE_W)
	# The crest on top and a small diamond at each end, inside the frame.
	var top := Vector2(plate.get_center().x, plate.position.y)
	c.draw_colored_polygon(PackedVector2Array([top + Vector2(-9.0, 1.0), top + Vector2(0.0, -6.0), top + Vector2(9.0, 1.0)]), frame)
	c.draw_colored_polygon(PackedVector2Array([top + Vector2(-5.0, 0.0), top + Vector2(0.0, -3.0), top + Vector2(5.0, 0.0)]), dark)
	c.draw_rect(Rect2(top + Vector2(-1.0, -11.0), Vector2(2.0, 6.0)), frame)
	c.draw_rect(Rect2(top + Vector2(-3.0, -9.0), Vector2(6.0, 2.0)), frame)
	for side in [-1.0, 1.0]:
		var d := Vector2(plate.position.x + 10.0 if side < 0.0 else plate.end.x - 10.0, plate.get_center().y)
		c.draw_colored_polygon(PackedVector2Array([d + Vector2(0.0, -3.0), d + Vector2(3.0, 0.0), d + Vector2(0.0, 3.0), d + Vector2(-3.0, 0.0)]),
			frame)
	UiTheme.text(c, Vector2(roundf(a.x * 0.5 - tw * 0.5), cy + 8.0), title, TITLE_SIZE, Color(UiTheme.COL_TEXT, alpha), alpha)
	var lw := UiTheme.width(line, LINE_SIZE)
	var ly := plate.end.y + 15.0
	# A dark band under the line and the dots: they read on the bright day clouds too.
	var band_w := roundf(maxf(lw, 30.0) + 16.0)
	var band := Rect2(roundf(a.x * 0.5 - band_w * 0.5), plate.end.y + 4.0, band_w, 25.0)
	c.draw_rect(band, Color(PLATE, 0.72 * alpha))
	c.draw_rect(band.grow(1.0), Color(PLATE_EDGE, 0.5 * alpha), false, LINE_W)
	if line != "":
		UiTheme.text(c, Vector2(roundf(a.x * 0.5 - lw * 0.5), ly), line, LINE_SIZE, Color(pal.ink, alpha), alpha)
	# The three amber dots: pulsing while the town loads, steady once it is ready.
	for i in 3:
		var pulse := 1.0 if _ready_flag else 0.35 + 0.65 * maxf(0.0, sin(_anim * 4.0 - float(i) * 0.9))
		var dot := Rect2(roundf(a.x * 0.5 - 13.0 + float(i) * 10.0), ly + 8.0, 4.0, 4.0)
		c.draw_rect(dot.grow(1.0), Color(0.0, 0.0, 0.0, 0.45 * alpha))
		c.draw_rect(dot, Color(DOT, pulse * alpha))


func _draw_speed_lines(c: CanvasItem, a: Vector2) -> void:
	var x := fall_x(_t / DIVE_SECONDS)
	var u := x
	# Densest mid-fall, gone before the landing.
	var env := smoothstep(0.02, 0.3, x) * (1.0 - smoothstep(0.6, 0.88, x))
	if env <= 0.0:
		return
	var col: Color = _pal().streak
	var mid := a * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + 7
	for i in SPEED_LINES:
		var ang := rng.randf() * TAU
		var r0 := rng.randf_range(0.12, 0.7)
		var length := rng.randf_range(0.05, 0.16)
		var speed := rng.randf_range(0.9, 1.6)
		var thick := rng.randf() < 0.3
		var r := r0 + _fall() * speed * 1.6
		var dir := Vector2(cos(ang) * a.x / a.y, sin(ang))
		var p1 := mid + dir * r * a.y * 0.5
		var p2 := mid + dir * (r + length * (1.0 + u * 2.0)) * a.y * 0.5
		var alpha := env * (0.55 if thick else 0.4) * smoothstep(0.1, 0.3, r)
		if thick:
			c.draw_line(p1.round(), p2.round(), Color(col, alpha), LINE_W2)
		else:
			c.draw_line(p1.round(), p2.round(), Color(col, alpha), LINE_W)


# --- capture -----------------------------------------------------------------------------------------------------------------------------

## --capture-descend: every CAPTURE_EVERY-th drawn frame of the transition to `capture_dir`, named by beat.
func _capture() -> void:
	if _phase == Phase.IDLE or capture_dir == "" or not is_inside_tree():
		return
	_cap_n += 1
	if _cap_n % CAPTURE_EVERY != 1:
		return
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	var beat: String = ["idle", "pull", "sky", "dive"][_phase]
	var dir := ProjectSettings.globalize_path(capture_dir)
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join("%s_%03d_%s.png" % [capture_prefix, _cap_n, beat]))
