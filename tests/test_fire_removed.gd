extends RefCounted
## A burning building taken off the map while it burns (Skylift lifting a stall Hellspark set alight: EnvironmentField.remove()
## frees it): the fire is forgotten at once -- no count, its crew stands down, a guard's fire job is let go -- and nothing reads
## the freed building afterwards. A building freed without a word (remove(s, false), a teardown) is dropped on the next step.
## (Usurper Passage gate 2026-12-11: the typed `for s: Structure in fires.keys()` threw "previously freed" every step, 431 times in
## one run, and GuardJobs.prune/kind_of threw on the guard's record.)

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
	crowd.alarms.stage = crowd.profile.fire_from
	return [crowd, env, world]


## The standing market stalls, in field order.
static func _stalls(env: EnvironmentField) -> Array:
	return env.structures().filter(func(s: Structure) -> bool:
		return s.kind == Structure.Kind.MARKET_STALL and not s.destroyed and FireManager.burns(s))


## Set `s` burning with a citizen fetching water for it and a guard on it as his fire job.
static func _burning_with_crew(crowd: Crowd, s: Structure, citizen: Person, guard: Person) -> void:
	var fm := crowd.fires
	fm.ignite(s, 0.5)
	for p: Person in [citizen, guard]:
		p.mind = Person.Mind.CALM
		p._goal = Vector2.INF
		p.ground_pos = crowd._spot_near(s.center() + Vector2(0.0, 2.0), 0.3)
		fm.enlist(p, s)
	crowd.guard_jobs.take(guard, s)


static func _steps(crowd: Crowd, n: int) -> void:
	for i in n:
		crowd.fires.step(DT)
		crowd.guard_jobs.prune()
		crowd.guard_jobs.kind_of(crowd.soldiers[0])


static func run(t) -> void:
	var made := _setup()
	var crowd: Crowd = made[0]
	var env: EnvironmentField = made[1]
	var fm := crowd.fires
	var stalls := _stalls(env)
	t.check(stalls.size() >= 2, "the town has two burnable market stalls (%d)" % stalls.size())
	if stalls.size() < 2:
		crowd.clear()
		(made[2] as Node).free()
		return
	var citizen: Person = crowd.citizens[0]
	var guard: Person = crowd.soldiers[0]

	# Lifted whole (Skylift): announced, freed at once.
	var lifted: Structure = stalls[0]
	_burning_with_crew(crowd, lifted, citizen, guard)
	var set_on: bool = fm.is_burning(lifted) and citizen.assist_fire == lifted and guard.assist_fire == lifted \
			and crowd.guard_jobs.job_of(guard) == lifted
	var counts := [fm.doused_out, fm.burned_down]
	env.remove(lifted)
	t.check(set_on, "lifted: the stall burns with its crew on it before it is taken")
	t.check(fm.fires.size() == 0, "lifted: its fire is forgotten the moment it is taken (%d fires)" % fm.fires.size())
	t.check(citizen.assist_fire == null and guard.assist_fire == null, "lifted: its crew holds nothing of it")
	t.check(crowd.guard_jobs.job_of(guard) == null, "lifted: the guard's fire job is let go")
	_steps(crowd, 10)
	t.check([fm.doused_out, fm.burned_down] == counts, "lifted: neither doused nor burned down (%s)" % [[fm.doused_out, fm.burned_down]])
	t.check(crowd.guard_jobs.kind_of(guard) == -1, "lifted: the guard is on no job")

	# Freed without a word (remove(s, false)): dropped on the next step, read by nothing.
	var gone: Structure = stalls[1]
	_burning_with_crew(crowd, gone, citizen, guard)
	set_on = fm.is_burning(gone) and crowd.guard_jobs.job_of(guard) == gone
	env.remove(gone, false)
	_steps(crowd, 10)
	t.check(set_on, "unannounced: the stall burns with its crew on it before it is freed")
	t.check(fm.fires.size() == 0, "unannounced: a freed building's fire is dropped (%d fires)" % fm.fires.size())
	t.check(crowd.guard_jobs.job_of(guard) == null, "unannounced: the guard's record of it is dropped")
	t.check(citizen.mind != Person.Mind.ASSIST and guard.mind != Person.Mind.ASSIST, "unannounced: its crew stands down")

	crowd.clear()
	(made[2] as Node).free()
