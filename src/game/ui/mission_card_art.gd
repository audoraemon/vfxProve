class_name MissionCardArt
extends RefCounted
## The picture on a mission card (Mission Cards §7). A painting at `assets/cards/<id>.png` wins when there is one; until then the
## descend backdrop (sky and far skyline, night or day) is cropped to the card's shape and tinted by the mission's type. Cached.

const DIR := "res://assets/cards/%s.png"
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

static var _cache := {}


## The card's picture: the painting when present, else the tinted crop. Never null.
static func texture(id: String) -> Texture2D:
	if TutorialNight.is_id(id):
		id = MissionBook.WARNING  # the guided night wears The Warning's picture (F26)
	if _cache.has(id):
		return _cache[id]
	var tex: Texture2D = null
	var path := DIR % id
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		tex = _placeholder(id)
	_cache[id] = tex
	return tex


## Forgets the cache (a test, or paintings dropped in while the game runs).
static func clear() -> void:
	_cache.clear()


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
