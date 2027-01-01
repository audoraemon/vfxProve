class_name Moonlit
extends RefCounted
## People and animals stand out from the dark streets of the NIGHT look (docs/superpowers/specs/2026-12-28-sun-and-shade.md): they are lifted
## out of the dark (moonlit.gdshader), and the lamplight leaves them their dark outline and the colour of their clothes (LAMPS, over
## TownLook.light_mix()). Drawing only. `--moonlit=off` is the night as it was; the other looks and the pockets (the Cube, the
## battlefield, whose figures wear WarPalette) never have it.

const LIFT := 4.5
const MOST := 1.0
const MOST_WARM := 0.8
## The small animals (Critters): their outlines are brown, not black, and would be lifted with the rest.
const BEASTS := {"lift": 1.9, "most": 0.62, "most_warm": 0.5}
const LAMPS := {"light_floor": 0.05, "light_mono": 0.25, "light_replace": 0.84}

static var enabled := true
static var _read := false
static var _off := false
static var _mat: ShaderMaterial
static var _beasts: ShaderMaterial


static func on(look = TownLook.active) -> bool:
	if not _read:
		_read = true
		_off = "--moonlit=off" in OS.get_cmdline_user_args()
	return enabled and not _off and look == Town.Look.NIGHT and not City.current().pocket()


## Everybody's one material.
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://src/game/crowd/moonlit.gdshader")
		_mat.set_shader_parameter("lift", LIFT)
		_mat.set_shader_parameter("most", MOST)
		_mat.set_shader_parameter("most_warm", MOST_WARM)
	return _mat


static func beasts() -> ShaderMaterial:
	if _beasts == null:
		_beasts = ShaderMaterial.new()
		_beasts.shader = preload("res://src/game/crowd/moonlit.gdshader")
		for key: String in BEASTS:
			_beasts.set_shader_parameter(key, BEASTS[key])
	return _beasts


## `n`, just come into the town, is drawn so if this is a NIGHT town and it wears no material of its own.
static func wear(n: CanvasItem) -> void:
	if n.material == null and on():
		n.material = material()
