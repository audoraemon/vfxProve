class_name VeilHush
extends RefCounted
## The dark eats sound (docs/superpowers/specs/2027-01-02-veil-power-sounds.md): as much of the ground in sight as lies under one of Veil's shadows, so much
## of the town's own sound sinks and goes dull: its beds (Ambience, on the TownBed bus) and its placed sounds (TownSounds). It comes back when the shadow goes.
## Voices, alarms, blows, the powers and the music are not touched: the player needs them.
##
## It only reads: where the camera looks, the veils (Crowd.is_veiled()), the dusk a cast left (Dusk.passing()) and the Swallowing Dark's circles (MAW). A
## NIGHT mission's own dark is no shadow of Veil's, and neither are Blight's footholds, which stay all night: the town is heard there as ever.

const BUS := &"TownBed"
## The group of the Swallowing Dark's circles that stand now.
const MAW := &"veil_maw"
## Seconds between two looks; how fast the hush comes and goes, a second.
const EVERY := 0.1
const COMES := 1.1
const GOES := 0.55
## Where it looks, as shares of half the screen from its middle.
const LOOKS: Array[Vector2] = [Vector2.ZERO, Vector2(-0.5, -0.35), Vector2(0.5, -0.35), Vector2(-0.5, 0.35), Vector2(0.5, 0.35)]
## What dusk that a cast left counts, where a veil counts 1.
const DUSK := 0.45
## At its deepest: the beds and the placed sounds this much lower (dB), the beds' edge gone over this many Hz, the placed sounds as if this much further off.
const BED_DB := -12.0
const TOWN_DB := -9.0
const OPEN_HZ := 18000.0
const DULL_HZ := 650.0
const FURTHER := 0.9
## From here on no bird, animal or child at rest is heard.
const STILL := 0.5

## How deep the hush is now, 0 (none) to 1.
static var now := 0.0

var _want := 0.0
var _wait := 0.0


## Looks at the ground round `centre` (the middle of the screen; `half` its half size, both in px) and eases towards what it finds.
func step(delta: float, crowd: Crowd, centre: Vector2, half: Vector2) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		_want = found(crowd, centre, half)
	if now == _want:
		return
	now = move_toward(now, _want, (COMES if _want > now else GOES) * delta)
	_dull()


## Nothing is hushed any more (the mission is over).
func stop() -> void:
	now = 0.0
	_want = 0.0
	_dull()


## The share of the looks that fall on shadow.
static func found(crowd: Crowd, centre: Vector2, half: Vector2) -> float:
	var maws: Array = crowd.get_tree().get_nodes_in_group(MAW) if crowd.is_inside_tree() else []
	var sum := 0.0
	for look in LOOKS:
		sum += shade(crowd, Iso.screen_to_ground(centre + look * half), maws)
	return sum / float(LOOKS.size())


## How much of the town's sound the ground at `at` eats.
static func shade(crowd: Crowd, at: Vector2, maws: Array = []) -> float:
	if crowd.is_veiled(at):
		return 1.0
	for m: Variant in maws:
		if is_instance_valid(m) and (m.origin as Vector2).distance_to(at) <= float(m.radius()):
			return 1.0
	return DUSK if crowd.dusk != null and crowd.dusk.passing(at) else 0.0


static func bed_db() -> float:
	return BED_DB * now


static func town_db() -> float:
	return TOWN_DB * now


## What a placed sound's distance is multiplied by, for the bus it plays through.
static func further() -> float:
	return 1.0 + FURTHER * now


## The beds' low-pass: off while nothing is hushed.
static func _dull() -> void:
	var i := AudioServer.get_bus_index(BUS)
	if i < 0:
		return
	for k in AudioServer.get_bus_effect_count(i):
		var fx := AudioServer.get_bus_effect(i, k) as AudioEffectLowPassFilter
		if fx != null:
			fx.cutoff_hz = OPEN_HZ * pow(DULL_HZ / OPEN_HZ, now)
			AudioServer.set_bus_effect_enabled(i, k, now > 0.01)
