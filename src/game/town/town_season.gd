class_name TownSeason
extends RefCounted
## The time of the year a DAY or NIGHT town stands in (docs/superpowers/specs/2026-12-30-seasons.md): SUMMER as it always was; AUTUMN, its leaves
## turned and falling, the grass faded; WINTER, bare branches and snow that stays. A look: no rule, no person and no power reads it. The year turns
## with a god's nights. Town.build() sets it before anything is drawn, and puts SUMMER back when the town goes.

enum { SUMMER, AUTUMN, WINTER }

const NAMES := ["summer", "autumn", "winter"]
## So many of a god's nights to a season.
const NIGHTS := 4
const ART := "res://assets/pixellab/seasons/"
const DIRS := [["", ""], ["autumn_a", "autumn_b"], ["winter", "winter"]]
## Ends the name of a set in its second autumn colour.
const SECOND := "@b"
## The sprite families that have pictures of their own for a season (tools/dev/make_season_trees.py).
const FAMILIES: Array[String] = ["tree_", "oak_", "forest_oak_", "town_oak_", "bush_", "rock_", "logs_", "shrub_", "flowerbed_", "flowers_", "reeds_",
	"field_", "garden_", "gpt_vineyard", "gpt_orchard"]
## The ground's colours (GroundSkin). What grew as flowers are fallen leaves in autumn, and nothing in winter.
const GROUND := {
	AUTUMN: {
		"grass_pal": [Color("a39c52"), Color("938f49"), Color("858341"), Color("75753a"), Color("646833")],
		"woods_pal": [Color("8a7038"), Color("78602f"), Color("665128"), Color("544322")],
		"block_pal": [Color("b99d62"), Color("a99355"), Color("9d8c4b"), Color("8f8142"), Color("80753b")],
		"flower_pal": [Color("d8a03c"), Color("c9762e"), Color("a8452c"), Color("e0b95a"), Color("8f5a2a")],
	},
	WINTER: {
		"grass_pal": [Color("a59f84"), Color("959078"), Color("86826c"), Color("767360"), Color("666454")],
		"woods_pal": [Color("7d745e"), Color("6d6552"), Color("5d5747"), Color("4d483b")],
		"block_pal": [Color("aa9d80"), Color("9d9175"), Color("908569"), Color("82785f"), Color("746b55")],
		"flower_pal": [Color("959078"), Color("86826c"), Color("86826c"), Color("767360"), Color("767360")],
	},
}

static var now := SUMMER
static var enabled := true
static var _read := false
static var _off := false


## `--season=off`: it is always summer.
static func on() -> bool:
	if not _read:
		_read = true
		_off = "--season=off" in OS.get_cmdline_user_args()
	return enabled and not _off


## `--season=autumn|winter` among the command-line arguments, else SUMMER.
static func from_args(args: PackedStringArray) -> int:
	for a in args:
		if a.begins_with("--season="):
			return maxi(NAMES.find(a.get_slice("=", 1)), SUMMER)
	return SUMMER


## The season of a god's night (GodSlot.night, the first is 0): NIGHTS of each in turn, a summer first.
static func of_night(night: int) -> int:
	return (maxi(night, 0) / NIGHTS) % NAMES.size()


## The town now stands in `season`: every set with a picture for it is read anew.
static func turn(season: int) -> void:
	var to := season if on() else SUMMER
	if to == now:
		return
	now = to
	DecorSprites.turn()
	SpriteArt.turn()


static func has_family(set_name: String) -> bool:
	for f in FAMILIES:
		if set_name.begins_with(f):
			return true
	return false


## The picture `file` of set `set_name` (its name may end in SECOND) for the season, or null: the set's own.
static func picture(set_name: String, file: String) -> Texture2D:
	if now == SUMMER or not has_family(set_name):
		return null
	var plain := set_name.trim_suffix(SECOND)
	var path := "%s%s/%s/%s" % [ART, DIRS[now][int(set_name.ends_with(SECOND))], plain, file]
	if not ResourceLoader.exists(path) and now == AUTUMN:  # it has one colour only
		path = "%s%s/%s/%s" % [ART, DIRS[now][0], plain, file]
	return load(path) if ResourceLoader.exists(path) else null


## `set_name`, or the name of its second colour: every other tree of a kind, by a number of its own.
static func dyed(set_name: String, number: int) -> String:
	if now != AUTUMN or ArtKit.hash01(number, 811) < 0.5 or not ResourceLoader.exists("%s%s/%s/intact.png" % [ART, DIRS[AUTUMN][1], set_name]):
		return set_name
	return set_name + SECOND


## Whether set `set_name` has only its branches now.
static func bare(set_name: String) -> bool:
	return now == WINTER and ResourceLoader.exists("%s%s/%s/intact.png" % [ART, DIRS[WINTER][0], set_name]) and ("oak_" in set_name or set_name.begins_with("tree_") or set_name == "gpt_orchard")


## What the woods and farms past the map's edge fade to: green, or the grey of a snowy distance.
static func fade() -> Color:
	return Color(0.80, 0.82, 0.86) if now == WINTER else TownDecor.BORDER_FADE


## The ground's colours `cols` of the palette `key`, or the season's.
static func ground(key: String, cols: Array) -> Array:
	return (GROUND.get(now, {}) as Dictionary).get(key, cols)
