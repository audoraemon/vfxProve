class_name CivTrait
extends RefCounted
## One Civilization Trait at work on a night (spec §5-§6): the base every trait extends. Every hook is a no-op that changes
## nothing, so a trait overrides only what it touches.

## The most believers a night's trait gain may add.
const BONUS_CAP := 5

var def: TraitDef
## What the night's gain earned, and what its cost tallied (each trait counts what its own text promises).
var gain := 0
var cost := 0


## Adjust the night's ResponseProfile before the crowd is built.
func apply_profile(_profile: ResponseProfile) -> void:
	pass


## The night's world is built: the trait gets what it needs and its own RNG.
func setup(_crowd: Crowd, _town: Town, _director: MissionDirector, _rng: RandomNumberGenerator) -> void:
	pass


## The town is set for the night (Mission.start(), once every director has appointed its people and NightRules has kept its share
## indoors): `reserved` holds the directors' and the wishes' people. A trait that moves people indoors takes them from those left now.
func settle(_reserved: Array, _director: MissionDirector) -> void:
	pass


## One frame of the night, from Rules.advance().
func step(_rules: Rules, _delta: float) -> void:
	pass


## A power was cast at `at`.
func on_cast(_key: String, _at: Vector2) -> void:
	pass


## An enemy died: `kind` is how.
func on_killed(_e: DummyEnemy, _kind: StringName) -> void:
	pass


## A fire event: &"spread", &"doused" or &"died_alone".
func on_fire(_event: StringName, _s: Structure) -> void:
	pass


## The factor a witness's sign rise is multiplied by, after Suspicion's size clamp (1.0 changes nothing, 0 adds nothing). Only asked:
## it counts nothing (ruling R18), because the product and Suspicion's own rules are not known yet. A trait counts in on_sign().
func sign_scale(_witness: Person, _points: Array[Vector2], _look: StringName, _heard: bool) -> float:
	return 1.0


## A sign took effect (Crowd._sign(), after every trait's sign_scale() and Suspicion's own rules): `added` is the suspicion it really
## added, above 0; `look` and `heard` are as sign_scale() saw them. A sign that added nothing counts for no trait's gain or cost
## (Civilization Traits §6.3: a gain event is a discrete act; ruling R18), with one exception: a trait whose own sign_scale() of 0
## silenced a sign the town would have counted is told alone, with `added` 0, because that silence is its own act (ruling R18a,
## Thunderstorm). A sign another trait silenced, or one the town already knows of, reaches nobody. Every trait counts what its signs
## did here, never in sign_scale().
func on_sign(_witness: Person, _points: Array[Vector2], _look: StringName, _heard: bool, _added: float) -> void:
	pass


## The factors a fire's spreading, growth, reach and patching are scaled by.
func fire_scale() -> Dictionary:
	return {"spread": 1.0, "grow": 1.0, "reach": 1.0, "patch": 1.0}


## The mood the night's music takes from this trait, &"" for none.
func music_mood() -> StringName:
	return &""


## What the HUD points out on the map for this trait (a worker, a scaffold); none by default. Only reads.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	return out


## The people this trait set apart (a worker, a preacher): every act's director reserves them, so none gathers or appoints them.
func people() -> Array[Person]:
	var out: Array[Person] = []
	return out


## Everyone no other wish may reach (Trait Wishes): by default the trait's own people. A trait whose people are not reserved (the
## festival's goers) says who they are.
func claimed() -> Array:
	var out: Array = []
	out.append_array(people())
	return out


## The trait is in the night's town (Trait Wishes, ruling R11): false when it could not set itself up (a Religious Night with no
## cleric free), and the night hears no wish of it.
func heard() -> bool:
	return true


## Whether `p`, one of this trait's people on its duty, answers the Banishing Rite's call as a calm cleric would (Civilization Traits
## §5.3: a preacher; the rite is never weakened by a trait). None by default.
func answers_rite(_p: Person) -> bool:
	return false


## What the night plate and the TAB list say after the trait's name in place of its gain and cost, "" for those (Civilization Traits
## §5.3: a Religious Night with no preacher found is not heard, and the plate says so).
func plate_note() -> String:
	return ""


## The night is over or restarted: the trait lets go of what it added to the world (a sound, a particle node).
func release() -> void:
	pass


## The results' lines for the gain and the cost.
func gain_text() -> String:
	return ""


func cost_text() -> String:
	return ""


## The believers the gain adds, capped.
func bonus() -> int:
	return mini(gain, BONUS_CAP)
