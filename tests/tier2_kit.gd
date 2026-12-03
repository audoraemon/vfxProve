extends RefCounted
## The Tier 2 tests' way to cast and run (pre-flight B4), shared by WitnessLog, the Three Omens and plan 2's missions. A ClarityKit world has
## no Targeting and Kit.run_for() never steps an effect, so a loud cast would never land and a bolt would never strike. cast() is the game's
## order (Rules.cast_made, then Targeting's Crowd.on_cast()), run() steps the crowd, the Rules and every live effect cast() made.
## Preloaded (`const Tier2Kit := preload("res://tests/tier2_kit.gd")`), no class_name.

const ClarityKit := preload("res://tests/clarity_kit.gd")
const DT := 0.05


## ClarityKit.cast_real() of `key` at `at`, then what Targeting._on_cast_made() does with every cast: the town is told of it (Crowd.on_cast(),
## at the slot's level; a lane power -- windfall -- gives its `dir` and `length`). A refused cast tells nobody. The effect is kept in `s._fx`
## for run(); returns it (null when refused or a power with no effect).
static func cast(s: Dictionary, key: String, at: Vector2, extra := {}, dir := Vector2.ZERO, length := 0.0) -> FxTimeline:
	var rules: Rules = s.rules
	var made := [false]
	var heard := func(_slot: int, _k: String, _at: Vector2) -> void: made[0] = true
	rules.cast_made.connect(heard)
	var fx := ClarityKit.cast_real(s, key, at, extra)
	rules.cast_made.disconnect(heard)
	if not made[0]:
		return fx
	(s.crowd as Crowd).on_cast(at, dir, length, key, rules.level_of(rules.loadout.find(key)))
	if fx != null:
		if not s.has("_fx"):
			s["_fx"] = []
		(s["_fx"] as Array).append(fx)
	return fx


## Runs `seconds` of the night: each DT the crowd, the Rules (and so the director), every live effect cast() made, then `tick` (a
## WitnessLog's step(), say) when given.
static func run(s: Dictionary, seconds: float, tick := Callable()) -> void:
	for i in roundi(seconds / DT):
		(s.crowd as Crowd).advance(DT)
		(s.rules as Rules).advance(DT)
		for fx: Variant in s.get("_fx", []):
			if is_instance_valid(fx) and not (fx as FxTimeline).finished:
				(fx as FxTimeline)._process(DT)
		if tick.is_valid():
			tick.call(DT)


## run() with the people walking too (Crowd.step_people(), as the game's ticker does): the crowds, priests and townsfolk move. The frame count
## the people's LOD staggers by runs on as the engine's would (Person.frame_no; the test runner never advances frames, and a calm person off
## the stagger would bank every skipped second and leap across the map the moment a duty wakes him). `tick` runs after each step, as in run().
static func walk(s: Dictionary, seconds: float, tick := Callable()) -> void:
	var crowd: Crowd = s.crowd
	run(s, seconds, func(dt: float) -> void:
		Person.frame_no = maxi(Person.frame_no, 0) + 1
		crowd.step_people(dt)
		if tick.is_valid():
			tick.call(dt))
