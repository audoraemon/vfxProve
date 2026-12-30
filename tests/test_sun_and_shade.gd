extends RefCounted
## Sun and shade by day, people out of the dark by night (docs/superpowers/specs/2026-12-28-sun-and-shade.md): which look has what, and that
## the switches give the old look back. (What it looks like: tools/dev/real_light/shots.gd.)


static func run(t) -> void:
	var look: int = TownLook.active
	_day(t)
	_cathedral(t)
	_night(t)
	_figures(t)
	TownLook.active = look
	TownLook.sun_enabled = true
	Moonlit.enabled = true


static func _day(t) -> void:
	TownLook.sun_enabled = true
	t.check(float(TownLook.sprite_params(Town.Look.DAY).get("sun_amt", 0.0)) == 1.0, "DAY's walls take the sun by the way they face")
	t.check(not TownLook.sprite_params(Town.Look.NIGHT).has("sun_amt") and TownLook.sprite_params(Town.Look.CURRENT).is_empty(),
		"no sun at NIGHT or in CURRENT")
	var on := TownLook.grade(Town.Look.DAY)
	var shade := TownLook.shadow_colour(Town.Look.DAY)
	TownLook.sun_enabled = false
	var off := TownLook.grade(Town.Look.DAY)
	var dark := Color(0.2, 0.2, 0.2)
	var with_sun := TownGrade.grade_pixel(dark, on)
	var without := TownGrade.grade_pixel(dark, off)
	t.check(with_sun.b - with_sun.r > without.b - without.r + 0.01, "DAY's shade is bluer (%s, before %s)" % [str(with_sun), str(without)])
	t.check(shade.b - shade.r > TownLook.shadow_colour(Town.Look.DAY).b - TownLook.shadow_colour(Town.Look.DAY).r, "and so are its shadows")
	t.check(off.warm == Vector3(1.04, 1.01, 0.96) and off.cool == Vector3(0.94, 0.97, 1.04) and off.shoulder == 0.30 and off.contrast == 1.05,
		"--sun=off is the day as it was")
	t.check(float(TownLook.sprite_params(Town.Look.DAY).get("sun_amt", 1.0)) == 0.0, "and leaves the walls as painted")
	TownLook.sun_enabled = true
	for i in 4:
		var c: Color = GroundSkin.COBBLE_GREY[i]
		var was: Color = TownFloor.COBBLE[i]
		t.check(c.r - c.b < 0.5 * (was.r - was.b), "cobble %d is grey, not tan" % i)
	var src := FileAccess.get_file_as_string("res://src/environment/art/structure_sprite.gdshader")
	t.check(src.contains("const float SUN_PALE = 0.4;"), "pale stone takes less of the tint than wood and tile")
	t.check(src.contains("uniform float sun_amt = 0.0;") and src.contains("if (sun_amt > 0.0 && use_face && !white)"), "off by default in the building shader, and never on snow")


static func _night(t) -> void:
	Moonlit.enabled = true
	var on := TownLook.light_mix(Town.Look.NIGHT)
	Moonlit.enabled = false
	var off := TownLook.light_mix(Town.Look.NIGHT)
	t.check(on.light_floor < off.light_floor and on.light_mono < off.light_mono, "NIGHT's lamplight leaves dark outlines dark and clothes their colour")
	t.check(off.light_floor == 0.14 and off.light_mono == 0.55 and off.light_replace == 0.92, "--moonlit=off is the lamplight as it was")
	Moonlit.enabled = true
	t.check(TownLook.light_mix(Town.Look.DAY).is_empty(), "DAY has no lamplight")


static func _figures(t) -> void:
	TownLook.active = Town.Look.NIGHT
	var a := Node2D.new()
	Moonlit.wear(a)
	t.check(a.material == Moonlit.material(), "a figure in a NIGHT town is lifted out of the dark")
	var b := Node2D.new()
	Moonlit.wear(b)
	t.check(b.material == a.material, "everybody wears one material: a crowd stays one batch")
	var own := ShaderMaterial.new()
	b.material = own
	Moonlit.wear(b)
	t.check(b.material == own, "a figure with a material of its own keeps it")
	b.material = null
	for look: int in [Town.Look.DAY, Town.Look.CURRENT]:
		TownLook.active = look
		Moonlit.wear(b)
		t.check(b.material == null, "none in look %d" % look)
	TownLook.active = Town.Look.NIGHT
	var beast := Animal.new()
	t.check(beast.material == Moonlit.material(), "animals too")
	beast.free()
	a.free()
	b.free()

## The cathedral has no one front corner: its map tells the faces apart by hand (tools/dev/small_decor/sunlit_cathedral.py), and the
## sun makes its own side the lighter. (Split at one line, a strip of the long side was lit like the front.)
static func _cathedral(t) -> void:
	var faces := (load("res://assets/pixellab/faces/cathedral.png") as Texture2D).get_image()
	var art := (load("res://assets/pixellab/buildings/cathedral/intact.png") as Texture2D).get_image()
	for p: Vector2i in [Vector2i(103, 40), Vector2i(84, 160), Vector2i(122, 210)]:
		t.check(faces.get_pixelv(p).a8 == 255, "the cathedral's front faces the sun at %s" % p)
	for p: Vector2i in [Vector2i(116, 45), Vector2i(130, 135), Vector2i(145, 135), Vector2i(290, 145)]:
		t.check(faces.get_pixelv(p).a8 == 230, "its long side does not at %s" % p)
	var sum := {255: 0.0, 230: 0.0}
	var count := {255: 0, 230: 0}
	for y in range(30, 50):
		for x in range(98, 119):
			var kind := faces.get_pixel(x, y).a8
			if sum.has(kind) and art.get_pixel(x, y).a > 0.5:
				sum[kind] += art.get_pixel(x, y).get_luminance()
				count[kind] += 1
	var lit: float = sum[255] / count[255] * Color(1.09, 1.02, 0.90).get_luminance()  # SUN_WARM, SUN_COOL in structure_sprite.gdshader
	var shaded: float = sum[230] / count[230] * Color(0.73, 0.86, 1.03).get_luminance()
	t.check(lit > shaded * 1.05, "in the sun the spire is lighter on the sun's side (%.2f, %.2f)" % [lit, shaded])
