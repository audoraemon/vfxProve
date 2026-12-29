class_name TownSky
extends RefCounted
## What the sky over a DAY or NIGHT town is like for the length of a mission (docs/superpowers/specs/2026-12-30-weather.md): FAIR as it always
## was, with clouds and now and then a light rain; GREY, closed and even; STORM, dark, with gusts, hard rain and far lightning; SNOW. A look:
## no rule, no person and no power reads it. TownAir runs it.

enum { FAIR, GREY, STORM, SNOW }

const NAMES := ["fair", "grey", "storm", "snow"]
## How often a mission's sky is not a fair one (Endless Night), by the season (TownSeason): [grey, storm, snow]. It snows in winter only.
const CHANCES := [[0.14, 0.14, 0.0], [0.24, 0.22, 0.0], [0.22, 0.0, 0.40]]

static var enabled := true
static var _read := false
static var _off := false


## `--weather=off`: every sky is a fair one.
static func on() -> bool:
	if not _read:
		_read = true
		_off = "--weather=off" in OS.get_cmdline_user_args()
	return enabled and not _off


## `--weather=grey|storm|snow` among the command-line arguments, else FAIR.
static func from_args(args: PackedStringArray) -> int:
	for a in args:
		if a.begins_with("--weather="):
			return maxi(NAMES.find(a.get_slice("=", 1)), FAIR)
	return FAIR


## The sky of mission `id` on this god's night, at `hour` (TownHour): from a stream of its own, so nothing else's roll moves; the same after
## a quit and a return. A dawn has its mist and an evening its low sun, which a closed sky would take away: both stay fair.
static func roll(slot: GodSlot, id: String, hour: int, season := TownSeason.SUMMER) -> int:
	if hour != TownHour.NOON:
		return FAIR
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([slot.seed, slot.night, id, "sky"])
	var r := rng.randf()
	var odds: Array = CHANCES[season]
	if r < odds[1]:
		return STORM
	r -= odds[1]
	if r < odds[2]:
		return SNOW
	return GREY if r - odds[2] < odds[0] else FAIR
