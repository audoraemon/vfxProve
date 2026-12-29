class_name WarFieldTerrain
extends RefCounted
## The War Field's ground textures (Crusade War 3, spec 4.1, CW3-11): one finished, seamless picture per terrain
## (`assets/pixellab/warfield/terrain/<name>.png`, 256 x 128 or any larger power of two, repeating in screen space), packed into one atlas for the
## terrain shader that paints the floor's bake. The zone map (WarFieldFloor.zone_map) says which terrain lies where.
##
## Fallbacks, from the finest to the coarsest:
##   - a terrain with no usable file gets a stand-in drawn from the town's own palettes (seamless noise, quantised), so the one shader path runs;
##   - no usable file at all (ready() false): WarFieldFloor paints CW2's palette fills, byte for byte, and no shader runs.
## Pure data and loading: headless loads the files (so tests can read them) but bakes nothing.

const T_MEADOW := 1
const T_TRAMPLED := 2
const T_FOREST := 3
const T_BANK := 4
const T_WATER := 5
const T_FORD := 6
const T_ROAD := 7
const T_HILL := 8
const T_WHEAT := 9
const T_PLOW := 10
const T_STUBBLE := 11
const T_BURNT := 12
const T_CAMP := 13
## The besieged town's paving: its own strokes (TownFloor's), no texture.
const T_COBBLE := 14
## The besieged town's square, its houses' yards and its churchyard (WarTown): the new ground alone has them.
const T_SQUARE := 20
const T_PLOT := 21
const T_LAWN := 22

## The terrain id -> its file's stem (spec 13.2). The cobbles have none.
const NAMES := {
	T_MEADOW: "meadow", T_TRAMPLED: "trampled", T_FOREST: "forest", T_BANK: "bank", T_WATER: "water", T_FORD: "ford", T_ROAD: "road",
	T_HILL: "hill", T_WHEAT: "wheat", T_PLOW: "plow", T_STUBBLE: "stubble", T_BURNT: "burnt", T_CAMP: "camp",
}
## Second pictures for the two broad grounds (spec 13.2 variants): the bake mixes each with its base by a hash of the cell block, so the soft tone
## patches of one picture never line up. They take shader slots of their own and fall back to the base picture when the file is absent.
const V_MEADOW_C := 16
const V_HILL_B := 17
## The stream's glint layer (an RGBA picture, alpha where a glint lies): the water overlay scrolls it over the water, from the same atlas.
const V_WATER_FLOW := 18
const VARIANTS := {V_MEADOW_C: "meadow_c", V_HILL_B: "hill_b", V_WATER_FLOW: "water_flow"}
const VARIANT_BASE := {V_MEADOW_C: T_MEADOW, V_HILL_B: T_HILL, V_WATER_FLOW: T_WATER}
## The crops: NIGHT tones them by WarFieldFloor.CROP_NIGHT (the grass is graded by the town's own grade, the golds and browns are not).
const CROPS := [T_WHEAT, T_PLOW, T_STUBBLE, T_BURNT]
## A swatch's usual size in screen pixels (a finished file may be any larger power of two).
const SWATCH := Vector2i(256, 128)
const DIR := "res://assets/pixellab/warfield/terrain/"
## The shader's id table size (ids 0..15 and the variants 16..18).
const SLOTS := 19

## Where the files are read from (a test points it elsewhere through use_folder to try the fallbacks).
static var folder := DIR
static var _loaded := false
## id -> Image (RGBA8) of every finished file that passed the checks.
static var _files := {}
## variant id -> Image of the variant files that passed the same checks.
static var _variants := {}
## id -> why a file was refused (not a power of two, unreadable).
static var rejected := {}
static var _atlas: Image
static var _texture: Texture2D
static var _rects := {}


## Read the files from `path` from now on (and forget what was loaded). Always through this call: a bare assignment from outside can run before the
## class's own static initialisers and be overwritten by them.
static func use_folder(path: String) -> void:
	folder = path
	reload()


## Forget what was loaded (the next call reads the folder again).
static func reload() -> void:
	_loaded = false
	_files = {}
	_variants = {}
	rejected = {}
	_atlas = null
	_texture = null
	_rects = {}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	for id: int in NAMES:
		var path := "%s%s.png" % [folder, NAMES[id]]
		var img := _read(path)
		if img == null:
			continue
		if not _pot(img.get_width()) or not _pot(img.get_height()) or img.get_width() < 16 or img.get_height() < 16:
			rejected[id] = "%s is %dx%d, not a power of two" % [path, img.get_width(), img.get_height()]
			continue
		img.convert(Image.FORMAT_RGBA8)
		_files[id] = img
	for id: int in VARIANTS:
		var vimg := _read("%s%s.png" % [folder, VARIANTS[id]])
		if vimg == null or not _pot(vimg.get_width()) or not _pot(vimg.get_height()) or vimg.get_width() < 16 or vimg.get_height() < 16:
			continue
		vimg.convert(Image.FORMAT_RGBA8)
		_variants[id] = vimg


static func _pot(n: int) -> bool:
	return n > 0 and (n & (n - 1)) == 0


## The picture at `path`: the imported resource when there is one, else the raw file (a fresh file not yet imported). Null when neither loads.
static func _read(path: String) -> Image:
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			return tex.get_image()
	if FileAccess.file_exists(path):
		return Image.load_from_file(path)
	return null


## Whether the variant file `id` (V_*) is there (else rect() answers with its base picture).
static func has_variant(id: int) -> bool:
	_load()
	return _variants.has(id)


## Whether any finished texture file is there: false means WarFieldFloor paints CW2's palette fills instead.
static func ready() -> bool:
	_load()
	return not _files.is_empty()


## Which terrain ids have a finished file (the rest wear the palette stand-in).
static func finished() -> Array[int]:
	_load()
	var out: Array[int] = []
	for id: int in NAMES:
		if _files.has(id):
			out.append(id)
	return out


## The packed atlas: every id's picture (finished or stand-in), stacked, each at the x = 0 edge. Built once.
static func texture() -> Texture2D:
	_build()
	return _texture


static func image() -> Image:
	_build()
	return _atlas


## Where terrain `id`'s picture lies in the atlas, in pixels (the cobbles share the meadow's: their paving is stroked over it).
static func rect(id: int) -> Rect2:
	_build()
	if id == T_COBBLE:
		id = T_MEADOW
	if VARIANTS.has(id) and not _rects.has(id):
		id = VARIANT_BASE[id]
	return _rects.get(id, _rects[T_MEADOW])


static func _build() -> void:
	if _atlas != null:
		return
	_load()
	var pics := {}
	var w := 0
	var h := 0
	for id: int in NAMES:
		var img: Image = _files[id] if _files.has(id) else _stand_in(id)
		pics[id] = img
		w = maxi(w, img.get_width())
		h += img.get_height()
	for vid: int in _variants:
		var vimg: Image = _variants[vid]
		pics[vid] = vimg
		w = maxi(w, vimg.get_width())
		h += vimg.get_height()
	_atlas = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var y := 0
	var order: Array = NAMES.keys() + _variants.keys()
	for id: int in order:
		var img: Image = pics[id]
		_atlas.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(0, y))
		_rects[id] = Rect2(0, y, img.get_width(), img.get_height())
		y += img.get_height()
	_texture = ImageTexture.create_from_image(_atlas)


## The tone terrain `id` is drawn with: the crops at NIGHT take the moon-grade the town gives the grass; everything else as painted.
static func toned(id: int, night: bool) -> Color:
	if night and id in CROPS:
		return WarFieldFloor.CROP_NIGHT
	return Color.WHITE


# --- Stand-ins: the palette painting, as a swatch ---------------------------------------------------------

## The palette terrain `id` is painted from when it has no file (TownFloor's own colours and the crops' golds and browns).
static func palette(id: int) -> Array:
	match id:
		T_MEADOW: return TownFloor.GRASS
		T_TRAMPLED: return [(TownFloor.EARTH[0] as Color).lerp(TownFloor.GRASS[4], 0.22), TownFloor.EARTH[1], TownFloor.EARTH[2], TownFloor.EARTH[3]]
		T_FOREST: return TownFloor.FOREST
		T_BANK: return [TownFloor.BANK.lightened(0.1), TownFloor.BANK, TownFloor.BANK.darkened(0.12), TownFloor.BANK.darkened(0.22)]
		T_WATER: return TownFloor.WATER
		T_FORD: return [(TownFloor.SAND[0] as Color).lerp(TownFloor.PEBBLE[0], 0.55), (TownFloor.SAND[1] as Color).lerp(TownFloor.PEBBLE[1], 0.55),
			(TownFloor.SAND[2] as Color).lerp(TownFloor.PEBBLE[2], 0.55), TownFloor.WATER[0]]
		T_ROAD: return [(TownFloor.DIRT[0] as Color).lerp(TownFloor.EARTH[1], 0.4), (TownFloor.DIRT[1] as Color).lerp(TownFloor.EARTH[1], 0.4),
			TownFloor.DIRT[2], (TownFloor.DIRT[2] as Color).darkened(0.1)]
		T_HILL: return [(TownFloor.GRASS[0] as Color).lightened(0.09), (TownFloor.GRASS[1] as Color).lightened(0.08),
			(TownFloor.GRASS[2] as Color).lightened(0.06), (TownFloor.GRASS[3] as Color).lightened(0.04)]
		T_WHEAT: return WarFieldFloor.WHEAT_DAY
		T_PLOW: return WarFieldFloor.PLOW_DAY
		T_STUBBLE: return WarFieldFloor.STUBBLE_DAY
		T_BURNT: return WarFieldFloor.BURNT_DAY
		T_CAMP: return [(TownFloor.EARTH[0] as Color).lerp(TownFloor.GRASS[4], 0.18), (TownFloor.EARTH[1] as Color).lerp(TownFloor.GRASS[4], 0.18),
			(TownFloor.EARTH[2] as Color).lerp(TownFloor.GRASS[4], 0.18), (TownFloor.EARTH[3] as Color).lerp(TownFloor.GRASS[4], 0.18)]
	return TownFloor.GRASS


## A seamless 256 x 128 stand-in: periodic noise quantised into the terrain's palette.
static func _stand_in(id: int) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = 1000 + id * 31
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.045
	var src := noise.get_seamless_image(SWATCH.x, SWATCH.y, false, false, 0.15, false)
	var pal := palette(id)
	var out := Image.create(SWATCH.x, SWATCH.y, false, Image.FORMAT_RGBA8)
	for y in SWATCH.y:
		for x in SWATCH.x:
			var v := clampf(src.get_pixel(x, y).r * 1.25 - 0.1, 0.0, 0.999)
			out.set_pixel(x, y, pal[int(v * pal.size())])
	return out
