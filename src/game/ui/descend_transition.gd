class_name DescendTransition
extends CanvasLayer
## The way into a night (descend transition spec, 2026-12-05): the room is pulled up through a vortex (beat 1, PULL), the sky full of painted
## clouds is the loading screen with the night's title (beat 2, SKY), and when the town is ready the cloud cover tears apart from the centre
## and the camera falls through the cloud layers onto the town (beat 3, DIVE). The town under the clouds is the real one, seen through the
## real world camera: the dive calls a `driver` Callable each frame with the fall's progress t (0..1), and the caller moves the frozen
## mission's camera with it (Mission.dive_camera(), dive_zoom()). This node only draws: over everything (layer 101, above the Fader), the
## vortex, the clouds, the title, a sky haze over the world and the speed lines. Awaitable: `await pull_up(info)`, build the town,
## `set_ready()`, `await dive(driver)`.
##
## Art-direction pass A (the user's picks, 2026-12-05): the dive opens on a seam of light cracking down the centre while the cover walls
## bulge (seam(), bulge()); they then rip along it into pieces at different speeds, the torn edge's wisps lagging and curling, shredded
## puffs flying past the camera (DescendPiece masks of the painted walls, no new art); the far band falls apart into puffs at their own
## depths, so the camera falls between clouds; a light pillar stands over the landing spot from the rip and fades out by the landing
## (pillar()); and the dive is heard: wind, a tearing whoosh, a soft thump, the town's bed fading in (repo-made sounds only).
##
## Drawing: an art viewport rendered at device resolution with its canvas in UI units (as WorldView), shown with nearest filtering: the painted
## layers keep their detail, the vortex and the sky mask quantize themselves to the unit grid. The clock is real time: hit-stop and the
## slow-motion ending do not stretch it. Headless runs (the suite, references, gates) never show it: every call returns at once unless
## `test_force` is set.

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
## Beat 3, everything after ready (art-direction pass A, 2026-12-05): a seam of light cracks down the centre and the cover walls bulge
## (ANTICIPATION), then they rip into pieces that fly apart (SPLIT_SECONDS, the camera still far above), then the camera falls through the
## cloud layers onto the town, braking at the end (the landing's settle is in dive_zoom()). The fall itself is as long as before pass A
## (1.5 s); the seam adds 0.25 s and the tear's opening is 0.05 s shorter, so the dive is 0.2 s longer in all.
const DIVE_SECONDS := 2.2
const ANTICIPATION := 0.25
const SPLIT_SECONDS := 0.45
## How far the cover walls' pieces fly out over the tear (fraction of the area's width, times each piece's own `out`) and how much they
## grow as they go; how much the walls swell toward the camera over the seam, before they rip.
const SPLIT_OPEN := 0.75
const SPLIT_GROW := 0.15
const BULGE := 0.035
## The seam's light fades over this once the walls rip, widening into the pillar.
const SEAM_FADE := 0.22
const SEAM_STEPS := 60
## The light pillar (the god's arrival): it comes in over PILLAR_IN from the rip, stands over the landing spot (the screen's centre, where
## the camera dives) through the fall and fades out between these shares of the fall, gone at the landing. Three nested bands (half-widths
## at the top in screen heights, the foot PILLAR_FOOT of that) and a pool of three ellipses on the spot, each band its own flat alpha
## (stepped light, as pixel art draws it), additive.
const PILLAR_IN := 0.3
const PILLAR_OUT := Vector2(0.6, 0.97)
const PILLAR_W := [0.2, 0.13, 0.07]
const PILLAR_A := [0.1, 0.12, 0.16]
const PILLAR_FOOT := 0.6
const POOL_R := [0.2, 0.13, 0.07]
const POOL_A := [0.1, 0.13, 0.18]
const MOTES := 18
## The tear (DescendPiece shader masks of the painted walls, no new art): the cover rips along the seam (seam_x(), the ragged line the light
## cracks down), each half flies its own way, and each half carries both walls' pixels on its side (the left wall under the right, as on
## the sky), so the picture at rest is kept exactly and the opening starts at the seam. Each half is cut across into bands at COVER_CUTS
## (uv y), flying on their own clocks; per band, left half then right: delay and length (s, from the rip), how far out (x SPLIT_OPEN), how
## far up or down (screen heights) and the turn (radians) at the end. The torn edge (within STRIP_W of the seam, uv) is cut finer
## (STRIP_CUTS) into wisps that lag (WISP_LAG later, WISP_SLOW x longer), go only WISP_OUT as far, arc and curl about their own middle
## (WISP_CURL radians) while they thin out.
const COVER_CUTS := [0.0, 0.36, 0.68, 1.0]
const TEAR_LEFT := [
	{"delay": 0.0, "len": 0.40, "out": 1.05, "rise": -0.16, "turn": -0.10},
	{"delay": 0.05, "len": 0.50, "out": 0.85, "rise": 0.0, "turn": 0.03},
	{"delay": 0.02, "len": 0.36, "out": 1.15, "rise": 0.18, "turn": 0.12}]
const TEAR_RIGHT := [
	{"delay": 0.03, "len": 0.46, "out": 0.95, "rise": -0.14, "turn": 0.09},
	{"delay": 0.0, "len": 0.38, "out": 1.1, "rise": 0.02, "turn": -0.04},
	{"delay": 0.06, "len": 0.44, "out": 1.0, "rise": 0.17, "turn": -0.11}]
const SEAM_RAG := 0.012
const SEAM_NOISE := 0.014
const STRIP_W := 0.03
const STRIP_CUTS := [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
const WISP_LAG := 0.06
const WISP_SLOW := 1.5
const WISP_OUT := 0.45
const WISP_CURL := 0.9
const WISP_ARC := 0.05
## Shredded puffs: ragged blobs of the cover (both walls, as on the sky) round the seam that tear loose at the rip and fly past the camera,
## larger and faster than the walls: SHRED_GROW x their size and SHRED_FLY screen widths out along `dir` over `len` s.
const SHREDS := [
	{"c": Vector2(0.45, 0.16), "r": Vector2(0.055, 0.09), "delay": 0.0, "len": 0.38, "dir": Vector2(-1.0, -0.8), "spin": -0.5},
	{"c": Vector2(0.47, 0.5), "r": Vector2(0.05, 0.08), "delay": 0.06, "len": 0.32, "dir": Vector2(-1.0, 0.1), "spin": 0.4},
	{"c": Vector2(0.44, 0.83), "r": Vector2(0.06, 0.09), "delay": 0.03, "len": 0.4, "dir": Vector2(-0.8, 0.9), "spin": 0.35},
	{"c": Vector2(0.55, 0.3), "r": Vector2(0.055, 0.09), "delay": 0.02, "len": 0.36, "dir": Vector2(1.0, -0.5), "spin": 0.5},
	{"c": Vector2(0.53, 0.66), "r": Vector2(0.05, 0.08), "delay": 0.08, "len": 0.34, "dir": Vector2(1.0, 0.35), "spin": -0.45},
	{"c": Vector2(0.57, 0.9), "r": Vector2(0.055, 0.08), "delay": 0.05, "len": 0.4, "dir": Vector2(0.7, 1.0), "spin": -0.35}]
const SHRED_GROW := 2.4
const SHRED_FLY := 0.55
## The real camera's zoom (logical) at the dive's start and end: from far above down to Mission.INTRO_FROM_ZOOM, where the mission's intro
## sweep begins, so the intro then plays unchanged. DIVE_FROM_ZOOM is the player's furthest zoom-out (Settings.ZOOM_OUT_FAR): the ground is
## drawn out to there (TownFloor.keep_in_view), so no void shows.
const DIVE_FROM_ZOOM := 0.35
const DIVE_TO_ZOOM := 0.85
## The landing: the zoom runs a hair past DIVE_TO_ZOOM (this share of it) near the end and settles back, no shake.
const SETTLE_OVERSHOOT := 0.03
## Short transitions: the clouds fade out over this instead of the dive.
const SHORT_FADE := 0.2
## The fall's shape: it accelerates through the first FALL_BRAKE_AT of the fall and brakes over the rest (pulling up over the roofs),
## the speed continuous where they meet.
const FALL_BRAKE_AT := 0.75
const FALL_POW := 1.6
## The atmosphere over the world at the start of the dive (the sky's colour at this much), clearing as the camera lands.
const DIVE_HAZE := 0.6
## Each cloud layer's depth (camera units; the camera falls from 0 to CAM_END): it is drawn at scale z / (z - camera) about the screen's
## centre, so the nearest swells first and blows past the edges, and it fades out as it passes the camera. The sky is farthest of all.
const Z_NEAR := 1.0
const Z_FAR := 1.7
const Z_MIST := 2.5
## No flat band (pass A): the far band is broken at FAR_CUTS (uv x, ragged) into puffs, each at its own depth round Z_FAR and parting up or
## down (screen heights at scale 1, growing with the depth's scale) as the fall begins, so the camera falls between separate clouds; the
## mist near the roofs is the same puffs mirrored and paler, at depths round Z_MIST, parting the other way.
const FAR_CUTS := [0.0, 0.2, 0.42, 0.58, 0.79, 1.0]
const FAR_Z := [1.45, 1.9, 2.1, 1.65, 1.5]
const FAR_RISE := [-0.16, 0.12, 0.2, -0.15, 0.09]
const MIST_Z := [2.35, 2.55, 2.42, 2.6, 2.38]
const MIST_RISE := [0.14, -0.17, 0.12, -0.13, 0.16]
const Z_SKY := 9.0
const CAM_END := 2.75
## The left/right bias of a swelling layer: it widens faster than it grows tall (4 x this per unit of extra scale), so the centre clears first.
const SPLIT_BIAS := 0.06
## The longest step the animation takes in one frame: the frozen frame of the town's build does not jump the drift.
const MAX_STEP := 0.1

## Painted layers (Codex, fitted by tools/dev/descend_art/fit_layers.py): <art>_sky (opaque), <art>_far, <art>_near, <art>_cover_left/right (keyed).
const ART_DIR := "res://assets/descend/"
## Each layer is sized from its own texture: the texture covers the screen's size times this (its drift margin), whatever its pixel
## density (the clouds are painted finer than the 640x360 world grid: about 1056x594 for a 1.1 cover). Nearest filtering.
const LAYER_COVER := 1.1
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
## Per look: the art set, the flat sky (the art's stand-in when a file is missing), the dive's haze over the world, the plate's frame and
## line ink, the speed lines, the dive's vignette and the seam's and pillar's light (moonlight, sunlight; `beam` scales the pillar, which
## reads less over the bright day town). CURRENT uses DAY's.
const PALETTES := {
	"night": {"art": "night", "sky": NIGHT_SKY, "haze": Color("1d2548"), "frame": Color("a9b2d6"), "ink": Color("c9d2ee"),
		"streak": Color("c8d4ff"), "vignette": Color(0.0, 0.0, 0.02, 1.0), "light": Color("cfdcff"), "beam": 1.0},
	"day": {"art": "day", "sky": DAY_SKY, "haze": Color("c9bcc2"), "frame": Color("e0c27a"), "ink": Color("f3e6c6"),
		"streak": Color("fff1d6"), "vignette": Color(0.16, 0.1, 0.05, 0.6), "light": Color("ffe2a0"), "beam": 1.5},
}
const PLATE := Color(0.075, 0.066, 0.11, 0.94)
const PLATE_EDGE := Color("07060b")
const DOT := Color("ffb347")
## The title plate: about 40% of the screen's width (PLATE_MIN_W of the 640 design width, scaled with the design frame), as concept 2's. Title at 33 u, the line at 22 u (legible at 1080p).
const TITLE_SIZE := UiTheme.TEXT_XL
const LINE_SIZE := UiTheme.TEXT_L
const PLATE_SCALE := 1.6
const PLATE_MIN_W := 256.0
## The plate's centre, in screen heights from the top.
const PLATE_Y := 0.36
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

## Sound (pass A): the wind builds through the dive from the seam, a tearing whoosh at the rip, a soft low thump at the landing (GodotSfxr
## scores, tools/audio/sfxr/descend/), and the town's own bed for the look (the Ambience catalog's amb_night / amb_day) fading in from
## BED_FROM of the fall to its level at the landing, then handed over to the mission's Ambience (which eases its bed in from silence) over
## BED_HANDOFF. The wind fades over WIND_OUT at the landing. None in the short transition. Heard only where the transition is drawn.
const WIND := &"descend_wind"
const TEAR := &"descend_tear"
const LAND := &"descend_land"
const BEDS := {"night": &"amb_night", "day": &"amb_day"}
const BED_FROM := 0.35
const BED_HANDOFF := 3.0
const WIND_OUT := 0.35
const SOUND_BUS := &"SFX"
const BED_BUS := &"Ambience"

const PIECE_SHADER := preload("res://src/game/ui/descend_piece.gdshader")
const VORTEX_SHADER := preload("res://src/game/ui/descend_vortex.gdshader")
const SKY_SHADER := preload("res://src/game/ui/descend_sky.gdshader")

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
var _driver := Callable()
var _last_t := -1.0
var _seed := 0
var _cap_n := 0
var _frame_no := 0
## The cues the dive asked for, oldest first (kept headless too, where nothing plays, so a test can tell what would have been heard).
var sounds_asked: Array[StringName] = []
var _tore := false
var _bed_on := false
var _bed_gain := 0.0
var _players := {}
var _bed_tween: Tween
var _wind_tween: Tween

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
var _chamber_vp: SubViewport
var _chamber_pic: Control
var _source: Texture2D
var _src_scale := 1.0
var _vortex_mat: ShaderMaterial
var _sky_mat: ShaderMaterial
var _tex := {}
var _haze: Control
var _pillar: Control
var _glow: Control
## The torn pieces (pass A), each its own Control with its own DescendPiece mask: {kind: "mist" | "far" | "body" | "wisp" | "shred", ctrl,
## mat, and its spec}; drawn in that order of kinds (back to front).
var _pieces: Array[Dictionary] = []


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


## Where the seam and the tear's opening end and the fall begins in the dive (0..1): the camera waits far above until then.
static func split_share() -> float:
	return (ANTICIPATION + SPLIT_SECONDS) / DIVE_SECONDS


## The seam of light at `u` seconds into the dive (0..1): it cracks open over the anticipation, is whole at the rip and fades over
## SEAM_FADE as it widens into the pillar.
static func seam(u: float) -> float:
	if u < 0.0:
		return 0.0
	if u < ANTICIPATION:
		return smoothstep(0.0, ANTICIPATION * 0.7, u)
	return 1.0 - smoothstep(ANTICIPATION, ANTICIPATION + SEAM_FADE, u)


## How much the cover walls have swollen toward the camera at `u` (0 to BULGE over the anticipation; the pieces keep it as they fly).
static func bulge(u: float) -> float:
	return BULGE * smoothstep(0.0, ANTICIPATION, u)


## The tear's opening (0..1) at `u`: 0 through the anticipation, 1 once the split is over.
static func tear(u: float) -> float:
	return clampf((u - ANTICIPATION) / SPLIT_SECONDS, 0.0, 1.0)


## The light pillar's strength (0..1) at `u`: none before the rip, in over PILLAR_IN, gone by the landing (PILLAR_OUT of the fall).
static func pillar(u: float) -> float:
	var on := smoothstep(ANTICIPATION, ANTICIPATION + PILLAR_IN, u)
	return on * (1.0 - smoothstep(PILLAR_OUT.x, PILLAR_OUT.y, fall_x(u / DIVE_SECONDS)))


## A torn piece's own clock (0..1) at `u`: from the rip plus its delay, over its length.
static func piece_k(u: float, delay: float, length: float) -> float:
	return clampf((u - ANTICIPATION - delay) / maxf(length, 0.001), 0.0, 1.0)


## The fall's own clock (0..1) at a point u of the dive: 0 through the split.
static func fall_x(u: float) -> float:
	return clampf((u - split_share()) / (1.0 - split_share()), 0.0, 1.0)


## What the driver is given at a point u (0..1) of the dive: 0 through the split, then the fall's progress (fast through the middle,
## braking at the end), 1 at the end. Never goes back.
static func dive_t(u: float) -> float:
	return fall(fall_x(u))


## The camera's logical zoom for a driver's t: DIVE_FROM_ZOOM to DIVE_TO_ZOOM, running SETTLE_OVERSHOOT past it near the end and settling
## back (the landing). t 0 is DIVE_FROM_ZOOM, t 1 exactly DIVE_TO_ZOOM.
static func dive_zoom(t: float, from := DIVE_FROM_ZOOM, to := DIVE_TO_ZOOM) -> float:
	t = clampf(t, 0.0, 1.0)
	var bump := smoothstep(0.88, 0.97, t) * (1.0 - smoothstep(0.97, 1.0, t))
	return lerpf(from, to, t) + to * SETTLE_OVERSHOOT * bump


func phase() -> Phase:
	return _phase


## Seconds into the current phase (real time: the time scale never stretches it).
func clock() -> float:
	return _t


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
	sounds_asked.clear()
	_stop_sounds()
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


## Beat 3. Waits for set_ready() and the minimum, then tears the cover open and falls through the clouds. `driver.call(t)` runs on every
## frame of the dive with t from dive_t() (0 through the split, rising to exactly 1 at the end, never back), so the caller can move the
## real camera (e.g. Mission.dive_camera(dive_zoom(t))); a skip calls it with 1 at once. `short`: a cloud fade, and the driver is called
## once, with 1. Returns once the transition is hidden. Does nothing when the transition is not running.
func dive(driver: Callable, short := false) -> void:
	if not active() or _phase == Phase.IDLE:
		return
	_dive_request = {"driver": driver, "short": short or _short}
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
					_dive_request = {"driver": Callable(), "short": _short}
			if may_leave() and not _dive_request.is_empty():
				_begin_dive()
		Phase.DIVE:
			_t += dt
			if _t >= _dive_len():
				_finish_dive()
			elif not _dive_short:
				_drive(dive_t(_t / DIVE_SECONDS))
				_dive_sound()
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
	_driver = req.get("driver", Callable())
	_last_t = -1.0
	_tore = false
	_bed_on = false
	_enter(Phase.DIVE)
	_drive(1.0 if _dive_short else 0.0)
	if not _dive_short:
		_play(WIND)


func _finish_dive() -> void:
	if _last_t < 1.0:
		_drive(1.0)  # the camera ends exactly where the intro begins, after a skip too
	_driver = Callable()
	if not _dive_short:
		_land_sound()
	_enter(Phase.IDLE)


## Hands t to the driver (never less than the last t: monotonic).
func _drive(t: float) -> void:
	t = maxf(t, _last_t)
	_last_t = t
	if _driver.is_valid():
		_driver.call(t)


func _set_visible(on: bool) -> void:
	visible = on
	if _built:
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
	_haze = Control.new()
	_haze.name = "Haze"
	_haze.draw.connect(_draw_haze)
	_vp.add_child(_haze)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_pillar = Control.new()
	_pillar.name = "Pillar"
	_pillar.material = add
	_pillar.draw.connect(_draw_pillar)
	_vp.add_child(_pillar)
	_pieces.clear()
	for kind: String in ["mist", "far"]:
		for j in FAR_CUTS.size() - 1:
			_add_piece({"kind": kind, "j": j, "axis": 1, "lo": FAR_CUTS[j], "hi": FAR_CUTS[j + 1], "seed": 7.0 if kind == "mist" else 0.0})  # one seed per layer: neighbours share their cut
	_clouds = Control.new()
	_clouds.name = "Clouds"
	_clouds_mat = ShaderMaterial.new()
	_clouds_mat.shader = SKY_SHADER  # the same reveal at the pull's end, never the clearing's hole: the clouds leave by depth
	_clouds.material = _clouds_mat
	_clouds.draw.connect(_draw_clouds)
	_vp.add_child(_clouds)
	for side: float in [-1.0, 1.0]:
		for b in COVER_CUTS.size() - 1:
			var spec: Dictionary = (TEAR_LEFT if side < 0.0 else TEAR_RIGHT)[b]
			_add_piece({"kind": "body", "side": side, "b": b, "axis": 0, "lo": COVER_CUTS[b], "hi": COVER_CUTS[b + 1],
				"seed": 5.0 if side > 0.0 else 1.0, "strip": 0.0, "tear": spec})
	for side: float in [-1.0, 1.0]:
		for b in STRIP_CUTS.size() - 1:
			# A wisp of the torn edge takes the clock of the wall band it sits in.
			var v := (float(STRIP_CUTS[b]) + float(STRIP_CUTS[b + 1])) * 0.5
			var band := 0
			while band < COVER_CUTS.size() - 2 and v > float(COVER_CUTS[band + 1]):
				band += 1
			_add_piece({"kind": "wisp", "side": side, "b": b, "axis": 0, "lo": STRIP_CUTS[b], "hi": STRIP_CUTS[b + 1],
				"seed": 3.0 if side > 0.0 else 2.0, "strip": 1.0, "tear": (TEAR_LEFT if side < 0.0 else TEAR_RIGHT)[band]})
	for i in SHREDS.size():
		var sh: Dictionary = SHREDS[i]
		_add_piece({"kind": "shred", "i": i, "axis": 2, "c": sh.c, "r": sh.r, "seed": 2.3 * i, "shred": sh})
	_glow = Control.new()
	_glow.name = "Glow"
	_glow.material = add
	_glow.draw.connect(_draw_seam)
	_vp.add_child(_glow)
	_vignette = GradientTexture2D.new()
	_vignette.width = 128
	_vignette.height = 72
	_vignette.fill = GradientTexture2D.FILL_RADIAL
	_vignette.fill_from = Vector2(0.5, 0.5)
	_vignette.fill_to = Vector2(1.05, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.0))  # white: the look's vignette colour tints it
	grad.set_color(1, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.55, Color(1.0, 1.0, 1.0, 0.0))
	_vignette.gradient = grad
	_top = Control.new()
	_top.name = "Top"
	_top.draw.connect(_draw_top)
	_vp.add_child(_top)
	for c: Control in _controls():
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


## Every full-area Control of the art viewport.
func _controls() -> Array[Control]:
	var out: Array[Control] = [_vortex, _pull_fx, _sky, _haze, _pillar, _clouds, _glow, _top, _chamber_pic]
	for p: Dictionary in _pieces:
		out.append(p.ctrl)
	return out


## One torn piece: its own Control (drawn in the order made) with its own DescendPiece mask.
func _add_piece(spec: Dictionary) -> void:
	var c := Control.new()
	c.name = "Piece_%s_%d" % [spec.kind, _pieces.size()]
	c.visible = false
	var m := ShaderMaterial.new()
	m.shader = PIECE_SHADER
	m.set_shader_parameter("axis", spec.axis)
	m.set_shader_parameter("seed", spec.seed)
	if spec.axis == 2:
		m.set_shader_parameter("blob_c", spec.c)
		m.set_shader_parameter("blob_r", spec.r)
	else:
		m.set_shader_parameter("lo", spec.lo)
		m.set_shader_parameter("hi", spec.hi)
	m.set_shader_parameter("side", spec.get("side", 0.0) if spec.kind == "body" or spec.kind == "wisp" else 0.0)
	m.set_shader_parameter("seam_rag", SEAM_RAG)
	m.set_shader_parameter("seam_noise", SEAM_NOISE)
	m.set_shader_parameter("strip", spec.get("strip", -1.0))
	m.set_shader_parameter("strip_w", STRIP_W)
	c.material = m
	spec["ctrl"] = c
	spec["mat"] = m
	var at := _pieces.size()
	c.draw.connect(_draw_piece.bind(at))
	_pieces.append(spec)
	_vp.add_child(c)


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
	for c: Control in _controls():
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


## Puts every layer where the phase and its clock say: the shader uniforms and a redraw.
func _pose() -> void:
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
	for m: ShaderMaterial in [_sky_mat, _clouds_mat]:
		m.set_shader_parameter("area", a)
		m.set_shader_parameter("centre", mask_centre)
		m.set_shader_parameter("reveal", reveal)
	_sky_mat.set_shader_parameter("hole", hole)
	_clouds_mat.set_shader_parameter("hole", 0.0)
	# In the dive the painted sky gives way to the real world under the clouds (a haze of its colour stays over it for a while).
	_sky.visible = reveal > 0.0 and not (_phase == Phase.DIVE and not _dive_short)
	_clouds.visible = reveal > 0.0
	_show.modulate.a = 1.0 - clampf(_t / SHORT_FADE, 0.0, 1.0) if _phase == Phase.DIVE and _dive_short else 1.0
	# Pass A's layers: only in the full dive. The far band is whole on the sky (in _clouds) and its puffs in the dive; the walls are whole
	# until the rip (bulging in _clouds) and their pieces after it.
	var full_dive := _phase == Phase.DIVE and not _dive_short
	_haze.visible = full_dive
	_pillar.visible = full_dive and pillar(_t) > 0.0
	_glow.visible = full_dive and seam(_t) > 0.0
	for p: Dictionary in _pieces:
		var on := full_dive
		if on and (p.kind == "body" or p.kind == "wisp" or p.kind == "shred"):
			on = _t >= ANTICIPATION
		var c: Control = p.ctrl
		c.visible = on
		if on:
			var tex := _piece_tex(p)
			if tex != null:
				(p.mat as ShaderMaterial).set_shader_parameter("tex_px", tex.get_size())
			c.queue_redraw()
	for c: CanvasItem in [_pull_fx, _sky, _clouds, _top, _haze, _pillar, _glow]:
		if c.visible:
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


func _draw_sky() -> void:
	_draw_backdrop(_sky)


## The fall's progress now (0 before the dive, 1 once landed).
func _fall() -> float:
	if _phase != Phase.DIVE or _dive_short:
		return 0.0
	return dive_t(_t / DIVE_SECONDS)


## The camera's depth in the dive.
func _cam_z() -> float:
	return _fall() * CAM_END


## The clouds on the sky and in the dive (pass A): the far band whole (on the sky and in the short fade; in the dive its puffs are pieces),
## the near masses (in the dive at their depth's scale about the centre, widening faster than they grow tall, fading as they pass the
## camera) and the cover walls whole (until they rip: then their pieces fly).
func _draw_clouds() -> void:
	var c := _clouds
	var zc := _cam_z()
	var full_dive := _phase == Phase.DIVE and not _dive_short
	for layer_name in ["far", "near"]:
		if layer_name == "far" and full_dive:
			continue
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
	if not full_dive or _t < ANTICIPATION:
		_draw_covers(c)


## The air between the camera and the town in the dive: the sky's colour over the world, thinning as the camera falls.
func _draw_haze() -> void:
	var hz := DIVE_HAZE * pow(1.0 - _fall(), 1.5)
	if hz > 0.0:
		_haze.draw_rect(Rect2(Vector2.ZERO, _area()), Color(_pal().haze, hz))


## The cover walls whole (over the near clouds, under the title): two dense painted cloud walls from the sides (<look>_cover_left/right)
## that overlap in the centre, so the loading sky hides everything. Over the anticipation they swell toward the camera (bulge()).
func _draw_covers(c: CanvasItem) -> void:
	var grow := 1.0
	if _phase == Phase.DIVE and not _dive_short:
		grow += bulge(_t)
	for side in [-1.0, 1.0]:
		var tex := _art(_pal().art + ("_cover_left" if side < 0.0 else "_cover_right"))
		if tex == null:
			continue
		var r := _cover_rect(tex, grow)
		c.draw_texture_rect(tex, Rect2(_snap(r.position), r.size), false)


## A cover wall's rect, swollen by `grow` about the centre.
func _cover_rect(tex: Texture2D, grow: float) -> Rect2:
	var mid := _area() * 0.5
	var at := _layer_rect(tex)
	return Rect2(mid + (at.position - mid) * grow, at.size * grow)


## The texture a piece is cut from: the far band, or (the tear's pieces carry both walls) the left wall, drawn first.
func _piece_tex(p: Dictionary) -> Texture2D:
	if p.kind == "far" or p.kind == "mist":
		return _art(_pal().art + "_far")
	return _art(_pal().art + "_cover_left")


## The seam the cover rips along, in the walls' uv x at height v (0..1): a ragged line down the middle (as the DescendPiece shader's).
static func seam_x(v: float) -> float:
	return 0.5 + SEAM_RAG * (0.6 * sin(v * 23.0 + 1.1) + 0.4 * sin(v * 57.0 + 0.3)) + SEAM_NOISE * _rough(v, 7)


## The DescendPiece shader's integer hash (0..1), bit for bit, so the seam's light follows the cut exactly.
static func _hash1(i: int) -> float:
	var x := (i * 747796405 + 2891336453) & 0xFFFFFFFF
	x = (((x >> ((x >> 28) + 4)) ^ x) * 277803737) & 0xFFFFFFFF
	x = ((x >> 22) ^ x) & 0xFFFFFFFF
	return float(x) / 4294967295.0


static func _vnoise(t: float) -> float:
	var f := floorf(t)
	return lerpf(_hash1(int(f)), _hash1(int(f) + 1), smoothstep(0.0, 1.0, t - f))


## The shader's rough edge: a value-noise wobble plus a fine step every few texels.
static func _rough(t: float, salt: int) -> float:
	return (_vnoise(t * 30.0 + float(salt) * 13.0) - 0.5) + 0.5 * (_hash1(int(floorf(t * 150.0)) + salt * 1009) - 0.5)


## One torn piece where its clock puts it (pass A). Each draws the part of its layer's texture that holds it (its mask keeps its own
## pixels), moved, turned and scaled about a pivot.
func _draw_piece(i: int) -> void:
	if i >= _pieces.size() or _phase != Phase.DIVE or _dive_short:
		return
	var p: Dictionary = _pieces[i]
	var c: Control = p.ctrl
	var tex := _piece_tex(p)
	if tex == null:
		return
	var a := _area()
	var mid := a * 0.5
	var u := _t
	match String(p.kind):
		"far", "mist":
			var mist: bool = p.kind == "mist"
			var j: int = p.j
			var zc := _cam_z()
			var z: float = MIST_Z[j] if mist else FAR_Z[j]
			var left := z - zc
			var sc := z / maxf(left, 0.001)
			var alpha := _pass_alpha(left)
			if mist:
				alpha *= smoothstep(1.25, 1.9, sc) * 0.5
			if alpha <= 0.0:
				return
			var at := _layer_rect(tex)
			at.position.x += _drift(FAR_AMP, FAR_PERIOD)
			var rise: float = MIST_RISE[j] if mist else FAR_RISE[j]
			at.position.y += rise * a.y  # parted already under the covers: the band is never whole in the dive
			var band := Rect2(float(p.lo) - 0.05, 0.0, float(p.hi) - float(p.lo) + 0.1, 1.0)
			var tint := Color(1.25, 1.25, 1.35, alpha) if mist else Color(1.0, 1.0, 1.0, alpha)
			_draw_region(c, tex, at, band, mid, mid, 0.0, Vector2(-sc if mist else sc, sc), tint)
		"body", "wisp":
			var side: float = p.side
			var tr: Dictionary = p.tear
			var wisp: bool = p.kind == "wisp"
			var k := piece_k(u, float(tr.delay) + (WISP_LAG if wisp else 0.0), float(tr.len) * (WISP_SLOW if wisp else 1.0))
			var r := _cover_rect(tex, 1.0 + bulge(u))
			var lo := float(p.lo)
			var hi := float(p.hi)
			var bc := (lo + hi) * 0.5
			# The pivot: the seam at the band's middle (a wisp curls about its own middle, just inside the torn edge).
			var pivot := r.position + Vector2(seam_x(bc) + (side * STRIP_W * 0.5 if wisp else 0.0), bc) * r.size
			var span := Rect2(0.0, lo - 0.06, 1.0, hi - lo + 0.12)
			if wisp:
				var w := STRIP_W * 1.8
				span = Rect2(0.5 - w - SEAM_RAG if side < 0.0 else 0.5 - SEAM_RAG, lo - 0.06, w + SEAM_RAG * 2.0, hi - lo + 0.12)
			var shift: Vector2
			var turn: float
			var sc: float
			var alpha := 1.0
			if wisp:
				var e := pow(k, 1.5)
				var curl := WISP_CURL * (1.0 if (int(p.b) + (1 if side > 0.0 else 0)) % 2 == 0 else -1.0)
				shift = Vector2(side * e * SPLIT_OPEN * WISP_OUT * a.x, (float(tr.rise) * e - WISP_ARC * sin(PI * k)) * a.y)
				turn = curl * pow(k, 1.2)
				sc = 1.0 + 0.35 * k
				alpha = 1.0 - smoothstep(0.4, 1.0, k)
			else:
				var e := pow(k, 1.6)
				shift = Vector2(side * e * SPLIT_OPEN * float(tr.out) * a.x, float(tr.rise) * e * a.y)
				turn = float(tr.turn) * e
				sc = 1.0 + SPLIT_GROW * k
				if k >= 1.0:
					return  # flown off the screen
			if alpha <= 0.0:
				return
			_draw_walls(c, r, span, pivot, pivot + shift, turn, Vector2(sc, sc), Color(1.0, 1.0, 1.0, alpha))
		"shred":
			var sh: Dictionary = p.shred
			var k := piece_k(u, float(sh.delay), float(sh.len))
			if k <= 0.0 or k >= 1.0:
				return
			var r := _cover_rect(tex, 1.0 + bulge(u))
			var cuv: Vector2 = sh.c
			var ruv: Vector2 = sh.r
			var p0 := r.position + cuv * r.size
			var e := pow(k, 1.3)
			var dir := (sh.dir as Vector2).normalized()
			var sc := 1.0 + SHRED_GROW * e
			var alpha := 1.0 - smoothstep(0.55, 1.0, k)
			var box := Rect2(cuv - ruv * 1.4, ruv * 2.8)
			_draw_walls(c, r, box, p0, p0 + dir * e * SHRED_FLY * a.x, float(sh.spin) * e, Vector2(sc, sc), Color(1.0, 1.0, 1.0, alpha))


## Both cover walls' part `uv` under one transform, the left wall first (as on the sky): a piece of the cover as the player saw it.
func _draw_walls(c: CanvasItem, rest: Rect2, uv: Rect2, pivot: Vector2, pos: Vector2, turn: float, sc: Vector2, mod: Color) -> void:
	for wall in ["_cover_left", "_cover_right"]:
		var tex := _art(_pal().art + wall)
		if tex != null:
			_draw_region(c, tex, rest, uv, pivot, pos, turn, sc, mod)


## Draws the part `uv` (texture uv) of `tex` laid over `rest`, moved so the point `pivot` of it lands on `pos`, turned by `turn` and scaled
## by `sc` about it.
func _draw_region(c: CanvasItem, tex: Texture2D, rest: Rect2, uv: Rect2, pivot: Vector2, pos: Vector2, turn: float, sc: Vector2,
		mod: Color) -> void:
	var part := uv.intersection(Rect2(0.0, 0.0, 1.0, 1.0))
	if part.size.x <= 0.0 or part.size.y <= 0.0:
		return
	var ts := tex.get_size()
	var src := Rect2(part.position * ts, part.size * ts)
	var dst := Rect2(rest.position + part.position * rest.size - pivot, part.size * rest.size)
	c.draw_set_transform(_snap(pos), turn, sc)
	c.draw_texture_rect_region(tex, dst, src, mod)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## The seam (anticipation): a thin jagged crack of light down the centre where the walls meet, with a stepped glow round it, flickering;
## at the rip it widens and fades into the pillar. Additive.
func _draw_seam() -> void:
	var s := seam(_t)
	if s <= 0.0:
		return
	var a := _area()
	var col: Color = _pal().light
	var rip := smoothstep(ANTICIPATION, ANTICIPATION + SEAM_FADE, _t)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + 31 + int(_t * 24.0)  # a new flicker every 1/24 s
	var flick := 0.85 + 0.15 * rng.randf()
	var tex := _art(_pal().art + "_cover_left")
	var r := _cover_rect(tex, 1.0 + bulge(_t)) if tex != null else Rect2(Vector2.ZERO, a)
	# The crack: the seam's own line, opening from the middle outward over the anticipation (it runs the whole height by the rip).
	var reach := smoothstep(0.0, ANTICIPATION * 0.8, _t)
	var pts := PackedVector2Array()
	for j in SEAM_STEPS + 1:
		var v := float(j) / float(SEAM_STEPS)
		var y := r.position.y + v * r.size.y
		if absf(y - a.y * 0.5) > a.y * 0.55 * reach:
			continue
		pts.append(_snap(Vector2(r.position.x + seam_x(v) * r.size.x, y)))
	var widths := [14.0, 7.0, 3.0]
	var alphas := [0.08, 0.12, 0.2]
	var half_h := a.y * 0.55 * reach
	for n in widths.size():
		var w: float = widths[n] * (0.6 + 0.4 * s) * (1.0 + 5.0 * rip)
		_glow.draw_rect(Rect2(_snap(Vector2(a.x * 0.5 - w, a.y * 0.5 - half_h)), Vector2(roundf(w * 2.0), half_h * 2.0)),
			Color(col, alphas[n] * s * flick))
	if pts.size() >= 2:
		_glow.draw_polyline(pts, Color(col, 0.9 * s * flick), LINE_W2)
		_glow.draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.7 * s * flick * (1.0 - rip)), LINE_W)


## The light pillar (the god's arrival): from the rip through the fall, a beam from the top of the screen down onto the landing spot (the
## centre, where the camera dives), stepped bands and a stepped pool on the spot, a few motes drifting down in it; widening as the camera
## nears, gone at the landing. Additive, moonlight blue-white at NIGHT, warm sunlight by DAY.
func _draw_pillar() -> void:
	var pa := pillar(_t) * float(_pal().beam)
	if pa <= 0.0:
		return
	var a := _area()
	var col: Color = _pal().light
	var spot := a * 0.5
	var grow := lerpf(1.0, 1.8, _fall())
	var sway := 1.0 + 0.03 * sin(_anim * 2.3)
	for n in PILLAR_W.size():
		var top := float(PILLAR_W[n]) * a.y * grow * sway
		var foot := top * PILLAR_FOOT
		var poly := PackedVector2Array([_snap(Vector2(spot.x - top, 0.0)), _snap(Vector2(spot.x + top, 0.0)),
			_snap(Vector2(spot.x + foot, spot.y)), _snap(Vector2(spot.x - foot, spot.y))])
		_pillar.draw_colored_polygon(poly, Color(col, float(PILLAR_A[n]) * pa))
	for n in POOL_R.size():
		var rx := float(POOL_R[n]) * a.y * grow * sway
		var pts := PackedVector2Array()
		for i in 28:
			var ang := TAU * float(i) / 28.0
			pts.append(_snap(spot + Vector2(cos(ang) * rx, sin(ang) * rx * 0.5)))
		_pillar.draw_colored_polygon(pts, Color(col, float(POOL_A[n]) * pa))
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + 53
	for i in MOTES:
		var lane := rng.randf_range(-1.0, 1.0)
		var speed := rng.randf_range(0.15, 0.4)
		var y := fposmod(rng.randf() + _anim * speed, 1.0) * spot.y
		var half := lerpf(float(PILLAR_W[1]), float(PILLAR_W[1]) * PILLAR_FOOT, y / spot.y) * a.y * grow
		var m := rng.randf_range(1.0, 2.0)
		_pillar.draw_rect(Rect2(_snap(Vector2(spot.x + lane * half, y)), Vector2(m, m)), Color(col, 0.5 * pa * sin(PI * y / spot.y)))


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


## The chunks of the picture torn out and spiralling into the core.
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
		var fs := UiScale.frame_scale_for(a)
		c.draw_set_transform(_snap(Vector2(a.x * 0.5, a.y * PLATE_Y)), 0.0, Vector2(fs, fs))
		_draw_plate(c, plate_a)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if _phase == Phase.DIVE and not _dive_short:
		var v := VIGNETTE * sin(PI * fall_x(_t / DIVE_SECONDS))
		if v > 0.01 and _vignette != null:
			var vc: Color = _pal().vignette
			c.draw_texture_rect(_vignette, Rect2(Vector2.ZERO, a), false, Color(vc.r, vc.g, vc.b, v * vc.a))
		_draw_speed_lines(c, a)


## The plate in design units (640x360 layout, centred on the origin); _draw_top scales it with the design frame (UiScale.frame_scale), so it
## keeps its share of the screen in any window, as every menu page does.
func _draw_plate(c: CanvasItem, alpha: float) -> void:
	var pal := _pal()
	var g := PLATE_SCALE
	var title := String(_info.get("title", "")).to_upper()
	var line := String(_info.get("line", ""))
	var tw := UiTheme.width(title, TITLE_SIZE)
	var w := roundf(maxf(tw + 36.0 * g, PLATE_MIN_W))
	var h := roundf(30.0 * g)
	var plate := Rect2(-roundf(w * 0.5), -roundf(h * 0.5), w, h)
	var frame := Color(pal.frame, alpha)
	var dark := Color(PLATE_EDGE, alpha)
	var mid_y := plate.get_center().y
	# The pointed ends (concept 2's plate): a diamond each side, then the body over them.
	for side in [-1.0, 1.0]:
		var tip := Vector2(plate.position.x - roundf(9.0 * g) if side < 0.0 else plate.end.x + roundf(9.0 * g), mid_y)
		var base_x := plate.position.x + 2.0 if side < 0.0 else plate.end.x - 2.0
		c.draw_colored_polygon(PackedVector2Array([tip, Vector2(base_x, plate.position.y + roundf(3.0 * g)),
			Vector2(base_x, plate.end.y - roundf(3.0 * g))]), frame)
		var inner := tip + Vector2(-roundf(3.0 * g) * side, 0.0)
		c.draw_colored_polygon(PackedVector2Array([inner, Vector2(base_x, plate.position.y + roundf(6.0 * g)),
			Vector2(base_x, plate.end.y - roundf(6.0 * g))]), dark)
	c.draw_rect(plate, Color(PLATE, PLATE.a * alpha))
	c.draw_rect(plate.grow(1.0), dark, false, LINE_W)
	c.draw_rect(plate.grow(-3.0), frame, false, LINE_W2)
	c.draw_rect(plate.grow(-6.0), Color(pal.frame, 0.35 * alpha), false, LINE_W)
	# The crest on top and a diamond at each end, inside the frame.
	var top := Vector2(plate.get_center().x, plate.position.y)
	c.draw_colored_polygon(PackedVector2Array([top + Vector2(-14.0, 1.0), top + Vector2(0.0, -10.0), top + Vector2(14.0, 1.0)]), frame)
	c.draw_colored_polygon(PackedVector2Array([top + Vector2(-8.0, 0.0), top + Vector2(0.0, -5.0), top + Vector2(8.0, 0.0)]), dark)
	c.draw_rect(Rect2(top + Vector2(-1.0, -18.0), Vector2(3.0, 9.0)), frame)
	c.draw_rect(Rect2(top + Vector2(-4.0, -15.0), Vector2(9.0, 3.0)), frame)
	for side in [-1.0, 1.0]:
		var d := Vector2(plate.position.x + roundf(14.0 * g) if side < 0.0 else plate.end.x - roundf(14.0 * g), mid_y)
		c.draw_colored_polygon(PackedVector2Array([d + Vector2(0.0, -5.0), d + Vector2(5.0, 0.0), d + Vector2(0.0, 5.0), d + Vector2(-5.0, 0.0)]),
			frame)
		c.draw_rect(Rect2(d - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), dark)
	UiTheme.text(c, Vector2(-roundf(tw * 0.5), mid_y + roundf(TITLE_SIZE * 0.36)), title, TITLE_SIZE, Color(UiTheme.COL_TEXT, alpha),
		alpha)
	var lw := UiTheme.width(line, LINE_SIZE)
	# A dark band under the line and the dots: they read on the bright day clouds too.
	var band_w := roundf(maxf(lw, 40.0) + 24.0)
	var band := Rect2(-roundf(band_w * 0.5), plate.end.y + 6.0, band_w, 44.0)
	c.draw_rect(band, Color(PLATE, 0.78 * alpha))
	c.draw_rect(band.grow(1.0), Color(PLATE_EDGE, 0.5 * alpha), false, LINE_W)
	var ly := band.position.y + 22.0
	if line != "":
		UiTheme.text(c, Vector2(-roundf(lw * 0.5), ly), line, LINE_SIZE, Color(pal.ink, alpha), alpha)
	# The three amber dots: pulsing while the town loads, steady once it is ready.
	for i in 3:
		var pulse := 1.0 if _ready_flag else 0.35 + 0.65 * maxf(0.0, sin(_anim * 4.0 - float(i) * 0.9))
		var dot := Rect2(-19.0 + float(i) * 14.0, ly + 8.0, 6.0, 6.0)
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


# --- sound -------------------------------------------------------------------------------------------------------------------------------

## The dive's sounds on its clock: the tearing whoosh at the rip, the town's bed from BED_FROM of the fall, rising to its level at the landing.
func _dive_sound() -> void:
	if not _tore and _t >= ANTICIPATION:
		_tore = true
		_play(TEAR)
	var x := fall_x(_t / DIVE_SECONDS)
	if not _bed_on and x >= BED_FROM:
		_bed_on = true
		_bed_gain = 0.0
		_play(BEDS[_look], -80.0)
	if _bed_on:
		_set_bed_gain(smoothstep(BED_FROM, 1.0, x))


## The landing: the thump, the wind blown out, the bed handed over to the mission's own Ambience.
func _land_sound() -> void:
	_play(LAND)
	var wind: AudioStreamPlayer = _players.get(WIND)
	if wind != null and wind.playing:
		_wind_tween = _fade(wind, WIND_OUT)
	if _bed_on and _players.has(BEDS[_look]):
		if _bed_tween != null:
			_bed_tween.kill()
		_bed_tween = create_tween()
		_bed_tween.set_ignore_time_scale(true)
		_bed_tween.tween_method(_set_bed_gain, _bed_gain, 0.0, BED_HANDOFF)
		_bed_tween.tween_callback((_players[BEDS[_look]] as AudioStreamPlayer).stop)
	_bed_on = false


## Plays a catalog cue on this node's own player for it (made the first time), at the catalog's level plus `db_offset`. Asked for headless
## too (sounds_asked), where nothing plays.
func _play(cue: StringName, db_offset := 0.0) -> AudioStreamPlayer:
	sounds_asked.append(cue)
	if not _visual() or not Sfx.CATALOG.has(cue):
		return null
	var p: AudioStreamPlayer = _players.get(cue)
	if p == null:
		p = AudioStreamPlayer.new()
		p.name = String(cue)
		p.bus = BED_BUS if BEDS.values().has(cue) else SOUND_BUS
		p.stream = Sfx.load_stream(cue)
		add_child(p)
		_players[cue] = p
	p.volume_db = float(Sfx.CATALOG[cue].get("db", 0.0)) + db_offset
	p.play()
	return p


func _set_bed_gain(g: float) -> void:
	_bed_gain = g
	var p: AudioStreamPlayer = _players.get(BEDS[_look])
	if p != null:
		p.volume_db = float(Sfx.CATALOG[BEDS[_look]].get("db", 0.0)) + linear_to_db(maxf(g, 0.0001))


## Fades a player out over `seconds` (real time) and stops it.
func _fade(p: AudioStreamPlayer, seconds: float) -> Tween:
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(p, "volume_db", -60.0, seconds)
	tw.tween_callback(p.stop)
	return tw


## A new transition: whatever the last one left ringing stops.
func _stop_sounds() -> void:
	for tw: Tween in [_bed_tween, _wind_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	_bed_tween = null
	_wind_tween = null
	for p: AudioStreamPlayer in _players.values():
		p.stop()
	_bed_on = false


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
