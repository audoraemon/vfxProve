class_name WarFight
extends RefCounted
## How the Crusade's fight is shown (docs/superpowers/specs/2027-01-01-kak-war-fight-look-design.md): what the blow was struck with, what it lands on, when the blade is down. For the eye alone: a blow
## falls, a man dies and an arrow strikes when they always did, and nothing here is read by a rule.

## `-- --fight=old` shows the fight as it was: flat white men, arrows as lines.
static var on := not "--fight=old" in OS.get_cmdline_user_args()

## The swing's clip runs 0.35 s from the blow (Person.SWING_SHOW), and its sixth picture of eight has the blade down: then the sparks fly and the struck man gives way.
const BLADE_DOWN := 0.22
## So long he gives way, and this far at the most (world pixels).
const REEL := 0.28
const BACK_PX := 3.0
const BACK_RIDDEN_PX := 6.0
const OUT := 0.06

## A shooter begins to draw this long before he looses, and shows it this long in all.
const DRAW := 0.55
const SHOT_SHOW := 0.75
## His blow may come this much sooner or later than his arrow and is still that arrow's.
const SAME_SHOT := 0.12
## And that arrow's man is no farther than this from where it was sent (he may have walked on; another man he turns to since gets his own).
const SAME_MAN := 1.5

enum Arm { NONE, BLADE, POINT, HEAVY }
enum Hit { CLOTH, STEEL, WOOD }

## What each kind strikes with, and what a blow on it meets first.
const ARMS := {
	"crusader_footman": Arm.BLADE, "pikeman": Arm.POINT, "flagellant": Arm.BLADE, "holy_knight": Arm.HEAVY, "halcyon_rider": Arm.POINT, "halcyon_rider_captain": Arm.POINT,
	"champion": Arm.HEAVY, "militia_spear": Arm.POINT, "zealot_brawler": Arm.BLADE, "shield_veteran": Arm.BLADE,
}
const MEETS := {
	"crusader_footman": Hit.STEEL, "shield_veteran": Hit.STEEL, "holy_knight": Hit.STEEL, "champion": Hit.STEEL, "halcyon_rider": Hit.STEEL, "halcyon_rider_captain": Hit.STEEL,
	"pikeman": Hit.WOOD, "militia_spear": Hit.WOOD,
}
## The picture of each kind's own swing in which he has his shield or his shaft before him. Who is not here only gives way.
const GUARD := {"crusader_footman": 1, "shield_veteran": 1, "pikeman": 0, "militia_spear": 0}
## Whose dead lie where (the helpers fetch their own).
const OURS := ["militia_spear", "militia_archer", "zealot_brawler", "shield_veteran"]
const THEIRS := ["crusader_footman", "pikeman", "crossbowman", "flagellant"]
const RIDERS := ["holy_knight", "halcyon_rider", "halcyon_rider_captain"]


static func arm_of(design: String) -> Arm:
	return ARMS.get(PeopleArt.plain(design), Arm.NONE)


static func meets(design: String) -> Hit:
	return MEETS.get(PeopleArt.plain(design), Hit.CLOTH)


static func guard_of(design: String) -> int:
	return GUARD.get(PeopleArt.plain(design), -1)


static func rides(design: String) -> bool:
	return RIDERS.has(PeopleArt.plain(design))


## How far a struck man is drawn from his place `age` seconds after the blade came down, as a share of the whole: back at once, and slowly forward again.
static func given(age: float) -> float:
	if age < 0.0 or age >= REEL:
		return 0.0
	return age / OUT if age < OUT else 1.0 - smoothstep(OUT, REEL, age)
