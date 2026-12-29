class_name CleanAir
extends RefCounted
## Air and light without the marks of how they are made (docs/superpowers/specs/2026-12-29-clean-air-and-light.md): the haze lies in long flat banks and
## has no checkered edge, a lamp post stays wood in its own light, and torches burn low at noon. `--clean-air=off` brings back what was.

## A lit lamp's own post by night: the light map warms it, so it needs no more light of its own. (GroundSkin.LAMP_WARM made the wood so bright that the night's grade took it for a flame.)
const POST := Color(1.0, 0.96, 0.88)

static var _read := false
static var _off := false


static func on() -> bool:
	if not _read:
		_read = true
		_off = "--clean-air=off" in OS.get_cmdline_user_args()
	return not _off


## Whether it is noon of a DAY town: the torches burn low.
static func noon() -> bool:
	return on() and TownLook.active == Town.Look.DAY and TownHour.of(TownLook.active) == TownHour.NOON


static func lamp_post() -> Color:
	return POST if on() else GroundSkin.LAMP_WARM


## The haze of the country at noon, thinner than it was.
const NOON_MIST := Color(0.96, 0.95, 0.90, 0.34)
## What the mist's shader takes: long banks, sixteen steps, and only the thicker of it shown.
const BANKS := {"flat_banks": 1.0, "levels": 16.0}
const NOON_FLOOR := 0.24
## The sunbeams outside the walls at noon, and their steps.
const NOON_BEAM := 0.34
const BEAM_STEPS := 28.0
## A beam comes in over this many ground units past the walls, not on a line.
const BEAM_FADE := 5.0
