extends RefCounted
## Air and light without the marks of how they are made (CleanAir): docs/superpowers/specs/2026-12-29-clean-air-and-light.md.


static func run(t) -> void:
	var look: int = TownLook.active
	var hour: int = TownHour.active
	var warm := CleanAir.POST
	# The wood of a lit post, as the grade meets it: TownGrade saves a pixel as a flame from this red up.
	var img := (load("res://assets/pixellab/buildings/street_lamp_wood/intact.png") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var hot := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.r * warm.r > 0.75 and (c.r * warm.r - c.b * warm.b) > 0.4:
				hot += 1
	t.check(hot == 0, "no wood of a lit post is bright enough to pass for a flame (%d px are)" % hot)
	for row: Array in [[Town.Look.DAY, TownHour.NOON, true], [Town.Look.DAY, TownHour.EVENING, false], [Town.Look.DAY, TownHour.DAWN, false], [Town.Look.NIGHT, TownHour.NOON, false]]:
		TownLook.active = row[0]
		TownHour.active = row[1]
		t.check(CleanAir.noon() == row[2], "torches burn %s in look %d, hour %d" % ["low" if row[2] else "high", row[0], row[1]])
	TownLook.active = Town.Look.DAY
	TownHour.active = TownHour.NOON
	t.check(TownMist.mist_colour(Town.Look.DAY).a < 0.4 and is_equal_approx(float(TownLook.atmosphere(Town.Look.DAY).beam), CleanAir.NOON_BEAM), "the haze and the beams are thin at noon")
	TownHour.active = TownHour.DAWN
	t.check(TownMist.mist_colour(Town.Look.DAY).a > 0.5 and float(TownLook.atmosphere(Town.Look.DAY).beam) > CleanAir.NOON_BEAM, "a dawn keeps its own")
	var high := _reach(Structure.WALL_TORCH, Structure.WALL_TORCH_SIZE, 0)
	var low := _reach(Structure.WALL_TORCH_LOW, Structure.WALL_TORCH_SIZE, 0)
	t.check(low >= 2 and low * 2 <= high, "the low flame is at most half as high (%d of %d px)" % [low, high])
	t.check(_reach(Structure.BOWL_FLAME, Structure.BOWL_FLAME_SIZE, 1) * 2 <= _reach(Structure.BOWL_FLAME, Structure.BOWL_FLAME_SIZE, 0), "and so is the bowl's")
	TownLook.active = look
	TownHour.active = hour


## How many rows of a strip's first frame hold flame.
static func _reach(tex: Texture2D, size: Vector2, row: int) -> int:
	var img := tex.get_image()
	var n := 0
	for y in int(size.y):
		for x in int(size.x):
			var c := img.get_pixel(x, y + row * int(size.y))
			if c.a > 0.9 and c.r > 0.9:
				n += 1
				break
	return n
