extends RefCounted
## Passage's pictures only look. A rank of a battle wakes when a power reaches for it (EnemyField.in_radius()), so a picture drawn many times a second must ask in a way that
## wakes nobody: Skylift's figures of light (before the take) and the people upside down in Mirrorfold's glass.


## A stand-in for a block of ranks standing everywhere: counts how often somebody wakes it.
class Ranks extends RefCounted:
	var woken := 0

	func bounds() -> Rect2:
		return Rect2(-50, -50, 100, 100)

	func wake_in_radius(_at: Vector2, _r: float) -> int:
		woken += 1
		return 1


static func run(t) -> void:
	var ranks := Ranks.new()
	var field := EnemyField.new()
	field.rank_hosts = [ranks]
	field.in_radius(Vector2.ZERO, 2.0)
	t.check(ranks.woken == 1, "the stand-in ranks wake when a power reaches for them")
	ranks.woken = 0

	var ctx := FxContext.new()
	ctx.field = field
	var lift := SkyliftFx.new()
	lift.ctx = ctx
	var lit := SkyliftFx.Lit.new()
	lit.fx = lift
	var glass := MirrorImages.new().setup(lift, Vector2(-3, 0), Vector2(1, 0), 6.0, 0.7)
	var drawn := {"lit": 0, "glass": 0}
	lit.draw.connect(func() -> void: drawn.lit += 1)
	glass._folk.draw.connect(func() -> void: drawn.glass += 1)
	t.root.add_child(lit)
	t.root.add_child(glass)
	for i in 4:
		await t.process_frame
	t.check(drawn.lit > 0 and drawn.glass > 0, "both pictures were drawn (%d, %d times)" % [drawn.lit, drawn.glass])
	t.check(ranks.woken == 0, "drawing them wakes no rank (%d woken)" % ranks.woken)
	lit.free()
	glass.free()
	lift.free()
	field.free()
