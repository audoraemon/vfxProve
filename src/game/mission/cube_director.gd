class_name CubeDirector
extends MissionDirector
## The Cube's Tier 1 rite (Cube Awaken §5.1, §7.1): a maze round a sacred tree. The night begins in PLAN: the dawn clock, the Might gauge and
## every cooldown stand still (Rules.advance holds them while holds_time()), no power may be cast, and the player raises or lowers gate stones
## (grid stamps on the slot rects, refused when they would leave the clearing out of reach from an entrance) while both entrances' routes are
## drawn live on the floor. Begin (Enter, Space or the button) starts the FIGHT: the clock runs and the powers open; the gates stay as they are
## (§7.1: they move only in Plan). The believers' chant grows the tree in the Fight (CubeGrowth, CubeBelievers); a ripe tree is WON, dawn with
## the tree unripe is LOST, and so is a rite with too few believers left to ripen it (second review). Each Begin sends Halcyon's next party (CubeParty): it marches the maze, an inquisitor lights the Lantern stone (the tree
## stops growing while it burns) and soldiers kill chanters, stand the ring and block the open Believer Gate; an ended party returns the night to PLAN.
## Since the first review (2026-12-24) a Begin sends a wave: the party and one or two more behind it, each with its own inquisitor; the wave is over when
## every group is. The tree's growth is announced at every quarter.
## No random number is drawn anywhere here (§3: no luck).

enum Phase { PLAN, FIGHT, WON, LOST }

const NO_STONES := "NO GATE STONES LEFT"
const NO_ROUTE := "THE TREE MUST STAY REACHABLE"
const PLAN_ONLY := "GATES MOVE ONLY WHILE YOU PLAN"
const PLANNING := "PLANNING - PRESS ENTER TO BEGIN"
const PLAN_BANNER := "PLAN - RAISE GATE STONES (1-7), THEN PRESS ENTER"
## The same words for any chamber's number of slots (plan_banner()).
const PLAN_WORDS := "PLAN - RAISE GATE STONES (1-%d), THEN PRESS ENTER"
## The tour's words for how many doors the parties walk in by.
const DOOR_WORDS := {2: "both ends", 3: "three sides", 4: "four sides"}
## The HUD's words for a power tried in Plan (Rules.cast refuses with "plan" before anything is paid).
const PLAN_REFUSED := "NO POWERS WHILE YOU PLAN - PRESS ENTER"
const NO_BUILDING := "NO BUILDING HERE TO MARK"
const TAG_IN := "IN"
const TAG_NEXT := "NEXT"
## The Lantern stone's label (second review): none until an inquisitor walks into the court, then what he is about to do and when.
const TAG_STONE := "STOPS THE TREE IN %d"
const NO_MIGHT := "NOT ENOUGH MIGHT"
## The Believer Gate in a Fight with no Might gauge (the old draft mode, GodNight.draft): there is nothing to pay with, so it moves only in Plan.
const GATE_DRAFT := "THE BELIEVER GATE MOVES ONLY WHILE YOU PLAN"
const WHY_LIT := "THE LANTERN STONE BURNS"
const PARTY_BANNER := "THE LANTERN SENDS PARTY %d - AN INQUISITOR AND %d SOLDIERS"
## The wave's banner when more than one group comes: wave, groups, soldiers in all.
const WAVE_BANNER := "THE LANTERN SENDS PARTY %d - %d GROUPS, %d SOLDIERS"
const FOLLOW_BANNER := "ANOTHER GROUP FOLLOWS - AN INQUISITOR AND %d SOLDIERS"
const BROKEN_BANNER := "THE PARTY IS BROKEN - PLAN THE NEXT"
## The strip's row while a group is still to come in, and the Plan's line about the next wave (groups, soldiers, entrance).
const FOLLOW_ROW := "Another group enters"
const NEXT_LINE := "NEXT: %d GROUPS, %d SOLDIERS FROM THE %s"
const NEXT_ONE := "NEXT: 1 GROUP, %d SOLDIERS FROM THE %s"
## The tree's quarters (first review): the banner as it passes 25, 50 and 75 percent.
const QUARTER_BANNERS := ["THE SEED WAKES - 25% GROWN", "THE RITE IS HALF DONE - 50% GROWN", "THE TREE IS NEARLY RIPE - 75% GROWN"]
const ROUT_DUST := Color(0.62, 0.60, 0.70)
const LIT_BANNER := "THE LANTERN STONE BURNS - THE TREE STOPS GROWING"
const OUT_BANNER := "THE STONE GOES OUT - THE TREE GROWS AGAIN"
const TAG_INQUISITOR := "INQUISITOR"
const TAG_BURNING := "THE TREE IS STOPPED"
## The strip's row while an inquisitor is in the court on his way to the stone, or lights it.
const LIGHTING_ROW := "The tree stops growing"
const WHY_NONE := "NO BELIEVER CHANTS"
const NOT_GROWING := "THE TREE IS NOT GROWING - "
## The reserve is spent (second review): said once, for from here every chanter lost is lost for good.
const LAST_BANNER := "NO BELIEVERS IN RESERVE - KEEP THE LAST ONES ALIVE"
## lost_reason()'s first two: no believer lives, or those who do cannot ripen the tree by dawn.
const LOST_NONE := "chant_none"
const LOST_FEW := "chant_few"
## And a third: even a full ring from now on could not ripen it by dawn.
const LOST_LATE := "chant_late"
## The open Believer Gate while seats wait for believers (third review): how many come out and when, or that they
## wait inside for the soldiers at the gate, or in a court where nobody chants any more, to be cleared.
const TAG_COMING := "%d COME IN %d"
const TAG_HELD := "GATE HELD"
const HELD_BANNER := "SOLDIERS HOLD THE BELIEVER GATE - CLEAR IT, OR PRESS G"
const WHY_HELD := "SOLDIERS HOLD THE BELIEVER GATE"
const TAG_COURT := "WAITING - CLEAR THE COURT"
const COURT_BANNER := "SOLDIERS HOLD THE COURT - CLEAR IT AND YOUR BELIEVERS COME"
const WHY_COURT := "SOLDIERS HOLD THE COURT"
const PACE_WARNING := "AT THIS PACE THE TREE WILL NOT RIPEN"
## A power that moves someone no further than this (the most the law sets a man back at its edge, LawZone.CARRIED) only has to put him on ground; further, the road to the tree is judged too.
const SEND_NUDGE := LawZone.CARRIED

var phase := Phase.PLAN
var chamber: CubeChamber
var maze: CubeMaze
## Whether gate slot i stands raised.
var raised: Array[bool] = []
## The chamber's own rules (CubeRule.make_all), in the chamber's order.
var rules_on: Array[CubeRule] = []
## The rules whose wave_words() have been said, by instance id.
var _said_rules := {}
## Halcyon's parties sent so far; the next one's entrance is `chamber.party_at(parties_sent)`.
var parties_sent := 0
## The Sapling's growth and its believers (set up with the night).
var growth: CubeGrowth
var believers: CubeBelievers
## Tests only: Begin sends no party, so a growth run is not disturbed by one.
var quiet := false
## Tests only: a wave is its first group alone, so a single party's march is not disturbed by the next.
var lone := false
## Dev only (--cube-god=<type>): the god the awakening shows, whoever's night it is.
var awaken_as := ""
## The quarters of the growth passed so far (0 to 3).
var quarter := 0
## Why the believers can no longer ripen the tree (LOST_NONE, LOST_FEW), "" while they can or when the rite ended another way.
var _hopeless := ""
var _last_said := false
## The gate's hold said; said again only after believers have come out.
var _held_said := false
var _reserve_seen := 0
## The bench (`--bench`): Begin at once, a new party the moment one ends, the growth held at 0, so the night never ripens or ends.
var benching := false
## The input and drawing layer (a child of the Cube's art), or null where there is no art (tests).
var layer: CubeLayer

var _grid: WalkGrid
var _art: CubeArt
## One drawn route an entrance, in entrance order.
var _routes: Array[PackedVector2Array] = []
var _forced_lit := false
## The Cube's sound (look and listen only).
var _snd: CubeSound
## The wave's groups that have come in, and those still to come ([{"g", "after"}], in order), and the seconds since the wave began.
var _groups: Array[CubeParty] = []
var _to_come: Array[Dictionary] = []
var _wave_clock := 0.0
## Seconds since the wave lost its last inquisitor.
var _broken_for := 0.0
## The group in front (the first not yet ended), or null: the one party() gives. Set to null it lets the whole wave go (tests, teardown).
var _party: CubeParty:
	get:
		for g in _groups:
			if not g.ended():
				return g
		return _groups.back() if not _groups.is_empty() else null
	set(value):
		_groups.clear()
		_to_come.clear()
		if value != null:
			_groups.append(value)


func _begin() -> void:
	var city := City.current()
	chamber = (city as CubeCity).chamber if city is CubeCity else CubeChamber.for_id(CubeChamber.T1)
	maze = (city as CubeCity).maze if city is CubeCity else CubeMaze.of(chamber)
	raised.clear()
	for i in maze.slots().size():
		raised.append(false)
	_routes.resize(maze.entrance_spawns().size())
	if crowd != null:
		_grid = crowd.walk_grid()
		if _grid != null:
			_grid.remember_dead_ends = chamber.wait_at_seals  # a waiting wave asks for its road over and over
		crowd.flee_rule = _flee_rule
		crowd.send_rule = _send_rule
	if town != null and town.pocket_art is CubeArt:
		_art = town.pocket_art as CubeArt
		layer = CubeLayer.new()
		layer.director = self
		_art.add_child(layer)
		if ctx != null and ctx.ground != null and ctx.ground.get_parent() is Battlefield:
			var bf := ctx.ground.get_parent() as Battlefield
			layer.mouse_ground = bf.mouse_ground
			layer.attach_button(bf.ui_parent())
	growth = CubeGrowth.of(chamber)
	believers = CubeBelievers.new().setup(self)
	if _art != null:
		_art.set_believer_gate(believers.open_gate)
		if ctx != null and ctx.sfx != null:
			_snd = CubeSound.new().setup(self, ctx)
			_art.add_child(_snd)
	rules_on = CubeRule.make_all(self)
	_refresh()
	if rules != null:
		rules.banner.emit(plan_banner())


func teardown() -> void:
	if crowd != null and is_instance_valid(crowd):
		crowd.flee_rule = Callable()
		crowd.send_rule = Callable()
	for r in rules_on:
		r.teardown()
	rules_on.clear()
	_party = null
	if is_instance_valid(_snd):
		_snd.queue_free()
	_snd = null
	if is_instance_valid(layer):
		layer.release()
		if layer.is_inside_tree():
			layer.queue_free()
		else:
			layer.free()
	layer = null


## The chamber's rule `id`, or null.
func rule(id: StringName) -> CubeRule:
	for r in rules_on:
		if r.id == id:
			return r
	return null


## The Plan's banner, naming this chamber's slot keys.
func plan_banner() -> String:
	return PLAN_WORDS % maze.slots().size()


## A power's seal stands `seconds`, or the chamber's `seal_life` when that is shorter.
func seal_life(seconds: float) -> float:
	return minf(seconds, chamber.seal_life) if chamber != null and chamber.seal_life > 0.0 else seconds


## No power clears a street through the maze (its walls are the night).
func opens_streets() -> bool:
	return false


# --- the plan ------------------------------------------------------------------------------------------------------------------

## Gate stones not yet raised.
func stones_free() -> int:
	var used := 0
	for i in raised.size():
		if raised[i] or rules_on.any(func(r: CubeRule) -> bool: return r.holds_stone(i)):
			used += 1
	return chamber.stones - used


## Raise gate `i` if it is down, lower it if it is up. "" when it moved, else the refusal's words (also shown as a banner).
func toggle_gate(i: int) -> String:
	if i < 0 or i >= raised.size():
		return ""
	if phase != Phase.PLAN:
		return _refuse(PLAN_ONLY)
	if raised[i]:
		raised[i] = false
		_stamp(i, false)
		_after_gate(i)
		return ""
	if stones_free() <= 0:
		return _refuse(NO_STONES)
	var set := _raised_set()
	set.append(i)
	if not maze.reaches_with(set):
		return _refuse(NO_ROUTE)
	raised[i] = true
	_stamp(i, true)
	_after_gate(i)
	return ""


## Begin the Fight (once): the clock runs, the powers open. False when the Fight is already on or over.
func begin() -> bool:
	if phase != Phase.PLAN:
		return false
	phase = Phase.FIGHT
	if not quiet:
		for r in rules_on:
			r.begin_wave()
		_party = CubeParty.make(self, parties_sent)
		_wave_clock = 0.0
		_broken_for = 0.0
		var groups := _wave(parties_sent)
		var men := 0
		for g in groups.size():
			men += int(groups[g].soldiers)
			if g > 0:
				_to_come.append({"g": g, "after": float(groups[g].after)})
		parties_sent += 1
		if rules != null:
			rules.banner.emit(WAVE_BANNER % [parties_sent, groups.size(), men] if groups.size() > 1 else PARTY_BANNER % [parties_sent, men])
			for r in rules_on:
				var words := r.wave_words() if not _said_rules.has(r.get_instance_id()) else ""
				if words != "":
					_said_rules[r.get_instance_id()] = true
					rules.banner.emit(words)
	if layer != null:
		layer.sync()
	return true


## The group in front, or null (in Plan).
func party() -> CubeParty:
	return _party


## Every group of the wave that has come in and is not ended.
func parties() -> Array[CubeParty]:
	var out: Array[CubeParty] = []
	for g in _groups:
		if not g.ended():
			out.append(g)
	return out


## Every man of the wave still in the maze.
func marchers() -> Array[Person]:
	var out: Array[Person] = []
	for g in _groups:
		out.append_array(g.members())
	return out


## Seconds until the next group comes in, or -1 when none is to come.
func next_group_in() -> float:
	return maxf(float(_to_come[0].after) - _wave_clock, 0.0) if not _to_come.is_empty() else -1.0


## Wave `n`'s groups (the first alone in a `lone` test).
func _wave(n: int) -> Array[Dictionary]:
	var groups := chamber.groups_at(n)
	return groups.slice(0, 1) if lone else groups


## The wave's step: every group walks, and the next comes in at its time, or at once when nobody is left in the maze (no quiet stretch).
func _step_wave(delta: float) -> void:
	_wave_clock += delta
	_broken_for = _broken_for + delta if wave_broken() else 0.0
	if _broken_for >= chamber.rout_seconds:
		for p in marchers():
			if _art != null:
				_art.burst(&"rout", p.foot_px() + Vector2(0.0, -8.0), ROUT_DUST, 14, 26.0)
		for g in _groups:
			g.rout()
	for g in _groups:
		if not g.ended():
			g.step(delta)
	while not _to_come.is_empty() and (_wave_clock >= float(_to_come[0].after) or parties().is_empty()):
		var next: Dictionary = _to_come.pop_front()
		var p := CubeParty.make(self, parties_sent - 1, int(next.g))
		_groups.append(p)
		if rules != null:
			rules.banner.emit(FOLLOW_BANNER % int(chamber.groups_at(parties_sent - 1)[int(next.g)].soldiers))


## Whether the wave has lost its last inquisitor and no group is still to come: its soldiers give up and walk out (first review: one kill
## used to send a whole escort home while the next inquisitor was already on the road).
func wave_broken() -> bool:
	return _to_come.is_empty() and _groups.all(func(g: CubeParty) -> bool: return g.inquisitor_gone())


## Whether the whole wave is over: every group in, every group ended.
func _wave_over() -> bool:
	return not _groups.is_empty() and _to_come.is_empty() and parties().is_empty()


## Where the party of entrance `k` walks now: the walk grid's way from its spawn to the tree. Empty with no grid.
func route(k: int) -> PackedVector2Array:
	return _routes[k] if k >= 0 and k < _routes.size() else PackedVector2Array()


## Every entrance the next wave comes in by.
func next_entrances() -> Array:
	var out := []
	for g in _wave(parties_sent):
		if not out.has(int(g.entrance)):
			out.append(int(g.entrance))
	return out


## The entrance the next wave's first group comes in by.
func next_entrance() -> int:
	return int(chamber.party_at(parties_sent).entrance)


## One step of the night (Rules calls it in Plan too): the believers walk or wait, and in the Fight the chant grows the tree. Ripe is
## WON; dawn with the tree unripe is LOST, and so is a rite its believers can no longer finish (hopeless()).
func step(delta: float) -> void:
	if believers == null or phase == Phase.WON or phase == Phase.LOST:
		return
	believers.step(delta, phase == Phase.PLAN)
	if _art != null:
		_art.set_kneelers(believers.by_seat())
	if phase != Phase.FIGHT:
		return
	_step_wave(delta)
	for r in rules_on:
		r.step(delta)
	if _art != null:
		# The party's torches (look only).
		var torches := PackedVector2Array()
		for p in marchers():
			torches.append(p.ground_pos)
		_art.set_torches(torches)
		_art.set_stone_warn(stone_in() >= 0.0)
	if benching:
		growth.value = 0.0
		return _bench_step()
	growth.step(delta, believers.chanting(), _stopped_by() != "")
	_say_held()
	_settle()
	if phase == Phase.FIGHT and _wave_over():
		_end_party()


## The bench's step: the party walks on, and the next one comes the moment it is broken.
func _bench_step() -> void:
	if _wave_over():
		_end_party()
	elif _party == null:
		phase = Phase.PLAN
	begin()


## Bench aid (`--bench`, Task 13): begin at once and keep the parties coming with the growth held at 0, so the frames are timed
## against a maze that is always busy. Called by mission.gd's bench path (the Vigil Flame's bench_beams() is the model).
## A chamber with rules is timed at its peak: its largest wave, every group in at once (the bench's 9 s end before the second group's
## 14 s). The Sapling's bench is as it was.
func bench() -> void:
	benching = true
	var peak := not chamber.rules.is_empty()
	if peak:
		parties_sent = chamber.largest_wave()
	begin()
	if peak:
		for coming in _to_come:
			coming.after = 0.0


## The tree's size on screen, and the end of the rite when it ripened or dawn came.
func _settle() -> void:
	if _art != null:
		_art.set_stage(growth.value)
		var at := PackedVector2Array()
		for p in (believers.seated() if believers != null else []):
			at.append(p.ground_pos)
		_art.set_chant(at, phase == Phase.FIGHT and _stopped_by() == "")
	var q := mini(int(growth.value / 25.0), QUARTER_BANNERS.size())
	if q > quarter:
		quarter = q
		if not growth.ripe():
			if rules != null:
				rules.banner.emit(QUARTER_BANNERS[q - 1])
			if _art != null:
				_art.set_quarter(q)
	if growth.ripe():
		phase = Phase.WON
	elif rules != null and rules.time_left <= 0.0:
		phase = Phase.LOST
	elif hopeless() != "":
		_hopeless = hopeless()
		phase = Phase.LOST
	else:
		if believers.reserve <= 0 and not _last_said and phase == Phase.FIGHT:
			_last_said = true
			if rules != null:
				rules.banner.emit(LAST_BANNER)
		return
	if _art != null:
		_art.set_end(phase == Phase.WON)
	if layer != null:
		layer.sync()


## Why the tree can no longer ripen (second review), "" while it can: nothing but the chant grows it, so the rite is over when no believer lives or
## is in reserve, or when the most who could chant from now on (a full ring at best) could not ripen it by dawn.
func hopeless() -> String:
	if believers == null or growth.ripe():
		return ""
	var left := mini(believers.all().size() + believers.reserve, maze.seats().size())
	if left <= 0:
		return LOST_NONE
	if rules != null and not CubeGrowth.will_ripen(growth.value, growth.rate(left), rules.time_left + 1.0):
		return LOST_LATE if left >= maze.seats().size() else LOST_FEW
	return ""


## Whether a soldier who can strike stands at the open Believer Gate (third review: the believers wait inside while one does).
func gate_guarded() -> bool:
	var at := maze.believer_gates()[believers.open_gate]
	return _groups.any(func(g: CubeParty) -> bool: return g.guards(at, chamber.gate_watch))


## Why the replacements wait inside (WHY_HELD, WHY_COURT), "" while they may come: a soldier at the open gate, or the ring dead and soldiers in
## the court (with nobody left on a seat they hunt whoever walks in, CubeParty._foe()). Believers who still chant keep them busy.
func why_waiting() -> String:
	if gate_guarded():
		return WHY_HELD
	if believers.chanting() == 0 and _groups.any(func(g: CubeParty) -> bool: return g.guards(maze.tree_at(), CubeParty.ENGAGE)):
		return WHY_COURT
	return ""


## Says why they wait inside, once until believers have come out again.
func _say_held() -> void:
	if believers.reserve < _reserve_seen:
		_held_said = false
	_reserve_seen = believers.reserve
	var why := why_waiting() if not _held_said and believers.waiting() > 0 else ""
	if why != "":
		_held_said = true
		if rules != null:
			rules.banner.emit(HELD_BANNER if why == WHY_HELD else COURT_BANNER)


func lost_reason() -> String:
	return _hopeless


## Growth by `amount` percent through the real path (tests and FLOW): the tree's size and a ripening are settled as in a step.
func grow(amount: float) -> void:
	growth.add(amount)
	if phase == Phase.FIGHT:
		_settle()
	elif _art != null:
		_art.set_stage(growth.value)


## Whether the counter-ritual burns (the Lantern stone is lit): the party's inquisitor lights it (or a test does).
func lit() -> bool:
	return _forced_lit or _groups.any(func(g: CubeParty) -> bool: return g.lit())


## The party's inquisitor has lit the stone (CubeParty calls it).
func stone_lit() -> void:
	if _art != null:
		_art.set_stone_lit(lit())
	if rules != null:
		rules.banner.emit(LIT_BANNER)
	if layer != null:
		layer.sync()


## The stone went out (he left it, was frightened off or died).
func stone_out() -> void:
	if _art != null:
		_art.set_stone_lit(lit())
	if rules != null and not lit():  # another group's inquisitor may still hold it
		rules.banner.emit(OUT_BANNER)


## The party is ended (§6.3): the night is back in Plan, the clock held.
func _end_party() -> void:
	for r in rules_on:
		r.end_wave()
	_party = null
	phase = Phase.PLAN
	if _art != null:
		_art.set_stone_warn(false)
		_art.set_stone_lit(lit())
	if rules != null:
		rules.banner.emit(BROKEN_BANNER)
	_refresh()


## The nearest entrance's spawn by the walk grid's road from `from`, or Vector2.INF when no entrance has a road (ties: the west one).
func nearest_entrance(from: Vector2) -> Vector2:
	var spawns := maze.entrance_spawns()
	var best := Vector2.INF
	var best_len := INF
	for k in spawns.size():
		var len := _road(from, spawns[k])
		if len >= 0.0 and len < best_len - 0.0001:
			best_len = len
			best = spawns[k]
	return best


## Thornwall's length where it is cast (§7.3): in a corridor (walls close on both sides of `at` along `dir`, the wall's own line, each within one pitch) the walkable
## width there plus 2 x WalkGrid.CELL (so the wall's ends sink into both walls and no gap is left), at most `chamber.pitch`; anywhere else
## (the court, outside the maze, along a corridor) `length` as it is. No random number, no state: the same grid gives the same answer.
func thorn_length(at: Vector2, dir: Vector2, length: float) -> float:
	if _grid == null or chamber == null or not _grid.walkable(at):
		return length
	var unit := dir.normalized() if dir.length() > 0.01 else Vector2(1, 0)
	var step := WalkGrid.CELL * 0.5
	var sides: Array[float] = []
	for sign_ in [1.0, -1.0]:
		var run := 0.0
		while run <= chamber.pitch and _grid.walkable(at + unit * sign_ * (run + step)):
			run += step
		if run > chamber.pitch:
			return length  # open ground this way: not a corridor
		sides.append(run)
	return minf(sides[0] + sides[1] + 2.0 * WalkGrid.CELL, chamber.pitch)


## `at` as a point that can be stood on (the nearest walkable cell), else `at`.
func snap(at: Vector2) -> Vector2:
	if _grid == null:
		return at
	var w := _grid.nearest_walkable(at)
	return w if w != Vector2.INF else at


## The length of the walk grid's road from `a` to `b`, or -1 when there is none.
func _road(a: Vector2, b: Vector2) -> float:
	if _grid == null:
		return -1.0
	var path := _grid.path(a, b)
	if path.is_empty():
		return -1.0
	var len := 0.0
	for i in path.size() - 1:
		len += path[i].distance_to(path[i + 1])
	return len


## The flee rule (Crowd.flee_rule; R6): a frightened person runs FLEE_RUN along the walk grid's road to the nearest entrance (the farther one when
## that one would bring him closer to the tree by road; where neither is safe, he stays), and a man at an entrance is out there. The same rule
## serves Voice of God's flee, a panic and a panicked dash.
func _flee_rule(p: Person, _want: Vector2) -> Vector2:
	if _grid == null or maze == null or p == null:
		return _want
	var from := p.ground_pos
	var base := _road(from, maze.tree_at())
	var spawns := maze.entrance_spawns()
	var order: Array[Dictionary] = []
	for k in spawns.size():
		var len := _road(from, spawns[k])
		if len >= 0.0:
			order.append({"k": k, "len": len})
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.len) < float(b.len) - 0.0001 or (absf(float(a.len) - float(b.len)) <= 0.0001 and int(a.k) < int(b.k)))
	for o in order:
		var path := _grid.path(from, spawns[int(o.k)])
		var q := _along(path, CubeParty.FLEE_RUN)
		if base >= 0.0:
			var after := _road(q, maze.tree_at())
			if after >= 0.0 and after < base - 0.01:
				continue  # that way leads toward the tree
		return q
	return from


## The send rule (Crowd.send_rule; Task 9): where a power that sets `p` down or sends him to `want` may put him. Always ground that can be stood on
## (the nearest walkable cell: a wall, the trunk or the void is no place). A move of more than one unit that would bring him closer to the tree by
## road (Skylift or Mirrorfold setting him down by the tree, a whisper walking him there) is the flee rule's point instead: out along the road, away
## from it. A nudge (the law setting him back at its edge) only needs the ground. No random number.
func _send_rule(p: Person, want: Vector2) -> Vector2:
	if _grid == null or maze == null or p == null:
		return want
	var to := want
	if not _grid.walkable(to):
		var near := _grid.nearest_walkable(to, 8)
		to = near if near != Vector2.INF else p.ground_pos
	if to.distance_to(p.ground_pos) <= SEND_NUDGE:
		return to
	var base := _road(p.ground_pos, maze.tree_at())
	var after := _road(to, maze.tree_at())
	if base >= 0.0 and after >= 0.0 and after < base - 0.01:
		return _flee_rule(p, want)
	return to


## The point `run` along `path` from its start (its end when it is shorter).
static func _along(path: PackedVector2Array, run: float) -> Vector2:
	var left := run
	for i in path.size() - 1:
		var seg := path[i].distance_to(path[i + 1])
		if seg >= left:
			return path[i].lerp(path[i + 1], left / maxf(seg, 0.0001))
		left -= seg
	return path[path.size() - 1]


## Tests only: stands in for a burning stone.
func _force_lit(on: bool) -> void:
	_forced_lit = on
	if _art != null:
		_art.set_stone_lit(lit())


## What holds the tree however many chant: the stone burns (said first), or a rule of the chamber stops it; "" for neither.
func _stopped_by() -> String:
	if lit():
		return WHY_LIT
	for r in rules_on:
		var why := r.stops_growth()
		if why != "":
			return why
	return ""


## Why the tree is not growing now: the stone burns, a rule stops it, or nobody chants; "" while it grows.
func not_growing() -> String:
	var stop := _stopped_by()
	if stop != "":
		return stop
	if believers.chanting() == 0:
		return why_waiting() if believers.waiting() > 0 and why_waiting() != "" else WHY_NONE
	return ""


## Whether the tree ripens before dawn at the pace of the believers chanting now (the stone counted dark: it has its own line).
func will_ripen() -> bool:
	return CubeGrowth.will_ripen(growth.value, growth.rate(believers.chanting()), rules.time_left if rules != null else chamber.dawn)


## The HUD's lines (§5.2): DAWN, the growth, the stones, the reserve, then why the tree is not growing and the pace warning.
func hud_lines() -> PackedStringArray:
	var out := PackedStringArray()
	out.append("DAWN %s" % UiTheme.clock(rules.time_left if rules != null else chamber.dawn))
	out.append("%s %d%%" % [chamber.stage.to_upper(), int(growth.value)])
	out.append("GATE STONES %d/%d" % [stones_free(), chamber.stones])
	out.append("BELIEVERS IN RESERVE %d" % believers.reserve)
	for r in rules_on:
		out.append_array(r.hud_lines())
	if phase == Phase.PLAN and not quiet:
		out.append(next_line())
	if phase == Phase.WON or phase == Phase.LOST:
		return out
	var why := not_growing()
	if why != "":
		out.append(NOT_GROWING + why)
	# The higher chambers' panel is tall: while the tree is not growing that line says enough (the Sapling keeps both).
	var said := why != "" and chamber.id != CubeChamber.T1
	if phase == Phase.FIGHT and not said and not growth.ripe() and not will_ripen():
		out.append(PACE_WARNING)
	return out


## Entrance names as one phrase: "WEST", "WEST AND EAST", "WEST, EAST AND NORTH".
static func sides(names: Array) -> String:
	if names.size() < 2:
		return "" if names.is_empty() else String(names[0])
	return "%s AND %s" % [", ".join(PackedStringArray(names.slice(0, -1))), names.back()]


## The Plan's line about the next wave: how many groups and soldiers, and from where.
func next_line() -> String:
	var groups := _wave(parties_sent)
	var men := 0
	for g in groups:
		men += int(g.soldiers)
	var doors := next_entrances()
	doors.sort()
	var names := []
	for k: int in doors:
		names.append(maze.entrance_name(k))
	var side := sides(names)
	return NEXT_LINE % [groups.size(), men, side] if groups.size() > 1 else NEXT_ONE % [men, side]


## The HUD's rows: hud_lines(), and in a higher chamber its two long sentences broken in two, where one row would widen the panel over the
## clock and TAB at 1280 x 720. The Sapling's words stay as they are.
func hud_rows() -> PackedStringArray:
	if chamber.id == CubeChamber.T1:
		return hud_lines()
	var out := PackedStringArray()
	for line in hud_lines():
		out.append_array(line.replace(" FROM THE ", "\nFROM THE ").replace(NOT_GROWING, NOT_GROWING.strip_edges() + "\n").split("\n"))
	return out


## Open Believer Gate `i` (§6.4): free in Plan; in the Fight it costs the chamber's `switch_cost` Might, and with no gauge (draft mode) it is
## refused. "" when it moved or was open already, else the refusal's words (also a banner).
func set_open_gate(i: int) -> String:
	if i < 0 or i >= maze.believer_gates().size() or i == believers.open_gate:
		return ""
	if phase == Phase.FIGHT:
		if rules == null or rules.might == null:
			return _refuse(GATE_DRAFT)
		if not rules.free_play:
			if not rules.might.can_pay(chamber.switch_cost):
				return _refuse(NO_MIGHT)
			rules.might.pay(chamber.switch_cost)
	elif phase != Phase.PLAN:
		return ""
	believers.open_gate = i
	if _art != null:
		_art.set_believer_gate(i)
	if layer != null:
		layer.sync()
	return ""


## The people of this night that are the rite's own: the believers (no Lantern-Bearer errand takes them).
func busy(p: Person) -> bool:
	return (believers != null and believers.owns(p)) or _groups.any(func(g: CubeParty) -> bool: return g.is_member(p))


## Seconds until the first inquisitor in the court has the stone burning (CubeParty.stone_in()), or -1.
func stone_in() -> float:
	if lit() or phase != Phase.FIGHT:
		return -1.0
	var soonest := INF
	for g in _groups:
		var left := g.stone_in()
		if left >= 0.0:
			soonest = minf(soonest, left)
	return soonest if soonest < INF else -1.0


## The strip's rows: the seconds until the stone burns while an inquisitor is in the court, and until the next group comes in.
func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if stone_in() >= 0.0:
		out.append({"in": stone_in(), "label": LIGHTING_ROW})
	if next_group_in() > 0.0:
		out.append({"in": next_group_in(), "label": FOLLOW_ROW})
	for r in rules_on:
		out.append_array(r.strip_rows())  # (the HUD sorts them, soonest first)
	return out


func report() -> Dictionary:
	return {"rite": {"id": chamber.id, "growth": int(growth.value), "stage": chamber.stage, "parties": parties_sent}}


## The rite this night is (RiteBook.SAPLING for the Tier 1 chamber): Mission's win plate and Game's banking read it.
func rite_id() -> String:
	return chamber.id


## A won rite ends in the awakening (CubeAwakening): the tree given up to the light, the god risen from it.
func ending_scene(bf: Battlefield, god_type: String, lines: PackedStringArray) -> Node:
	if _art == null or phase != Phase.WON:
		return null
	var sound := func(cue: StringName, db: float) -> void:
		if is_instance_valid(_snd):
			_snd.cue(cue, maze.tree_at(), db)
	return CubeAwakening.make(_art, bf, god_type if awaken_as == "" else awaken_as, lines, sound)


## Where the win's light rises: the tree.
func rite_light() -> Vector2:
	return maze.tree_at() if maze != null else Vector2.INF


func holds_time() -> bool:
	return phase == Phase.PLAN


func casts_open() -> bool:
	return phase == Phase.FIGHT


## Anathema marks buildings and the Cube has none: refused before anything is paid.
func cast_refusal(key: String, _at: Vector2, _extra := {}) -> String:
	return "ground" if key == "anathema" else ""


func refused_words(_slot: int, reason: String) -> String:
	if reason == "ground":
		return NO_BUILDING
	return PLAN_REFUSED if reason == "plan" and phase == Phase.PLAN else ""


## "plan" while gates are shaped; in the Fight the foremost rule's own phase (CubeRule.HINT_PHASES) while it wants the step, else "stop" (a
## party ends straight into the next Plan, so the Fight always has the inquisitor to stop).
func hint_phase() -> String:
	if phase == Phase.PLAN:
		return "plan"
	for id: StringName in CubeRule.HINT_PHASES:
		var r := rule(id)
		if r != null and r.wants_step():
			return CubeRule.HINT_PHASES[id]
	return "stop"


## The chamber's own (MissionBook.cube_rite() hands a higher chamber over before setup); without one, The Sapling's two.
func hint_phases() -> PackedStringArray:
	var out := PackedStringArray(["plan", "stop"])
	if chamber != null:
		for id: StringName in chamber.rules:
			out.append(CubeRule.HINT_PHASES[id])
	return out


func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if maze == null:
		return out
	out.append(MapTag.place(maze.tree_at(), LegendPanel.TARGET, chamber.stage.to_upper(), 0.0, true))
	if lit():
		out.append(MapTag.place(maze.stone_at(), LegendPanel.DANGER, TAG_BURNING, 0.0, true))
	elif stone_in() >= 0.0:
		out.append(MapTag.place(maze.stone_at(), LegendPanel.DANGER, TAG_STONE % maxi(ceili(stone_in()), 1), 0.0, true))
	for g in _groups:
		var inq := g.inquisitor
		if g.inquisitor_here():
			var t := MapTag.person(inq, LegendPanel.DANGER, TAG_INQUISITOR, true)
			var left := g.lighting_left()
			if left > 0.0:
				t.ring = clampf(1.0 - left / chamber.light_seconds, 0.0, 1.0)
			elif g.lit():
				t.ring = 1.0
			out.append(t)
		for p in g.members():
			if p != inq:
				out.append(MapTag.pip(p, LegendPanel.DANGER))
	var spawns := maze.entrance_spawns()
	var next := next_entrances()
	for k in spawns.size():
		out.append(MapTag.place(spawns[k], LegendPanel.DANGER, TAG_NEXT if next.has(k) else TAG_IN, 0.0, true))
	if phase == Phase.FIGHT and believers.waiting() > 0:
		var door := maze.believer_gates()[believers.open_gate]
		var why := why_waiting()
		if why != "":
			out.append(MapTag.place(door, LegendPanel.DANGER, TAG_HELD if why == WHY_HELD else TAG_COURT, 0.0, true))
		else:
			out.append(MapTag.place(door, LegendPanel.TARGET, TAG_COMING % [believers.waiting(), maxi(ceili(believers.next_in()), 1)], 0.0, false))
	if phase == Phase.PLAN:
		for i in maze.slots().size():
			var words := "%d%s" % [i + 1, " UP" if raised[i] else ""]
			for r in rules_on:
				words += r.gate_note(i)
			out.append(MapTag.place(maze.slots()[i].at, LegendPanel.PLACE, words, 0.0, false))
	var lead: Array[MapTag] = []
	for r in rules_on:
		if r.tags_lead():
			lead.append_array(r.tags())
		else:
			out.append_array(r.tags())
	lead.append_array(out)
	return lead


func tour() -> Array:
	var out := []
	out.append([maze.tree_at(), "The %s. Your believers chant round it and it grows. Ripen it before dawn." % chamber.stage])
	out.append([maze.stone_at(), "The Lantern stone. An inquisitor who stands here for 3 seconds stops the tree until he dies or leaves."])
	var spawns := maze.entrance_spawns()
	out.append([spawns[0], "Halcyon's parties walk in from %s, one group behind another. Raise gate stones to lengthen their road." % DOOR_WORDS[spawns.size()]])
	out.append([maze.believer_gates()[believers.open_gate], "The Believer Gates. Up to 4 replacements come out of the open one every 10 seconds, never into a soldier's reach. Press G or click a gate to open the other."])
	return out


# --- internals -----------------------------------------------------------------------------------------------------------------

func _raised_set() -> Array[int]:
	var out: Array[int] = []
	for i in raised.size():
		if raised[i]:
			out.append(i)
	return out


func _refuse(words: String) -> String:
	if rules != null:
		rules.banner.emit(words)
	return words


func _after_gate(i: int) -> void:
	if _art != null:
		_art.set_gate(i, raised[i])
	if is_instance_valid(_snd):
		_snd.gate((maze.slots()[i].rect as Rect2).get_center(), raised[i])
	_refresh()


## Gate `i`'s cells shut or open on the walk grid. Opening hands back only the corridor's own cells: the grown rect overlaps the walls it
## stands between, so every wall that touches it and every other raised gate is stamped shut again, and so is what a power's structure
## (thorns, a heap) standing there closes.
func _stamp(i: int, on: bool) -> void:
	if _grid == null:
		return
	_grid.hold_shut(i, _gate_cells(i), on)
	_grid.stamp(_gate_cells(i), on)
	if on:
		return
	var rect := _gate_cells(i)
	for w: Rect2 in maze.walls():
		if w.grow(WalkGrid.CELL).intersects(rect):
			_grid.stamp(w.grow(WalkGrid.CELL * 0.5), true)
	for k in raised.size():
		if raised[k] and k != i:
			_grid.stamp(_gate_cells(k), true)
	for s in (crowd._env.structures() if crowd != null and crowd._env != null else []):
		if is_instance_valid(s) and not s.walkable and (not s.destroyed or s.leaves_ruin()) and WalkGrid.solid_rect(s.footprint).intersects(rect):
			_grid.stamp(WalkGrid.solid_rect(s.footprint), true)


func _gate_cells(i: int) -> Rect2:
	return (maze.slots()[i].rect as Rect2).grow(WalkGrid.CELL * 0.5)


## The routes drawn on the floor, one an entrance, from the grid as it stands.
func _refresh() -> void:
	if _grid != null and maze != null:
		var spawns := maze.entrance_spawns()
		for k in _routes.size():
			_routes[k] = _grid.path(spawns[k], maze.tree_at())
	if layer != null:
		layer.sync()
