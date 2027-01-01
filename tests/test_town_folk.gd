extends RefCounted
## New townspeople, their acts, life in the streets and the small animals (docs/superpowers/specs/2027-01-01-town-folk.md; PeopleArt.folk(), act_of(),
## StreetLife, Critters). All of it drawing only.

const HU := preload("res://tests/test_homes_in_use.gd")
const RI := preload("res://tests/test_rest_indoors.gd")
const STEP := 1.0 / 30.0
const NEW := ["elder_a", "elder_b", "maiden", "youth", "innkeeper", "farmwife", "pedlar", "watchman", "juggler"]


static func run(t) -> void:
	var look: int = TownLook.active
	var children := Children.enabled
	Children.enabled = true
	var was := [HouseLife.on, HouseLife.rest_indoors, HouseLife.moving, StreetLife._on, Critters._on, PeopleArt.folk_on, PeopleArt.hd]
	PeopleArt.set_hd(true)
	HouseLife.on = true
	HouseLife.rest_indoors = true
	HouseLife.moving = true
	StreetLife._on = 1
	Critters._on = 1
	City.use(&"aldermere")
	TownLook.active = Town.Look.DAY
	_looks(t)
	_acts(t)
	_sheets(t)
	_sounds(t)
	var w := HU._world()
	_street(t, w)
	_animals(t, w)
	RI._done(w)
	(w.ground as Node).free()
	_capital(t)
	Children.enabled = children
	HouseLife.on = was[0]
	HouseLife.rest_indoors = was[1]
	HouseLife.moving = was[2]
	StreetLife._on = was[3]
	Critters._on = was[4]
	PeopleArt.folk_on = was[5]
	PeopleArt.set_hd(was[6])
	TownLook.active = look


# --- Who walks the town -----------------------------------------------------------

static func _looks(t) -> void:
	PeopleArt.folk_on = true
	var missing := NEW.filter(func(d: String) -> bool: return not PeopleArt.in_hd(d))
	t.check(missing.is_empty(), "the nine new people are drawn (%s missing)" % [missing])
	var moves := PackedStringArray()
	for d: String in NEW:
		for m: StringName in [&"idle", &"walk", &"run", &"talk", &"cower", &"death", &"scream", &"stumble", &"pray", &"lookup", &"point", &"lurch", &"work", &"swing"]:
			for f in 4:
				if not PeopleArt.has_anim(d, PeopleArt.ANIMS.find(m), f):
					moves.append("%s %s %d" % [d, m, f])
	t.check(moves.is_empty(), "in every move a townsman needs, from all sides (%s)" % ", ".join(moves))
	var seen := {}
	for role in PeopleArt.FOLK:
		for look: String in PeopleArt.FOLK[role]:
			var changed := 0
			for n in 400:
				var got := PeopleArt.folk(look, role, n)
				changed += 1 if got != look else 0
				seen[got] = true
				if got != PeopleArt.folk(look, role, n):
					changed = -9999
			var share := 0
			for o: Array in PeopleArt.FOLK[role][look]:
				share += int(o[1])
			t.check(absi(changed * 100 / 400 - share) <= 4 and share < 90, "role %d, %s: %d in a hundred are somebody new (%d asked for)" % [role, look, changed * 100 / 400, share])
	t.check(NEW.filter(func(d: String) -> bool: return d != "watchman" and not seen.has(d)).is_empty(), "every new look is worn")
	PeopleArt.folk_on = false
	t.check(PeopleArt.folk("resident_a", 0, 3) == "resident_a", "--folk=off: nobody new")


# --- The acts -----------------------------------------------------------------------

static func _acts(t) -> void:
	var img: Image = PeopleArt.atlas_for("youth").get_image()
	if img.is_compressed():
		img.decompress()
	var all := Rect2(Vector2.ZERO, img.get_size())
	var bad := PackedStringArray()
	var n := 0
	for d: String in PeopleArt._hd_designs:
		for name: String in PeopleArt._hd_designs[d].get("acts", {}):
			var a := PeopleArt.act_of(d, StringName(name))
			n += 1
			if a.is_empty() or int(a[4]) < 2 or float(a[6]) <= 0.0:
				bad.append("%s/%s" % [d, name])
				continue
			for i in int(a[4]) + int(a[5]):
				var cut := Rect2((a[0] as Vector2) + Vector2(float(i % int(a[3])), float(i / int(a[3]))) * (a[1] as Vector2), a[1])
				if not all.encloses(cut) or not img.get_region(Rect2i(cut)).get_used_rect().has_area():
					bad.append("%s/%s %d" % [d, name, i])
	t.check(bad.is_empty() and n >= 90, "%d acts lie on the atlas, no picture empty (%s)" % [n, ", ".join(bad.slice(0, 8))])
	var a := PeopleArt.act_of("youth", &"lute")
	t.check(PeopleArt.has_act("youth", &"lute") and not PeopleArt.has_act("youth", &"lute", PeopleArt.Facing.NE) and not PeopleArt.has_act("farmer", &"lute"), "the lute is for the youth alone, from the front")
	t.check(PeopleArt.act_frame(a, 0, 0.0) == 0 and PeopleArt.act_frame(a, 0, 1000.3) < int(a[4]), "an act goes round")
	var kick := PeopleArt.act_of("child_a", &"kick")
	t.check(PeopleArt.act_frame(kick, 0, 9.0) == int(kick[4]) - 1, "a kick ends and holds its last picture")
	t.check(PeopleArt.has_act("juggler", &"juggle") and not PeopleArt.has_act("engineer", &"juggle"), "the juggler juggles; the engineer, whom missions hunt, does not")
	var gone := PackedStringArray()
	for table: Dictionary in [StreetLife.SOLO, StreetLife.SHOWS]:
		for act: StringName in table:
			if not PeopleArt._hd_designs.keys().any(func(d: String) -> bool: return PeopleArt.has_act(d, act)):
				gone.append(act)
	for d: String in StreetLife.GAITS:
		if not PeopleArt.has_act(d, StreetLife.GAITS[d][0]) or not PeopleArt.has_act(d, StreetLife.GAITS[d][0], PeopleArt.Facing.NW):
			gone.append(d)
	t.check(gone.is_empty(), "somebody is drawn in everything the street asks for (%s)" % ", ".join(gone))


static func _sheets(t) -> void:
	var bad := PackedStringArray()
	for kind: String in Critters.KINDS:
		var a: Dictionary = Critters.KINDS[kind]
		for coat: String in Critters.COATS.get(kind, [kind]):
			for key: String in ["walk", "eat", "idle", "lie", "call", "scare", "wing"]:
				if a.get(key, "") != "" and Critters.row(coat, a[key], false).x < 0:
					bad.append("%s %s" % [coat, a[key]])
	t.check(bad.is_empty(), "every animal is drawn in what it does (%s)" % ", ".join(bad))


static func _sounds(t) -> void:
	var gone := PackedStringArray()
	for act: StringName in TownSounds.TUNES:
		if not StreetLife.SHOWS.has(act) or not TownSounds.LOOPS.has(TownSounds.TUNES[act]) or not Sfx.CATALOG.has(TownSounds.TUNES[act]):
			gone.append(act)
	for act: StringName in StreetLife.MUSIC:
		if not TownSounds.TUNES.has(act):
			gone.append(act)
	for cue: StringName in TownSounds.CRIES:
		if not Critters.KINDS.has(TownSounds.CRIES[cue]) or not TownSounds.CALLS.has(cue) or not Sfx.CATALOG.has(cue):
			gone.append(cue)
	for kind: String in TownSounds.RISES:
		if not Critters.KINDS[kind].get("flies", false) or not Sfx.CATALOG.has(TownSounds.RISES[kind]):
			gone.append(kind)
	t.check(gone.is_empty() and Sfx.CATALOG.has(&"street_cheer") and TownSounds.CALLS.has(&"kids_play"), "every tune, cry and cheer has its sound (%s)" % ", ".join(gone))


# --- The street ---------------------------------------------------------------------

static func _street(t, w: Dictionary) -> void:
	var crowd: Crowd = w.crowd
	var memory := TownMemory.new().setup("warning", [], false, -1)
	memory.watch(crowd, w.env, w.field)
	var talk := TownTalk.new().setup(crowd, memory, 5)
	var mission := MissionTalk.new().setup(talk, crowd, 5)
	PeopleArt.folk_on = true
	var goods: Array = (w.town as Town).goods
	t.check(goods.size() > 10, "the street knows the town's barrels and crates (%d)" % goods.size())
	var street := StreetLife.new().setup(talk, crowd, mission, false, w.world, 5, goods)
	var state := [crowd._rng.state, crowd.routine._rng.state]
	var before := {}
	for p: Person in crowd.citizens:
		p.last_place = RoutineManager.Place.LEISURE
		p.stay_left = 40.0
		p._goal = Vector2.INF
		before[p] = [p.ground_pos, p.mind, p.stay_left]
	var most := 0
	var watched := 0
	var balls := 0
	var games := {}
	var far := 0.0
	var walked := {}
	var played := {}
	var twice := 0
	for i in 30 * 60:
		street.step(STEP)
		most = maxi(most, street.busy())
		watched = maxi(watched, street.watching())
		balls = maxi(balls, street._shows.filter(func(s: StreetLife.Show) -> bool: return s.ball != null).size())
		for s: StreetLife.Show in street._shows:
			if s.ball != null:
				games[s] = maxf(s.left, games.get(s, 0.0))
		for d in street._doing:
			far = maxf(far, d.at.distance_to(d.stood))
			if d.goal != Vector2.INF:
				walked[d.id] = true
		var on := street._shows.filter(func(s: StreetLife.Show) -> bool: return s.ball == null).map(func(s: StreetLife.Show) -> StringName: return s.act)
		twice += 0 if on.all(func(a: StringName) -> bool: return on.count(a) == 1) else 1
		for s in street._shows:
			if s.ball == null and s.lead.goal == Vector2.INF and not played.has(s.lead.id):
				played[s.lead.id] = StreetLife.open_view(s.lead.at, w.env) and not street._behind_goods(s.lead.at)
	t.check(played.size() >= 3 and false not in played.values(), "%d shows, each where nothing hides it (%s)" % [played.size(), played.values()])
	t.check(twice == 0, "never two of one kind at once")
	t.check(walked.size() > 4 and far <= StreetLife.REACH + 0.01, "%d people go a few steps for it, never far from where the rules have them (%.2f)" % [walked.size(), far])
	t.check(most >= 8 and street.begun.size() >= 8, "in a minute the street is busy: %d at once, %d kinds of things (%s)" % [most, street.begun.size(), street.begun])
	t.check(watched >= 6, "somebody gives a show and %d come to it" % watched)
	t.check(balls >= 1, "two children kick a ball to one another")
	t.check(games.values().all(func(s: float) -> bool: return s > StreetLife.BALL_STAY - 1.2), "no game of ball is over before it began (%s)" % [games.values()])
	print("  street: %d at once, %d watching, %d balls, %s" % [most, watched, balls, street.begun])
	t.check(before.keys().all(func(p: Person) -> bool: return p.ground_pos == before[p][0] and p.mind == before[p][1] and p.stay_left == before[p][2] and not p.has_goal()),
		"the rules know nothing of it: nobody moved, no stay or mind changed")
	t.check(state == [crowd._rng.state, crowd.routine._rng.state], "no die of the town was thrown")
	# A noble wears a townsman's look and keeps his hands still.
	var lord: Person = crowd.citizens.filter(func(p: Person) -> bool: return not p.kept and PeopleArt.has_act(p.design_worn(), &"fiddle"))[0]
	var was_role := lord.profile.role
	lord.profile.role = CitizenProfile.Role.NOBLE
	t.check(street._lordly(lord) and not street._ask(lord) and not lord.kept, "a noble neither works nor plays in the street")
	lord.profile.role = was_role
	# One who is frightened, called away or sent on stops at once.
	var d: StreetLife.Doing = null
	for one in street._doing:
		if one.show == null and one.act != &"":
			d = one
	if d == null:
		t.check(false, "somebody is busy by themselves")
	else:
		var p: Person = d.person
		t.check(p.kept and p.acting == Person.ACT and p.act == d.act and p.aim_ground() == p.ground_pos, "one who is busy is counted at their true place")
		t.check(talk.lent_to(d.id) == StreetLife.NAME, "and the town's talk leaves them alone")
		p.mind = Person.Mind.FLEE
		street.step(STEP)
		t.check(not p.kept and p.acting < 0 and talk.lent_to(d.id) == &"", "a frightened one stops")
		p.mind = Person.Mind.CALM
	var show: StreetLife.Show = null
	for s in street._shows:
		if s.ball == null and not s.others.is_empty():
			show = s
	if show != null:
		var others := show.others.duplicate()
		talk.lend(show.lead.person, &"mission")
		t.check(not show in street._shows and others.all(func(o: StreetLife.Doing) -> bool: return not o.person.kept), "a show ends when the mission needs who gives it, and they go")
		talk.take_back(show.lead.id, &"mission")
	crowd.alarms.stage = AlarmManager.Stage.LOCAL_EMERGENCY
	street.step(STEP)
	t.check(street.busy() == 0 and street._shows.is_empty(), "the bell ends it all")
	crowd.alarms.stage = AlarmManager.Stage.NORMAL
	t.check(crowd.citizens.all(func(p: Person) -> bool: return not p.kept and p.acting < 0), "everybody is given back")
	# The ways to walk.
	var child: Person = null
	for p: Person in crowd.citizens:
		if p.walk_act != &"":
			child = p
	t.check(child != null, "somebody has a way of their own to walk")
	if child != null:
		child.show_walk(1.0)
		t.check(child._sprite_pose_code() >> 2 & 31 == 1, "drawn as one who walks")
	# The innkeeper's tray is his load; the watchman keeps his lantern on his duty walk, and nobody else walks so when he is not at his ease.
	var hosts := crowd.citizens.filter(func(p: Person) -> bool: return PeopleArt.plain(p.design_worn()) == "innkeeper")
	t.check(not hosts.is_empty(), "there is an innkeeper")
	if not hosts.is_empty():
		var host: Person = hosts[0]
		var was := [host.walk_act, host.burden]
		host.walk_act = &"tray"
		host.burden = 3
		host.show_walk(1.0)
		host._sprite_pose_code()
		t.check(host._act_shown >= 0, "he walks with his tray whatever else he would carry")
		host.mind = Person.Mind.DUTY
		host._sprite_pose_code()
		t.check(host._act_shown < 0, "and without it when he is called away")
		host.mind = Person.Mind.CALM
		host.walk_act = was[0]
		host.burden = was[1]
	street.leave_town()
	street.free()
	# By night a guard at his post warms his hands or yawns, and stays the guard he is.
	var dark := StreetLife.new().setup(talk, crowd, mission, true, w.world, 5)
	var posts := {}
	for p: Person in crowd.soldiers:
		posts[p] = p.ground_pos
	var cold := 0
	for i in 30 * 30:
		dark.step(STEP)
		cold = maxi(cold, dark._doing.filter(func(d: StreetLife.Doing) -> bool: return d.guard).size())
	if crowd.soldiers.is_empty():
		t.check(false, "the test's town has guards")
	t.check(cold >= 1 and cold <= StreetLife.GUARDS_MOST and posts.keys().all(func(p: Person) -> bool: return not p.kept and p.ground_pos == posts[p]), "by night %d guards at once warm their hands or yawn, each at his post (%d)" % [cold, posts.size()])
	dark.leave_town()
	dark.free()
	t.check(crowd.soldiers.all(func(p: Person) -> bool: return p.acting < 0), "and no more when the town is left")
	PeopleArt.folk_on = false
	mission.leave_town()
	mission.free()
	talk.leave_town()
	talk.free()
	memory.unwatch()


# --- The animals ----------------------------------------------------------------------

static func _animals(t, w: Dictionary) -> void:
	var crowd: Crowd = w.crowd
	var c := Critters.new().setup(w.env, crowd, (w.town as Town).hiding())
	var kinds := {}
	var wrong := 0
	for f in c.flocks:
		kinds[f.kind] = f.all.size()
		for one in f.all:
			wrong += 0 if c._open(one.at) else 1
	t.check(wrong == 0 and c.count() >= 40, "%d small animals on free, dry ground (%s)" % [c.count(), kinds])
	for k: String in ["hen", "pigeon", "goose", "pig", "goat", "horse", "raven"]:
		t.check(kinds.has(k), "%s by day" % k)
	print("  critters: %s, %d" % [kinds, c.count()])
	t.check(c._screens.size() > 500 and _hidden(c) == 0, "no tree, rock or fence stands before any of them (%d)" % _hidden(c))
	var at := {}
	for f in c.flocks:
		for one in f.all:
			at[one] = one.at
	for i in 30 * 20:
		c.step(STEP)
	var moved := at.keys().filter(func(one: Critters.Critter) -> bool: return one.at != at[one]).size()
	var out := 0
	for f in c.flocks:
		for one in f.all:
			if one.state not in [Critters.FLY, Critters.AWAY, Critters.LAND] and (not f.area.grow(0.7).has_point(one.at) or not c._open(one.at)):
				out += 1
	t.check(moved > 20 and out == 0, "%d of them go about, none out of its place (%d)" % [moved, out])
	t.check(_hidden(c) <= 2, "nor after twenty seconds (%d)" % _hidden(c))
	_pigeons_stay(t, c, crowd)
	var birds: Critters.Flock = c.flocks.filter(func(f: Critters.Flock) -> bool: return f.kind == "pigeon")[0]
	crowd.danger_landed.emit("test", [birds.heart + Vector2(2.5, 0.0)] as Array[Vector2], 1.0)
	var up := birds.all.filter(func(b: Critters.Critter) -> bool: return b.state == Critters.FLY).size()
	t.check(up >= 4, "a danger near them: %d pigeons of %d take wing" % [up, birds.all.size()])
	for i in 30 * 60:
		c.step(STEP)
	var down := birds.all.filter(func(b: Critters.Critter) -> bool: return b.state in [Critters.EAT, Critters.STAND, Critters.WALK] and b.lift == 0.0).size()
	t.check(down >= 3, "and %d have come back within a minute" % down)
	_crumbs(t, c, crowd, birds)
	var pigs: Critters.Flock = c.flocks.filter(func(f: Critters.Flock) -> bool: return f.kind == "pig")[0]
	crowd.danger_landed.emit("test", [pigs.all[0].at] as Array[Vector2], 2.0)
	t.check(pigs.all[0].state == Critters.DEAD, "one that lands on a pig kills it")
	c.free()
	var cart := CartTraffic.Cart.new()
	cart.kind = CartTraffic.Kind.DONKEY
	cart.beast_face = PeopleArt.Facing.NE
	cart.walks = true
	for coat: String in Critters.COATS.horse:
		cart.horse = coat
		var seen := {}
		for i in 60:
			cart.walked = i * 0.01
			seen[CartTraffic.beast_frame(cart)] = true
		t.check(seen.size() == Critters.row(coat, "walk", true).y and seen.keys().all(func(f: Vector2i) -> bool: return f.x == Critters.row(coat, "walk", true).x), "%s walks before a cart, its hooves heard with its steps (%d pictures)" % [coat, seen.size()])
	t.check(CartTraffic.stride_of(cart) == CartTraffic.HORSE_STRIDE, "and its step is a horse's")
	var night := Critters.places(City.current(), true)
	t.check(night.any(func(f: Array) -> bool: return f[0] == "rat") and not night.any(func(f: Array) -> bool: return f[0] in ["hen", "pigeon", "goose"]), "by night the birds are in and the rats out")


## Somebody throws crumbs on the pigeons' square, far from where they are: they come while there is still some left.
static func _crumbs(t, c: Critters, crowd: Crowd, birds: Critters.Flock) -> void:
	var street := StreetLife.new()
	var d := StreetLife.Doing.new()
	d.act = &"crumbs"
	var far := 0.0
	for i in 40:
		var g := birds.area.position + birds.area.size * Vector2((i % 8) / 7.0, (i / 8) / 4.0)
		if g.distance_to(birds.heart) > far and c._open(g) and c._seen(birds, g) and not c._peopled(g, StreetLife.BIRDS_ROOM):
			far = g.distance_to(birds.heart)
			d.at = g
	street._doing.append(d)
	crowd.street = street
	var there := 0
	for i in 30 * 14:
		c.step(STEP)
		if i % 30 == 0 and i > 150:  # (people walk by all the time)
			for b in birds.all:
				if b.state in [Critters.STAND, Critters.EAT, Critters.WALK]:
					c._scare(birds, b, b.at + Vector2(0.25, 0.0), false)
					break
			there += birds.all.filter(func(b: Critters.Critter) -> bool: return not b.state in [Critters.FLY, Critters.AWAY, Critters.LAND] and b.at.distance_to(d.at) < 2.2).size()
	t.check(far > 1.5 and there >= 8 * 4, "crumbs %.1f units away bring %.1f of the %d pigeons, and walkers do not drive them off" % [far, there / 8.0, birds.all.size()])
	crowd.street = null
	street.free()


## How many stand where the town's green hides them (or, painted into the ground, would lie under their feet).
static func _hidden(c: Critters) -> int:
	var n := 0
	for f in c.flocks:
		for one in f.all:
			if one.kind != "chick" and one.state in [Critters.STAND, Critters.EAT, Critters.LIE, Critters.WALK] and not c._seen(f, one.at):
				n += 1
	return n


## Somebody walks through the pigeons every other second for three minutes: they step aside, and fly only now and then.
static func _pigeons_stay(t, c: Critters, _crowd: Crowd) -> void:
	var f: Critters.Flock = c.flocks.filter(func(one: Critters.Flock) -> bool: return one.kind == "pigeon")[0]
	var down := 0
	var asked := 0
	for i in 30 * 180:
		c.step(STEP)
		if i % 60 == 0:
			for b in f.all:
				if b.state in [Critters.STAND, Critters.EAT, Critters.WALK]:
					c._scare(f, b, b.at + Vector2(0.3, 0.0), false)
					break
		asked += f.all.size()
		down += f.all.filter(func(b: Critters.Critter) -> bool: return not b.state in [Critters.FLY, Critters.AWAY, Critters.LAND]).size()
	t.check(down > asked * 0.45, "pigeons among walkers are on the ground %d%% of the time" % (100 * down / asked))


static func _capital(t) -> void:
	City.use(&"capital")
	var kinds := {}
	for f: Array in Critters.places(City.current(), false):
		kinds[f[0]] = int(kinds.get(f[0], 0)) + 1
	t.check(kinds.size() >= 5, "the Capital has its animals too (%s)" % kinds)
	City.use(&"aldermere")
