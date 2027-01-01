class_name TownPools
extends Node
## The light map of the DAY and NIGHT looks (Town.Look): one warm pool of light round every wall torch (LightField's
## static lights, read only), every decor lamp (read from the town's decor) and in front of every standing building that
## has lit windows (its sprite set's glow_mask). The pools are not drawn on the screen: they are drawn into a small
## light buffer (a SubViewport at half the game's resolution that follows the camera), and the colour grade multiplies
## the world by it (TownGrade: lit = base * (ambient + light)), so a wall, a roof or a person near a lamp turns warm while
## its own dark side stays dark. Nothing is registered in LightField.
## Every pool is one rect in a single draw node in the buffer (one draw call): the shared pool texture, additive. The
## flicker is re-read ten times a second, a pool hides on the event that puts its light out (a structure destroyed, a lamp
## knocked down), and pools outside the view are skipped, so the node redraws only when something changed.

## The light buffer's resolution against the game's (half).
const BUFFER_SCALE := 0.5
## The pool texture's size: a 2:1 ellipse with a smooth falloff that reaches zero at its edge.
const TEX := Vector2i(96, 48)
## A torch's pool, against its light's radius in screen pixels (the light's own falloff reaches further).
const TORCH_REACH := 1.0
## ... and never wider than this (screen px, x semi-axis; round 4: about 2 cells, a torch lights its own corner).
const TORCH_MAX := 72.0
## A torch pool's strength (its light's flicker scales it).
const TORCH_ALPHA := 0.8
const WINDOW_COLOUR := Color(1.0, 0.72, 0.34)
## A window pool's strength: a little gentler than a torch's (0.5).
const WINDOW_ALPHA := 0.55
## Window pool radius (screen px, x semi-axis): per lit pixel, clamped to this range. Round 4: small, a fan at the door;
## the windows themselves are the warm accents.
const WINDOW_MIN := 18.0
const WINDOW_MAX := 30.0
## A decor lamp's pool (a house lantern, a lamp post, anything with a "glow" in the decor manifest): the radius (screen px,
## x semi-axis; its own light quad is 23) and strength.
const LAMP_RADIUS := 48.0
const LAMP_ALPHA := 0.5
## Decor sets that are lamps whether or not the manifest gives them a "glow".
const LAMP_SETS := ["lamp_post", "lamp_house", "street_lamp_wood", "street_lamp_iron"]

## A pool's scale snaps to this step so the four bands stay even (96 * k and 48 * k are whole pixels).
const SCALE_STEP := 1.0 / 48.0
## The light on what stands round a pool: a second, rounder pool WALL_W as wide and WALL_H as tall, raised WALL_RISE of
## the ground pool's height, at WALL_ALPHA of its strength.
## Round 3: taller than wide, so a lamp at a house front reaches up its wall, not just the ground. Round 4: only the
## nearby wall face, not past the eaves.
const WALL_W := 0.5
const WALL_H := 1.4
const WALL_RISE := 1.0
const WALL_ALPHA := 0.45
## Round 3: a light tied to a building (its windows, its lantern) also lights that building's front: a face-shaped
## polygon over its two seen faces (face_of()), FACE_ALPHA of the pool's strength at the foot fading to FACE_TOP of that
## at the eaves, FACE_RISE of its height (at most FACE_MAX px) up. Round 4: a faint warmth only (the whole front lit read
## as an orange wash), and only from a lantern, not from the windows' fan.
const FACE_ALPHA := 0.22
const FACE_TOP := 0.3
const FACE_RISE := 0.8
const FACE_MAX := 40.0
## The kinds whose front a light tied to them lights.
const FACE_KINDS := [Structure.Kind.HOUSE, Structure.Kind.TEMPLE, Structure.Kind.BARRACKS, Structure.Kind.KEEP, Structure.Kind.TOWER,
	Structure.Kind.BLOCK]
## A window's light up its own front, out of 255 (it mostly lights the street).
const WINDOW_WALL := 255
## Flicker is re-read this often (seconds).
const FLICKER_STEP := 0.1
## How much of the light the living water swallows (damp()).
const WET := 0.7

static var _texture: ImageTexture
static var _lit_cache := {}
## The dims laid over the town's lights (R40: The Pale Serpent's death wave): source id -> [ground point, radius, amount].
## Read only by drawing (a pool's strength): nothing the town does reads it. _dims_serial counts every change.
static var _dims := {}
static var _dims_serial := 0

## Static facts per pool: {flicker: float, light: Dictionary or null, structure, decor, alpha: float, i: int, g: its ground
## point (Vector2, for the dims)}.
var _pools: Array[Dictionary] = []
## Per pool, parallel to _pools: the rect's top-left and size (world px), its colour (alpha = the live strength), shown.
var _tl := PackedVector2Array()
var _sz := PackedVector2Array()
var _col := PackedColorArray()
var _on := PackedByteArray()
## Per pool: how much it lights what stands round it, 0..255 (a torch or a lamp fully; a window its own front a little).
var _wall := PackedByteArray()
## Per pool: the front of the building it lights (face_of(): bottom left, front, right, then the tops right, front,
## left; world px), or empty.
var _face: Array[PackedVector2Array] = []
## A fire of the sprites (TownRelief.flames()): 1 on a roof (no pool on the ground), 2 lower down; the drawn art (F7) has neither. 0 the rest.
var _aloft := PackedByteArray()
var _canvas: PoolCanvas
## The lamps' light on the buildings, by the way each wall faces (TownRelief), or null (--real-light=off).
## With it a pool lies on the ground only: no second pool up the walls, no lit fronts.
var relief: TownRelief
var _wet: Node2D
## See set_fires().
var fires: Array = []
## Frames the buffer is still to be drawn: nothing in it moves by itself, so it is drawn when the view or a light changes (touch()), not
## every frame. Two, for the relief's atlas may be drawn after it.
var _stale := 2
## The light buffer every pool is drawn into; TownGrade reads its texture.
var buffer: SubViewport
var _env: EnvironmentField
var _time := 0.0
var _since := 0.0
var _seen_view := Rect2()
## The dims' serial the pools were last read against (TownPools._dims_serial).
var _dims_seen := 0
## How many times the pools were redrawn (for tests).
var redraws := 0


## The one node every pool draws on: additive, linear filtered (the buffer is smooth; the grade steps it).
class PoolCanvas extends Node2D:
	var owner_pools: TownPools

	func _init() -> void:
		add_to_group(&"decor_art")

	## F7 switched the art: the drawn buildings take the pools up their walls (relief_on()).
	func art_changed() -> void:
		queue_redraw()
		owner_pools.art_changed()

	func _draw() -> void:
		owner_pools._paint(self)


## The pool texture, built once: white, its alpha a smooth falloff (1 - d^2)^2 out to the ellipse's edge (round 4: full
## near the middle, near zero well before the edge, so a pool's size is its rect's).
static func texture() -> ImageTexture:
	if _texture != null:
		return _texture
	var img := Image.create(TEX.x, TEX.y, false, Image.FORMAT_RGBA8)
	for y in TEX.y:
		for x in TEX.x:
			var d := Vector2((x + 0.5) / TEX.x * 2.0 - 1.0, (y + 0.5) / TEX.y * 2.0 - 1.0).length()
			var a := pow(maxf(1.0 - d * d, 0.0), 2.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_texture = ImageTexture.create_from_image(img)
	return _texture


## A set without a glow mask lights the street only with at least this many lit pixels painted in.
const ART_MIN := 8


## A building's lit window pixels: its glow mask's (red above one half), or for a set without a mask the pixels of its
## intact still that the sprite shader already lets glow (lit_art_pixels(); at least ART_MIN, on a windowed kind or a
## gate), or 0.
static func window_pixels(s: Structure) -> int:
	if not (s.sprite is Dictionary) or (s.sprite as Dictionary).is_empty():
		return 0
	var mask: Texture2D = SpriteArt.window_mask(s.sprite)
	if mask != null:
		return lit_pixels(mask)
	# Only a building with windows (or a gatehouse): an orchard's fruit or a vineyard's grapes are bright and warm too.
	if not (s.kind in Structure.WINDOWED or s.kind == Structure.Kind.GATE):
		return 0
	var stills: Dictionary = s.sprite.get("stills", {})
	var n := lit_art_pixels(stills.get(&"intact"))
	return n if n >= ART_MIN else 0


## The pixels of a still the sprite shader's glows() rule lights (a lit window or a fire painted in: warm, very bright,
## strongly saturated), cached by texture instance. tools/dev/check_sprite_glow.py and structure_sprite.gdshader hold
## the same rule.
static func lit_art_pixels(still: Texture2D) -> int:
	if still == null:
		return 0
	var key := -still.get_instance_id()
	if _lit_cache.has(key):
		return _lit_cache[key]
	var n := 0
	var img := still.get_image()
	if img != null:
		if img.is_compressed():
			img.decompress()
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				var mx := maxf(c.r, maxf(c.g, c.b))
				var mn := minf(c.r, minf(c.g, c.b))
				if c.a > 0.5 and c.r >= mx and mx > 0.93 and (mx - mn) / mx > 0.55 and c.g > 0.45:
					n += 1
	_lit_cache[key] = n
	return n


## The lit pixels of a glow mask (red above one half), cached by texture instance.
static func lit_pixels(mask: Texture2D) -> int:
	if mask == null:
		return 0
	var key := mask.get_instance_id()
	if _lit_cache.has(key):
		return _lit_cache[key]
	var n := 0
	var img := mask.get_image()
	if img != null:
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).r > 0.5:
					n += 1
	_lit_cache[key] = n
	return n


## Whether a standing decor piece is a lamp, and where its light sits (screen px, world): its set's "glow" while it draws
## from a lamp set (LAMP_SETS) or one with a "glow" key, else {} (not a lamp). Read only.
static func lamp_pool(d: Decor) -> Dictionary:
	if not is_instance_valid(d) or d.down or d.sprite_only:
		return {}
	var n := DecorSprites.name_for(d.kind, d.seed_value, d.size, d.at, true)
	if n == "":
		return {}
	var ds := DecorSprites.decor_set(n)
	var has_glow: bool = (ds.get("glow", Vector2.ZERO) as Vector2) != Vector2.ZERO or DecorSprites.manifest().get(n, {}).has("glow")
	var base := n.rstrip("0123456789").rstrip("_")
	if not has_glow and not (n in LAMP_SETS or base in LAMP_SETS):
		return {}
	var off: Vector2 = ds.get("glow", Vector2.ZERO)
	return {"pos": Iso.ground_to_screen(d.at) + off * ArtTuning.scale(d.tuning_key()) * d.scale_mul}


## The front of building `s` on screen (world px): its footprint's left, front and right corners, then the same raised
## FACE_RISE of its height (FACE_MAX at most), right to left: a polygon over the two faces the view sees.
static func face_of(s: Structure) -> PackedVector2Array:
	var f := s.footprint
	var h := Vector2(0, minf(s.height * FACE_RISE, FACE_MAX))
	var l := Iso.ground_to_screen(Vector2(f.position.x, f.end.y))
	var c := Iso.ground_to_screen(f.end)
	var r := Iso.ground_to_screen(Vector2(f.end.x, f.position.y))
	return PackedVector2Array([l, c, r, r - h, c - h, l - h])


## Every pool of a town: {pos: Vector2 (world screen px), g: Vector2 (its ground point), radius: float (x semi-axis, px),
## color: Color, flicker: float, light: the LightField entry for a torch, absent for a window}.
static func pools_for(town: Town) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var env: EnvironmentField = town._env
	if env == null:
		return out
	if env.lights != null:
		for l: Dictionary in env.lights._lights:
			if l.get("static", false):
				out.append({"pos": Iso.ground_to_screen(l.pos), "radius": minf(Iso.radius_to_screen(l.radius).x * TORCH_REACH, TORCH_MAX),
					"color": l.color, "flicker": float(l.flicker), "light": l, "g": l.pos})
	# The decor lamps (the capital's street lamps, the houses' lanterns): LightField knows none of them.
	for d: Decor in town._decor:
		var lp := lamp_pool(d)
		if lp.is_empty():
			continue
		out.append({"pos": lp.pos, "radius": LAMP_RADIUS * d.scale_mul, "color": Structure.TORCH_LIGHT, "flicker": 1.0,
			"alpha": LAMP_ALPHA, "decor": d, "g": d.at})
	# The look's extra lights (TownLookDecor, round 2): a pool round every wall-walk torch, house lantern and street lamp.
	if is_instance_valid(town.look_decor):
		out.append_array(town.look_decor.lights())
	# The farms' past the map's edge.
	out.append_array(FarFarms.lights())
	# A pocket's own lights (the Cube's lanterns, braziers and tree).
	out.append_array(City.current().look_lights())
	for s in env.structures():
		if not is_instance_valid(s) or s.destroyed:
			continue
		var lit := window_pixels(s)
		if lit <= 0:
			continue
		var front := Iso.ground_to_screen(s.footprint.end)
		out.append({"pos": front + Vector2(0, 3), "radius": clampf(sqrt(float(lit)) * 2.8, WINDOW_MIN, WINDOW_MAX),
			"color": WINDOW_COLOUR, "flicker": 0.5, "alpha": WINDOW_ALPHA * TownLook.window_pool(town.look), "structure": s,
			"g": s.footprint.end})
	# The fires painted into the buildings' art, and the flames kept over it (after the windows: pool_of() finds those first).
	if TownRelief.on():
		out.append_array(TownRelief.flames(env))
	return out


func setup(town: Town) -> TownPools:
	name = "Pools"
	_env = town._env
	# The dims are static: a fresh town's lights start with none an earlier town's effect may have left laid.
	_dims.clear()
	_dims_serial += 1
	buffer = SubViewport.new()
	buffer.name = "LightBuffer"
	buffer.disable_3d = true
	buffer.transparent_bg = true
	buffer.size = Vector2i(320, 180)
	# Float light (round 4): overlapping pools add up past 1 and the grade caps the sum smoothly (1 - exp(-light)).
	buffer.use_hdr_2d = true
	buffer.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(buffer)
	_canvas = PoolCanvas.new()
	_canvas.name = "PoolCanvas"
	_canvas.owner_pools = self
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_canvas.material = mat
	buffer.add_child(_canvas)
	var all := pools_for(town)
	if TownRelief.on() and not City.current().pocket():  # (the Cube has no buildings: its walls keep the light they had)
		relief = TownRelief.new().setup(town, all)
		add_child(relief)
		relief.changed.connect(touch)
		buffer.add_child(relief.canvas())
	for p in all:
		# Whole-pixel size: the scale k snaps to 1/48 steps, the top-left to a pixel.
		var k := maxf(snappedf(float(p.radius) / (TEX.x * 0.5), SCALE_STEP), SCALE_STEP)
		var sz := Vector2(TEX) * k
		var c: Color = p.color
		_tl.append(((p.pos as Vector2) - sz * 0.5).round())
		_sz.append(sz)
		_col.append(Color(c.r, c.g, c.b, float(p.get("alpha", TORCH_ALPHA))))
		_on.append(1)
		_aloft.append((1 if p.aloft else 2) if p.has("aloft") else 0)
		# A window lights its own front a little (WINDOW_WALL), a torch or a lamp what stands round it fully.
		_wall.append(WINDOW_WALL if p.get("structure") != null else 255)
		_face.append(p.get("face", PackedVector2Array()))
		_pools.append({"flicker": p.flicker, "light": p.get("light"), "structure": p.get("structure"), "decor": p.get("decor"),
			"alpha": float(p.get("alpha", TORCH_ALPHA)), "i": _pools.size(), "g": p.get("g", Iso.screen_to_ground(p.pos))})
		var dc = p.get("decor")
		if dc != null:
			(dc as Decor).fell.connect(_on_lamp_fell.bind(_pools.size() - 1))
	if _env != null:
		_env.structure_destroyed.connect(_on_structure_destroyed)
		_env.structure_restored.connect(_on_structure_restored)
		_env.structure_removed.connect(_on_structure_removed)
	_refresh()
	_share_all()
	return self


func _enter_tree() -> void:
	if not RenderingServer.frame_pre_draw.is_connected(follow_view):
		RenderingServer.frame_pre_draw.connect(follow_view)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(follow_view):
		RenderingServer.frame_pre_draw.disconnect(follow_view)
	if is_instance_valid(_env):
		for pair: Array in [[_env.structure_destroyed, _on_structure_destroyed], [_env.structure_restored, _on_structure_restored],
				[_env.structure_removed, _on_structure_removed]]:
			if (pair[0] as Signal).is_connected(pair[1]):
				(pair[0] as Signal).disconnect(pair[1])


func pool_count() -> int:
	return _pools.size()


## The index of `s`'s window pool, or -1 when it has none.
func pool_of(s: Structure) -> int:
	for p in _pools:
		if p.structure == s:
			return p.i
	return -1


## Whether pool i is lit (its building stands, its lamp is up).
func pool_visible(i: int) -> bool:
	return _on[i] == 1


## The centre of pool i, world px.
func pool_position(i: int) -> Vector2:
	return _tl[i] + _sz[i] * 0.5


## The live strength of pool i (what the flicker last set).
func pool_alpha(i: int) -> float:
	return _col[i].a


## Every pool with its place and its lamp's ground point, for the water's streaks: {i, pos (px), g}.
func lamp_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in _pools:
		out.append({"i": p.i, "pos": pool_position(p.i), "g": p.g})
	return out


## How strongly pool i burns now against its full strength (0 while it is out).
func share_of(i: int) -> float:
	return _on[i] * _col[i].a / maxf(float(_pools[i].alpha), 0.001)


## The light buffer's texture (what TownGrade multiplies the world by).
func light_texture() -> Texture2D:
	return buffer.get_texture()


## The buffer follows the game's view: its size is the view's times BUFFER_SCALE, and its canvas transform is the view's
## scaled down, so a pool sits under the same world pixels it lights. Run just before each frame is drawn, after the
## camera has moved.
func follow_view() -> void:
	if not is_inside_tree() or buffer == null:
		return
	var vp := get_viewport()
	var size := vp.get_visible_rect().size
	var share := BUFFER_SCALE
	if relief_on():
		# A wall's edge must fall on its own pixel: the buffer has the screen's pixels, at most two to one of the game's.
		share = clampf(float(vp.get("size").x) / maxf(size.x, 1.0), 1.0, 2.0)
	var want := Vector2i(maxi(int(size.x * share), 1), maxi(int(size.y * share), 1))
	if buffer.size != want:
		buffer.size = want
		touch()
	var at := Transform2D().scaled(Vector2(want) / size) * vp.canvas_transform
	if buffer.canvas_transform != at:
		buffer.canvas_transform = at
		touch()
	if _stale > 0:
		_stale -= 1
		buffer.render_target_update_mode = SubViewport.UPDATE_ONCE


## Something in the light buffer changed: it is drawn again.
func touch() -> void:
	_stale = 2


## The draw node (for tests).
func canvas() -> Node2D:
	return _canvas


## The living water (TownWater; `polys`, world px) drinks most of the light that falls on it: a lamp shows there as a streak, not as
## a yellow patch. What stands over it has its own light (TownRelief), laid on top; the War Field has none, so there a wader is as dark as the water.
func damp(polys: Array[PackedVector2Array]) -> void:
	if _wet != null:
		return
	_wet = Node2D.new()
	_wet.name = "Wet"
	for p in polys:
		var n := Polygon2D.new()
		n.polygon = p
		n.color = Color(0, 0, 0, WET)
		_wet.add_child(n)
	buffer.add_child(_wet)
	buffer.move_child(_wet, 1)
	art_changed()


## Light from elsewhere, drawn by `n` in world px and added to the map's own; the water drinks it as it drinks the lamps'.
func add_light(n: Node2D) -> void:
	buffer.add_child(n)
	if _wet != null:
		buffer.move_child(n, _wet.get_index())
	touch()


## The light buffer is drawn once more, in this frame: for what moves all the time.
func touch_once() -> void:
	_stale = maxi(_stale, 1)


func art_changed() -> void:
	if _wet != null:
		_wet.visible = SpriteArt.on() or relief == null  # (the War Field's river is the same with the drawn art)
	touch()


## The fires burning now (TownPowerLight), each [where, world px; radius, px; colour]: they light the ground as a lamp does.
func set_fires(list: Array) -> void:
	if list.is_empty() and fires.is_empty():
		return
	fires = list
	_canvas.queue_redraw()


## Whether the buildings take the lamps' light by the way they face now (TownRelief; the drawn art, F7, has no face maps).
func relief_on() -> bool:
	return relief != null and SpriteArt.on()


## Tells the relief how strongly pool i burns now, against its full strength.
func _share(i: int) -> void:
	if relief != null:
		relief.set_share(i, share_of(i))


func _share_all() -> void:
	for i in _pools.size():
		_share(i)


func _on_lamp_fell(i: int) -> void:
	if _on[i] == 1:
		_on[i] = 0
		_share(i)
		_canvas.queue_redraw()


func _on_structure_destroyed(s: Structure, _kind = null) -> void:
	_set_structure(s, 0)


func _on_structure_restored(s: Structure) -> void:
	_set_structure(s, 1)


func _on_structure_removed(s: Structure) -> void:
	_set_structure(s, 0)


func _set_structure(s: Structure, shown: int) -> void:
	var changed := false
	for p in _pools:
		if p.structure == s and _on[p.i] != shown:
			_on[p.i] = shown
			_share(p.i)
			changed = true
	if changed:
		_canvas.queue_redraw()
	if relief != null:
		relief.redraw()


## How much of its light's flicker a pool shows (round 10: none). The light map lies over everything on screen, so a pool
## that overlaps a roof made it wink; the flames themselves still flicker.
const POOL_FLICKER := 0.0


## Dims the town's lights round `at` (ground units) for `source` (an effect's instance id; R40): a pool `d` from it, within
## `radius`, keeps 1 - amount * (1 - d / radius) of its strength. Laid again, it moves. Drawing only.
static func dim(source: int, at: Vector2, radius: float, amount: float) -> void:
	_dims[source] = [at, radius, amount]
	_dims_serial += 1


## Lifts `source`'s dim (none laid: nothing changes).
static func undim(source: int) -> void:
	if _dims.erase(source):
		_dims_serial += 1


## Every dim laid now, each [ground point, radius, amount], and a number that is another one whenever any of them has changed.
static func dims() -> Array:
	return _dims.values()


static func dims_serial() -> int:
	return _dims_serial


## How much of its light a pool at ground point `g` keeps under every dim laid now: the product of each dim's
## 1 - amount * (1 - d / radius) within its radius, else 1. Pure over the registry.
static func dim_factor(g: Vector2) -> float:
	var k := 1.0
	for key in _dims:  # the keys, not values(): no array made per pool per frame
		var v: Array = _dims[key]
		var r: float = v[1]
		var d := g.distance_to(v[0])
		if d < r:
			k *= 1.0 - float(v[2]) * (1.0 - d / r)
	return k


## The live strength of pool p now: its flicker (none today) under the dims (dim_factor() at its ground point), on every
## path (Pre-flight F7: the flicker's early return too). A window pool of a house HouseLife shows (house_lit set, DAY and NIGHT
## only) takes its share of windows lit (HouseLife.pool_share(): 0 when nobody is in); house_lit -1 (CURRENT, HouseLife off, a
## building it leaves alone) keeps the full strength, as before.
func _strength(p: Dictionary) -> float:
	var base: float = p.alpha
	var s = p.structure
	if s != null and is_instance_valid(s) and (s as Structure).house_lit >= 0:
		base *= HouseLife.pool_share(s)
	if not _dims.is_empty():
		base *= dim_factor(p.g)
	if POOL_FLICKER <= 0.0:
		return base
	var l = p.light
	if l != null:
		return base * clampf(float(l.intensity) / maxf(float(l.base), 0.001), 0.0, 1.2)
	var f: float = p.flicker
	var i: int = p.i
	return base * (1.0 - f * 0.25 + f * 0.25 * sin(_time * 5.0 + i * 2.3) * sin(_time * 3.1 + i))


## Re-read every pool's flicker; true when one changed enough to show. `exact` (the dims changed since the last read):
## every pool takes its exact strength, so a dim eased out or lifted leaves no residue under the flicker's 0.01.
func _refresh(exact := false) -> bool:
	var changed := false
	for p in _pools:
		var a := _strength(p)
		var i: int = p.i
		if absf(_col[i].a - a) > 0.01 or (exact and _col[i].a != a):
			_col[i].a = a
			_share(i)
			changed = true
	return changed


func _process(delta: float) -> void:
	_time += delta
	_since += delta
	var redraw := false
	var dims_moved := _dims_seen != _dims_serial
	if _since >= FLICKER_STEP:
		_since = 0.0
		redraw = _refresh(dims_moved)
	elif not _dims.is_empty() or dims_moved:
		redraw = _refresh(dims_moved)  # a dim is laid (it moves every frame) or was just lifted: re-read now, not a tenth of a second on
	_dims_seen = _dims_serial
	if Structure.view != _seen_view:
		_seen_view = Structure.view
		redraw = true
	if redraw:
		_canvas.queue_redraw()


## The pools a paint draws: lit and inside the view (all lit ones while no view is known).
func drawn_indices() -> PackedInt32Array:
	var out := PackedInt32Array()
	var culled := _seen_view.has_area()
	for i in _tl.size():
		if _on[i] != 0 and (not culled or _seen_view.intersects(Rect2(_tl[i], _sz[i]))):
			out.append(i)
	return out


func _paint(c: CanvasItem) -> void:
	redraws += 1
	touch()
	var tex := texture()
	var drawn := drawn_indices()
	var by_face := relief_on()
	for i in drawn:
		if (_aloft[i] == 1) if by_face else (_aloft[i] > 0):
			continue
		var r := Rect2(_tl[i], _sz[i])
		c.draw_texture_rect(tex, r, false, _col[i])
		if by_face:
			continue
		# The light up the walls: a rounder, fainter pool rising from the ground one, so the faces, roofs and people
		# standing over the lit ground take the light too, not the paving alone.
		var col := _col[i]
		col.a *= WALL_ALPHA * _wall[i] / 255.0
		c.draw_texture_rect(tex, Rect2(r.position + Vector2(r.size.x * (1.0 - WALL_W) * 0.5, -r.size.y * WALL_RISE),
			Vector2(r.size.x * WALL_W, r.size.y * WALL_H)), false, col)
	for f: Array in fires:
		var wide := Vector2(f[1], f[1] * 0.5)
		c.draw_texture_rect(tex, Rect2(f[0] - wide, wide * 2.0), false, f[2])
	# The lit fronts, after every pool, all in one triangle array (one draw): flat light (the pool texture's full-alpha
	# middle), bright at the foot and fading up to the eaves. Each front is two quads: left L F Ft Lt, right F R Rt Ft.
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in drawn:
		var face := _face[i]
		if face.is_empty() or by_face:
			continue
		var low := _col[i]
		low.a *= FACE_ALPHA
		var high := low
		high.a *= FACE_TOP
		var o := pts.size()
		pts.append_array(face)
		cols.append_array([low, low, low, high, high, high])
		for k in [0, 1, 4, 0, 4, 5, 1, 2, 3, 1, 3, 4]:
			idx.append(o + k)
	if not idx.is_empty():
		var uvs := PackedVector2Array()
		uvs.resize(pts.size())
		uvs.fill(Vector2(0.5, 0.5))
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(),
			PackedFloat32Array(), tex.get_rid())
