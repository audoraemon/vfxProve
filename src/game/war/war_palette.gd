class_name WarPalette
extends RefCounted
## The War Field's side colours (Crusade War spec 10.1, CW22, CW29, CW32). Halcyon is white and gold; our host is peasant browns with a flat
## key green (#3cff3c and two darker shades) that ONE shared ShaderMaterial swaps for the god's colour, scaled by the key pixel's value.
## The material is one per run and the god colour is its one uniform, set once per battle; town Persons never get it. remap() is the
## shader's arithmetic in GDScript, the reference the tests run (a headless run has no renderer to run the shader on).

const KEY := Color("3cff3c")
## The key's window: hue within +-12 degrees of green (120) and saturation above 0.7 (first guess; the art's three shades sit at 0.82-0.9).
const KEY_HUE_DEG := 120.0
const KEY_TOLERANCE := Vector2(12.0, 0.7)
const HALCYON_GOLD := Color("e8c040")
## A god colour within this many degrees of gold (35: ruin at 29 degrees outlines too, art director's ruling), at a value this close and a saturation this high, clashes with Halcyon's (CW32).
const CLASH_DEG := 35.0
const CLASH_VALUE := 0.3
const CLASH_SAT := 0.25
const SHADER_PATH := "res://src/game/war/war_figure.gdshader"
## The colour of our side before a god is set (a neutral grey-white).
const DEFAULT_GOD := Color(0.82, 0.82, 0.82)

static var _material: ShaderMaterial
static var _god := DEFAULT_GOD


## The one shared material (made once per run, cached): every war figure's `material`.
static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load(SHADER_PATH)
		_material.set_shader_parameter("god_colour", _god)
		_material.set_shader_parameter("key_hue", KEY_HUE_DEG / 360.0)
		_material.set_shader_parameter("hue_window", KEY_TOLERANCE.x / 360.0)
		_material.set_shader_parameter("sat_min", KEY_TOLERANCE.y)
	return _material


## The god's colour, the material's one uniform (set once per battle).
static func set_god_colour(c: Color) -> void:
	_god = Color(c.r, c.g, c.b, 1.0)
	if _material != null:
		_material.set_shader_parameter("god_colour", _god)


static func god_colour() -> Color:
	return _god


## Drop the cached material and the god colour (a run's end; tests).
static func reset() -> void:
	_material = null
	_god = DEFAULT_GOD


## The colour of a side's marks: 1 ours (the god's), 2 Halcyon (gold); anything else white.
static func side_colour(side: int) -> Color:
	if side == WarSquad.SIDE_OURS:
		return _god
	if side == WarSquad.SIDE_HALCYON:
		return HALCYON_GOLD
	return Color.WHITE


## Whether `px` is a key pixel: hue within the window of green, saturated, and not transparent.
static func is_key(px: Color) -> bool:
	if px.a <= 0.0:
		return false
	var dh := absf(px.h * 360.0 - KEY_HUE_DEG)
	dh = minf(dh, 360.0 - dh)
	return dh <= KEY_TOLERANCE.x and px.s > KEY_TOLERANCE.y


## What the shader makes of one texel under `god`: a key pixel becomes the god colour scaled by its value, any other is unchanged;
## the alpha is never touched.
static func remap(px: Color, god: Color) -> Color:
	if not is_key(px):
		return px
	return Color(god.r * px.v, god.g * px.v, god.b * px.v, px.a)


## Whether a god colour clashes with Halcyon's gold (hue within CLASH_DEG of it at a similar value and a real saturation, CW32).
static func clashes(c: Color) -> bool:
	if c.s < CLASH_SAT:
		return false
	var dh := absf(c.h - HALCYON_GOLD.h) * 360.0
	dh = minf(dh, 360.0 - dh)
	return dh <= CLASH_DEG and absf(c.v - HALCYON_GOLD.v) <= CLASH_VALUE
