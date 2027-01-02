extends RefCounted
## What Passage's powers sound like while they stand and as they end (docs/superpowers/specs/2027-01-02-passage-power-sounds.md): the Folded Ward's wind and the
## cold of the Doors of the Dead are held for as long as they stand, let go as they end, and never left sounding when they are cut short; Mirrorfold's glass
## is heard as it lifts, and the Pocket Square folds shut with its own sound.

const Town := preload("res://tests/test_clear_mind.gd")
const CONTROL := "res://src/fx/control/"


## A stand-in for the battlefield's Sfx: what was played, and which of it was let go.
class Rec extends Node:
	var cues: Array[StringName] = []
	var let_go: Array[StringName] = []

	func play(cue: StringName, _at: Vector2, _db := 0.0) -> Variant:
		var p := Node.new()
		p.set_meta(&"cue", cue)
		cues.append(cue)
		add_child(p)
		return p

	func fade_out(p: Node, _seconds: float) -> void:
		let_go.append(p.get_meta(&"cue"))


static func run(t) -> void:
	var made: Array = Town._setup()
	var ctx: FxContext = made[5]
	var at: Vector2 = (made[2] as WalkGrid).nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	_held(t, ctx, at, "the_folded_ward.gd", &"fw_hold", FoldedWardFx.T_FOLD, FoldedWardFx.T_FOLD + FoldedWardFx.SPAN, &"fw_open")
	_held(t, ctx, at, "doors_of_the_dead.gd", &"dead_cold", DoorsOfTheDeadFx.T_CHILL,
		DoorsOfTheDeadFx.T_CHILL + DoorsOfTheDeadFx.WAVE + DoorsOfTheDeadFx.SPAN + DoorsOfTheDeadFx.RECALL, &"dead_close")
	_lifts(t, ctx, at)
	_pocket(t, ctx, at)
	for cue: StringName in [&"fw_hold", &"dead_cold"]:
		t.check(bool(Sfx.CATALOG[cue].get("loop", false)), "%s is a loop" % cue)
	Town._done(made)


## `held` begins at `lands`, is let go at `ends` as `closing` is heard, and is let go at once when the power is cut short.
static func _held(t, ctx: FxContext, at: Vector2, file: String, held: StringName, lands: float, ends: float, closing: StringName) -> void:
	var rec := Rec.new()
	ctx.sfx = rec
	var fx: FxTimeline = FxTimeline.cast(load(CONTROL + file), ctx, at, {})
	fx._process(lands - 0.1)
	t.check(not rec.cues.has(held), "%s is not heard before it stands" % held)
	fx._process(0.15)
	t.check(rec.cues.count(held) == 1 and not rec.let_go.has(held), "%s is heard once it stands (%s)" % [held, rec.cues])
	fx._process(ends - lands - 0.1)
	t.check(not rec.let_go.has(held) and not rec.cues.has(closing), "%s is held until the end" % held)
	fx._process(0.1)
	t.check(rec.let_go.count(held) == 1 and rec.cues.count(closing) == 1, "then %s is heard and %s is let go (%s)" % [closing, held, rec.let_go])
	fx.free()
	t.check(rec.let_go.count(held) == 1, "%s is let go only once" % held)
	rec.let_go.clear()
	var cut: FxTimeline = FxTimeline.cast(load(CONTROL + file), ctx, at, {})
	cut._process(lands + 0.05)
	cut.end_now()
	t.check(rec.let_go.count(held) == 1, "cut short, %s is let go at once (%s)" % [held, rec.let_go])
	cut.free()
	ctx.sfx = null
	rec.free()


static func _lifts(t, ctx: FxContext, at: Vector2) -> void:
	var rec := Rec.new()
	ctx.sfx = rec
	var fx: FxTimeline = FxTimeline.cast(load(CONTROL + "mirrorfold_passage.gd"), ctx, at, {"dir": Vector2(1, 0), "to": at + Vector2(6, 0)})
	var lifts := MirrorfoldFx.MIRROR_TIME - MirrorfoldFx.LIFT
	fx._process(lifts - 0.05)
	t.check(rec.cues.count(&"q_mirror") == 1 and not rec.cues.has(&"mf_lift"), "the glass is heard as it is laid, and lies quiet")
	fx._process(0.1)
	t.check(rec.cues.count(&"mf_lift") == 1, "and is heard once as it lifts")
	fx.end_now()
	fx.free()
	ctx.sfx = null
	rec.free()


static func _pocket(t, ctx: FxContext, at: Vector2) -> void:
	var rec := Rec.new()
	ctx.sfx = rec
	var fx: FxTimeline = FxTimeline.cast(load(CONTROL + "the_folded_ward.gd"), ctx, at, {"level": 5})
	var shuts: float = FoldedWardFx.T_FOLD + float(fx.lv_span)
	fx._process(shuts + 0.05)
	t.check(rec.cues.count(&"fw_shut") == 1 and not rec.cues.has(&"fw_open") and rec.let_go.count(&"fw_hold") == 1, "the Pocket Square folds shut, and is not heard to open (%s)" % [rec.cues])
	fx._process(FoldedWardFx.POCKET_WAIT)
	t.check(rec.cues.count(&"fw_open") == 1, "until it is set down")
	fx.end_now()
	fx.free()
	ctx.sfx = null
	rec.free()
