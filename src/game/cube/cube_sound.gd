class_name CubeSound
extends Node
const BPX113 := preload("res://src/core/bench_prof.gd")
## The Cube's sound (art round F; look and listen only, the rite never reads it): a low hum at the tree that fills out with every
## kneeling believer while it grows, a chanted phrase now and then, a cold wind under the fog that follows the camera with gusts, the
## Lantern stone's flare and its fire while it burns, gate stones grinding up out of the floor or sinking into it, a chime when the tree
## takes its next form, and the dawn's swell or the withering's toll at the end. Existing catalog cues only (Sfx.CATALOG).
## Its own random numbers, so the rite's are never touched.

## The hum at the tree: quiet with one voice, full with HUM_FULL (dB over the cue's own level, from HUM_LOW up to HUM_HIGH); silent
## (HUM_OFF) when the tree does not grow. It eases there at HUM_EASE dB a second.
const HUM := &"wisp_hum"
const HUM_FULL := 8
const HUM_LOW := -10.0
const HUM_HIGH := 2.0
const HUM_OFF := -40.0
const HUM_EASE := 12.0
## A chanted phrase every CHANT_GAP seconds while two or more chant.
const CHANT := &"msn_chant"
const CHANT_GAP := Vector2(9.0, 16.0)
const CHANT_DB := -6.0
## The wind under the fog (a loop at the camera) and its gusts every GUST_GAP seconds.
const WIND := &"glac_wind"
const WIND_DB := -2.0
const GUST := &"chamber_wind"
const GUST_GAP := Vector2(8.0, 18.0)
const GUST_DB := 2.0
## The stone: its flare when lit, its fire while it burns.
const FLARE := [&"lantern_flare", &"fire_catch"]
const BURN := &"fire_burn"
const BURN_DB := -8.0
## The gate stones: grinding up, sinking down.
const RISE := &"cg_rise"
const SINK := &"hg_sink"
const GATE_DB := -4.0
## The tree's next form, and a quarter of its growth passed.
const FORM := &"msn_relight"
const QUARTER := [&"chamber_chime", &"chamber_swell"]
const QUARTER_DB := 9.0
## The end: dawn with the tree ripe, or dawn with it unripe.
const WON := [&"hd_swell", &"sky_clear"]
const LOST := [&"msn_light_out", &"msn_doom"]

var _dref: WeakRef
var _ctx: FxContext
var _rng := RandomNumberGenerator.new()
var _hum: AudioStreamPlayer2D
var _hum_db := HUM_OFF
var _hum_base := 0.0
var _wind: AudioStreamPlayer2D
var _burn: AudioStreamPlayer2D
var _chant_in := 0.0
var _gust_in := 0.0
var _lit := false
var _ended := false
var _form := ""
var _quarter := 0


func setup(d: CubeDirector, ctx: FxContext) -> CubeSound:
	name = "CubeSound"
	_dref = weakref(d)
	_ctx = ctx
	_rng.seed = 0x5C0BE
	_chant_in = _rng.randf_range(3.0, 6.0)
	_gust_in = _rng.randf_range(GUST_GAP.x, GUST_GAP.y)
	return self


func _director() -> CubeDirector:
	return _dref.get_ref() as CubeDirector if _dref != null else null


## A gate stone grinding up out of the floor or sinking into it (CubeDirector._after_gate()).
func gate(at: Vector2, raised: bool) -> void:
	_play(RISE if raised else SINK, at, GATE_DB)


## One cue at `at` (the awakening's).
func cue(name_: StringName, at: Vector2, db: float) -> void:
	_play(name_, at, db)


func _process(delta: float) -> void:
	var t__ := BPX113.begin()
	_process__raw(delta)
	BPX113.add(&"p:cube_sound", t__)


func _process__raw(delta: float) -> void:
	var d := _director()
	if d == null or _ctx == null or _ctx.sfx == null or d.maze == null:
		return
	var tree := d.maze.tree_at()
	var growing := d.phase == CubeDirector.Phase.FIGHT and not d.lit()
	var n := d.believers.chanting() if d.believers != null else 0
	# The hum: started once, held, its level eased toward how many chant.
	var want := HUM_OFF if not growing or n == 0 else lerpf(HUM_LOW, HUM_HIGH, clampf(float(n - 1) / float(HUM_FULL - 1), 0.0, 1.0))
	_hum_db = move_toward(_hum_db, want, HUM_EASE * delta)
	if _hum_db > HUM_OFF + 1.0:
		if not _held(_hum, HUM):
			_hum = _play(HUM, tree, 0.0)
			if _hum != null:
				_hum_base = _hum.volume_db
		if _hum != null:
			_hum.volume_db = _hum_base + _hum_db
	elif _held(_hum, HUM):
		_hum.stop()
	if growing and n >= 2:
		_chant_in -= delta
		if _chant_in <= 0.0:
			_chant_in = _rng.randf_range(CHANT_GAP.x, CHANT_GAP.y)
			_play(CHANT, tree, CHANT_DB)
	# The wind follows the camera, so it is heard wherever the eye is.
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	var eye := Iso.screen_to_ground(cam.get_screen_center_position()) if cam != null else tree
	if not _held(_wind, WIND):
		_wind = _play(WIND, eye, WIND_DB)
	if _wind != null:
		_wind.position = Iso.ground_to_screen(eye)
	_gust_in -= delta
	if _gust_in <= 0.0:
		_gust_in = _rng.randf_range(GUST_GAP.x, GUST_GAP.y)
		_play(GUST, eye + Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-6.0, 6.0)), GUST_DB)
	# The stone.
	var lit := d.lit()
	if lit != _lit:
		_lit = lit
		if lit:
			for cue: StringName in FLARE:
				_play(cue, d.maze.stone_at(), 0.0)
			_burn = _play(BURN, d.maze.stone_at(), BURN_DB)
		elif _held(_burn, BURN):
			_ctx.sfx.fade_out(_burn, 0.8)
	# The tree's next form.
	var stage := clampi(CubeChamber.STAGES.find(d.maze.chamber.stage), 0, CubeChamber.STAGES.size() - 1)
	var form := CubeArt.tree_piece(stage, d.growth.value if d.growth != null else 0.0)
	if form != _form:
		if _form != "":
			_play(FORM, tree, 0.0)
		_form = form
	if d.quarter > _quarter:
		_quarter = d.quarter
		if d.phase == CubeDirector.Phase.FIGHT:
			for cue_: StringName in QUARTER:
				_play(cue_, tree, QUARTER_DB)
	# The end.
	if not _ended and (d.phase == CubeDirector.Phase.WON or d.phase == CubeDirector.Phase.LOST):
		_ended = true
		for cue: StringName in (WON if d.phase == CubeDirector.Phase.WON else LOST):
			_play(cue, tree, 0.0)
		if _held(_hum, HUM):
			_ctx.sfx.fade_out(_hum, 1.5)
		if _held(_burn, BURN):
			_ctx.sfx.fade_out(_burn, 1.5)


func _exit_tree() -> void:
	for p: AudioStreamPlayer2D in [_hum, _wind, _burn]:
		if p != null and is_instance_valid(p) and p.playing:
			p.stop()


func _play(cue: StringName, at: Vector2, db: float) -> AudioStreamPlayer2D:
	if _ctx == null or _ctx.sfx == null or not Sfx.CATALOG.has(cue):
		return null
	return _ctx.play(cue, at, db) as AudioStreamPlayer2D


## Whether `p` still plays `cue` (the pool may have handed it to another sound).
static func _held(p: AudioStreamPlayer2D, cue: StringName) -> bool:
	return p != null and is_instance_valid(p) and p.playing and p.get_meta(&"cue", &"") == cue
