extends RefCounted
## What Veil's powers sound like while they stand and as they end, and what the dark does to the town's own sound (docs/superpowers/specs/
## 2027-01-02-veil-power-sounds.md). What is held begins as the power stands, is let go as it ends and is never left sounding when the power is cut short;
## ends are heard once, where the player looks; the hush falls where a shadow of Veil's lies in sight, comes back after it, and is no part of a plain night.

const Passage := preload("res://tests/test_passage_sounds.gd")
const Night := preload("res://tests/test_veil_evernight.gd")
const RD := preload("res://tests/test_raise_dead.gd")
const HOLDS: Array[StringName] = [&"v_slumber_hold", &"q_unseen_hold", &"v_dread_hold", &"v_swallow_loop", &"v_evernight_loop"]
const TAKES: Array[StringName] = [&"q_doom", &"q_doom_hit", &"q_blight", &"q_blight_hit", &"q_blight_ill", &"v_slumber", &"v_cloak", &"v_cloak_off", &"q_unseen", &"q_unseen_off",
	&"v_dreamless", &"v_dreamless_end", &"v_dread", &"v_dread_sink", &"v_shadowplay", &"v_shadow_down", &"v_pale_eye", &"v_evernight", &"v_night_take", &"v_night_flare", &"v_dawn",
	&"veil_fizzle", &"voice_veil"]
const DT := 0.05


static func run(t) -> void:
	_catalog(t)
	var made := RD._setup()
	(made[5] as FxContext).lights = LightField.new()
	_held(t, made, UnseenHourFx, &"q_unseen_hold", UnseenHourFx.T_FALL, UnseenHourFx.T_FALL + UnseenHourFx.VEIL_TIME, &"q_unseen_off")
	_held(t, made, DreadOfTheDarkFx, &"v_dread_hold", DreadOfTheDarkFx.T_FALL, DreadOfTheDarkFx.T_FALL + DreadOfTheDarkFx.HOLD, &"v_dread_sink")
	_ends(t, made)
	await _sleepers(t, made)
	await _night(t, made)
	_hush(t, made)
	(made[5] as FxContext).lights = null
	RD._done(made)


static func _catalog(t) -> void:
	for cue in HOLDS:
		t.check(bool(Sfx.CATALOG[cue].get("loop", false)) and Sfx.load_stream(cue).get_length() >= 18.0, "%s is a loop of 18 s or more" % cue)
	for cue in TAKES:
		t.check(Sfx.paths_for(cue).size() >= 3, "%s has three takes or more" % cue)
	for cue: StringName in [&"v_swallow_take", &"v_evernight"]:
		t.check(Sfx.ECHO.has(cue) and Sfx.VOICE.has(cue) and Sfx.VOICE[cue][0] == &"voice_veil", "%s has an echo, and the god's voice under it" % cue)
	for cue: StringName in Sfx.VOICE:
		t.check(Sfx.VOICE[cue][0] != &"voice_veil" or cue in [&"v_swallow_take", &"v_evernight"], "the quiet powers are left without a voice (%s)" % cue)


static func _held(t, made: Array, script: GDScript, held: StringName, lands: float, ends: float, closing: StringName) -> void:
	var at := Night._fresh(made)
	var ctx: FxContext = made[5]
	var rec := Passage.Rec.new()
	ctx.sfx = rec
	var fx := FxTimeline.cast(script, ctx, at, {})
	fx._process(lands - 0.1)
	t.check(not rec.cues.has(held), "%s is not heard before it stands" % held)
	fx._process(0.15)
	t.check(rec.cues.count(held) == 1 and not rec.let_go.has(held), "%s is heard once it stands (%s)" % [held, rec.cues])
	fx._process(ends - lands - 0.1)
	t.check(not rec.let_go.has(held) and not rec.cues.has(closing), "%s is held until the end" % held)
	fx._process(0.1)
	t.check(rec.let_go.count(held) == 1 and rec.cues.count(closing) == 1, "then %s is heard and %s is let go (%s)" % [closing, held, rec.let_go])
	fx.end_now()
	fx.free()
	t.check(rec.let_go.count(held) == 1, "%s is let go only once" % held)
	rec.let_go.clear()
	rec.cues.clear()
	var cut := FxTimeline.cast(script, ctx, at, {})
	cut._process(lands + 0.05)
	cut.end_now()
	t.check(rec.let_go.count(held) == 1 and not rec.cues.has(closing), "cut short, %s is let go at once and nothing closes (%s)" % [held, rec.let_go])
	cut.free()
	ctx.sfx = null
	rec.free()


## Cloaks drop, sitters breathe out, shadows lie down: once a cast, and not at all where there is nobody.
static func _ends(t, made: Array) -> void:
	var ctx: FxContext = made[5]
	for row: Array in [[CloakOfNightFx, &"v_cloak_off", CloakOfNightFx.SPAN], [DreamlessFx, &"v_dreamless_end", DreamlessFx.T_SIT + DreamlessFx.REST],
			[ShadowPlayFx, &"v_shadow_down", ShadowPlayFx.T_RISE + ShadowPlayFx.SPAN]]:
		for people in [2, 0]:
			var at := Night._fresh(made)
			var near: Array = []
			for i in people:
				near.append(Night._put(made[0], at + Vector2(0.3 * float(i), 0.2)))
			var rec := Passage.Rec.new()
			ctx.sfx = rec
			var fx := FxTimeline.cast(row[0], ctx, at, {})
			Night._go(fx, float(row[2]) - 1.0)
			t.check(not rec.cues.has(row[1]), "%s is not heard before the end" % row[1])
			Night._go(fx, 1.2)
			t.check(rec.cues.count(row[1]) == mini(people, 1), "%s is heard %d times for %d people (%s)" % [row[1], rec.cues.count(row[1]), people, rec.cues])
			fx.end_now()
			fx.free()
			ctx.sfx = null
			rec.free()


## The sleepers breathe after the cast is over, for as long as one of them sleeps.
static func _sleepers(t, made: Array) -> void:
	var ctx: FxContext = made[5]
	var at := Night._fresh(made)
	var p := Night._put(made[0], at)
	var rec := Passage.Rec.new()
	t.root.add_child(rec)
	await t.process_frame
	ctx.sfx = rec
	var fx := FxTimeline.cast(SlumberFx, ctx, at, {})
	Night._go(fx, SlumberFx.T_FALL + 1.3)
	t.check(fx.finished and p.is_asleep() and rec.cues.count(&"v_slumber_hold") == 1, "the sleeper is heard when the cast is over (%s)" % [rec.cues])
	var b: Node = null
	for c in rec.get_children():
		if c is SlumberFx.Breathing:
			b = c
	t.check(b != null, "the breath has a node of its own")
	if b != null:
		b._process(1.0)
		t.check(rec.let_go.is_empty(), "and goes on while he sleeps")
		p.wake()
		b._process(1.0)
		t.check(rec.let_go == [&"v_slumber_hold"], "he wakes, and it is let go (%s)" % [rec.let_go])
	fx.free()
	rec.cues.clear()
	Night._fresh(made)
	var empty := FxTimeline.cast(SlumberFx, ctx, at, {})
	Night._go(empty, SlumberFx.T_FALL + 1.3)
	t.check(not rec.cues.has(&"v_slumber_hold"), "nobody asleep, nobody heard")
	empty.free()
	ctx.sfx = null
	rec.queue_free()


## Evernight: one breath for every group taken, however many they are, and the air back at the dawn.
static func _night(t, made: Array) -> void:
	var ctx: FxContext = made[5]
	var at := Night._fresh(made)
	for i in 4:
		Night._put(made[0], at + Vector2(6.0 + 1.5 * float(i), 3.0))
	var rec := Passage.Rec.new()
	t.root.add_child(rec)  # (Evernight lets its sound go by a fade only in the tree)
	await t.process_frame
	ctx.sfx = rec
	var fx := FxTimeline.cast(EvernightFx, ctx, at, {}) as EvernightFx
	Night._until(fx, EvernightFx.WAVE + 5.0)
	t.check(fx.taken.size() > 1 and rec.cues.count(&"v_night_take") == 1, "%d taken in one group, one breath (%s)" % [fx.taken.size(), rec.cues])
	t.check(not rec.cues.has(&"v_dawn"), "no dawn yet")
	Night._until(fx, fx.t_dawn + 0.1)
	t.check(rec.cues.count(&"v_dawn") == 1 and rec.let_go.count(&"v_evernight_loop") == 1, "at the dawn the air is back and the held night is let go")
	fx.end_now()
	fx.free()
	ctx.sfx = null
	rec.queue_free()


static func _hush(t, made: Array) -> void:
	var at := Night._fresh(made)
	var crowd: Crowd = made[0]
	var centre := Iso.ground_to_screen(at)
	var half := Vector2(60, 34)
	t.check(VeilHush.shade(crowd, at) == 0.0, "the open town is heard")
	crowd.night_mission = true
	t.check(VeilHush.shade(crowd, at) == 0.0, "a plain night too")
	crowd.night_mission = false
	var foot := crowd.dusk.lay(at, 3.0, -1.0)
	t.check(crowd.dusk.covers(at) and not crowd.dusk.passing(at) and VeilHush.shade(crowd, at) == 0.0, "and a foothold that stays")
	crowd.dusk.end(foot)
	crowd.dusk.lay(at, 30.0, 20.0)
	t.check(crowd.dusk.passing(at) and is_equal_approx(VeilHush.found(crowd, centre, half), VeilHush.DUSK), "dusk a cast left counts less than half")
	crowd.dusk.clear()
	crowd.veil(at, 30.0, 5.0)
	t.check(is_equal_approx(VeilHush.found(crowd, centre, half), 1.0), "a veil over all that is in sight counts whole")
	t.check(VeilHush.shade(crowd, at + Vector2(40, 0)) == 0.0, "and nothing beyond its edge")
	var hush := VeilHush.new()
	hush.step(0.2, crowd, centre, half)
	t.check(VeilHush.now > 0.1 and VeilHush.now < 0.5, "the hush eases in (%.2f)" % VeilHush.now)
	for i in 20:
		hush.step(0.1, crowd, centre, half)
	var bus := AudioServer.get_bus_index(VeilHush.BUS)
	t.check(bus >= 0 and AudioServer.get_bus_send(bus) == Ambience.BUS, "the town's beds have a bus of their own that feeds Ambience")
	var dull := AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter
	t.check(VeilHush.now == 1.0 and AudioServer.is_bus_effect_enabled(bus, 0) and absf(dull.cutoff_hz - VeilHush.DULL_HZ) < 1.0, "at its deepest the beds are dull (%.0f Hz)" % dull.cutoff_hz)
	t.check(VeilHush.bed_db() == VeilHush.BED_DB and VeilHush.town_db() == VeilHush.TOWN_DB and TownSounds.bus_of(0.7) != Sfx.bus_at(0.7), "the beds and the placed sounds sink, and a mill sounds further off")
	crowd._veils.clear()
	for i in 30:
		hush.step(0.1, crowd, centre, half)
	t.check(VeilHush.now == 0.0 and not AudioServer.is_bus_effect_enabled(bus, 0) and VeilHush.bed_db() == 0.0 and TownSounds.bus_of(0.7) == Sfx.bus_at(0.7), "the shadow is gone and the town is back")
	var maw := Maw.new()
	maw.origin = at
	t.check(VeilHush.shade(crowd, at + Vector2(1, 0), [maw]) == 1.0 and VeilHush.shade(crowd, at + Vector2(4, 0), [maw]) == 0.0, "nothing is heard inside the Swallowing Dark's circle")
	maw.free()
	hush.step(0.2, crowd, centre, half)
	VeilHush.now = 0.7
	hush.stop()
	t.check(VeilHush.now == 0.0 and not AudioServer.is_bus_effect_enabled(bus, 0), "the mission over, nothing stays hushed")


class Maw extends Node:
	var origin := Vector2.ZERO

	func radius() -> float:
		return 2.0
