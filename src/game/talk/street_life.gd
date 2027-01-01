class_name StreetLife
extends Node
## Life in the streets (docs/superpowers/specs/2027-01-01-town-folk.md): one who stands about does what people do: waves to a friend who walks by, laughs
## with those beside them, drinks, spins wool, shows their cloth. One with a lute, a drum or three balls gives a show, and those who have time turn to
## it, clap and dance; an old man tells a story to the children at his feet; two children kick a ball to one another. Some have a way of their own to
## walk (GAITS): the watchman with his lantern, a child that skips, the innkeeper with a tray, and by night one who had a mug too many.
## Each is a picture over somebody who stands where the rules have them (Person.perform()): they are borrowed from the town's talk as those at their
## chores are (HouseChores), and given back when their stay ends or anything frightens, calls or needs them. Shown only: it sets no goal, mind, stay or
## status, moves nobody from where the rules have them (one who plays or watches is drawn a few steps aside), and draws every random number from its own generator. `--street=off`: they stand about.

signal cheered(at: Vector2)

const NAME := &"street"
const Place := RoutineManager.Place
const SEED_OFFSET := 223
## People looked at, and how often, seconds; so many of them are asked.
const LOOK_EVERY := 0.3
const LOOKED_AT := 48
const ASKED := 8
## One in so many of those outside the picture is asked: what nobody sees may wait.
const UNSEEN_EVERY := 8
## Of the ways to walk, so many people are looked at each time.
const GAITS_LOOKED_AT := 9
## One who has done something rests this long before the next thing, and begins nothing with less than this of their stay left.
const REST := Vector2(10.0, 32.0)
const STAY_LEFT := 4.0
const DRIFT := 1.0

enum When { DAY, NIGHT, BOTH }
## What one does by oneself: where the day must have them, when, how long (seconds), how many at once in the whole town, and how readily.
const SOLO := {
	&"spin": {"at": [Place.HOME, Place.LEISURE], "when": When.DAY, "for": Vector2(14.0, 34.0), "most": 5, "often": 4.0},
	&"doze": {"at": [Place.HOME, Place.LEISURE], "when": When.BOTH, "for": Vector2(12.0, 30.0), "most": 5, "often": 3.0},
	&"wipe": {"at": [Place.HOME, Place.WORK, Place.LEISURE], "when": When.BOTH, "for": Vector2(8.0, 18.0), "most": 3, "often": 3.0},
	&"show": {"at": [Place.WORK, Place.ERRAND, Place.LEISURE], "when": When.DAY, "for": Vector2(8.0, 20.0), "most": 4, "often": 4.0},
	&"drink": {"at": [Place.LEISURE], "when": When.BOTH, "for": Vector2(5.2, 13.4), "most": 8, "often": 2.0},
	&"baby": {"at": [Place.HOME, Place.LEISURE], "when": When.BOTH, "for": Vector2(12.0, 30.0), "most": 4, "often": 3.0},
	&"knit": {"at": [Place.HOME, Place.LEISURE], "when": When.DAY, "for": Vector2(12.0, 30.0), "most": 3, "often": 2.0},
	&"sew": {"at": [Place.HOME, Place.LEISURE], "when": When.DAY, "for": Vector2(12.0, 26.0), "most": 3, "often": 2.0},
	&"rug": {"at": [Place.HOME], "when": When.DAY, "for": Vector2(4.0, 9.0), "most": 3, "often": 1.5},
	&"plan": {"at": [Place.WORK, Place.LEISURE], "when": When.DAY, "for": Vector2(6.0, 14.0), "most": 2, "often": 3.0},
	&"read": {"at": [Place.WORK, Place.LEISURE, Place.HOME], "when": When.DAY, "for": Vector2(8.0, 20.0), "most": 3, "often": 3.0},
	&"bless": {"at": [Place.WORK, Place.LEISURE], "when": When.DAY, "for": Vector2(3.0, 6.0), "most": 2, "often": 1.5},
	&"hawk": {"at": [Place.WORK], "when": When.DAY, "for": Vector2(3.0, 6.0), "most": 4, "often": 3.0},
	&"count": {"at": [Place.WORK, Place.HOME], "when": When.BOTH, "for": Vector2(5.0, 11.0), "most": 3, "often": 2.0},
	&"call": {"at": [Place.WORK, Place.LEISURE, Place.HOME], "when": When.NIGHT, "for": Vector2(2.6, 5.2), "most": 1, "often": 2.0},
	&"lamp": {"at": [Place.WORK, Place.LEISURE], "when": When.NIGHT, "for": Vector2(4.0, 7.0), "most": 1, "often": 1.5},
	&"sword": {"at": [Place.HOME, Place.LEISURE], "when": When.DAY, "for": Vector2(5.0, 12.0), "most": 3, "often": 3.0},
	&"doll": {"at": [Place.HOME, Place.LEISURE], "when": When.DAY, "for": Vector2(8.0, 20.0), "most": 3, "often": 3.0},
	&"jump": {"at": [Place.LEISURE, Place.HOME], "when": When.DAY, "for": Vector2(2.0, 4.0), "most": 3, "often": 1.0},
	&"eat": {"at": [Place.LEISURE, Place.ERRAND], "when": When.BOTH, "for": Vector2(6.0, 14.0), "most": 5, "often": 2.0},
	&"crumbs": {"at": [Place.LEISURE, Place.ERRAND], "when": When.DAY, "for": Vector2(14.0, 26.0), "most": 2, "often": 4.0, "by": &"birds"},
	&"dice": {"at": [Place.LEISURE], "when": When.BOTH, "for": Vector2(10.0, 24.0), "most": 3, "often": 2.0},
	&"wash": {"at": [Place.HOME, Place.LEISURE], "when": When.DAY, "for": Vector2(10.0, 24.0), "most": 3, "often": 3.0},
	&"bell": {"at": [Place.WORK, Place.LEISURE], "when": When.BOTH, "for": Vector2(4.0, 8.0), "most": 1, "often": 2.0},
	&"fish": {"at": [Place.LEISURE, Place.HOME, Place.ERRAND], "when": When.DAY, "for": Vector2(20.0, 50.0), "most": 3, "often": 9.0, "by": &"water"},
	&"well": {"at": [Place.LEISURE, Place.HOME, Place.ERRAND], "when": When.DAY, "for": Vector2(5.0, 10.0), "most": 3, "often": 9.0, "by": &"well"},
	&"hay": {"at": [Place.WORK, Place.HOME, Place.LEISURE], "when": When.DAY, "for": Vector2(10.0, 24.0), "most": 3, "often": 9.0, "by": &"barn"},
	&"shiver": {"at": [Place.HOME, Place.LEISURE, Place.ERRAND, Place.WORK], "when": When.BOTH, "for": Vector2(3.0, 7.0), "most": 7, "often": 5.0, "by": &"cold"},
}
## How near one must stand to the water, the well or the barn for what is done there ("by").
const NEAR := {&"water": 1.3, &"well": 1.7, &"barn": 6.0, &"birds": 1.0}
## Crumbs are thrown where at most so many others stand so near: pigeons land at nobody's feet.
const BIRDS_ROOM := 1.2
const BIRDS_BESIDE := 5
## A guard at his post blows into his hands or yawns: when, and how long. He stays at his post and under his orders: only the picture changes.
const GUARDS := {&"warm": [When.NIGHT, Vector2(3.0, 6.0)], &"yawn": [When.NIGHT, Vector2(2.2, 4.4)]}
const GUARDS_MOST := 3
const GUARDS_LOOKED_AT := 6
const GUARD_SHARE := 0.1
## And only with somebody beside them (within BESIDE), turned to them.
const LAUGHS := Vector2(2.0, 4.5)
const BESIDE := 1.1
const LAUGH_SHARE := 0.3
## A friend who walks by within this is waved to, so long.
const WAVE_REACH := 2.6
const WAVES := Vector2(1.4, 2.4)
const WAVE_SHARE := 0.25
const WAVES_MOST := 3
## A show: how long, how many at once, how far from the next, who comes (within so far, not nearer than that), and how many at most.
const SHOWS := {
	&"lute": {"when": When.BOTH, "for": Vector2(26.0, 55.0)}, &"drum": {"when": When.DAY, "for": Vector2(20.0, 40.0)},
	&"fiddle": {"when": When.BOTH, "for": Vector2(26.0, 55.0)}, &"ring": {"when": When.DAY, "for": Vector2(18.0, 36.0)},
	&"juggle": {"when": When.DAY, "for": Vector2(20.0, 40.0)}, &"tell": {"when": When.DAY, "for": Vector2(24.0, 50.0)},
}
const MUSIC := [&"lute", &"drum", &"fiddle", &"ring"]
const SHOWS_APART := 9.0
const SHOW_STAY := 9.0
## So many who watched cheer when it ends.
const CHEER_FROM := 3
const COMES := Vector2(0.45, 3.3)
## Who gives a show walks to an open place first, and who watches comes nearer: no farther than this from where the rules have them, so fast.
const REACH := 1.6
const PACE := 0.75
## Those who watch stand so far from the player, and so far from one another. One who finds no place for a show asks again after so long.
const RING := Vector2(0.95, 1.75)
const ELBOW := 0.5
const NO_PLACE := 9.0
## Nobody plays to an empty street: so many who have time must stand near enough to come.
const CROWD := {false: 3, true: 1}
const CHILDREN := 2
## Somebody is looked for who can give a show, every so many seconds while fewer than so many are on (by day, by night): of so many who can, the one
## with the most people near them; one the player sees counts for so many people more.
const SHOW_EVERY := 2.5
const PLAYS := {false: 3, true: 2}
const PLAYERS_LOOKED_AT := 10
const SEEN_COUNTS := 4
## A show nobody has given yet tonight counts for so many people more.
const NEW_COUNTS := 4
## So many of the best are asked before the next look; one may find no open place.
const PLAYERS_ASKED := 3
## The lower half of somebody, round their feet, on screen.
const LOW := Rect2(-8, -11, 16, 11)
const WATCHERS := 9
const JOIN_EVERY := 0.5
## One who watches does something else every so often: claps, dances, or looks on.
const MOOD := Vector2(2.6, 6.5)
const CLAPS := 0.45
const DANCES := 0.3
## The ball: two children so far apart, it rolls so fast (units a second), and is kicked this long into the kick.
const BALL_APART := Vector2(1.0, 3.0)
const BALL_PACE := 3.4
const BALL_KICK := 0.16
const BALL_FOR := Vector2(12.0, 26.0)
const BALLS_MOST := 2
## Both children must have this long left here, or the game would be over before it began.
const BALL_STAY := 9.0
## The ways to walk: who, when, and how many in a hundred of them.
const GAITS := {"watchman": [&"round", When.NIGHT, 100], "innkeeper": [&"tray", When.BOTH, 45], "laborer": [&"tipsy", When.NIGHT, 30], "craft_a": [&"tipsy", When.NIGHT, 30],
	"child_a": [&"skip", When.DAY, 50], "child_b": [&"skip", When.DAY, 50], "child_c": [&"skip", When.DAY, 50], "child_d": [&"skip", When.DAY, 50]}


## Somebody borrowed.
class Doing:
	## Untyped: they may be freed.
	var person: Variant
	var id := 0
	var act := &""
	var at := Vector2.ZERO
	var stood := Vector2.ZERO
	var face := 0
	var left := 0.0
	## Until one who watches does something else.
	var mood := 0.0
	var show: Show = null
	## Where they are going first (INF: they are there).
	var goal := Vector2.INF
	## A guard at his post: nobody has borrowed him.
	var guard := false


class Show:
	var act := &""
	var lead: Doing
	var others: Array[Doing] = []
	var left := 0.0
	var join := 0.0
	var ball: Ball = null


## The ball, on its way from one child to the other and back. In the world, where it is.
class Ball extends Node2D:
	const R := 2.0
	const RED := Color("b04438")
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	## Seconds since it was kicked, and how long it rolls.
	var t := 0.0
	var rolls := 1.0
	var turn := 0.0

	func place() -> void:
		var k := clampf(t / rolls, 0.0, 1.0)
		k = 1.0 - (1.0 - k) * (1.0 - k)  # (it slows down)
		var was := position
		position = Iso.ground_to_screen(from.lerp(to, k))
		turn += position.distance_to(was) * 0.4
		queue_redraw()

	func _draw() -> void:
		var hop := absf(sin(clampf(t / rolls, 0.0, 1.0) * PI * 3.0)) * 3.0 * (1.0 - clampf(t / rolls, 0.0, 1.0))
		draw_rect(Rect2(-2.0, -0.75, 4.0, 1.5), Color(0.0, 0.0, 0.0, 0.25))
		var c := Vector2(0.0, -R - hop)
		draw_circle(c, R + 0.75, Color("2a1414"))
		draw_circle(c, R, RED)
		draw_rect(Rect2(c + Vector2(-1.25, -1.25), Vector2(0.75, 0.75)), RED.lightened(0.45))
		draw_rect(Rect2(c + Vector2.from_angle(turn) * 1.1 - Vector2(0.375, 0.375), Vector2(0.75, 0.75)), RED.darkened(0.4))


static var _on := -1

var _town: TownTalk
var _crowd: Crowd
var _mission: MissionTalk
var _world: Node
var _night := false
var _rng := RandomNumberGenerator.new()
var _doing: Array[Doing] = []
var _shows: Array[Show] = []
## Instance id -> when they may be asked again, on _now.
var _rests := {}
var _now := 0.0
var _look := 0.0
var _waters: Array = []
## The squares where pigeons live (Critters).
var _birds: Array = []
var _missed := 0
## The show that began last: the next is another.
var _show_in := 1.0
## Town.goods.
var _goods := []
var _last_show := &""
## Who found no place for a show, and until when they do not look for one (by instance id).
var _no_place := {}
var _gait_at := 0
## Begun tonight, by act.
var begun := {}


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--street=off" in OS.get_cmdline_user_args() else 1
	return _on == 1 and PeopleArt.hd


func setup(town: TownTalk, crowd: Crowd, mission: MissionTalk, night: bool, world: Node, seed_value: int, goods := []) -> StreetLife:
	_goods = goods
	_town = town
	_crowd = crowd
	_mission = mission
	_world = world
	_night = night
	_rng.seed = seed_value + SEED_OFFSET
	_waters = TownMist.water_rects()
	if Critters.on():
		_birds = Critters.places(City.current(), night).filter(func(f: Array) -> bool: return f[0] == "pigeon").map(func(f: Array) -> Rect2: return f[1])
	town.taken_over.connect(_on_taken_over)
	crowd.street = self
	for p in crowd.citizens:
		_give_gait(p)
	return self


## The shows now: [[act, where], ...], for those who play their music (TownSounds).
func shows() -> Array:
	return _shows.map(func(s: Show) -> Array: return [s.act, s.lead.at])


## Where somebody throws crumbs to the birds.
func feeding() -> PackedVector2Array:
	var out := PackedVector2Array()
	for d in _doing:
		if d.act == &"crumbs":
			out.append(d.at)
	return out


## Where children play and laugh now.
func playing() -> PackedVector2Array:
	var out := PackedVector2Array()
	for d in _doing:
		if d.act in [&"kick", &"jump", &"sword"] and is_instance_valid(d.person) and d.person.is_child():
			out.append(d.at)
	return out


func busy() -> int:
	return _doing.size()


func watching() -> int:
	return _shows.reduce(func(n: int, s: Show) -> int: return n + s.others.size(), 0)


## Ends everything at once, and gives everybody back.
func clear() -> void:
	for s in _shows.duplicate():
		_end_show(s)
	for d in _doing.duplicate():
		_end(d)


func leave_town() -> void:
	clear()
	if is_instance_valid(_town) and _town.taken_over.is_connected(_on_taken_over):
		_town.taken_over.disconnect(_on_taken_over)
	if is_instance_valid(_crowd) and _crowd.street == self:
		_crowd.street = null
	_town = null
	_crowd = null
	_mission = null


func _exit_tree() -> void:
	clear()


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if not is_instance_valid(_crowd) or not is_instance_valid(_town):
		return
	_now += delta
	if _crowd.alarms.stage >= AlarmManager.Stage.LOCAL_EMERGENCY:
		if not _doing.is_empty():
			clear()
		return
	_look += delta
	if _look >= LOOK_EVERY:
		_look = 0.0
		_seek()
	_show_in -= delta
	if _show_in <= 0.0:
		_show_in = SHOW_EVERY
		_seek_show()
	for s in _shows.duplicate():
		_play(s, delta)
	for d in _doing.duplicate():
		if d in _doing:  # (one who ends may end a show, and its others with it)
			_go_on(d, delta)


# --- Who does what -------------------------------------------------------------

## Whether `p` has nothing else to do and nobody needs them.
func _free(p: Person, places: Array) -> bool:
	if not p.is_alive() or p.soldier or p.inside or p.parked or p.kept or p.homeward or p.talking or p.mind != Person.Mind.CALM or p.last_place not in places \
			or p.stay_left < STAY_LEFT or p.sick_left > 0.0 or not Grief._at_rest(p) or p.held_by_god():
		return false
	var id := p.get_instance_id()
	return _town.lent_to(id) == &"" and not _town.has_tag(p) and not _town._mourned_near(p) and not (is_instance_valid(_mission) and _mission.is_named(id)) \
		and not _crowd.held_by_mission(p) and not (_crowd.routine != null and _crowd.routine.may_go_in(p))


## A guard or two at their posts, where the player looks.
func _seek_guards() -> void:
	var guards := _crowd.soldiers
	if guards.is_empty() or _rng.randf() > GUARD_SHARE:
		return
	for i in GUARDS_LOOKED_AT:
		var p: Variant = guards[_rng.randi_range(0, guards.size() - 1)]
		if is_instance_valid(p) and float(_rests.get(p.get_instance_id(), 0.0)) <= _now and _town._in_view(p) and _ask_guard(p):
			return


## Looks for people with time, first of all where the player looks, and finds something for one of them.
func _seek() -> void:
	_seek_guards()
	var people := _crowd.citizens
	if people.is_empty():
		return
	for i in mini(GAITS_LOOKED_AT, people.size()):
		_give_gait(people[_gait_at % people.size()])
		_gait_at += 1
	var asked := 0
	for i in LOOKED_AT:
		var p: Variant = people[_rng.randi_range(0, people.size() - 1)]
		if not is_instance_valid(p) or float(_rests.get(p.get_instance_id(), 0.0)) > _now:
			continue
		if not _town._in_view(p):
			_missed += 1
			if _missed < UNSEEN_EVERY:
				continue
			_missed = 0
		if not _free(p, [Place.HOME, Place.WORK, Place.LEISURE, Place.ERRAND]):
			continue
		if _ask(p):
			return
		asked += 1
		if asked >= ASKED:
			return


## Whether what goes on at `at` can be seen: no house near before it, no tree and no market stall.
static func open_view(at: Vector2, env: EnvironmentField) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(-0.6, -0.6), Vector2(0.45, -0.45), Vector2(-0.45, 0.45)]:
		if not HouseChores.in_sight(at + o, env):
			return false
	return not _behind_green(at, env)


static func _behind_green(at: Vector2, env: EnvironmentField) -> bool:
	for s in env.near(at + Vector2(0.8, 0.8), 1.4):
		if s.destroyed or s.kind not in [Structure.Kind.TREE, Structure.Kind.MARKET_STALL]:
			continue
		var d := s.center() - at
		if d.x + d.y > 0.1 and absf(d.x - d.y) < 1.3:
			return true
	return false


func _due(when: int) -> bool:
	return when == When.BOTH or (when == When.NIGHT) == _night


## Something for `p`: a show if they can give one, a wave or a laugh if somebody is there for it, else a thing of their own.
func _ask(p: Person) -> bool:
	if _lordly(p):
		return false
	var design := p.design_worn()
	if p.is_child() and p.last_place != Place.WORK and not _night and _begin_ball(p):
		return true
	if PeopleArt.has_act(design, &"wave") and _rng.randf() < WAVE_SHARE and _count(&"wave") < WAVES_MOST:
		var friend := _passing(p)
		if friend != null:
			return _begin(p, &"wave", _rng.randf_range(WAVES.x, WAVES.y), _toward(p, friend.seen_ground())) != null
	if PeopleArt.has_act(design, &"laugh") and _rng.randf() < LAUGH_SHARE:
		var friend := _beside(p)
		if friend != null:
			return _begin(p, &"laugh", _rng.randf_range(LAUGHS.x, LAUGHS.y), _toward(p, friend.seen_ground())) != null
	var can: Array[StringName] = []
	var sum := 0.0
	for act: StringName in SOLO:
		var a: Dictionary = SOLO[act]
		if _due(a.when) and p.last_place in a.at and PeopleArt.has_act(design, act) and _count(act) < int(a.most) and (not a.has("by") or _by(p, a.by) != Vector2.INF):
			can.append(act)
			sum += float(a.often)
	var roll := _rng.randf() * sum
	for act in can:
		roll -= float(SOLO[act].often)
		if roll < 0.0:
			var span: Vector2 = SOLO[act]["for"]
			var face := p.drawn_facing()
			if SOLO[act].get("by", &"") in [&"water", &"well"]:
				face = _toward(p, _by(p, SOLO[act].by))
			return _begin(p, act, minf(_rng.randf_range(span.x, span.y), p.stay_left - 1.0), face) != null
	return false


## The nearest point of what is done things at ("by") when `p` stands by it, or INF. The cold is where they stand.
func _by(p: Person, what: StringName) -> Vector2:
	var here := p.seen_ground()
	var places: Array = []
	match what:
		&"cold":
			return here if TownSeason.now == TownSeason.WINTER or TownAir.falling > 0.3 else Vector2.INF
		&"water":
			places = _waters
		&"well":
			places = City.current().wells() + City.current().fountains()
		&"barn":
			places = City.current().barns()
		&"birds":
			places = _birds if _crowd.citizens.filter(func(o: Variant) -> bool: return is_instance_valid(o) and not o.inside and o.ground_pos.distance_squared_to(here) < BIRDS_ROOM * BIRDS_ROOM).size() <= BIRDS_BESIDE + 1 else []
	var best := Vector2.INF
	for r: Rect2 in places:
		var at := here.clamp(r.position, r.end)
		if at.distance_to(here) < minf(float(NEAR[what]), best.distance_to(here) if best != Vector2.INF else INF):
			best = at
	return best


func _ask_guard(p: Person) -> bool:
	if p.acting >= 0 or p.has_goal() or p.talking or p.kept or p.inside or not p.is_alive() or p.mind != Person.Mind.POST or p.held_by_god() \
			or _crowd.alarms.stage != AlarmManager.Stage.NORMAL or _doing.filter(func(d: Doing) -> bool: return d.guard).size() >= GUARDS_MOST:
		return false
	for act: StringName in GUARDS:
		if _due(GUARDS[act][0]) and _rng.randf() < 0.5 and PeopleArt.has_act(p.design_worn(), act, p.drawn_facing()):
			var span: Vector2 = GUARDS[act][1]
			var d := Doing.new()
			d.person = p
			d.id = p.get_instance_id()
			d.act = act
			d.guard = true
			d.stood = p.ground_pos
			d.left = _rng.randf_range(span.x, span.y)
			_doing.append(d)
			p.perform(act)
			begun[act] = int(begun.get(act, 0)) + 1
			return true
	return false


func _count(act: StringName) -> int:
	var n := 0
	for d in _doing:
		if d.act == act:
			n += 1
	return n


## A grown-up who walks past `p`, at their ease.
func _passing(p: Person) -> Person:
	var here := p.seen_ground()
	for o: Variant in _crowd.citizens:
		if is_instance_valid(o) and o != p and o.has_goal() and o.mind == Person.Mind.CALM and not o.inside and o.is_alive() \
				and o.ground_pos.distance_squared_to(here) < WAVE_REACH * WAVE_REACH:
			return o
	return null


## Somebody who stands beside `p`.
func _beside(p: Person) -> Person:
	var here := p.seen_ground()
	for o: Variant in _crowd.citizens:
		if is_instance_valid(o) and o != p and not o.has_goal() and o.mind == Person.Mind.CALM and not o.inside and o.is_alive() \
				and o.seen_ground().distance_squared_to(here) < BESIDE * BESIDE:
			return o
	return null


static func _toward(p: Person, at: Vector2) -> int:
	return HouseDoors.facing(Iso.ground_to_screen(at) - Iso.ground_to_screen(p.seen_ground()))


## The view of `act` nearest to `face` that `design` is drawn in.
static func _view(design: String, act: StringName, face: int) -> int:
	return face if act == &"" or PeopleArt.has_act(design, act, face) else face & 1


func _begin(p: Person, act: StringName, seconds: float, face: int, show: Show = null, goal := Vector2.INF) -> Doing:
	if show == null and (_behind_green(p.seen_ground(), _crowd._env) or not HouseChores.in_sight(p.seen_ground(), _crowd._env)):
		_rests[p.get_instance_id()] = _now + REST.x
		return null
	var d := Doing.new()
	d.person = p
	d.id = p.get_instance_id()
	d.act = act
	d.at = p.seen_ground()
	d.stood = p.ground_pos
	d.face = _view(p.design_worn(), act, face)
	d.left = seconds
	d.show = show
	_doing.append(d)
	_town.lend(p, NAME)
	p.keep_at(d.at, d.face)
	if goal != Vector2.INF and goal.distance_to(d.at) > 0.001:
		d.goal = goal
	elif act != &"":
		_perform(p, act)
	return d


func _go_on(d: Doing, delta: float) -> void:
	var p: Variant = d.person
	if d.guard:
		d.left -= delta
		if d.left <= 0.0 or not is_instance_valid(p) or not p.is_alive() or p.has_goal() or p.talking or p.kept or p.inside or p.mind != Person.Mind.POST \
				or p.ground_pos.distance_to(d.stood) > 0.1 or p.held_by_god() or p.acting != Person.ACT or p.act != d.act:
			_end(d)
		return
	if not is_instance_valid(p) or not Grief._at_rest(p) or p.mind != Person.Mind.CALM or not p.is_alive() or p.inside or p.parked or p.held_by_god() \
			or p.ground_pos.distance_to(d.stood) > DRIFT or _town.lent_to(d.id) != NAME or p.stay_left < 0.6:
		_end(d)
		return
	if d.goal != Vector2.INF:
		_walk(d, p, delta)
		return
	d.left -= delta
	if d.left <= 0.0:
		_end(d)
		return
	p.keep_at(d.at, d.face)


## On the way to their place, as one who goes to a chore is (HouseChores).
func _walk(d: Doing, p: Person, delta: float) -> void:
	var was := Iso.ground_to_screen(d.at)
	d.at = d.at.move_toward(d.goal, PACE * delta)
	var way := Iso.ground_to_screen(d.at) - was
	p.keep_at(d.at, HouseDoors.facing(way) if way.length_squared() > 0.0001 else d.face)
	p.show_walk(0.1)
	if d.at.distance_to(d.goal) > 0.02:
		return
	d.at = d.goal  # (the very spot that was looked at: a hair beside it a roof may hide him)
	d.goal = Vector2.INF
	p.keep_at(d.at, d.face)
	if d.show != null and d.show.lead != d:
		d.face = _view(p.design_worn(), d.act, _toward(p, d.show.lead.at))
		p.keep_at(d.at, d.face)
	if d.act != &"":
		_perform(p, d.act)


func _perform(p: Person, act: StringName) -> void:
	p.perform(act, _rng.randf_range(0.0, 0.4))
	begun[act] = int(begun.get(act, 0)) + 1


## Ground near `p` that is free of people, and in the open if `seen`: where they stand if that will do, else a few steps away; INF if there is none.
## Within `ring` of `about`, if that is given.
func _place_near(p: Person, seen: bool, about := Vector2.INF, ring := Vector2.ZERO) -> Vector2:
	var here := p.seen_ground()
	var others := PackedVector2Array()
	for o: Variant in _crowd.citizens:
		if is_instance_valid(o) and o != p and not o.inside and o.ground_pos.distance_squared_to(p.ground_pos) < 12.0:
			others.append(o.seen_ground())
	for d in _doing:
		if d.goal != Vector2.INF:
			others.append(d.goal)
	var views := 0
	for i in 14:
		var g := here
		if i > 0:
			g = p.ground_pos + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * REACH if about == Vector2.INF \
				else about + Vector2.from_angle((here - about).angle() + _rng.randf_range(-1.0, 1.0)) * _rng.randf_range(ring.x, ring.y)
		if g.distance_to(p.ground_pos) > REACH or (about != Vector2.INF and (g.distance_to(about) < ring.x or g.distance_to(about) > ring.y)):
			continue
		var free := true
		for o in others:
			if o.distance_squared_to(g) < ELBOW * ELBOW:
				free = false
				break
		if not free or (i > 0 and not _clear(here, g)):
			continue
		if not seen:
			return g
		views += 1
		if open_view(g, _crowd._env) and not _behind_goods(g) and _room_round(g):
			return g
		if views >= 5:
			break
	return Vector2.INF


## Whether barrels or crates hide the legs of somebody at `g`, who may sit.
func _behind_goods(g: Vector2) -> bool:
	var p := Iso.ground_to_screen(g)
	var low := Rect2(p + LOW.position, LOW.size)
	return _goods.any(func(b: Array) -> bool: return b[1] > p.y and low.intersects(b[0]))


## Whether nothing stands close before `g`, and those who stand round it can be seen as well: to the left, to the right and in front, two of the three.
func _room_round(g: Vector2) -> bool:
	if not HouseChores.in_sight(g + Vector2(0.55, 0.55), _crowd._env):
		return false
	var n := 0
	for o: Vector2 in [Vector2(-1.1, 1.1), Vector2(1.1, -1.1), Vector2(0.9, 0.9)]:
		n += 1 if HouseChores.in_sight(g + o, _crowd._env) else 0
	return n >= 2


func _end(d: Doing) -> void:
	_doing.erase(d)
	_rests[d.id] = _now + _rng.randf_range(REST.x, REST.y)
	if d.guard:
		if is_instance_valid(d.person) and d.person.acting == Person.ACT and d.person.act == d.act:
			d.person.act_off()
		return
	if is_instance_valid(_town):
		_town.take_back(d.id, NAME)
	if is_instance_valid(d.person):
		d.person.act_off()
		d.person.let_go()
	var s := d.show
	d.show = null
	if s != null:
		s.others.erase(d)
		if s.lead == d or s.ball != null:
			_end_show(s)


func _on_taken_over(id: int, from: StringName) -> void:
	if from != NAME:
		return
	for d in _doing.duplicate():
		if d.id == id:
			_end(d)


# --- Shows ---------------------------------------------------------------------

## A show begins where most people stand.
func _seek_show() -> void:
	if _shows.filter(func(s: Show) -> bool: return s.ball == null).size() >= int(PLAYS[_night]):
		return
	var people := _crowd.citizens
	var can := []
	var asked := 0
	var from := _rng.randi_range(0, maxi(people.size() - 1, 0))
	for i in people.size():
		var p: Variant = people[(from + i) % people.size()]
		if not is_instance_valid(p) or p.stay_left < SHOW_STAY or float(_no_place.get(p.get_instance_id(), 0.0)) > _now:
			continue
		var act := &"" if _lordly(p) else _show_of(p.design_worn())
		if act == &"" or not _free(p, [Place.LEISURE, Place.ERRAND, Place.HOME]):
			continue
		var n := _about(p, act)
		if n >= _crowd_for(act):
			n += (SEEN_COUNTS if _town._in_view(p) else 0) + (0 if begun.has(act) else NEW_COUNTS)
			can.append([n, p, act])
		asked += 1
		if asked >= PLAYERS_LOOKED_AT:
			break
	can.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for c: Array in can.slice(0, PLAYERS_ASKED):
		if _begin_show(c[1], c[2]):
			return


## The nobles and the Mayor wear a townsman's look, but they neither work nor play in the street. They may watch.
func _lordly(p: Person) -> bool:
	return p.profile != null and p.profile.role in [CitizenProfile.Role.NOBLE, CitizenProfile.Role.MAYOR]


## The show one of that look can give now, or none.
func _show_of(design: String) -> StringName:
	for act: StringName in SHOWS:
		if act != _last_show and _due(SHOWS[act].when) and PeopleArt.has_act(design, act) and not _shows.any(func(s: Show) -> bool: return s.act == act):
			return act
	return &""


## Whether `p` has time to watch `act`: one who is busy with a thing of their own leaves it for a show. Children hear a story.
func _may_watch(p: Person, act: StringName) -> bool:
	if act == &"tell" and not p.is_child():
		return false
	var d := _own(p.get_instance_id())
	return p.stay_left > STAY_LEFT if d != null else _free(p, [Place.LEISURE, Place.ERRAND, Place.HOME])


## What somebody does by themselves, or null.
func _own(id: int) -> Doing:
	for d in _doing:
		if d.id == id:
			return d if d.show == null and not d.guard else null
	return null


## So many must be near before `act` begins. A story has fewer: only children hear it.
func _crowd_for(act: StringName) -> int:
	return CHILDREN if act == &"tell" else int(CROWD[_night])


## How many near `p` have time to watch.
func _about(p: Person, act: StringName) -> int:
	var n := 0
	for o: Variant in _crowd.citizens:
		if is_instance_valid(o) and o != p and o.ground_pos.distance_squared_to(p.ground_pos) < COMES.y * COMES.y and _may_watch(o, act):
			n += 1
	return n


func _begin_show(p: Person, act: StringName) -> bool:
	for s in _shows:
		if s.act == act:
			return false
		if s.lead.at.distance_to(p.seen_ground()) < SHOWS_APART and not (act in MUSIC and s.act in MUSIC and s.lead.at.distance_to(p.seen_ground()) < COMES.y):
			return false
	var at := _place_near(p, true) if _about(p, act) >= _crowd_for(act) else Vector2.INF
	if at == Vector2.INF:
		_no_place[p.get_instance_id()] = _now + NO_PLACE
		return false
	var s := Show.new()
	s.act = act
	var span: Vector2 = SHOWS[act]["for"]
	s.left = minf(_rng.randf_range(span.x, span.y), p.stay_left - 1.0)
	s.lead = _begin(p, act, s.left, p.drawn_facing() & 1, s, at)
	_last_show = act
	_shows.append(s)
	return true


func _play(s: Show, delta: float) -> void:
	s.left -= delta
	if s.left <= 0.0 and s.ball == null and s.act != &"tell" and s.others.size() >= CHEER_FROM:
		cheered.emit(s.lead.at)
	if s.left <= 0.0 or not s.lead in _doing:
		_end_show(s)
		return
	if s.ball != null:
		_kick_on(s, delta)
		return
	if s.lead.goal != Vector2.INF:
		return
	s.join -= delta
	if s.join <= 0.0:
		s.join = JOIN_EVERY
		if s.others.size() < WATCHERS:
			_join(s)
	for d in s.others:
		d.mood -= delta
		if d.mood <= 0.0 and d.goal == Vector2.INF and is_instance_valid(d.person):
			_change_mood(s, d)


## One more comes to the show: somebody who stands near it anyway turns to it, and comes a little nearer if there is room.
func _join(s: Show) -> void:
	for p: Variant in _crowd.citizens:
		if not is_instance_valid(p):
			continue
		var far: float = p.ground_pos.distance_to(s.lead.at)
		if far < COMES.x or far > COMES.y or not _may_watch(p, s.act):
			continue
		var at: Vector2 = p.seen_ground() if far > RING.x and far < RING.y else _place_near(p, false, s.lead.at, RING)
		if at == Vector2.INF:
			continue
		var own := _own(p.get_instance_id())
		if own != null:
			_end(own)
		var d := _begin(p, &"", minf(s.left, p.stay_left), _toward(p, s.lead.at), s, at)
		d.mood = 0.4 + _rng.randf() * 1.2
		s.others.append(d)
		return


func _change_mood(s: Show, d: Doing) -> void:
	var p: Person = d.person
	var design := p.design_worn()
	d.mood = _rng.randf_range(MOOD.x, MOOD.y)
	var next := &""
	if s.act == &"tell":
		next = &"listen"
		d.mood = s.left + 1.0
	elif p.is_child():
		next = &"jump" if _rng.randf() < CLAPS else &""
	else:
		var roll := _rng.randf()
		if s.act in MUSIC and roll < DANCES and PeopleArt.has_act(design, &"dance"):
			next = &"dance"
		elif roll < DANCES + CLAPS:
			next = &"clap" if PeopleArt.has_act(design, &"clap") else &"laugh"
	d.act = next
	d.face = _view(design, next, _toward(p, s.lead.at))
	if next == &"" or not p.perform(next, _rng.randf_range(0.0, 0.5)):
		p.act_off()


func _end_show(s: Show) -> void:
	_shows.erase(s)
	if s.ball != null:
		s.ball.queue_free()
		s.ball = null
	for d: Doing in s.others + ([s.lead] as Array[Doing]):
		d.show = null
		if d in _doing:
			_end(d)
	s.others.clear()


# --- The ball ------------------------------------------------------------------

func _begin_ball(p: Person) -> bool:
	if not is_instance_valid(_world) or p.stay_left < BALL_STAY or not PeopleArt.has_act(p.design_worn(), &"kick") or _shows.filter(func(s: Show) -> bool: return s.ball != null).size() >= BALLS_MOST:
		return false
	var here := p.seen_ground()
	for o: Variant in _crowd.citizens:
		if not is_instance_valid(o) or o == p or not o.is_child() or o.stay_left < BALL_STAY or not PeopleArt.has_act(o.design_worn(), &"kick"):
			continue
		var there: Vector2 = o.seen_ground()
		var far := there.distance_to(here)
		if far < BALL_APART.x or far > BALL_APART.y or not _free(o, [Place.HOME, Place.LEISURE, Place.ERRAND]) or not _clear(here, there):
			continue
		if not open_view(here, _crowd._env) or not open_view(there, _crowd._env):
			continue
		var s := Show.new()
		s.act = &"kick"
		s.left = minf(_rng.randf_range(BALL_FOR.x, BALL_FOR.y), minf(p.stay_left, o.stay_left) - 1.0)
		s.lead = _begin(p, &"kick", s.left + 1.0, _toward(p, there), s)
		s.others.append(_begin(o, &"", s.left + 1.0, _toward(o, here), s))
		s.ball = Ball.new()
		s.ball.from = here
		s.ball.to = there
		s.ball.rolls = far / BALL_PACE
		s.ball.t = -BALL_KICK
		_world.add_child(s.ball)
		s.ball.place()
		_shows.append(s)
		return true
	return false


func _clear(from: Vector2, to: Vector2) -> bool:
	var n := ceili(from.distance_to(to) / 0.2)
	for i in n:
		if _crowd._env.blocked(from.lerp(to, float(i + 1) / n), 0.05):
			return false
	return true


func _kick_on(s: Show, delta: float) -> void:
	var b := s.ball
	b.t += delta
	if b.t >= b.rolls:
		# It is there: the other kicks it back.
		var kicker: Doing = s.lead if b.to == s.lead.at else s.others[0]
		var other: Doing = s.others[0] if kicker == s.lead else s.lead
		b.to = other.at
		b.from = kicker.at
		b.rolls = b.from.distance_to(b.to) / BALL_PACE * _rng.randf_range(0.9, 1.3)
		b.t = -BALL_KICK
		for d: Doing in [kicker, other]:
			if is_instance_valid(d.person):
				d.person.act_off()
		if is_instance_valid(kicker.person):
			kicker.person.perform(&"kick")
	b.place()


# --- Ways to walk --------------------------------------------------------------

## How `p` walks tonight: by their look and a number that stays theirs; asked again now and then, for the looks may change with the clothes.
func _give_gait(p: Variant) -> void:
	if not is_instance_valid(p) or p.soldier:
		return
	var way: Array = GAITS.get(PeopleArt.plain(p.design_worn()), [])
	p.walk_act = way[0] if not way.is_empty() and _due(way[1]) and absi(p.stagger_key() * 53 + 29) % 100 < int(way[2]) and PeopleArt.has_act(p.design_worn(), way[0]) else &""
