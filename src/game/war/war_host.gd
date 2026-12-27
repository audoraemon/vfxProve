class_name WarHost
extends RefCounted
const BenchProf := preload("res://src/core/bench_prof.gd")
## The waking and the sleeping of the Great Host (Crusade War 4, spec 5.2): a rank becomes a Person when he steps up, when a power reaches for the ground he stands on, or when a foe is at his blade; once it is
## quiet round him he falls back into the ranks. The Persons come from a pool made at the start (Crowd.park), so a power that wakes a hundred men makes none. Each ranked squad is a Block, the host an
## EnemyField's queries ask (EnemyField.rank_hosts). Owned by the director; one a night.

const Prof := preload("res://src/core/bench_prof.gd")

## The Persons made ahead of need. A pool run dry makes a new one a wake, as a spawn does (`made_new` counts them).
const WAKE_POOL := 192
## A man out of the ranks falls back in after this many seconds of quiet without a break, with no foe near him by the front's rest rule (WarSquad.foe_keeps_awake; the host looks at least QUIET_FOE_R
## round a block for one); at most SLEEPS_PER_LOOK of the host at one look (no frame pays for a whole block).
const SLEEP_AFTER := 3.0
const QUIET_FOE_R := 3.0
## A man away from his place who has gone no further than this meanwhile is not on his way to it.
const STILL := 0.5
const SLEEPS_PER_LOOK := 16
## A foe's fighter within CONTACT_WAKE_R of a rank wakes him, at most CONTACT_WAKES_PER_LOOK of a squad at one look; the fighters' budget does not hold a contact back. A rank in a fighting row of a shield
## line (WarSquad.rank_fights) wakes already at WAKE_FIGHT_R: his leash and a spear's reach. The ranks at a blade wake first, whatever foe they are at; the fighting rows have what is left of the look's.
const CONTACT_WAKE_R := 1.5
const WAKE_FIGHT_R := 2.4
const CONTACT_WAKES_PER_LOOK := 6
## The most a squad's ranks move between two of their refreshes (one frame at a run, with room to spare): the box of their points as last drawn grows by it (foe_points).
const RANKS_STALE := 1.0
## Ruling (A6): a rank's straight walk home keeps this far beyond a burning patch's danger (GroundFire.THREAT_PAD past its radius): half a body's width more, so the row never brushes the flames it fled.
const OIL_BERTH := 0.5
## What a parked Person keeps when he is made blank again: his own dice, his looks of birth, his turn among the throttled, and the count of his jumps.
const KEEP := ["rng", "stagger", "ticked", "warps", "_skin", "_tunic", "_hair", "_light_in", "_think_due", "_draw_origin", "position"]

## Persons made because the pool was dry.
var made_new := 0
var blocks: Array[Block] = []
## Crusade War 4 (A6): the fronts at rest, one a squad that has rested, as the field's queries see them (WarSquad.rest).
var rest_blocks: Array[RestBlock] = []

var _d: MissionDirector
var _pool: Array[Person] = []
## Those who fell back in while a power ran, [{"p", "fx": the instance ids of the effects that ran then}], the longest there first. Many powers keep a book of whom they have touched, frozen or taken, by the
## man himself, for as long as they last, and would take the next man he is for the old one: he rests until the last of them has ended.
var _resting: Array[Dictionary] = []
## A blank Person's script variables (name -> value): what a sleeper is set back to, so the next man he is remembers nothing of the last.
var _blank := {}
var _look_in := WarSquad.LOOK
## The boxes powers reached into since the last look: whoever stands in one is not in quiet, though the power left him unhurt.
var _touched := {}


## The host of director `d`, with its pool. `seed_` feeds the pool's own dice (no figure of the battle moves for it).
func setup(d: MissionDirector, seed_ := 0) -> WarHost:
	_d = d
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_ ^ 0x4B414B
	for i in WAKE_POOL:
		_pool.append(d.crowd.add_parked(dice, i))
	if not _pool.is_empty():
		_learn(_pool[0])
	return self


## `sq` (which has its ranks) is one of the host's blocks from now on: the field's queries reach its ranks.
func add(sq: WarSquad) -> void:
	var b := Block.new()
	b.sq = sq
	b.host = self
	blocks.append(b)
	_d.crowd._field.rank_hosts.append(b)
	sq.host = self


## Crusade War 4 (A6): `sq`'s front has a rest store from now on: the field's queries reach the men at rest in it, and wake them as they wake the ranks.
func add_rest(sq: WarSquad) -> void:
	var b := RestBlock.new()
	b.sq = sq
	b.host = self
	rest_blocks.append(b)
	_d.crowd._field.rank_hosts.append(b)


## Crusade War 4 (A4): `sq` is the host's no more (a column of ranks that has fallen in behind a block, or gone home): the field's queries let go of it.
func remove(sq: WarSquad) -> void:
	for b in blocks.duplicate():
		if b.sq == sq:
			blocks.erase(b)
			if is_instance_valid(_d.crowd) and is_instance_valid(_d.crowd._field):
				_d.crowd._field.rank_hosts.erase(b)
			b.host = null
	for b in rest_blocks.duplicate():
		if b.sq == sq:
			sq.wake_all_rest()
			rest_blocks.erase(b)
			if is_instance_valid(_d.crowd) and is_instance_valid(_d.crowd._field):
				_d.crowd._field.rank_hosts.erase(b)
			b.host = null
	sq.host = null


## The night is over: the queries let go of the ranks and the parked are freed (they are in no list that would).
func teardown() -> void:
	if _d != null and is_instance_valid(_d.crowd) and is_instance_valid(_d.crowd._field):
		for b in blocks:
			_d.crowd._field.rank_hosts.erase(b)
		for b in rest_blocks:
			_d.crowd._field.rank_hosts.erase(b)
	for b in rest_blocks:
		b.sq.free_rest()  # (the men at rest are parked: in no list that would free them)
		b.host = null
	rest_blocks.clear()
	for b in blocks:
		b.host = null
		b.sq.host = null
	blocks.clear()
	for row in _resting:
		if is_instance_valid(row.p):
			_pool.append(row.p)
	for p: Variant in _pool:
		if is_instance_valid(p):
			if (p as Person).is_inside_tree():
				(p as Person).queue_free()
			else:
				(p as Person).free()
	_pool.clear()
	_resting.clear()


## How many Persons are in the pool, the resting among them.
func pooled() -> int:
	return _pool.size() + _resting.size()


## Each battle step: the god's words on their way to a block arrive, and every LOOK the host looks.
func step(delta: float) -> void:
	for b in blocks:
		b.step(delta)
	for b in rest_blocks:
		b.step(delta)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = WarSquad.LOOK
		look()


## Rank `i` of `sq` wakes into a fighter (`why` is a WarSquad.Wake): a Person at the rank's own place, facing the way it stood, on the same clip cell and walk phase, with its health, dressed as a spawned figure of the
## unit. Stepping up he takes a place of the front; woken by a power or a foe he keeps his own (WarSquad.adopt_out). Null when there is no such living rank.
func wake(sq: WarSquad, i: int, why: int) -> Person:
	if sq == null or sq.ranks == null or i < 0 or i >= sq.ranks.size() or not sq.ranks.is_living(i):
		return null
	var t := Prof.begin()
	var ranks := sq.ranks
	var layer := sq.rank_layer
	var at := sq.rank_world(i)
	var phase := layer.clock_of(i) if layer != null else float(ranks.phase[i])
	var walking := layer != null and layer.anim_of(i) != WarRankLayer.ANIM_IDLE
	var word := ranks.free_state() if ranks.held_left() > 0.0 else -1
	var face := layer.face_way(i) if layer != null and not ranks.detached() else Vector2.ZERO  # (the way he is drawn: a column's row has its own)
	var r := ranks.take(i) if why == WarSquad.Wake.STEP_UP else ranks.send_out(i)
	var p := _figure(sq, at)
	if p.ground_pos != at:  # (a figure is made on open ground; the men of a block stand where their slots are, a tree's edge or not, and he takes the rank's own place)
		p.ground_pos = at
		p.post = at
		p.anchor = at
		p._target = at
		p._sync_position()
	p.bounds = p.bounds.expand(at)  # (his place may be off the map's edge: the first step he takes there must not pull him onto it)
	p.face_toward(face if face != Vector2.ZERO else r.facing)
	_d.dress_woken(sq, p)
	p.health = float(r.hp)
	if p.lights != null:
		p.take_light()  # (as the rank was lit: his own next reading is up to a twentieth of a second away)
	if walking:
		p.show_walk(WarSquad.LOOK)  # (the rank was walking: so is he, on the same cell)
	if why == WarSquad.Wake.STEP_UP:
		sq.adopt(p, -1, phase, float(r.turns))
	else:
		sq.adopt_out(p, i, phase, why, float(r.turns))
	if word >= 0:
		_obey(p, ranks, word)
	if layer != null:
		layer.mark_dirty()
	Prof.add(&"wake", t)
	return p


## A Person for `sq` at `at`, from the pool when it has one (the wall's reserve sends its archers up this way: CrusadeDirector._wall_refill).
func figure_for(sq: WarSquad, at: Vector2) -> Person:
	return _figure(sq, at)


func _figure(sq: WarSquad, at: Vector2) -> Person:
	if _pool.is_empty():
		made_new += 1
		Prof.count(&"wake_new")
		return sq.make_figure(at)
	var p: Person = _pool.pop_front()
	sq.take_figure(p, at)
	return p


## A rank woken while the god's word holds his block is under it himself, for what is left of it.
func _obey(p: Person, ranks: WarRanks, word: int) -> void:
	var cmd := "halt"
	match word:
		WarRanks.State.KNEEL:
			cmd = "kneel"
		WarRanks.State.FLEEING:
			cmd = "flee"
		WarRanks.State.GATHER:
			cmd = "gather"
	var glyph: Array[int] = []
	glyph.assign(VoiceOfGodFx.GLYPHS[cmd])
	var to := p.ground_pos
	if word == WarRanks.State.FLEEING or word == WarRanks.State.GATHER:
		to += ranks.free_goal() - ranks.frame_lead()
		if p.grid != null:
			var w := p.grid.nearest_walkable(to, 8)
			to = w if w != Vector2.INF else p.ground_pos
	p.compel(to, ranks.held_left(), Person.WILL_ABSOLUTE, VoiceOfGodFx.GOLD, cmd == "flee", &"kneel" if cmd == "kneel" else &"", glyph)


## Crusade War 4 (A6): a word of the god's reaches `p`, a man of the front who was at rest when it was spoken, as it reaches a fighter (VoiceOfGodFx._command): he kneels or halts where he stands, flees
## from where it was spoken, gathers toward it, or goes back to his post, for `seconds`.
func _hear(p: Person, cmd: StringName, seconds: float, origin: Vector2) -> void:
	var glyph: Array[int] = []
	glyph.assign(VoiceOfGodFx.GLYPHS[String(cmd)])
	var to := p.ground_pos
	match cmd:
		&"flee":
			var away := p.ground_pos - origin
			to = (p.ground_pos + (away.normalized() if away.length() > 0.05 else Vector2.RIGHT) * VoiceOfGodFx.FLEE_RUN).clamp(p.bounds.position, p.bounds.end)
			if p.crowd != null:
				to = p.crowd.flee_point(p, to)
		&"gather":
			to = origin
		&"return":
			to = p.post if p.soldier and p.post != Vector2.INF else p.anchor
	if cmd != &"kneel" and cmd != &"halt" and p.grid != null:
		var w := p.grid.nearest_walkable(to, 8)
		to = w if w != Vector2.INF else p.ground_pos
	p.compel(to, seconds, Person.WILL_ABSOLUTE, VoiceOfGodFx.GOLD, cmd == &"flee", &"kneel" if cmd == &"kneel" else &"", glyph)


## `p`, a quiet man out of `sq`'s ranks, falls back in; his Person is parked for the next. False when he holds no place there.
func sleep(sq: WarSquad, p: Person) -> bool:
	if not sq.release_to_rank(p):
		return false
	_d.forget_woken(sq, p)
	_d.crowd.park(p)
	var fx := _running()
	if fx.is_empty():
		_wipe(p)
		_pool.append(p)
	else:
		_resting.append({"p": p, "fx": fx})
	return true


## The powers that run now, by their effects' instance ids.
func _running() -> PackedInt64Array:
	return _d.rules.running_fx() if _d.rules != null else PackedInt64Array()


## Whoever no running power can remember any more is made blank and waits for his next waking, as many at one look as fall in at one.
func _end_rests() -> void:
	var t__ := BenchProf.begin()
	_end_rests__raw()
	BenchProf.add(&"host:_end_rests", t__)


func _end_rests__raw() -> void:
	if _resting.is_empty():
		return
	var running := _running()
	var still: Array[Dictionary] = []
	var left := SLEEPS_PER_LOOK
	for row in _resting:
		var known := left <= 0
		for id: int in row.fx:
			known = known or running.has(id)
		if known:
			still.append(row)
		elif is_instance_valid(row.p):
			_wipe(row.p)
			_pool.append(row.p)
			left -= 1
	_resting = still


## One look at the whole host: the quiet fall back in, then the foes at a blade wake ranks.
func look() -> void:
	var t__ := BenchProf.begin()
	BenchProf.tally(&"n:host:look", 1)
	look__raw()
	BenchProf.add(&"host:look", t__)


func look__raw() -> void:
	if blocks.is_empty():
		return
	_end_rests()
	var t := Prof.begin()
	var foes := _standing()
	var foes_at := [_points(foes[0]), _points(foes[1])]
	var foes_box := [_box_of(foes_at[0]), _box_of(foes_at[1])]
	var slept := 0
	for b in blocks:
		var sq := b.sq
		var k := 1 if sq.side == WarSquad.SIDE_OURS else 0
		var theirs: Array[Person] = foes[k]
		var near: Array[Person] = []
		var box := b.bounds()
		if sq.out_rows().is_empty():
			box = box.grow(QUIET_FOE_R)
		else:
			box = _with_out(sq, box).grow(maxf(QUIET_FOE_R, WarSquad.REST_SCAN))  # (A6: a man out of the ranks falls back in by the front's rest rule, wherever he has gone)
		if slept > 0:  # (whoever has fallen in at this look may be anywhere, or somebody else by now)
			for q in theirs:
				if box.has_point(q.ground_pos):
					near.append(q)
		elif EnemyField._reaches(foes_box[k], box):  # (most blocks have no foe near: those behind, and those on the road)
			var at: PackedVector2Array = foes_at[k]
			for j in at.size():
				if box.has_point(at[j]):
					near.append(theirs[j])
		if not sq.out_rows().is_empty():
			slept += _sleep_quiet(sq, near, SLEEPS_PER_LOOK - slept)
		if not near.is_empty() and sq.ranks.count_alive() > 0:
			_wake_at_blades(sq, near)
		_wake_walkers(sq)
	_touched.clear()
	Prof.add(&"war_host", t)


## `box` (the ranks' bounds) with every living man of `sq` out of the ranks in it.
func _with_out(sq: WarSquad, box: Rect2) -> Rect2:
	var t__ := BenchProf.begin()
	var r__: Rect2 = _with_out__raw(sq, box)
	BenchProf.add(&"host:_with_out", t__)
	return r__


func _with_out__raw(sq: WarSquad, box: Rect2) -> Rect2:
	var rows := sq.out_rows()
	for id: int in rows:
		var v: Variant = rows[id].p
		if is_instance_valid(v):
			var at := (v as Person).ground_pos
			box = Rect2(at, Vector2.ZERO) if box == Block.NOWHERE else box.expand(at)
	return box


## A rank steps to its new place in a straight line; one with more than a row to go (a whole file has fallen, and the rear closes the line) wakes and walks there as a fighter does, round a fire or
## through it, and falls back in when he is there. With the pool dry he steps.
func _wake_walkers(sq: WarSquad) -> void:
	var t__ := BenchProf.begin()
	_wake_walkers__raw(sq)
	BenchProf.add(&"host:_wake_walkers", t__)


func _wake_walkers__raw(sq: WarSquad) -> void:
	for i in sq.ranks.take_far():
		if _pool.is_empty():
			return
		wake(sq, i, WarSquad.Wake.POWER)


## The living figures of either side on their feet on the ground (the men on the wall's deck strike nobody below it): [ours, Halcyon's].
func _standing() -> Array[Array]:
	var t__ := BenchProf.begin()
	var r__: Array[Array] = _standing__raw()
	BenchProf.add(&"host:_standing", t__)
	return r__


func _standing__raw() -> Array[Array]:
	var ours: Array[Person] = []
	var theirs: Array[Person] = []
	var all: Array[DummyEnemy] = _d.crowd._field._enemies
	for e in all:
		if not is_instance_valid(e):
			continue
		var p := e as Person
		if p == null or (p.side != WarSquad.SIDE_OURS and p.side != WarSquad.SIDE_HALCYON) or not p.is_alive() or p.inside or p.deck_h > 0.0 or p.is_down():
			continue
		if p.side == WarSquad.SIDE_OURS:
			ours.append(p)
		else:
			theirs.append(p)
	return [ours, theirs]


static func _points(men: Array[Person]) -> PackedVector2Array:
	var t__ := BenchProf.begin()
	var r__: PackedVector2Array = _points__raw(men)
	BenchProf.add(&"host:_points", t__)
	return r__


static func _points__raw(men: Array[Person]) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in men:
		out.append(p.ground_pos)
	return out


## The box round `at`, a hair wider (Block.NOWHERE for none).
static func _box_of(at: PackedVector2Array) -> Rect2:
	var t__ := BenchProf.begin()
	var r__: Rect2 = _box_of__raw(at)
	BenchProf.add(&"host:_box_of", t__)
	return r__


static func _box_of__raw(at: PackedVector2Array) -> Rect2:
	if at.is_empty():
		return Block.NOWHERE
	var lo := at[0]
	var hi := at[0]
	for g in at:
		lo = lo.min(g)
		hi = hi.max(g)
	return Rect2(lo, hi - lo).grow(0.01)


## The squad which has been asked for a place since its ranks last changed (_quiet: the first answer has the ranks' points made, at the same moment whoever is asked about).
var _asked: WarSquad


func _sleep_quiet(sq: WarSquad, near: Array[Person], most: int) -> int:
	var t__ := BenchProf.begin()
	BenchProf.tally(&"n:host:_sleep_quiet", 1)
	var r__: int = _sleep_quiet__raw(sq, near, most)
	BenchProf.add(&"host:_sleep_quiet", t__)
	return r__


func _sleep_quiet__raw(sq: WarSquad, near: Array[Person], most: int) -> int:
	var n := 0
	var rows := sq.out_rows()
	sq.note_foes(near)
	_asked = null
	for id: int in rows.keys():
		var row: Dictionary = rows[id]
		var v: Variant = row.p
		if not is_instance_valid(v) or not (v as Person).is_alive():
			continue  # (the squad's own look reaps him)
		var p := v as Person
		if not _quiet(sq, p, near, row, true):
			row.quiet = 0.0
			continue
		row.quiet = float(row.quiet) + WarSquad.LOOK
		if float(row.quiet) >= SLEEP_AFTER - 0.001 and n < most and sleep(sq, p):
			n += 1
			_asked = null
	_asked = null
	return n


## Whether nothing is happening to `p`: at his post by his own place, on his feet, in nobody's hand, nothing on him, no foe near, no power reaching into the ground he stands on. Away from his place he is
## quiet while his way back is a straight walk (A6: the rank he becomes walks it), or while he stands still: one who has no way back goes the rest as a rank.
## `noted`: `sq` has the foes of `near` noted (WarSquad.note_foes).
func _quiet(sq: WarSquad, p: Person, near: Array[Person], row: Dictionary, noted := false) -> bool:
	var t__ := BenchProf.begin()
	BenchProf.tally(&"n:host:_quiet", 1)
	var r__: bool = _quiet__raw(sq, p, near, row, noted)
	BenchProf.add(&"host:_quiet", t__)
	return r__


func _quiet__raw(sq: WarSquad, p: Person, near: Array[Person], row: Dictionary, noted := false) -> bool:
	if p.mind != Person.Mind.POST or p.state != DummyEnemy.State.WANDER or p.fight_target != null:
		return false
	if p.wait > 0.0 or p.is_down() or p.is_frozen() or p.held_by_god() or p.whisper_held() or p.burning() or p.sick_left > 0.0 or p.badge_left > 0.0 or p.scorched_left > 0.0:
		return false
	if not p.statuses.is_empty() or not p.carried_laws.is_empty() or p.law != null:
		return false
	for held: Variant in p.pace_holds:
		if int(held) != sq.get_instance_id() and float(p.pace_holds[held]) < 0.999 and int(held) != _d.get_instance_id():
			return false  # (something has him by the legs)
	var foe := sq.foe_keeps_awake(p, near, noted)  # (A6: the front's rest rule: one of a shield line's ranks behind its fighting rank by his blade, any other by what he sees)
	if foe and not row.has("from") and _asked == sq:
		return false  # (most of those at the front: where his place is matters to no one)
	_asked = sq
	var place := sq.slot_of(p)
	var far := p.ground_pos.distance_to(place) > WarSquad.LOCK_REACH
	if not far:
		row.erase("from")
	for box: Rect2 in _touched:
		if box.has_point(p.ground_pos):
			return false
	if foe:
		return false
	if far and p.ground_pos.distance_to(row.get("from", Vector2.INF)) > STILL and not _straight_home(p, place):
		row["from"] = p.ground_pos
		return false
	return true


## Crusade War 4 (A6): whether `p`, a man out of the ranks on his way back to his place `to`, may go the rest of it as a rank (they walk straight): the walk there touches no closed ground
## (Person.straight_clear) and passes by no burning oil. One whose way is not straight goes it on his own feet, quiet only while he stands still.
func _straight_home(p: Person, to: Vector2) -> bool:
	if not p.straight_clear(to):
		return false
	var works: Variant = _d.get("works")
	if works is WarWorks:
		for patch: Dictionary in (works as WarWorks).lit():
			var at: Vector2 = patch.at
			if Geometry2D.get_closest_point_to_segment(at, p.ground_pos, to).distance_to(at) <= float(patch.r) + GroundFire.THREAT_PAD + OIL_BERTH:
				return false
	return true


func _wake_at_blades(sq: WarSquad, near: Array[Person]) -> void:
	var t__ := BenchProf.begin()
	BenchProf.tally(&"n:host:_wake_at_blades", 1)
	_wake_at_blades__raw(sq, near)
	BenchProf.add(&"host:_wake_at_blades", t__)


func _wake_at_blades__raw(sq: WarSquad, near: Array[Person]) -> void:
	var left := CONTACT_WAKES_PER_LOOK
	var front := sq.fighting_front()
	var reach := WAKE_FIGHT_R if front >= 0 else CONTACT_WAKE_R
	var close := CONTACT_WAKE_R * CONTACT_WAKE_R
	var farther := PackedInt32Array()  # ranks of the fighting rows past a blade's reach, in the order found
	# (Sixty foes along a front of a hundred ranks: the few ranks any of them can reach are found once, and again after each who wakes; then each foe is held against those.)
	var foes := _box_of(_points(near)).grow(reach)
	var some := PackedInt32Array()
	var some_at := PackedVector2Array()
	var reached := Rect2()  # (the box a foe has to stand in to reach any of them)
	var found := false
	for q in near:
		var at := q.ground_pos
		if not found:
			found = true
			some = sq.ranks_in_box(foes)
			some_at.resize(some.size())
			for k in some.size():
				some_at[k] = sq.ranks.pos[some[k]]
			reached = _box_of(some_at).grow(reach)
		if not reached.has_point(at):
			continue
		var hit := PackedInt32Array()
		for k in some_at.size():
			if some_at[k].distance_squared_to(at) <= reach * reach:
				hit.append(some[k])
		for i in hit:
			if sq.ranks.pos[i].distance_squared_to(at) <= close:
				found = false
				if wake(sq, i, WarSquad.Wake.CONTACT) != null:
					left -= 1
					if left <= 0:
						return
			elif sq.rank_fights(i, front):
				farther.append(i)
	for i in farther:
		if wake(sq, i, WarSquad.Wake.CONTACT) != null:  # (null for one woken already)
			left -= 1
			if left <= 0:
				return


func touch(box: Rect2) -> void:
	_touched[box] = true


## Whether a power has reached into ground at `at` since the host's last look.
func touched(at: Vector2) -> bool:
	for box: Rect2 in _touched:
		if box.has_point(at):
			return true
	return false


## Crusade War 4 (A6): the foe's front at rest within `box` and his ranks within `rank_box` (an empty one: none), for `sq`'s look at its own rest: each man of his front at rest goes into `body_at` (his
## kind into `body_kind`: 0, a fighter on the ground at rest), each rank's point into `ranks_out`. Every point is read as last drawn (A6 fix 1: a squad's box first, as last drawn and grown by RANKS_STALE;
## only a squad whose box meets the question's has its rows walked, and nothing of another squad is refreshed or settled).
func foe_points(sq: WarSquad, box: Rect2, body_at: PackedVector2Array, body_kind: PackedByteArray, rank_box: Rect2, ranks_out: PackedVector2Array) -> void:
	for b in rest_blocks:
		var o := b.sq
		if o.side == sq.side or o.side == 0 or o.resting_count() == 0 or o.rest == null:
			continue
		var rs := o.rest
		if not EnemyField._reaches(rs.bounds_as_drawn().grow(RANKS_STALE), box):
			continue
		for i in rs.size():
			if rs.is_living(i) and box.has_point(rs.pos[i]):
				body_at.append(rs.pos[i])
				body_kind.append(0)
	if not rank_box.has_area():
		return
	for b in blocks:
		var o := b.sq
		if o.side == sq.side or o.side == 0 or o.ranks == null or o.ranks.count_alive() == 0:
			continue
		var r := o.ranks  # (their points as they stood at their last refresh: another squad's look syncs, refreshes and settles nothing of theirs, which is their own look's and layer's to do)
		if not EnemyField._reaches(r.bounds_as_drawn().grow(RANKS_STALE), rank_box):
			continue
		for i in r.size():
			if r.shown(i) and rank_box.has_point(r.pos[i]):
				ranks_out.append(r.pos[i])


## Every living figure of the war on the field.
func fighters_now() -> int:
	var n := 0
	for e in _d.crowd._field.alive():
		if e is Person and (e as Person).side != 0:
			n += 1
	return n


## The same without the men a power has out of the ranks (they are back in a few seconds): what the budget speaks of.
func fighters_steady() -> int:
	var n := fighters_now()
	for b in blocks:
		var rows := b.sq.out_rows()
		for id: int in rows:
			var p: Variant = rows[id].p
			if int(rows[id].why) == WarSquad.Wake.POWER and is_instance_valid(p) and (p as Person).is_alive():
				n -= 1
	return n


# --- The blank Person --------------------------------------------------------

func _learn(p: Person) -> void:
	for prop in p.get_property_list():
		if int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and not KEEP.has(String(prop.name)):
			_blank[StringName(prop.name)] = _copy(p.get(prop.name))


static func _copy(v: Variant) -> Variant:
	return v.duplicate() if v is Array or v is Dictionary else v


func _wipe(p: Person) -> void:
	for key: StringName in _blank:
		p.set(key, _copy(_blank[key]))
	for m in p.get_meta_list():
		p.remove_meta(m)
	for c in p.get_children():
		p.remove_child(c)
		c.queue_free()
	p.modulate = Color.WHITE
	p.self_modulate = Color.WHITE
	p.rotation = 0.0
	p.scale = Vector2.ONE
	p.z_index = 0


# --- A squad's ranks as the field's queries see them -------------------------

## One ranked squad as EnemyField.rank_hosts asks for it.
class Block extends RefCounted:
	const NOWHERE := Rect2(1.0e9, 1.0e9, 0.0, 0.0)

	var sq: WarSquad
	var host: WarHost
	## The god's words still on their way here: {"cmd", "seconds", "origin", "in"}.
	var _words: Array[Dictionary] = []

	func bounds() -> Rect2:
		if sq.ranks.count_alive() + sq.ranks.count_out() == 0:
			return NOWHERE
		var b := sq.ranks_bounds()
		return b if sq.ranks.any_shown() else NOWHERE  # (Crusade War 4: a column still beyond the map's edge is nowhere)

	func wake_in_rect(r: Rect2) -> int:
		return _wake_all(r, func(g: Vector2) -> bool: return g.x >= r.position.x and g.x <= r.end.x and g.y >= r.position.y and g.y <= r.end.y)

	func wake_in_radius(at: Vector2, r: float) -> int:
		var r2 := r * r
		return _wake_all(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), func(g: Vector2) -> bool: return g.distance_squared_to(at) <= r2)

	func wake_where(box: Rect2, hit: Callable) -> int:
		return _wake_all(box, hit)

	func _wake_all(box: Rect2, hit: Callable) -> int:
		host.touch(box)
		var ranks := sq.ranks
		if ranks.count_alive() == 0:
			return 0
		sq.ranks_bounds()  # (the points are exact)
		var list := PackedInt32Array()
		for i in ranks.size():
			if ranks.shown(i) and hit.call(ranks.pos[i]):
				list.append(i)
		var n := 0
		for i in list:
			if wake_one(i) != null:
				n += 1
		return n

	func wake_one(i: int) -> Person:
		return host.wake(sq, i, WarSquad.Wake.POWER)

	## The ranks standing within `r` of `at`.
	func near(at: Vector2, r: float) -> PackedInt32Array:
		if sq.ranks.count_alive() == 0:
			return PackedInt32Array()
		sq.ranks_bounds()
		return sq.ranks.in_radius(at, r)

	func point(i: int) -> Vector2:
		return sq.ranks.pos[i]

	func points() -> Array:
		var out: Array = []
		if sq.ranks.count_alive() == 0:
			return out
		sq.ranks_bounds()
		for i in sq.ranks.size():
			if sq.ranks.shown(i):
				out.append([i, sq.ranks.pos[i]])
		return out

	func nearest(at: Vector2, within: float) -> int:
		if sq.ranks.count_alive() == 0:
			return -1
		sq.ranks_bounds()
		return sq.ranks.nearest(at, within)

	func count_in_radius(at: Vector2, r: float, side: int) -> int:
		if (side != 0 and side != sq.side) or sq.ranks.count_alive() == 0:
			return 0
		sq.ranks_bounds()
		return sq.ranks.in_radius(at, r).size()

	## A word of the god's sets out from `origin`: it is here when its wave has come `wave_speed` a second to the ranks' middle.
	func compel(cmd: StringName, seconds: float, origin: Vector2, wave_speed: float) -> void:
		if sq.ranks.count_alive() == 0 or not [&"kneel", &"halt", &"flee", &"gather", &"return"].has(cmd):
			return
		sq.ranks_bounds()
		if not sq.ranks.any_shown():
			return  # (a column still beyond the map's edge hears nothing)
		var way := sq.ranks.centroid().distance_to(origin) / wave_speed if wave_speed > 0.0 else 0.0
		if way <= 0.0:
			_take(cmd, seconds, origin)
		else:
			_words.append({"cmd": cmd, "seconds": maxf(seconds - way, 0.5), "origin": origin, "in": way})

	func step(delta: float) -> void:
		if sq.ranks.detached():
			sq.ranks.back_pace = maxf(DummyEnemy.WALK_SPEED * 1.5, sq.lead_speed_now() * 1.5 + 0.2)
		if _words.is_empty():
			return
		for w in _words.duplicate():
			w["in"] = float(w["in"]) - delta
			if float(w["in"]) <= 0.0:
				_words.erase(w)
				_take(w.cmd, w.seconds, w.origin)

	## The word takes the ranks as one body: they kneel or stand where they are, or go together, as far as a fighter so commanded goes.
	func _take(cmd: StringName, seconds: float, origin: Vector2) -> void:
		var ranks := sq.ranks
		if ranks.count_alive() == 0:
			return
		sq.ranks_bounds()
		var mid := ranks.centroid()
		var off := mid - origin
		var pace := float((sq._fig_spec.get("stats", {}) as Dictionary).get("pace", 1.0))
		var facing := ranks.free_way() if ranks.detached() else sq.facing
		match cmd:
			&"kneel":
				ranks.detach(WarRanks.State.KNEEL, seconds, mid, 0.0, facing)
			&"halt", &"return":  # (a man of the ranks is at his post already: sent back to it, he stands there)
				ranks.detach(WarRanks.State.HOLD, seconds, mid, 0.0, facing)
			&"flee":
				var dir := off.normalized() if off.length() > 0.05 else -sq.facing
				ranks.detach(WarRanks.State.FLEEING, seconds, _open(mid + dir * VoiceOfGodFx.FLEE_RUN, mid), Person.FLEE_SPEED * pace, dir)
			&"gather":
				var way := maxf(off.length() - WarRanks.GATHER_STOP, 0.0)
				var dir := -off.normalized() if off.length() > 0.05 else facing
				ranks.detach(WarRanks.State.GATHER, seconds, _open(mid + dir * way, mid), DummyEnemy.WALK_SPEED * pace, dir)
		if sq.rank_layer != null:
			sq.rank_layer.mark_dirty()

	## The nearest open ground to `to` inside the field, or `from` when there is none.
	func _open(to: Vector2, from: Vector2) -> Vector2:
		var crowd := host._d.crowd
		if crowd._field.bounds.size != Vector2.ZERO:
			to = to.clamp(crowd._field.bounds.position, crowd._field.bounds.end)
		if crowd._grid == null:
			return to
		var w := crowd._grid.nearest_walkable(to, 8)
		return w if w != Vector2.INF else from


# --- Crusade War 4 (A6): a squad's front at rest as the field's queries see it ------------------------------------------------------

## One squad's front at rest (WarSquad.rest) as EnemyField.rank_hosts asks for it: a power that reaches for the ground a man at rest stands on wakes him there, as it wakes a rank (A3), before it
## takes the fighters it finds; a word of the god's wakes every man at rest of the squad when its wave comes, and he takes it as one who heard it.
class RestBlock extends RefCounted:
	const NOWHERE := Rect2(1.0e9, 1.0e9, 0.0, 0.0)

	var sq: WarSquad
	var host: WarHost
	## The god's words still on their way: {"cmd", "seconds", "origin", "in", "ids": the men at rest when it was spoken}.
	var _words: Array[Dictionary] = []

	func _frame() -> void:
		sq.rest.set_frame(sq.lead(), sq.facing)
		sq.rest.refresh()

	func bounds() -> Rect2:
		if sq.resting_count() == 0:
			return NOWHERE
		_frame()
		return sq.rest.bounds()

	func wake_in_rect(r: Rect2) -> int:
		return _wake_all(r, func(g: Vector2) -> bool: return g.x >= r.position.x and g.x <= r.end.x and g.y >= r.position.y and g.y <= r.end.y)

	func wake_in_radius(at: Vector2, r: float) -> int:
		var r2 := r * r
		return _wake_all(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), func(g: Vector2) -> bool: return g.distance_squared_to(at) <= r2)

	func wake_where(box: Rect2, hit: Callable) -> int:
		return _wake_all(box, hit)

	func _wake_all(box: Rect2, hit: Callable) -> int:
		host.touch(box)
		if sq.resting_count() == 0:
			return 0
		_frame()
		var list := PackedInt32Array()
		for i in sq.rest.size():
			if sq.rest.is_living(i) and hit.call(sq.rest.pos[i]):
				list.append(i)
		var n := 0
		for i in list:
			if sq.wake_row(i, false) != null:
				n += 1
		if not list.is_empty():
			sq.rest_layer.record_now()
		return n

	func wake_one(i: int) -> Person:
		return sq.wake_row(i, false)  # (A6 fix 1: recorded once before the frame is drawn, however many a query wakes one by one)

	func near(at: Vector2, r: float) -> PackedInt32Array:
		if sq.resting_count() == 0:
			return PackedInt32Array()
		_frame()
		return sq.rest.in_radius(at, r)

	func point(i: int) -> Vector2:
		return sq.rest.pos[i]

	func points() -> Array:
		var out: Array = []
		if sq.resting_count() == 0:
			return out
		_frame()
		for i in sq.rest.size():
			if sq.rest.is_living(i):
				out.append([i, sq.rest.pos[i]])
		return out

	func nearest(at: Vector2, within: float) -> int:
		if sq.resting_count() == 0:
			return -1
		_frame()
		return sq.rest.nearest(at, within)

	func count_in_radius(at: Vector2, r: float, side: int) -> int:
		if (side != 0 and side != sq.side) or sq.resting_count() == 0:
			return 0
		_frame()
		return sq.rest.in_radius(at, r).size()

	## A word of the god's sets out from `origin` (Voice of God): the men at rest now hear it when its wave has come `wave_speed` a second to the front's middle (the ranks' Block does the same).
	func compel(cmd: StringName, seconds: float, origin: Vector2, wave_speed: float) -> void:
		if sq.resting_count() == 0 or not [&"kneel", &"halt", &"flee", &"gather", &"return"].has(cmd):
			return
		_frame()
		var ids := PackedInt64Array()
		var mid := Vector2.ZERO
		for i in sq.rest.size():
			if sq.rest.is_living(i):
				mid += sq.rest.pos[i]
		mid /= float(sq.resting_count())
		for id: int in sq._rest_at:
			ids.append(id)
		ids.sort()
		var way := mid.distance_to(origin) / wave_speed if wave_speed > 0.0 else 0.0
		_words.append({"cmd": cmd, "seconds": maxf(seconds - way, 0.5), "origin": origin, "in": way, "ids": ids})
		if way <= 0.0:
			step(0.0)

	func step(delta: float) -> void:
		if _words.is_empty():
			return
		for w in _words.duplicate():
			w["in"] = float(w["in"]) - delta
			if float(w["in"]) <= 0.0:
				_words.erase(w)
				_take(w)

	## The word reaches the men who were at rest when it was spoken: each stands up (if he still rests) and does as he is told, as a fighter it reached does (VoiceOfGodFx._command).
	func _take(w: Dictionary) -> void:
		var cmd: StringName = w.cmd
		var origin: Vector2 = w.origin
		for id: int in (w.ids as PackedInt64Array):
			var v: Variant = instance_from_id(id)
			if v == null or not is_instance_valid(v) or not (v is Person):
				continue
			var p := v as Person
			if not p.is_alive() or not sq.roster().has(p):
				continue
			if sq.resting(p):
				sq.wake_man(p, false)  # (recorded once for all of them before the frame is drawn: WarRankLayer.record_soon)
			host._hear(p, cmd, float(w.seconds), origin)
