class_name WarNight
extends RefCounted
## The Crusade's battle by night (docs/superpowers/specs/2027-01-02-kak-war-night-look-design.md): who carries a torch, in which hand, and which arrows burn. For the eye alone: nothing here is read by a
## rule, and no light of it is a light of the battle's (LightField).

## `-- --night=old` shows the night as it was: nobody carries a light.
static var on := not "--night=old" in OS.get_cmdline_user_args()

## Everybody in the war has a number below this (WarRanks.look_for). BEARERS of them carry a torch: one man in ten.
const NUMBERS := 240
const BEARERS := 24
## The most red that gold and yellow keep, before the colour grade (war_cloth_night.gdshader).
const DULL := 0.7
## How bright the lightest thing in a fire's light may be on the War Field (town_grade.gdshader, light_knee; the towns have 0.6): white tabards shine in it, so the two armies are told apart.
const KNEE := 0.75
## One arrow in so many burns, by night.
const BURNS := 3

## The hand that is free, by the way a man faces (PeopleArt.Facing: SE, SW, NE, NW): 1 to the right of him on the screen. Whoever is not named has his weapon or his shield where a footman has them.
const FREE := [-1.0, 1.0, -1.0, 1.0]
const FREE_OF := {
	"pikeman": [-1.0, 1.0, 1.0, -1.0], "holy_knight": [-1.0, 1.0, 1.0, -1.0],
	"militia_spear": [1.0, -1.0, -1.0, 1.0], "halcyon_rider": [1.0, -1.0, -1.0, 1.0],
}
## Where that hand is, in world pixels off his feet: how far to the side when he shows his face and when he shows his back (measured on his pictures, standing and walking), and how high.
const REACH := {
	"crusader_footman": [4.8, 5.5], "pikeman": [3.5, 4.8], "crossbowman": [4.8, 4.2], "flagellant": [3.5, 4.2], "holy_knight": [5.0, 5.0], "halcyon_rider": [5.0, 5.0],
	"militia_spear": [3.5, 3.5], "militia_archer": [3.5, 2.4], "zealot_brawler": [4.2, 5.5], "shield_veteran": [4.8, 6.0],
}
const HIGH := 6.5
const HIGH_RIDING := 21.0
## The kinds that carry one: no captain, priest or bearer of the colours, who have their hands full or are marked already.
const CARRY := ["crusader_footman", "pikeman", "crossbowman", "flagellant", "holy_knight", "halcyon_rider", "militia_spear", "militia_archer", "zealot_brawler", "shield_veteran"]

static var _bears := PackedByteArray()
static var _cloth: ShaderMaterial


## Whether the man of that number (WarRanks.look, Person.war_look; -1: he has none) carries a torch. The numbers are spread over every headgear.
static func bears(look: int) -> bool:
	if _bears.is_empty():
		_bears.resize(256)
		for r in BEARERS:
			_bears[posmod(13 * (r - 11), NUMBERS)] = 1
	return look >= 0 and look < 256 and _bears[look] == 1


static func carries(design: String) -> bool:
	return CARRY.has(PeopleArt.plain(design))


## Where the free hand of one who faces `facing` is, off his feet (world px, y up the screen).
static func hand(design: String, facing: int) -> Vector2:
	var kind := PeopleArt.plain(design)
	var reach: Array = REACH.get(kind, [4.5, 4.5])
	return Vector2(float(reach[int((facing & 3) >= 2)]) * float((FREE_OF.get(kind, FREE) as Array)[facing & 3]), -(HIGH_RIDING if WarFight.rides(kind) else HIGH))


## For what has the colour of fire and is none (war_cloth_night.gdshader): null by day, and with --night=old.
static func cloth() -> ShaderMaterial:
	if not on or TownLook.active != Town.Look.NIGHT or DisplayServer.get_name() == "headless":
		return null
	if _cloth == null:
		_cloth = ShaderMaterial.new()
		_cloth.shader = preload("res://src/game/war/war_cloth_night.gdshader")
	return _cloth


## The same for one colour that is painted once, a wild flower's: as it is by day.
static func unlit(c: Color) -> Color:
	if not on or TownLook.active != Town.Look.NIGHT:
		return c
	var k := lerpf(1.0, minf(DULL / maxf(c.r, 0.01), 1.0), smoothstep(0.16, 0.24, c.r - c.b))
	return Color(c.r * k, c.g * k, c.b * k, c.a)


## Whether the arrow of that number burns.
static func arrow_burns(serial: int) -> bool:
	return serial % BURNS == 0
