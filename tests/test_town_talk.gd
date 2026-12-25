extends RefCounted
## Town Talk Task 3: citizens standing together make a talk -- a topic, a mark, lines once it is opened -- and shout at a
## danger. It moves nobody and draws none of their random numbers; only how a talking person is drawn changes.

const CM := preload("res://tests/test_clear_mind.gd")

## Daily rows of the test's own, so what a pair may say does not hang on the words in TalkText.
const DAILY: Array = [
	{"topic": &"daily", "lines": ["one.", "two."]},
	{"topic": &"daily", "lines": ["three.", "four."]},
	{"topic": &"daily", "lines": ["five.", "six."]},
	{"topic": &"daily", "lines": ["seven.", "eight."]},
	{"topic": &"daily", "lines": ["nine.", "ten."]},
	{"topic": &"daily", "lines": ["eleven.", "twelve."]},
]


static func run(t) -> void:
	_allowed(t)
	_nothing_moves(t)
	_pair(t)
	_ends(t)
	_parked(t)
	_freed(t)
	_held(t)
	_no_repeat(t)
	_topics(t)
	_half(t)
	_lazy(t)
	_role_speaks_first(t)
	_shouts(t)
	_solo(t)
	_faithful(t)
	_many(t)
	_one_a_step(t)
	_listed_role(t)
	_roof(t)
	_third_frame(t)
	_main_done(t)
	_reads_again(t)
	_child_group(t)
	_child_alone(t)
	_unseen_fall(t)
	_hushed_shouts(t)
	_fall_words(t)
	_screen(t)
	_shares(t)
	_no_hop(t)
	TownTalk.open_all = false


## A town with everybody indoors but `count` calm citizens standing side by side, `apart` units from the first, in the
## market; and a talk over it.
static func _town(count := 2, apart := 0.4) -> Array:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var grid: WalkGrid = made[2]
	var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var people: Array = []
	for i in crowd.citizens.size():
		var p: Person = crowd.citizens[i]
		p.inside = i >= count
		if i < count:
			_stand(p, at + Vector2(apart * i, 0.0))
			people.append(p)
	var memory := TownMemory.new().setup("warning", [], false, -1)
	memory.watch(crowd, made[1], made[3])
	var talk := TownTalk.new().setup(crowd, memory, 5)
	return [made, crowd, talk, people, at]


static func _stand(p: Person, at: Vector2) -> void:
	p.inside = false
	p.mind = Person.Mind.CALM
	p._goal = Vector2.INF
	p.statuses.clear()
	p.profile.role = CitizenProfile.Role.RESIDENT
	p.profile.faith = CitizenProfile.Faith.NONE
	p.ground_pos = at
	p._sync_position()


static func _end(world: Array) -> void:
	var talk: TownTalk = world[2]
	talk.clear()
	talk.free()
	CM._done(world[0])
	TownTalk.open_all = false


static func _run(talk: TownTalk, seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		talk.step(0.05)


## The talk `p` is in, or null.
static func _of(talk: TownTalk, p: Variant) -> TownTalk.Talk:
	for t: TownTalk.Talk in talk.talks:
		if t.people.has(p):
			return t
	return null


static func _allowed(t) -> void:
	TownTalk.enabled = true
	t.check(not TownTalk.allowed(PackedStringArray(["--flow-test"])), "no talk under --flow-test")
	t.check(TownTalk.allowed(PackedStringArray(["--bench", "--talk"])), "--talk asks for it")
	t.check(not TownTalk.allowed(PackedStringArray()), "no talk headless")
	# T-R24: one rule for every tool. Said here as a windowed run, the game's own or a script's.
	t.check(TownTalk.allowed(PackedStringArray(), false, false) and TownTalk.allowed(PackedStringArray(["--play=warning", "--dev"]), false, false),
		"the game in a window has talk")
	t.check(not TownTalk.allowed(PackedStringArray(), true, false), "a script's run (-s) has none")
	t.check(TownTalk.allowed(PackedStringArray(["--talk"]), true, false), "unless it asks")
	for arg: String in ["--capture", "--capture-descend=x", "--capture-descend-real=x", "--show=hub", "--shots", "--shots=dir",
			"--flow-test", "--mission-test", "--bench"]:
		t.check(not TownTalk.allowed(PackedStringArray([arg]), false, false), "none under %s" % arg)
		t.check(TownTalk.allowed(PackedStringArray([arg, "--talk"]), false, false), "%s with --talk has it" % arg)
	TownTalk.forced = true
	t.check(TownTalk.allowed(PackedStringArray()), "a test can force it")
	TownTalk.enabled = false
	t.check(not TownTalk.allowed(PackedStringArray(["--talk"])), "nothing when it is not enabled")
	TownTalk.forced = false


static func _nothing_moves(t) -> void:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var memory := TownMemory.new().setup("warning", [], false, -1)
	memory.watch(crowd, made[1], made[3])
	var talk := TownTalk.new().setup(crowd, memory, 5)
	var before: Array = []
	for p in crowd.citizens:
		before.append([p.ground_pos, p.mind, p.stay_left, p.rng.state])
	var crowd_rng: int = crowd._rng.state
	TownTalk.open_all = true
	var most := 0
	for i in 1200:
		talk.step(0.05)
		most = maxi(most, talk.talks.size())
	var same := crowd._rng.state == crowd_rng
	for i in crowd.citizens.size():
		var p: Person = crowd.citizens[i]
		same = same and [p.ground_pos, p.mind, p.stay_left, p.rng.state] == before[i]
	t.check(same, "a minute of talk moves nobody and draws no number of theirs")
	t.check(most > 0, "and there was talk (%d at once)" % most)
	talk.clear()
	var still := true
	for p in crowd.citizens:
		still = still and not p.talking and p.draw_shift == Vector2.ZERO
	t.check(still and talk.talks.is_empty() and talk.shouts.is_empty(), "clear() leaves nobody talking")
	talk.free()
	CM._done(made)
	TownTalk.open_all = false


static func _pair(t) -> void:
	var w := _town(2, 0.0)
	var talk: TownTalk = w[2]
	var a: Person = w[3][0]
	var b: Person = w[3][1]
	_run(talk, 3.0)
	var held := _of(talk, a)
	t.check(talk.talks.size() == 1 and held != null and held.people.has(b), "two standing together make one talk")
	t.check(is_equal_approx(absf(a.draw_shift.x - b.draw_shift.x), 7.0), "drawn 7 px further apart (%s %s)" % [a.draw_shift, b.draw_shift])
	t.check(a.draw_shift.x == roundf(a.draw_shift.x) and b.draw_shift.x == roundf(b.draw_shift.x), "by whole pixels")
	t.check(a.talking and b.talking and a._facing == -b._facing and not a._back, "they face each other and talk")
	var right := a if a.position.x + a.draw_shift.x > b.position.x + b.draw_shift.x else b
	t.check(right._facing == -1, "the one on the right faces left")
	t.check(a._draw_origin.x == a.draw_shift.x, "the shift is where it is drawn from")
	t.check(a._own_art(13) and a._interact_anim() == 13, "standing in the talk pose")
	a._back = true
	a.talk_face(a.position + a.draw_shift)
	t.check(not a._back, "the middle of three turns round even with nobody to either side")
	_end(w)


static func _ends(t) -> void:
	for how: String in ["dead", "inside", "frightened", "given a goal", "moved away", "freed"]:
		var w := _town()
		var crowd: Crowd = w[1]
		var talk: TownTalk = w[2]
		var a: Person = w[3][0]
		var b: Person = w[3][1]
		TownTalk.open_all = true
		_run(talk, 2.0)
		t.check(_of(talk, a) != null and _of(talk, a).people.has(b), "%s: they talk first" % how)
		match how:
			"dead":
				b.state = DummyEnemy.State.DEAD
			"inside":
				b.inside = true
			"frightened":
				b.mind = Person.Mind.FLEE
			"given a goal":
				b._goal = b.ground_pos + Vector2(4.0, 0.0)
			"moved away":
				b.ground_pos += Vector2(3.0, 0.0)
			"freed":
				b.free()
		talk.step(0.05)
		t.check(_of(talk, a) == null and not a.talking, "%s ends the talk" % how)
		_run(talk, 0.3)
		t.check(a.draw_shift == Vector2.ZERO, "%s: and he is back where he stands" % how)
		t.check(how == "freed" or (not b.talking and b.draw_shift == Vector2.ZERO), "%s: the other too" % how)
		if how == "freed":
			crowd.citizens.remove_at(1)
		_end(w)


## A person freed at the other moments a talk reads its people: mid-search, as a line changes, as a danger lands, and
## before clear(). Any script error fails the suite.
static func _freed(t) -> void:
	for when: String in ["mid-search", "as a line changes", "as a danger lands", "before clear()"]:
		var w := _town(3, 0.2)
		var crowd: Crowd = w[1]
		var talk: TownTalk = w[2]
		var b: Person = w[3][1]
		TownTalk.open_all = true
		if when == "mid-search":
			talk.step(0.05)
			t.check(talk.talks.is_empty() and talk._found.size() == 3, "the search takes some frames")
			b.free()
			_run(talk, 1.0)
		else:
			_run(talk, 1.0)
			t.check(talk.talks.size() == 1, "%s: they talk first" % when)
			b.free()
			match when:
				"as a line changes":
					(talk.talks[0] as TownTalk.Talk).waited = 100.0
					talk.step(0.05)
				"as a danger lands":
					var points: Array[Vector2] = [w[4] as Vector2]
					crowd.danger_landed.emit("ember", points, 1.0)
				"before clear()":
					talk.clear()
		var whole := true
		for one: TownTalk.Talk in talk.talks:
			for p: Variant in one.people:
				whole = whole and is_instance_valid(p)
		t.check(whole, "%s: no talk keeps a freed person" % when)
		crowd.citizens.remove_at(1)
		_end(w)


## A parked person leaves the crowd alive, calm and where it stood, and nothing else would end its talk.
static func _parked(t) -> void:
	var w := _town()
	var crowd: Crowd = w[1]
	var talk: TownTalk = w[2]
	var a: Person = w[3][0]
	var b: Person = w[3][1]
	_run(talk, 1.0)
	crowd.park(b)
	talk.step(0.05)
	t.check(talk.talks.is_empty() and not a.talking and not b.talking, "a parked person talks no more")
	_run(talk, 0.3)
	t.check(b.draw_shift == Vector2.ZERO, "and is drawn where he stands")
	crowd.unpark(b, b.ground_pos)
	_end(w)


static func _held(t) -> void:
	var w := _town(4, 0.2)
	var crowd: Crowd = w[1]
	var talk: TownTalk = w[2]
	var held: Person = w[3][0]
	var tagged: Person = w[3][1]
	crowd.mission_holds.append(func(p: Person) -> bool: return p == held)
	crowd._thought_who = tagged
	crowd._thought_text = "JUST A STORM"
	crowd._thought_left = 1000.0
	TownTalk.open_all = true
	var never := true
	var others := false
	for i in 1200:
		talk.step(0.05)
		never = never and _of(talk, held) == null and _of(talk, tagged) == null
		others = others or not talk.talks.is_empty()
	t.check(never and others, "a held and a tagged person are never in a talk")
	_end(w)


static func _no_repeat(t) -> void:
	var w := _town()
	var talk: TownTalk = w[2]
	talk.rows = DAILY
	TownTalk.open_all = true
	var said: Array = []
	var last: TownTalk.Talk = null
	for i in 1200:
		talk.step(0.05)
		var now := _of(talk, w[3][0])
		if now != null and now != last:
			last = now
			said.append(now.lines[0])
	var seen := {}
	for line: String in said:
		seen[line] = true
	t.check(said.size() >= 3 and seen.size() == mini(said.size(), DAILY.size()), "no row twice while another is unused (%s)" % [said])
	_end(w)


static func _topics(t) -> void:
	var w := _town()
	var crowd: Crowd = w[1]
	var talk: TownTalk = w[2]
	var a: Person = w[3][0]
	talk.step_down = 0.0
	TownTalk.open_all = true
	_run(talk, 1.0)
	var at: Vector2 = w[4]
	var points: Array[Vector2] = [at + Vector2(1.0, 0.0)]
	crowd.danger_landed.emit("ember", points, 1.0)
	t.check(talk.talks.is_empty() and not a.talking, "a danger beside them ends the talk")
	_run(talk, 1.5 + TownTalk.SCAN_EVERY)
	var next := _of(talk, a)
	t.check(next != null and next.topic == &"now" and next.mark == &"fire" and next.mood == &"worry", "their next talk is of the fire")
	_end(w)


static func _half(t) -> void:
	var w := _town(20, 0.0)
	var crowd: Crowd = w[1]
	var talk: TownTalk = w[2]
	var at: Vector2 = w[4]
	for i in w[3].size():
		# Ten pairs, 4 units from each other.
		_stand(w[3][i], at + Vector2(4.0 * (i / 2 % 5) - 8.0, 4.0 * (i / 10)))
	crowd.sign_seen.emit(w[3][0], &"fire", &"calm", &"calm")
	talk.step_down = 0.0
	for x in 5:
		for y in 2:
			crowd.sign_seen.emit(w[3][x * 2 + y * 10], &"fire", &"calm", &"calm")
	crowd._thought_left = 0.0  # a witness's thought is a tag, and a tagged person does not talk
	_run(talk, 2.0)
	var counts := {}
	for t2: TownTalk.Talk in talk.talks:
		counts[t2.topic] = int(counts.get(t2.topic, 0)) + 1
	t.check(talk.talks.size() == 10, "ten groups (%d)" % talk.talks.size())
	var most := 0
	for topic: StringName in counts:
		most = maxi(most, 0 if topic == &"daily" else int(counts[topic]))
	t.check(int(counts.get(&"now", 0)) == 5 and most == 5, "no topic but daily on more than half (%s)" % counts)
	_end(w)


static func _lazy(t) -> void:
	var w := _town()
	var talk: TownTalk = w[2]
	talk.step_down = 1.0  # nothing but daily life
	_run(talk, 1.0)
	var one := _of(talk, w[3][0])
	t.check(one != null and one.lines.is_empty() and one.text() == "" and one.before() == "" and talk._used.is_empty(),
		"an unopened talk has no words and uses no row")
	t.check(one.topic == &"daily" and one.mark == &"dots" and one.mood == &"daily", "daily life is three dots")
	talk.open(one)
	t.check(one.line == 0 and one.lines.size() >= 1 and one.text() == one.lines[0] and talk._used.size() == 1, "opened, it starts at its first line")
	while one.line + 1 < one.lines.size():
		var line := one.line
		var first: Variant = one.speaker()
		_run(talk, one.hold - one.waited + 0.01)
		t.check(one.line == line + 1 and one.before() == one.lines[line] and one.speaker_before() == first, "the next line, the last one kept")
	_run(talk, one.hold - one.waited + 0.1)
	t.check(talk.talks.is_empty() and not (w[3][0] as Person).talking, "said out, it is over")
	_run(talk, 5.0)
	t.check(talk.talks.is_empty(), "and the group rests")
	_run(talk, 10.0)
	t.check(talk.talks.size() == 1, "then talks again")
	_end(w)


static func _role_speaks_first(t) -> void:
	for baker in 2:
		var w := _town()
		var talk: TownTalk = w[2]
		(w[3][baker] as Person).profile.role = CitizenProfile.Role.BAKER
		talk.rows = [{"topic": &"daily", "role": CitizenProfile.Role.BAKER, "lines": ["Bread.", "Price."]}]
		TownTalk.open_all = true
		_run(talk, 1.0)
		var one := _of(talk, w[3][0])
		t.check(one != null and one.speaker() == w[3][baker], "the baker speaks the baker's line first (%d)" % baker)
		_end(w)


static func _shouts(t) -> void:
	var w := _town(20, 0.05)
	var crowd: Crowd = w[1]
	var talk: TownTalk = w[2]
	_run(talk, 1.0)
	var points: Array[Vector2] = [w[4] as Vector2]
	crowd.danger_landed.emit("ember", points, 1.0)
	var count := talk.shouts.size()
	t.check(count >= 1 and count <= 4, "1 to 4 shout (%d)" % count)
	var good := true
	for s: TownTalk.Talk in talk.shouts:
		good = good and s.shout and s.mark == &"fire" and s.mood == &"fear" and s.text() in ["Fire!", "Run!", "Get inside!"] and s.speaker() != null
	t.check(good, "one short thing each, in red")
	crowd.danger_landed.emit("ember", points, 1.0)
	t.check(talk.shouts.size() <= 4, "never more than 4")
	_run(talk, 1.3)
	t.check(talk.shouts.is_empty(), "and it is over in 1.3 s")
	crowd.danger_landed.emit("ember", points, 1.0)
	(talk.shouts[0].speaker() as Person).free()
	talk.step(0.05)
	var whole := true
	for s: TownTalk.Talk in talk.shouts:
		whole = whole and s.speaker() != null
	t.check(whole, "a freed one stops shouting")
	for i in range(crowd.citizens.size() - 1, -1, -1):
		if not is_instance_valid(crowd.citizens[i]):
			crowd.citizens.remove_at(i)
	_end(w)


static func _solo(t) -> void:
	var w := _town(1)
	var talk: TownTalk = w[2]
	var a: Person = w[3][0]
	talk.rows = DAILY
	_run(talk, 30.0)
	t.check(talk.talks.is_empty(), "nobody alone talks without a lone line")
	talk.rows = TalkText.ROWS
	TownTalk.open_all = true
	_run(talk, 2.0)
	var one := _of(talk, a)
	t.check(one != null and one.people.size() == 1 and one.lines.size() == 1 and one.text() != "" and a.draw_shift == Vector2.ZERO, "one alone mutters a lone line")
	_end(w)


static func _faithful(t) -> void:
	for faith: int in [CitizenProfile.Faith.FAITHFUL, CitizenProfile.Faith.BELIEVER]:
		var w := _town()
		var talk: TownTalk = w[2]
		(w[3][0] as Person).profile.faith = faith
		talk.step_down = 0.0
		talk.rows = [{"topic": &"faith", "lines": ["It answered.", "What did?"]}]  # nothing else true may come first
		_run(talk, 1.0)
		var one := _of(talk, w[3][0])
		var believer := faith == CitizenProfile.Faith.BELIEVER
		t.check(one != null and (one.topic == &"faith") == believer, "faith is for a believer, not the Faithful (%d)" % faith)
		t.check(not believer or (one.mark == &"candle" and one.mood == &"faith"), "with its candle, in violet")
		_end(w)


## Twenty pairs, 4 units from each other: more talks than one frame looks over in full.
static func _pairs() -> Array:
	var w := _town(40, 0.0)
	var at: Vector2 = w[4]
	for i in w[3].size():
		_stand(w[3][i], at + Vector2(4.0 * (i / 2 % 5) - 8.0, 4.0 * (i / 10) - 8.0))
	return w


static func _one_a_step(t) -> void:
	var w := _pairs()
	var talk: TownTalk = w[2]
	var most := 0
	for i in 80:
		var before := talk.talks.size()
		talk.step(0.05)
		most = maxi(most, talk.talks.size() - before)
	t.check(most == 1 and talk.talks.size() == 20, "one new talk a step at most (%d), and all of them in time (%d)" % [most, talk.talks.size()])
	_end(w)


## Whoever dies, flees, sets off or goes in is dropped on the next step, however many talks there are.
static func _many(t) -> void:
	var w := _pairs()
	var talk: TownTalk = w[2]
	_run(talk, 4.0)
	t.check(talk.talks.size() > TownTalk.CHECK_SLICE, "more talks than a slice (%d)" % talk.talks.size())
	var gone: Array = []
	for one: TownTalk.Talk in talk.talks:
		var p: Person = one.people[0]
		match gone.size() % 4:
			0:
				p.state = DummyEnemy.State.DEAD
			1:
				p.mind = Person.Mind.FLEE
			2:
				p._goal = p.ground_pos + Vector2(4.0, 0.0)
			3:
				p.inside = true
		gone.append(p)
	talk.step(0.05)
	t.check(gone.all(func(p: Person) -> bool: return not p.talking and _of(talk, p) == null), "the next step drops every one of them")
	_run(talk, 0.3)
	t.check(gone.all(func(p: Person) -> bool: return p.draw_shift == Vector2.ZERO), "and each is soon back where he stands")
	_end(w)


static func _listed_role(t) -> void:
	var w := _town()
	var talk: TownTalk = w[2]
	(w[3][1] as Person).profile.role = CitizenProfile.Role.WASHER
	talk.rows = [{"topic": &"daily", "role": [CitizenProfile.Role.BAKER, CitizenProfile.Role.WASHER], "lines": ["Soap.", "Flour."]}]
	TownTalk.open_all = true
	_run(talk, 1.0)
	var one := _of(talk, w[3][0])
	t.check(one != null and one.lines.size() == 2 and one.speaker() == w[3][1], "a row for either trade is started by the one who has it")
	_end(w)


static func _roof(t) -> void:
	var w := _town(20, 0.05)
	var crowd: Crowd = w[1]
	var env: EnvironmentField = w[0][1]
	var talk: TownTalk = w[2]
	var at: Vector2 = w[4]
	var old := EnvironmentField.new()
	talk.attach(null, old)
	talk.attach(null, env)
	t.check(old.structure_destroyed.get_connections().is_empty(), "the old town is left")
	_run(talk, 2.0)
	t.check(not talk.talks.is_empty(), "they are talking")
	var house: Structure = null
	var wall: Structure = null
	for s: Structure in env._structures:
		if house == null and TownMemory.word(s) == &"house":
			house = s
		if wall == null and TownMemory.word(s) == &"":
			wall = s
	var home := house.footprint
	house.footprint = Rect2(at + Vector2(2.0, -0.5), Vector2.ONE)
	var was := wall.footprint
	wall.footprint = house.footprint
	env.structure_destroyed.emit(wall, &"collapse")
	t.check(talk.shouts.is_empty() and not talk.talks.is_empty(), "a falling thing nobody speaks of raises no shout")
	env.structure_destroyed.emit(house, &"collapse")
	t.check(talk.shouts.size() >= 1 and talk.shouts.size() <= 4 and talk.talks.is_empty(), "a falling building ends the talk and is shouted at")
	var good := true
	for one: TownTalk.Talk in talk.shouts:
		good = good and one.mark == &"crack" and one.mood == &"fear" and one.text() in ["The roof!", "Run!", "Get inside!"]
	t.check(good, "with the words for it")
	house.footprint = home
	wall.footprint = was
	talk.attach(null, null)
	t.check(env.structure_destroyed.get_connections().all(func(c: Dictionary) -> bool: return (c.callable as Callable).get_object() != talk), "and let go")
	old.free()
	_end(w)


## In the game the brain is stepped every third frame, with the time of all three.
static func _third_frame(t) -> void:
	var w := _town()
	var talk: TownTalk = w[2]
	_run(talk, 3.0)
	t.check(talk.talks.size() == 1, "third frame: they talk")
	var one: TownTalk.Talk = talk.talks[0]
	var age := one.age
	talk._process(1.0 / 60.0)
	talk._process(1.0 / 60.0)
	t.check(one.age == age, "two frames step nothing")
	talk._process(1.0 / 60.0)
	t.near(one.age, age + 3.0 / 60.0, 0.000001, "the third steps the time of all three")
	_end(w)


## A memory's and a talk's own night over `w` of _town(), for the tests that ask the memory too.
static func _memory_of(w: Array) -> TownMemory:
	return (w[2] as TownTalk)._memory


static func _child(p: Variant) -> void:
	(p as Person).profile.role = CitizenProfile.Role.CHILD


## Night's business: the mission is spoken of only while the act's main goal is open.
const TONIGHT: Array = [
	{"topic": &"tonight", "mission": "warning", "lines": ["mission.", "a."]},
	{"topic": &"tonight", "lines": ["general.", "b."]},
]


static func _main_done(t) -> void:
	for done: bool in [false, true]:
		var w := _town()
		var talk: TownTalk = w[2]
		var rules := Rules.new()
		rules.main_done = done
		talk.attach(rules, null)
		talk.step_down = 0.0
		talk.rows = TONIGHT
		_run(talk, 1.0)
		var one := _of(talk, w[3][0])
		t.check(one != null and one.topic == &"tonight" and one.facts.has("mission") == not done, "the mission is a fact only while its goal is open (%s)" % done)
		talk.attach(null, null)
		_end(w)


## A talk takes its words when it is opened, which may be long after it began.
static func _reads_again(t) -> void:
	var w := _town()
	var talk: TownTalk = w[2]
	var rules := Rules.new()
	talk.attach(rules, null)
	talk.step_down = 0.0
	talk.rows = TONIGHT
	_run(talk, 1.0)
	var one := _of(talk, w[3][0])
	rules.main_done = true
	talk.open(one)
	t.check(one.text() in ["general.", "b."], "won since it began: no word of the mission (%s)" % one.text())
	talk.attach(null, null)
	_end(w)
	for what: String in ["a death", "a rumour"]:
		w = _town()
		talk = w[2]
		talk.step_down = 0.0
		talk.rows = [{"topic": &"tonight", "quiet": true, "lines": ["Quiet.", "a."]}, {"topic": &"tonight", "lines": ["general.", "b."]},
			{"topic": &"tonight", "state": &"uneasy", "lines": ["Uneasy.", "c."]}]
		_run(talk, 1.0)
		one = _of(talk, w[3][0])
		t.check(one.facts.get("quiet") == true, "%s: quiet when it began" % what)
		if what == "a death":
			_memory_of(w)._dead = 1
			talk.rows = talk.rows.slice(0, 2)
		else:
			(w[1] as Crowd).suspicion.add(Suspicion.UNEASY_AT / (w[1] as Crowd).suspicion.wary)
			talk.rows = [talk.rows[0], talk.rows[2]]
		talk.open(one)
		t.check(one.facts.quiet == false and one.lines.size() == 2 and one.lines[0] != "Quiet.", "%s since: not quiet any more (%s)" % [what, one.lines])
		_end(w)
	# Nothing left to say that is true: the talk ends, and its mark with it.
	w = _town()
	talk = w[2]
	talk.step_down = 0.0
	talk.rows = [{"topic": &"tonight", "quiet": true, "lines": ["Quiet.", "a."]}]
	_run(talk, 1.0)
	one = _of(talk, w[3][0])
	_memory_of(w)._dead = 1
	talk.open(one)
	talk.step(0.05)
	t.check(one.lines.is_empty() and not talk.talks.has(one), "no true words left: the talk is over")
	_end(w)


## A child gathers one grown-up and nobody else; grown-ups gather no child.
static func _child_group(t) -> void:
	for child: int in 3:
		var w := _town(3, 0.2)
		var talk: TownTalk = w[2]
		_child(w[3][child])
		TownTalk.open_all = true
		_run(talk, 1.0)
		var one := _of(talk, w[3][child])
		if child == 0:
			t.check(one != null and one.people.size() == 2 and one.facts.get("child") == true, "a child and one grown-up (%s)" % child)
			t.check(one.people[0] == w[3][child] and not (one.people[1] as Person).is_child() and not one.lines.is_empty(), "the child first")
		else:
			# The grown-up who is looked at first takes the other one: the child is left, and alone says nothing.
			t.check(one == null and talk.talks.size() == 1 and (talk.talks[0] as TownTalk.Talk).people.size() == 2
				and (talk.talks[0] as TownTalk.Talk).facts.get("child") == false, "grown-ups leave the child out (%s)" % child)
		_end(w)
	var w := _town(3, 0.2)
	var talk: TownTalk = w[2]
	_child(w[3][0])
	_child(w[3][1])
	_run(talk, 1.0)
	var one := _of(talk, w[3][0])
	t.check(one != null and one.people.size() == 2 and one.people.has(w[3][2]) and _of(talk, w[3][1]) == null, "two children never share a talk")
	_end(w)


## A child with no grown-up near has no talk, does not mutter and does not shout.
static func _child_alone(t) -> void:
	for count: int in [1, 3]:
		var w := _town(count, 0.2)
		var talk: TownTalk = w[2]
		for p: Variant in w[3]:
			_child(p)
		_run(talk, 3.0)
		t.check(talk.talks.is_empty() and talk.started == 0, "%d children with no grown-up say nothing" % count)
		var points: Array[Vector2] = [w[4] as Vector2]
		(w[1] as Crowd).danger_landed.emit("ember", points, 1.0)
		t.check(talk.shouts.is_empty(), "nor shout")
		_end(w)


## The first building of `word` in `env`, or null.
static func _building(env: EnvironmentField, word: StringName) -> Structure:
	for s: Structure in env._structures:
		if TownMemory.word(s) == word:
			return s
	return null


static func _unseen_fall(t) -> void:
	for how: String in ["veiled", "hushed"]:
		var w := _town(4, 0.2)
		var crowd: Crowd = w[1]
		var env: EnvironmentField = w[0][1]
		var talk: TownTalk = w[2]
		var at: Vector2 = w[4]
		talk.attach(null, env)
		_run(talk, 1.0)
		var talking := talk.talks.size()
		var house := _building(env, &"house")
		var home := house.footprint
		house.footprint = Rect2(at + Vector2(2.0, -0.5), Vector2.ONE)
		if how == "veiled":
			crowd.veil(house.footprint.get_center(), 1.0, 100.0)
		else:
			crowd.hush(100.0)
		env.structure_destroyed.emit(house, &"collapse")
		var memory := _memory_of(w)
		t.check(talk.shouts.is_empty(), "%s: no shout for a fall nobody notices" % how)
		t.check(memory.about(&"now", at, 0.0) == {}, "%s: and no news" % how)
		t.check(memory.seen().fell == [&"house"], "%s: the town finds it later" % how)
		t.check(how == "hushed" or talk.talks.size() == talking, "veiled: nobody even breaks off")
		house.footprint = home
		talk.attach(null, null)
		_end(w)


static func _hushed_shouts(t) -> void:
	var w := _town()
	var crowd: Crowd = w[1]
	var talk: TownTalk = w[2]
	_run(talk, 1.0)
	var points: Array[Vector2] = [w[4] as Vector2]
	crowd.hush(100.0)
	crowd.danger_landed.emit("ember", points, 1.0)
	t.check(talk.shouts.is_empty() and talk.talks.is_empty(), "a hushed town breaks off and shouts nothing")
	_end(w)
	w = _town(2, 0.4)
	crowd = w[1]
	talk = w[2]
	var a: Person = w[3][0]
	crowd.hush_at(a.ground_pos, 0.2, 100.0)
	crowd.danger_landed.emit("ember", [w[4] as Vector2] as Array[Vector2], 1.0)
	t.check(talk.shouts.size() == 1 and talk.shouts[0].speaker() == w[3][1], "nor anybody where one place is hushed")
	_end(w)


static func _fall_words(t) -> void:
	var w := _town(20, 0.05)
	var env: EnvironmentField = w[0][1]
	var talk: TownTalk = w[2]
	var at: Vector2 = w[4]
	talk.attach(null, env)
	var stall := _building(env, &"market")
	var home := stall.footprint
	stall.footprint = Rect2(at + Vector2(2.0, -0.5), Vector2.ONE)
	env.structure_destroyed.emit(stall, &"collapse")
	t.check(not talk.shouts.is_empty() and talk.shouts.all(func(s: TownTalk.Talk) -> bool:
			return s.mark == &"crack" and s.text() in ["Look out!", "Get back!", "Run!", "Get inside!"]), "a stall has no roof to shout of")
	stall.footprint = home
	var field: Structure = null
	for s: Structure in env._structures:
		if s.kind == Structure.Kind.FARM_FIELD:
			field = s
			break
	t.check(field != null and TownMemory.word(field) == &"", "a farm field has no word")
	talk.attach(null, null)
	_end(w)
	t.check(TownTalk._fall(&"bridge") == &"fall" and TownTalk._fall(&"dock") == &"fall" and TownTalk._fall(&"tower") == &"fall"
		and TownTalk._fall(&"bell_tower") == &"fall" and TownTalk._fall(&"house") == &"collapse" and TownTalk._fall(&"tavern") == &"collapse",
		"'The roof!' only for what has one")


## With a screen given, only what is on it counts: the quiet, who mutters.
static func _screen(t) -> void:
	var w := _town(8, 0.0)
	var talk: TownTalk = w[2]
	var at: Vector2 = w[4]
	for i in 6:  # three pairs
		_stand(w[3][i], at + Vector2(4.0 * (i / 2) + 4.0, 0.0))
	var near: Person = w[3][6]
	var far: Person = w[3][7]
	_stand(near, at + Vector2(-4.0, 0.0))
	_stand(far, at + Vector2(-8.0, 0.0))
	talk.screen = Rect2(near.position - Vector2(10, 10), Vector2(20, 20))
	TownTalk.open_all = true
	_run(talk, 2.0)
	t.check(_of(talk, near) != null, "three talks off the screen do not keep the one on it quiet")
	t.check(_of(talk, far) == null, "and nobody off it is picked to mutter")
	_end(w)


## With four talks or more on screen, no topic but faith and daily life takes more than its share.
static func _shares(t) -> void:
	var w := _pairs()
	var talk: TownTalk = w[2]
	_memory_of(w).setup("warning", TownMemory.demo(), true, 1)
	talk.step_down = 0.0
	_run(talk, 4.0)
	var counts := {}
	for one: TownTalk.Talk in talk.talks:
		counts[one.topic] = int(counts.get(one.topic, 0)) + 1
	t.check(talk.talks.size() == 20 and int(counts.get(&"past", 0)) == 6 and int(counts.get(&"coming", 0)) == 5
		and int(counts.get(&"tonight", 0)) == 4 and int(counts.get(&"daily", 0)) == 5, "a third, a quarter, a quarter, and daily life the rest (%s)" % counts)
	_end(w)
	t.check(TownTalk._mood(&"tonight", {"state": &"calm"}) == &"daily" and TownTalk._mood(&"tonight", {"state": &"uneasy"}) == &"worry"
		and TownTalk._mood(&"tonight", {"state": &"known"}) == &"worry", "tonight is cream while the town is calm")


## Only those drawn over each other move, by what is missing, a few pixels a frame.
static func _no_hop(t) -> void:
	var w := _town(2, 0.0)
	var talk: TownTalk = w[2]
	var a: Person = w[3][0]
	var b: Person = w[3][1]
	while talk.talks.is_empty():
		talk.step(0.05)
	t.check(a.talking and a.draw_shift == Vector2.ZERO, "nobody jumps as a talk begins")
	var steps: Array = []
	for i in 6:
		talk.step(0.05)
		steps.append(absf(a.draw_shift.x - b.draw_shift.x))
		t.check(a.draw_shift.x == roundf(a.draw_shift.x) and b.draw_shift.x == roundf(b.draw_shift.x), "whole pixels on the way")
	t.check(steps[0] < 3.0 and steps[1] > steps[0] and steps[2] < 7.0 and steps[5] == 7.0, "eased apart over a quarter second (%s)" % [steps])
	b.mind = Person.Mind.FLEE
	talk.step(0.05)
	t.check(not a.talking and not b.talking and (a.draw_shift.x != 0.0 or b.draw_shift.x != 0.0), "over at once, the way back eased")
	_run(talk, 0.3)
	t.check(a.draw_shift == Vector2.ZERO and b.draw_shift == Vector2.ZERO and talk._moves.is_empty(), "and then nobody moves")
	_end(w)
	w = _town(2, 0.0)
	talk = w[2]
	a = w[3][0]
	b = w[3][1]
	_run(talk, 2.0)
	a.mind = Person.Mind.FLEE
	talk.step(0.05)
	talk.clear()
	t.check(a.draw_shift == Vector2.ZERO and b.draw_shift == Vector2.ZERO and talk._moves.is_empty(), "clear() puts everybody back at once")
	_end(w)
	# 20 pixels apart straight across the screen.
	w = _town()
	talk = w[2]
	a = w[3][0]
	b = w[3][1]
	var step := Vector2(1.0, -1.0) * (20.0 / Iso.ground_to_screen(Vector2(1.0, -1.0)).x)
	_stand(b, a.ground_pos + step)
	t.check(step.length() <= TownTalk.REACH and absf(absf(a.position.x - b.position.x) - 20.0) <= 1.0, "20 pixels apart and near enough to talk")
	_run(talk, 2.0)
	t.check(talk.talks.size() == 1 and a.talking and a.draw_shift == Vector2.ZERO and b.draw_shift == Vector2.ZERO, "they are not moved at all")
	_end(w)
	# Freed on the way.
	w = _town(2, 0.0)
	talk = w[2]
	b = w[3][1]
	while talk.talks.is_empty():
		talk.step(0.05)
	talk.step(0.05)
	b.free()
	_run(talk, 0.5)
	t.check((w[3][0] as Person).draw_shift == Vector2.ZERO and talk._moves.is_empty(), "a freed one on the way is no matter")
	(w[1] as Crowd).citizens.remove_at(1)
	_end(w)
