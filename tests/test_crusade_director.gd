extends RefCounted
## CrusadeDirector (Crusade War Task 7): the battle on a real War Field -- the muster and its orders, the stage table on the battle clock, both
## morale bars, the win and loss checks (the win first), the tags and the HUD's words, the powers' hooks, and doing nothing losing by the gate.
## Headless: a pocket world as the Cube's test builds one, every figure stepped here (the engine's crowd would do it in a run).

const DT := 0.1
const SEEDS := [1, 2, 3]


## `picks`: the field's five NightVariety indices (empty: drawn from `seed_value` as the mission draws them); `muster`: null for the dev default.
static func _world(seed_value := 1, picks := [], muster: CrusadeMuster = null, look := Town.Look.NIGHT, god := "", natural := false) -> Dictionary:
	City.use(&"crusade_field")
	var fc := City.current() as WarFieldCity
	var def := MissionBook.crusade()
	def.muster = muster
	def.god_type = god
	if picks.is_empty():
		Mission.draw_war_field(seed_value, def)  # the path a crusade night takes
	else:
		fc.field = WarField.fixed(picks)
		fc.town_name = "Aldermere"
	var env := EnvironmentField.new()
	var world := Node2D.new()
	env.world_parent = world
	var ground := Node2D.new()
	var town := Town.new()
	town.look = look
	town.build(env, ground)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var crowd := Crowd.new().setup(field, env, town, grid, world, seed_value)
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd.spawn(0, 0)
	var rules := Rules.new().setup(def.default_loadout, null, env, field, crowd, town, def)
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	var banners: Array[String] = []
	rules.banner.connect(func(text: String) -> void: banners.append(text))
	var rng_before := crowd._rng.state
	Person.frame_no = 0
	var d := def.make_director() as CrusadeDirector
	d.setup(rules, crowd, town, null)
	rules.director = d
	if not natural:
		unchoose(d)  # (CW4-D2: the other tests start from the gate and no works; test_war_captains passes natural=true)
	return {"env": env, "town": town, "grid": grid, "world": world, "ground": ground, "field": field, "crowd": crowd, "rules": rules,
		"d": d, "def": def, "banners": banners, "rng_before": rng_before, "seed": seed_value}


## Undoes the captains' choice: the gate, no works, no words, as it was before CW4-D2.
static func unchoose(d: CrusadeDirector) -> void:
	d._site_end()
	d._captains = {"at": "gate", "works": [], "why": "", "banner": "", "line": ""}
	d._deploy = WarDeploy.DEFAULT.duplicate(true)
	d.stand()
	d._lay_works()


static func _done(s: Dictionary) -> void:
	var d := s.d as CrusadeDirector
	d.teardown()
	(s.rules as Rules).teardown()
	(s.rules as Rules).free()
	Person.frame_no = -1
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.town as Town).teardown()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.world as Node).free()
	(s.ground as Node).free()
	City.use(&"aldermere")


## Steps the night `seconds` seconds: the figures and the ram as the engine's frames would, then the rules (which step the director).
## `each` is called after every step; stops early when the night is over.
static func _run(s: Dictionary, seconds: float, each := Callable()) -> void:
	var rules: Rules = s.rules
	var d: CrusadeDirector = s.d
	var crowd: Crowd = s.crowd
	for i in roundi(seconds / DT):
		if rules.finished or d.phase != CrusadeDirector.Phase.BATTLE:
			return
		Person.frame_no += 1
		for p: Person in crowd.soldiers.duplicate():
			if is_instance_valid(p):
				p.frame(DT)
		if is_instance_valid(d.ram):
			d.ram.tick(DT)
		rules.advance(DT)
		if each.is_valid():
			each.call()


## The battle goes on, neither side near its end, till the lock on Halcyon's spirit is gone (the knights have struck: WarLastCharge).
static func _till_unlocked(s: Dictionary) -> void:
	var d: CrusadeDirector = s.d
	while d.phase == CrusadeDirector.Phase.BATTLE and d.morale.locked() and d.elapsed < 260.0:
		d.morale.theirs = maxf(d.morale.theirs, 60.0)
		d.morale.ours = 100.0
		_run(s, 0.5)


## Wave 3 sets out now with the Champion and his party alone, past the ford already (the knights stay where they are).
static func _champion_out(d: CrusadeDirector) -> void:
	d.last_charge.state = WarLastCharge.State.RIDING
	d.last_charge.out_at = d.elapsed
	d._stage["champion"] = true
	d._arrive_champion()
	d._ride_champion()
	for sq in d.halcyon:
		if String(d._role[sq]) in ["champion", "guard"] or d._after_champion.has(sq):
			d._routes[sq].i = (d._routes[sq].pts as Array).size()


static func run(t) -> void:
	_nothing(t)
	_nothing_sizes(t)
	_great_host_counts(t)
	_dawn(t)
	_second_night(t)
	_champion_felled(t)
	_spirit_broken(t)
	_win_before_loss(t)
	_champion_rides(t)
	_whisper_turns_squad(t)
	_whisper_turns_crew(t)
	_floor_until_wave_three(t)
	_waves_depart(t)
	_late_push(t)
	_engage_gap_bound(t)
	_guard_and_priest_never_turn(t)
	_words(t)
	_hud_clear(t)
	_last_wave_words(t)
	_waits(t)
	_tags(t)
	_stands(t)
	_rng_and_field(t)
	_priests_apart(t)
	_hooks(t)
	_squads_on_the_field(t)
	_deploy_positions(t)
	_deploy_works(t)
	_deploy_perks(t)
	_deploy_report(t)
	_teardown(t)
	_god_hint(t)
	_our_blow(t)


static func _kill(s: Dictionary, p: Person) -> void:
	(s.field as EnemyField).kill(p, &"fire", Vector2.INF)


## Doing nothing loses, by the gate or by our host's rout, before dawn (CW-P19), in both looks, on every seed.
static func _nothing(t) -> void:
	for look in [Town.Look.NIGHT, Town.Look.DAY]:
		for seed_value in SEEDS:
			var s := _world(seed_value, [], null, look)
			var d: CrusadeDirector = s.d
			_run(s, 320.0)
			t.check(d.phase == CrusadeDirector.Phase.LOST and (d.reason() == "gate" or d.reason() == "routed") and d.elapsed <= 290.0,
				"doing nothing loses by the gate or a rout before dawn (look %d, seed %d: %s at %.1f)" % [look, seed_value, d.reason(), d.elapsed])
			t.check(d.reason() != "gate" or (s.banners as Array).has(CrusadeDirector.BANNER_GATE), "the gate's fall is told (look %d, seed %d)" % [look, seed_value])
			_done(s)


## Doing nothing also loses (gate or rout), well before dawn, for a small muster (8 v 24) and the Capital's (50 v 150 with veterans).
static func _nothing_sizes(t) -> void:
	var sizes := {"small 24 v 600": CrusadeMuster.make("aldermere", 40, 0), "capital 150 v 800": CrusadeMuster.make("capital", 250, 10)}
	for name in sizes:
		var m: CrusadeMuster = sizes[name]
		for seed_value in SEEDS:
			var s := _world(seed_value, [], m)
			var d: CrusadeDirector = s.d
			_run(s, 320.0)
			t.check(d.phase == CrusadeDirector.Phase.LOST and (d.reason() == "gate" or d.reason() == "routed") and d.elapsed <= 290.0,
				"%s (%d v %d): doing nothing loses before dawn (seed %d: %s at %.1f)" % [name, m.host, m.crusade, seed_value, d.reason(), d.elapsed])
			t.check(not d.morale.routed_theirs(), "%s: Halcyon is not routed (seed %d)" % [name, seed_value])
			_done(s)


## The Great Host (Crusade War 4, A1): with the dev muster headless every figure of both hosts is on the field at 0 s, counted once: the fighters (Persons) and the ranks behind them.
static func _great_host_counts(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	var late := 0  # (the Champion's group arrives with wave 3, the tools and the riders with their waves)
	for e in d._late + d._tools_late:
		late += int(e.count)
	late += int(d._riders_entry.get("count", 0))
	var theirs := d.living(d.halcyon)
	var ours := d.living(d.ours) + d.living(d.host_reserve)
	t.check(theirs + late == 600 and ours == 119, "the dev muster stands as 600 v 119 at 0 s, the late group (%d) apart (%d, %d)" % [late, theirs, ours])
	var bar := d.war_bar()
	t.check(int(bar.theirs_n) == theirs and int(bar.ours_n) == ours, "the war bar counts the whole host (%d, %d)" % [bar.theirs_n, bar.ours_n])
	var fighters := 0
	var ranks := 0
	for sq in d.halcyon + d.ours:
		fighters += sq.front_count()
		ranks += sq.ranks.count_alive() if sq.ranks != null else 0
	for sq in d.host_reserve:
		ranks += sq.ranks.count_alive()
	t.check(fighters + late == d.muster.fighters_planned() and fighters + ranks == theirs + ours, "the fighters are the muster's (%d + %d of %d) and the ranks the rest (%d)" % [fighters, late, d.muster.fighters_planned(), ranks])
	t.check(d.survivors() == ours - 1, "the survivors are our host but the Prophet (%d)" % d.survivors())
	var layers := 0
	for sq in d.halcyon + d.ours + d.host_reserve:
		if sq.rank_layer != null:
			layers += 1
	t.check(layers > 10 and d.host_reserve.size() == (1 if d.muster.archers_reserve() > 0 else 0), "every ranked squad has its layer (%d), and the reserve archers stand as one rank-only host when there are any" % layers)
	var cap := CrusadeMuster.make("capital", Conquest.population("capital"), 0, 7)
	t.check(cap.archers_wall() <= 32 and cap.archers_reserve() > 0, "the Capital: a wall of at most 32 archers and the rest in reserve (%d, %d)" % [cap.archers_wall(), cap.archers_reserve()])
	_run(s, 3.0)
	t.check(d.living(d.halcyon) == theirs and d.living(d.ours) + d.living(d.host_reserve) == ours, "nothing is lost on the march of the first seconds")
	_done(s)


## Dawn with no win: the clock runs out and the loss reason is dawn (the ram is wrecked and the Champion lives, so nothing else ends the night).
static func _dawn(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	var rules: Rules = s.rules
	_run(s, 3.0)
	for i in 3:
		d.ram.take_blow(&"fire")
		d.ram.tick(0.5)
	d.morale.theirs = 100.0
	rules.time_left = 0.5
	_run(s, 2.0, func() -> void: d.morale.theirs = 100.0)
	t.check(d.phase == CrusadeDirector.Phase.LOST and d.reason() == "dawn", "time_left reaching 0 with no win is a loss by dawn (%s)" % d.reason())
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_DAWN), "dawn is told")
	_done(s)


## The Champion is not on the field before wave 3 (CW-P17); felled, he costs Halcyon 40 morale and the night goes on (CW-P18).
static func _champion_felled(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	_run(s, 10.0)
	t.check(d.champion == null, "no Champion on the field at 0:10")
	while d.champion == null and d.elapsed < CrusadeDirector.CHAMPION_AT + 1.0:
		_run(s, 0.5)  # (struck as he comes: later his priest has come up to him on foot, and a priest's ring spares him)
	t.check(d.champion != null and is_instance_valid(d.champion), "the Champion arrives with wave 3")
	d.morale.theirs = 100.0  # (blocks march at their full pace now, so wave 3 finds Halcyon lower than it used to: the 40 is read from a full bar)
	var before := d.morale.theirs
	for i in 3:
		_kill(s, d.champion)
	_run(s, 0.5)
	t.check(d.phase == CrusadeDirector.Phase.BATTLE, "three blows fell the Champion and the night goes on (%s, %d)" % [d.reason(), d.phase])
	var drop := before - d.morale.theirs
	var extra := drop - WarMorale.CHAMPION_FELLED  # the figures that fell with him, one crusader's death each
	t.check(extra >= 0.0 and is_equal_approx(extra / d.morale.per_crusader, roundf(extra / d.morale.per_crusader)) and extra < 5.0 * d.morale.per_crusader,
		"his fall costs Halcyon %.0f plus whole crusader deaths only (%.3f to %.3f)" % [WarMorale.CHAMPION_FELLED, before, d.morale.theirs])
	var after := d.morale.theirs
	_run(s, 4.0)
	t.check(after - d.morale.theirs < WarMorale.CHAMPION_FELLED / 2.0, "the 40 is taken once, not again at the next looks (%.2f then %.2f)" % [after, d.morale.theirs])
	t.check(d._steps.champion, "the Fell the Champion step is ticked")
	_done(s)


## Killing the bearers, the priests and the host breaks its spirit: a win, with the Champion alive.
static func _spirit_broken(t) -> void:
	var s := _world(2)
	var d: CrusadeDirector = s.d
	_run(s, CrusadeDirector.CHAMPION_AT + 1.0)
	_till_unlocked(s)
	for b in d.bearers.duplicate():
		_kill(s, b)
	for p in d.priests.duplicate():
		_kill(s, p)
	_run(s, 1.0)
	t.check(d.morale.theirs < 100.0 - 3.0 * WarMorale.BEARER - 2.0 * WarMorale.PRIEST + 1.0, "bearers and priests cost Halcyon's morale (%.1f)" % d.morale.theirs)
	for sq in d.halcyon:
		for p in sq.members():
			if p != d.champion and d.morale.theirs > 0.0:
				_kill(s, p)
				_run(s, 0.1)
	_run(s, 1.0)
	t.check(d.phase == CrusadeDirector.Phase.WON and d.reason() == "broken" and is_instance_valid(d.champion) and d.champion.is_alive(),
		"killing the standards, priests and the host breaks it with the Champion alive (%s)" % d.reason())
	_done(s)


## The Champion's third wound and the gate's eighth blow in the same step: the win is judged first (CW11).
static func _win_before_loss(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	_run(s, 5.0)
	d._gate_broken = true
	d.morale.theirs = 0.0
	_run(s, 0.2)
	t.check(d.phase == CrusadeDirector.Phase.WON and d.reason() == "broken", "a winning strike that lands with the gate's fall is a win (%s)" % d.reason())
	_done(s)


## The Champion rides in with wave 3 and the banner says so; not before.
static func _champion_rides(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	_run(s, CrusadeDirector.CHAMPION_AT - 1.0, func() -> void: d.morale.theirs = 100.0)  # (his spirit high: the clock calls them)
	t.check(not d._stage.has("champion") and d.champion == null, "the Champion waits before wave 3")
	_run(s, 2.0)
	t.check(d._stage.has("champion") and d.champion != null and (s.banners as Array).has(WarScenes.rides_line_at(-1, d.field)), "the Champion rides at wave 3 and the banner says so")
	_done(s)


## CW-W9: a Mind Whisper on a Standard Bearer turns him and the squad he leads to our side (their mark flips, they count as fled for Halcyon); a whisper on a
## footman, a priest or the Champion's guard turns no squad.
static func _whisper_turns_squad(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	var b: Person = d.bearers[0]
	var host: WarSquad = null
	for sq in d.halcyon:
		if d._role[sq] == "bearer" and sq.members().has(b):
			host = d._hosts[sq]
	t.check(host != null, "the bearer walks with a squad")
	var n := host.alive_count()  # (the ranks turn with the squad)
	var before := d.morale.theirs
	var halcyon_before := d.halcyon.size()
	d.cast_begin("whisper", b.ground_pos, {"target": b})
	_run(s, 2.5)
	t.check(d.halcyon.has(host) and not d.ours.has(host), "a whisper that did not take (nobody held) turns no squad")
	before = d.morale.theirs
	d.cast_begin("whisper", b.ground_pos, {"target": b})
	b.whisper(b.ground_pos, 8.0)  # the power's own success: the bearer is held
	_run(s, 0.5)
	t.check(d.ours.has(host) and not d.halcyon.has(host) and d.halcyon.size() == halcyon_before - 2, "the bearer's squad and the bearer's own come over to our side")
	t.check(host.side == WarSquad.SIDE_OURS and WarMarks.allegiance(host.members()[0]) == WarSquad.SIDE_OURS and host.members()[0].side == WarSquad.SIDE_OURS, "their side and their mark are ours")
	t.check(host.members()[0].deathless_all and d.spares_from_god(host.members()[0], &"smite") and host.blow_base == CrusadeDirector.MILITIA_BLOW, "turned figures take our side's settings (CW-W8: the god's deaths spare them)")
	t.check(is_equal_approx(before - d.morale.theirs, 0.5 * (n + 1) * d.morale.per_crusader + WarMorale.DEFECTION_SHOCK), "one turned squad: the fled count plus the defection shock of 10 (%.2f)" % (before - d.morale.theirs))
	t.check(not d.bearers.has(b) and (s.banners as Array).any(func(x: String) -> bool: return x.ends_with("FOLLOW THEIR BANNER TO YOU")), "the bearer is no longer Halcyon's and the banner tells it")
	var fallen_before := d.morale.ours
	for p in host.members():
		_kill(s, p)
	_run(s, 1.0)
	t.check(d.morale.ours == fallen_before, "a turned squad's dead cost our morale nothing")
	var foot: Person = null
	for sq in d.halcyon:
		if d._role[sq] == "line" and foot == null and sq.alive() > 0:
			foot = sq.members()[0]
	var mate := foot
	var squad_n := d.halcyon.size()
	d.cast_begin("whisper", foot.ground_pos, {"target": foot})
	foot.whisper(foot.ground_pos, 8.0)
	_run(s, 0.5)
	t.check(d.halcyon.size() == squad_n and mate.side == WarSquad.SIDE_HALCYON, "a whisper on a footman turns nobody's squad")
	_done(s)


## CW-W9b: a Mind Whisper on one ram crewman turns the whole crew; the ram stops; a fresh crew walks up from the nearest footman squad after 20 s; the ram resumes.
static func _whisper_turns_crew(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	_run(s, 5.0)
	var crew_sq := d._crew_squad
	var man: Person = crew_sq.members()[0]
	var n := crew_sq.alive()
	var before := d.morale.theirs
	var at := d.ram.ground_pos
	d.cast_begin("whisper", man.ground_pos, {"target": man})
	man.whisper(man.ground_pos, 8.0)
	_run(s, 0.5)
	before = d.morale.theirs + 0.5 * n * d.morale.per_crusader + WarMorale.DEFECTION_SHOCK  # (the look that turned them took the shock; nothing else moved)
	t.check(d.ours.has(crew_sq) and not d.halcyon.has(crew_sq) and crew_sq.side == WarSquad.SIDE_OURS, "the whole crew comes over to our side")
	t.check(is_equal_approx(before - d.morale.theirs, 0.5 * n * d.morale.per_crusader + WarMorale.DEFECTION_SHOCK), "the crew counts as fled for Halcyon plus the defection shock of 10 (%.2f)" % (before - d.morale.theirs))
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_CREW_TURNED), "the banner tells it")
	t.check(d.ram.crew_beside() == 0, "no crew stands beside the ram")
	_run(s, 10.0)
	t.check(d.ram.ground_pos.distance_to(at) < 0.1, "the ram stands still without a crew (%.2f moved)" % d.ram.ground_pos.distance_to(at))
	_run(s, 60.0)
	t.check(d.ram.crew_beside() >= WarRam.CREW_MIN or d.ram.crew.size() > 0, "a fresh crew is sent after the wait and walks up")
	t.check(d._crew_squad != crew_sq and d.halcyon.has(d._crew_squad), "the fresh crew is a Halcyon squad drawn from the footmen")
	_run(s, 40.0)
	t.check(d.ram.ground_pos.distance_to(at) > 0.5, "the ram rolls again (%.1f moved)" % d.ram.ground_pos.distance_to(at))
	_done(s)


## CW-P21: Halcyon's spirit floors at 1 until wave 3 is on the field; with it driven to 0 early nothing breaks, and it breaks once wave 3 has arrived.
static func _floor_until_wave_three(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	_run(s, 10.0)
	for i in 30:
		d.morale.bearer_fell()
	_run(s, 1.0)
	t.check(d.morale.theirs >= WarMorale.LOCK_FLOOR and not d.morale.routed_theirs() and d.phase == CrusadeDirector.Phase.BATTLE, "spirit driven down before wave 3 holds at 20 and breaks nothing (%.2f)" % d.morale.theirs)
	t.check(bool(d.war_bar().locked), "the war bar's lock shows while a wave is still coming")
	_run(s, d.last_charge.earliest() + WarLastCharge.SET_OUT_IN + 1.0 - d.elapsed, func() -> void: d.morale.ours = 100.0)
	t.check(d.champion != null and d.elapsed < CrusadeDirector.CHAMPION_AT - 50.0 and d.morale.theirs_floor == WarMorale.LOCK_FLOOR, "so low a spirit calls wave 3 as soon as it can be, and wave 3 on the field opens nothing yet (%.0f s)" % d.elapsed)
	_till_unlocked(s)
	t.check(d.last_charge.how != "" and d.morale.theirs_floor == 0.0, "its strike does (%s at %.0f s)" % [d.last_charge.how, d.last_charge.open_at])
	t.check(not bool(d.war_bar().locked), "and the lock goes")
	for i in 30:
		d.morale.bearer_fell()
	d.morale.crusader_died()
	_run(s, 1.0)
	t.check(d.phase == CrusadeDirector.Phase.WON and d.reason() == "broken", "the spirit breaks once wave 3 has struck (%s)" % d.reason())
	_done(s)


## CW-P16: the waves leave at 0, 84 and, while Halcyon's spirit is high, 168 s: the foot at once, the pikes, crossbows and flagellants at 84 s, the knights and the Champion at 168 s.
static func _waves_depart(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	var start := {}
	for sq in d.halcyon:
		start[sq] = sq.centre()
	var moved := func(kinds: Array, far := 0.5) -> bool:
		for sq in d.halcyon:
			if kinds.has(String(d._role[sq])) and sq.alive() > 0 and sq.centre().distance_to(start[sq]) > far:
				return true
		return false
	var place := {}  # (CW4 A4: the later waves march in from beyond the map's edge to their CW3 place before their hour; setting out is marching on east of it)
	for mover: WarBattalion in d._cw3_at:
		for m in mover.members():
			place[m] = (d._cw3_at[mover] as Vector2).x
	var set_out := func(kinds: Array, far := 0.5) -> bool:  # (A4 fix 1: 0.5 as `moved` had it)
		for sq in d.halcyon:
			if place.has(sq) and kinds.has(String(d._role[sq])) and sq.alive() > 0 and sq.lead().x > float(place[sq]) + far:
				return true
		return false
	_run(s, 5.0)
	t.check(moved.call(["line"]), "wave 1 (the foot) is marching at 5 s")
	t.check(not set_out.call(["hold", "shoot", "vanguard", "flank"]), "wave 2 and the knights wait at 5 s")
	_run(s, CrusadeDirector.SECOND_WAVE_AT - 5.0 - 1.0)
	t.check(not set_out.call(["hold", "shoot", "vanguard"]) and d.champion == null, "wave 2 waits at %.0f s" % (CrusadeDirector.SECOND_WAVE_AT - 1.0))
	_run(s, 2.0 + 10.0)
	t.check(set_out.call(["hold", "shoot", "vanguard"]), "wave 2 is marching just after %.0f s" % CrusadeDirector.SECOND_WAVE_AT)
	t.check(not set_out.call(["flank"]) and d.champion == null, "the knights and the Champion are still not on the field")
	_run(s, CrusadeDirector.KNIGHTS_AT - d.elapsed - 1.0, func() -> void: d.morale.theirs = 100.0)
	t.check(d.champion == null and not set_out.call(["flank"]), "wave 3 waits at %.0f s" % (CrusadeDirector.KNIGHTS_AT - 1.0))
	_run(s, 6.0)
	t.check(d.champion != null and set_out.call(["flank"]), "wave 3 (knights, Champion) is on the field just after %.0f s" % CrusadeDirector.KNIGHTS_AT)
	t.check(CrusadeDirector.SECOND_WAVE_AT == 84.0 and CrusadeDirector.KNIGHTS_AT == 168.0, "the wave times are 84 and 168 s")
	_done(s)

## CW-P20: a standoff of PUSH_AFTER seconds sends Halcyon's holding squads, and the squads that turned, at the line; the knights stay in camp before wave 3.
static func _late_push(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	_run(s, 130.0)  # (every squad of wave 2 has left camp: the stagger is 8 s a squad)
	var host: WarSquad = null
	for sq in d.halcyon:
		if d._role[sq] == "bearer" and d._hosts[sq] != null and (d._hosts[sq] as WarSquad).alive() > 0:
			host = d._hosts[sq]
			break
	if host == null:
		for sq in d.halcyon:  # (the bearers' own squads may all have fallen by now: any footman squad that stands will do)
			if d._role[sq] in ["hold", "vanguard"] and sq.alive() > 0:
				host = sq
				break
	d._turn(host)
	d._last_engage = d.elapsed - CrusadeDirector.PUSH_AFTER - 1.0
	d._last_push = d.elapsed - CrusadeDirector.PUSH_AFTER - 1.0
	for sq in d.halcyon:
		if d._role[sq] in ["hold", "line", "vanguard"]:
			sq.order(WarSquad.Order.HOLD, sq.centre())
	d._push()
	var holders := 0
	var pushed := 0
	var knights_pushed := false
	for sq in d.halcyon:
		if sq.alive() == 0:
			continue
		if d._role[sq] in ["hold", "line", "vanguard"] and not d._wraps.has(d._mover(sq)):  # (a body gone round an end of our line stays there)
			holders += 1
			pushed += 1 if sq.current_order == WarSquad.Order.CHARGE else 0
		if d._role[sq] == "flank" and sq.current_order == WarSquad.Order.CHARGE:
			knights_pushed = true
	t.check(holders > 0 and pushed == holders, "a standoff of %.0f s sends every holding squad at the line (%d of %d)" % [CrusadeDirector.PUSH_AFTER, pushed, holders])
	t.check(not knights_pushed, "the knights are not pushed from camp before wave 3")
	t.check(host.current_order == WarSquad.Order.CHARGE, "a turned squad charges with the push")
	_done(s)


## CW-P16: the longest stretch with no engagement never falls and stays within 80 s of doing nothing (first contact is at about 70 s), on every seed.
static func _engage_gap_bound(t) -> void:
	for seed_value in SEEDS:
		var s := _world(seed_value)
		var d: CrusadeDirector = s.d
		var last := [0.0]
		var steady := [true]
		_run(s, 200.0, func() -> void:
			if d.engage_gap() < last[0]:
				steady[0] = false
			last[0] = d.engage_gap())
		t.check(steady[0] and d.engage_gap() <= 80.0, "seed %d: the gap never falls and stays within 80 s (%.1f)" % [seed_value, d.engage_gap()])
		_done(s)


## CW-W9: the Champion's guard and priest are never turned, whatever whispers them.
static func _guard_and_priest_never_turn(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	_run(s, CrusadeDirector.KNIGHTS_AT + 1.0)
	var targets: Array[Person] = [d.champion]
	for sq in d.halcyon:
		if d._role[sq] == "guard" or (d._role[sq] == "priest" and sq.members().has(d.priests[d.priests.size() - 1])):
			targets.append_array(sq.members())
	t.check(targets.size() >= 2, "the Champion has a guard or a priest on the field")
	var before := d.halcyon.size()
	for p in targets:
		d.cast_begin("whisper", p.ground_pos, {"target": p})
		p.whisper(p.ground_pos, 8.0)
	_run(s, 1.0)
	var all_halcyon := true
	for p in targets:
		all_halcyon = all_halcyon and p.side != WarSquad.SIDE_OURS
	t.check(d.halcyon.size() == before and all_halcyon and d._turned.is_empty(), "no whisper turns the Champion, his guard or his priest")
	_done(s)


## The spec's words on banners, steps and the HUD.
static func _words(t) -> void:
	var s := _world(3)
	var d: CrusadeDirector = s.d
	var banners: Array = s.banners
	t.check(banners.has("HALCYON'S CRUSADE MARCHES ON ALDERMERE"), "the march banner names the town (%s)" % str(banners))
	_run(s, 100.0)  # (the HUD's words are the look's: read while the battle stands, whatever it comes to at the knights' hour)
	t.check(d.phase == CrusadeDirector.Phase.BATTLE, "(the battle stands at 100 s)")
	var rows := d.hud_rows()
	t.check(rows.size() >= 4 and rows[0] == "Break the ram" and rows[1] == "Break their spirit" and rows[2] == "Fell the Champion" and rows[3] == "Hold the gate",
		"the four steps read as the spec words (%s)" % str(rows))
	t.check(rows.size() == 4, "the rows are the four steps only; the bar, the gate and the figures are the war bar's (%s)" % str(rows))
	var was := d.war_bar()
	var waited := 0.0
	while is_same(d.war_bar(), was) and waited < CrusadeDirector.LOOK + DT:  # (the bar is the look's, as the HUD's tags and rows are: since CW4 every rank counts, and one may fall between two looks)
		_run(s, DT)
		waited += DT
	var bar := d.war_bar()
	t.check(not is_same(bar, was), "(a look made the war bar anew within %.2f s)" % (CrusadeDirector.LOOK + DT))
	t.check(is_equal_approx(float(bar.ours), d.morale.ours / 100.0) and is_equal_approx(float(bar.theirs), d.morale.theirs / 100.0) and int(bar.gate) == 8 and int(bar.gate_max) == 8 and int(bar.ours_n) == d.living(d.ours)
		and int(bar.theirs_n) == d.living(d.halcyon) and bar.steps == [false, false, false, false], "the war bar carries both spirits, the gate's blows, the figures and the steps (%s)" % str(bar))
	_run(s, CrusadeDirector.KNIGHTS_AT + 1.0 - d.elapsed, func() -> void: d.morale.theirs = 100.0)  # (whoever would win that night: it is the words that are looked at)
	t.check(banners.has("THE KNIGHTS CHARGE THE %s FLANK" % d.field.flank_name()), "the knights' banner names the drawn flank (%s)" % d.field.flank_name())
	t.check(CrusadeBook.DAWN == 300.0, "dawn is at 300 s")
	t.check(s.def.goal == "Drive the crusade from Aldermere before dawn", "a play night's goal names the muster's town, not 'the town' (%s)" % s.def.goal)
	var def: MissionDef = s.def
	var objs := def.objectives()
	t.check(objs.size() == 2 and objs[0] is CrusadeObjective, "the mission's objective is the Crusade's")
	_done(s)


## The Crusade War's HUD (2026-12-15 review): the goal's lines, the one step in hand and the war block's bar, and every plate it draws clear of the clock,
## the wave strip, the banner and each other at the narrowest screen and the wide ones, TAB on and off.
static func _hud_clear(t) -> void:
	var s := _world(3)
	var d: CrusadeDirector = s.d
	_run(s, 12.0)
	var hud := Hud.new().setup(s.rules, s.crowd, s.town, null)
	hud.push_banner("HALCYON'S SECOND WAVE CROSSES THE FORD")
	for area: Vector2i in [Vector2i(640, 360), Vector2i(853, 360), Vector2i(1024, 768), Vector2i(1038, 614), Vector2i(960, 527), Vector2i(1920, 1080)]:
		UiScale.set_test_area(area)
		var w := float(area.x)
		for details in [false, true]:
			hud.details = details
			var plates := {"clock": hud.clock_rect(w), "war": hud.war_block(w), "strip": hud.events_rect(w), "banner": hud.banner_rect(w)}
			var panel := {"goal": hud.objective_rect(), "info": hud.info_button_rect(), "hint": hud.hint_rect(), "task": hud.task_rect(), "wishes": hud.wishes_rect()}
			t.check(hud.war_block(w).has_area() and hud.war_block(w).end.y < hud.events_rect(w).position.y + 0.01, "%s: the war block is up and the wave strip sits under it" % area)
			for pk: String in panel:
				var r: Rect2 = panel[pk]
				if not r.has_area():
					continue
				for ok: String in plates:
					var o: Rect2 = plates[ok]
					t.check(not o.has_area() or not r.grow(2.0).intersects(o), "%s TAB %s: the %s plate %s clears the %s %s" % [area, details, pk, r, ok, o])
				t.check(Rect2(Vector2.ZERO, Vector2(area)).encloses(r), "%s: the %s plate is on the screen" % [area, pk])
			for a: String in ["clock", "war", "strip", "banner"]:
				for b: String in ["clock", "war", "strip", "banner"]:
					if a < b and (plates[a] as Rect2).has_area() and (plates[b] as Rect2).has_area():
						t.check(not (plates[a] as Rect2).intersects(plates[b]), "%s: the %s plate and the %s plate do not overlap" % [area, a, b])
			t.check(hud.objective_rect().end.y < Hud.BANNER_TOP, "%s TAB %s: the goal panel ends (%.0f) above the banner row" % [area, details, hud.objective_rect().end.y])
		UiScale.clear_test_area()
	# What the panel says: the goal (one row a wrapped line), then the step in hand; TAB lists all four steps and drops the pips.
	UiScale.set_test_area(Vector2i(640, 360))
	hud.details = false
	var rows := hud.rows_shown()
	var goal_n := rows.size() - 1
	t.check(goal_n >= 1 and String(rows[goal_n][0]) == CrusadeDirector.STEP_RAM and " ".join(rows.slice(0, goal_n).map(func(r: Array) -> String: return r[0])) == s.def.goal,
		"collapsed: the goal's words, then the step in hand (%s)" % [rows])
	t.check(hud._row_pad(rows[goal_n]) > 0.0 and hud._row_pad(rows[0]) == 0.0, "the pips sit before the step row only")
	d._steps.ram = true
	d._refresh_views()
	rows = hud.rows_shown()
	t.check(String(rows[rows.size() - 1][0]) == CrusadeDirector.STEP_SPIRIT and (d.war_bar().steps as Array)[0], "with the ram broken the next step is in hand and its pip is lit")
	hud.details = true
	t.check(hud.rows_shown().size() == goal_n + 4 and hud._row_pad(hud.rows_shown()[goal_n]) == 0.0, "TAB lists the goal and all four steps, no pips")
	UiScale.clear_test_area()
	Hud.details = false  # a static: put it back for the suites after
	hud.free()
	_done(s)


## What the strip, the bar and the banners say of the last wave: the clock's hour and what brings it sooner, then the strike by the knights' road, then nothing; a notch at half of his spirit till he is called;
## two banners as they set out.
static func _last_wave_words(t) -> void:
	var s := _world(3)
	var d: CrusadeDirector = s.d
	var hold := func() -> void:
		d.morale.ours = 100.0
		d.morale.theirs = 100.0
	var of := func(words: String) -> Array:
		return d.strip_rows().filter(func(r: Dictionary) -> bool: return String(r.label).contains(words))
	_run(s, 101.0, hold)
	var rows: Array = of.call("knights")
	t.check(rows.size() == 1 and String(rows[0].label) == CrusadeDirector.ROW_KNIGHTS_COME and absf(float(rows[0]["in"]) - (CrusadeDirector.KNIGHTS_AT - d.elapsed)) < 0.01, "till the call the strip counts to the clock's hour and says what brings them sooner (%s)" % [rows])
	t.check(is_equal_approx(float(d.war_bar().notch), WarLastCharge.CALL_SPIRIT / WarMorale.START) and bool(d.war_bar().locked), "the bar has its notch where his spirit calls the last wave, and the lock (%s)" % [d.war_bar()])
	var bar := Rect2(100.0, 10.0, 200.0, 8.0)
	var tick := Hud.war_notch(bar, 0.5)
	t.check(is_equal_approx(tick.size.x, 1.0) and absf(tick.get_center().x - (bar.end.x - 50.0)) <= 0.51 and bar.encloses(tick) and not Hud.war_notch(bar, -1.0).has_area(), "the notch is a tick 1 px wide where his gold ends at half, and none once he is called (%s)" % tick)
	t.check([0.0, 0.02, 0.5, 0.99, 1.0].map(func(x: float) -> float: return Hud.lock_fill(x)) == [0.0, 1.0, 2.0, 4.0, 5.0], "the lock fills with what is owed: a little shows at once, full only when nothing is left to win")
	d.morale.owed = 10.0
	t.near(float(d._build_bar().owed), 0.5, 0.0001, "half of what it holds is owed")
	d.morale.owed = 0.0
	for details in [false, true]:
		for area: Vector2i in [Vector2i(640, 360), Vector2i(853, 360), Vector2i(1920, 1080)]:
			UiScale.set_test_area(area)
			var hud := Hud.new().setup(s.rules, s.crowd, s.town, null)
			hud.details = details
			var w := float(area.x)
			var row := UiTheme.width("%s  %s" % [UiTheme.clock(168.0), CrusadeDirector.ROW_KNIGHTS_COME], UiTheme.TEXT_S)
			var widest := 0.0
			for r: Array in hud.event_rows():
				widest = maxf(widest, UiTheme.width("%s  %s" % [r[0], r[1]], UiTheme.TEXT_S))
			var strip := hud.events_rect(w)
			strip.size.x += maxf(row - widest, 0.0)  # (the row comes up beside a shorter one: as wide as it makes the plate)
			t.check(row + 8.0 <= w - Hud.EVENTS_LEFT_MIN and Rect2(Vector2.ZERO, Vector2(area)).encloses(strip), "%s TAB %s: the longest row fits the strip, the strip the screen (%.0f wide, %s)" % [area, details, row, strip])
			for r: Rect2 in [hud.objective_rect(), hud.info_button_rect(), hud.hint_rect(), hud.task_rect(), hud.wishes_rect(), hud.clock_rect(w), hud.war_block(w)]:
				t.check(not r.has_area() or not r.intersects(strip), "%s TAB %s: and clears %s" % [area, details, r])
			hud.free()
			UiScale.clear_test_area()
	Hud.details = false
	d.morale.theirs = 50.0
	_run(s, 0.5, func() -> void: d.morale.ours = 100.0)
	rows = of.call("knights")
	t.check(rows.size() == 1 and String(rows[0].label) == CrusadeDirector.ROW_STRIKE and float(rows[0]["in"]) > 25.0 and float(rows[0]["in"]) < 55.0, "from the call on it counts to their strike (%s)" % [rows])
	t.check(float(d.war_bar().notch) < 0.0, "the notch is gone")
	var before := (s.banners as Array).size()
	var said := float(rows[0]["in"]) + d.elapsed
	_run(s, 4.0, hold)
	var out: Array = (s.banners as Array).slice(before)
	t.check(out.size() >= 2 and out[0] == CrusadeDirector.BANNER_KNIGHTS % d.field.flank_name() and out[1] == WarScenes.rides_line_at(-1, d.field) and String(out[1]).ends_with(", RIDES"), "two banners as they set out: the flank, and the Champion by name (%s)" % [out])
	t.check(not (s.banners as Array).has("THE CHAMPION RIDES"), "and no third")
	while d.last_charge.open_at < 0.0 and d.phase == CrusadeDirector.Phase.BATTLE and d.elapsed < 200.0:
		_run(s, 0.5, hold)
	t.check(of.call("knights").is_empty() and absf(d.last_charge.open_at - said) <= 6.0, "after the strike there is no row; it came when the strip said (%.1f s, said %.1f s)" % [d.last_charge.open_at, said])
	_done(s)


## No timed wait in the battle is over a minute (the mission rule), by the director's own numbers and those it plays on.
static func _waits(t) -> void:
	for w in [CrusadeDirector.LONGEST_WAIT, CrusadeDirector.FIRST_CHANT, CrusadeDirector.CHANT_STAGGER, WarRam.NEW_CREW_SECONDS, WarRam.RAM_STRIKE, WarSanctum.CHANT_GAP,
			WarSanctum.RING_SECONDS, CrusadeDirector.WARN_REPEAT]:
		t.check(float(w) <= 60.0, "a timed wait is at most 60 s (%.1f)" % float(w))


## Every countdown tag counts down by a second each second; the moving tags point from the screen's edge.
static func _tags(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	_run(s, 31.0)
	var seen := {}
	var ok_edge := true
	var counts := {}
	for sec in 6:
		_run(s, 1.0)
		for tag in d.tags():
			ok_edge = ok_edge and tag.edge
			if tag.label.begins_with("SANCTIFYING "):
				var key := str(tag.who.get_instance_id())
				var n := int(tag.label.substr(12))
				if counts.has(key):
					t.check(n <= int(counts[key]), "a SANCTIFYING countdown never rises (%d after %d)" % [n, int(counts[key])])
				counts[key] = n
				seen[key] = true
	t.check(not seen.is_empty(), "a War Priest's chant shows a SANCTIFYING countdown")
	t.check(ok_edge, "every moving tag points from the edge")
	d.prophet.health = 1.0e6  # (the tags are asked for here, not who outlives the uncast battle: on some fields he has fallen by now)
	_run(s, CrusadeDirector.CHAMPION_AT - 36.0)
	var labels := []
	for tag in d.tags():
		labels.append(tag.label)
	t.check(labels.has("CHAMPION") and labels.has("STANDARD BEARER") and labels.has("OUR PROPHET"), "the Champion, a standard and our Prophet are tagged (%s)" % str(labels))
	_done(s)


## With its crew dead and no new crew coming, the ram's tag says it stands, the banner says so, and the run still ends.
static func _stands(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	d.ram.new_crew_provider = Callable()
	var told := [false]
	_run(s, 320.0, func() -> void:
		for p in d.ram.crew.duplicate():
			if is_instance_valid(p) and p.is_alive():
				_kill(s, p)
		if d.ram.tag_words() == "RAM STANDS":
			told[0] = true)
	t.check(told[0] and (s.banners as Array).has(CrusadeDirector.BANNER_RAM_STANDS), "a ram with no crew says it stands, on its tag and in a banner (tag %s, banner %s)" % [told[0], (s.banners as Array).has(CrusadeDirector.BANNER_RAM_STANDS)])
	t.check(d.phase != CrusadeDirector.Phase.BATTLE, "the run still ends (%s at %.1f)" % [d.reason(), d.elapsed])
	t.check(d.reason() != "gate", "a ram that stands never breaks the gate (%s)" % d.reason())
	_done(s)


## The crowd's own rng is untouched by the muster; the director plays the field the city drew and never redraws it; a second night redraws.
static func _rng_and_field(t) -> void:
	var s1 := _world(1)
	var d1: CrusadeDirector = s1.d
	t.check((s1.crowd as Crowd)._rng.state == int(s1.rng_before), "the muster leaves the crowd's rng where it was")
	t.check(d1.field == (City.current() as WarFieldCity).field, "the director plays the field the city drew")
	var f1 := d1.field
	_done(s1)
	var s2 := _world(2)
	t.check(s2.d.field != f1, "a second crusade night in one session draws its field again")
	_done(s2)


## The two priests with the host never ring within 3.2 of each other, on every formation (the Champion's comes with wave 3).
static func _priests_apart(t) -> void:
	for formation in WarField.PRIEST_FORMATIONS.size():
		var s := _world(1, [0, 0, 0, formation, 0])
		var d: CrusadeDirector = s.d
		var rings: Array[Vector2] = []
		_run(s, 70.0, func() -> void:
			for r in d.sanctum.rings():
				if float(r.left) >= WarSanctum.RING_SECONDS - 0.15:
					rings.append(r.at))
		var apart := rings.size() >= 2
		for i in mini(rings.size(), 2):
			for j in range(i + 1, mini(rings.size(), 2)):
				apart = apart and rings[i].distance_to(rings[j]) > 3.2
		t.check(apart, "formation %d: three priests more than 3.2 apart when their rings first fall (%s)" % [formation, str(rings)])
		_done(s)


## The powers' hooks: Skylift on the ram is refused as heavy, a cast in a ring as ground, Ember and Blight find the ram, risen dead of ours are spared.
static func _hooks(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	_run(s, 5.0)
	var at: Vector2 = d.ram.ground_pos
	t.check(d.cast_refusal("skylift", at) == "heavy" and d.refused_words(0, "heavy") == WarRam.LIFT_WORDS, "Skylift on the ram is refused as too heavy")
	t.check(d.cast_refusal("skylift", at + Vector2(20.0, 20.0)) == "", "Skylift away from the ram is not refused")
	t.check(d.ember_target(at) == at and d.blight_target(at) == at and d.blight_words(at) == CrusadeDirector.WORDS_BLIGHT, "Ember and Blight find the ram")
	t.check(d.ember_target(at + Vector2(10.0, 0.0)) == Vector2.INF and d.blight_words(at + Vector2(10.0, 0.0)) == "", "away from the ram they find nothing")
	var wrecked := [false]
	d.ram.ram_wrecked.connect(func() -> void: wrecked[0] = true)
	var blows := 0
	for i in 3:
		d.ram.tick(1.0)
		at = d.ram.ground_pos
		if d.embered(at):
			blows += 1
	t.check(blows == 3 and wrecked[0], "three embered blows wreck the ram (%d)" % blows)
	_run(s, 40.0)
	var ring_at := Vector2.INF
	for r in d.sanctum.rings():
		ring_at = (r.at as Vector2) + Vector2(1.6, 0.0)  # (a step off the middle: the priest himself is exempt from his own ring)
	if ring_at != Vector2.INF:
		t.check(d.cast_refusal("scorch", ring_at) == "ground" and d.refused_words(0, "ground") == WarSanctum.WORDS, "a cast inside a ring is refused as sanctified ground")
	var foe: Person = d.halcyon[0].members()[0]
	t.check(not d.spares_from_risen(foe), "a crusader is not spared by the risen rule before he is marked ours")
	d.mark_ours(foe)
	t.check(d.spares_from_risen(foe), "a figure marked ours is spared by the risen rule")
	_done(s)


## Squads on a real field: the host's squads stand inside the field, each figure of a squad is on the field's walkable ground, and ours hold the line.
static func _squads_on_the_field(t) -> void:
	var s := _world(2)
	var d: CrusadeDirector = s.d
	var bounds := Rect2(-40.0, -24.0, 80.0, 48.0)
	var inside := true
	for sq in d.halcyon + d.ours:
		for p in sq.members():
			inside = inside and bounds.has_point(p.ground_pos)
	t.check(inside, "every figure of both hosts starts on the field")
	var muster: CrusadeMuster = d.muster
	var late := 0
	for e in d._late:
		late += int(e.count)
	t.check(d.living(d.ours) <= muster.host + 1 and d.living(d.halcyon) + late >= muster.crusade, "the hosts are the muster's, the Champion's group (%d) arriving with wave 3 (%d ours, %d theirs)" % [late, d.living(d.ours), d.living(d.halcyon)])
	t.check(d.muster.town == "aldermere" and d.muster.host == 119 and d.muster.crusade == 600, "a run with no muster musters Aldermere at 198 believers (CW-P3)")
	var west := true
	for sq in d.ours:
		for p in sq.members():
			west = west and p.ground_pos.x > 0.0 and p.side == WarSquad.SIDE_OURS
	t.check(west, "our host stands before the gate on our side")
	_done(s)


## A --play night's def names no god: the director takes the type Mission hands it (god_hint), so our side wears that god's colour, not grey.
static func _god_hint(t) -> void:
	for type in ["ruin", "death", "veil"]:
		var s := _world(1)
		var d: CrusadeDirector = s.d
		t.check(d.rules.mission.god_type == "", "a night with no def god (%s)" % type)
		d.teardown()
		d.god_hint = type
		t.check(d._god_colour() == GodSelectScreen.GOD_COL[type] and d._god_colour() != WarPalette.DEFAULT_GOD, "the hint %s gives its god's colour" % type)
		d.rules.mission.god_type = "decree"
		t.check(d._god_colour() == GodSelectScreen.GOD_COL["decree"], "the def's own god wins over the hint")
		_done(s)
	var s2 := _world(1)
	t.check((s2.d as CrusadeDirector)._god_colour() == WarPalette.DEFAULT_GOD, "no def god and no hint: the default grey")
	_done(s2)


# --- Crusade War 2, Task 5: the deploy's effect on the field ------------------------------------------------------------------------------------

## Every figure of both hosts, squad by squad, as it stands (a start's signature).
static func _sig(d: CrusadeDirector) -> Array:
	var out := []
	for list: Array[WarSquad] in [d.halcyon, d.ours]:
		for sq in list:
			for p in sq.members():
				out.append(p.ground_pos)
	return out


static func _foe(d: CrusadeDirector, unit: String) -> Person:
	for sq in d.halcyon:
		if d._unit_of(sq) == unit and sq.alive() > 0:
			return sq.members()[0]
	return null


## The works `works` ({work: count}) laid where our host stands (the Deploy panel is gone: only the bench and the tests lay works before D3).
static func _lay(d: CrusadeDirector, works: Dictionary) -> void:
	d._deploy = WarDeploy.valid({"works": works})
	d._lay_works()


## Each position puts our squads at its anchors with the blocks whole; the last one stands; the gate and no works is today's start.
static func _deploy_positions(t) -> void:
	var base := _world(1)
	var plain: Array = _sig(base.d)
	var plain_leads: Array = []
	for sq in (base.d as CrusadeDirector).ours:
		plain_leads.append(sq.lead())
	_done(base)
	var s := _world(1)
	var d: CrusadeDirector = s.d
	var field: WarField = d.field
	d.stand()
	t.check(_sig(d) == plain and d.works == null, "placed again with no works every figure is exactly where the start puts it")
	var n_ours := d.living(d.ours)
	var blocks := d.battalions.size()
	d.stand()
	var a := WarDeploy.anchors(field)
	t.check(d.living(d.ours) == n_ours and d.battalions.size() == blocks, "our host is whole and the blocks intact")
	var worst := 0.0
	var off_post := 0
	for e in d._ours_plan:
		var sq: WarSquad = e.sq
		var near: Vector2 = a.prophet
		if e.has("y"):
			near = a.line + WarDeploy.side_of(a.facing) * float(e.y)  # (a company's squads share its lead, the middle of its front row)
		elif String(e.kind) == "charge":
			near = WarDeploy.flank_post(a, int(e.k) % 2, int(e.k) / 2)
		t.check(sq.facing.is_equal_approx(a.facing), "%s faces the foe" % e.kind)
		if not sq.in_battalion():
			t.check(sq.lead().is_equal_approx(near), "the lone %s squad's lead is its anchor" % e.kind)
		for p in sq.members():
			worst = maxf(worst, p.ground_pos.distance_to(sq.lead()))
			if (p.ground_pos - a.line).dot(a.facing) > 4.5 or (p.ground_pos - a.line).dot(a.facing) < -8.0:
				off_post += 1
	t.check(off_post == 0 and worst < 12.0, "every figure of ours stands about the line (%d off, %.1f from its lead)" % [off_post, worst])
	var in_blocks := 0
	for b in d.battalions:
		in_blocks += int(d.ours.has(b.members()[0]))
	t.check(in_blocks == 0, "none of ours stands in a block: our line is companies (BL-2)")
	var placed_sig := _sig(d)
	var again := _world(1)
	(again.d as CrusadeDirector).stand()
	t.check(_sig(again.d) == placed_sig, "placed twice is the same as placing it once")
	_done(again)
	_run(s, 1.0)
	var after_sig: Array = _sig(d)
	d.stand()
	t.check(_sig(d) == after_sig, "after the clock stand is refused: the host does not move")
	var ev := []
	for sq in d.ours:
		ev.append(sq.lead())
	t.check(ev.size() == plain_leads.size(), "the same squads")
	_done(s)
	# the host's routes end at our front
	var f := _world(1)
	var fd: CrusadeDirector = f.d
	var first_to: Vector2 = (fd._routes.values()[0] as Dictionary).to
	fd.stand()
	var fa := WarDeploy.anchors(fd.field)
	var ok := true
	var routes := 0
	for r: Dictionary in fd._routes.values():
		if r.has("ts"):
			routes += 1
			ok = ok and ((r.to as Vector2) - fa.line).dot(fa.facing) >= CrusadeDirector.CONTACT_GAP - 0.001 and (r.pts as Array).size() >= 1
	t.check(routes > 0 and ok and (fd._routes.values()[0] as Dictionary).to == first_to, "Halcyon's host marches to our front (%d routes)" % routes)
	_done(f)


## Works are laid at the work spots; a cast within 1.5 of a pot lights it with that cast's number and the burn is one blow on the ram; the barricade holds the ram three strikes.
static func _deploy_works(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	var all := {"stakes": 1, "oil": 2, "barricade": 1}
	_lay(d, all)
	var spots := WarDeploy.work_spots(d.field)
	t.check(d.works != null and d.works.standing() == {"stakes": 6, "oil": 2, "lit": 0, "barricade": 3}, "the works stand (%s)" % [d.works.standing() if d.works != null else {}])
	t.check(d.works._spots.oil == spots.oil and d.works._spots.stakes == spots.stakes and d.works._spots.barricade == spots.barricade, "at WarDeploy.work_spots")
	_lay(d, {"oil": 1})
	t.check(d.works.standing().barricade == 0 and d.works.standing().oil == 1, "a new choice takes the old works up")
	var pot: Vector2 = spots.oil[0]
	d.cast_begin("scorch", pot + Vector2(2.0, 0.0), {})
	t.check(d.works.lit().is_empty(), "a cast 2 from the pot does not light it")
	d.ram.crew = []  # the ram stands where it is put
	d.ram.ground_pos = pot
	d.cast_begin("scorch", pot + Vector2(1.2, 0.0), {})
	var lit: Array = d.works.lit()
	t.check(lit.size() == 1 and int(lit[0].cast) == d._cast_no, "a cast 1.2 from the pot lights it with that cast's number")
	_run(s, 7.0)
	t.check(d.ram.blows_left() == 2, "the burn under the ram is one blow, not one a second (%d left)" % d.ram.blows_left())
	t.check(d._cast_no == int(lit[0].cast), "the director's cast count is its own again")
	_done(s)
	# a foe in the burning ground falls, one outside does not, ours is spared
	var o := _world(2)
	var od: CrusadeDirector = o.d
	_lay(od, {"oil": 1})
	var opot: Vector2 = WarDeploy.work_spots(od.field).oil[0]
	var foot := _foe(od, WarUnits.H1)
	var away := _foe(od, WarUnits.H2)
	var mine: Person = od.ours[0].members()[0]
	var held := [foot.ground_pos, away.ground_pos]
	od.cast_begin("scorch", opot, {})
	for p: Person in [foot, mine]:
		p.ground_pos = opot + Vector2(0.5, 0.0)
		p._sync_position()
	for i in 40:
		foot.ground_pos = opot + Vector2(0.5, 0.0)
		mine.ground_pos = opot + Vector2(-0.5, 0.0)
		od._work_effects(0.25)
	t.check(not foot.is_alive(), "a crusader who stands in the oil's fire falls")
	t.check(mine.is_alive() and away.is_alive() and held.size() == 2, "ours (CW-W8) and a crusader elsewhere are spared")
	_done(o)
	# the barricade holds the ram for three strikes, then it rolls on
	var b := _world(1)
	var bd: CrusadeDirector = b.d
	_lay(bd, {"barricade": 1})
	var road := bd.field.road()
	var mid: Vector2 = ((bd.works._spots.barricade as PackedVector2Array)[0] + (bd.works._spots.barricade as PackedVector2Array)[1]) * 0.5
	var bs := WarDeploy.road_s(road, mid)
	var struck := [0]
	bd.ram.obstacle_struck.connect(func() -> void: struck[0] += 1)
	bd.ram._s = bs - 0.3
	bd.ram.ground_pos = bd.ram._point(bd.ram._s)
	for p in bd.ram.crew:
		p.ground_pos = bd.ram.ground_pos
		p._sync_position()
	t.check(bd.ram.obstacle.call(), "the barricade holds a ram that has come up to it")
	_run(b, 9.0)
	t.check(struck[0] == 2 and absf(bd.ram.road_progress() - (bs - 0.3)) < 0.05, "two strikes in nine seconds and the ram has not rolled (%d, %.2f)" % [struck[0], bd.ram.road_progress() - (bs - 0.3)])
	_run(b, 6.0)
	t.check(struck[0] == 3 and bd.works.standing().barricade == 0 and not bd.ram.obstacle.call(), "the third strike breaks it and the road is clear (%d)" % struck[0])
	_run(b, 3.0)
	t.check(bd.ram.road_progress() > bs - 0.25, "the ram rolls on")
	_done(b)


## The wall's perk (the archers' reach) and the works' stakes (their pace and their hurt).
static func _deploy_perks(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	var foot := _foe(d, WarUnits.H1)
	d.stand()
	d._work_effects(0.25)
	t.check(not foot.pace_holds.has(d._hold_key) and d._cut_halcyon(foot) == 1.0, "with no works nobody is slowed and no blow softened")
	var base_reach: float = d.wall_archers[0].members()[0].fight_reach
	t.check(is_equal_approx(base_reach, 7.0 + WarDeploy.WALL_REACH_BONUS), "the wall archers reach %.1f farther than their unit row" % WarDeploy.WALL_REACH_BONUS)
	# stakes
	_lay(d, {"stakes": 1})
	var sp: PackedVector2Array = WarDeploy.work_spots(d.field).stakes
	var mid := (sp[0] + sp[1]) * 0.5
	foot.ground_pos = mid
	var knight: Person = null
	for sq in d.halcyon:  # (CW4 A4: the knights and the pikes wait beyond the map's edge at 0 s, where nothing reaches them: one of the foot on the field rides for the test)
		for p in sq.members():
			if knight == null and p != foot and not p.parked and not sq.offstage and p.is_alive():
				knight = p
	knight.design_wanted = "holy_knight"
	knight.ground_pos = mid + Vector2(0.0, 0.5)
	var hp := knight.health
	d._work_effects(0.25)
	t.check(is_equal_approx(float(foot.pace_holds.get(d._hold_key, 1.0)), 0.5), "a footman in the stakes walks at x0.5")
	t.check(is_equal_approx(hp - knight.health, WarWorks.STAKE_HURT) and knight.wait >= WarWorks.STAKE_HALT - 0.01, "a rider in them is hurt %.1f and halted" % WarWorks.STAKE_HURT)
	hp = knight.health
	d._work_effects(0.25)
	t.check(knight.health == hp, "once per rider")
	_done(s)


## The report: the fallen (a Halcyon blade, not a god's cast, not a turned squad), the banners (felled or turned, only if won) and the captains in place of the Deploy.
static func _deploy_report(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	var r: Dictionary = d.report().crusade
	t.check(int(r.fallen) == 0 and int(r.banners) == 0 and not r.has("deploy") and r.captains == {"at": "gate", "works": [], "why": "", "banner": "", "line": ""}, "a fresh report has no fallen, no banners, no deploy and the gate's captains (%s)" % [r])
	var victim: Person = d.ours[0].members()[0]
	_kill(s, victim)
	_run(s, 1.0)
	t.check(victim.is_alive() and int(d.report().crusade.fallen) == 0, "a god's cast never kills one of ours: nobody fell (CW-W8)")
	victim.hurt(9999.0, _foe(d, WarUnits.H1))
	var second: Person = d.ours[0].members()[1]
	second.hurt(9999.0, _foe(d, WarUnits.H1))
	_run(s, 1.0)
	t.check(not victim.is_alive() and int(d.report().crusade.fallen) == 2, "two killed by Halcyon's blades are two fallen (%d)" % int(d.report().crusade.fallen))
	d.prophet.hurt(9999.0, _foe(d, WarUnits.H1))
	_run(s, 1.0)
	t.check(int(d.report().crusade.fallen) == 3, "the Prophet counts")
	var turned: WarSquad = null
	for sq in d.halcyon:
		if d._role[sq] == "line" and sq.alive() >= 2:
			turned = sq
			break
	d._turn(turned)
	turned.members()[0].hurt(9999.0, d.prophet)
	_run(s, 1.0)
	t.check(int(d.report().crusade.fallen) == 3, "a figure of a turned squad that falls is no militia fallen")
	var bearer: Person = d.bearers[0]
	var second_bearer: Person = d.bearers[1]
	_kill(s, bearer)
	_run(s, 1.0)
	d._whisper_turns(second_bearer)
	t.check(int(d.report().crusade.banners) == 0, "banners count only in a won crusade")
	d.phase = CrusadeDirector.Phase.WON
	t.check(int(d.report().crusade.banners) == 2, "a bearer felled and a bearer turned are two banners taken (%d)" % int(d.report().crusade.banners))
	_done(s)



## The battle's colour and marks go with it: the palette resets on teardown, the layers are freed, the bench keeps both hosts at peak.
static func _teardown(t) -> void:
	Person.blade_kills[123456789] = true  # a stale id from a battle that never tore down
	var s := _world(1)
	t.check(not Person.blade_kills.has(123456789), "a new battle starts with no stale blade-kill ids")
	var d: CrusadeDirector = s.d
	d.teardown()
	s = _world(1, [], null, Town.Look.NIGHT, "ruin")
	d = s.d
	t.check(WarPalette.god_colour() == GodSelectScreen.GOD_COL["ruin"] and WarPalette.god_colour() != WarPalette.DEFAULT_GOD, "the god's colour is set for the battle")
	t.check(d.marks != null and d.shots != null, "the marks and shots layers are on the field")
	var rem: Remains = (s.crowd as Crowd).remains
	t.check(rem != null and rem.material == WarPalette.material(), "the dead keep the palette material: a militia corpse never shows raw key green")
	d.mark_ours(d.ours[0].members()[0])
	t.check(d.marks._figs.has(d.ours[0].members()[0]), "a figure marked ours is on the marks layer")
	d.bench()
	d.morale.theirs = 10.0
	_run(s, 1.0)
	t.check(d.morale.theirs == WarMorale.START, "the bench keeps both hosts at peak")
	# A squad turned from Halcyon is no veteran of the town's: survivors() leaves it out (CW-F2).
	var before_n := d.survivors()
	var halcyon_sq: WarSquad = d.halcyon[0]
	d.halcyon.erase(halcyon_sq)
	d.ours.append(halcyon_sq)
	d._turned[halcyon_sq] = true
	t.check(halcyon_sq.alive() > 0 and d.survivors() == before_n, "a turned squad is not counted as a survivor (%d)" % d.survivors())
	d._turned.erase(halcyon_sq)
	t.check(d.survivors() == before_n + halcyon_sq.alive_count(), "the same squad counts once it is not marked turned")
	d.ours.erase(halcyon_sq)
	d.halcyon.append(halcyon_sq)
	var focus: Dictionary = d.bench_focus()
	t.check(int(focus.n) > 100 and (focus.at as Vector2).is_finite(), "the bench's view names the living figures (%d) and the middle of them" % int(focus.n))
	var ghost := Person.new()
	d._max_hp[ghost] = 1.0
	ghost.free()  # a freed figure is still a key of the director's table: the bench's heal must step over it
	var hurt: Person = d.ours[1].members()[0]
	var full := float(d._max_hp[hurt])
	hurt.health = 1.0
	_run(s, 1.0)
	t.check(hurt.health == full, "the bench heals each frame and steps over a freed figure")
	d._escorts[ghost] = 1
	d._held[ghost] = 1
	d._hunted[ghost] = 1
	d._named_at[3] = ghost
	d._named_fell.append(3)
	d._kill_ledger[7] = true
	d._line_broken[ghost] = true
	d._quarry_named.append({"p": ghost, "rank": 1})
	d.teardown()
	t.check(d._escorts.is_empty() and d._held.is_empty() and d._hunted.is_empty() and d._named_at.is_empty() and d._named_fell.is_empty() and d._kill_ledger.is_empty() \
			and d._line_broken.is_empty() and d._quarry_named.is_empty(), "teardown clears the commander's and the named veterans' state")
	t.check(WarPalette.god_colour() == WarPalette.DEFAULT_GOD, "teardown resets the palette")
	t.check(d.marks == null and d.shots == null, "teardown drops the layers")
	t.check(rem.material == null, "teardown takes the palette material off the remains again")
	d.ram = null
	_done(s)


## A second crusade night in one session redraws the field and names its town, through the path Mission takes (City.use returns early for the same id).
static func _second_night(t) -> void:
	City.use(&"crusade_field")
	var fc := City.current() as WarFieldCity
	var def := MissionBook.crusade()
	def.muster = CrusadeMuster.make("aldermere", 198, 0)
	Mission.draw_war_field(1, def)
	var first := fc.field
	t.check(fc.town_name == Conquest.town_name("aldermere"), "the besieged town is named (%s)" % fc.town_name)
	var changed := false
	for seed_value in [2, 3, 4, 5]:
		City.use(&"crusade_field")  # the same id: a no-op
		Mission.draw_war_field(seed_value, def)
		changed = changed or fc.field != first
	t.check(changed and City.current() == fc, "a second night draws its own field on the same city")
	def.muster = null
	Mission.draw_war_field(1, def)
	t.check(fc.town_name == Conquest.town_name(CrusadeDirector.DEV_TOWN), "no muster names the dev town")
	# A second crusade in one session: the palette of the first never carries over (CW-F, review 5).
	var first_s := _world(1, [], null, Town.Look.NIGHT, "ruin")
	t.check(WarPalette.god_colour() == GodSelectScreen.GOD_COL["ruin"], "the first crusade sets its god's colour")
	_done(first_s)
	t.check(WarPalette.god_colour() == WarPalette.DEFAULT_GOD, "the first crusade's end resets the palette")
	var second_s := _world(2, [], null, Town.Look.NIGHT, "death")
	t.check(WarPalette.god_colour() == GodSelectScreen.GOD_COL["death"] and (City.current() as WarFieldCity).field != null,
		"the second crusade redraws its field and sets its own god's colour")
	_done(second_s)
	t.check(WarPalette.god_colour() == WarPalette.DEFAULT_GOD, "and resets it again")
	City.use(&"crusade_field")
	City.use(&"aldermere")


## What our men strike with is theirs times the director's own share (WarSquad.blow_base), near the Prophet and away from him: his aura lifts the share, it does not stand in for it.
static func _our_blow(t) -> void:
	var s := _world(3)
	var d: CrusadeDirector = s.d
	var sq: WarSquad = d._companies[0].squads[0]
	var p := sq.members()[0]
	var blow := float(WarUnits.stats(sq.unit()).blow)
	var mult := float(WarUnits.stats(WarUnits.F5).aura.mult)
	t.check(sq.blow_base == CrusadeDirector.MILITIA_BLOW and blow > 0.0, "(a company's squad strikes with the militia's share)")
	sq.blow_base = 0.5
	p.ground_pos = d.prophet.ground_pos + Vector2(WarSquad.AURA_R + 1.0, 0.0)
	t.check(is_equal_approx(sq.blow_of(p), blow * 0.5), "away from the Prophet half a share is half a blow (%.3f of %.3f)" % [sq.blow_of(p), blow])
	p.ground_pos = d.prophet.ground_pos + Vector2(1.0, 0.0)
	t.check(is_equal_approx(sq.blow_of(p), blow * 0.5 * mult), "near him it is lifted by his aura (%.3f of %.3f)" % [sq.blow_of(p), blow])
	_done(s)
