class_name WarBattleLine
extends RefCounted
const BPFwar_battle_line := preload("res://src/core/bench_prof.gd")
## The battle line's judgement (Crusade War 4 round 2, spec 7): where each of our three companies should stand now and what it is doing, from plain facts.
## Pure: no node, no director, no RNG. The director feeds `look` the bodies (the dead, the broken and the engines' crews left out) and each company's
## `alive` and `broken`, and orders the squads to `at`, facing `face`. `at` is the middle of the company's front row; it moves at a walk.
##
## Along the line, u is across it (+ is our left, WarDeploy.side_of(facing)) and v is toward the foe, both from the first company's home; the homes are level.

enum State { STAND, MEET, FIGHT, TURN_IN, BACK }

## The companies' shape.
const ROWS := 3
const COMPANY_MIN := 6
## The line steps out to a body within MEET_AT of its front, at most STEP_MAX from home, and goes home BACK_AFTER seconds after the last one.
const MEET_AT := 7.0
const STEP_MAX := 2.6
const BACK_AFTER := 3.0
## An outer company with nobody within FREE_AT for TURN_AFTER seconds turns in, at most TURN_MAX from home; SIDE_SLIDE (P2) is how far toward our line
## it may slide along the body's side to come within that.
const FREE_AT := 5.0
const TURN_AFTER := 3.0
const TURN_MAX := 7.0
const SIDE_SLIDE := 0.45
## A company does not turn in when the ground would stop it farther than this from its place beside the body.
const SHORT_MOST := 0.5
## The engines' lane (Task 9) and the gap a waiting body of Halcyon's keeps (Task 8).
const LANE_HALF := 1.6
const LANE_OPEN := 4.0
const LANE_SHUT := 1.0
const WAIT_GAP := 1.5

## CrusadeDirector.CONTACT_GAP and DummyEnemy.WALK_SPEED, held here so the judgement needs neither.
const CONTACT_GAP := 0.9
const WALK := 0.6
## A body at the contact gap, give or take this, is touched.
const TOUCH_SLACK := 0.15
## A turned company whose body has drifted past TURN_MAX holds its place while the body's side is within this of its front.
const KEEP_GAP := 1.5
## The neighbour's touch is remembered this long, so a body whose front row falls and is filled again does not start the turn's count again (Task 10: 3, was 1. At the Capital the touch was lost for 1 to 2.5 s
## at a time, and an outer company stood beside the fight for half a minute).
const TOUCH_KEEP := 3.0
## A company walking back that has not moved for this long (a crack across its way) is given its slot, and a line that walks home and has been held for this long goes on: the men find their own way round.
const STUCK_AFTER := 2.0
## A company that was called back from its turn turns in again only once every other body is this much farther off, and its own target this much farther before the line, than the first time: a body that
## wavers across the limit does not send it back and forth. Forgotten once the line has stood at home with nobody near for CALM_AFTER seconds.
const TURN_SLACK := 1.5
const CALM_AFTER := 10.0
## A body's span along the line is that of its men within this of its nearest: a deep block that swings about its lead (a host of 300 is 15 deep) lies before what its front rows face, not where its rear is.
const FRONT_DEEP := 2.5
## Half the gap between two companies (WarFormation.BLOCK_GAP_X): a body on a seam lies before both by this much more.
const SEAM := 0.225


class Company:
	extends RefCounted
	var name := ""
	var home := Vector2.ZERO
	var half := 0.0
	var state: int = State.STAND
	var at := Vector2.ZERO
	var face := Vector2.ZERO
	## Where its men lead now: the director writes it, for the count; the judgement does not read it.
	var lead := Vector2.ZERO
	var alive := 0
	var broken := false
	var touching := false
	## Seconds it has had nobody before it while the company beside it fought.
	var free_for := 0.0


## `(from, to, half) -> Vector2`, the farthest safe point from `from` toward `to` for a company of half width `half`. Not set: `to`.
var ground: Callable
## `(from, to, half) -> bool`: whether what stops such a company there is a fire. It burns out, so whoever walks home waits for it and does not go on. Not set: never.
var burning: Callable
## `(company, at, face) -> bool`: whether an engine of Halcyon's comes along where the company would stand turned in. Then it does not turn in until that has gone by. Not set: never.
var barred: Callable
var _facing := Vector2(-1.0, 0.0)
var _side := Vector2(0.0, 1.0)
var _origin := Vector2.ZERO
var _companies: Array[Company] = []
## Per company, by its index: the id of the body it is turned on (0 or more; -1: in line), and whether it is walking back to its place.
var _turned_on := PackedInt32Array()
var _returning: Array[bool] = []
## Per company: whether a living body called it back from its turn since the line last stood quiet at home (TURN_SLACK, CALM_AFTER).
var _called_back: Array[bool] = []
## Per company: seconds since it last touched, and seconds it has stood still while walking back.
var _untouched := PackedFloat32Array()
var _stuck := PackedFloat32Array()
var _out := 0.0
var _quiet := 0.0
## The bodies of the last look and how each of them measured then (ends() is asked about the same ones in the same look).
var _measured_of: Array[Dictionary] = []
var _measured: Array[Dictionary] = []
var _going_home := false
## Seconds the line has been held on its way home.
var _held_for := 0.0


## The companies of `spears` spears and `vets` veterans, ROWS deep: {"name", "files", "spears", "vets", "y"}, left, centre, right; `y` is the company's middle along WarDeploy.side_of(facing) from the line's own
## middle. The veterans are the front of the centre, which is as wide as they need. The two outer companies are full; the centre's last row takes what is short. Too few men for three companies of COMPANY_MIN are
## one, the centre.
static func companies(spears: int, vets: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var men := maxi(spears, 0) + maxi(vets, 0)
	if men <= 0:
		return out
	var files := ceili(float(men) / float(ROWS))
	var mid := maxi(roundi(float(files) / 3.0), ceili(float(maxi(vets, 0)) / float(ROWS)))
	var right := (files - mid) / 2
	var left := files - mid - right
	var left_men := mini(left * ROWS, spears)
	var right_men := mini(right * ROWS, spears - left_men)
	if men < 3 * COMPANY_MIN or mini(left_men, right_men) < COMPANY_MIN:
		out.append({"name": "centre", "files": files, "spears": maxi(spears, 0), "vets": maxi(vets, 0), "y": 0.0})
		return out
	var gap := WarFormation.BLOCK_GAP_X
	out.append({"name": "left", "files": left, "spears": left_men, "vets": 0, "y": float(mid + left) * 0.5 * gap})
	out.append({"name": "centre", "files": mid, "spears": spears - left_men - right_men, "vets": maxi(vets, 0), "y": 0.0})
	out.append({"name": "right", "files": right, "spears": right_men, "vets": 0, "y": -float(mid + right) * 0.5 * gap})
	return out


## Half the width of a company of `files` files: from its middle to its outermost man.
static func half_of(files: int) -> float:
	return float(maxi(files, 1) - 1) * 0.5 * WarFormation.BLOCK_GAP_X


func setup(facing: Vector2, companies: Array[Company]) -> WarBattleLine:
	_facing = facing.normalized()
	_side = WarDeploy.side_of(_facing)
	_companies = companies
	_origin = companies[0].home if not companies.is_empty() else Vector2.ZERO
	_turned_on.resize(companies.size())
	_turned_on.fill(-1)
	_returning.resize(companies.size())
	_returning.fill(false)
	_called_back.resize(companies.size())
	_called_back.fill(false)
	_untouched.resize(companies.size())
	_untouched.fill(INF)
	_stuck.resize(companies.size())
	_stuck.fill(0.0)
	for c in companies:
		c.at = c.home
		c.face = _facing
		c.state = State.STAND
	return self


## How far the line stands before home now.
func out() -> float:
	return _out


## Whether company `i` (its place in setup's list) stands in the line: not turned in, not on its way back.
func in_line(i: int) -> bool:
	return _turned_on[i] < 0 and not _returning[i]


## Where a turned company stands beside `body`: facing its near side a contact's gap off it, the inner end level with the body's front row.
## {"at", "face"}, or empty when that lies more than TURN_MAX from home, or the body's front row lies that far before or behind home.
static func side_pose(c: Company, body: Dictionary, facing: Vector2) -> Dictionary:
	var side := WarDeploy.side_of(facing)
	var m := _measure(body, c.home, facing)
	if m.is_empty() or absf(float(m.near)) > TURN_MAX:
		return {}
	var sgn := 1.0 if float(m.lo) + float(m.hi) <= 0.0 else -1.0  # +1: the company is on the body's left
	var u := (float(m.hi) if sgn > 0.0 else float(m.lo)) + sgn * CONTACT_GAP
	var v := float(m.near) + c.half
	if Vector2(u, v).length() > TURN_MAX:
		if absf(u) > TURN_MAX:
			return {}
		var most := sqrt(TURN_MAX * TURN_MAX - u * u)
		if v - most > SIDE_SLIDE or v < -most:  # the slide is toward our line only
			return {}
		v = most
	return {"at": c.home + side * u + facing * v, "face": -side * sgn}


## One look, `dt` seconds after the last: sets every company's `state`, `at` and `face`. Returns what began: {"kind": "out" | "turn" | "back",
## "company"}; `company` is the turning company's name, and "" for the whole line's step out and walk home.
func look(dt: float, bodies: Array[Dictionary]) -> Array[Dictionary]:
	var t__ := BPFwar_battle_line.begin()
	var r__: Array[Dictionary] = look__war_battle_line(dt, bodies)
	BPFwar_battle_line.add(&"f:war_battle_line.look", t__)
	BPFwar_battle_line.count(&"nf:war_battle_line.look")
	return r__


func look__war_battle_line(dt: float, bodies: Array[Dictionary]) -> Array[Dictionary]:
	_measured_of = []
	_measured.clear()
	var events: Array[Dictionary] = []
	var live: Array[int] = []
	for i in _companies.size():
		var c := _companies[i]
		c.touching = false
		if c.broken or c.alive <= 0:
			_skip(i)
		else:
			live.append(i)
	if live.is_empty():
		_out = 0.0
		return events
	var seen: Array[Dictionary] = []
	_measured_of = bodies
	for b in bodies:
		var m := _measure(b, _origin, _facing)
		_measured.append(m)
		if not m.is_empty():
			seen.append(m)
	var near := _step(dt, live, seen, events)
	if _out <= 0.0 and _quiet >= CALM_AFTER:
		_called_back.fill(false)
	for i in live:
		_move(i, dt, seen)
	for i in live:
		_touch(i, seen)
		_untouched[i] = 0.0 if _companies[i].touching else _untouched[i] + dt
	for i in live:
		_turn(i, dt, live, seen, events)
	for i in live:
		var c := _companies[i]
		if _turned_on[i] >= 0:
			c.state = State.TURN_IN
		elif c.touching:
			c.state = State.FIGHT
		elif near:
			c.state = State.MEET
		elif _returning[i] or (_out > 0.0 and _quiet >= BACK_AFTER):
			c.state = State.BACK
		else:
			c.state = State.MEET if _out > 0.0 else State.STAND
	return events


## The line's one distance. Answers whether a body before the line is within MEET_AT of its front.
func _step(dt: float, live: Array[int], seen: Array[Dictionary], events: Array[Dictionary]) -> bool:
	var t__ := BPFwar_battle_line.begin()
	var r__: bool = _step__war_battle_line(dt, live, seen, events)
	BPFwar_battle_line.add(&"f:war_battle_line._step", t__)
	BPFwar_battle_line.count(&"nf:war_battle_line._step")
	return r__


func _step__war_battle_line(dt: float, live: Array[int], seen: Array[Dictionary], events: Array[Dictionary]) -> bool:
	var lo := INF
	var hi := -INF
	for i in live:
		var c := _companies[i]
		var u := (c.home - _origin).dot(_side)
		lo = minf(lo, u - c.half)
		hi = maxf(hi, u + c.half)
	var near := false
	var touch_at := INF
	for m in seen:
		if minf(float(m.hi), hi) - maxf(float(m.lo), lo) < 0.0 or float(m.lead) <= _out - CONTACT_GAP:
			continue
		if float(m.near) - _out <= MEET_AT:
			near = true
			touch_at = minf(touch_at, float(m.near) - CONTACT_GAP)
	var was := _out
	if near:
		_quiet = 0.0
		var want := clampf(touch_at, 0.0, STEP_MAX)
		if want > _out:
			_out = minf(want, _out + WALK * dt)
	else:
		_quiet += dt
		if _quiet >= BACK_AFTER:
			_out = maxf(0.0, _out - WALK * dt)
	# the ground holds them all to what the worst-placed company may walk
	var held := _out
	var shut := 0.0  # (as far as they can walk home, when something lies behind one of them)
	for i in live:
		if _turned_on[i] < 0:
			var c := _companies[i]
			var free := _way(c, 0.0, maxf(was, _out))
			if free < was and _way(c, was, free) > free + 0.001:  # (behind it: it stands out there, and does not go back for what it has passed)
				held = minf(held, maxf(was, _way(c, was, _out)))
				shut = maxf(shut, _way(c, was, minf(_out, was)))
			else:
				held = minf(held, free)
	if _out < was and shut > held:
		var waits := false
		for i in live:
			waits = waits or (_turned_on[i] < 0 and _burns(_companies[i].home + _facing * was, _companies[i].home + _facing * _out, _companies[i].half))
		_held_for = _held_for + dt if shut > was - 0.001 and not waits else 0.0
		if _held_for < STUCK_AFTER:
			held = shut
	else:
		_held_for = 0.0
	_out = held
	if was <= 0.0 and _out > 0.0:
		events.append({"kind": "out", "company": ""})
	if near:
		_going_home = false
	elif _quiet >= BACK_AFTER and was > 0.0 and not _going_home:
		_going_home = true
		events.append({"kind": "back", "company": ""})
	return near


## Company `i`'s place: beside the body it turned on, walking back, or in the line.
func _move(i: int, dt: float, seen: Array[Dictionary]) -> void:
	var t__ := BPFwar_battle_line.begin()
	_move__war_battle_line(i, dt, seen)
	BPFwar_battle_line.add(&"f:war_battle_line._move", t__)
	BPFwar_battle_line.count(&"nf:war_battle_line._move")


func _move__war_battle_line(i: int, dt: float, seen: Array[Dictionary]) -> void:
	var c := _companies[i]
	if _turned_on[i] >= 0:
		var target := _find(seen, _turned_on[i])
		# gone, gone past the line, or somebody else at its home front: it lets go
		if not target.is_empty() and float(target.lead) > _out - CONTACT_GAP and not _threatened(c, seen, _turned_on[i], MEET_AT):
			var pose := side_pose(c, target.body, _facing)
			if pose.is_empty():
				if _gap_ahead(c, target.body) <= KEEP_GAP:
					return
			elif (pose.face as Vector2).dot(c.face) > 0.0:  # the side chosen when it turned
				c.at = c.at.move_toward(_safe(c.at, pose.at, c.half), WALK * dt)
				return
		if not target.is_empty():
			_called_back[i] = true
		_turned_on[i] = -1
		_returning[i] = true
		_stuck[i] = 0.0
		c.face = _facing
	var slot := c.home + _facing * _out
	if not _returning[i]:
		c.at = slot
		return
	var next := c.at.move_toward(_safe(c.at, slot, c.half), WALK * dt)
	_stuck[i] = _stuck[i] + dt if next.distance_to(c.at) < 0.001 and not _burns(c.at, slot, c.half) else 0.0
	c.at = next
	if c.at.distance_to(slot) < 0.01 or _stuck[i] >= STUCK_AFTER:
		c.at = slot
		_returning[i] = false
		_stuck[i] = 0.0


func _touch(i: int, seen: Array[Dictionary]) -> void:
	var t__ := BPFwar_battle_line.begin()
	_touch__war_battle_line(i, seen)
	BPFwar_battle_line.add(&"f:war_battle_line._touch", t__)
	BPFwar_battle_line.count(&"nf:war_battle_line._touch")


func _touch__war_battle_line(i: int, seen: Array[Dictionary]) -> void:
	var c := _companies[i]
	if _turned_on[i] >= 0:
		var target := _find(seen, _turned_on[i])
		c.touching = not target.is_empty() and _gap_ahead(c, target.body) <= CONTACT_GAP + TOUCH_SLACK
		return
	var front := (c.at - _origin).dot(_facing)
	for m in seen:
		if _before(m, (c.at - _origin).dot(_side), c.half, front, CONTACT_GAP + TOUCH_SLACK):
			c.touching = true
			return


## An outer company with nothing before it, beside one that fights, turns in on that body's side.
func _turn(i: int, dt: float, live: Array[int], seen: Array[Dictionary], events: Array[Dictionary]) -> void:
	var t__ := BPFwar_battle_line.begin()
	_turn__war_battle_line(i, dt, live, seen, events)
	BPFwar_battle_line.add(&"f:war_battle_line._turn", t__)
	BPFwar_battle_line.count(&"nf:war_battle_line._turn")


func _turn__war_battle_line(i: int, dt: float, live: Array[int], seen: Array[Dictionary], events: Array[Dictionary]) -> void:
	var c := _companies[i]
	var beside := _beside(i, live)
	var front := (c.at - _origin).dot(_facing)
	var free := c.name != "centre" and _turned_on[i] < 0 and not _returning[i] and beside != null and _untouched[_companies.find(beside)] <= TOUCH_KEEP
	if free:
		var u := (c.at - _origin).dot(_side)
		for m in seen:
			if _before(m, u, c.half, front, FREE_AT):
				free = false
				break
	c.free_for = c.free_for + dt if free else 0.0
	if c.free_for < TURN_AFTER - 0.001:
		return
	# the body the company beside it touches that reaches nearest to this one
	var toward := signf((c.home - beside.home).dot(_side))
	var beside_front := (beside.at - _origin).dot(_facing)
	var best := -INF
	var target := {}
	for m in seen:
		if _before(m, (beside.at - _origin).dot(_side), beside.half, beside_front, CONTACT_GAP + TOUCH_SLACK):
			var reach := float(m.hi) if toward > 0.0 else -float(m.lo)
			if reach > best:
				best = reach
				target = m
	if target.is_empty():
		return
	var pose := side_pose(c, target.body, _facing)
	if pose.is_empty() or (pose.face as Vector2).dot(_side) * toward >= 0.0:
		return  # too far, or the body is not between it and the company beside it
	# nobody else may reach its side before it is done
	var reach_in := maxf(MEET_AT, c.at.distance_to(pose.at) + CONTACT_GAP)
	if _called_back[i]:
		reach_in += TURN_SLACK
		if float(target.lead) < _out - CONTACT_GAP + TURN_SLACK:
			return
	if _threatened(c, seen, int(target.body.id), reach_in) or barred.is_valid() and bool(barred.call(c, pose.at, pose.face)):
		return
	# nor does it set out when the ground stops it short of that side
	c.face = pose.face
	if _safe(c.at, pose.at, c.half).distance_to(pose.at) > SHORT_MOST:
		c.face = _facing
		return
	_turned_on[i] = int(target.body.id)
	c.free_for = 0.0
	events.append({"kind": "turn", "company": c.name})


## The company beside company `i`: the centre, or without one the other in line.
func _beside(i: int, live: Array[int]) -> Company:
	var other: Company = null
	for k in live:
		if k == i or _turned_on[k] >= 0:
			continue
		if _companies[k].name == "centre":
			return _companies[k]
		other = _companies[k]
	return other


## Whether a body other than `except` stands within `reach` of `c`'s home front.
func _threatened(c: Company, seen: Array[Dictionary], except: int, reach: float) -> bool:
	var u := (c.home - _origin).dot(_side)
	for m in seen:
		if int(m.body.id) != except and _before(m, u, c.half, 0.0, reach):
			return true
	return false


## A broken or empty company: nobody waits for it, and a rallied one walks from home to its place.
func _skip(i: int) -> void:
	var c := _companies[i]
	c.state = State.STAND
	c.at = c.home
	c.face = _facing
	c.free_for = 0.0
	_turned_on[i] = -1
	_returning[i] = true
	_untouched[i] = INF
	_stuck[i] = 0.0


func _safe(from: Vector2, to: Vector2, half: float) -> Vector2:
	return ground.call(from, to, half) if ground.is_valid() else to


## How far before its home company `c` gets that walks straight from `from` before it to `to`.
func _way(c: Company, from: float, to: float) -> float:
	return maxf((_safe(c.home + _facing * from, c.home + _facing * to, c.half) - c.home).dot(_facing), 0.0)


func _burns(from: Vector2, to: Vector2, half: float) -> bool:
	return burning.is_valid() and bool(burning.call(from, to, half))


## P1: the body covers a third of a company's width (its middle at `u`, its front at `front`), or at least half of its own width lies before the company
## (a narrow body, or one on a seam); its lead is before that front, and it is within `gap` of it.
static func _before(m: Dictionary, u: float, half: float, front: float, gap: float) -> bool:
	var covered := minf(float(m.hi), u + half) - maxf(float(m.lo), u - half)
	var across := minf(float(m.hi), u + half + SEAM) - maxf(float(m.lo), u - half - SEAM)
	var lies := covered >= half * 2.0 / 3.0 or across >= (float(m.hi) - float(m.lo)) * 0.5 - 0.001
	return lies and float(m.lead) > front - CONTACT_GAP and float(m.near) - front <= gap


## `body` on the line's axes from `origin`: the span "lo".."hi" of its front (FRONT_DEEP) across, its nearest man "near" and its "lead" toward the foe. Empty with no man.
static func _measure(body: Dictionary, origin: Vector2, facing: Vector2) -> Dictionary:
	var t__ := BPFwar_battle_line.begin()
	var r__: Dictionary = _measure__war_battle_line(body, origin, facing)
	BPFwar_battle_line.add(&"f:war_battle_line._measure", t__)
	BPFwar_battle_line.count(&"nf:war_battle_line._measure")
	return r__


static func _measure__war_battle_line(body: Dictionary, origin: Vector2, facing: Vector2) -> Dictionary:
	var pts: PackedVector2Array = body.pts
	if pts.is_empty():
		return {}
	var side := WarDeploy.side_of(facing)
	var lo := INF
	var hi := -INF
	var near := INF
	for p in pts:
		near = minf(near, (p - origin).dot(facing))
	for p in pts:
		if (p - origin).dot(facing) > near + FRONT_DEEP:
			continue
		var u := (p - origin).dot(side)
		lo = minf(lo, u)
		hi = maxf(hi, u)
	return {"body": body, "lo": lo, "hi": hi, "near": near, "lead": (Vector2(body.lead) - origin).dot(facing)}


static func _find(seen: Array[Dictionary], id: int) -> Dictionary:
	for m in seen:
		if int(m.body.id) == id:
			return m
	return {}


## How far `body` is before a turned company's front, along the way it faces: of its men within the company's own span and in front of it (a man a
## contact gap into the front row still counts). INF with nobody there.
static func _gap_ahead(c: Company, body: Dictionary) -> float:
	var along := Vector2(-c.face.y, c.face.x)
	var gap := INF
	for p: Vector2 in body.pts:
		var ahead := (p - c.at).dot(c.face)
		if absf((p - c.at).dot(along)) <= c.half + TOUCH_SLACK and ahead >= -CONTACT_GAP:
			gap = minf(gap, ahead)
	return gap


# --- pure answers the director connects: the reserve (Task 7), Halcyon's place on our front (Task 8), the engines' lane (Task 9) -------

## The director sets this meta on each Company: its men at the start (the worn are reckoned by their share of it). Not set: never worn.
const FULL_META := &"full"
## A company in contact with less than this share of its men is worn.
const WORN_SHARE := 0.7
## A body beside or behind the line this far from the nearest company is let be.
const END_AWAY := 9.0
## A half at a body stays at it until it is this far off: the line's own step out does not call the half home and send it again.
const END_AWAY_KEEP := END_AWAY + STEP_MAX
## The share of a body's width that must be free of others to take a stretch of our front, and the least half width reckoned with.
const FRONT_FREE := 0.7
const FRONT_MIN_HW := 0.25


## Where the reserve's halves go now. `ends`: bodies beside or behind the line {"id", "at", "s"} (+1 our left, -1 our right), the broken left out.
## `halves`: {"i" (0 the left post's, 1 the right's), "alive", "busy"}. The answer is every errand that stands at this look, {"i", "to", "why",
## "busy"}: the director sends that half `to`, keeps "busy" in its `busy`, and sends a half that is not named to its post with "" in it.
static func reserve_calls(companies: Array[Company], ends: Array[Dictionary], halves: Array[Dictionary]) -> Array[Dictionary]:
	var t__ := BPFwar_battle_line.begin()
	var r__: Array[Dictionary] = reserve_calls__war_battle_line(companies, ends, halves)
	BPFwar_battle_line.add(&"f:war_battle_line.reserve_calls", t__)
	BPFwar_battle_line.count(&"nf:war_battle_line.reserve_calls")
	return r__


static func reserve_calls__war_battle_line(companies: Array[Company], ends: Array[Dictionary], halves: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var sides: Array[int] = []  # the side of each errand in `out`
	var urgent: Array[Dictionary] = []  # the broken, then the bodies at the ends
	var step := _line_step(companies)
	for name in ["centre", "left", "right"]:
		for c in companies:
			if c.name == name and (c.broken or c.alive <= 0):
				urgent.append({"busy": "broke:" + name, "why": "broke", "to": c.home + step, "s": _side_named(name)})
	for e in ends:
		var kept := halves.any(func(h: Dictionary) -> bool: return String(h.busy) == "end:%d" % int(e.id))
		for c in companies:
			if (e.at as Vector2).distance_to(c.at) < (END_AWAY_KEEP if kept else END_AWAY):
				urgent.append({"busy": "end:%d" % int(e.id), "why": "end", "to": e.at, "s": int(signf(float(e.s)))})
				break
	urgent = _own_side_first(urgent, halves)
	# an errand under way stays with its half
	for need in urgent:
		for h in halves:
			if int(h.alive) > 0 and String(h.busy) == String(need.busy) and not _sent(out, int(h.i)):
				_send(out, sides, int(h.i), need)
				break
	# both go only when both sides call
	var limit := 2 if urgent.any(func(n: Dictionary) -> bool: return int(n.s) > 0) and urgent.any(func(n: Dictionary) -> bool: return int(n.s) < 0) else 1
	for need in urgent:
		if out.size() >= limit:
			break
		if out.any(func(x: Dictionary) -> bool: return String(x.busy) == String(need.busy)):
			continue
		if not sides.is_empty() and sides[0] != 0 and int(need.s) != -sides[0]:
			continue  # the second half is for the other side
		var side := int(need.s)
		if side == 0 and limit == 2:
			# the centre takes the half the next side call does not want
			for other in urgent:
				if int(other.s) != 0:
					side = -int(other.s)
					break
		var i := _free_half(halves, out, side)
		if i >= 0:
			_send(out, sides, i, need)
	# the worn get a half only while nothing more urgent has one
	if out.is_empty():
		_worn_call(companies, halves, out, sides)
	return out


## `urgent` in the order the last half takes it: of the calls of one kind the centre's and those on its own side first. With both halves alive, as it is.
static func _own_side_first(urgent: Array[Dictionary], halves: Array[Dictionary]) -> Array[Dictionary]:
	var living := halves.filter(func(h: Dictionary) -> bool: return int(h.alive) > 0)
	if living.size() != 1:
		return urgent
	var far := -1 if int(living[0].i) == 0 else 1
	var out: Array[Dictionary] = []
	for why in ["broke", "end"]:
		for across in [false, true]:
			for need in urgent:
				if String(need.why) == why and (int(need.s) == far) == across:
					out.append(need)
	return out


static func _worn_call(companies: Array[Company], halves: Array[Dictionary], out: Array[Dictionary], sides: Array[int]) -> void:
	for h in halves:
		for c in companies:
			# kept while it is in contact: one look without a touch does not end it
			var contact := c.touching or c.state == State.FIGHT or c.state == State.MEET or c.state == State.TURN_IN
			if int(h.alive) > 0 and String(h.busy) == "worn:" + c.name and not c.broken and c.alive > 0 and contact:
				_send(out, sides, int(h.i), _worn(c))
				return
	var worst: Company = null
	var share := WORN_SHARE
	for c in companies:
		if c.broken or c.alive <= 0 or not c.touching:
			continue
		var mine := float(c.alive) / float(maxi(int(c.get_meta(FULL_META, c.alive)), 1))
		if mine < share:
			share = mine
			worst = c
	if worst == null:
		return
	var i := _free_half(halves, out, _side_named(worst.name))
	if i >= 0:
		_send(out, sides, i, _worn(worst))


static func _worn(c: Company) -> Dictionary:
	return {"busy": "worn:" + c.name, "why": "worn", "to": c.at, "s": _side_named(c.name)}


static func _send(out: Array[Dictionary], sides: Array[int], i: int, need: Dictionary) -> void:
	out.append({"i": i, "to": need.to, "why": need.why, "busy": need.busy})
	sides.append(int(need.s))


static func _sent(out: Array[Dictionary], i: int) -> bool:
	return out.any(func(x: Dictionary) -> bool: return int(x.i) == i)


## The half for a call on side `s`: the one on that side, else the other. -1 with none free and alive.
static func _free_half(halves: Array[Dictionary], out: Array[Dictionary], s: int) -> int:
	var near := 1 if s < 0 else 0
	for i in [near, 1 - near]:
		for h in halves:
			if int(h.i) == i and int(h.alive) > 0 and not _sent(out, i):
				return i
	return -1


static func _side_named(name: String) -> int:
	return 1 if name == "left" else (-1 if name == "right" else 0)


## How far the line stands before home, read from a company in line.
static func _line_step(companies: Array[Company]) -> Vector2:
	for c in companies:
		if not c.broken and c.alive > 0 and c.state != State.TURN_IN:
			return c.face * (c.at - c.home).dot(c.face)
	return Vector2.ZERO


## The place nearest `want` along our front (`lo`..`hi`) where a body of half width `hw` has at least FRONT_FREE of its width on the front and free of
## the spans in `taken` (x to y). Of two as near, the one further to our left. INF when there is none.
static func free_front(lo: float, hi: float, taken: Array[Vector2], hw: float, want: float) -> float:
	var half := maxf(hw, FRONT_MIN_HW)
	var open := _open_spans(lo, hi, taken)
	var need := FRONT_FREE * 2.0 * half - 0.000001
	# how much is free changes in a straight line between these places
	var marks := PackedFloat64Array([want])
	for s in open:
		marks.append_array(PackedFloat64Array([s.x - half, s.x + half, s.y - half, s.y + half]))
	marks.sort()
	var best := INF
	var best_off := INF
	var last := 0.0
	var last_free := -1.0
	for k in marks.size():
		var u := marks[k]
		var free := _free_of(open, u, half)
		var found: Array[float] = []
		if free >= need:
			found.append(u)
		if last_free >= 0.0 and (free >= need) != (last_free >= need):
			found.append(lerpf(last, u, (FRONT_FREE * 2.0 * half - last_free) / (free - last_free)))
		for x in found:
			var off := absf(x - want)
			if off < best_off - 0.0001 or (off < best_off + 0.0001 and x > best):
				best = x
				best_off = off
		last = u
		last_free = free
	return best


## The stretches of `lo`..`hi` that nobody holds.
static func _open_spans(lo: float, hi: float, taken: Array[Vector2]) -> Array[Vector2]:
	var held: Array[Vector2] = taken.duplicate()
	held.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var open: Array[Vector2] = []
	var from := lo
	for s in held:
		if s.x > from and from < hi:
			open.append(Vector2(from, minf(s.x, hi)))
		from = maxf(from, s.y)
	if from < hi:
		open.append(Vector2(from, hi))
	return open


static func _free_of(open: Array[Vector2], u: float, half: float) -> float:
	var sum := 0.0
	for s in open:
		sum += maxf(minf(s.y, u + half) - maxf(s.x, u - half), 0.0)
	return sum


## A company's places with a lane of half width `half` opened at `x` (the squad's frame: x across, y back). A man inside the lane is mirrored at its
## nearer edge (P7) and goes `rows` rows back; `rows` is the rows of the whole company, so the veterans and the spears behind them never meet.
## `split` parts the men instead when the lane has moved since it opened: whoever stood on one side of it stays there, and nobody crosses before the engine.
static func lane_slots(offs: Array[Vector2], x: float, half: float, rows: int, split := INF) -> Array[Vector2]:
	var out: Array[Vector2] = offs.duplicate()
	for k in out.size():
		var from_middle := out[k].x - x
		var inside := half - absf(from_middle)
		if inside <= 0.0001:
			continue
		var side := 1.0 if (from_middle >= 0.0 if split == INF else out[k].x >= split) else -1.0
		out[k] = Vector2(2.0 * (x + side * half) - out[k].x, out[k].y + float(rows) * WarFormation.BLOCK_GAP_Y)
	return out


# --- the reserve on the field (Task 7): which bodies stand at our ends, and where a half stands on its errand -----------------------

## A body that has come up to our front is at an end of it while less than END_SHARE of its width lies before our line; one a half has gone to stays so until END_KEEP of it does. END_LEVEL is how far before our
## front a body that will pass our end has come up.
const END_SHARE := 0.5
const END_KEEP := 0.75
const END_LEVEL := 2.0
## A body with this many men THROUGH_BY behind our rear row has come through the line, wherever its lead stands (one with a half at it: any man).
const END_MEN := 3
const THROUGH_BY := 0.5


## Our front as it stands: across it from "lo" to "hi" (the companies that have not broken nor fallen), "mid" the middle of the whole line. Empty when none stands.
func _span() -> Dictionary:
	var lo := INF
	var hi := -INF
	var most := Vector2(INF, -INF)
	for c in _companies:
		var u := (c.home - _origin).dot(_side)
		most = Vector2(minf(most.x, u - c.half), maxf(most.y, u + c.half))
		if not c.broken and c.alive > 0:
			lo = minf(lo, u - c.half)
			hi = maxf(hi, u + c.half)
	return {} if lo > hi else {"lo": lo, "hi": hi, "mid": (most.x + most.y) * 0.5}


## Of `bodies` (as `look` takes them) those beside or behind our line, for reserve_calls: {"id", "at" (its man nearest to the middle of our front, of those the line has not before it), "s"}. `kept`: the ids of the bodies a half is at.
func ends(bodies: Array[Dictionary], kept: Array[int]) -> Array[Dictionary]:
	var t__ := BPFwar_battle_line.begin()
	var r__: Array[Dictionary] = ends__war_battle_line(bodies, kept)
	BPFwar_battle_line.add(&"f:war_battle_line.ends", t__)
	BPFwar_battle_line.count(&"nf:war_battle_line.ends")
	return r__


func ends__war_battle_line(bodies: Array[Dictionary], kept: Array[int]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var line := _span()
	if line.is_empty():
		return out
	var lo := float(line.lo) - SEAM
	var hi := float(line.hi) + SEAM
	var line_mid := _origin + _side * float(line.mid) + _facing * _out
	var known := is_same(bodies, _measured_of) and bodies.size() == _measured.size()
	for k in bodies.size():
		var b := bodies[k]
		var m := _measured[k] if known else _measure(b, _origin, _facing)
		if m.is_empty():
			continue
		if float(m.lead) > _out - CONTACT_GAP and _behind(b) < (1 if kept.has(int(b.id)) else END_MEN):
			var mid := (float(m.lo) + float(m.hi)) * 0.5
			var half := maxf((float(m.hi) - float(m.lo)) * 0.5, FRONT_MIN_HW)
			var before := (minf(mid + half, hi) - maxf(mid - half, lo)) / (half * 2.0)
			if float(m.near) > _out + END_LEVEL or before >= (END_KEEP if kept.has(int(b.id)) else END_SHARE):
				continue
		var at := _past(b, line, line_mid)
		if at != Vector2.INF:
			out.append({"id": int(b.id), "at": at, "s": int(signf((float(m.lo) + float(m.hi)) * 0.5 - float(line.mid)))})
	return out


## How many men of `body` stand behind our rear row.
func _behind(body: Dictionary) -> int:
	var n := 0
	for p: Vector2 in body.pts:
		if (p - _origin).dot(_facing) < _out - WarFormation.BLOCK_GAP_Y * float(ROWS - 1) - THROUGH_BY:
			n += 1
	return n


## Where company `c` stands in the line, or stood before it turned in: its home moved by the line's present step.
func place_in_line(c: Company) -> Vector2:
	return c.home + _facing * _out


## The man of `body` nearest to `from` of those whom the line has not before it; INF with none.
func _past(body: Dictionary, line: Dictionary, from: Vector2) -> Vector2:
	var at := Vector2.INF
	for p: Vector2 in body.pts:
		var u := (p - _origin).dot(_side)
		if u >= float(line.lo) - SEAM and u <= float(line.hi) + SEAM and (p - _origin).dot(_facing) > _out - CONTACT_GAP:
			continue
		if p.distance_squared_to(from) < at.distance_squared_to(from):
			at = p
	return at


## Where a half of the reserve of half width `hw`, posted at `post` and now at `from`, stands against `body`: {"at", "face"}; empty when the line has the whole of it. Its man nearest to the half who has passed our end and is
## still before our front is met beside that end, in the line; any other a contact's gap off him on the side of the post, facing whoever is nearest ("face" is ZERO). "beside" says which of the two it is; `beside` is
## the answer of the look before, and holds until he is a contact's gap behind the front, so a man who hovers at our front does not send the half to and fro.
func end_place(body: Dictionary, post: Vector2, from: Vector2, hw: float, beside: bool) -> Dictionary:
	var line := _span()
	var at := _past(body, line, from) if not line.is_empty() else Vector2.INF
	if at == Vector2.INF:
		return {}
	var u := (at - _origin).dot(_side)
	var v := (at - _origin).dot(_facing)
	if v > (_out - CONTACT_GAP if beside else _out):
		var s := 1.0 if u > float(line.mid) else -1.0
		var edge := (float(line.hi) if s > 0.0 else -float(line.lo)) + SEAM * 2.0 + hw
		return {"at": _origin + _side * s * maxf(edge, u * s) + _facing * minf(v - CONTACT_GAP, _out), "face": _facing, "beside": true}
	var back := post - at
	return {"at": at + (back.normalized() if back.length() > 0.01 else -_facing) * CONTACT_GAP, "face": Vector2.ZERO, "beside": false}


## `to`, the place of a company that is gone, for a half of half width `hw` posted at `post`: a contact's gap before whoever of `bodies` stands there already, no farther back than the post.
## Fewer than END_MEN have not come through: one who has slipped past the half does not pull it back.
func hole_place(to: Vector2, post: Vector2, hw: float, bodies: Array[Dictionary]) -> Vector2:
	var u := (to - _origin).dot(_side)
	var v := (to - _origin).dot(_facing)
	var least := (post - _origin).dot(_facing)
	var there := PackedFloat32Array()  # how far out they stand
	for b in bodies:
		for p: Vector2 in b.pts:
			var pv := (p - _origin).dot(_facing)
			if absf((p - _origin).dot(_side) - u) <= hw and pv > least:
				there.append(pv)
	if there.size() >= END_MEN:
		there.sort()
		v = minf(v, there[END_MEN - 1] - CONTACT_GAP)
	return _origin + _side * u + _facing * maxf(v, least)


## Where in a worn company the men of a half are needed: `gaps` are its fallen by file (from its -x end across), the files a man's gap apart, `files` of them `wide` abreast for a half. {"x" (across, from the
## company's middle), "rows" (the rows that still stand there)}. `was`: the x it was sent to last; a file's way is worth half a man, so it does not go back and forth.
static func worn_place(gaps: PackedInt32Array, wide: int, was: float) -> Dictionary:
	var files := gaps.size()
	var n := mini(wide, files)
	var best := {"x": 0.0, "rows": ROWS}
	var best_score := -INF
	for from in files - n + 1:
		var fallen := 0
		for f in n:
			fallen += gaps[from + f]
		var x := (float(from) + float(n - 1) * 0.5 - float(files - 1) * 0.5) * WarFormation.BLOCK_GAP_X
		var score := float(fallen) - absf(x - was) / WarFormation.BLOCK_GAP_X * 0.5
		if score > best_score + 0.0001:
			best_score = score
			best = {"x": x, "rows": clampi(roundi(float(ROWS) - float(fallen) / float(n)), 0, ROWS)}
	return best
