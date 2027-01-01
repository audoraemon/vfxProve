class_name WarRanks
extends RefCounted
## The rank store of the Great Host (Crusade War 4, spec 5.2): the figures of a squad that are not fighters yet. A rank is a row in packed arrays, not a node: where it stands (its slot, its
## offset in the squad's frame, its world point), its health, its walk phase, its state. The squad owns one store; a WarRankLayer draws it in one batch. Pure: no node, no RNG, nothing is
## allocated per frame. Positions are the squad's lead plus the offset rotated to its facing, made when asked for (a rigid march moves every rank by one lead and costs nothing).

## OUT: its man is a Person for a while (a power reached him, a foe came to his blade): the place is kept for him. BACK: a word of the god's is over and the ranks walk back to their squad.
enum State { IN_RANK, STEPPING, DEAD, FLEEING, KNEEL, HOLD, GATHER, GONE, OUT, BACK }

## How long a rank takes to step into the slot of a man who fell (spec 5.2); a longer way than a man covers in that takes its time at STEP_PACE.
const STEP_TIME := 0.7
const STEP_PACE := 1.2
## A place further off than this many rows is too long a way for a straight step (take_far).
const FAR_ROWS := 1.2
## Crusade War 4 (A4 fix 2): a rank stepping within this many rows of its place is near it (near_place): a wheel of the squad swings him with the frame, as one in rank, and he sets the reach of that
## wheel (WarSquad.rank_box_now). One farther off is walking up from behind: he follows the wheel, it does not swing him (set_frame). In a walked turn (turn_from) nobody is swung.
const NEAR_ROWS := 2.0
## With nobody awake or away, a man crosses to another file only for a hole this many rows ahead of him (a file burnt out): the ragged last row of a block that loses a man now and then is left as it is.
const GAP_ROWS := 2
## A gathered body stops this near the point it was called to; one walking back this near its place takes its slots again.
const GATHER_STOP := 2.0
const HOME_REACH := 0.3
## Marching and turning like men (M1): a man who walks more than this (radians) off his body's front is drawn facing his own way (walks_his_way).
const OWN_WAY := 0.785
## Marching and turning like men (M2): when a body takes a new front, each of its men waits a moment before he walks to his place: WAIT_LEAST, up to WAIT_FAR more the farther he stands from the pivot (all of it
## from WAIT_REACH units on), and up to WAIT_OWN of his own; half a second at the most. Then he goes PACE_OWN faster or slower than the next man. Both come from his number alone, so they never change.
const WAIT_LEAST := 0.05
const WAIT_FAR := 0.3
const WAIT_OWN := 0.15
const WAIT_REACH := 12.0
const PACE_OWN := 0.1
## The fastest a man of a turning body goes over the ground, units a second: whoever has the wing's long way hurries, so that the turn is over in `turn_time`.
const TURN_RUN := 3.0

var unit := ""
var side := 0
var design := ""
## How many files a row of ranks is, and the template slot index of the first rank (the front's own slots come before it).
var files := 1
var first_slot := 0
## Crusade War 4 (the Battle Line, P3): how many places of the ranks' first row stand before the first of them (a company's fighters and, in the centre, its veterans hold the middle of a row and the ranks its
## ends). 0, as ever, when the ranks begin a row of their own. Read only by file_of, row_of, place_of and file_x.
var seat0 := 0
## A company closes up by its own files only (P14): nobody crosses to another (_fill_across).
var own_files := false
## Per rank: the slot it holds (an index into the depth template: first_slot + k at the start), its offset in the squad's frame (x across, y back from the lead), its world point (see `refresh`),
## its health, its walk-clock phase, its state (State), and the time its state ends (a step, a kneel).
var slot := PackedInt32Array()
var local := PackedVector2Array()
var pos := PackedVector2Array()
var hp := PackedFloat32Array()
var phase := PackedFloat32Array()
## Per rank: his number among the looks of his kind (0..255, PeopleArt.look_name). For the eye alone: he keeps it as a fighter, at rest and lying dead (Person.war_look), and no rule reads it.
var look := PackedByteArray()
var state := PackedByteArray()
var until := PackedFloat32Array()
## Per rank: how long the step it is on takes.
var step_len := PackedFloat32Array()
## Per rank: where it stands in the squad's frame NOW (`local` is where it is going: a rank that steps up walks from its old place to `local` over STEP_TIME), and where its step began.
var cur := PackedVector2Array()
var from_local := PackedVector2Array()
## The ranks that died of a blow (hurt past nothing left); a squad's count of its own losses.
var died := 0
## The full health of a rank (the bench heals a hurt one back to it).
var hp_full := 0.0

var _lead := Vector2.ZERO
var _facing := Vector2.RIGHT
var _stale := true
var _bounds_stale := true
var _bounds := Rect2()
var _alive := 0
## True while the world points are made by the squad's own column walk (`set_world`) instead of from the lead and the facing.
var _from_trail := false
## The template the locals come from (x across, y back, by template index), so a rank that moves up takes the place of the rank ahead.
var _tpl: Array[Vector2] = []
## The clock the steps are timed by (advance), the ranks stepping now and how many are hurt below full.
var _now := 0.0
var _stepping := 0
var _wounded := 0
## Whether any of them is at half his health or less (the drawing looks for the lame then, and only then).
var lame := false
## How many ranks are OUT now.
var _out := 0
## The free frame (Voice of God moves the ranks as one rigid body away from their squad): while `_free`, a living rank stands at its `cur` in this frame, not in the squad's.
var _free := false
var _free_lead := Vector2.ZERO
var _free_facing := Vector2.RIGHT
var _free_way := Vector2.RIGHT
var _free_to := Vector2.INF
var _free_pace := 0.0
var _free_left := 0.0
var _free_back := false
var _free_moving := false
## How fast a freed body walks back to its squad (the host sets it: a little faster than the squad goes).
var back_pace := 1.0
## Ranks a word of the god's has sent running, each counted once a word.
var fled := 0
## The OUT ranks whose men are not to be had now (fled, held, down: index -> true): their files close up before them, as a line of fighters does, and their places are the last of the file (set_away).
var _away := {}
## Whether a place has come free (a rank fell or left) since the ranks last dressed across their files (_fill_across).
var _gap := false
## The ranks sent to a place more than a row off since take_far(): too long a way for a straight step, so the host wakes them and they walk it as men.
var _far: Array[int] = []
## Crusade War 4 (I1): a rank is LOOSE (and STEPPING) while he is on his own feet instead of moving with the frame: the squad has taken another shape, its lead was set down somewhere else, or a pit, a crack or fire
## lies where his place is. He walks the ground from where he stands (`own`) to his place, round the hole or over its bridge, and is of the frame again when he is there. `way_of` is the way, in the world, of
## every man who is STEPPING: the way a loose one walked last (ZERO: he has not moved yet), the way of the step for one who moves with the frame. `on_way`: whether a loose man moved at the last look.
var loose := PackedByteArray()
var own := PackedVector2Array()
var way_of := PackedVector2Array()
var on_way := PackedByteArray()
## In a column on the road: the way each row faces, which is the front of its men, and per rank the row he is in (WarRankLayer; empty: the front is the frame's facing).
var row_fronts := PackedVector2Array()
var row_in := PackedInt32Array()
## Where the hazards of the war are kept (the director's; null: none, nothing is looked at), and how fast a man goes who walks round one.
var hazards: WarHazards = null
var go_pace := STEP_PACE
## Set by a squad that narrows or widens, for the next set_locals only: the living walk to their new places from where they stand instead of being set on them (any other new shape sets them, as ever).
var walk_next := false
## The seconds in which the last man of the next turn_from() shall stand in his place, his wait included (0: everyone at his own pace, however long it takes). Those who go faster are there up to a fifth sooner.
var turn_time := 0.0
## Per rank: whether he is on his way to his place in a new front (a loose man of a turn: 1; 2 for one who was still walking up from farther off when the body turned, whom nobody waits for), when he starts (the
## ranks' clock) and the pace his way asks for if he is to be there in time.
var _turns := PackedByteArray()
var _start := PackedFloat32Array()
var _needs := PackedFloat32Array()
var _paces := PackedFloat64Array()  # (per place in the store the pace its man walks a turn at, STEP_PACE * pace_of(i): it never changes)
var _loose_n := 0
var _was := PackedVector2Array()  # his place when he was last moved (INF: it has changed since for another reason than the squad's march)
var _hand := PackedInt32Array()  # which way round he goes (WarHazards.step_round)
var _shut := PackedFloat32Array()  # the seconds he has found no way on
var _stamp := -1
var _moved := -1
var _walk_s := 0.0  # seconds not walked yet
var _made_at := -INF  # the time the points were last made
## Bumped whenever a world point may have changed other than by the squad's lead and facing (a reader's cache asks it).
var changes := 0
## Bumped whenever the template changes (the layer caches the rows of a column from it).
var layout := 0
## Crusade War 4 (A4): the ranks west of this x are on the road beyond the map's edge. They are counted (count_alive) but no query finds them, no bounds hold them and nobody draws them. -INF: none is.
var veil_x := -INF
## Battle Line Task 2b: the field the ranks stand on (none: no edge). A deep line turned along an edge has its back rows stand at it, not past it (the west, where bodies come on from, is open).
var field_rect := Rect2()
## Battle Line Task 2b: no living rank goes faster than this to his place, units a second (0: no limit). Every change of the squad's moves them through the same place, the points made anew: its march,
## a wheel, a lead set down elsewhere, a new shape, rows closing up, a trail's corner, the walk round a hole. A man whose place runs ahead of him is left behind it and comes up. Only a man set on the
## field (set_down) or moved by a power (the free frame) is not held to it.
var run_max := 0.0
## When the points were last known to be current (-INF: never, or everyone is to be set on his place), and whether any rank is still short of his place.
var _seen_at := -INF
var _behind := false
## How many living ranks stood behind the veil at the last refresh, and whether any rank or kept place stood on the map's side of it.
var _veiled := 0
var _any_shown := false
## box_local() as last made, while nobody's place, step or state has changed since.
var _box_l := Rect2()
var _box_l_ok := false
## The points refresh() last made for the places alone (before a hole, a man's own feet or his pace had a say in them), what it made them from, and the men whose point is another one. A block is asked for its
## points at every frame while one of its men is on his own feet, and all the others stand where they stood.
var _placed := PackedVector2Array()
var _placed_cur := PackedVector2Array()
var _placed_state := PackedByteArray()
var _placed_lead := Vector2.INF
var _placed_facing := Vector2.ZERO
var _placed_field := Rect2()
var _placed_box := Rect2()
## How far from the lead anybody of `_placed_cur` stands in the frame at most (below 0: not measured yet).
var _reach := -1.0
## Every man whose `pos` is not his point in _placed: whoever writes a new `pos[i]` outside refresh() adds him here (or drops _placed_lead), or refresh() takes the wrong man for one who has not moved.
var _off := PackedInt32Array()


## `n` ranks of `unit` for `side` wearing `design`, from template slot `first_slot`, `files` across, each with health `hp0`. The locals are set by `set_locals`.
func setup(unit_: String, side_: int, design_: String, first_slot_: int, n: int, files_: int, hp0: float) -> void:
	unit = unit_
	side = side_
	design = design_
	files = maxi(files_, 1)
	first_slot = first_slot_
	slot.resize(n)
	local.resize(n)
	cur.resize(n)
	from_local.resize(n)
	pos.resize(n)
	hp.resize(n)
	phase.resize(n)
	look.resize(n)
	state.resize(n)
	until.resize(n)
	step_len.resize(n)
	step_len.fill(STEP_TIME)
	loose.resize(n)
	own.resize(n)
	way_of.resize(n)
	on_way.resize(n)
	_was.resize(n)
	_hand.resize(n)
	_shut.resize(n)
	_turns.resize(n)
	_start.resize(n)
	_needs.resize(n)
	_know_paces()
	for i in n:
		slot[i] = first_slot + i
		hp[i] = hp0
		state[i] = State.IN_RANK
		until[i] = 0.0
	dress(0)
	_alive = n
	hp_full = hp0
	_stale = true


func size() -> int:
	return slot.size()


## The ranks still standing (not DEAD, not GONE, not OUT).
func count_alive() -> int:
	return _alive


## Whether rank `i` stands (a body in the host: in rank, stepping, fleeing, kneeling, held or gathered).
func is_living(i: int) -> bool:
	var s := state[i]
	return s != State.DEAD and s != State.GONE and s != State.OUT


## How many places are kept for men who are Persons for a while.
func count_out() -> int:
	return _out


## The file of rank `i` across a row (0 = the squad's left-most... the fill order of the row: its slot's place in the row).
func file_of(i: int) -> int:
	return (slot[i] - first_slot + seat0) % files


## The row of rank `i` behind the front's last row (0 = the first row of ranks); in a company, whose ranks begin inside the fighters' row, from the squad's front row.
func row_of(i: int) -> int:
	return (slot[i] - first_slot + seat0) / files


## The slot of row `row` in file `file` (below first_slot: a place of the front's, none of the ranks').
func place_of(file: int, row: int) -> int:
	return first_slot + row * files + file - seat0


## How far across the frame file `file` stands (INF: the template has no place in it).
func file_x(file: int) -> float:
	var k := posmod(file - seat0, files)
	return _tpl[k].x if k < _tpl.size() else INF


## The first living rank of file `f` that holds a place (in rank, or still stepping into one), the lowest row, or -1: the one who steps up when a man of that file falls. `ready` (rank index -> true) names
## the places whose men are out and could step up as they are.
func front_of_file(f: int, ready := {}) -> int:
	var best := -1
	var best_row := 1 << 30
	for i in slot.size():
		var s := state[i]
		if (s == State.IN_RANK or s == State.STEPPING or (s == State.OUT and ready.has(i))) and file_of(i) == f:
			var r := row_of(i)
			if r < best_row:
				best_row = r
				best = i
	return best


## Whether rank `i` can be seen and reached: living, and on the map's side of the veil (the world points must be fresh: refresh()).
func shown(i: int) -> bool:
	return is_living(i) and pos[i].x >= veil_x


## How many living ranks stand behind the veil now, and whether any stands on the map's side of it.
func veiled() -> int:
	refresh()
	return _veiled


func any_shown() -> bool:
	refresh()
	return _any_shown


## The middle of the shown ranks (every i with shown(i), in index order), INF for none: the marks ask it of a column of ranks alone every frame (Crusade War 4 A5).
func shown_mean() -> Vector2:
	refresh()
	var sum := Vector2.ZERO
	var n := 0
	for i in pos.size():
		var s := state[i]
		if s != State.DEAD and s != State.GONE and s != State.OUT and pos[i].x >= veil_x:
			sum += pos[i]
			n += 1
	return sum / float(n) if n > 0 else Vector2.INF


## Rank `i` falls out of the host (killed in rank, or gone): the count follows.
func kill(i: int, to := State.DEAD) -> void:
	if i < 0 or i >= slot.size() or not is_living(i):
		return
	_tie(i)
	if state[i] == State.STEPPING:
		_stepping -= 1
	state[i] = to
	_box_l_ok = false
	_alive -= 1
	_gap = true
	_bounds_stale = true  # (nobody else moved: the points stand)
	if lame and hp[i] <= hp_full * 0.5:
		_look_for_lame()


## Whether any of the living is still at half his health or less, now that one of those is gone.
func _look_for_lame() -> void:
	lame = false
	for k in hp.size():
		if is_living(k) and hp[k] <= hp_full * 0.5:
			lame = true
			return


func _touch() -> void:
	_stale = true
	_box_l_ok = false
	changes += 1


## Rank `i` takes `amount` of harm: true when it died of it (it is DEAD, `died` counts it).
func hurt(i: int, amount: float) -> bool:
	if i < 0 or i >= slot.size() or not is_living(i):
		return false
	hp[i] -= amount
	_wounded += 1
	if hp[i] > 0.0:
		lame = lame or hp[i] <= hp_full * 0.5
		return false
	hp[i] = 0.0
	kill(i, State.DEAD)
	died += 1
	return true


## The bench's heal: every living rank back to full health (nothing is looped when none was hurt).
func heal_all() -> void:
	if _wounded == 0:
		return
	_wounded = 0
	lame = false
	for i in hp.size():
		if is_living(i):
			hp[i] = hp_full


## The look of the `k`-th man of a body whose own number is `salt`: as good as drawn by lot, but from no die of the battle's, and never the look of the man before him (`before`; -1: he is the
## first), whether their kind has ten looks, five or four.
static func look_for(salt: int, k: int, before := -1) -> int:
	var h := absi(((salt + 7) * 73856093) ^ ((k + 11) * 19349663))
	h = (h ^ (h >> 13)) * 1274126177
	h = absi(h ^ (h >> 16)) % 240
	while before >= 0 and (h % 5 == before % 5 or h % 4 == before % 4):
		h = (h + 1) % 240
	return h


## How near a man must stand for his double to be seen beside him.
const BESIDE := 1.1


## look_for(), for the man who stands at `at` among those of `stood` (cell -> [place, look] of each who has his look already; he joins them): the headgear is another than his neighbours'.
static func look_beside(salt: int, k: int, at: Vector2, heads: int, stood: Dictionary) -> int:
	var h := look_for(salt, k)
	var cell := Vector2i((at / BESIDE).floor())
	var worn := PackedFloat32Array()  # (how much each headgear is about him: the nearer its man, the more)
	worn.resize(heads)
	for x in range(-1, 2):
		for y in range(-1, 2):
			for one: Array in stood.get(cell + Vector2i(x, y), []):
				var d := at.distance_squared_to(one[0])
				if d < BESIDE * BESIDE:
					worn[int(one[1]) % heads] += 1.0 / maxf(d * d, 0.01)
	var best := h
	var least := INF
	for j in heads:
		var c := (h + 7 * j) % 240
		if worn[c % heads] < least:
			least = worn[c % heads]
			best = c
	if not stood.has(cell):
		stood[cell] = []
	(stood[cell] as Array).append([at, best])
	return best


## Every man gets his look (`salt`: the squad's number, so that no two companies stand alike).
func dress(salt: int) -> void:
	for i in look.size():
		look[i] = look_for(salt, i, look[i - 1] if i > 0 else -1)


## Rank `i` leaves the ranks to fight (a wake): what it was (where it stood now, its walk phase, health, the way it faced, its place) as a Dictionary, and it is GONE. `turns` in it is the pace of a man on his way to his
## place in a new front (turn_from), 0 for any other.
func take(i: int) -> Dictionary:
	if _stale:
		refresh()
	var out := {"pos": pos[i], "phase": phase[i], "hp": hp[i], "facing": _free_way if _free else facing_of(i), "slot": slot[i],
		"turns": maxf(STEP_PACE * pace_of(i), _needs[i]) if _turns[i] == 1 else 0.0}
	kill(i, State.GONE)
	return out


## `at` held inside the field's north, south and east edges (`field_rect`).
func _on_field(at: Vector2) -> Vector2:
	if not field_rect.has_area():
		return at
	return Vector2(minf(at.x, field_rect.end.x), clampf(at.y, field_rect.position.y, field_rect.end.y - 0.01))


## As take(), but the place is kept for him: rank `i` is OUT, its point is where he belongs now (it marches with the squad, it moves up as its file closes).
func send_out(i: int) -> Dictionary:
	var bounds_due := _bounds_stale
	var walks := loose[i] == 1  # (on his own feet: his point is where he is, not his place)
	var out := take(i)
	state[i] = State.OUT
	_out += 1
	_bounds_stale = bounds_due  # (his place counts as it did: a power that wakes a hundred walks the block once, not a hundred times)
	if _free or walks or cur[i] != local[i]:
		cur[i] = local[i]
		changes += 1
		_bounds_stale = true
		if not _from_trail:
			pos[i] = _on_field(_lead + Vector2(-_facing.y, _facing.x) * cur[i].x - _facing * cur[i].y)
	return out


## The man of an OUT rank does not come back (he died, or he has become a front fighter): the place is GONE.
func give_up(i: int) -> void:
	if i < 0 or i >= slot.size() or state[i] != State.OUT:
		return
	state[i] = State.GONE
	_out -= 1
	_gap = true
	_bounds_stale = true


## The man of the OUT place `slot_` falls back in from the world point `at`, with the health and the walk phase he has: he steps from there into his place. His rank index, or -1 when no such place waits.
## `ahead` is the way his row faces (ZERO: as the squad does).
func put_back(slot_: int, at: Vector2, hp_: float, phase_: float, ahead := Vector2.ZERO) -> int:
	var i := -1
	for k in slot.size():
		if state[k] == State.OUT and slot[k] == slot_:
			i = k
			break
	if i < 0:
		return -1
	refresh()
	var d := ahead if ahead != Vector2.ZERO else _facing
	var off := at - pos[i]
	pos[i] = at  # (he is where his man stands)
	_off.append(i)
	hp[i] = hp_
	if hp_ < hp_full:
		_wounded += 1
		lame = lame or hp_ <= hp_full * 0.5
	phase[i] = phase_
	_out -= 1
	_alive += 1
	cur[i] = local[i] + Vector2(off.dot(Vector2(-d.y, d.x)), -off.dot(d))
	if _free:  # (he comes back while the others are away on the god's word: he is of that body from where he stands)
		state[i] = free_state()
		cur[i] = _to_frame(at, _free_lead, _free_facing)
	else:
		state[i] = State.IN_RANK
		if hazards != null and hazards.count() > 0:
			_untie(i, at)  # (his place may be round a hole from here)
		else:
			_begin_step(i)
	_touch()
	return i


## Crusade War 4 (A6): row `i`, which stands empty (GONE), holds a man again who stands at world point `at` (a squad's rest store, WarSquad.rest: one row a slot of the front). His place is `l` in the frame;
## he keeps `hp_` and the walk phase `phase_`, and steps from where he stands into it, as put_back() has a man do. `ahead` is the way he faces (ZERO: as the frame does).
func seat(i: int, l: Vector2, at: Vector2, hp_: float, phase_: float, ahead := Vector2.ZERO) -> void:
	if i < 0 or i >= slot.size() or is_living(i) or state[i] == State.OUT:
		return
	refresh()
	local[i] = l
	var d := ahead if ahead != Vector2.ZERO else _facing
	var off := at - (_lead + Vector2(-_facing.y, _facing.x) * l.x - _facing * l.y)
	pos[i] = at
	_off.append(i)
	_tie(i)
	way_of[i] = Vector2.ZERO
	hp[i] = hp_
	if hp_ < hp_full:
		_wounded += 1
		lame = lame or hp_ <= hp_full * 0.5
	phase[i] = phase_
	_alive += 1
	cur[i] = l + Vector2(off.dot(Vector2(-d.y, d.x)), -off.dot(d))
	state[i] = State.IN_RANK
	if hazards != null and hazards.count() > 0:
		_untie(i, at)  # (his place may be round a hole from here)
	else:
		_begin_step(i)
	_touch()


## Crusade War 4 (A6): living row `i`'s place is `l` in the frame from now on (a pressed file bends, the shape is laid anew): he steps there from where he stands, or is set on it at once (`now`).
func place(i: int, l: Vector2, now := false) -> void:
	if i < 0 or i >= slot.size() or not is_living(i) or local[i] == l:
		return
	local[i] = l
	if now or _free:
		_tie(i)
		cur[i] = l
		if state[i] == State.STEPPING:
			state[i] = State.IN_RANK
			_stepping -= 1
	else:
		_begin_step(i)
	_touch()


## The bounds of the shown ranks as last made: a read that refreshes nothing (Crusade War 4 A6: another squad's look asks where these stand without moving the frame on).
func bounds_as_drawn() -> Rect2:
	return _bounds


## Rank `i` walks from where it stands in the frame to its place: nothing for a hair's breadth.
func _begin_step(i: int) -> void:
	if loose[i] == 1:
		cur[i] = local[i]
		_was[i] = Vector2.INF
		return  # (he is on his own feet already: he walks to the new place)
	from_local[i] = cur[i]
	var way_ := cur[i].distance_to(local[i])
	if way_ < 0.01:
		cur[i] = local[i]
		return
	step_len[i] = maxf(STEP_TIME, way_ / STEP_PACE)
	until[i] = _now + step_len[i]
	if state[i] != State.STEPPING:
		state[i] = State.STEPPING
		_stepping += 1
	_point_way(i)


## The way, in the world, of the step of a man who moves with the frame (in a column the layer sets it by his row, _trail_world).
func _point_way(i: int) -> void:
	var d := local[i] - from_local[i]
	way_of[i] = (Vector2(-_facing.y, _facing.x) * d.x - _facing * d.y).normalized()


## Whether living rank `i` walks a way of his own, so that he is drawn facing it (`way_of`): on his own feet and more than OWN_WAY off his front, or on a step of a row or longer that lies as far off it.
## A small step (closing up, giving ground before a foe) and a man still waiting to start on one keep their faces to the front; a man of a turn faces the way he is to go as soon as the front is taken (turn_from).
func walks_his_way(i: int) -> bool:
	if state[i] != State.STEPPING:
		return false
	if loose[i] == 1:
		if way_of[i] == Vector2.ZERO:
			return false
		var front := row_fronts[row_in[i]] if _from_trail and i < row_in.size() else _facing
		return absf(front.angle_to(way_of[i])) > OWN_WAY
	if until[i] - _now > step_len[i]:
		return false
	var d := local[i] - from_local[i]
	var long := d.length()
	return long >= _row_depth() - 0.001 and -d.y < long * cos(OWN_WAY)  # (the front is -y in the frame)


static func _to_frame(at: Vector2, lead: Vector2, facing_: Vector2) -> Vector2:
	var rel := at - lead
	return Vector2(rel.dot(Vector2(-facing_.y, facing_.x)), -rel.dot(facing_))


## The files closed up after a rank left (or fell) in file `f`: each living rank of the file takes the lowest free row, so those behind a gap move forward one gap (two, when two had gone), walking there over STEP_TIME.
## The places of the `_away` come after all the others'.
func settle_file(f: int) -> void:
	if _tpl.is_empty() or _free:
		return  # (a body away on the god's word closes up when it is back)
	var members: Array[int] = []
	for i in slot.size():
		var s := state[i]
		if (s == State.IN_RANK or s == State.STEPPING or s == State.OUT) and file_of(i) == f:
			members.append(i)
	if members.is_empty():
		return
	members.sort_custom(func(a: int, b: int) -> bool:
		var aa := _away.has(a) and state[a] == State.OUT
		var bb := _away.has(b) and state[b] == State.OUT
		return slot[a] < slot[b] if aa == bb else bb)
	var row0 := 0
	while place_of(f, row0) < first_slot:
		row0 += 1  # (a file of the front's: its first ranks' place is behind the fighters)
	for r in members.size():
		var i := members[r]
		var to := place_of(f, row0 + r)
		if to == slot[i] or to - first_slot >= _tpl.size():
			continue
		_move_to(i, to)
	_touch()


## Which OUT ranks' men cannot stand in their places now (index -> true): a file whose list has changed closes up again.
func set_away(away: Dictionary) -> void:
	if away == _away:
		_fill_across()
		return
	var files_ := {}
	for i: int in away:
		if not _away.has(i):
			files_[file_of(i)] = true
	for i: int in _away:
		if not away.has(i) and state[i] == State.OUT:
			files_[file_of(i)] = true
	_away = away
	for f: int in files_:
		settle_file(f)
	_fill_across()


## The men who can stand hold the foremost places together, as a line of fighters does: with some away, or a file shot through (GAP_ROWS), a man further back than their number takes the free place nearest to him, and his goes to the one who left it.
func _fill_across() -> void:
	if own_files or (_away.is_empty() and _out == 0 and not _gap) or _tpl.is_empty() or _free:
		return
	_gap = false
	var deaths_only := _away.is_empty() and _out == 0
	var by_slot := {}
	var able: Array[int] = []
	for i in slot.size():
		var s := state[i]
		if s == State.IN_RANK or s == State.STEPPING or s == State.OUT:
			by_slot[slot[i]] = i
			if s != State.OUT or not _away.has(i):
				able.append(i)
	able.sort_custom(func(a: int, b: int) -> bool: return slot[a] < slot[b])
	var moved := false
	var late: Array[int] = []
	for i in able:
		if slot[i] - first_slot >= able.size():
			late.append(i)
	for k in able.size():
		if late.is_empty():
			break
		var held: int = by_slot.get(first_slot + k, -1)
		if held >= 0 and not (state[held] == State.OUT and _away.has(held)):
			continue
		var best := 0
		for j in late.size():
			if local[late[j]].distance_squared_to(_tpl[k]) < local[late[best]].distance_squared_to(_tpl[k]):
				best = j
		var i := late[best]
		var from := slot[i]
		if deaths_only and floori(float(from - first_slot + seat0) / files) - floori(float(k + seat0) / files) < GAP_ROWS:
			continue
		late.remove_at(best)
		by_slot[first_slot + k] = i
		_move_to(i, first_slot + k)
		if held >= 0:
			by_slot[from] = held
			_move_to(held, from)
		else:
			by_slot.erase(from)
		moved = true
	if moved:
		_touch()


## Rank `i` holds the place `to` from now on, and walks there (one who is out goes on his own feet).
func _move_to(i: int, to: int) -> void:
	slot[i] = to
	local[i] = _tpl[to - first_slot]
	if state[i] == State.OUT:
		cur[i] = local[i]
	else:
		_begin_step(i)
		if cur[i].distance_to(local[i]) > _row_depth() * FAR_ROWS and not _far.has(i):
			_far.append(i)
			until[i] += WarSquad.LOOK  # (he stands until the host's look has had its chance to wake him: no head start on a man who walks)


## How deep one row is in the frame (1.0 for a shape of a single row). (Two places `files` apart stand in one file, whatever seat0 is.)
func _row_depth() -> float:
	return absf(_tpl[files].y - _tpl[0].y) if _tpl.size() > files else 1.0


## The ranks sent more than a row since the last call that are still on their way (the list starts again).
func take_far() -> Array[int]:
	var out: Array[int] = []
	for i in _far:
		if state[i] == State.STEPPING:
			out.append(i)
	_far.clear()
	return out


## The ranks' clock: steps run their time, and a finished step puts the rank in its place. True while anything moved this frame (the layer records again).
func advance(delta: float) -> bool:
	_now += delta
	if _free:
		return _step_free(delta)
	if _behind:
		_behind = false
		_touch()  # (they come up whether or not anything else moves)
		if _stepping <= 0:
			return true
	if _stepping <= 0:
		return false
	if _loose_n > 0:
		_walk_s += delta
	for i in slot.size() if on_steps() > 0 else 0:
		if state[i] != State.STEPPING or loose[i] == 1:
			continue
		var t := 1.0 - (until[i] - _now) / step_len[i]
		if t >= 1.0:
			cur[i] = local[i]
			state[i] = State.IN_RANK
			_stepping -= 1
		else:
			cur[i] = from_local[i].lerp(local[i], maxf(t, 0.0))
			if not _from_trail:
				_point_way(i)  # (the frame may have turned under him)
	_touch()
	return true


## A word of the god's takes the ranks as one body for `seconds` (Voice of God): `st` is KNEEL or HOLD (where they stand), FLEEING or GATHER (the body goes to `to` at `pace` and waits there). Then it walks
## back and each rank takes its slot again. How many it took.
func detach(st: int, seconds: float, to: Vector2, pace: float, look: Vector2) -> int:
	if _alive == 0:
		return 0
	refresh()
	var mid := centroid()
	var f := _free_facing if _free else _facing
	_free_facing = f
	_free_lead = mid
	_free_way = look if look != Vector2.ZERO else f
	for i in slot.size():
		if is_living(i):
			cur[i] = _to_frame(pos[i], mid, f)
			state[i] = st
	_stepping = 0
	_loose_n = 0
	loose.fill(0)
	_turns.fill(0)
	_from_trail = false
	_free = true
	_free_back = false
	_free_to = to if st == State.FLEEING or st == State.GATHER else mid
	_free_pace = pace
	_free_left = seconds
	_free_moving = false
	if st == State.FLEEING:
		fled += _alive
	_touch()
	return _alive


## Whether the ranks are away from their squad on a word of the god's, or on their way back from one.
func detached() -> bool:
	return _free


## Seconds of the god's word left (0: none, or they are walking back).
func held_left() -> float:
	return maxf(_free_left, 0.0) if _free and not _free_back else 0.0


## Whether the detached body is on the move now, the way it looks, and the point it is going to.
func free_moving() -> bool:
	return _free and _free_moving


func free_way() -> Vector2:
	return _free_way


func free_goal() -> Vector2:
	return _free_to


## The point the frame the ranks stand in hangs on: the detached body's, else the squad's lead.
func frame_lead() -> Vector2:
	return _free_lead if _free else _lead


## The state the detached body is in (BACK on its way home).
func free_state() -> int:
	for s in state:
		if s == State.FLEEING or s == State.KNEEL or s == State.HOLD or s == State.GATHER or s == State.BACK:
			return s
	return State.BACK


## Where the body belongs in the squad's own frame: the middle of the living's places.
func _home() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for i in slot.size():
		if is_living(i):
			sum += local[i]
			n += 1
	if n == 0:
		return _lead
	var m := sum / float(n)
	return _lead + Vector2(-_facing.y, _facing.x) * m.x - _facing * m.y


func _step_free(delta: float) -> bool:
	if _alive == 0:
		_free = false
		_touch()
		return true
	var moved := false
	if not _free_back:
		_free_left -= delta
		if _free_left <= 0.0:
			moved = true
			_free_back = true
			for i in slot.size():
				if is_living(i):
					state[i] = State.BACK
	if _free_back:
		_free_to = _home()
		_free_pace = back_pace
	var off := _free_to - _free_lead
	var left := off.length()
	_free_moving = left > (HOME_REACH if _free_back else 0.05)
	if _free_moving:
		_free_way = off / left
		_free_lead += off / left * minf(_free_pace * delta, left)
		_touch()
	elif _free_back:
		_attach()
		return true
	return moved or _free_moving


## The body is back: each rank walks from where it stands to its own slot in the squad, and the files close up.
func _attach() -> void:
	refresh()
	_free = false
	_free_moving = false
	for i in slot.size():
		if is_living(i):
			cur[i] = _to_frame(pos[i], _lead, _facing)
			state[i] = State.IN_RANK
			_begin_step(i)
	_touch()
	for f in files:
		settle_file(f)


## How many ranks are mid-step now.
func stepping() -> int:
	return _stepping


## How many of them the frame carries along while they step to their places in it: every other man on the move is on his own feet.
func on_steps() -> int:
	return _stepping - _loose_n


## The rank a man falling at (x across the squad's frame) is replaced by: the front of the file whose column is nearest `x`, else the front rank of the nearest file that has any (-1 when no rank stands).
func step_up_for(x: float, ready := {}) -> int:
	if (_alive == 0 and ready.is_empty()) or _tpl.is_empty():
		return -1
	var best_f := -1
	var best_dx := INF
	for f in files:
		var fx := file_x(f)
		if fx == INF:
			continue
		var i := front_of_file(f, ready)
		if i < 0:
			continue
		var dx := absf(fx - x)
		if dx < best_dx - 0.0001:
			best_dx = dx
			best_f = f
	return front_of_file(best_f, ready) if best_f >= 0 else -1


## The mean of the living ranks' points (Vector2.ZERO when none).
func centroid() -> Vector2:
	if _alive == 0:
		return Vector2.ZERO
	refresh()
	var sum := Vector2.ZERO
	for i in pos.size():
		if is_living(i):
			sum += pos[i]
	return sum / float(_alive)


## The locals and the walk phases from `offsets` (x across, y back; one per template place, the rank of place k first stood in) and the stagger of each (seconds); the world points follow at the next ask.
## A rank that has since moved up keeps its own walk phase and takes the offset of the place it holds now.
func set_locals(offsets: Array[Vector2], phases: PackedFloat32Array) -> void:
	_tpl = offsets
	layout += 1
	var n := slot.size()
	var stands := walk_next and _made_at > -INF and not _free  # (they are on the field: each walks to his new place from where he stands, nobody is set on it)
	walk_next = false
	for i in n:
		var k := slot[i] - first_slot
		var moved := k != i
		if k < 0 or k >= offsets.size():
			k = mini(i, offsets.size() - 1)
		if k < 0:
			continue
		local[i] = offsets[k]
		if _free and is_living(i):
			continue  # (away on the god's word: it takes the new place when it is back)
		if stands and is_living(i):
			var turns := _turns[i]
			_untie(i, pos[i])
			_turns[i] = turns  # (on his way to a new front he is still, whatever place in it he has now)
			continue
		_tie(i)  # (a new shape sets everyone on his place, also one who was still walking to his old one)
		way_of[i] = Vector2.ZERO
		cur[i] = offsets[k]
		from_local[i] = offsets[k]
		if state[i] == State.STEPPING:
			state[i] = State.IN_RANK
			_stepping -= 1
		if not moved:
			phase[i] = phases[k] if k < phases.size() else 0.0
	_from_trail = false
	_touch()


## The same places, some of them set elsewhere in the frame (a company's files move up as the men before them fall): each man whose place has moved walks there, nobody else stirs.
func shift(offsets: Array[Vector2]) -> void:
	_tpl = offsets
	layout += 1
	for i in slot.size():
		var k := slot[i] - first_slot
		if k < 0 or k >= offsets.size() or local[i] == offsets[k]:
			continue
		if is_living(i):
			place(i, offsets[k])
		else:
			local[i] = offsets[k]
			cur[i] = offsets[k]
	_touch()


## The squad's lead and facing as they stand now (one cheap write a frame; the world points are made when something asks for them).
func set_frame(lead: Vector2, facing: Vector2) -> void:
	if lead != _lead or facing != _facing:
		if facing != _facing and on_steps() > 0 and not _from_trail and not _free:
			_hold_walkers(facing)
		_lead = lead
		_facing = facing
		if not _from_trail:
			_stale = true


## Whether living rank `i` stands at his place or near it: in rank, or stepping within NEAR_ROWS rows of it.
func near_place(i: int) -> bool:
	var s := state[i]
	return s == State.IN_RANK or (s == State.STEPPING and cur[i].distance_to(local[i]) <= _row_depth() * NEAR_ROWS)


## The box the living fill in the squad's frame, by their places and by where those near theirs stand now (WarSquad.rank_box_now, who asks it many times a look of a block where nobody has stirred).
func box_local() -> Rect2:
	if _box_l_ok:
		return _box_l
	var near := _row_depth() * NEAR_ROWS
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in state.size():
		var s := state[i]
		if s == State.DEAD or s == State.GONE or s == State.OUT:
			continue
		var l := local[i]
		lo = lo.min(l)
		hi = hi.max(l)
		if s == State.IN_RANK or (s == State.STEPPING and cur[i].distance_to(l) <= near):  # (near_place(i))
			lo = lo.min(cur[i])
			hi = hi.max(cur[i])
	_box_l = Rect2(lo, hi - lo)
	_box_l_ok = true
	return _box_l


## The world points of those at or near their places (near_place), in index order, as last made.
func near_points() -> PackedVector2Array:
	if state.count(State.IN_RANK) == state.size():  # (a whole body, everybody in his place)
		return pos.duplicate()
	var out := PackedVector2Array()
	var near := _row_depth() * NEAR_ROWS
	var states := state
	var at := pos
	for i in states.size():
		var s := states[i]
		if s == State.IN_RANK or (s == State.STEPPING and cur[i].distance_to(local[i]) <= near):
			out.append(at[i])
	return out


## The frame turns from `_facing` to `to` (A4 fix 2): a man stepping to a place farther than NEAR_ROWS rows off keeps his way from the lead as it stood in the world, and walks on from there to
## his place at STEP_PACE (a fresh step, any wait before it kept). The men walking up from behind follow the turn: it does not swing them round the squad, a long way back at many units a second.
func _hold_walkers(to: Vector2) -> void:
	var near := _row_depth() * NEAR_ROWS
	var a0 := Vector2(-_facing.y, _facing.x)
	var a1 := Vector2(-to.y, to.x)
	var held := false
	for i in slot.size():
		if state[i] != State.STEPPING or cur[i].distance_to(local[i]) <= near:
			continue
		var w := a0 * cur[i].x - _facing * cur[i].y
		var wait := maxf(0.0, until[i] - _now - step_len[i])
		cur[i] = Vector2(w.dot(a1), -w.dot(to))
		_begin_step(i)
		until[i] += wait
		held = true
	if held:
		_touch()


## The world points of every rank taken from outside (a column on the road: the trail's points), as of now. `world` has one point per rank.
func set_world(world: PackedVector2Array) -> void:
	var before := pos if not _free else PackedVector2Array()
	if world.size() == pos.size():
		pos = world
	else:
		pos = pos.duplicate()
		for i in mini(world.size(), pos.size()):
			pos[i] = world[i]
	_from_trail = true
	_stale = false
	_placed_lead = Vector2.INF
	_settle(before)
	_keep_pace(before)
	_bounds_now()


## Where everyone stands before the points are made anew, as _settle wants it: only a hole near them reads it (a man whose place it takes walks from where he stood), so without
## a hazard on the field there is nothing to copy.
func _before() -> PackedVector2Array:
	if _free or (run_max <= 0.0 and (hazards == null or hazards.count() == 0)):
		return PackedVector2Array()
	return pos.duplicate()


## The longest stretch of time one making of the points may be given to walk (a squad that has stood a while is not owed a leap).
const RUN_SPAN := 0.1


## The points have just been made (`before`: where everyone stood): no living man has gone further than he can run since. `shift`: nobody has gone further than this, save for the men of `off` (whose point was
## another than their place's before) and of `_off` (now): where that is no more than a man may run they alone are looked at.
func _keep_pace(before: PackedVector2Array, shift := INF, off := PackedInt32Array()) -> void:
	var seen := _seen_at > -INF
	var allow := run_max * minf(_now - _seen_at, RUN_SPAN) if seen else 0.0
	_seen_at = _now
	if not seen or run_max <= 0.0 or before.size() != pos.size():
		return
	var far := allow * allow + 0.000001
	var few := (shift + 0.0001) * (shift + 0.0001) <= far  # (with room for the last digits of the points)
	if few:
		for i in _off:
			if not off.has(i):
				off.append(i)  # (each once: nobody is held back twice)
	for k in off.size() if few else pos.size():
		var i := off[k] if few else k
		if before[i].distance_squared_to(pos[i]) <= far or not is_living(i):
			continue
		pos[i] = before[i].move_toward(pos[i], allow)
		if loose[i] == 1:
			own[i] = pos[i]
		_behind = true
		if not _off.has(i):
			_off.append(i)


## Back to the lead-and-facing way (the column has formed a line).
func release_world() -> void:
	if _from_trail:
		_from_trail = false
		_stale = true


## The world point of rank `i` for the lead and facing now: lead + across * x - facing * y (the squad's own `_offset` of a template slot).
func world_of(i: int) -> Vector2:
	if _stale:
		refresh()
	return pos[i]


## Makes the world points (and the bounds) for the lead and facing now, when anything moved since the last time.
func refresh() -> void:
	if not _stale:
		if _seen_at > -INF:
			_seen_at = _now
		if _bounds_stale:
			_bounds_now()
		return
	_stale = false
	if not _from_trail and not _free and _lead == _placed_lead and _facing == _placed_facing and field_rect == _placed_field and cur == _placed_cur:
		var before := _before()
		var off := _off
		pos = _placed.duplicate()
		_settle(before, true)
		_keep_pace(before, 0.0, off)
	elif not _from_trail and not _free and cur == _placed_cur and _frame_inside():  # (the frame alone has moved: a body on the march, a wheel)
		var across := Vector2(-_facing.y, _facing.x)
		var before := _before()
		var off := _off
		var shift := _lead.distance_to(_placed_lead) + _facing.distance_to(_placed_facing) * _reach
		for i in pos.size():
			var l := cur[i]
			pos[i] = _lead + across * l.x - _facing * l.y
		_placed = pos.duplicate()
		_placed_state = PackedByteArray()
		_placed_lead = _lead
		_placed_facing = _facing
		_placed_field = field_rect
		_settle(before)
		_keep_pace(before, shift, off)
	elif not _from_trail:
		var across := Vector2(-_facing.y, _facing.x)
		var free_across := Vector2(-_free_facing.y, _free_facing.x)
		var before := _before()
		# (every rank of the host comes through here each frame anyone steps: _on_field() is written out, for the few beyond the edge)
		var edge := field_rect.has_area()
		var right := field_rect.end.x
		var top := field_rect.position.y
		var low := field_rect.end.y - 0.01
		for i in pos.size():
			var l := cur[i]
			var at := _lead + across * l.x - _facing * l.y
			if _free and is_living(i):
				at = _free_lead + free_across * l.x - _free_facing * l.y
			if edge and (at.x > right or at.y < top or at.y > low):
				at = _on_field(at)
			pos[i] = at
		_placed = pos.duplicate()
		_placed_cur = cur.duplicate()
		_reach = -1.0
		_placed_state = PackedByteArray()
		_placed_lead = _lead if not _free else Vector2.INF
		_placed_facing = _facing
		_placed_field = field_rect
		_settle(before)
		_keep_pace(before)
	_bounds_now()


## Whether nobody whose place is one of `_placed_cur` can stand beyond the field's edge with the frame where it is now, however it is turned.
func _frame_inside() -> bool:
	if _reach < 0.0:
		var far := 0.0
		for l in _placed_cur:
			far = maxf(far, l.length_squared())
		_reach = sqrt(far) + 0.01
	return not field_rect.has_area() or (_lead.x + _reach < field_rect.end.x and _lead.y - _reach > field_rect.position.y and _lead.y + _reach < field_rect.end.y - 0.01)


# --- Ranks on their own feet (loose) -------------------------------------------

## Closer to his place than this, a loose rank is in it; slower than STANDS (units a second) he is drawn standing.
const IN_PLACE := 0.04
const STANDS := 0.12
## Those who go round a hole keep LANE apart, LANES abreast.
const LANE := 0.42
const LANES := 3
## Points older than this (seconds) say nothing of where a man stood a moment ago.
const FRESH := 0.2


## The living ranks let go of the frame: each stands where he is and walks to his place from there.
func let_go() -> void:
	if _free or _made_at <= -INF:
		return
	for i in slot.size():
		if is_living(i):
			_untie(i, pos[i])
	_touch()


## Every rank stands in his place at once (the squad is set down, it does not walk).
func set_down() -> void:
	if _free:
		return
	for i in slot.size():
		_tie(i)
		if state[i] == State.STEPPING:
			state[i] = State.IN_RANK
			_stepping -= 1
		cur[i] = local[i]
		way_of[i] = Vector2.ZERO
	_made_at = -INF
	_seen_at = -INF
	_touch()


func _untie(i: int, at: Vector2) -> void:
	if loose[i] == 0:
		loose[i] = 1
		_loose_n += 1
	if state[i] != State.STEPPING:
		state[i] = State.STEPPING
		_stepping += 1
	own[i] = at
	cur[i] = local[i]
	_box_l_ok = false
	_was[i] = Vector2.INF
	_hand[i] = 0
	_shut[i] = 0.0
	_turns[i] = 0


func _tie(i: int) -> void:
	if loose[i] == 1:
		loose[i] = 0
		_turns[i] = 0
		_loose_n -= 1


## How long man `i` waits before he walks to his place in a new front, `d` units from the pivot (seconds, 0.5 at most): those near the pivot start first, and no two neighbours start together.
static func wait_of(i: int, d: float) -> float:
	return WAIT_LEAST + WAIT_FAR * clampf(d / WAIT_REACH, 0.0, 1.0) + WAIT_OWN * fposmod(float(i) * 0.618034, 1.0)


## Every man of the store has his pace in `_paces`.
func _know_paces() -> void:
	while _paces.size() < slot.size():
		_paces.append(STEP_PACE * pace_of(_paces.size()))


## Man `i`'s own pace, as a share of STEP_PACE (1 - PACE_OWN to 1 + PACE_OWN).
static func pace_of(i: int) -> float:
	return 1.0 - PACE_OWN + 2.0 * PACE_OWN * fposmod(float(i) * 0.754878 + 0.5, 1.0)


## The body has taken a new front (M2; the frame is set to it, its lead and its facing): every living rank stands where he stood, at `was[i]`, on his own feet, and walks to his place from there after his wait. A man
## who is walking already goes on from where he is without another wait, and one who was still coming up from far behind follows the turn at the pace he had. `pivot` is the point the body turns round. As in walk_from(), the caller has lifted run_max while the places are asked for.
## `forming`: the body forms abreast out of a column: every man goes at his own pace, as one who comes up does, and nobody is waited for.
func turn_from(was: PackedVector2Array, pivot: Vector2, forming := false) -> void:
	if was.size() != slot.size() or _free:
		return
	var stood := state.duplicate()  # (as they are before the new places are asked for: a man whose place lies in a hole is on his own feet from then on)
	var up := PackedByteArray()  # (1: he was still coming up from far behind)
	up.resize(slot.size())
	for i in slot.size():
		if loose[i] == 1:
			up[i] = 1 if _turns[i] != 1 and _was[i] != Vector2.INF and own[i].distance_to(_was[i]) > _row_depth() * NEAR_ROWS else 0
		else:
			up[i] = 1 if state[i] == State.STEPPING and not near_place(i) else 0
	_stale = true
	refresh()
	var across := Vector2(-_facing.y, _facing.x)
	for i in slot.size():
		var s := stood[i]
		if s != State.IN_RANK and s != State.STEPPING:
			continue
		var place_ := _on_field(_lead + across * local[i].x - _facing * local[i].y)
		var way_ := was[i].distance_to(place_)
		if s == State.IN_RANK and way_ <= IN_PLACE and loose[i] == 0:
			continue  # (the pivot man)
		var comes_up := forming or up[i] == 1
		var starts := _now
		if _turns[i] == 1 and on_way[i] == 0:
			starts = minf(_start[i], _now + wait_of(i, was[i].distance_to(pivot)))  # (he was still waiting to start)
		elif s == State.IN_RANK or (loose[i] == 1 and on_way[i] == 0):
			starts = _now + wait_of(i, was[i].distance_to(pivot))
			on_way[i] = 0
			way_of[i] = was[i].direction_to(place_)  # (he turns once, to the way he is to go, and waits so)
		else:
			on_way[i] = 1
		_untie(i, was[i])
		_turns[i] = 2 if comes_up else 1
		_start[i] = starts
		_needs[i] = minf(way_ / maxf(turn_time * (1.0 + 1.0 - PACE_OWN - pace_of(i)) - (starts - _now), 0.1), TURN_RUN) if turn_time > 0.0 and not comes_up else 0.0
		_was[i] = place_
		pos[i] = was[i]
	_walk_s = 0.0
	_placed_lead = Vector2.INF
	_touch()


## How many ranks are on their own feet now.
func loose_count() -> int:
	return _loose_n


## How many of the ranks a turned body waits for are still on their way to their places (turn_from).
func turning_count() -> int:
	return _turns.count(1) if _loose_n > 0 else 0


## The way rank `i` faces: the way he walks when that is a way of his own, else as his squad does.
func facing_of(i: int) -> Vector2:
	return way_of[i] if walks_his_way(i) else _facing


## The ranks a hole has cut off from their squad, no way round it and no bridge over it, for `seconds` now.
func cut_off(seconds: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	if _loose_n > 0:
		for i in slot.size():
			if loose[i] == 1 and _shut[i] >= seconds:
				out.append(i)
	return out


## The points have just been made for the places (`before`: where everyone stood until now): a man whose place a hazard has taken is on his own feet from here, and the loose take their steps.
## `placed`: the points are those of the last time again, so the box round them is too, unless someone's state has changed.
func _settle(before: PackedVector2Array, placed := false) -> void:
	_off = PackedInt32Array()
	var t := _walk_s
	_walk_s = 0.0
	var fresh := _now - _made_at <= FRESH
	_made_at = _now
	if _free:
		return
	var near: Array[Dictionary] = []
	if hazards != null and hazards.count() > 0:
		var box := _placed_box
		var any := placed and _placed_state == state
		if not any:
			for i in pos.size():
				var s := state[i]
				if s != State.DEAD and s != State.GONE:  # (is_living(i), or OUT)
					box = box.expand(pos[i]) if any else Rect2(pos[i], Vector2.ZERO)
					any = true
			_placed_box = box
			_placed_state = state.duplicate() if any else PackedByteArray()
		if _loose_n > 0:
			var l := loose.find(1)
			while l >= 0:
				box = box.expand(own[l])
				l = loose.find(1, l + 1)
		if any:
			near = hazards.near_box(box, WarHazards.KEEP_PAST + LANE * LANES)
		if hazards.stamp != _stamp:
			_stamp = hazards.stamp
			_moved = hazards.moved
			_hand.fill(0)  # (a hole has opened or closed, a bridge stands or is gone: whoever had found no way looks again)
		elif hazards.moved != _moved:
			_moved = hazards.moved
			for i in _hand.size():
				if absi(_hand[i]) == 2:
					_hand[i] = 0  # (a hole has moved or grown: whoever had found no way round it either side looks again; the others keep the side they go round by)
	if near.is_empty() and _loose_n == 0:
		return
	if near.is_empty():  # (the loose alone: nobody else of the block is looked at)
		var l := loose.find(1)
		while l >= 0:
			var s := state[l]
			if s != State.DEAD and s != State.GONE and s != State.OUT:  # (is_living(l))
				pos[l] = _step_loose(l, pos[l], t, near)
				_off.append(l)
			l = loose.find(1, l + 1)
		return
	var reach := hazards.reach_of(near, WarHazards.KEEP_PAST)  # (whoever stands outside it is clear of every hazard in `near`: most of a block, who are then asked nothing more)
	for i in pos.size():
		var s := state[i]
		if s == State.OUT:
			pos[i] = hazards.clear_of(pos[i], _margin(i), near)
			_off.append(i)
			continue
		if s == State.DEAD or s == State.GONE:
			continue
		if loose[i] == 0:
			if not reach.has_point(pos[i]) or hazards.open_at(pos[i], WarHazards.KEEP_PAST, near):
				continue
			_untie(i, before[i] if fresh else pos[i])
		pos[i] = _step_loose(i, pos[i], t, near)
		_off.append(i)


func _margin(i: int) -> float:
	return WarHazards.KEEP_PAST + 0.05 + LANE * float(file_of(i) % LANES)


## Loose rank `i` goes on for `t` seconds; `place` is where he belongs now. In the open he is carried along with the squad and closes the way to his place at STEP_PACE, as a man does who falls back or comes up in
## a marching column, at `go_pace` over the ground at the most; near a hole he walks the ground itself at `go_pace`, never onto it. A man of a turn (turn_from) stands until his wait is over, then closes the way at his
## own pace, faster when his way is long.
func _step_loose(i: int, place: Vector2, t: float, near: Array[Dictionary]) -> Vector2:
	var at := own[i]
	var was := _was[i]
	if t <= 0.0:  # (asked for again within a frame, the body's lead on its way already: he is where he was, and what his place has moved is still to come to him)
		if was == Vector2.INF:
			_was[i] = place
		return at
	var carried := place - was if was != Vector2.INF else Vector2.ZERO
	_was[i] = place
	var open := near.is_empty()
	var turns := _turns[i]
	var pace := STEP_PACE
	var most := maxf(go_pace, STEP_PACE)
	if turns != 0:
		if _now < _start[i] and (open or hazards.open_at(at, WarHazards.KEEP_PAST, near)):
			on_way[i] = 0
			return at  # (he waits for his moment; a hole that opens at his feet sends him off at once)
		pace = maxf(_paces[i], _needs[i])
		most = minf(maxf(most, _needs[i] + carried.length() / t), TURN_RUN)
	var to := at + carried
	to += (place - to).limit_length(pace * t)
	to = at + (to - at).limit_length(most * t)  # (over the ground never faster than a fighter who closes a gap in his squad: a faster man would be drawn sliding; one whose place runs ahead of that catches up when it stops)
	var aim := place
	if not open:
		aim = hazards.clear_of(place, _margin(i), near)
		if _hand[i] != 0 or not hazards.open_at(to, WarHazards.KEEP_PAST, near) or not hazards.ground_leads(at, to, aim):
			var r := hazards.step_round(at, aim, most * t, _margin(i), _hand[i], near)
			to = r[0]
			_hand[i] = int(r[1])
	if turns != 0 and field_rect.has_area() and (to.x > field_rect.end.x or to.y < field_rect.position.y or to.y > field_rect.end.y - 0.01):
		to = _on_field(to)  # (the wing of a turn by the field's edge)
	own[i] = to
	var went := to - at
	var walks := went.length() > STANDS * t
	on_way[i] = 1 if walks else 0
	if walks:
		way_of[i] = went.normalized()
		_shut[i] = 0.0
	elif not open and to.distance_to(aim) > 0.3:
		_shut[i] += t
	if turns == 1 and not open and ((not walks and aim != place) or _now - _start[i] > turn_time):
		turns = 0
		_turns[i] = 0  # (his place lies in a hole, or behind one: he stands as near to it as he can get, or is still going to and fro at its edge when he should be there, and nobody waits for him any longer; one whose way is open may stand for a step, his place coming toward him)
	if aim == place and to.distance_to(place) <= IN_PLACE and (turns == 0 or at.distance_to(place) <= TURN_RUN * t):  # (the last bit of a turn is walked too)
		_tie(i)
		state[i] = State.IN_RANK
		_stepping -= 1
		return place
	return to


func _bounds_now() -> void:
	_bounds_stale = false
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var any := false
	_veiled = 0
	for i in pos.size():
		var s := state[i]
		if s == State.DEAD or s == State.GONE:  # (the place of one who is out counts: what reaches for it is reaching into the block)
			continue
		var v := pos[i]
		if v.x < veil_x:
			_veiled += 1 if s != State.OUT else 0
			continue
		lo = lo.min(v)
		hi = hi.max(v)
		any = true
	_bounds = Rect2(lo, hi - lo) if any else Rect2()
	_any_shown = any


## Whether nobody stands behind the veil or less than `by` before it (a body that has come on over the map's edge keeps its veil for the whole battle, and is past it for nearly all of that).
func past_veil(by: float) -> bool:
	if veil_x == -INF:
		return true
	refresh()
	return _veiled == 0 and (not _any_shown or _bounds.position.x - veil_x >= by)


## The world AABB of the living and of the places kept for those who are out (an empty Rect2 when none): what a power's query tests before it looks at a single rank.
func bounds() -> Rect2:
	refresh()
	return _bounds


## The living ranks whose point is inside `r` (a world Rect2), in index order.
func in_rect(r: Rect2) -> PackedInt32Array:
	var out := PackedInt32Array()
	refresh()
	if _alive == 0 or not _any_shown or not _bounds.intersects(r, true):
		return out
	for i in pos.size():
		if r.has_point(pos[i]) and shown(i):
			out.append(i)
	return out


## The living ranks within `r` of `at`, in index order.
func in_radius(at: Vector2, r: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	refresh()
	if _alive == 0 or not _any_shown or not _bounds.grow(r).has_point(at):
		return out
	var r2 := r * r
	for i in pos.size():
		if pos[i].distance_squared_to(at) <= r2 and shown(i):  # (the cheap one first: hardly anyone is so near)
			out.append(i)
	return out


## The living rank nearest `at` within `reach` (-1 for none; the lower index wins a tie).
func nearest(at: Vector2, reach: float) -> int:
	refresh()
	if _alive == 0 or not _any_shown or not _bounds.grow(reach).has_point(at):
		return -1
	var best := -1
	var best_d := reach * reach
	for i in pos.size():
		var d := pos[i].distance_squared_to(at)
		if d <= best_d and (best < 0 or d < best_d) and shown(i):
			best_d = d
			best = i
	return best


## Crusade War 4 (A4): the living ranks walk from where they stood (`was`, their world points before their places changed: a new shape, a block let go) to their new places, instead of being set down there.
## `dirs` gives the way rank i's row faces now (WarRankLayer.place_dir). A man out of the ranks or away on the god's word is left as he is.
func walk_from(was: PackedVector2Array, dirs: Callable) -> void:
	if was.size() != slot.size() or _free:
		return
	_stale = true
	refresh()  # (the places as they are now, with no limit: see WarSquad.walk_from)
	var moved := false
	for i in slot.size():
		var s := state[i]
		if s != State.IN_RANK and s != State.STEPPING:
			continue
		if loose[i] == 1:
			own[i] = was[i]  # (he is on his own feet already and goes on from where he is)
			continue
		var off := was[i] - pos[i]
		if off.length_squared() < 0.0001:
			continue
		var d: Vector2 = dirs.call(i)
		if s == State.STEPPING:
			state[i] = State.IN_RANK
			_stepping -= 1
		cur[i] = local[i] + Vector2(off.dot(Vector2(-d.y, d.x)), -off.dot(d))
		_begin_step(i)
		moved = true
	if moved:
		_touch()
	_placed_lead = Vector2.INF
	for i in slot.size():
		pos[i] = was[i]  # (they stand where they stood: from here they walk)


## Crusade War 4 (A4): the ranks `list` of `other` (a column that has come up behind this block) are this store's from now on, holding the places `places` (template indices, one each, free ones): each keeps
## his health and walk phase and stands where he stood (`at`, his world point now, in this store's frame for `lead` and `facing`), from where he walks to his place once the places are laid (set_locals). A man
## who is out keeps his place out. `other` lets them go (GONE there: nobody died). Their new indices, in `list`'s order.
func adopt_rows(other: WarRanks, list: PackedInt32Array, places: PackedInt32Array, at: PackedVector2Array, lead: Vector2, facing_: Vector2) -> PackedInt32Array:
	var out := PackedInt32Array()
	var n0 := slot.size()
	var n := n0 + list.size()
	for arr in [slot, local, cur, from_local, pos, hp, phase, look, state, until, step_len, loose, own, way_of, on_way, _was, _hand, _shut, _turns, _start, _needs]:  # (with I1's walk round the holes: every per-rank store grows, zeros as setup() leaves them)
		arr.resize(n)
	_know_paces()
	for j in list.size():
		var i := list[j]
		var k := n0 + j
		out.append(k)
		slot[k] = first_slot + places[j]
		cur[k] = _to_frame(at[j], lead, facing_)
		local[k] = cur[k]
		from_local[k] = cur[k]
		pos[k] = at[j]
		hp[k] = other.hp[i]
		phase[k] = other.phase[i]
		look[k] = other.look[i]
		until[k] = 0.0
		step_len[k] = STEP_TIME
		if other.hp[i] < hp_full:
			_wounded += 1
			lame = lame or other.hp[i] <= hp_full * 0.5
		if other.state[i] == State.OUT:
			state[k] = State.OUT
			_out += 1
			other.give_up(i)
		else:
			state[k] = State.IN_RANK
			_alive += 1
			other.kill(i, State.GONE)
	_lead = lead
	_facing = facing_
	_gap = true
	_touch()
	return out
