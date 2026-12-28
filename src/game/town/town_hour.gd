class_name TownHour
extends RefCounted
## The hour of a DAY town (docs/superpowers/specs/2026-12-28-evening-and-dawn.md): NOON is the day as it was; EVENING a low golden sun with long
## blue shadows; DAWN gray, soft and misty. A look: every rule asks Town.Look, and an evening and a dawn are DAY to it. NIGHT, CURRENT and
## the pockets have no hour. One thing of a dawn is more than a look: the thick mist on two of the town's quarters (DawnMist).

enum { NOON, EVENING, DAWN }

## How often a day is an evening or a dawn (Endless Night); the rest are noons.
const EVENING_CHANCE := 0.34
const DAWN_CHANCE := 0.26

## The hour of the town being built, set by Town.build() and put back by Town.teardown(), as TownLook.active is.
static var active := NOON

static var enabled := true
static var _read := false
static var _off := false


## `--hours=off`: every day is a noon.
static func on() -> bool:
	if not _read:
		_read = true
		_off = "--hours=off" in OS.get_cmdline_user_args()
	return enabled and not _off


## The active town's hour in `look`.
static func of(look) -> int:
	return active if active != NOON and look == Town.Look.DAY and on() and TownLook.sun() else NOON


## `--hour=evening|dawn|noon` among the command-line arguments, else NOON.
static func from_args(args: PackedStringArray) -> int:
	for a in args:
		if a.begins_with("--hour="):
			match a.substr(7):
				"evening":
					return EVENING
				"dawn":
					return DAWN
	return NOON


## The hour of mission `id` on this god's night: from a stream of its own, so nothing else's roll moves; the same after a quit and a return.
static func roll(slot: GodSlot, id: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([slot.seed, slot.night, id, "hour"])
	var r := rng.randf()
	return EVENING if r < EVENING_CHANCE else DAWN if r < EVENING_CHANCE + DAWN_CHANCE else NOON


## `out` (one of TownLook's settings) as this hour changes it.
static func mend(look, what: StringName, out: Dictionary) -> Dictionary:
	var hour := of(look)
	if hour != NOON:
		out.merge((WAYS[hour] as Dictionary).get(what, {}), true)
	return out


## A colour or a number of this hour, or `noon`.
static func pick(look, what: StringName, noon: Variant) -> Variant:
	var hour := of(look)
	return noon if hour == NOON else (WAYS[hour] as Dictionary).get(what, noon)


## Which way shadows fall and how far (TownShadows): screen px per px of height.
static func sun_fall() -> Vector2:
	return pick(TownLook.active, &"fall", TownShadows.SUN)


const WAYS := {
	EVENING: {
		&"ground": Color(1.05, 0.985, 0.90), &"light": Color(1.06, 0.985, 0.90),
		&"shadow": Color(0.135, 0.125, 0.36, 0.62), &"tree_shadow": Color(0.06, 0.10, 0.20, 0.50),
		&"fall": Vector2(0.95, 0.42),
		&"grade": {"gain": Vector3(0.91, 0.84, 0.84), "warm": Vector3(1.09, 0.99, 0.90), "cool": Vector3(0.80, 0.84, 1.16), "shoulder": 0.28,
			"local_warm": Vector3(1.08, 0.99, 0.91), "local_cool": Vector3(0.86, 0.90, 1.12), "local_amt": 0.85, "contrast": 1.11, "saturation": 1.03},
		&"atmosphere": {"vignette": 0.34, "haze": 0.55, "haze_col": Vector3(0.96, 0.78, 0.58), "beam": 0.55, "beam_col": Vector3(1.0, 0.74, 0.48),
			"sun": 0.62, "sun_col": Vector3(1.0, 0.70, 0.36), "sun_radius": 0.62},
		&"sprite": {"rim_amt": 0.85, "rim_col": Vector3(1.0, 0.80, 0.46), "sun_dir": Vector3(-0.60, 0.60, 0.53),
			"sun_warm": Vector3(1.15, 1.01, 0.86), "sun_cool": Vector3(0.66, 0.74, 1.02)},
		&"mist": Color(1.0, 0.86, 0.68, 0.36), &"beams": Color(1.0, 0.78, 0.55, 0.09),
		&"bloom": {"strength": 0.36, "tint": Vector3(1.0, 0.82, 0.58)}, &"window": 1.0,
		&"lamps": 1.35, &"lamp_warm": Vector3(1.0, 0.76, 0.46), &"lamp_mix": {"light_replace": 0.75, "light_mono": 0.35, "light_floor": 0.05,
			"light_boost": 1.70, "light_knee": 0.90, "light_bend": 1.5, "light_pow": 2.0, "light_steps": 0.0}},
	DAWN: {
		&"ground": Color(0.95, 0.985, 1.01), &"light": Color(0.95, 0.985, 1.03),
		&"shadow": Color(0.16, 0.20, 0.31, 0.36), &"tree_shadow": Color(0.08, 0.16, 0.19, 0.30),
		&"grade": {"lift": Vector3(0.030, 0.034, 0.046), "gain": Vector3(0.90, 0.92, 0.94), "warm": Vector3(1.05, 1.0, 0.97),
			"cool": Vector3(0.93, 0.98, 1.07), "shoulder": 0.22, "local_amt": 0.50, "local_warm": Vector3(1.08, 0.99, 0.95), "contrast": 0.98,
			"saturation": 0.84, "calm": 0.25},
		&"atmosphere": {"vignette": 0.24, "haze": 0.80, "haze_sat": 0.55, "haze_col": Vector3(0.85, 0.86, 0.90), "haze_start": 0.5, "beam": 0.50,
			"beam_col": Vector3(1.0, 0.86, 0.76), "sun": 0.50, "sun_col": Vector3(1.0, 0.80, 0.70), "sun_radius": 0.62},
		&"sprite": {"rim_amt": 0.40, "rim_col": Vector3(1.0, 0.90, 0.84), "sun_dir": Vector3(-0.56, 0.56, 0.61),
			"sun_warm": Vector3(1.12, 1.02, 0.94), "sun_cool": Vector3(0.83, 0.91, 1.03)},
		&"mist": Color(0.90, 0.92, 0.95, 0.62), &"beams": Color(1.0, 0.90, 0.82, 0.10), &"town_mist": Color(0.90, 0.92, 0.95, 0.46),
		&"bloom": {"strength": 0.22, "tint": Vector3(1.0, 0.94, 0.92)}, &"window": 1.0, &"cloud": 0.10,
		&"lamps": 0.95, &"lamp_warm": Vector3(1.0, 0.80, 0.55), &"lamp_mix": {"light_replace": 0.65, "light_mono": 0.35, "light_floor": 0.05,
			"light_boost": 1.60, "light_knee": 0.90, "light_bend": 1.5, "light_pow": 2.2, "light_steps": 0.0}},
}
