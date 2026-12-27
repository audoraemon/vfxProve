class_name Grief
extends Node
## The town mourns its dead: who lost whom, one cry of the name, a mourner drawn kneeling where they next stay somewhere, a
## few words there, and the tear marks. It stands beside TownTalk and MissionTalk and offers the talk layer scenes of their
## kind (`loud` and `marks`). Shown only: it sets no goal, mind, anchor, stay or status, moves nobody, only reads
## `stay_left`, and draws every random number from its own generator.

## A death of a citizen the town could know of, a child's too.
signal died(at: Vector2)

## Nobody talks this near somebody weeping, in units.
const HUSH := 6.0
## Family mourns from this far (less where sight is shorter), the nearest so many grown-ups and every child of it.
const FAMILY_REACH := 10.0
const FAMILY_GROWN := 2
## With no family near, one friend from this far; a neighbour's home stands this near the dead one's.
const FRIEND_REACH := 6.0
const HOME_NEAR := 3.0
## The cry comes so long after the death, one in so many seconds, and not at all when it would be this late.
const CRY_AFTER := Vector2(0.3, 0.9)
const CRY_APART := 6.0
const CRY_LATE := 1.5
## A mourner kneels within this long of the death, once free for FREE_FOR with STAY_LEFT seconds of a stay still to come:
## the first pause after a fright lasts about a second.
const WEEP_WITHIN := 90.0
const STAY_LEFT := 8.0
const FREE_FOR := 0.5
const WEEP_SECONDS := 20.0
const WEEP_MAX := 4
const WAITING_MAX := 6
## One who stays somewhere drifts up to 0.6 each way about the place: this much is still the same spot.
const DRIFT := 1.0
## A weeping line waits this long for silence, then is only there to be read in the mark.
const WAIT_TO_SPEAK := 6.0
const COMFORT_REACH := 2.5
const COMFORT_CHANCE := 0.6
## One who got up is taken back once drawn where they really are, or after this long: a talk picking them on the way
## would stop them there.
const HOME_AFTER := 3.0
## Deaths whose mourners are looked for in one step. A search takes up to 0.65 ms in the Capital, so eight at once were a
## 5 ms frame when many die together; two still look at thirty within 0.75 s.
const SEARCH_SLICE := 2
const SEED_OFFSET := 107
## One still to weep is asked whether they can, for their mark, at least this often.
const ASK_WITHIN := 0.25
## Grief is shown where it can be seen: nobody kneels behind a building while the death is younger than this.
const WEEP_HIDDEN := 45.0
## One who kneels is looked at here, so many px above their feet; a stop moved no further than HID_SAME is judged once.
const HID_MIDDLE := 10.0
const HID_SAME := 0.25
## The figure of one on their knees and of one standing, in px above their feet; one in front who hides more than COVERED of
## the kneeling one is in the way.
const KNEELING := Vector2(12.0, 14.0)
const STANDING := Vector2(12.0, 18.0)
const COVERED := 0.4
## Slack for seconds added up in steps.
const _HAIR := 0.001

## Where a weeping has got to in its words.
enum { SAY, FIRST, COMFORT, SECOND, DONE }


## One death.
class Loss:
	var id := 0
	var name := ""
	var family := -1
	var work := Vector2.INF
	var home := Vector2.INF
	var at := Vector2.ZERO
	## What killed, as the weeping words ask it (&"": nothing to say of it).
	var look: StringName
	var child := false
	var named := false
	var age := 0.0
	## Its cry is due at this age; `cried`: it has been said, or never will be.
	var due := 0.0
	var cried := false
	## A grown-up mourns it; somebody has wept for it; its time for weeping is over.
	var mourned := false
	var wept := false
	var closed := false


## One who lost somebody.
class Mourner:
	## Untyped: they may be freed.
	var person: Variant
	var id := 0
	var child := false
	var tie: StringName
	## The last one lost, and all of them.
	var loss: Loss
	var all: Array = []
	## The one knelt for: what this weeping says, the comfort too, is about that one.
	var knelt: Loss
	var scene: MissionTalk.Scene
	var free_for := 0.0
	## Whether they could, for the mark, when last asked at `asked` on grief's clock.
	var fit := false
	var asked := -INF
	## Whether the stop at `hid_at` is hidden, judged when `hid_epoch` buildings had fallen or risen.
	var hid := false
	var hid_at := Vector2.INF
	var hid_epoch := -1
	## Has knelt (or, a child, stood) already tonight.
	var done := false
	## Whether somebody stood in front of them when last asked, at `covered_asked` on grief's clock.
	var covered := false
	var covered_asked := -INF
	## Drawn on `spot` now, turned to `face`, for `time` seconds; `stood` is where they truly were when they went down.
	var down := false
	var spot := Vector2.INF
	var stood := Vector2.INF
	var face := 0
	var time := 0.0
	## The words of this weeping, where they have got to, and the seconds there.
	var words := PackedStringArray()
	var phase := DONE
	var wait := 0.0
	var comforter: Variant = null
	var comforter_id := 0


## The cry or the first weeping line, or null.
var loud: MissionTalk.Scene:
	set(value):
		if value != loud:
			loud = value
			spoken += 1
## Scenes of one or two people: tear marks, weeping, comfort. None of them is `loud`.
var marks: Array = []
## Rises when `loud` changes.
var spoken := 0
## The world the player sees, in world pixels; the layer's to set.
var screen := Rect2()
## Every death of the night the town knows of.
var losses: Array = []
## Cries said, deaths somebody wept for, deaths with a grown-up mourner, and of those the ones nobody wept for in time.
var cries := 0
var wept := 0
var mourned := 0
var unwept := 0
## The chance somebody near answers a weeping; a test sets its own.
var comfort_chance := COMFORT_CHANCE

var _town: TownTalk
var _crowd: Crowd
var _memory: TownMemory
## The town's buildings, for who can be seen; null: nothing hides anybody.
var _env: EnvironmentField
var _mission: MissionTalk
var _field: EnemyField
var _rng := RandomNumberGenerator.new()
var _seed := 0
## Instance ids -> Mourner; -> true for those who mourn a child; -> name; family -> names dealt in it.
var _mourners := {}
var _silent := {}
var _names := {}
var _dealt := {}
## Deaths waiting for their mourners to be looked for, and a doom's waiting to be judged seen or not.
var _pending: Array = []
var _doomed: Array = []
## The delay of the cry, drawn once for all who die between two steps: the nearest to the screen's middle is then chosen.
var _due := -1.0
## The Mourners drawn on a spot now.
var _down: Array = []
## Instance ids of mourners -> whether they are able, asked once a step.
var _fit := {}
## Whether this step's one look for who stands in front has been had: many ready at once would else all look in one frame.
var _cover_asked := false
## Seconds stepped, and how many first asks there have been: they spread the turns.
var _clock := 0.0
var _turns := 0
## Those on their way back to their true place, still ours: [person, instance id, seconds].
var _returning: Array = []
var _cry: Mourner
var _cry_time := 0.0
var _since_cry := CRY_APART
## Words said this night.
var _used := {}
var _frames := 0
var _owed := 0.0


func setup(town: TownTalk, crowd: Crowd, memory: TownMemory, mission: MissionTalk, seed_value: int) -> Grief:
	leave_town()
	_town = town
	_crowd = crowd
	_env = crowd._env
	_memory = memory
	_mission = mission
	_seed = seed_value
	_rng.seed = seed_value + SEED_OFFSET
	_frames = 2  # two frames ahead of the town's talk and one ahead of the mission's
	_owed = 0.0
	town.grief = self
	town.taken_over.connect(_on_taken_over)
	for i in crowd.citizens.size():
		_deal(crowd.citizens[i], i)
	return self


## Listens to the deaths of `field`; null lets go.
func attach(field: EnemyField) -> void:
	if is_instance_valid(_field) and _field.enemy_killed.is_connected(_on_killed):
		_field.enemy_killed.disconnect(_on_killed)
	_field = field
	if field != null:
		field.enemy_killed.connect(_on_killed)


## Ends the cry and every weeping: everybody stands and is given back. Who lost whom stays known.
func clear() -> void:
	_stop()
	for one: Array in _returning:
		_give_back(one[1])
	_returning.clear()
	_pending.clear()
	_doomed.clear()
	marks = []


## The night is left or begun again: nothing is known any more and nothing is listening.
func leave_town() -> void:
	clear()
	attach(null)
	if is_instance_valid(_town):
		if _town.taken_over.is_connected(_on_taken_over):
			_town.taken_over.disconnect(_on_taken_over)
		if _town.grief == self:
			_town.grief = null
	_town = null
	_crowd = null
	_env = null
	_memory = null
	_mission = null
	_mourners.clear()
	_silent.clear()
	_names.clear()
	_dealt.clear()
	_used.clear()
	losses.clear()
	cries = 0
	wept = 0
	mourned = 0
	unwept = 0
	_since_cry = CRY_APART
	_due = -1.0


func _process(delta: float) -> void:
	_owed += delta
	_frames += 1
	if _frames >= TownTalk.STEP_FRAMES:
		var due := _owed
		_frames = 0
		_owed = 0.0
		_step(due)
	_keep()  # every frame: the crowd has stepped, and a kneeling one must not slide


func _exit_tree() -> void:
	clear()


## `delta` seconds of everything.
func step(delta: float) -> void:
	_step(delta)
	_keep()


## {} or {"name", "tie", "loss"}: the last one the person of instance id `id` lost.
func lost(id: int) -> Dictionary:
	var m: Mourner = _mourners.get(id)
	return {} if m == null else {"name": m.loss.name, "tie": m.tie, "loss": m.loss}


## Whether they mourn a child: nobody speaks of it, and they are in no talk again tonight.
func silent(id: int) -> bool:
	return _silent.has(id)


## Whether `at` is within HUSH of somebody weeping.
func hushed_at(at: Vector2) -> bool:
	for m: Mourner in _down:
		if not m.child and is_instance_valid(m.person) and m.person.ground_pos.distance_to(at) <= HUSH:
			return true
	return false


## The name `p` has, dealt now for one who came later.
func name_of(p: Person) -> String:
	var id := p.get_instance_id()
	if not _names.has(id):
		var index := 0
		var all: Array = _crowd.citizens if is_instance_valid(_crowd) else []
		while index < all.size() and not (is_instance_valid(all[index]) and all[index] == p):
			index += 1
		_deal(p, index)
	return _names[id]


## No two of one family get one name: each takes the next after the family's own place in the list.
func _deal(p: Variant, index: int) -> void:
	if not is_instance_valid(p):
		return
	var family: int = -1 if p.profile == null else p.profile.family
	var place := 0
	if family >= 0:
		place = int(_dealt.get(family, 0))
		_dealt[family] = place + 1
	_names[p.get_instance_id()] = GriefText.NAMES[(hash([_seed, family if family >= 0 else index]) + place) % GriefText.NAMES.size()]


## Grief says and begins nothing: Town talk is off, or the town is leaving.
func _quiet() -> bool:
	return not Settings.live_talk or _crowd.alarms.stage >= AlarmManager.Stage.EVACUATION


## A death, by TownMemory's rules of what the town could know -- but a child's counts and a soldier's does not.
func _on_killed(enemy: DummyEnemy, kind: StringName) -> void:
	var p := enemy as Person
	if p == null or not is_instance_valid(_crowd):
		return
	var id := p.get_instance_id()
	for m: Mourner in _down.duplicate():
		if m.id == id:
			_stand_up(m)  # their body lies where the rules have it, in this same frame
		elif m.comforter_id == id:
			_say_no_more(m)
	if _cry != null and _cry.id == id:
		_end_cry()
	if p.soldier or kind == &"gone" or kind == &"grave" or kind == &"borrowed" or Crowd.SILENT_KINDS.has(kind):
		return
	var at := p.ground_pos
	if _crowd.is_veiled(at) or _crowd.is_hushed():
		return
	var loss := Loss.new()
	loss.id = id
	loss.name = name_of(p)
	loss.at = at
	loss.look = _look(kind)
	loss.named = is_instance_valid(_mission) and _mission.is_named(id)  # now: the casts drop the dead at their next reading
	if p.profile != null:
		loss.family = p.profile.family
		loss.work = p.profile.work
		loss.home = p.profile.home
		loss.child = p.is_child()
	if kind == &"doom" or kind == &"dreamless":
		_doomed.append(loss)  # judged at the next step, when the cast's other victims have fallen too
	else:
		_known(loss)


func _known(loss: Loss) -> void:
	died.emit(loss.at)
	if _quiet():
		return
	if _due < 0.0:
		_due = _rng.randf_range(CRY_AFTER.x, CRY_AFTER.y)
	loss.due = _due
	losses.append(loss)
	_pending.append(loss)


static func _look(kind: StringName) -> StringName:
	match kind:
		&"fire", &"cinder", &"ember":
			return &"fire"
		&"lightning", &"smite":
			return &"lightning"
		&"water":
			return &"flood"
	return &""


## Whether a citizen out of doors stood near enough to see a doom's dead.
func _seen_death(at: Vector2) -> bool:
	var reach := _crowd.doom_witness(at)
	for one: Variant in _crowd.citizens:
		if is_instance_valid(one) and one.is_alive() and not one.inside and not one.parked and one.ground_pos.distance_to(at) <= reach:
			return true
	return false


## Whether `p` can mourn at all, as things are now. Children too.
func _able(p: Person) -> bool:
	if not p.is_alive() or p.profile == null or p.soldier or p.inside or p.parked or p.sick_left > 0.0 or p.held_by_god() \
			or p.mind == Person.Mind.DUTY or p.mind == Person.Mind.FIGHT or p.mind == Person.Mind.ASLEEP:
		return false
	var id := p.get_instance_id()
	if _town.has_tag(p) or _town.lent_to(id) == &"mission" or (is_instance_valid(_mission) and _mission.is_named(id)):
		return false
	return not _crowd.held_by_mission(p)  # the dearest question last: it asks every mission


## Whether the game lets nobody hear `p` shout, as Crowd._voice() has it: in a silenced town or place, a shadow, the dreaded.
func _mute(p: Person) -> bool:
	return _crowd.is_hushed() or _crowd.is_hushed_at(p.ground_pos) or (not p.statuses.is_empty() and (p.is_shadow() or p.is_dreaded()))


## _able() of a mourner, asked once a step; false for a freed one.
func _fit_now(m: Mourner) -> bool:
	if not is_instance_valid(m.person):
		return false
	if not _fit.has(m.id):
		_fit[m.id] = _able(m.person)
	return _fit[m.id]


## Standing somewhere with nothing to do and nothing wrong.
static func _at_rest(p: Person) -> bool:
	return p.state == DummyEnemy.State.WANDER and not p.is_down() and not p.is_frozen() and not p.has_goal() and p.statuses.is_empty() \
		and (p.mind == Person.Mind.CALM or p.mind == Person.Mind.RECOVER)


## How far from a point a building of `env` can stand and still cover it, by the tallest one; per field, kept until it is built in.
static var _reach_of := 0
static var _reach_epoch := -1
static var _reach := 0.0


static func _cover_reach(env: EnvironmentField) -> float:
	if _reach_of != env.get_instance_id() or _reach_epoch != env.layout_epoch:
		_reach_of = env.get_instance_id()
		_reach_epoch = env.layout_epoch
		var tallest := 0.0
		for s in env.structures():
			if is_instance_valid(s):
				tallest = maxf(tallest, s.max_height)
		_reach = (tallest + Person.ROOF_MARGIN) / 32.0 + 1.0  # up the screen by 32 px is one unit back along both axes
	return _reach


## Whether the middle of somebody on their knees at ground `at` is inside the drawn shape of a standing building in front of
## them ("in front" as Person.sort_bias_for() has it).
static func hidden(at: Vector2, env: EnvironmentField) -> bool:
	if env == null:
		return false
	var middle := Iso.ground_to_screen(at) - Vector2(0.0, HID_MIDDLE)
	# Only what stands toward the front can cover: the square from a unit behind them to the reach ahead, a quarter of the ground.
	var half := _cover_reach(env) * 0.5
	for s in env.near(at + Vector2(half - 0.5, half - 0.5), half + 0.5):
		var fp := s.footprint
		if s.destroyed or s.walkable or at.x >= fp.end.x or at.y >= fp.end.y or fp.has_point(at):
			continue
		if s.kind == Structure.Kind.TREE:
			if Geometry2D.is_point_in_polygon(middle, TownDecor._tree_shape(Iso.ground_to_screen(fp.get_center()), s.height)):
				return true
			continue
		var box := Person._screen_box(fp, s.height)
		if s.kind == Structure.Kind.MARKET_STALL:
			if box.has_point(middle):
				return true
		elif box.grow(TownDecor.SILHOUETTE_GROW).has_point(middle) and Geometry2D.is_point_in_polygon(middle, TownDecor._silhouette(fp, s.height)):
			return true
	return false


## Whether `front`, standing, hides more than COVERED of somebody on their knees with their feet at `at_px` (world pixels).
static func covers(front: Person, at_px: Vector2) -> bool:
	var feet := front.foot_px()
	if feet.y < at_px.y:
		return false
	var knelt := Rect2(at_px - Vector2(KNEELING.x * 0.5, KNEELING.y), KNEELING)
	var shared := knelt.intersection(Rect2(feet - Vector2(STANDING.x * 0.5, STANDING.y), STANDING))
	return shared.get_area() > COVERED * knelt.get_area()


## Whether somebody who stands, not one walking by or lying there, is in front of `m` where they are drawn; asked at most
## every ASK_WITHIN, and of one mourner a step: another waits, as if covered, for the next one.
func _covered_now(m: Mourner) -> bool:
	if _clock - m.covered_asked < ASK_WITHIN - _HAIR:
		return m.covered
	if _cover_asked:
		return true
	_cover_asked = true
	m.covered_asked = _clock
	m.covered = false
	var feet: Vector2 = m.person.foot_px()
	var about := Rect2(m.person.seen_ground() - Vector2(2.0, 2.0), Vector2(4.0, 4.0))  # nobody farther off can cover
	for one: Variant in _crowd._field.fighters_in_rect(about):
		var p := one as Person
		if p != null and p != m.person and not p.inside and not p.parked and p.visible and not p.is_down() \
				and not ElbowRoom._on_his_way(p) and covers(p, feet):
			m.covered = true
			break
	return m.covered


## hidden() of the place `m` is drawn at, judged once a stop.
func _hidden_now(m: Mourner) -> bool:
	if _env == null:
		return false
	var at: Vector2 = m.person.seen_ground()
	if m.hid_epoch != _env.destroy_epoch or at.distance_to(m.hid_at) > HID_SAME:
		m.hid = hidden(at, _env)
		m.hid_at = at
		m.hid_epoch = _env.destroy_epoch
	return m.hid


## Whether `m` is on the screen and behind nothing.
func _in_sight(m: Mourner) -> bool:
	return (not screen.has_area() or screen.has_point(m.person.position)) and not _hidden_now(m)


## Looks, once, for who mourns `loss`: family near, else one friend.
func _search(loss: Loss) -> void:
	if loss.named:
		return
	var grown: Array = []  # [distance, person]
	var children: Array = []
	var talked: Array = []
	var work: Array = []
	var home: Array = []
	for one: Variant in _crowd.citizens:
		if not is_instance_valid(one):
			continue
		var p: Person = one
		if p.profile == null or p.get_instance_id() == loss.id:
			continue
		var d := p.ground_pos.distance_to(loss.at)
		if loss.family >= 0 and p.profile.family == loss.family:
			if d <= FAMILY_REACH and d <= FAMILY_REACH * _crowd.sight_scale_at(p.ground_pos, loss.at) and _able(p):
				(children if p.is_child() else grown).append([d, p])
		elif not loss.child and d <= FRIEND_REACH and not p.is_child() and _able(p):
			if _town.talked_with(p.get_instance_id(), loss.id):
				talked = _nearer(talked, d, p)
			elif loss.work != Vector2.INF and p.profile.work == loss.work:
				work = _nearer(work, d, p)
			elif loss.home != Vector2.INF and p.profile.home.distance_to(loss.home) <= HOME_NEAR:
				home = _nearer(home, d, p)
	grown.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(FAMILY_GROWN, grown.size()):
		_mourns(grown[i][1], loss, &"family")
	for one: Array in children:
		_mourns(one[1], loss, &"family")
	if grown.is_empty():  # children have no words: a friend cries even beside them
		for friend: Array in [[talked, &"talk"], [work, &"work"], [home, &"home"]]:
			if not (friend[0] as Array).is_empty():
				_mourns(friend[0][1], loss, friend[1])
				break


static func _nearer(best: Array, d: float, p: Person) -> Array:
	return [d, p] if best.is_empty() or d < best[0] else best


func _mourns(p: Person, loss: Loss, tie: StringName) -> void:
	var id := p.get_instance_id()
	for other: Mourner in _down.duplicate():
		if other.comforter_id == id:
			_say_no_more(other)  # they were answering another: now they have their own to weep for
	var m: Mourner = _mourners.get(id)
	if m == null:
		m = Mourner.new()
		m.person = p
		m.id = id
		m.child = p.is_child()
		m.scene = MissionTalk.Scene.new()
		# The one row entry is what the layer asks the mood of any line from.
		m.scene.row = {"kind": &"grief", "say": [["mourner", "", {"mood": &"sorrow"}]]}
		m.scene.topic = &"grief"
		m.scene.mark = &"tear"
		m.scene.mood = &"sorrow"
		_wordless(m)
		_mourners[id] = m
	m.loss = loss
	m.tie = tie
	m.all.append(loss)
	if loss.child:
		_silent[id] = true
	if not m.child and not loss.mourned:
		loss.mourned = true
		mourned += 1
	_town.hush(id)  # a talk they are in may not go on as it was
	if loss.child and m.down:
		_say_no_more(m)  # nobody speaks of a dead child: only the mark stays


## No further word of `m`'s weeping, and no cry: the mark alone.
func _say_no_more(m: Mourner) -> void:
	_drop_comforter(m)
	m.phase = DONE
	if m == _cry:
		_end_cry()
	if loud == m.scene:
		loud = null
	_wordless(m)


## `m`'s scene with them alone and nothing said: the mark.
func _wordless(m: Mourner) -> void:
	var s := m.scene
	s.people = [m.person]
	s.ids = [m.id]
	s.roles = [&"mourner"]
	s.places = [Vector2.INF]
	s.keys = ["mourner"]
	s.lines = PackedStringArray()
	s.by = [0]
	s.says = []
	s.line = 0
	s.hold = 0.0


## One more line of `s`, by the one at `who` in its people.
func _line(s: MissionTalk.Scene, words: String, who: int) -> void:
	if s.lines.is_empty():
		s.by = []
	s.lines.append(words)
	s.by.append(who)
	s.says.append(0)
	s.line = s.lines.size() - 1
	s.hold = TownTalk.seconds(words)


## A row of `table` that fits `facts`, one not yet said when there is one; {} for none.
func _row(table: Array, facts: Dictionary) -> Dictionary:
	var fit: Array = []
	var fresh: Array = []
	for row: Dictionary in table:
		var fits := true
		for need: String in GriefText.NEEDS:
			if row.has(need) and not (facts.has(need) and TalkText._met(row[need], facts[need])):
				fits = false
				break
		if fits:
			fit.append(row)
			if not _used.has(row):
				fresh.append(row)
	if not fresh.is_empty():
		fit = fresh
	if fit.is_empty():
		return {}
	var out: Dictionary = fit[_rng.randi_range(0, fit.size() - 1)]
	_used[out] = true
	return out


func _step(delta: float) -> void:
	if not is_instance_valid(_crowd):
		return
	_due = -1.0
	_fit.clear()
	_cover_asked = false
	_since_cry += delta
	_clock += delta
	for loss: Loss in losses:
		loss.age += delta
		if not loss.closed and loss.age > WEEP_WITHIN:
			loss.closed = true
			if loss.mourned and not loss.wept:
				unwept += 1
	_go_home(delta)
	if not Settings.live_talk:
		if _cry != null or not _down.is_empty() or not marks.is_empty() or not _pending.is_empty() or not _doomed.is_empty():
			clear()
		return
	var over := _quiet()
	if over:
		_stop()
		_pending.clear()
		_doomed.clear()
	else:
		for i in mini(SEARCH_SLICE, _doomed.size()):
			var loss: Loss = _doomed.pop_front()
			if _seen_death(loss.at):
				_known(loss)
		_due = -1.0
		for i in mini(SEARCH_SLICE, _pending.size()):
			_search(_pending.pop_front())
		_check_down(delta)
		_step_cry(delta)
		_step_waiting(delta)
		for m: Mourner in _down.duplicate():
			if not m.child:
				_step_words(m, delta)
	_mark(delta)


## Those drawn on a spot who can stay there no longer get up.
func _check_down(delta: float) -> void:
	for m: Mourner in _down.duplicate():
		m.time += delta
		if not _fit_now(m) or not _at_rest(m.person) \
				or (m.child and not _kin_weeps(m)) or (not m.child and m.time >= WEEP_SECONDS - _HAIR):
			_stand_up(m)


## Every frame: the ones drawn on a spot are drawn there again, and get up at once when they are no longer on it.
func _keep() -> void:
	if _cry != null and not is_instance_valid(_cry.person):
		_end_cry()
	for m: Mourner in _down.duplicate():
		if not is_instance_valid(m.person):
			_stand_up(m)
			continue
		var p: Person = m.person
		if p.state != DummyEnemy.State.WANDER or p.is_down() or p.is_frozen() or p.has_goal() or p.ground_pos.distance_to(m.stood) > DRIFT \
				or _town.lent_to(m.id) != &"grief":
			_stand_up(m)
		else:
			p.keep_at(m.spot, m.face)


## Ends the weeping (a child's standing) of `m`. A cry of theirs goes on.
func _stand_up(m: Mourner) -> void:
	m.down = false
	_down.erase(m)
	_drop_comforter(m)
	m.phase = DONE
	if m != _cry:
		if loud == m.scene:
			loud = null
		_wordless(m)
	if is_instance_valid(m.person):
		m.person.let_go()
		if not m.child:
			m.person.act_off()
		_send_home(m)
	elif m != _cry:
		_give_back(m.id)  # freed: no step home to wait for


## On the list of those on their way back, once only.
func _send_home(m: Mourner) -> void:
	for one: Array in _returning:
		if one[1] == m.id:
			return
	_returning.append([m.person, m.id, 0.0])


## Gives back those who have stepped home.
func _go_home(delta: float) -> void:
	for i in range(_returning.size() - 1, -1, -1):
		var one: Array = _returning[i]
		one[2] += delta
		var p: Variant = one[0]
		if _cry != null and _cry.id == one[1]:
			continue  # still crying: ours until it is over
		if not is_instance_valid(p) or not p.elbow_moving or one[2] >= HOME_AFTER:
			_give_back(one[1])
			_returning.remove_at(i)


func _give_back(id: int) -> void:
	if is_instance_valid(_town):
		_town.take_back(id, &"grief")


## Ours again before their step home was over.
func _not_returning(id: int) -> void:
	for i in range(_returning.size() - 1, -1, -1):
		if _returning[i][1] == id:
			_returning.remove_at(i)


## A mission's scene has taken one of ours: we let go at once, before it shows its own pose.
func _on_taken_over(id: int, from: StringName) -> void:
	if from != &"grief":
		return
	if _cry != null and _cry.id == id:
		_end_cry()
	for m: Mourner in _down.duplicate():
		if m.id == id:
			_stand_up(m)
		elif m.comforter_id == id:
			_say_no_more(m)
	marks = marks.filter(func(s: MissionTalk.Scene) -> bool: return not s.ids.has(id))


func _stop() -> void:
	_end_cry()
	for m: Mourner in _down.duplicate():
		_stand_up(m)
	for loss: Loss in losses:
		loss.cried = true
	loud = null


func _end_cry() -> void:
	if _cry == null:
		return
	var m := _cry
	_cry = null
	if loud == m.scene:
		loud = null
	_wordless(m)  # its line stays in nobody's mark
	if not m.down:
		_send_home(m)  # given back at once unless they are still on their way home


## One cry at a time, CRY_APART from the last: of those due, the one whose crier is on the screen and nearest its middle.
func _step_cry(delta: float) -> void:
	if _cry != null:
		_cry_time += delta
		if _cry_time >= _cry.scene.hold or not _fit_now(_cry):
			_end_cry()
	var best: Mourner = null
	var best_loss: Loss = null
	var best_d := INF
	for loss: Loss in losses:
		if loss.cried or loss.child or loss.named:
			continue
		if loss.age > CRY_LATE:
			loss.cried = true
			continue
		if loss.age < loss.due or _since_cry < CRY_APART or _pending.has(loss):
			continue
		var crier := _crier(loss)
		if crier == null:
			continue
		var at: Vector2 = crier.person.position
		var d := at.distance_squared_to(screen.get_center()) if screen.has_area() else 0.0
		if screen.has_area() and not screen.has_point(at):
			d += 1.0e12
		if d < best_d:
			best = crier
			best_loss = loss
			best_d = d
	if best != null:
		_cry_out(best, best_loss)


## The grown-up who mourns `loss`, is able, can be heard and is not on their knees already: the nearest of those in sight,
## else the nearest.
func _crier(loss: Loss) -> Mourner:
	var found: Array = []  # [distance, mourner]
	for m: Mourner in _mourners.values():
		if m.child or m.down or not m.all.has(loss) or not _fit_now(m) or _mute(m.person):
			continue
		found.append([m.person.ground_pos.distance_to(loss.at), m])
	if found.is_empty():
		return null
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if found.size() > 1:  # alone there is nothing to choose, and nothing to ask
		for one: Array in found:
			if _in_sight(one[1]):
				return one[1]
	return found[0][1]


func _cry_out(m: Mourner, loss: Loss) -> void:
	var row := _row(GriefText.CRY, {"state": _crowd.suspicion.state()})
	loss.cried = true
	if row.is_empty():
		return
	_end_cry()
	_not_returning(m.id)
	_town.lend(m.person, &"grief")  # their talk ends: nobody chats and cries at once
	_wordless(m)
	_line(m.scene, GriefText.named(row.line, loss.name), 0)
	_cry = m
	_cry_time = 0.0
	_since_cry = 0.0
	loud = m.scene
	cries += 1


## Those still to weep: who has been free long enough kneels, and a child stands by a grown-up of the family.
func _step_waiting(delta: float) -> void:
	var firsts := {}  # deaths somebody may still be first to weep for
	var ready: Array = []
	var children: Array = []
	for m: Mourner in _mourners.values():
		if m.done or m.down or m.loss.closed or not is_instance_valid(m.person):
			continue
		var p: Person = m.person
		if m.child:
			if _at_rest(p) and _fit_now(m):
				children.append(m)
			continue
		if p.is_alive() and not p.inside:  # a death nobody here can weep for holds no second mourner of another back
			for loss: Loss in m.all:
				if not loss.wept and not loss.closed:
					firsts[loss] = true
		# Cheap questions first: most who wait are walking or running.
		m.free_for = m.free_for + delta if p.stay_left >= STAY_LEFT and _at_rest(p) and _fit_now(m) else 0.0
		if m.free_for >= FREE_FOR - _HAIR and not m.all.any(_cry_due):
			ready.append(m)
	for m: Mourner in ready:
		if _down.size() >= WEEP_MAX:
			return
		# While several deaths wait for their first, a second mourner of one already wept for stands back.
		if firsts.size() > 1 and not m.all.any(func(loss: Loss) -> bool: return firsts.has(loss)):
			continue
		# Asked last, of one who could kneel now: a stop hidden by a building or by somebody is let go by while the death is young.
		if m.loss.age < WEEP_HIDDEN - _HAIR and (_hidden_now(m) or _covered_now(m)):
			continue
		for loss: Loss in m.all:
			firsts.erase(loss)
		_kneel(m)
	for m: Mourner in children:
		if _down.size() >= WEEP_MAX:
			return
		if _kin_weeps(m):
			_kneel(m)


## The cry comes first: nobody kneels while one of their dead is still to be cried out, CRY_LATE after the death at most.
static func _cry_due(loss: Loss) -> bool:
	return not loss.cried and not loss.child and not loss.named


func _kin_weeps(child: Mourner) -> bool:
	if not is_instance_valid(child.person):
		return false
	var family: int = child.person.profile.family
	return _down.any(func(m: Mourner) -> bool:
		return not m.child and is_instance_valid(m.person) and m.person.profile.family == family)


## `m` goes down where they are drawn -- elbow room may have drawn them clear of another -- turned to the place. A child only
## stands there.
func _kneel(m: Mourner) -> void:
	var p: Person = m.person
	m.knelt = m.loss
	m.done = true
	m.down = true
	m.time = 0.0
	m.wait = 0.0
	m.spot = p.seen_ground()
	m.stood = p.ground_pos
	m.face = _toward(m.spot, m.loss.at)
	_down.append(m)
	_not_returning(m.id)
	_town.lend(p, &"grief")
	if not m.child:
		p.act_on(PeopleArt.ANIMS.find(&"pray"))
		for loss: Loss in m.all:
			if not loss.wept and not loss.closed:
				loss.wept = true
				wept += 1
		m.words = PackedStringArray()
		if not _silent.has(m.id):  # whoever lost a child says nothing, whichever of their dead came last
			var facts := {"tie": m.tie, "state": _crowd.suspicion.state()}
			if m.loss.look != &"":
				facts["look"] = m.loss.look
			var row := _row(GriefText.WEEP, facts)
			for line: String in row.get("lines", []):
				m.words.append(GriefText.named(line, m.loss.name))
		m.phase = DONE if m.words.is_empty() else SAY
	p.keep_at(m.spot, m.face)


## Always from the front: from behind, kneeling can hardly be told from standing. SE when the death lies to the right on
## the screen or straight up or down, else SW.
static func _toward(from: Vector2, to: Vector2) -> int:
	return PeopleArt.Facing.SE if Iso.ground_to_screen(to).x >= Iso.ground_to_screen(from).x else PeopleArt.Facing.SW


## The words of one weeping: the first line out loud when nobody else speaks, then perhaps a comfort, then the second.
func _step_words(m: Mourner, delta: float) -> void:
	if m.comforter_id != 0 and not _still_comforts(m):
		_say_no_more(m)
	m.wait += delta
	var s := m.scene
	match m.phase:
		SAY:
			var silence := loud == null and not (is_instance_valid(_mission) and _mission.loud != null)
			if m != _cry and (silence or m.wait >= WAIT_TO_SPEAK):
				_wordless(m)
				_line(s, m.words[0], 0)
				if silence and not _mute(m.person):
					loud = s
				m.phase = FIRST
				m.wait = 0.0
		FIRST:
			if m.wait >= s.hold:
				if loud == s:
					loud = null
				if not _comfort(m):
					_second(m)
		COMFORT:
			if m.wait >= s.hold:
				_second(m)
		SECOND:
			if m.wait >= s.hold:
				_say_no_more(m)


func _second(m: Mourner) -> void:
	m.wait = 0.0
	if m.words.size() > 1:
		_line(m.scene, m.words[1], 0)
		m.phase = SECOND
	else:
		_say_no_more(m)


## Somebody grown, free and nobody's, close by, answers; false when nobody does.
func _comfort(m: Mourner) -> bool:
	if _rng.randf() >= comfort_chance:
		return false
	var best: Person = null
	var best_d := COMFORT_REACH
	var feet: Vector2 = m.person.foot_px()
	for one: Variant in _crowd.citizens:
		if not is_instance_valid(one):
			continue
		var p: Person = one
		var d := p.seen_ground().distance_to(m.spot)
		if d > best_d or p.is_child() or _mourners.has(p.get_instance_id()) or _town.lent_to(p.get_instance_id()) != &"" \
				or p.mind != Person.Mind.CALM or not _at_rest(p) or not _able(p) or covers(p, feet) or hidden(p.seen_ground(), _env):
			continue
		best = p
		best_d = d
	var row := {} if best == null else _row(GriefText.COMFORT, {})
	if row.is_empty():
		return false
	m.comforter = best
	m.comforter_id = best.get_instance_id()
	_town.lend(best, &"grief")
	var s := m.scene
	s.people.append(best)
	s.ids.append(m.comforter_id)
	s.roles.append(&"comforter")
	s.places.append(Vector2.INF)
	s.keys.append("comforter")
	_line(s, GriefText.named(row.line, m.knelt.name), 1)
	m.phase = COMFORT
	m.wait = 0.0
	return true


func _still_comforts(m: Mourner) -> bool:
	if not is_instance_valid(m.comforter):
		return false
	var p: Person = m.comforter
	return p.mind == Person.Mind.CALM and _at_rest(p) and _able(p)


## The comforter is nobody's again. The caller sees that they leave the scene (_wordless()).
func _drop_comforter(m: Mourner) -> void:
	if m.comforter_id == 0:
		return
	var other: Mourner = _mourners.get(m.comforter_id)
	if other == null or not other.down:  # one who has since lost somebody and knelt is ours still
		_give_back(m.comforter_id)
	m.comforter = null
	m.comforter_id = 0


## The marks: everybody on their knees (or standing by), and those still to weep, one for each death first.
func _mark(delta: float) -> void:
	var out: Array = []
	for m: Mourner in _down:
		if is_instance_valid(m.person):
			out.append(m.scene)
	var first: Array = []
	var more: Array = []
	var of := {}
	for m: Mourner in ([] if _quiet() else _mourners.values()):  # from the evacuation on nobody waits to weep
		if m.child or m.done or m.down or m.loss.closed or not _shows(m, delta):
			continue
		if of.has(m.loss):
			more.append(m.scene)
		else:
			of[m.loss] = true
			first.append(m.scene)
	first.append_array(more)
	out.append_array(first.slice(0, WAITING_MAX))
	out.erase(loud)
	marks = out


## Whether `m`, still to weep, can mourn, for the mark: asked in turns, the answer at most ASK_WITHIN old. Death and a
## mission's hand are seen at once.
func _shows(m: Mourner, delta: float) -> bool:
	if not is_instance_valid(m.person) or not m.person.is_alive() or _town.has_tag(m.person) or _town.lent_to(m.id) == &"mission":
		return false
	if _clock + delta - m.asked > ASK_WITHIN + _HAIR:
		var first := m.asked == -INF
		m.fit = _fit_now(m)
		m.asked = _clock
		if first:  # those one blow made mourners would else all be asked in the same steps
			m.asked -= (_turns % 4) * delta
			_turns += 1
	return m.fit
