extends RefCounted
## The War Field art's town plate (Crusade War 3 Task 10, spec 4.3): on the gatehouse lintel, inside the gate's picture and clear of every rider in the lane.


static func run(t) -> void:
	_plate(t)


static func _plate(t) -> void:
	var r := WarFieldArt.plate_rect()
	t.check(WarFieldArt.PLATE_LIFT == 30.0 and r.size == Vector2(76.0, 14.0), "the plate is 76 x 14 and stands %d px up" % int(WarFieldArt.PLATE_LIFT))
	# The gate's picture is mirrored: its foot (the anchor) sits at the wall's front x, half a segment south of the gate node's own point.
	var node := Iso.ground_to_screen(Vector2(WarField.WALL.position.x, -3.0))
	var foot := Iso.ground_to_screen(Vector2(WarFieldArt.WALL_FRONT_X, WarFieldArt.SEG * 0.5)) - node
	var src := WarFieldAtlas.rect("citadel_gate")
	var anchor := WarFieldAtlas.anchor("citadel_gate")
	var gate := Rect2(foot + Vector2(-(src.size.x - anchor.x), -anchor.y), src.size)
	t.check(gate.encloses(r), "the plate lies on the gatehouse (inside the gate's picture): plate %s, gate %s" % [r, gate])
	var lane_hit := 0
	var y := -16.0
	while y <= 16.0:
		if absf(y) >= 9.0:
			var at := Iso.ground_to_screen(Vector2(29.4, y)) - node
			if r.intersects(Rect2(at + Vector2(-12.0, -24.0), Vector2(24.0, 24.0))):
				lane_hit += 1
		y += 0.5
	t.check(lane_hit == 0, "no rider in the lane (y -16 to -9 and 9 to 16 at x 29.4, 24 px tall) overlaps the plate (%d points)" % lane_hit)
