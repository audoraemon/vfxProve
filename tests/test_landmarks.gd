extends RefCounted
## The landmarks modelled in stone (docs/superpowers/specs/2026-12-28-landmarks-redrawn.md, tools/dev/landmarks): each set's pictures fit its
## frame and stand on its anchor, the wall's strip joins piece to piece, the lamps sit in the painted fires, the face maps tell the sides.

const SETS := ["citadel_keep", "citadel_tower", "citadel_gate", "citadel_wall", "citadel_wall_side", "town_gate", "town_tower", "town_tower_s",
	"town_tower_e", "town_tower_s_hi", "town_tower_e_hi", "town_tower_corner", "town_tower_corner_s", "town_tower_corner_e", "town_tower_corner_e_s"]
const STRIPS := ["town_wall", "town_postern"]
const FALLS := 9
## One period of the wall's strip in px: 1.5 ground units, so 48 across and 24 down.
const STEP := Vector2i(48, 24)


static func run(t) -> void:
	for n: String in SETS:
		_stands(t, n)
		_fires(t, n)
		_sides(t, n)
	for n: String in STRIPS:
		for still: String in ["intact", "damaged", "ruins"]:
			_joins(t, n, still)


static func _still(n: String, still: String) -> Image:
	return (load("res://assets/pixellab/buildings/%s/%s.png" % [n, still]) as Texture2D).get_image()


static func _solid(img: Image, p: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, img.get_size()).has_point(p) and img.get_pixelv(p).a > 0.5


## Every still is one frame, whole strips are whole frames, and the front corner's stones meet the ground at the anchor.
static func _stands(t, n: String) -> void:
	var s := SpriteArt.sprite(n)
	var size := Vector2i(s.size)
	var foot := Vector2i(s.anchor)
	for still: String in ["intact", "damaged", "ruins"]:
		var img := _still(n, still)
		var stands := false
		for dy in range(-5, 3):
			stands = stands or _solid(img, foot + Vector2i(0, dy))
		t.check(img.get_size() == size and stands, "%s %s fills its frame and stands on its anchor" % [n, still])
	if int(s.frames) > 1:
		t.check(_still(n, "idle").get_size() == Vector2i(size.x * int(s.frames), size.y), "%s's idle strip has its %d frames" % [n, s.frames])
	if n.begins_with("citadel"):
		t.check(_still(n, "collapse").get_size() == Vector2i(size.x * FALLS, size.y), "%s falls in %d frames" % [n, FALLS])


## TownRelief lights the stones round a painted fire: the fire has to be there, in every frame.
static func _fires(t, n: String) -> void:
	var key := "town_tower_corner" if n.begins_with("town_tower_corner") else ("town_tower" if n.begins_with("town_tower") else n)
	var s := SpriteArt.sprite(n)
	for f: Array in TownRelief.PAINTED.get(key, []):
		var img := _still(n, "idle")
		var cold := 0
		for i in int(s.frames):
			var burns := false
			for dy in range(-4, 5):
				for dx in range(-3, 4):
					var c := img.get_pixelv(Vector2i(f[0]) + Vector2i(i * int(s.size.x) + dx, dy))
					burns = burns or (c.a > 0.5 and c.r > 0.8 and c.r - c.b > 0.35)
			cold += 0 if burns else 1
		t.check(cold == 0, "%s's lamp at %s lies in its painted fire (%d frames without)" % [n, f[0], cold])


## The face map says which stones look left, right and up, all over the building and nowhere else.
static func _sides(t, n: String) -> void:
	var face := TownRelief.face_of(n).get_image()
	var art := _still(n, "intact")
	var kinds := {255: 0, 230: 0, 205: 0}
	var bare := 0
	for y in face.get_height():
		for x in face.get_width():
			var k := int(round(face.get_pixel(x, y).a * 255.0))
			if k in kinds:
				kinds[k] += 1
			if k > 0 and art.get_pixel(x, y).a < 0.5:
				bare += 1
	t.check(kinds[255] > 300 and kinds[230] > 300 and kinds[205] > 300 and bare == 0,
		"%s's face map has a left side, a right side and a top, on its stones only (%s, %d off)" % [n, kinds, bare])


## A run of wall is cut from the strip anywhere along its period: the picture has to repeat, or a run shows a jog.
static func _joins(t, n: String, still: String) -> void:
	var img := _still(n, still)
	var s := SpriteArt.sprite(n)
	var x0 := int(ceilf(s.anchor.x - 32.0 * s.footprint.x))
	var off := 0
	var all := 0
	for x in range(x0, img.get_width() - STEP.x):
		for y in range(0, img.get_height() - STEP.y):
			var a := img.get_pixel(x, y)
			var b := img.get_pixel(x + STEP.x, y + STEP.y)
			if a.a > 0.5 or b.a > 0.5:
				all += 1
				off += 1 if (a.a > 0.5) != (b.a > 0.5) or absf(a.get_luminance() - b.get_luminance()) > 0.12 else 0
	t.check(all > 1000 and off < all / 50, "%s %s repeats every %d px (%d of %d px differ)" % [n, still, STEP.x, off, all])
