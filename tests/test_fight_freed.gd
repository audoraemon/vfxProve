extends RefCounted
## A fight whose target is freed mid-fight (a body that fades and frees itself, one led out of the map): the fighter neither throws nor
## hangs on it. Set on that one alone (TARGET_ONLY) his fight ends; a frenzy (ANYONE) drops it and looks again. (t2review C: the
## typed Person argument of Person._fightable() threw on a freed target every frame, 900+ errors in one Madness run.)

const DT := 0.1


static func _setup() -> Array:
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd.spawn()
	return [crowd, env, grid, field, world]


## Everyone far off in a corner, out of every reach.
static func _clear_town(crowd: Crowd) -> void:
	var i := 0
	for person in crowd.citizens + crowd.soldiers:
		person.ground_pos = Vector2(-27.0 + float(i % 20) * 0.3, -27.0 + float(i / 20) * 0.3)
		person.mind = Person.Mind.CALM
		i += 1


## Take `p` out of the crowd and the field, and free him now (as a faded body frees itself).
static func _free_now(crowd: Crowd, field: EnemyField, p: Person) -> void:
	field.remove(p)
	crowd.citizens.erase(p)
	crowd.soldiers.erase(p)
	p.free()


static func run(t) -> void:
	var made := _setup()
	var crowd: Crowd = made[0]
	var grid: WalkGrid = made[2]
	var field: EnemyField = made[3]
	_clear_town(crowd)
	var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())

	for rule: int in [Person.FightRule.TARGET_ONLY, Person.FightRule.ANYONE]:
		var fighter: Person = crowd.citizens[0]
		var target: Person = crowd.citizens[1]
		fighter.ground_pos = at
		target.ground_pos = grid.nearest_walkable(at + Vector2(3.0, 0.0))
		fighter.fight(target, 20.0, 0.01, rule)
		for i in 3:
			fighter.tick(DT)
		var set_on := fighter.mind == Person.Mind.FIGHT and fighter.fight_target == target
		_free_now(crowd, field, target)
		for i in 10:
			fighter.tick(DT)
		var name := "TARGET_ONLY" if rule == Person.FightRule.TARGET_ONLY else "ANYONE"
		t.check(set_on, "%s: the fighter is set on his target before it is freed" % name)
		t.check(fighter.fight_target == null, "%s: a freed target is dropped (no one read off it)" % name)
		if rule == Person.FightRule.TARGET_ONLY:
			t.check(fighter.mind != Person.Mind.FIGHT, "TARGET_ONLY: the fight ends when the one it was set on is freed (mind %d)" % fighter.mind)
		else:
			t.check(fighter.mind == Person.Mind.FIGHT, "ANYONE: a frenzy goes on looking for someone else (mind %d)" % fighter.mind)
			fighter.stop_fighting()
		_clear_town(crowd)

	crowd.clear()
	(made[4] as Node).free()
