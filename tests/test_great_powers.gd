extends RefCounted
## The great powers up close (docs/superpowers/specs/2026-12-29-great-powers.md): the night leaves white-hot light white and
## nothing else, every beam stands on a round foot, the wave's splash draws as many dice as the spikes it replaced, and the
## Pale Serpent's body sheet holds a length of body for every way it can lie.


const TsunamiFx := preload("res://src/fx/set2/tsunami_breaker.gd")


static func run(t) -> void:
	_glare(t)
	_feet(t)
	_dice(t)
	_body(t)
	_noise(t)


static func _glare(t) -> void:
	var night := TownLook.grade(Town.Look.NIGHT)
	var kept := func(c: Color) -> float:
		var g := TownGrade.grade_pixel(c, night)
		return (g.r + g.g + g.b) / (c.r + c.g + c.b)
	for row: Array in [["fire", FxParts.FIRE], ["ion", FxParts.ION], ["laser", FxParts.LASER], ["void", FxParts.VOID], ["storm", Set2Parts.STORM]]:
		var hot: Color = row[1][row[1].size() - 1]
		t.check(kept.call(hot) > 0.88, "the heart of a beam of %s stays white-hot at night (%.2f of its light)" % [row[0], kept.call(hot)])
	# By day too, and bright fire beside a white heart stays fire (around: how bright it is round the pixel).
	var day := TownLook.grade(Town.Look.DAY)
	for c: Color in [Color(1.0, 0.98, 0.86), Color(1.0, 0.87, 0.50), Color(1.0, 0.73, 0.26)]:
		var g := TownGrade.grade_pixel(c, day, 0.97)
		t.check((g.r + g.g + g.b) / (c.r + c.g + c.b) > 0.85, "fire of %s keeps its light by day beside a white heart (%s)" % [c, g])
	var cloth := Color(1.0, 0.80, 0.45)
	var plain := day.duplicate()
	plain["keep_glare"] = 0.0
	t.check(TownGrade.grade_pixel(cloth, day, 0.55).is_equal_approx(TownGrade.grade_pixel(cloth, plain, 0.55)), "market cloth in the sun is graded as it was")
	for row: Array in [["foam", Set2Parts.FOAM_LIFE[0]], ["a feather", PaleSerpentFx.FEATHER], ["lit plaster", Color(0.94, 0.90, 0.80)],
			["white linen", Color(0.96, 0.95, 0.92)], ["pale limestone", Color(0.90, 0.87, 0.80)]]:
		t.check(kept.call(row[1]) < 0.72, "%s takes the moonlight (%.2f of its light)" % [row[0], kept.call(row[1])])


static func _feet(t) -> void:
	var fx := FxTimeline.new()
	var parent := Node2D.new()
	var beam := FxParts.beam(fx, parent, Vector2(40, 60), 24.0, 420.0)
	var low := beam.size.y * (1.0 - beam.anchor.y)
	t.check(is_equal_approx(low, 6.0) and is_equal_approx(beam.size.y * beam.anchor.y, 420.0), "a beam reaches its height above the point and the ellipse's near arc below it (%.1f px)" % low)
	t.check(is_equal_approx(float(beam.mat.get_shader_parameter("foot")) * beam.size.y, low), "its round foot is that arc")
	parent.free()
	fx.free()


static func _dice(t) -> void:
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 11
	b.seed = 11
	var splash := TsunamiFx.SplashBurst.new().throw_up(a, 16, 200.0)
	for i in 16:
		b.randf()
		b.randf_range(-0.08, 0.08)
		b.randf_range(0.45, 1.0)
		b.randf_range(-70.0, 70.0)
		b.randf_range(5.0, 11.0)
		b.randf()
	t.check(a.state == b.state, "a splash takes from the dice what its spikes took")
	splash.free()


static func _body(t) -> void:
	var tex: Texture2D = PaleSerpentFx.BODY
	var rows := PaleSerpentFx.BODY_R_MAX - PaleSerpentFx.BODY_R_MIN + 1
	var cell := PaleSerpentFx.BODY_CELL
	t.check(tex.get_size() == Vector2(PaleSerpentFx.BODY_WAYS * cell, rows * cell), "the body sheet: %d ways by %d sizes (%s)" % [PaleSerpentFx.BODY_WAYS, rows, tex.get_size()])
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var thin := 0
	for row in rows:
		var r := PaleSerpentFx.BODY_R_MAX - row
		for way in PaleSerpentFx.BODY_WAYS:
			var mid := Vector2i(way * cell + cell / 2, row * cell + cell / 2)
			# Solid out to its half width every way from the middle, less the pixel of its edge.
			for k in 12:
				var p := mid + Vector2i((Vector2.from_angle(TAU * k / 12.0) * (r - 1.5)).round())
				if img.get_pixelv(p).a < 1.0:
					thin += 1
	t.check(thin == 0, "every length of body is solid to its half width (%d holes)" % thin)


## The shared noise takes its corners from whole numbers. With a hash of real numbers the graphics card worked one corner out
## two ways, and fire that pours fast showed hard lines straight across it.
static func _noise(t) -> void:
	var code := FileAccess.get_file_as_string("res://shaders/common.gdshaderinc")
	for part: String in ["float vnoise(", "vec2 hash22c("]:
		var from := code.find(part)
		var body := code.substr(from, code.find("\n}", from) - from)
		t.check(from >= 0 and body.contains("lattice(") and not body.contains("hash21(") and not body.contains("sin("),
			"%s...) takes its cells from lattice()" % part)
