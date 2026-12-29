extends RefCounted
## The Great Host on the road (Crusade War 4 A4): what stands in Halcyon's camp at 0 s, the waves and the columns of ranks that come on from beyond the map's west edge, the join behind a block, our wall's
## reserve, our ranks before the wall, and the counts that hold all of them. The world is the director's own test's (a pocket world stepped here).

const Dir := preload("res://tests/test_crusade_director.gd")
const CB := preload("res://tests/test_crusade_commander_battle.gd")
const TOOLS := preload("res://tests/test_crusade_tools.gd")
const RUN := 3.2  # a run's pace: a crusader of the waves in flight (Person.FLEE_SPEED at their pace) and a little
const WEST := WarField.MAP.position.x
## When the first mover of each body set out from its camp place and when its lead reached the ford's near bank (x -15) before the waves came from the west (f41d7881, seed 1, nothing cast):
## {role: [hour, ford]}.
const CW3_TIMES := {
	"dev": {"hold": [84.0, 107.2], "shoot": [112.0, 129.0], "vanguard": [112.0, 156.9]},
	"cap7": {"hold": [84.0, 113.1], "shoot": [112.0, 130.8], "vanguard": [112.0, 139.2]},
}
## The knights stand at their place by the first moment they can be called, and are at the ford so long after they set out (the climax: Halcyon's spirit or the clock calls them, WarLastCharge).
const KNIGHTS_TO_FORD := 16.0
## A body may stand at its place this long before its hour (FORM_TIME, and the wait for the one before it at the entry).
const EARLY := 30.0
const ON_TIME := 3.0
## The bounds of _every_column_joins, from the director's own: a column falls in JOIN_PATIENCE after its road is done (a look to see the road done, a look to fall in), and comes on COLUMN_YIELD
## after its time at most, then waits for the entry no more than ROAD_PATIENCE.
const JOIN_BOUND := CrusadeDirector.JOIN_PATIENCE + 2.0 * CrusadeDirector.LOOK
const COLUMN_BOUND := CrusadeDirector.COLUMN_YIELD + CrusadeDirector.ROAD_PATIENCE


static func muster_of(key: String) -> CrusadeMuster:
	if key == "dev":
		return null
	var lv := int(key.right(1))
	if key.begins_with("cap"):
		return CrusadeMuster.make("capital", floori(Conquest.population("capital") * Conquest.CRUSADE_PERCENT / 100.0), 0, lv)
	return CrusadeMuster.make("aldermere", 198, 0, lv)


static func run(t) -> void:
	_field(t)
	for key: String in ["dev", "ald1", "ald7", "cap1", "cap7"]:
		_camp_at_zero(t, key)
	_camp_solids(t)
	_hidden(t)
	_our_side(t)
	for key: String in ["dev", "cap7"]:
		_the_road(t, key)
	_column_keeps_its_blocks_road(t)
	_column_finds_another(t)
	_column_goes_home(t)
	_nobody_waits_for_ever(t)
	_every_column_joins(t)
	_wall_refill(t)
	_no_mark_under_the_wall(t)
	_stone_spares_the_parked(t)
	_step_over(t)
	_dead_priest_waits(t)


## The road's west end, off the map; the edge the figures come on at is ground they can walk.
static func _field(t) -> void:
	var f := WarField.fixed([0, 0, 0, 0, 0])
	t.check(f.entry_point().x == WarField.ENTRY_X and f.entry_point().y == f.road()[0].y and WarField.ENTRY_X < WEST, "the road's west end lies off the map (%s)" % f.entry_point())
	var s := Dir._world(1)
	var ok := true
	var x := WarField.EDGE_X
	while x < f.road()[0].x:
		for y: float in [-1.8, 0.0, 1.8]:
			ok = ok and (s.grid as WalkGrid).walkable(Vector2(x, y))
		x += 0.5
	t.check(ok, "the way through the camp is open ground, a full column wide")
	Dir._done(s)


## The squads of the waves that are still to come (2 and 3), and Halcyon's columns of ranks.
static func _later(d: CrusadeDirector) -> Array[WarSquad]:
	var out: Array[WarSquad] = []
	for sq in d.halcyon:
		if ["hold", "shoot", "vanguard", "flank", "column"].has(String(d._role[sq])):
			out.append(sq)
	return out


static func _late_group(d: CrusadeDirector) -> int:
	var n := 0
	for e in d._late + d._tools_late:
		n += int(e.count)
	return n + (int(d._riders_entry.get("count", 0)) if d.riders == null else 0)  # (the riders' entry stays when they have come)


## Every rank and figure of `sq` that can be seen: on the map's side of its edge.
static func _seen(sq: WarSquad) -> int:
	var n := 0
	for p in sq.members():
		n += 1 if p.visible and not p.parked else 0
	if sq.ranks != null:
		sq.ranks_bounds()
		for i in sq.ranks.size():
			n += 1 if sq.ranks.is_living(i) and sq.ranks.pos[i].x >= WEST else 0
	return n


## 0 s: only wave 1 stands in the camp, no more than CAMP_RANKS rows of ranks behind a block's fighters; the others wait beyond the edge, seen by nobody and in every count.
static func _camp_at_zero(t, key: String) -> void:
	var s := Dir._world(1, [], muster_of(key))
	var d: CrusadeDirector = s.d
	Dir._run(s, 0.1)  # (one frame: a block's members take their own places from it on)
	var rows := 0
	var line := 0
	for sq in d.halcyon:
		if String(d._role[sq]) == "line" and sq.ranks != null:
			line += 1
			for i in sq.ranks.size():
				rows = maxi(rows, sq.ranks.row_of(i) + 1)
	t.check(line >= 4 and rows > 0 and rows <= CrusadeDirector.CAMP_RANKS, "%s: wave 1 (%d squads) stands with at most %d rows of ranks (%d)" % [key, line, CrusadeDirector.CAMP_RANKS, rows])
	var later := _later(d)
	var seen := 0
	var waiting := 0
	var listed := 0
	var kinds := {}
	for sq in later:
		seen += _seen(sq)
		waiting += sq.alive_count()
		kinds[String(d._role[sq])] = true
		for p in sq.members():
			listed += 1 if (s.crowd as Crowd).soldiers.has(p) or (s.field as EnemyField).alive().has(p) else 0
	t.check(kinds.size() == 5 and seen == 0 and waiting > 100 and listed == 0, "%s: the pikes, the crossbows, the flagellants, the knights and the columns of ranks wait beyond the edge: %d men, %d seen, %d in the field's list" % [key, waiting, seen, listed])
	var out := 0
	for p: Person in (s.crowd as Crowd).soldiers:
		out += 1 if p.ground_pos.x < WEST else 0
	t.check(out == 0, "%s: no figure in the world stands off the map (%d)" % [key, out])
	var theirs := d.living(d.halcyon)
	var bar := d.war_bar()
	t.check(theirs + _late_group(d) == d.muster.total(CrusadeMuster.CRUSADE_SIDE) and int(bar.theirs_n) == theirs, "%s: they are in every count: %d and %d to come of %d" % [key, theirs, _late_group(d), d.muster.total(CrusadeMuster.CRUSADE_SIDE)])
	var ours := d.living(d.ours) + d.living(d.host_reserve)
	t.check(ours == d.muster.total(CrusadeMuster.OURS_SIDE) and int(bar.ours_n) == ours, "%s: ours are all counted, the reserve behind the gate too (%d of %d)" % [key, ours, d.muster.total(CrusadeMuster.OURS_SIDE)])
	t.check(d.archers_on_wall() == mini(d.muster.count(WarUnits.F2), 32), "%s: %d archers on the wall" % [key, d.archers_on_wall()])
	Dir._done(s)


## Whatever stands about the camp: [middle, half its size].
static func _camp_things(d: CrusadeDirector) -> Array:
	var out := []
	for r: Rect2 in d.field.tents():
		out.append(r)
	for g: Vector2 in WarFieldArt.STANDARDS + WarFieldArt.RACKS + WarFieldArt.fires(d.field) + [d.field.road()[0]] + WarFarm.TORCH_POSTS:
		out.append(Rect2(g - Vector2(0.3, 0.3), Vector2(0.6, 0.6)))
	return out


## Wave 1 stands in no solid of the camp and in nobody else's block, and leaves the way for the others open: every level, both towns, every commander.
static func _camp_solids(t) -> void:
	var bad := {}
	var worlds := 0
	for town: String in ["aldermere", "capital"]:
		for lv in range(1, 9):
			var believers := 198 if town == "aldermere" else floori(Conquest.population("capital") * Conquest.CRUSADE_PERCENT / 100.0)
			var who: String = WarCommander.IDS[(lv + (0 if town == "aldermere" else 2)) % WarCommander.IDS.size()]
			var s := Dir._world(lv, [lv % 3, lv % 2, lv % 2, lv % 3, (lv / 2) % 2], CrusadeMuster.make(town, believers, 0, lv, -1, [], who))
			var d: CrusadeDirector = s.d
			Dir._run(s, 0.1)
			var grid := s.grid as WalkGrid
			var things := _camp_things(d)
			var taken: Array[Vector2] = []
			var owner := PackedInt32Array()
			var k := 0
			worlds += 1
			for sq in d.halcyon:
				k += 1
				if String(d._role[sq]) != "line" or sq.current_order == WarSquad.Order.GUARD:
					continue
				var men: Array[Vector2] = []
				for p in sq.members():
					men.append(p.ground_pos)
				if sq.ranks != null:
					sq.ranks_bounds()
					for i in sq.ranks.size():
						men.append(sq.ranks.pos[i])
				for at in men:
					var why := ""
					if not grid.walkable(at):
						why = "not on open ground"
					elif absf(at.y) < WarField.GATEWAY and at.x < d.field.road()[0].x:
						why = "on the road"
					else:
						for r: Rect2 in things:
							if r.has_point(at):
								why = "in a thing of the camp"
					for j in taken.size():
						if owner[j] != k and taken[j].distance_squared_to(at) < 0.09:
							why = "in another squad"
					if why != "":
						bad["%s lv %d %s: %s" % [town, lv, who, why]] = int(bad.get("%s lv %d %s: %s" % [town, lv, who, why], 0)) + 1
				for at in men:
					taken.append(at)
					owner.append(k)
			Dir._done(s)
	t.check(worlds == 16 and bad.is_empty(), "wave 1 stands clear of everything in the camp, on every level, in both towns and under every commander (%s)" % [bad])


## Those who wait beyond the edge are nobody's: no query finds or wakes one, no mark, dust, banner or shadow is drawn for them.
static func _hidden(t) -> void:
	var s := Dir._world(1, [], muster_of("cap7"))
	var d: CrusadeDirector = s.d
	var field := s.field as EnemyField
	Dir._run(s, 1.0)
	var later := _later(d)
	var mine := {}
	var before := 0
	for sq in later:
		before += sq.alive_count()
		for p in sq.members():
			mine[p.get_instance_id()] = true
	var hit := 0
	for e in field.in_radius(Vector2(-46.0, 0.0), 6.2) + field.in_radius(Vector2(WEST, 0.0), 1.0):
		hit += 1 if mine.has(e.get_instance_id()) else 0
	var woke := field.wake_rect(Rect2(-70.0, -20.0, 29.9, 40.0)) + field.wake_radius(Vector2(-50.0, 0.0), 9.0) + field.wake_where(Rect2(-70.0, -20.0, 29.9, 40.0), func(_g: Vector2) -> bool: return true)
	t.check(hit == 0 and woke == 0, "a power aimed off the map finds nobody and wakes nobody (%d, %d)" % [hit, woke])
	var near := field.wake_nearer(Vector2(WEST, 0.0), 6.0)
	var aim := d.rank_target(WarSquad.SIDE_OURS, Vector2(WEST - 3.0, 0.0), 6.0)
	t.check((near == null or near.ground_pos.x >= WEST) and (aim.is_empty() or (aim.sq as WarSquad).ranks.pos[int(aim.i)].x >= WEST), "nor is one of them the nearest to anything, or a shooter's mark")
	for sq in later:
		if sq.ranks != null:
			d.hurt_rank(sq, 0, 0.0, &"fire")
	var after := 0
	var out := 0
	var dusty := 0
	var bannered := 0
	var drawn := 0
	for sq in later:
		after += sq.alive_count()
		out += sq.out_count()
		dusty += 1 if sq.dust_point() != Vector2.INF else 0
		bannered += 1 if sq.front_figure() != null else 0
		if sq.rank_layer != null:
			sq.rank_layer.mark_dirty()
			for i in 8:
				sq.rank_layer.tick(0.02)
			drawn += sq.rank_layer.shown_last()
	t.check(after == before and out == 0, "they are as many as they were, none awake (%d of %d, %d)" % [after, before, out])
	t.check(dusty == 0 and bannered == 0 and drawn == 0, "no dust, no banner and no rank or shadow is drawn for them (%d, %d, %d)" % [dusty, bannered, drawn])
	var marks := WarMarks.new()
	marks.zoom = 1.0
	for sq in later:
		marks.add_squad(sq)
	marks._collect()
	t.check(marks.ring_count() == 0 and marks.pennant_count() == 0, "no ring and no pennant (%d, %d)" % [marks.ring_count(), marks.pennant_count()])
	marks.free()
	# a bearer of a body still beyond the edge is whispered: he comes over alone, nobody he cannot be seen with
	var alone := true
	for b in d.bearers.duplicate():
		if d.bearer_marching(b):
			continue
		d._whisper_turns(b)
		for sq in d.ours:
			alone = alone and not later.has(sq)
	t.check(alone, "a bearer turned while his squad is beyond the edge comes over alone")
	Dir._done(s)


## Our side at the gate: the companies' ranks stand in their companies' files (more of them than Crusade War 3's front had), WarBattleLine.ROWS rows deep at a block's gap; nobody stands in the wall, in a
## solid or in another squad.
static func _our_side(t) -> void:
	for key: String in ["dev", "ald7", "cap1", "cap7", "vets"]:
		var m := muster_of(key) if key != "vets" else CrusadeMuster.make("capital", floori(Conquest.population("capital") * Conquest.CRUSADE_PERCENT / 100.0), 60, 7)
		var s := Dir._world(1, [], m)
		var d: CrusadeDirector = s.d
		Dir._run(s, 0.1)
		var in_wall := 0
		var in_solid := 0
		var files := 0
		var files3 := 0
		var men: Array = []
		var close := INF  # (the nearest two rows of one squad's ranks)
		var own := true  # (every squad's ranks are laid in its company's files)
		for sq in d.ours:
			if String(d._role[sq]) == "line":
				files3 += ceili(float(sq.started()) / float(WarFormation.ranks_of(sq.unit(), sq.started())))
				files += sq.wide_files
				if sq.ranks != null:
					own = own and sq.ranks.files == sq.wide_files
					var ys := {}
					for i in sq.ranks.size():
						ys[snappedf(sq.ranks.local[i].y, 0.01)] = true
					var keys := ys.keys()
					keys.sort()
					for k in range(1, keys.size()):
						close = minf(close, float(keys[k]) - float(keys[k - 1]))
			if sq.ranks == null:
				continue
			sq.ranks_bounds()
			for i in sq.ranks.size():
				var at := sq.ranks.pos[i]
				in_wall += 1 if at.x > WarField.WALL.position.x - 0.3 else 0
				in_solid += 1 if not (s.grid as WalkGrid).walkable(at) else 0
				men.append([at, sq])
		var inside := 0
		for a in men.size():
			for b in range(a + 1, men.size()):
				if men[a][1] != men[b][1] and (men[a][0] as Vector2).distance_squared_to(men[b][0]) < 0.06:
					inside += 1
		t.check(in_wall == 0 and in_solid == 0 and inside == 0, "%s: our ranks stand before the wall, in no solid and in nobody's place (%d, %d, %d)" % [key, in_wall, in_solid, inside])
		var rows := []  # (how deep each company is: every one of them, not the deepest)
		for c: Dictionary in d._companies:
			var deep := 0
			for sq: WarSquad in c.squads:
				for i in sq.ranks.size() if sq.ranks != null else 0:
					deep = maxi(deep, sq.row0 + sq.ranks.row_of(i) + 1)
			rows.append(deep)
		t.check(files >= files3 and own and rows == [WarBattleLine.ROWS, WarBattleLine.ROWS, WarBattleLine.ROWS], "%s: the spears' ranks have CW3's %d files or more (%d), each company %d rows deep (%s)" % [key, files3, files, WarBattleLine.ROWS, rows])
		t.near(close, WarFormation.BLOCK_GAP_Y, 0.011, "%s: their rows stand a block's gap apart" % key)
		if d.muster.archers_reserve() > 0:
			var off := true
			for sq in d.host_reserve:
				sq.ranks_bounds()
				for i in sq.ranks.size():
					var at := sq.ranks.pos[i]
					off = off and at.x > WarField.WALL.position.x + 2.0 and absf(at.y) > 2.0
			t.check(off, "%s: the reserve stands behind the wall, off the gate's lane" % key)
		Dir._done(s)


## One battle with nothing cast, watched from 0 s till every column has joined and every wave is over the ford: the times, the counts at every second, the join, the pace.
static func _the_road(t, key: String) -> void:
	var s := Dir._world(1, [], muster_of(key))
	var d: CrusadeDirector = s.d
	var total := d.muster.total(CrusadeMuster.CRUSADE_SIDE)
	if key == "dev":
		d.prophet.health = 1.0e6  # (the hours at the ford are asked for here, not whether he outlives the uncast battle: on some fields it ends before)
	Dir._run(s, 0.2)
	var w := {"starts": _starts(d), "due": 0.0, "sum_bad": 0, "bar_bad": 0, "ours_bad": 0, "off": 0, "times": {}, "last": {}, "size": {}, "watch": {}, "fast": 0, "fastest": 0.0, "joins": 0, "holes": 0, "jump": 0, "lived": {},
		"was": d.living(d.halcyon), "off_map": 0, "still": 0.0, "stillest": 0.0, "road": {}, "deep": 0}
	var fallen0 := 0
	Dir._run(s, 200.0 if key == "dev" else 196.0, func() -> void:
		_note_times(d, w)
		_note_join(d, w)
		if d.elapsed < float(w.due):
			return
		w.due = d.elapsed + 1.0
		var living := d.living(d.halcyon)
		if living + _late_group(d) + d.fallen_theirs() + d.gone_home() != total:
			w.sum_bad = int(w.sum_bad) + 1
		var here := d.third_wave_out() and d.elapsed - d.last_charge.out_at < 1.0  # (the Champion and his guard have just come)
		if not here and (int(d.war_bar().theirs_n) > living + 6 or int(d.war_bar().theirs_n) < living - 6):  # (the bar is made at a look: a few may have fallen since)
			w.bar_bad = int(w.bar_bad) + 1
		if d.living(d.ours) + d.living(d.host_reserve) + d.fallen_ours() != d.muster.total(CrusadeMuster.OURS_SIDE):
			w.ours_bad = int(w.ours_bad) + 1
		for p: Person in (s.crowd as Crowd).soldiers:
			if p.side == WarSquad.SIDE_HALCYON and p.ground_pos.x < WEST - 0.6:
				w.off_map = int(w.off_map) + 1)
	t.check(int(w.sum_bad) == 0, "%s: every second Halcyon's %d are the living, the group to come, the fallen and those gone home (%d wrong)" % [key, total, w.sum_bad])
	t.check(int(w.ours_bad) == 0, "%s: and ours the living, the reserve and the fallen (%d wrong)" % [key, w.ours_bad])
	t.check(int(w.bar_bad) == 0, "%s: the war bar reads the whole host all the way (%d wrong)" % [key, w.bar_bad])
	t.check(int(w.off_map) == 0, "%s: no figure stands off the map while the columns come on (%d)" % [key, w.off_map])
	var times: Dictionary = w.times
	for kind: String in CW3_TIMES[key]:
		var old: Array = CW3_TIMES[key][kind]
		var got: Dictionary = times.get(kind, {})
		var a := float(got.get("start", 999.0)) - float(old[0])
		var b := float(got.get("ford", -99.0)) - float(old[1])
		t.check(a <= ON_TIME and a >= -EARLY and absf(b) <= ON_TIME, "%s: the first %s stand at their CW3 place by their hour and reach the ford as they did (%+.1f s, %+.1f s)" % [key, kind, a, b])
	var kn: Dictionary = times.get("flank", {})
	t.check(float(kn.get("start", 999.0)) <= d.last_charge.earliest() and d.third_wave_out() and float(kn.get("ford", 999.0)) - d.last_charge.out_at <= KNIGHTS_TO_FORD,
		"%s: the knights stand at their place by %.0f s and are at the ford %.0f s after they set out at %.1f s (%s)" % [key, d.last_charge.earliest(), KNIGHTS_TO_FORD, d.last_charge.out_at, kn])
	t.check(int(w.joins) >= 2 and int(d.columns_left()) == 0, "%s: every column of ranks joined a block (%d joined, %d still on the road)" % [key, w.joins, d.columns_left()])
	t.check(int(w.jump) == 0 and int(w.fast) == 0, "%s: the join moves nobody faster than a run (%d ranks, the fastest %.1f) and changes no number (%d)" % [key, w.fast, w.fastest, w.jump])
	t.check(int(w.holes) == 0, "%s: the files stay whole behind the join (%d with a gap)" % [key, w.holes])
	t.check(float(w.stillest) <= 60.0, "%s: nobody stands on the road for a minute (%.1f s)" % [key, w.stillest])
	print("  great host %s: first lead at the ford's west bank %s; longest stand of a column on the road %.1f s" % [key, times, w.stillest])
	Dir._done(s)


## The CW3 place of the first body of each kind: {kind: [its first squad, the place]}.
static func _starts(d: CrusadeDirector) -> Dictionary:
	var out := {}
	for b: WarBattalion in d._cw3_at.keys():
		var sq := b.members()[0]
		var kind := String(d._role[sq])
		if not out.has(kind):
			out[kind] = [sq, d._cw3_at[b]]
	return out


static func _note_times(d: CrusadeDirector, w: Dictionary) -> void:
	for kind: String in w.starts:
		var sq: WarSquad = w.starts[kind][0]
		if not is_instance_valid(sq) or sq.offstage:
			continue
		var row: Dictionary = w.times.get(kind, {})
		if not row.has("start") and sq.lead().distance_to(w.starts[kind][1]) <= 1.5:
			row["start"] = snappedf(d.elapsed, 0.1)
		if not row.has("ford") and sq.lead().x >= WarField.STREAM_X - 3.3:
			row["ford"] = snappedf(d.elapsed, 0.1)
		w.times[kind] = row


## The columns on the road and the blocks they fall in behind: the pace of every rank for ten seconds after a block has grown, the sum before and after, the files when the men have arrived.
static func _note_join(d: CrusadeDirector, w: Dictionary) -> void:
	var living := d.living(d.halcyon)
	if living > int(w.was) and _late_group(d) == int(w.get("late", _late_group(d))):
		w.jump = int(w.jump) + 1
	w.was = living
	w["late"] = _late_group(d)
	for sq in d.halcyon:
		if sq.ranks == null:
			continue
		var id := sq.get_instance_id()
		if String(d._role[sq]) == "column":
			var at := sq.lead()
			var row: Dictionary = w.road.get(id, {"at": at, "since": d.elapsed})
			if at.distance_to(row.at) > 0.1 or sq.offstage:
				row = {"at": at, "since": d.elapsed}
			w.road[id] = row
			w.stillest = maxf(float(w.stillest), d.elapsed - float(row.since))
			continue
		var n := sq.ranks.size()
		if n > int(w.size.get(id, n)):
			w.joins = int(w.joins) + 1
			w.watch[id] = d.elapsed + 10.0
			w.last.erase(id)
		w.size[id] = n
		if not w.watch.has(id):
			continue
		sq.ranks_bounds()
		var now := sq.ranks.pos.duplicate()
		if w.last.has(id):
			var was: PackedVector2Array = w.last[id]
			var lived: PackedByteArray = w.lived.get(id, PackedByteArray())
			for i in mini(was.size(), now.size()):
				if sq.ranks.is_living(i) and i < lived.size() and lived[i] == 1:  # (A6: a man out of the ranks falls back in where he stands: his row's point while he was out is no step of his)
					var v := was[i].distance_to(now[i]) / Dir.DT
					if v > RUN:
						w.fast = int(w.fast) + 1
						w.fastest = maxf(float(w.fastest), v)
		w.last[id] = now
		var alive_now := PackedByteArray()
		alive_now.resize(now.size())
		for i in now.size():
			alive_now[i] = 1 if sq.ranks.is_living(i) else 0
		w.lived[id] = alive_now
		if d.elapsed >= float(w.watch[id]):
			w.watch.erase(id)
			w.holes = int(w.holes) + _file_holes(sq.ranks)


## How many files have an empty place before a living man (nobody of the squad being away).
static func _file_holes(r: WarRanks) -> int:
	var by := {}
	for i in r.size():
		if r.is_living(i) or r.state[i] == WarRanks.State.OUT:
			var f := r.file_of(i)
			if not by.has(f):
				by[f] = []
			(by[f] as Array).append(r.row_of(i))
	var bad := 0
	for f: int in by:
		var rows: Array = by[f]
		rows.sort()
		var first := 0
		while r.place_of(f, first) < r.first_slot:
			first += 1  # (a file whose first rows are the front's: its ranks begin behind them)
		bad += 0 if int(rows[rows.size() - 1]) == first + rows.size() - 1 else 1
	return bad


static func _kill_all(s: Dictionary, sq: WarSquad) -> void:
	var d: CrusadeDirector = s.d
	sq.wake_all_rest()  # (A6: the front at rest stands up to fall: a parked man is not on the field)
	for p in sq.members().duplicate():
		if is_instance_valid(p) and p.is_alive() and not p.parked:
			(s.field as EnemyField).kill(p, &"frenzy", Vector2.INF)
	if sq.ranks != null:
		for i in sq.ranks.size():
			if sq.ranks.is_living(i):
				d.hurt_rank(sq, i, 999.0, &"frenzy")


## A column whose block is gone falls in behind the nearest of the others.
static func _column_finds_another(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 60.0)
	var blocks: Array[WarBattalion] = []
	for b in d.battalions:
		if not b.members().is_empty() and String(d._role[b.members()[0]]) == "line" and b.members()[0].side == WarSquad.SIDE_HALCYON:
			blocks.append(b)
	var gone: Array[WarSquad] = blocks[1].members().duplicate()
	for sq in gone:
		_kill_all(s, sq)
	var left := d.columns_left()
	var men := 0
	for sq in _later(d):
		if String(d._role[sq]) == "column":
			men += sq.alive_count()
	Dir._run(s, 100.0)
	t.check(blocks.size() >= 3 and left >= 2 and men > 60 and d.columns_left() == 0 and d.gone_home() == 0, "with a block killed whole its column falls in behind another (%d columns on the road then, %d now, %d gone home)" % [left, d.columns_left(), d.gone_home()])
	Dir._done(s)


## With no footman left to fall in behind, the columns turn about and leave by the west edge: nobody fled, nobody died.
static func _column_goes_home(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 50.0)
	for sq in d.halcyon.duplicate():
		if String(d._role[sq]) == "line":
			_kill_all(s, sq)
	Dir._run(s, 1.0)
	var men := 0
	for sq in _later(d):
		if String(d._role[sq]) == "column":
			men += sq.alive_count()
	var fled := int(d._fled.values().reduce(func(a: int, b: int) -> int: return a + b, 0))
	var spirit := d.morale.theirs
	Dir._run(s, 32.0, func() -> void: d.morale.theirs = maxf(d.morale.theirs, 60.0))
	t.check(men > 60 and d.columns_left() == 0 and d.gone_home() == men, "with no footman left the columns turn about and leave the field (%d of %d gone, %d still there)" % [d.gone_home(), men, d.columns_left()])
	t.check(int(d._fled.values().reduce(func(a: int, b: int) -> int: return a + b, 0)) <= fled and spirit > 0.0, "and are not counted as fled")
	Dir._done(s)


## A road that is shut: the first pike block is held at the ford for good. The others still come on and stand in good order behind, or pass; nobody waits off the map for ever.
static func _nobody_waits_for_ever(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 200.0, func() -> void:
		d.morale.ours = maxf(d.morale.ours, 50.0)
		d.morale.theirs = maxf(d.morale.theirs, 50.0)
		for b in d.battalions:
			if not b.members().is_empty() and String(d._role[b.members()[0]]) == "hold" and b.lead().x > -15.0 and b.current_order() == WarSquad.Order.MARCH:
				b.order(WarSquad.Order.HOLD, b.lead()))
	var waiting := 0
	for sq in d.halcyon:
		waiting += 1 if sq.offstage else 0
	t.check(waiting == 0 and d.columns_left() == 0, "with the ford blocked every body still comes on (%d still beyond the edge, %d columns on the road)" % [waiting, d.columns_left()])
	Dir._done(s)


## A4 fix 1 (F1): no column waits for ever. Every column of ranks falls in within JOIN_BOUND of the end of its road, and comes on within COLUMN_BOUND of its time; every wave sets out from its
## place by its hour (ON_TIME), under each commander (the dev muster at level 5, seed 1, nothing cast; the Siege-master's lone escorts make four columns there). A wave may come on later than
## planned (the road takes one body at a time: the Siege-master's vanguard waits 8 s for his third column's tail to clear the entry) as long as it sets out on time.
static func _every_column_joins(t) -> void:
	for com: String in [WarCommander.MARSHAL, WarCommander.ZEALOT, WarCommander.SIEGE, WarCommander.HUNTER]:
		var s := CB._world(5, com)
		var d: CrusadeDirector = s.d
		TOOLS._go(s, 0.5)
		var rows: Array[Dictionary] = []
		for b: Variant in d._offstage:
			var sq: WarSquad = (b as WarBattalion).members()[0]
			var r: Dictionary = d._routes.get(b, {})
			rows.append({"b": b, "sq": sq, "col": d._columns.has(sq), "go": float(d._go_at.get(b, -1.0)), "hour": float(r.get("hour", -1.0)), "place": d._cw3_at.get(b, Vector2.INF)})
		while d.elapsed < 200.0 and d.phase == CrusadeDirector.Phase.BATTLE:
			TOOLS._go(s, 0.25)
			for w in rows:
				var b: WarBattalion = w.b
				var sq: WarSquad = w.sq
				if not w.has("on") and not d._offstage.has(b):
					w["on"] = d.elapsed
				if not w.has("on"):
					continue
				if w.col:
					if not w.has("end") and not d._columns.has(sq):
						w["end"] = d.elapsed
					if not w.has("done") and not w.has("end") and d._routes.has(b) and int(d._routes[b].get("i", 0)) >= (d._routes[b].pts as Array).size():
						w["done"] = d.elapsed
				elif not w.has("out") and w.place != Vector2.INF and sq.alive_count() > 0 and d._arrived(sq) and sq.lead().x > (w.place as Vector2).x + 1.0:
					w["out"] = d.elapsed
		var end := d.elapsed
		var join_worst := 0.0
		var col_late := 0.0
		var wave_late := 0.0
		var out_late := -INF
		var open := 0
		var line := ""
		for w in rows:
			var on := float(w.get("on", end))
			if w.col:
				col_late = maxf(col_late, on - float(w.go))
				if w.has("done"):
					join_worst = maxf(join_worst, float(w.get("end", end)) - float(w.done))
				open += 1 if w.has("done") and not w.has("end") and end - float(w.done) > JOIN_BOUND else 0  # (a column still on its road at the end is no fault)
				line += " column on %.0f (time %.0f) road done %s fell in %s;" % [on, w.go, ("%.0f" % w.done) if w.has("done") else "-", ("%.0f" % w.end) if w.has("end") else "-"]
			else:
				wave_late = maxf(wave_late, on - float(w.go))
				var hour := float(w.hour) if String(d._role.get(w.sq, "")) != "flank" else (d.last_charge.out_at if d.third_wave_out() else end)  # (the knights' is the call's)
				if float(w.hour) >= 0.0 and hour < end - ON_TIME:
					out_late = maxf(out_late, float(w.get("out", end)) - hour)
				line += " %s on %.0f (planned %.1f) out %s (hour %.0f);" % [String(d._role.get(w.sq, "?")), on, w.go, ("%.0f" % w.out) if w.has("out") else "-", w.hour]
		print("  columns and waves, %s (to %.0f s):%s" % [com, end, line])
		t.check(open == 0 and join_worst <= JOIN_BOUND, "%s: every column of ranks on the road has fallen in within %.1f s of its road's end (worst %.1f s, %d still on the road at %.0f s)" % [com, JOIN_BOUND, join_worst, open, end])
		t.check(col_late <= COLUMN_BOUND, "%s: every column comes on within %.0f s of its time (latest %.1f s)" % [com, COLUMN_BOUND, col_late])
		t.check(out_late <= ON_TIME, "%s: every wave sets out from its place by its hour, ON_TIME at most after it (latest %+.1f s; it came on at most %+.1f s after its plan)" % [com, out_late, wave_late])
		TOOLS._done(s)

## Nobody's ring or pennant lies on the ground under the wall walk (A4 fix 1): the archers stand up on the walk, and their squad's mark drawn on the plaza at the foot of a tower (night_cap7_wall.png)
## marked nobody there. Marks of men on the walk are not drawn; every other squad keeps its own.
static func _no_mark_under_the_wall(t) -> void:
	var s := Dir._world(1, [], muster_of("cap7"))
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var marks := WarMarks.new()
	marks.zoom = 1.0
	var on_walk := 0
	var squads := 0
	for list: Array in [d.ours, d.halcyon, d.host_reserve]:
		for sq: WarSquad in list:
			marks.add_squad(sq)
			squads += 1
			for p in sq.members():
				on_walk += 1 if is_instance_valid(p) and p.is_alive() and WarWallWalk.on_walk(p.ground_pos) else 0
	marks._collect()
	var under := 0
	for i in marks.ring_count():
		under += 1 if WarWallWalk.on_walk(marks.ring_at(i)) else 0
	t.check(on_walk >= 32 and under == 0 and marks.pennant_count() > 0 and marks.ring_count() > 0, "no ring lies under the %d men on the wall walk (%d), the other squads keep theirs (%d pennants for %d squads)" % [on_walk, under, marks.pennant_count(), squads])
	marks.free()
	Dir._done(s)


## A stone of a turned catapult that falls at the map's west edge hurts none of the men parked there, beyond it, nor a rank behind the veil (A4 fix 1): the later waves wait there at 84 s, level 3
## (the catapult's first level). Person.hurt passes over a parked man and WarRanks.in_radius over a veiled rank already; _stone_hurts says it at the call too, so this guards the rule rather than goes red.
static func _stone_spares_the_parked(t) -> void:
	var s := TOOLS._world(3)
	var d: CrusadeDirector = s.d
	TOOLS._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var parked: Array[Person] = []
	var health := 0.0
	var ranks := 0
	for sq in d.halcyon:
		for p in sq.members():
			if p.parked and p.is_alive() and not sq.resting(p):  # (A6: a man of the front at rest is parked on the field, not at the edge: a stone falls on him as on one awake)
				parked.append(p)
				health += p.health
		ranks += sq.ranks.veiled() if sq.ranks != null else 0  # (the ranks drawn on the map side of the veil are on the field: a stone may take them)
	var cat := d.catapult
	if cat != null:
		cat.turned = true
		for p in parked.slice(0, 6):
			d._stone_hurts(p.ground_pos, WarCatapult.STONE_R, WarCatapult.STONE_HURT)
	var after := 0.0
	for p in parked:
		after += p.health if is_instance_valid(p) and p.is_alive() else 0.0
	var ranks_after := 0
	for sq in d.halcyon:
		ranks_after += sq.ranks.veiled() if sq.ranks != null else 0
	t.check(cat != null and parked.size() > 6 and after == health and ranks_after == ranks, "a stone of a turned catapult falling at the map's edge hurts none of the men parked there (%d of them, health %.1f of %.1f) and no rank behind the veil (%d of %d)" % [parked.size(), after, health, ranks_after, ranks])
	TOOLS._done(s)


## A4 fix 1 (F0): a column of ranks walks its block's road as it is once the host is placed. It took a copy of the gate's road when it was made, before the deploy moved the host's stop: at the ford
## and the hill it walked on past its block's rear, through our line, and the foes at its ranks woke them a hundred into fighters among our men (the played rows at the ford routed at 70 s).
static func _column_keeps_its_blocks_road(t) -> void:
	var s := TOOLS._world(2)
	var d: CrusadeDirector = s.d
	d.stand()  # (the host is placed before the clock, no works)
	var cols := 0
	var same := 0
	for col in d._columns:
		var mover: Variant = d._column_for[col]
		var want: Array[Vector2] = [CrusadeDirector.GATEWAY_AT]
		want.append_array((d._routes[mover] as Dictionary).pts as Array)
		var got: Array = (d._routes[d._solo_of(col)] as Dictionary).pts
		cols += 1
		if got == want:
			same += 1
	t.check(cols > 0 and same == cols, "every column of ranks walks its own block's road (%d of %d)" % [same, cols])
	var w := {"past": 0.0, "woke": 0}
	TOOLS._go(s, 75.0, func() -> void:
		for col in d._columns:
			var mover: Variant = d._column_for.get(col)
			if mover == null or not is_instance_valid(mover) or mover.alive_count() == 0 or d._offstage.has(d._solo_of(col)):
				continue
			w.past = maxf(w.past, col.lead().x - mover.lead().x)
			w.woke = maxi(w.woke, col.alive()))
	t.check(w.past <= 0.0 and w.woke == 0, "no column on the road walks past its block (at most %.1f east of its lead) and none has a man woken among ours (%d)" % [w.past, w.woke])
	TOOLS._done(s)


## A fallen archer's place on the wall is filled from the reserve behind the gate, up the stairs, within 8 s; with no reserve left it stays empty.
static func _wall_refill(t) -> void:
	var s := Dir._world(1, [], muster_of("cap1"))
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var wall := d.archers_on_wall()
	var reserve := d.living(d.host_reserve)
	var known := {}
	for sq in d.wall_archers:
		for p in sq.members():
			known[p.get_instance_id()] = true
	var slots := {}
	for id: int in d._wall_slot:
		slots[d._wall_slot[id]] = true
	for sq in d.wall_archers:
		sq.members()[0].hurt(9999.0, Dir._foe(d, WarUnits.H1))
		sq.members()[4].hurt(9999.0, Dir._foe(d, WarUnits.H1))
	var first := {}
	var full_at := [-1.0]
	var from := d.elapsed
	Dir._run(s, 10.0, func() -> void:
		for sq in d.wall_archers:
			for p in sq.members():
				if not known.has(p.get_instance_id()) and not first.has(p.get_instance_id()):
					first[p.get_instance_id()] = p.ground_pos
		if full_at[0] < 0.0 and d.archers_on_wall() == wall and d._gliding.is_empty() and first.size() == 4:
			full_at[0] = d.elapsed - from)
	var stairs := true
	for id: int in first:
		var near := false
		for at: Vector2 in WarWallWalk.STAIRS:
			near = near or at.distance_to(first[id]) <= 0.3
		stairs = stairs and near
	t.check(wall == 32 and reserve > 20 and float(full_at[0]) >= 0.0 and float(full_at[0]) <= 8.0, "four archers fall and the wall is full again within 8 s (%.1f s, %d on it)" % [full_at[0], d.archers_on_wall()])
	t.check(first.size() == 4 and stairs and d.living(d.host_reserve) == reserve - 4, "the new ones come up at the stairs, out of the reserve (%d of them, %d left of %d)" % [first.size(), d.living(d.host_reserve), reserve])
	var held := {}
	var twice := 0
	for id: int in d._wall_slot:
		if is_instance_id_valid(id) and (instance_from_id(id) as Person).is_alive():
			twice += 1 if held.has(d._wall_slot[id]) else 0
			held[d._wall_slot[id]] = true
	t.check(twice == 0 and held == slots, "each stands in a dead man's place, none in a place that is held (%d twice)" % twice)
	t.check(d.living(d.ours) + d.living(d.host_reserve) + d.fallen_ours() == d.muster.total(CrusadeMuster.OURS_SIDE), "nobody is counted twice")
	for sq in d.host_reserve:
		for i in sq.ranks.size():
			sq.ranks.kill(i)
	var one := d.wall_archers[0].members()[0]
	one.hurt(9999.0, Dir._foe(d, WarUnits.H1))
	Dir._run(s, 10.0)
	t.check(d.archers_on_wall() == 31, "with nobody left behind the gate the place stays empty (%d)" % d.archers_on_wall())
	Dir._done(s)


## A squad whose shape changes on the way (a column forms a line) walks its ranks over to the new places: none of them is set down there.
static func _step_over(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	var last := {}
	var worst := [0.0, ""]
	Dir._run(s, 100.0, func() -> void:
		for sq in d.halcyon:
			if sq.ranks == null or sq.offstage or String(d._role[sq]) != "line":
				continue
			sq.ranks_bounds()
			for i in sq.ranks.size():
				var id := sq.get_instance_id() * 1000 + i
				if not sq.ranks.is_living(i):
					last.erase(id)  # (a man away from his rank, a figure for a while, steps back in from where he stands: from one frame to the next is what is measured)
					continue
				if last.has(id):
					var v: float = (last[id] as Vector2).distance_to(sq.ranks.pos[i]) / Dir.DT
					if v > float(worst[0]):
						worst[0] = v
						worst[1] = "%s at %.1f s, shape %d, order %d" % [sq.unit(), d.elapsed, sq.shape(), sq.current_order]
				last[id] = sq.ranks.pos[i])
	t.check(float(worst[0]) <= RUN + 0.6, "no rank of the foot is set down anywhere on the way from the camp to our line (the fastest %.1f u/s: %s)" % worst)
	Dir._done(s)


## Counts the engine's own complaints of a freed figure (a typed list searched for one): no script error, so the runner does not see them.
class FreedLog:
	extends Logger
	var n := 0

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, _type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if (code + rationale).contains("freed"):
			n += 1


## A priest who falls while his squad waits for its host beyond the map's edge is waited for no more: when the host comes past, nobody is sent to walk with it (and no list is searched for the dead man).
static func _dead_priest_waits(t) -> void:
	var s := Dir._world(1, [], CrusadeMuster.make("capital", 385, 0, 7), Town.Look.DAY)
	var d: CrusadeDirector = s.d
	var log_ := FreedLog.new()
	var waiting: Array[WarSquad] = []
	var seen := [0, 0]  # looks with a dead priest's squad sent to walk, bearers who walk again
	Dir._run(s, 1.0)
	for sq: WarSquad in d._await.keys():
		if String(d._role[sq]) == "priest":
			waiting.append(sq)
			Dir._kill(s, sq.priest)
	Dir._run(s, 1.0)
	for sq in waiting:
		d.crowd.soldiers.erase(sq.priest)
		sq.priest.free()  # (his body is let go, as the game does a while after)
	OS.add_logger(log_)
	Dir._run(s, 130.0, func() -> void:
		for sq in waiting:
			seen[0] += 1 if sq.current_order == WarSquad.Order.GUARD else 0
		seen[1] = maxi(seen[1], d.halcyon.filter(func(q: WarSquad) -> bool: return String(d._role[q]) == "bearer" and q.current_order == WarSquad.Order.GUARD).size()))
	OS.remove_logger(log_)
	t.check(waiting.size() > 0 and int(seen[1]) > 0, "%d priests fall while they wait for their hosts, which have come on by %.0f s (%d bearers walk with theirs)" % [waiting.size(), d.elapsed, int(seen[1])])
	t.check(int(seen[0]) == 0 and log_.n == 0, "nobody is sent to walk with a dead priest's host (%d looks with the order, %d complaints of a freed man)" % [int(seen[0]), log_.n])
	Dir._done(s)
