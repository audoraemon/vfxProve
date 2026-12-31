extends RefCounted
## The War Field art's town plate (Crusade War 3 Task 10, spec 4.3): on the gatehouse lintel, inside the gate's picture and clear of every rider in the lane.


static func run(t) -> void:
	_plate(t)


static func _plate(t) -> void:
	var r := WarFieldArt.plate_rect()
	t.check(WarFieldArt.PLATE_SIZE == Vector2(53.0, 10.0) and r.size == Vector2(53.0, 36.5), "the plate is 53 x 10 and rises with the gatehouse (%s)" % r.size)
	var node := Iso.ground_to_screen(Vector2(WarField.WALL.position.x, -3.0))
	var gate := Rect2(WarCurtain.gate_at() - node - WarFieldAtlas.anchor("curtain_gate"), WarFieldAtlas.rect("curtain_gate").size)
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
	# The wall walk's figures stand drawn deck_h up (16 x 24 px, feet at the slot): the plate covers none of them.
	var covered := 0
	for g: Vector2 in WarWallWalk.slots():
		var feet := Iso.ground_to_screen(g) - node + Vector2(0.0, -WarWallWalk.deck_h(g.y))
		if r.intersects(Rect2(feet + Vector2(-8.0, -24.0), Vector2(16.0, 24.0))):
			covered += 1
	t.check(covered == 0, "the plate overlaps no wall-walk slot's drawn figure (%d of 32)" % covered)
