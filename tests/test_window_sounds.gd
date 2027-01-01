extends RefCounted
## What a window of light sounds like while it stands (docs/superpowers/specs/2027-01-01-holy-power-sounds.md): Clear Mind and Sacred Sanctuary hold
## a chord from the moment they land, let it go as a cloud draws over, and never leave it sounding when they are cut short. And Eminent Domain's
## blow is heard as the strip is shoved open, not before.

const Town5 := preload("res://tests/test_clear_mind.gd")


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
	var made: Array = Town5._setup()
	var crowd: Crowd = made[0]
	var ctx: FxContext = made[5]
	var at: Vector2 = (made[2] as WalkGrid).nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var guards: Array[Person] = []
	for k in 4:
		crowd.citizens[k].ground_pos = at + Vector2(0.4 * float(k), 0.0)
		guards.append(crowd.citizens[k])
	_held(t, ctx, at, "res://src/fx/dominion/clear_mind.gd", &"dom_hold_calm", ClearMindFx.T_CAST, ClearMindFx.T_CAST + ClearMindFx.TRANCE_TIME - 0.8, {})
	_held(t, ctx, at, "res://src/fx/dominion/sacred_sanctuary.gd", &"dom_hold_ward", SacredSanctuaryFx.T_CAST, SacredSanctuaryFx.T_CAST + SacredSanctuaryFx.SPAN - 0.6, {"to": at})
	for cue: StringName in [&"dom_hold_calm", &"dom_hold_ward"]:
		t.check(bool(Sfx.CATALOG[cue].get("loop", false)), "%s is a loop" % cue)
	Town5._done(made)


static func _held(t, ctx: FxContext, at: Vector2, path: String, chord: StringName, lands: float, ends: float, extra: Dictionary) -> void:
	var rec := Rec.new()
	ctx.sfx = rec
	var fx: FxTimeline = FxTimeline.cast(load(path), ctx, at, extra)
	fx._process(lands - 0.1)
	t.check(not rec.cues.has(chord), "%s is not heard before it lands" % chord)
	fx._process(0.15)
	t.check(rec.cues.count(chord) == 1 and rec.let_go.is_empty(), "%s is heard once it lands, and held (%s)" % [chord, rec.cues])
	fx._process(ends - lands - 0.1)
	t.check(rec.let_go.is_empty() and not rec.cues.has(&"dom_close"), "%s is held until the window closes" % chord)
	fx._process(0.1)
	t.check(rec.let_go == ([chord] as Array[StringName]) and rec.cues.count(&"dom_close") == 1, "then a cloud draws over and %s is let go (%s)" % [chord, rec.let_go])
	fx.free()
	t.check(rec.let_go.size() == 1, "%s is let go only once" % chord)
	var cut: FxTimeline = FxTimeline.cast(load(path), ctx, at, extra)
	cut._process(lands + 0.05)
	cut.end_now()
	t.check(rec.let_go.size() == 2 and rec.let_go[1] == chord, "cut short, %s is let go at once (%s)" % [chord, rec.let_go])
	ctx.sfx = null
	rec.free()
