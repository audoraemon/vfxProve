class_name TownShadows
extends Node2D
## The cast shadows of the DAY and NIGHT looks (Town.Look). Round 5: every standing structure with a sprite casts a
## shadow mask baked from the still it shows (bake_mask(): each opaque texel h px above its footprint's front edge
## stamps the ground point that edge point + SUN * h, and the footprint's diamond is filled), so the shadow starts at
## the building's base edges and follows its towers, crenels, roofs and spire, falling down and to the right at a
## moderate length. Each mask is one textured quad placed by the sprite's anchor; its far end is softer and paler than its
## foot (SOFT_HIGH). A tree (a TREE structure or a forest tree) casts its crown in leafy patches from its trunk
## (TreeShade; with the plain ground, --ground=off, a short ellipse), a lamp or a tiny prop a small foot blob. A structure without a sprite casts
## the old hull: its footprint's diamond, its copy shifted by height * SHEAR, and the hull between. Everything is in
## screen pixels under the ground plane's transform, so it scales and pans with the art. All of it is drawn white in
## one CanvasGroup and given its darkness once by the group's self_modulate, so overlaps never stack.
## The layer sits over the floor, the plants and the forest, and under everything that stands. It is rebuilt only when a
## structure is destroyed, restored, added or removed (deferred, once per frame at most), never per frame.

## Screen pixels of shadow per unit of height for a hull (a structure without a sprite): down and to the right, away
## from the sun at the upper left.
const SHEAR := Vector2(1.0, 0.46)
## A baked mask's sun: a texel h px above its base lands h * SUN from the base point (down and right, moderate).
const SUN := Vector2(0.5, 0.24)
## Transparent margin round a baked mask, px.
const MASK_PAD := 2
## A column with nothing opaque in it.
const NO_TOP := 1 << 30
## A tree's ellipse: half-width as a share of its crown's width, flattened to ELLIPSE_FLAT high, its centre moved this
## share of the half-axes down and right of the foot.
const TREE_RX := 0.5
const ELLIPSE_FLAT := 0.42
const TREE_SHIFT := 0.6
## A lamp's or tiny prop's foot blob: half-width px.
const BLOB_RX := 5.0
## A footprint smaller than this (ground units squared) is a tiny prop: a foot blob, no mask.
const TINY_AREA := 0.1
## A destroyed structure without a sprite casts the shadow of its ruin: this much of its height.
const RUIN_FACTOR := 0.15
## Round 9: the small decor that stands (barrels, crates, benches, tables, carts, logs, goods piles, signposts, lamps,
## animals, rocks, bushes) casts a mask baked from its sprite as a building does, so it no longer floats. Runs other
## than benches (fences, bunting), plants, trees and the water's decor cast none.
const DECOR_CASTS := [Decor.Kind.BARREL, Decor.Kind.CRATES, Decor.Kind.BENCH, Decor.Kind.TABLE, Decor.Kind.CART,
	Decor.Kind.LOGS, Decor.Kind.SCARECROW, Decor.Kind.SIGNPOST, Decor.Kind.LAMP, Decor.Kind.SHEEP, Decor.Kind.COW,
	Decor.Kind.ROCK, Decor.Kind.BUSH]
## The feet of the four trees in gpt_orchard's winter picture (tools/dev/make_season_trees.py), its pixels, and the size of one.
const ORCHARD_FEET: Array[Vector2] = [Vector2(50, 48), Vector2(74, 57), Vector2(24, 60), Vector2(50, 71)]
const ORCHARD_TREE := Vector2(28, 32)
## A decor piece's footprint for its bake: a square whose diamond is this share of its sprite's width across.
const DECOR_FP := 0.7
## The rich ground's soft shadows: a mask's lightness is how high above the ground its shadow comes from, SOFT_HIGH px the most: crisp and
## dark at the foot, softer and paler the further it falls.
const SOFT_HIGH := 150.0

var env: EnvironmentField
var look := 0
## The forest's baked trees (Town.build's), each a silhouette in the same group.
var trees: Array[Dictionary] = []
## The one group every shadow is drawn in.
var group: CanvasGroup
## Structure instance id -> its shadow polygon (screen px): its hull, its mask's quad, or its ellipse or blob.
var _polys := {}
## One Polygon2D holds the hull shadow of every structure without a sprite and the ellipse or blob of every tree, lamp
## and tiny prop, one convex polygon each, rebuilt on change.
var _struct_poly: Polygon2D
## The masks: one node drawing, per mask texture, one triangle array of quads, through one shared material. Texture
## RID -> {tex, pts, uvs}. The forest's trees cast ellipses on a Polygon2D in a group of their own (tree_group: their
## colour, TownLook.tree_shadow_colour()).
var silhouettes: SilhouetteCanvas
var tree_group: CanvasGroup
var tree_poly: Polygon2D
var _sil := {}
## How many mask quads are drawn, how many forest trees cast an ellipse, and how many decor masks (for tests).
var silhouette_count := 0
var tree_count := 0
var decor_count := 0
## The look's lamps and lanterns, cast again on every rebuild (add_look_props()).
var _look_props: TownLookDecor
## What stands past the map's edge (add_far()).
var _far: Array[Dictionary] = []
## The rich ground's tree shadows (town_tree_shade.gdshader), one quad a tree: the woods', in the trees' colour, and the town's, in the
## buildings'. Null with the plain ground.
var tree_shade: TreeShade
var town_tree_shade: TreeShade
## Structure instance id -> the still its mask is baked from.
var _tex_of := {}
## Structure instance id -> its mask's texture.
var _mask_of := {}
var _pending := false
## How many times rebuild() has run (for tests).
var rebuilds := 0

static var _sil_material: ShaderMaterial
## Baked masks, shared by every town: key (still, mirror, set) -> {tex: ImageTexture, size: Vector2i}.
static var _masks := {}
## Baked decor masks, shared by every town: "set|flip" -> {tex, size}, or {} for a set with no image.
static var _decor_masks := {}


## The masks' draw node: one triangle array per texture of its quads (TownShadows.paint_silhouettes()).
class SilhouetteCanvas extends Node2D:
	var quads := {}

	func _draw() -> void:
		TownShadows.paint_silhouettes(self, quads)


## The trees' leafy shadows, one quad each: [foot (screen px), crown's width, crown's height, a fir, seed].
class TreeShade extends Node2D:
	var trees: Array = []

	func _draw() -> void:
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		var fall := TownHour.sun_fall()
		for t: Array in trees:
			var foot: Vector2 = (t[0] as Vector2).round()
			var half := float(t[1]) * 0.5
			var o := pts.size()
			var box := Rect2(-half - 4.0, -half * 0.5 - 4.0, half * 2.0 + fall.x * float(t[2]) + 8.0, half + fall.y * float(t[2]) + 8.0)
			for c: Vector2 in TownShadows._corners(box):
				pts.append(foot + c)
				uvs.append(c)
				cols.append(Color(minf(half / 64.0, 1.0), minf(float(t[2]) / 128.0, 1.0), 1.0 if t[3] else 0.0, float(int(t[4]) % 251) / 255.0 + 0.004))
			idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		if not pts.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)


func _new_canvas(n: String, quads: Dictionary) -> SilhouetteCanvas:
	var c := SilhouetteCanvas.new()
	c.name = n
	c.quads = quads
	c.material = silhouette_material()
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return c


## The one material every mask draws through: white where the texel is opaque.
static func silhouette_material() -> ShaderMaterial:
	if _sil_material == null:
		_sil_material = ShaderMaterial.new()
		_sil_material.shader = preload("res://src/game/town/town_silhouette.gdshader")
	return _sil_material


## Tells the masks' shader where the living water lies (none with --real-light=off: the floor's flat bands take a full shadow).
static func _mark_water() -> void:
	var rects := PackedVector4Array()
	if TownRelief.on():
		for r in TownMist.water_rects().slice(0, TownWater.MAX_WATERS):
			rects.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	var mat := silhouette_material()
	mat.set_shader_parameter("soft", GroundSkin.here())
	mat.set_shader_parameter("waters", rects.size())
	rects.resize(TownWater.MAX_WATERS)
	mat.set_shader_parameter("water", rects)


## The shadow mask of a sprite still (cached for every town): `art` its sprite set (anchor: its footprint's front
## corner; footprint; shadow: the building's own smaller footprint centred on the plot, or zero; strip: a strip set,
## whose run's front edge extends across the whole canvas). A mirrored sprite is baked from its flipped image with its
## sides swapped, so its shadow still falls down and to the right. Returns {tex, size, anchor}: the mask's texel
## (MASK_PAD, MASK_PAD) is the (flipped) still's texel (0, 0); `anchor` the set's anchor in that (flipped) frame.
static func mask_for(still: Texture2D, art: Dictionary) -> Dictionary:
	var mirror := bool(art.get("mirror", false))
	var strip := bool(art.get("strip", false))
	var key := "%d|%s|%s|%s" % [still.get_instance_id(), mirror, art.get("name", ""), TownHour.sun_fall()]
	if _masks.has(key):
		return _masks[key]
	var img := still.get_image()
	if img == null:
		return {}
	if img.is_compressed():
		img.decompress()
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var fp: Vector2 = art.footprint
	var own: Vector2 = art.get("shadow", Vector2.ZERO)
	var anchor: Vector2 = art.anchor
	if strip and art.has("name"):
		# strip_piece() moves each piece's anchor along the run; bake from the set's own (the run's end).
		anchor = SpriteArt.sprite(String(art.name)).get("anchor", anchor)
	if mirror:
		img.flip_x()
		anchor.x = img.get_width() - anchor.x
		fp = Vector2(fp.y, fp.x)
		own = Vector2(own.y, own.x)
	var m := bake_mask(img, anchor, fp, own, strip, TownHour.sun_fall(), roundi(float(art.get("period", 0.0)) * 32.0) if strip else 0)
	var out := {"tex": ImageTexture.create_from_image(m), "size": Vector2(m.get_size())}
	if strip:
		out["run"] = sprite_diamond(anchor, fp, own)
	_masks[key] = out
	return out


## The footprint's diamond in a sprite's pixels (front corner `anchor`, footprint `fp` in ground units; `own` a smaller
## footprint centred on it, or zero): front, left, back, right.
static func sprite_diamond(anchor: Vector2, fp: Vector2, own := Vector2.ZERO) -> PackedVector2Array:
	var g0 := -fp
	var g2 := Vector2.ZERO
	if own != Vector2.ZERO:
		var c := -fp * 0.5
		g0 = c - own * 0.5
		g2 = c + own * 0.5
	return PackedVector2Array([anchor + Iso.ground_to_screen(g2), anchor + Iso.ground_to_screen(Vector2(g0.x, g2.y)),
		anchor + Iso.ground_to_screen(g0), anchor + Iso.ground_to_screen(Vector2(g2.x, g0.y))])


## The y of a diamond's (front, left, back, right) lower or upper edge at column x, or NAN outside it. A strip's lower
## edge is its run's front edge (the longer front edge) extended across every column.
static func diamond_y(d: PackedVector2Array, x: float, lower: bool, strip := false) -> float:
	var f := d[0]
	var l := d[1]
	var b := d[2]
	var r := d[3]
	if strip and lower:
		var run_end := l if f.distance_to(l) >= f.distance_to(r) else r
		return f.y + (x - f.x) * (run_end.y - f.y) / (run_end.x - f.x)
	if x < l.x or x > r.x:
		return NAN
	if lower:
		if x <= f.x:
			return f.y if is_equal_approx(f.x, l.x) else lerpf(l.y, f.y, (x - l.x) / (f.x - l.x))
		return f.y if is_equal_approx(r.x, f.x) else lerpf(f.y, r.y, (x - f.x) / (r.x - f.x))
	if x <= b.x:
		return b.y if is_equal_approx(b.x, l.x) else lerpf(l.y, b.y, (x - l.x) / (b.x - l.x))
	return b.y if is_equal_approx(r.x, b.x) else lerpf(b.y, r.y, (x - b.x) / (r.x - b.x))


## Bakes a shadow mask from an RGBA8 image: every texel of a column from its topmost opaque one (alpha above one half)
## down to the column's base (the diamond's front edges; beyond the diamond the nearer side corner's y; a strip's whole
## run), `up` px above that base, stamps a 2x2 block at the base point + up * sun, and the diamond (a strip's band) is
## filled, so the shadow is attached and has no holes. Returns an LA8 image (alpha 0 or 1; white, or with the rich ground
## on a lightness that says how high the shadow comes from, SOFT_HIGH px at the most) with MASK_PAD px more on the top
## left and room for the shadow below and right. `period` (px): a strip repeats; the shadow its columns before the canvas throw
## into it is there too, so every stretch of the run holds all of its shadow.
static func bake_mask(img: Image, anchor: Vector2, fp: Vector2, own: Vector2, strip: bool, sun: Vector2, period := 0) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var d := sprite_diamond(anchor, fp, own)
	var mw := w + MASK_PAD * 2 + int(ceil(sun.x * h)) + 2
	var mh := h + MASK_PAD * 2 + int(ceil(sun.y * h)) + 2
	var src := img.get_data()
	var out := PackedByteArray()
	out.resize(mw * mh * 2)
	var soft := GroundSkin.on()
	for i in mw * mh:
		out[i * 2] = 0 if soft else 255
	# A strip's band reaches back from its run by the shorter front edge's rise, twice (the diamond's depth).
	var depth := strip_depth(d)
	# Where a strip's run begins on its canvas: the columns before it are read one period on.
	var run_from := minf(d[0].x, (d[1] if d[0].distance_to(d[1]) >= d[0].distance_to(d[3]) else d[3]).x) if period > 0 else -INF
	for x in range(-int(ceil(sun.x * h)) if period > 0 else 0, w):
		var cx := float(x) + 0.5
		var from := x + period if cx < run_from else x
		if from < 0 or from >= w:
			continue
		var shift := int(round(diamond_y(d, cx, true, strip) - diamond_y(d, float(from) + 0.5, true, strip))) if from != x else 0
		var base := diamond_y(d, cx, true, strip)
		var top := base - depth if strip else diamond_y(d, cx, false)
		if is_nan(base):
			base = d[1].y if cx < d[1].x else d[3].y
		base = minf(base, float(h))
		if not is_nan(top) and x >= -MASK_PAD:
			for y in range(maxi(int(floor(top)), -MASK_PAD), mini(int(ceil(base)), h + MASK_PAD)):
				out[((y + MASK_PAD) * mw + x + MASK_PAD) * 2 + 1] = 255
		# The column is solid from its topmost opaque texel down to its base: no holes under eaves, signs or porches.
		var top_y := NO_TOP
		for y in mini(h, int(ceil(base)) - shift):
			if src[(y * w + from) * 4 + 3] >= 128:
				top_y = y + shift
				break
		if top_y == NO_TOP:
			continue
		for y in range(top_y, mini(h, int(ceil(base)))):
			var up := base - (float(y) + 0.5)
			if up <= 0.0:
				continue
			var tx := int(floor(cx + sun.x * up)) + MASK_PAD
			var ty := int(floor(base + sun.y * up)) + MASK_PAD
			var from_high := mini(int(up / SOFT_HIGH * 255.0), 255)
			for yy in [ty - 1, ty]:
				if yy < 0 or yy >= mh:
					continue
				for xx in [tx, tx + 1]:
					if xx >= 0 and xx < mw:
						var o: int = (yy * mw + xx) * 2
						if soft and (out[o + 1] == 0 or from_high < out[o]):
							out[o] = from_high
						out[o + 1] = 255
	return Image.create_from_data(mw, mh, false, Image.FORMAT_LA8, out)


## A mask's quad: the mask rect `src` (mask texels) drawn so that the still's anchor texel `anchor` (in the mask's
## still frame, flipped for a mirrored sprite) lands on the screen point `base`. Returns the four corners (top left,
## top right, bottom right, bottom left).
static func mask_quad(src: Rect2, anchor: Vector2, base: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c: Vector2 in _corners(src):
		out.append(base + c - Vector2(MASK_PAD, MASK_PAD) - anchor)
	return out


## How far back from its front edge a strip's ground reaches (px): its band.
static func strip_depth(d: PackedVector2Array) -> float:
	return minf(absf(d[1].y - d[0].y), absf(d[3].y - d[0].y)) * 2.0


## What the stretch [x0, x1) of a strip's run casts, as two quads of its mask (mask px): the ground it stands on, and its shadow, slanted
## as the sun falls, so a run's last stretch ends in a slanted edge and neighbours join without a gap. `run`: mask_for()'s.
static func strip_quads(run: PackedVector2Array, x0: float, x1: float, high: float, sun: Vector2) -> Array[PackedVector2Array]:
	var pad := Vector2(MASK_PAD, MASK_PAD)
	var a := Vector2(x0, diamond_y(run, x0, true, true)) + pad
	var b := Vector2(x1, diamond_y(run, x1, true, true)) + pad
	var up := Vector2(0, strip_depth(run) + 1.0)
	return [PackedVector2Array([a - up, b - up, b, a]), PackedVector2Array([a, b, b + sun * high, a + sun * high])]


## A convex ellipse polygon (screen px) round `c`.
static func ellipse(c: Vector2, rx: float, ry: float, n := 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


## A tree's shadow: a short ellipse by its foot `foot`, sized by its crown's width, moved down and to the right.
static func tree_ellipse(foot: Vector2, crown: float) -> PackedVector2Array:
	var rx := crown * TREE_RX
	var ry := rx * ELLIPSE_FLAT
	return ellipse(foot + Vector2(rx, ry) * TREE_SHIFT, rx, ry)


static func _corners(r: Rect2) -> Array[Vector2]:
	return [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]


## The shadow of a footprint `diamond` (its four corners, screen px) of `height`: the hull of the corners and the
## corners shifted by shear * height. Open (the closing point repeated by Geometry2D is dropped).
static func cast_polygon(diamond: PackedVector2Array, height: float, shear: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array(diamond)
	var off := shear * height
	for p in diamond:
		pts.append(p + off)
	var hull := Geometry2D.convex_hull(pts)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	return hull


## Whether a structure casts anything when standing: not the flat or walkable kinds.
static func casts(s: Structure) -> bool:
	return not s.walkable and s.kind != Structure.Kind.FARM_FIELD and s.kind != Structure.Kind.BRIDGE


## The footprint's diamond on screen.
static func diamond_of(r: Rect2) -> PackedVector2Array:
	var g0 := r.position
	var g2 := r.end
	return PackedVector2Array([Iso.ground_to_screen(g0), Iso.ground_to_screen(Vector2(g2.x, g0.y)),
		Iso.ground_to_screen(g2), Iso.ground_to_screen(Vector2(g0.x, g2.y))])


## The darkness of the group for a look (TownLook.shadow_colour).
static func colour_for(look_value) -> Color:
	return TownLook.shadow_colour(look_value)


func setup(field: EnvironmentField, look_value, forest_trees: Array[Dictionary] = []) -> TownShadows:
	name = "Shadows"
	env = field
	look = look_value
	trees = forest_trees
	# Drawn in screen pixels on the ground plane, as the forest and the floor are.
	transform = Iso.BASIS.affine_inverse()
	group = CanvasGroup.new()
	group.name = "ShadowGroup"
	group.self_modulate = colour_for(look)
	add_child(group)
	_struct_poly = Polygon2D.new()
	_struct_poly.name = "Structures"
	_struct_poly.color = Color.WHITE
	group.add_child(_struct_poly)
	silhouettes = _new_canvas("Silhouettes", _sil)
	group.add_child(silhouettes)
	_mark_water()
	tree_group = CanvasGroup.new()
	tree_group.name = "TreeGroup"
	tree_group.self_modulate = TownLook.tree_shadow_colour(look)
	add_child(tree_group)
	tree_poly = Polygon2D.new()
	tree_poly.name = "Trees"
	tree_poly.color = Color.WHITE
	tree_group.add_child(tree_poly)
	if GroundSkin.here():
		var leafy := ShaderMaterial.new()
		leafy.shader = preload("res://src/game/town/town_tree_shade.gdshader")
		leafy.set_shader_parameter("sun", TownHour.sun_fall())
		leafy.set_shader_parameter("bare", TownSeason.now == TownSeason.WINTER)
		tree_shade = TreeShade.new()
		town_tree_shade = TreeShade.new()
		for shade: TreeShade in [tree_shade, town_tree_shade]:
			shade.name = "TreeShade"
			shade.material = leafy
		tree_group.add_child(tree_shade)
		group.add_child(town_tree_shade)
	env.structure_destroyed.connect(_on_change)
	env.structure_restored.connect(_on_change)
	env.structure_added.connect(_on_change)
	env.structure_removed.connect(_on_change)
	env.decor_removed.connect(_on_change)  # a lifted piece (Skylift) takes its shadow with it
	for dec in env.decor():
		if is_instance_valid(dec):
			dec.fell.connect(_on_change)
	rebuild()
	return self


## The field outlives the town's nodes: let go of its signals.
func _exit_tree() -> void:
	if is_instance_valid(env):
		for sig: Signal in [env.structure_destroyed, env.structure_restored, env.structure_added, env.structure_removed]:
			if sig.is_connected(_on_change):
				sig.disconnect(_on_change)
		for dec in env.decor():
			if is_instance_valid(dec) and dec.fell.is_connected(_on_change):
				dec.fell.disconnect(_on_change)


func _on_change(_s = null, _k = null) -> void:
	if _pending:
		return
	_pending = true
	rebuild.call_deferred()


## Redraws every standing structure's shadow (a destroyed one's from its ruins) and every forest tree's: baked masks for
## the sprites, ellipses for trees, blobs for lamps and tiny props, hulls for the rest.
func rebuild() -> void:
	_pending = false
	rebuilds += 1
	if not is_instance_valid(env):
		return
	_polys.clear()
	_sil.clear()
	_tex_of.clear()
	_mask_of.clear()
	silhouette_count = 0
	tree_count = 0
	var pts := PackedVector2Array()
	var polys: Array = []
	var leafy: Array = []
	var town_leafy: Array = []
	for s in env.structures():
		if not is_instance_valid(s) or not casts(s):
			continue
		var poly := _foot_shape(s)
		if poly.is_empty():
			if tree_shade != null and not s.destroyed and s.sprite is Dictionary and _bare_orchard(String((s.sprite as Dictionary).get("name", ""))):
				town_leafy.append_array(_orchard_trees(s.sprite.anchor, s.footprint.end))
				continue
			if _add_structure_mask(s):
				continue
			var h := s.max_height * RUIN_FACTOR if s.destroyed else s.max_height
			poly = cast_polygon(diamond_of(s.footprint), h, SHEAR)
		_polys[s.get_instance_id()] = poly
		if tree_shade != null and s.kind == Structure.Kind.TREE and s.sprite is Dictionary and not (s.sprite as Dictionary).is_empty():
			var size: Vector2 = s.sprite.size
			town_leafy.append([Iso.ground_to_screen(s.footprint.get_center()), size.x * (0.3 if s.destroyed else 0.86),
				size.y * (0.2 if s.destroyed else 0.95), "pine" in String(s.sprite.get("name", "")), s.get_instance_id() % 1009])
			continue
		_append_poly(pts, polys, poly)
	# Clear before the points shrink: a stale index list must never outlive its points.
	_struct_poly.polygons = []
	_struct_poly.polygon = pts
	_struct_poly.polygons = polys
	var tpts := PackedVector2Array()
	var tpolys: Array = []
	for d in trees:
		var crown := _tree_crown(d)
		if crown <= 0.0:
			continue
		tree_count += 1
		if tree_shade != null:
			var tr := DecorSprites.tree_set(d.kind, d.seed, (d.size as Vector2).x)
			var high: float = (tr.get("src", Rect2(Vector2.ZERO, tr.size)) as Rect2).size.y
			leafy.append([Iso.ground_to_screen(d.at as Vector2), crown * 1.06, high * 0.95, d.kind == Decor.Kind.PINE, int(d.seed)])
			continue
		_append_poly(tpts, tpolys, tree_ellipse(Iso.ground_to_screen(d.at as Vector2), crown))
	tree_poly.polygons = []
	tree_poly.polygon = tpts
	tree_poly.polygons = tpolys
	if tree_shade != null:
		tree_shade.trees = leafy
		tree_shade.queue_redraw()
		town_tree_shade.trees = town_leafy
		town_tree_shade.queue_redraw()
	_add_decor_masks()
	if is_instance_valid(_look_props):
		add_look_props(_look_props)
	_add_far()
	silhouettes.queue_redraw()


static func _append_poly(pts: PackedVector2Array, polys: Array, poly: PackedVector2Array) -> void:
	var idx := PackedInt32Array()
	for p in poly:
		idx.append(pts.size())
		pts.append(p)
	polys.append(idx)


## A tree's ellipse, a lamp's or a tiny prop's foot blob (screen px), or empty for a structure that casts a mask or a
## hull. A felled tree casts a small one.
func _foot_shape(s: Structure) -> PackedVector2Array:
	var foot := Iso.ground_to_screen(s.footprint.get_center())
	if s.kind == Structure.Kind.TREE:
		var w := 40.0
		if s.sprite is Dictionary and not (s.sprite as Dictionary).is_empty():
			w = (s.sprite.size as Vector2).x * 0.8
		if s.destroyed:
			w *= 0.3
		return tree_ellipse(foot, w)
	if s.kind == Structure.Kind.TORCH or s.footprint.get_area() < TINY_AREA:
		return ellipse(foot + Vector2(BLOB_RX * 0.4, BLOB_RX * 0.2), BLOB_RX, BLOB_RX * ELLIPSE_FLAT, 8)
	return PackedVector2Array()


## A forest tree's crown width (px): its sprite's (DecorSprites.tree_set), 0 without one.
static func _tree_crown(d: Dictionary) -> float:
	var tr := DecorSprites.tree_set(d.kind, d.seed, (d.size as Vector2).x)
	if tr.is_empty() or tr.get("tex") == null:
		return 0.0
	var src: Rect2 = tr.get("src", Rect2(Vector2.ZERO, tr.size))
	return src.size.x * 0.8


## A structure's mask, baked from the still it shows (its ruins once destroyed), placed by its sprite's anchor on its
## footprint's front corner; false for one without a sprite.
func _add_structure_mask(s: Structure) -> bool:
	if not (s.sprite is Dictionary) or (s.sprite as Dictionary).is_empty():
		return false
	var art: Dictionary = s.sprite
	var stills: Dictionary = art.get("stills", {})
	var st := &"intact"
	if s.destroyed:
		st = &"ruins"
	elif s.sprite_state() == &"damaged":
		st = &"damaged"
	var tex: Texture2D = stills.get(st, stills.get(&"intact"))
	if tex == null:
		return false
	var mask := mask_for(tex, art)
	if mask.is_empty():
		return false
	var mirror := bool(art.get("mirror", false))
	var size: Vector2 = art.size
	var anchor: Vector2 = art.anchor
	var msize: Vector2 = mask.size
	var src := Rect2(Vector2.ZERO, msize)
	var region: Rect2 = art.get("region", Rect2())
	if mirror:
		anchor.x = size.x - anchor.x
		if region.has_area():
			region.position.x = size.x - region.end.x
	if region.has_area() and mask.has("run"):
		var at := Iso.ground_to_screen(s.footprint.end) - Vector2(MASK_PAD, MASK_PAD) - anchor
		var parts := strip_quads(mask.run, region.position.x, region.end.x, size.y, TownHour.sun_fall())
		for part in parts:
			_add_shape(mask.tex, part, Transform2D(0.0, at) * part)
		silhouette_count += 1
		_polys[s.get_instance_id()] = Transform2D(0.0, at) * PackedVector2Array([parts[0][0], parts[0][1], parts[0][2], parts[1][2], parts[1][3], parts[0][3]])
		_tex_of[s.get_instance_id()] = tex
		_mask_of[s.get_instance_id()] = mask.tex
		return true
	var quad := mask_quad(src, anchor, Iso.ground_to_screen(s.footprint.end))
	_add_quad(mask.tex, src, quad)
	_polys[s.get_instance_id()] = quad
	_tex_of[s.get_instance_id()] = tex
	_mask_of[s.get_instance_id()] = mask.tex
	return true


## Every standing decor piece of DECOR_CASTS (a pile's parts each) casts its sprite's mask, placed and scaled as the
## piece draws (Decor._draw(), DecorSprites.paint()). Fallen pieces and stand-ins cast none.
func _add_decor_masks() -> void:
	decor_count = 0
	for dec in env.decor():
		if not is_instance_valid(dec) or dec.down or dec.sprite_only:
			continue
		var sc := ArtTuning.scale(dec.tuning_key()) * dec.scale_mul
		var origin := Iso.ground_to_screen(dec.at)
		if dec.kind == Decor.Kind.PILE:
			for p: Dictionary in dec.parts:
				_add_decor_piece(p.kind, p.at, p.size, p.seed, origin, sc)
		else:
			_add_decor_piece(dec.kind, dec.at, dec.size, dec.seed_value, origin, sc)


func _add_decor_piece(kind: int, at: Vector2, size: Vector2, seed_value: int, origin: Vector2, sc: float) -> void:
	if not kind in DECOR_CASTS:
		return
	var n := DecorSprites.name_for(kind, seed_value, size, at)
	if n == "":
		return
	var d := DecorSprites.decor_set(n)
	if d.is_empty():
		return
	var flip := DecorSprites.flipped(kind, seed_value)
	var mask := decor_mask(n, d, flip)
	if mask.is_empty():
		return
	var anchor: Vector2 = d.anchor
	if flip:
		anchor.x = (d.size as Vector2).x - anchor.x
	var src := Rect2(Vector2.ZERO, mask.size)
	var feet: Array[Vector2] = []
	if kind in DecorSprites.RUNS and float(d.segment) > 0.0:
		# A bench run's tiles, as DecorSprites.paint() lays them.
		var length := size.length()
		if length <= 0.0:
			return
		var dir := size / length
		var start := at
		if (dir.x < 0.0) if absf(dir.x) >= absf(dir.y) else (dir.y < 0.0):
			start = at + size
			dir = -dir
		for i in ceili(length / float(d.segment) - 0.001):
			feet.append(Iso.ground_to_screen(start + dir * float(d.segment) * float(i)))
	else:
		feet.append(Iso.ground_to_screen(at))
	for g in feet:
		var base := origin + (g - origin) * sc
		var quad := mask_quad(src, anchor, base)
		if sc != 1.0:
			for i in quad.size():
				quad[i] = base + (quad[i] - base) * sc
		_add_quad(mask.tex, src, quad)
		decor_count += 1


## The look's own street lamps and house lanterns (TownLookDecor, built after this layer: Town calls this once it is)
## cast their posts' masks as decor does. Wall torches stand on walls and cast none. Static: they never fall.
func add_look_props(ld: TownLookDecor) -> void:
	var atlas := TownLookDecor.atlas()
	var img := atlas.get_image() if atlas != null else null
	if img == null:
		return
	for p: Dictionary in ld.props:
		if not TownLookDecor.SPRITES.has(p.prop) or float(p.lift) > 0.0 or TownLookDecor.hung(p) != "":  # (a lantern on a wall has no foot)
			continue
		var sp := TownLookDecor.sprite_of(p.prop)
		var key := "look_prop_%d|%s" % [int(p.prop), TownHour.sun_fall()]
		if not _decor_masks.has(key):
			var piece := img.get_region(Rect2i(Vector2i(sp.at), Vector2i(sp.size)))
			piece.convert(Image.FORMAT_RGBA8)
			var drawn := (sp.get("drawn", Vector2(sp.size)) as Vector2).round()
			piece.resize(int(drawn.x), int(drawn.y), Image.INTERPOLATE_NEAREST)
			var fp := Vector2.ONE * (3.0 / float(Iso.CELL_W))
			var m := bake_mask(piece, sp.anchor, fp, Vector2.ZERO, false, TownHour.sun_fall())
			_decor_masks[key] = {"tex": ImageTexture.create_from_image(m), "size": Vector2(m.get_size())}
		var mask: Dictionary = _decor_masks[key]
		var src := Rect2(Vector2.ZERO, mask.size)
		_add_quad(mask.tex, src, mask_quad(src, sp.anchor, Iso.ground_to_screen(p.at).round()))
		decor_count += 1
	_look_props = ld
	silhouettes.queue_redraw()


## The farms past the map's edge (FarFarms.pieces()), which are no structures, cast their masks as buildings do.
func add_far(pieces: Array[Dictionary]) -> void:
	_far = pieces
	_add_far()
	silhouettes.queue_redraw()


func _add_far() -> void:
	for p in _far:
		if p.flat:
			continue
		var r: Rect2 = p.rect
		if town_tree_shade != null and _bare_orchard(p.set):
			town_tree_shade.trees.append_array(_orchard_trees(p.anchor, r.end))
			town_tree_shade.queue_redraw()
			continue
		var mask := mask_for(p.tex, {"footprint": r.size, "anchor": p.anchor, "name": p.set})
		if not mask.is_empty():
			var src := Rect2(Vector2.ZERO, mask.size)
			_add_quad(mask.tex, src, mask_quad(src, p.anchor, Iso.ground_to_screen(r.end).round()))


## A winter's orchard (TownSeason) is four bare trees: each has a tree's thin shadow, where a mask would darken the whole plot.
static func _bare_orchard(n: String) -> bool:
	return n == "gpt_orchard" and TownSeason.bare(n)


static func _orchard_trees(anchor: Vector2, front: Vector2) -> Array:
	var out: Array = []
	for i in ORCHARD_FEET.size():
		var foot := Iso.ground_to_screen(front).round() - anchor + ORCHARD_FEET[i]
		out.append([foot, ORCHARD_TREE.x * 0.86, ORCHARD_TREE.y * 0.95, false, posmod(int(foot.x) * 7 + int(foot.y) * 13 + i, 1009)])
	return out


## The shadow mask of decor set `n` (`d`, DecorSprites.decor_set(); its first frame, flipped when the piece is), baked
## as a building's with a square footprint DECOR_FP of its width across, front corner on its anchor. Cached.
static func decor_mask(n: String, d: Dictionary, flip: bool) -> Dictionary:
	var key := "%s|%s|%s" % [n, flip, TownHour.sun_fall()]
	if _decor_masks.has(key):
		return _decor_masks[key]
	var tex: Texture2D = d.tex
	var img := tex.get_image() if tex != null else null
	if img == null:
		_decor_masks[key] = {}
		return {}
	if img.is_compressed():
		img.decompress()
	img = img.get_region(Rect2i(d.get("src", Rect2(Vector2.ZERO, d.px))))
	img.convert(Image.FORMAT_RGBA8)
	if not (d.size as Vector2).is_equal_approx(d.px) and not d.has("src"):  # finer pixels: the shadow is of the size it is drawn
		var to := (d.size as Vector2).round().max(Vector2.ONE)
		img.resize(int(to.x), int(to.y), Image.INTERPOLATE_NEAREST)
	var anchor: Vector2 = d.anchor
	if flip:
		img.flip_x()
		anchor.x = img.get_width() - anchor.x
	var fp := Vector2.ONE * (float(img.get_width()) * DECOR_FP / float(Iso.CELL_W))
	var m := bake_mask(img, anchor, fp, Vector2.ZERO, false, TownHour.sun_fall())
	var out := {"tex": ImageTexture.create_from_image(m), "size": Vector2(m.get_size())}
	_decor_masks[key] = out
	return out


func _add_quad(tex: Texture2D, src: Rect2, quad: PackedVector2Array) -> void:
	_add_shape(tex, PackedVector2Array(_corners(src)), quad)
	silhouette_count += 1


## The four points `from` of a mask (px), laid on the screen points `quad`.
func _add_shape(tex: Texture2D, from: PackedVector2Array, quad: PackedVector2Array) -> void:
	var key := tex.get_rid()
	if not _sil.has(key):
		_sil[key] = {"tex": tex, "pts": PackedVector2Array(), "uvs": PackedVector2Array()}
	var g: Dictionary = _sil[key]
	var size := Vector2(tex.get_size())
	var pts: PackedVector2Array = g.pts
	var uvs: PackedVector2Array = g.uvs
	pts.append_array(quad)
	for c in from:
		uvs.append(c / size)
	g.pts = pts
	g.uvs = uvs


## Every mask quad of `quads`, one triangle array per texture (one draw each).
static func paint_silhouettes(c: CanvasItem, quads: Dictionary) -> void:
	for key in quads:
		var g: Dictionary = quads[key]
		var pts: PackedVector2Array = g.pts
		var idx := PackedInt32Array()
		for q in pts.size() / 4:
			var o := q * 4
			idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		var cols := PackedColorArray()
		cols.resize(pts.size())
		cols.fill(Color.WHITE)
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, cols, g.uvs, PackedInt32Array(),
			PackedFloat32Array(), (g.tex as Texture2D).get_rid())


## How many mask textures are drawn (one draw call each).
func silhouette_textures() -> int:
	return _sil.size()


## The shadow polygon of a structure (empty if it casts none): its hull, its mask's quad, or its ellipse or blob.
func polygon_of(s: Structure) -> PackedVector2Array:
	return _polys.get(s.get_instance_id(), PackedVector2Array())


func has_shadow(s: Structure) -> bool:
	return _polys.has(s.get_instance_id())


func polygon_count() -> int:
	return _polys.size()


## The still a structure's mask is baked from, or null (no mask: a hull, a blob, or none).
func shadow_texture(s: Structure) -> Texture2D:
	return _tex_of.get(s.get_instance_id())


## A structure's baked mask texture, or null.
func mask_texture(s: Structure) -> Texture2D:
	return _mask_of.get(s.get_instance_id())
