class_name MissionCardArt
extends RefCounted
## The picture on a mission card (Mission Cards §7). A painting at `assets/cards/<id>.webp` wins when there is one; until then the
## descend backdrop (sky and far skyline, night or day) is cropped to the card's shape and tinted by the mission's type. Cached.

const DIR := "res://assets/cards/%s.webp"
const SKY := "res://assets/descend/%s_sky.png"
const FAR := "res://assets/descend/%s_far.png"
## The art's shape (the card's picture strip), in pixels of the source crop.
const SIZE := Vector2i(448, 184)
## A tint per mission type (`TierBook.TYPES`); a mission of no type (a Hunt) takes the Lantern's ember.
const TINTS := {
	"Intercept": Color("8fb4e8"), "Cult": Color("c8a0f0"), "Anchors": Color("7fd8d0"), "Break": Color("f0b070"),
	"Kill": Color("f08070"), "Destroy": Color("f0a050"), "Protect": Color("90e0a0"), "Three acts": Color("e0c860"),
	"Omens": Color("a8c0f8"), "Feud": Color("f09090"), "Mask": Color("d8a8d8"), "Usurper": Color("e8d070"), "Trial": Color("c0c0d0"),
}
const EMBER := Color("e0a030")
## Missions drawn by day (the rest are night's work): the Tier 2 five are crowds at dawn.
const DAY := ["three_omens", "feud", "mask", "usurper", "trial", "festival", "market_panic"]

## The eighteen painted missions (Tarot Mission Cards); any other id wears the unknown card.
const PAINTED := ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers", "three_omens", "feud", "mask", "usurper",
	"trial", "hide_faithful", "silence_witness", "crusade", "miras_house", "broken_lanterns", "bell_ringers", "market_panic", "informer"]
const UNKNOWN := "unknown"
## The missions painted twice, and the light of the second painting. The Three Omens, the Feud and the Mask always play by day: they need no twin.
const TWINS := {"warning": "day", "tax_collector": "day", "spoiled_harvest": "day", "lost_lamb": "day", "first_prayers": "day", "hide_faithful": "day",
	"silence_witness": "day", "crusade": "day", "miras_house": "day", "broken_lanterns": "day", "bell_ringers": "day", "market_panic": "day",
	"informer": "day", "usurper": "night", "trial": "night"}
## The frame metal per tier (I..V), and the dark one for a Hunt or a Crusade.
const METALS := ["bronze", "silver", "gold", "gilded", "radiant"]
const DARK := "dark"
const KIT := "res://assets/cards/kit/%s.png"
const EMBLEM := "res://assets/pixellab/god_select/emblem_%s_1.png"
## The nine-slice corner in frame texture pixels; Task 9 sets the real value from the fit script.
const FRAME_SLICE_PX := 136

## The share of a banner's / plate's drawn width, per side, taken by its painted end ornament; text keeps to the flat between them.
## Both measured on the painted pieces by the art track (my own read of banner_silver.png's alpha: the curls end at 15.7% / 15.3%).
const BANNER_FLAT := 0.13
const PLATE_FLAT := 0.055
## Width divided by height of the banner and plate pieces (test_tarot_card checks them against the files).
const BANNER_ASPECT := 482.0 / 73.0
const PLATE_ASPECT := 468.0 / 77.0
## The plate's text band, as fractions of its height.
const PLATE_BAND := Vector2(0.15, 0.86)

static var _cache := {}
static var _pieces := {}
static var _MISS := RefCounted.new()  # a kit piece known to be missing


## The card's picture by tonight's `look` ("day", "night", "" when unknown): the scene painted by that light (`<id>_day.webp`, `<id>_night.webp`) when
## there is one, else the mission's one painting, else the unknown card's, else the tinted crop. Never null.
static func texture(id: String, look := "") -> Texture2D:
	if TutorialNight.is_id(id):
		id = MissionBook.WARNING  # the guided night wears The Warning's picture (F26)
	var key := "%s_%s" % [id, look] if has_twin(id, look) else id
	if _cache.has(key):
		return _cache[key]
	var tex: Texture2D = null
	var path := DIR % key
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null and ResourceLoader.exists(DIR % UNKNOWN):
		tex = load(DIR % UNKNOWN) as Texture2D
	if tex == null:
		tex = _placeholder(id)
	_cache[key] = tex
	return tex


## Whether mission `id` has a painting of its own for `look` beside its first one.
static func has_twin(id: String, look: String) -> bool:
	return look != "" and TWINS.get(id, "") == look and ResourceLoader.exists(DIR % ("%s_%s" % [id, look]))


## Forgets the cache (a test, or paintings dropped in while the game runs).
static func clear() -> void:
	_cache.clear()
	_pieces.clear()


## The frame metal for a tier (1..5, clamped); dark for a Hunt or a Crusade.
static func metal(tier: int, dark: bool) -> String:
	return DARK if dark else METALS[clampi(tier, 1, 5) - 1]


## A kit piece (frame, back, seal, ...) or null when the file is missing; a miss is remembered too.
static func piece(name: String) -> Texture2D:
	if _pieces.has(name):
		var hit: Variant = _pieces[name]
		return null if hit == _MISS else hit as Texture2D
	var path := KIT % name
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_pieces[name] = tex if tex != null else _MISS
	return tex


## True when the painted kit is installed (the text rooms follow the pieces' flats; without it, a plain 6 u padding).
static func kit_ready() -> bool:
	return piece("banner_silver") != null


## The symbol file name for a card type ("Three acts" -> "three_acts"; a Hunt has no type).
static func symbol_slug(card_type: String) -> String:
	match card_type:
		"", "Lantern Hunt":
			return "hunt"
		"Guided night":
			return "intercept"
	return card_type.to_lower().replace(" ", "_")


## A god's emblem, or null.
static func emblem(god_type: String) -> Texture2D:
	var path := EMBLEM % god_type
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func is_day(id: String) -> bool:
	return DAY.has(id)


static func _placeholder(id: String) -> Texture2D:
	var phase := "day" if DAY.has(id) else "night"
	var tint: Color = TINTS.get(TierBook.type_of(id), EMBER)
	var img := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.10, 0.08, 0.12) if phase == "night" else Color(0.50, 0.42, 0.36))
	var at := Vector2i(int(hash(id) % 5) * 120, 185)  # each mission looks at its own stretch of the skyline
	for layer in [SKY, FAR]:
		var src := _source(layer % phase)
		if src == null:
			continue
		var from := Rect2i(Vector2i(mini(at.x, src.get_width() - SIZE.x), mini(at.y if layer == FAR else 60, src.get_height() - SIZE.y)), SIZE)
		img.blend_rect(src, from, Vector2i.ZERO)
	var wash := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)  # the type's colour laid over the picture
	wash.fill(Color(tint.r, tint.g, tint.b, 0.38))
	img.blend_rect(wash, Rect2i(Vector2i.ZERO, SIZE), Vector2i.ZERO)
	return ImageTexture.create_from_image(img)


static func _source(path: String) -> Image:
	var t := load(path) as Texture2D
	if t == null:
		return null
	var img := t.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img
