extends RefCounted
## The town's dogs and cats (Discord idea "Animals", AnimalPack): they are spawned round the citizens' haunts in six
## breeds, wander without touching anyone, run from a danger and die under a strike; the mind powers turn them --
## Madness Bloom sends them biting (a soldier cuts them down), Congregation gathers them, Clear Mind sits them -- and
## nothing they do lights a fire. With AnimalPack.enabled off there are none, so the references never see them.

const CM := preload("res://tests/test_clear_mind.gd")


static func run(t) -> void:
	_off(t)
	AnimalPack.enabled = true
	_spawn_and_wander(t)
	_danger(t)
	_madness(t)
	_gather_and_trance(t)
	_stuck(t)
	_no_treading(t)
	_goes_evenly(t)
	_night(t)
	_lives(t)
	AnimalPack.enabled = false


static func _off(t) -> void:
	AnimalPack.enabled = false
	var made := CM._setup()
	t.check((made[0] as Crowd).animals == null, "with AnimalPack.enabled off the town has no animals")
	CM._done(made)


static func _spawn_and_wander(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var grid: WalkGrid = made[2]
	var pack := crowd.animals
	t.check(pack != null and pack.animals.size() >= AnimalPack.MIN and pack.animals.size() <= AnimalPack.MAX,
		"the town has its dogs and cats (%d)" % (pack.animals.size() if pack != null else -1))
	if pack == null:
		CM._done(made)
		return
	var breeds := {}
	var dogs := 0
	for a in pack.animals:
		breeds[a.breed] = true
		dogs += 1 if a.is_dog() else 0
		t.check(grid.walkable(a.ground_pos), "an animal starts on walkable ground")
	t.check(breeds.size() >= 4 and dogs > 0 and dogs < pack.animals.size(), "dogs and cats of several breeds (%d breeds, %d dogs)" % [breeds.size(), dogs])
	var before: Array = []
	for p in crowd.citizens:
		before.append([p.ground_pos, p.mind, p.health])
	var start: Array = []
	for a in pack.animals:
		start.append(a.ground_pos)
	for i in 300:
		pack.step(0.05)
	var moved := 0
	var off_grid := 0
	for i in pack.animals.size():
		var a: Animal = pack.animals[i]
		moved += 1 if a.ground_pos.distance_to(start[i]) > 0.2 else 0
		off_grid += 0 if grid.walkable(a.ground_pos) else 1
	t.check(moved > pack.animals.size() / 3, "they wander about (%d of %d moved)" % [moved, pack.animals.size()])
	t.check(off_grid == 0, "and never onto a building or water (%d off)" % off_grid)
	var same := true
	for i in crowd.citizens.size():
		var p: Person = crowd.citizens[i]
		same = same and p.ground_pos == before[i][0] and p.mind == before[i][1] and p.health == before[i][2]
	t.check(same, "wandering animals touch nobody")
	CM._done(made)


static func _danger(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var pack := crowd.animals
	var grid: WalkGrid = made[2]
	var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var near: Animal = pack.animals[0]
	var close: Animal = pack.animals[1]
	near.ground_pos = at + Vector2(1.8, 0.0)
	close.ground_pos = at + Vector2(0.2, 0.0)
	crowd.threats.register(at, 1.0, 0.8, 5.0, 4.0, 6.0, &"meteor")
	pack.step(0.3)
	t.check(not close.is_alive(), "an animal under a strike dies")
	t.check(near.is_alive() and near.state == Animal.State.FLEE, "one beside it runs")
	CM._done(made)


static func _madness(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var grid: WalkGrid = made[2]
	var field: EnemyField = made[3]
	var ctx: FxContext = made[5]
	var pack := crowd.animals
	var i := 0
	for person in crowd.citizens + crowd.soldiers:
		person.ground_pos = Vector2(-27.0 + float(i % 20) * 0.3, -27.0 + float(i / 20) * 0.3)
		i += 1
	for a in pack.animals:
		a.ground_pos = Vector2(27, 27)
	var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var dog: Animal = null
	for a in pack.animals:
		if a.is_dog():
			dog = a
			break
	dog.ground_pos = at
	var victim: Person = crowd.citizens[0]
	victim.ground_pos = at + Vector2(1.2, 0.0)
	victim.mind = Person.Mind.CALM
	var rng_before := ctx.rng.state
	var fx: MadnessBloomFx = FxTimeline.cast(load("res://src/fx/curse/madness_bloom.gd"), ctx, at + Vector2(0.3, 0.0))
	fx._process(MadnessBloomFx.ANIMAL_DELAY + 0.05)
	t.check(dog.state == Animal.State.ATTACK and dog.hypnotized(), "Madness Bloom turns a dog in its circle")
	var fires_before := crowd.fires.fires.size()
	var health := victim.health
	for k in 80:
		pack.step(0.05)
	t.check(victim.health < health, "it goes for the nearest and bites (%.2f -> %.2f)" % [health, victim.health])
	t.check(crowd.threats.active_count() > 0, "the town sees the danger")
	var fires_after := crowd.fires.fires.size()
	t.check(fires_after == fires_before, "nothing is set alight")
	var guard: Person = crowd.soldiers[0]
	guard.ground_pos = dog.ground_pos + Vector2(0.2, 0.0)
	for k in 40:
		pack.step(0.05)
	t.check(not dog.is_alive(), "a soldier beside it cuts it down")
	t.check(field.alive().size() > 0 and rng_before != null, "the people are still there")
	fx.queue_free()
	CM._done(made)


static func _gather_and_trance(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var grid: WalkGrid = made[2]
	var ctx: FxContext = made[5]
	var pack := crowd.animals
	var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var cat: Animal = null
	for a in pack.animals:
		if not a.is_dog():
			cat = a
			break
	cat.ground_pos = at + Vector2(2.0, 0.0)
	t.check(AnimalPack.cast(ctx, at, 3.0, Animal.Spell.GATHER, 10.0, null, at) >= 1 and cat.state == Animal.State.GATHER,
		"a gathering power draws the cat")
	for k in 100:
		pack.step(0.05)
	t.check(cat.ground_pos.distance_to(at) < 0.6, "it walks to the place (%.2f away)" % cat.ground_pos.distance_to(at))
	for k in 200:
		pack.step(0.05)
	t.check(not cat.hypnotized(), "and is free again when the hold ends")
	var fx: ClearMindFx = FxTimeline.cast(load("res://src/fx/dominion/clear_mind.gd"), ctx, at)
	fx._process(ClearMindFx.T_CAST + 0.05)
	t.check(cat.state == Animal.State.TRANCE, "Clear Mind sits it in a trance")
	var p0 := cat.ground_pos
	for k in 40:
		pack.step(0.05)
	t.check(cat.ground_pos == p0, "and it stays put")
	fx.queue_free()
	CM._done(made)


## A goal behind a wall: it does not walk on the spot for ever (sliding to and fro along the wall) but gives up, and
## standing still never shows the walk.
static func _stuck(t) -> void:
	var made := CM._setup()
	var grid: WalkGrid = made[2]
	var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var wall := Vector2.INF
	for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		for k in range(1, 40):
			var q: Vector2 = at + dir * (k * 0.25)
			if not grid.walkable(q):
				wall = q + dir * 0.6
				at = q - dir * 1.2
				break
		if wall != Vector2.INF:
			break
	t.check(wall != Vector2.INF, "there is a wall near the square to walk into")
	var a := Animal.new()
	a.ground_pos = grid.nearest_walkable(at)
	var gave_up := false
	var moving_frames := 0
	for k in 80:
		if a.walk_to(wall + Vector2(0.3, 0.4), 0.05, grid):
			gave_up = true
			break
		a.tick_visual(0.05)
	t.check(gave_up and a.blocked, "walking into a wall it gives up rather than walk on the spot")
	for k in 5:
		a.tick_visual(0.05)
	for k in 10:
		a.tick_visual(0.05)
		moving_frames += 1 if a._pose_now() == &"walk" else 0
	t.check(moving_frames == 0, "and standing still it does not show the walk")
	a.free()
	CM._done(made)


## In the picture (Person.smooth) a dog at somebody's heel, which steps in one frame and waits in the next, goes evenly and does not turn its
## head to and fro; where it is by the rules is the same, and when it stops it is drawn there.
static func _goes_evenly(t) -> void:
	var at := []
	for smooth in [false, true]:
		var was := Person.smooth
		Person.smooth = smooth
		var made := CM._setup()
		var pack: AnimalPack = (made[0] as Crowd).animals
		var dog: Animal = pack.animals.filter(func(a: Animal) -> bool: return a.is_dog())[0]
		pack.animals = [dog] as Array[Animal]
		dog.state = Animal.State.TRANCE  # (the pack leaves it alone: the test steps it)
		dog.spell_left = 0.0
		var from := dog.ground_pos
		var trail := PackedVector2Array()
		var turns := 0
		for i in 120:
			var face := dog.facing
			if i % 2 == 0:  # straight up the screen, a hair to the left and to the right in turns
				dog.walk_to(dog.ground_pos + Vector2(-1.0, -1.0) + Vector2(0.02, -0.02) * (1.0 if i % 4 == 0 else -1.0), 1.0 / 60.0, null)
			pack.step(1.0 / 60.0)
			trail.append(dog.position)
			turns += int(i > 10 and dog.facing != face)
		at.append(dog.ground_pos)
		if smooth:
			var even := (trail[119] - trail[59]) / 60.0
			var worst := 0.0
			for i in range(60, 120):
				worst = maxf(worst, (trail[i] - trail[i - 1] - even).length())
			t.check(even.length() > 0.1 and worst < even.length() * 0.35, "a dog at heel goes evenly (at most %.2f px off its step of %.2f)" % [worst, even.length()])
			t.check(turns == 0, "and looks where it goes (%d turns)" % turns)
			for i in 60:
				pack.step(1.0 / 60.0)
			t.check(dog.position.distance_to(Iso.ground_to_screen(dog.ground_pos)) < 0.01, "when it stops it is drawn where it is")
			dog.ground_pos = from + Vector2(3.0, 0.0)
			pack.step(1.0 / 60.0)
			t.check(dog.lag == Vector2.ZERO, "set down elsewhere it is there at once")
		CM._done(made)
		Person.smooth = was
	t.check(at[0] == at[1], "and the rules have it in the same place either way")


## At night (the NIGHT look) dogs mostly lie down to sleep and keep near home; cats prowl, roaming farther than by day.
## On a quiet day no dog or cat runs on the spot: one whose way leads it to and fro before a wall gives up and sits down.
static func _no_treading(t) -> void:
	var made := CM._setup()
	var pack := (made[0] as Crowd).animals
	var spot := {}  # animal -> [where it was, how long it has walked without getting away from there]
	var longest := 0.0
	var walked := 0.0
	for i in 60 * 60:
		pack.step(1.0 / 60.0)
		for a in pack.animals:
			if a._since_move != 0.0:
				continue
			walked += 1.0 / 60.0
			if not spot.has(a) or a.ground_pos.distance_to(spot[a][0]) > 0.3:
				spot[a] = [a.ground_pos, 0.0]
			spot[a][1] += 1.0 / 60.0
			longest = maxf(longest, spot[a][1])
	t.check(walked > 20.0, "the animals walk about for a minute (%.0f s in all)" % walked)
	t.check(longest < 3.0, "and none of them runs on the spot (%.1f s at the most)" % longest)
	CM._done(made)


static func _night(t) -> void:
	var made := CM._setup()
	var pack: AnimalPack = (made[0] as Crowd).animals
	var dog: Animal = null
	var cat: Animal = null
	for a in pack.animals:
		if a.is_dog() and dog == null:
			dog = a
		elif not a.is_dog() and cat == null:
			cat = a
	var was = TownLook.active
	var lies := [0, 0]
	for night in [false, true]:
		TownLook.active = Town.Look.NIGHT if night else Town.Look.DAY
		for k in 200:
			lies[1 if night else 0] += 1 if pack._pick_idle(dog) == &"lie" else 0
	t.check(AnimalPack.is_night(), "the NIGHT look is night to the animals")
	t.check(lies[1] > 80 and lies[1] > lies[0] * 3, "at night a dog mostly lies down to sleep (%d of 200, by day %d)" % [lies[1], lies[0]])
	var cat_lies := 0
	for k in 200:
		cat_lies += 1 if pack._pick_idle(cat) == &"lie" else 0
	t.check(cat_lies < lies[1] / 2, "a cat sleeps far less at night (%d of 200)" % cat_lies)
	var reach := [0.0, 0.0]
	for night in [false, true]:
		TownLook.active = Town.Look.NIGHT if night else Town.Look.DAY
		for k in 100:
			cat.home = cat.ground_pos
			pack._next_errand(cat)
			reach[1 if night else 0] = maxf(reach[1 if night else 0], cat.goal.distance_to(cat.home))
	t.check(reach[1] > reach[0], "a cat roams farther at night (%.1f against %.1f)" % [reach[1], reach[0]])
	TownLook.active = was
	CM._done(made)


## The longest one picture stands while `a` waits `seconds` in the pose `idle`, and the poses it goes through.
static func _watch(a: Animal, idle: StringName, seconds: float) -> Array:
	a.state = Animal.State.WANDER
	a.idle = idle
	a.wait = seconds
	a._since_move = 99.0
	a._pose = &""
	a._beat = &""
	var poses := {}
	var shown := -1
	var stood := 0.0
	var longest := 0.0
	while a.wait > 0.0:
		a.wait -= 0.05
		a.tick_visual(0.05)
		poses[a._pose] = int(poses.get(a._pose, 0)) + 1
		stood = stood + 0.05 if a._shown == shown else 0.0
		shown = a._shown
		longest = maxf(longest, stood)
	return [longest, poses]


## A waiting animal is no picture (the user, 2026-12-29: "it looks like they're freezing"): it looks round, scratches or washes, breathes in its
## sleep with a Zzz, and stretches as it wakes. Every breed has the clips, and none of it draws a number from the pack.
static func _lives(t) -> void:
	for b: Animal.Breed in Animal.DOGS + Animal.CATS:
		var sh := Animal.sheet(b)
		var clips := [Animal.Row.LOOK, Animal.Row.STRETCH, Animal.Row.SLEEP, Animal.Row.BREATH, Animal.Row.SCRATCH if b in Animal.DOGS else Animal.Row.WASH]
		t.check(clips.all(func(r: int) -> bool: return Animal.has_row(sh, r)), "%s has its idle clips" % Animal.Breed.keys()[b])
	for b: Animal.Breed in [Animal.Breed.HOUND, Animal.Breed.TABBY]:
		var a := Animal.new()
		a.breed = b
		a.ground_pos = Vector2(1.5, 2.5)
		var who: String = Animal.Breed.keys()[b]
		var sat := _watch(a, &"sit", 40.0)
		var groom := &"scratch" if a.is_dog() else &"wash"
		t.check(float(sat[0]) < 2.5, "%s never sits like a picture for long (%.1f s)" % [who, sat[0]])
		t.check((sat[1] as Dictionary).has(&"look") and (sat[1] as Dictionary).has(groom), "%s looks round and grooms itself (%s)" % [who, sat[1].keys()])
		var slept := _watch(a, &"lie", 12.0)
		t.check((slept[1] as Dictionary).has(&"breath") and float(slept[0]) < 2.0, "%s breathes in its sleep (%.1f s)" % [who, slept[0]])
		t.check(a._pose == &"stretch", "%s stretches as it wakes (%s)" % [who, a._pose])
		a.idle = &"lie"
		a.wait = 30.0
		a._beat = &""
		for i in 60:
			a.tick_visual(0.05)
		t.check(a.asleep(), "%s is fast asleep after three seconds" % who)
		a._since_move = 0.0
		a.tick_visual(0.05)
		t.check(not a.asleep(), "%s is awake as soon as it steps" % who)
		a.state = Animal.State.TRANCE
		a._since_move = 99.0
		var held := {}
		for i in 100:
			a.tick_visual(0.05)
			if i > 40:
				held[a._shown] = true
		t.check(held.size() == 1, "%s in a trance sits like a stone (%d pictures)" % [who, held.size()])
		a.free()
	var other := Animal.new()  # the other side's have none of these clips: they stand as they always did
	other.breed = Animal.Breed.HELLHOUND
	t.check(not Animal.has_row(Animal.sheet(other.breed), Animal.Row.LOOK), "a hellhound has no town dog's clips")
	other.idle = &"sit"
	other.wait = 5.0
	other.tick_visual(0.05)
	t.check(other._pose == &"sit" and other._beat == &"", "and sits as it always did")
	other.free()
