extends RefCounted
## The powers on the War Field (Crusade War Task 8, spec 8, CW13, CW20, CW21): every row of the field-rules table, and every misbehaviour the audit
## (`behaviour_check --scenario=crusade --case=probe`, tools/dev/crusade_probe.sh) found:
##  - one cast is one ram blow and one Champion wound, however many times its fire, rot or storm lands (Rules.cast tells the director: cast_begin());
##  - Death Mark's one blow kills the Champion (CW-P4); the pit's and the gate's deaths are wounds too, never one stroke;
##  - a ring spares every power's death, the pit's and the gate's included (Person.deathless_all);
##  - Discord counts a squad's figures as fled; a whispered figure keeps his order and takes no crew job;
##  - the War Field's wall is no power's to open (Eminent Domain, Erasing Distance); a freed priest or ram is no error.
## The real effects are cast through Rules.cast where a row is about the power itself (Skylift).

const TD := preload("res://tests/test_crusade_director.gd")
const FxStage := preload("res://tests/fx_stage.gd")


static func run(t) -> void:
	_cast_numbers(t)
	_ram_blows(t)
	_champion_wounds(t)
	_icon_over_freed(t)
	_ring_spares(t)
	_risen(t)
	_whisper(t)
	_discord(t)
	_leaving(t)
	_skylift(t)
	_fear(t)
	_wall(t)
	_town_street(t)
	_overlap(t)
	_god_spares_ours(t)
	_freed(t)


## The whole kill of `p` by a power of `kind` (a power's death goes through EnemyField.kill, which asks Person.die).
static func _kill(s: Dictionary, p: Person, kind: StringName) -> void:
	(s.field as EnemyField).kill(p, kind, Vector2.INF)


## Steps until a ring lies; returns its centre (Vector2.INF when none came).
static func _ring(s: Dictionary) -> Vector2:
	var d: CrusadeDirector = s.d
	var guard := 0
	while d.sanctum.rings().is_empty() and guard < 700:
		TD._run(s, 1.0)
		guard += 1
	return d.sanctum.rings()[0].at if not d.sanctum.rings().is_empty() else Vector2.INF


## Rules.cast tells the director once a cast, before the effect; a refused cast tells it nothing.
static func _cast_numbers(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var rules: Rules = s.rules
	rules.free_play = true
	rules.loadout = PackedStringArray(["smite", "skylift"])
	var n0 := d._cast_no
	rules.cast(0, Vector2(0.0, 0.0))
	rules.cast(0, Vector2(1.0, 0.0))
	t.check(d._cast_no == n0 + 2, "every cast is numbered once (%d -> %d)" % [n0, d._cast_no])
	rules.cast(1, d.ram.ground_pos)  # refused: too heavy to lift
	t.check(d._cast_no == n0 + 2, "a refused cast is not numbered")
	TD._done(s)


## A killing power on the ram counts one blow, however many times that cast lands; the next cast counts the next.
static func _ram_blows(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var ram: WarRam = d.ram
	TD._run(s, 5.0)
	d.cast_begin("solaris", ram.ground_pos)
	for i in 6:
		ram.die(&"fire")
		ram.tick(0.5)
	t.check(ram.blows_left() == 2 and not ram.wrecked(), "six hits of one cast are one blow (%d left)" % ram.blows_left())
	ram.tick(0.5)
	d.cast_begin("smite", ram.ground_pos)
	ram.die(&"lightning")
	t.check(ram.blows_left() == 1, "the next cast is the next blow")
	ram.tick(0.5)
	d.cast_begin("ember", ram.ground_pos)
	var lit := d.embered(ram.ground_pos)
	t.check(lit and ram.wrecked(), "Ember's one blow wrecks it")
	t.check(ram.take_blow(&"fire") == false, "a wrecked ram takes no more")
	TD._done(s)


## The Champion: one wound a cast, the third cast kills; Death Mark kills at once; the pit's death is a wound; a ring spares him; melee does not hurt him.
static func _champion_wounds(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	d._arrive_champion()  # he comes with wave 3 (CW-P17); the audit wants him now
	var champ: Person = d.champion
	d.cast_begin("cinder", champ.ground_pos)
	for i in 5:
		_kill(s, champ, &"fire")
	t.check(champ.is_alive() and d._wounds == 1, "five hits of one cast are one wound (%d)" % d._wounds)
	d.cast_begin("shatter", champ.ground_pos)
	_kill(s, champ, &"pit")
	t.check(champ.is_alive() and d._wounds == 2, "a pit's death is a wound, not a stroke (%d)" % d._wounds)
	d.cast_begin("smite", champ.ground_pos)
	_kill(s, champ, &"lightning")
	t.check(not champ.is_alive(), "the third cast kills him")
	TD._done(s)
	s = TD._world(2)
	d = s.d
	d._arrive_champion()
	d.cast_begin("deathmark", d.champion.ground_pos)
	_kill(s, d.champion, &"deathmark")
	t.check(not d.champion.is_alive(), "Death Mark's first blow kills the Champion (CW-P4)")
	TD._done(s)
	s = TD._world(3)
	d = s.d
	d._arrive_champion()
	var gone: Person = d.champion
	d.cast_begin("deep", gone.ground_pos)
	_kill(s, gone, &"gone")
	t.check(gone.is_alive() and d._wounds == 1, "the gate's 'gone' is a wound too")
	TD._done(s)


## A crusader in a ring is spared every power's death (the pit's and the gate's too); outside it he dies; a blade still kills him.
static func _ring_spares(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var at := _ring(s)
	t.check(at != Vector2.INF, "a ring settles")
	if at == Vector2.INF:
		TD._done(s)
		return
	var kinds: Array[StringName] = [&"fire", &"stone", &"lightning", &"cinder", &"doom", &"pale", &"pit", &"gone", &"solaris", &"nova", &"plague"]
	var spared := 0
	var victim: Person = null
	for sq in d.halcyon:
		for p in sq.members():
			if p != d.champion and not d.priests.has(p) and not d.bearers.has(p) and not p.parked and victim == null:  # (A6: not a man of the front at rest: he is not on the field)
				victim = p
	for kind in kinds:
		victim.health = 100.0
		victim.fold(at)
		d.cast_begin(String(kind), at)
		_kill(s, victim, kind)
		spared += 1 if victim.is_alive() else 0
		if not victim.is_alive():
			break
	t.check(spared == kinds.size(), "every power's death is spared inside a ring (%d of %d)" % [spared, kinds.size()])
	victim.health = 100.0
	victim.fold(Vector2(-39.0, 22.0))
	_kill(s, victim, &"fire")
	t.check(not victim.is_alive(), "outside a ring the same fire kills")
	TD._done(s)


## The risen hunt Halcyon's side only: our militia and anything marked ours are passed over, a crusader is prey (CW20).
static func _risen(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var crowd: Crowd = s.crowd
	var mine: Person = d.ours[0].members()[0]
	var theirs: Person = d.halcyon[0].members()[0]
	t.check(crowd.risen_spared(mine), "the risen pass over our militia (the crowd's own ask)")
	t.check(not crowd.risen_spared(theirs), "a crusader is prey")
	d.mark_ours(theirs)
	t.check(crowd.risen_spared(theirs), "a crusader turned to our side is passed over")
	TD._done(s)


## A whisper's attack order names a crusader foe and holds against the squad's own pick; a whispered crusader takes no ram crew job.
static func _whisper(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var mine: Person = d.ours[0].members()[0]
	var near_crusader: Person = d.halcyon[0].members()[0]
	var far_crusader: Person = d.halcyon[0].members()[1]
	mine.fold(Vector2(-20.0, 0.0))
	near_crusader.fold(Vector2(-19.0, 0.0))
	far_crusader.fold(Vector2(-16.0, 0.0))
	far_crusader.visible = true  # (a headless world has no camera: its figures are culled until one looks at them)
	t.check(MindWhisperFx.foe_ok(mine, far_crusader), "a crusader is a fair foe for the attack order")
	var took := mine.whisper_fight(far_crusader, MindWhisperFx.ATTACK_SECS, Person.SOLDIER_BLOW)
	TD._run(s, 2.0)
	t.check(took and mine.is_alive() and mine.mind == Person.Mind.FIGHT and mine.fight_target == far_crusader, "the whispered one keeps his crusader foe, not the nearer one (%s)" % [mine.fight_target])
	# No crew job for a whispered crusader.
	for sq in d.halcyon:
		if d._role[sq] == "line":
			for p in sq.members():
				p.whisper(p.ground_pos, 20.0)
	t.check(d._new_crew().is_empty(), "a whispered footman is sent to no crew")
	TD._done(s)


## Discord on a squad's figures: they count as fled (half a death, spec 6.2) until it wears off; the squad does not take them back.
static func _discord(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var sq: WarSquad = null
	for q in d.halcyon:
		if d._role[q] == "line" and q.alive() >= 4:
			sq = q
			break
	var before := d.morale.theirs
	var hit := 0
	for p in sq.members():
		if hit < 3:
			p.confuse(15.0)
			hit += 1
	TD._run(s, 1.0)
	t.check(sq.fled() == 3, "three discorded figures count as fled (%d)" % sq.fled())
	t.check(d.morale.theirs < before, "and Halcyon's spirit pays (%.1f -> %.1f)" % [before, d.morale.theirs])
	TD._run(s, 20.0)
	t.check(sq.fled() == 0, "when it wears off they are the squad's again (%d)" % sq.fled())
	TD._done(s)


## Leaving Is Prohibited holds the ram itself, through the director's own crowd.
static func _leaving(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var crowd: Crowd = s.crowd
	TD._run(s, 3.0)
	var held := d.ram.road_progress()
	var zone := LawZone.circle(d.ram.ground_pos, 3.0, [LawZone.NO_LEAVING] as Array[StringName], 30.0)
	crowd.add_law(zone)
	TD._run(s, 6.0)
	t.check(d.ram.road_progress() == held, "inside Leaving Is Prohibited the ram stays put (%.2f)" % d.ram.road_progress())
	crowd.remove_law(zone)
	TD._run(s, 3.0)
	t.check(d.ram.road_progress() > held, "and rolls again when the law is lifted")
	TD._done(s)


## Skylift refuses the ram ("TOO HEAVY TO LIFT", nothing paid) and lifts the Champion, through the real effect.
static func _skylift(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var rules: Rules = s.rules
	var bf := FxStage.make(7)
	var ctx := bf.ctx
	ctx.env = s.env
	ctx.field = s.field
	ctx.crowd = s.crowd
	ctx.rules = rules
	rules.free_play = true
	rules.loadout = PackedStringArray(["skylift"])
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline: return FxTimeline.cast(sc, ctx, g, e)
	var why := [""]
	rules.cast_refused.connect(func(_slot: int, reason: String) -> void: why[0] = reason)
	var ram_fx: FxTimeline = rules.cast(0, d.ram.ground_pos, {"to": d.ram.ground_pos + Vector2(4.0, 0.0)})
	t.check(ram_fx == null and why[0] == "heavy" and d.refused_words(0, why[0]) == "TOO HEAVY TO LIFT", "Skylift on the ram is refused as too heavy (%s)" % why[0])
	why[0] = ""
	d._arrive_champion()
	var fx: FxTimeline = rules.cast(0, d.champion.ground_pos, {"to": d.champion.ground_pos + Vector2(4.0, 0.0)})
	t.check(fx != null and why[0] == "", "Skylift on the Champion is allowed")
	if fx != null:
		fx._process(fx.duration + 1.0)
	FxStage.drop(bf)
	TD._done(s)


## Flagellants and the Champion ignore fear; a footman does not.
static func _fear(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	d._arrive_champion()
	var flagellant: Person = null
	var footman: Person = null
	for sq in d.halcyon:
		for p in sq.members():
			var unit := String(sq._unit.get(p, ""))
			if unit == WarUnits.H5 and flagellant == null:
				flagellant = p
			elif unit == WarUnits.H1 and footman == null:
				footman = p
	t.check(footman != null, "the muster has footmen")
	for p in [flagellant, d.champion]:
		if p == null:
			continue
		p.panic(p.ground_pos + Vector2(0.5, 0.0), 3.0)
		t.check(p.mind != Person.Mind.PANIC and p.mind != Person.Mind.FLEE, "%s ignores fear (%s)" % ["the Champion" if p == d.champion else "the flagellant", Person.Mind.keys()[p.mind]])
	t.check(flagellant != null, "the muster has flagellants")
	footman.panic(footman.ground_pos + Vector2(0.5, 0.0), 3.0)
	t.check(footman.mind == Person.Mind.PANIC or footman.mind == Person.Mind.FLEE, "a footman does not (%s)" % Person.Mind.keys()[footman.mind])
	TD._done(s)


## Eminent Domain's and Erasing Distance's cleared street (WalkGrid.open_street) leaves the wall, the stream, the wood and the tents solid.
static func _wall(t) -> void:
	var s := TD._world(1)
	var grid: WalkGrid = s.grid
	var wall := WarField.WALL
	t.check(City.current().fixed_solids().has(wall), "the War Field names its wall a fixed solid")
	t.check(not grid.walkable(wall.get_center()), "the wall stands closed")
	grid.open_street(Vector2(20.0, 0.0), Vector2(1.0, 0.0), 25.0, 2.0)
	t.check(not grid.walkable(Vector2(wall.position.x + 1.0, -6.0)) and not grid.walkable(Vector2(wall.position.x + 2.0, 8.0)), "a street cleared through the wall leaves it solid")
	t.check(grid.walkable(Vector2(25.0, 1.0)), "but opens the open ground")
	TD._done(s)
	City.use(&"aldermere")
	var town_grid_ok := City.current().fixed_solids().is_empty()
	t.check(town_grid_ok, "a town has no fixed solids")


## Eminent Domain still clears a street through a town's own blockers (the War Field's fixed solids are the field's only).
static func _town_street(t) -> void:
	City.use(&"aldermere")
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var shut := Vector2.INF
	for g: Rect2 in City.current().blockers():
		if not grid.walkable(g.get_center()):
			shut = g.get_center()
			break
	t.check(shut != Vector2.INF, "the town has a blocked yard to clear a street through")
	if shut != Vector2.INF:
		grid.open_street(shut - Vector2(3.0, 0.0), Vector2(1.0, 0.0), 6.0, 1.0)
		t.check(grid.walkable(shut), "a street cleared through a town's yard opens it")
	env.clear()
	env.free()
	town.free()


## Overlapping casts (CW-W1b): a lingering effect counts toward the cast that is current when it lands, so cast 1's late hit during cast 3 is cast 3's
## blow and wound, and cast 3's own hit after it counts for nothing.
static func _overlap(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var ram: WarRam = d.ram
	TD._run(s, 5.0)
	d.cast_begin("cinder", ram.ground_pos)  # cast 1
	ram.die(&"fire")
	ram.tick(0.5)
	d.cast_begin("smite", ram.ground_pos)  # cast 2 (no hit on the ram)
	ram.tick(0.5)
	d.cast_begin("rot", ram.ground_pos)  # cast 3
	ram.die(&"fire")  # cast 1's embers still burning
	ram.tick(0.5)
	ram.die(&"rot")  # cast 3's own hit
	t.check(ram.blows_left() == 1, "a late hit of cast 1 uses cast 3's blow, and cast 3's own hit adds none (%d left)" % ram.blows_left())
	TD._done(s)


## CW-W8: the god's own powers never strike our host: Tempest and Evernight cast on our line leave every militiaman, veteran and the Prophet alive and our
## morale unchanged; a crusader's blade still kills one of ours.
static func _god_spares_ours(t) -> void:
	for key in ["tempest", "evernight"]:
		var s := TD._world(1)
		var d: CrusadeDirector = s.d
		var rules: Rules = s.rules
		var bf := FxStage.make(7)
		var ctx := bf.ctx
		ctx.env = s.env
		ctx.field = s.field
		ctx.crowd = s.crowd
		ctx.rules = rules
		rules.free_play = true
		rules.loadout = PackedStringArray([key])
		rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline: return FxTimeline.cast(sc, ctx, g, e)
		var line := Vector2.INF
		for sq in d.ours:
			if d._role[sq] == "line":
				line = sq.centre()
				break
		var before := d.living(d.ours)
		var morale := d.morale.ours
		var fx: FxTimeline = rules.cast(0, line, {"to": line + Vector2(3.0, 0.0), "dir": Vector2(1.0, 0.0)})
		t.check(fx != null, "%s casts on our line" % key)
		if fx != null:
			TD._run(s, minf(fx.duration + 2.0, 20.0), func() -> void: fx._process(TD.DT))
		t.check(d.living(d.ours) == before and d.prophet.is_alive(), "%s leaves our whole host alive (%d of %d)" % [key, d.living(d.ours), before])
		t.check(d.morale.ours == morale, "%s costs our morale nothing (%.1f -> %.1f)" % [key, morale, d.morale.ours])
		if key == "tempest":
			var mine: Person = d.ours[0].members()[0]
			mine.health = 0.5
			var blade: Person = null
			for hs in d.halcyon:
				for hp in hs.members():
					if blade == null and hp.is_alive():
						blade = hp
			mine.hurt(5.0, blade)
			t.check(not mine.is_alive(), "but a crusader's blade still kills one of ours")
		FxStage.drop(bf)
		TD._done(s)


## A priest or a ram a power burnt out and freed is no error for the sanctum or a crew's order.
static func _freed(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	TD._run(s, 40.0)
	var priest: Person = d.priests[0]
	d.sanctum.step(0.1)
	d.crowd.soldiers.erase(priest)
	(s.field as EnemyField).remove(priest)
	priest.free()
	d.sanctum.step(0.1)
	t.check(not d.sanctum.at_priest(Vector2.ZERO), "a freed priest is no priest (the sanctum steps on)")
	var crew: WarSquad = d._crew_squad
	var ram: WarRam = d.ram
	(s.field as EnemyField).remove(ram)
	ram.free()
	d.ram = null
	crew.step(0.5)
	t.check(crew._point() == Vector2.INF, "a crew ordered to a freed ram has no point to walk to")
	TD._done(s)


## dominion_parts: an Icon over a thing that has since been freed frees itself, with no script error (`is` on a freed instance is an error).
static func _icon_over_freed(t) -> void:
	var icon := DominionParts.Icon.new()
	var thing := Node2D.new()
	icon.over = thing
	thing.free()
	icon._process(0.1)
	t.check(icon.is_queued_for_deletion(), "an icon over a freed figure frees itself")
	icon.free()
