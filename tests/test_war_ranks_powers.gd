extends RefCounted
## Every power of the six gods reaches the ranks of a war host exactly as it reaches full fighters (Crusade War 4, Task A3). Two worlds with one block of sixty at the same places: in one, forty of them are ranks
## (WarRanks, woken as the powers reach for them); in the other, its twin, the same forty are Persons from the start. Each key of the tree is cast through Rules.cast at the middle of the forty, and what became of
## the sixty (dead, down, lifted, frozen, held, burning, sick, whispered, compelled, and more) is the same within one man or a tenth, on the average of five aims. Then: every waking query answers with the men it woke, the war's own twins wake
## nobody, and with no host in the field each query is the scan it was.

const FxStage := preload("res://tests/fx_stage.gd")
const DT := 0.05
const AT := Vector2(8.0, 2.0)
const FRONT := 20
const RANKS := 40
const SEED := 11

## Every cast is made at five points a hand's breadth apart, in both worlds, and the averages are compared: one man at the edge of a circle, or one step taken half a second sooner, is chance and not reach.
const AIMS := [Vector2.ZERO, Vector2(0.2, 0.0), Vector2(-0.2, 0.0), Vector2(0.0, 0.2), Vector2(0.0, -0.2)]
## Powers that leave ground behind which goes on killing: the dead are counted a second time after LONG_WATCH seconds, when the men who close the line have walked into it or round it (within three men, or a tenth).
const LASTING := ["solaris", "dragon", "windfall", "hellspark", "shatter", "cinder", "houndgate", "deathmark", "breath"]
const LONG_WATCH := 20.0

## Seconds the block is watched after a cast: 3, or what a power whose harm comes later needs.
const WATCH := 3.0
const WATCH_OF := {"deep": 13.5, "tempest": 12.0, "gravecall": 8.0, "swallow": 20.0, "cage": 31.5, "sealed": 30.5, "mirror": 20.0, "evernight": 12.0, "allroads": 8.0, "foldward": 10.0, "noleave": 10.0, "fenced": 10.0}
## Powers that work on men who go somewhere: their block marches through the click (it stands in the open for the rest).
const MARCHES := ["mirror", "allroads", "foldward", "noleave", "fenced"]
## Powers that want the dark: their field lies in a night mission.
const NIGHTS := ["dread"]
## Where a cast lands, off the middle of the forty: a line that would run along a file, half a file aside (which side of its edge the next files stand on is no matter of ranks).
const AIM := {"erase": Vector2(0.0, 0.425)}
## Powers that leave a block standing in the open field unharmed, each with why. Any other key that touches nobody fails.
const EMPTY := {
	"unseen": "it hides a patch of the town and does nothing to whoever is inside",
	"disorder": "a law on the choices of men who fight or flee: a quiet block has none to make (_laws: a rank awake in it is under it)",
	"fenced:arms_doors": "laws on striking and on doors: nobody strikes here and there is no door",
	"fenced:arms_sight": "laws on striking and on seeing: nobody strikes or looks for a foe here",
	"fenced:doors_sight": "laws on doors and on seeing: there is no door, and nobody looks for a foe here",
	"evernight": "it takes the lone, but nobody who has a ward on him, and every crusader has the sanctum's (WarSanctum.protect)",
	"anathema:cursed": "it is laid on buildings, and moves idle citizens, never soldiers",
	"anathema:hallowed": "it is laid on buildings, and calls citizens in, never soldiers",
	"voice:silence": "it hushes the town (Crowd.hush) and lays nothing on a man but the glyph over his head",
	"schism:faction": "it divides men who have no side, and a man of the war has his",
	"schism:purge": "it divides men who have no side, and a man of the war has his",
	"schism:custom": "it divides men who have no side, and a man of the war has his",
	"schism:spreading": "it divides men who have no side, and a man of the war has his",
}
## What is counted of the sixty; `dead` is who is missing at the end, the rest who has been so at any time.
const COUNTS := ["dead", "down", "lifted", "frozen", "held", "burning", "sick", "whispered", "compelled", "asleep", "confused", "scared", "frenzied", "marked", "slowed", "calmed", "bent", "bound", "strayed"]

## Counts of what comes of a power afterwards (who fell to blows with whom, who was thrown past a line): three men either way are no difference. The rest are the power's own work: one man, or a tenth.
const LOOSE := ["frenzied", "strayed"]
## The same for one power's count: the dead whom Pale Reign raises strike the men, and a blow shoves a man (seen as lifted); whom they fall upon is their doing, and the dead and the held are the reign's.
const LOOSE_FOR := {"pale": ["lifted"]}


## A director that only answers for the ranks (the real one's seams, without a battle round them).
class RigDirector extends MissionDirector:
	var war_host: WarHost
	var forgotten := 0

	func wake_rank(sq: WarSquad, i: int, why: int) -> Person:
		return war_host.wake(sq, i, why) if war_host != null else null

	func dress_woken(_sq: WarSquad, p: Person) -> void:
		ward(p)

	func forget_woken(_sq: WarSquad, _p: Person) -> void:
		forgotten += 1

	## The sanctum's ward, which every crusader of the game wears; there is no priest here, so it spares nobody.
	func ward(p: Person) -> void:
		p.deathless = _spares
		p.deathless_all = true

	func _spares(_p: Person, _kind: StringName) -> bool:
		return false


static func run(t) -> void:
	_table(t)
	_queries(t)
	_far_madman(t)
	_laws(t)
	_twins_wake_nobody(t)
	_no_hosts(t)


# --- The rig -----------------------------------------------------------------

## An empty War Field with its crowd (nobody in it), its rules and a director for the ranks.
static func world(pool := true) -> Dictionary:
	City.use(&"crusade_field")
	var fc := City.current() as WarFieldCity
	fc.field = WarField.fixed([0, 0, 0, 0, 0])
	fc.town_name = "Aldermere"
	var def := MissionBook.crusade()
	var env := EnvironmentField.new()
	var node := Node2D.new()
	env.world_parent = node
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.NIGHT
	town.build(env, ground)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var crowd := Crowd.new().setup(field, env, town, grid, node, SEED)
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd.spawn(0, 0)
	var rules := Rules.new().setup(def.default_loadout, null, env, field, crowd, town, def)
	Person.frame_no = 0
	var d := RigDirector.new()
	d.crowd = crowd
	d.rules = rules
	rules.director = d
	if pool:
		d.war_host = WarHost.new().setup(d, SEED)
	return {"env": env, "town": town, "grid": grid, "node": node, "ground": ground, "field": field, "crowd": crowd, "rules": rules, "d": d, "squads": [] as Array[WarSquad]}


static func done(s: Dictionary) -> void:
	var d: RigDirector = s.d
	if d.war_host != null:
		d.war_host.teardown()
	(s.rules as Rules).teardown()
	(s.rules as Rules).free()
	Person.frame_no = -1
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.town as Town).teardown()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.node as Node).free()
	(s.ground as Node).free()
	City.use(&"aldermere")


## A block of `front` fighters and `behind` ranks of `side`, holding its line at `at`.
static func block(s: Dictionary, front := FRONT, behind := RANKS, side := WarSquad.SIDE_HALCYON, at := AT, unit := WarUnits.H1) -> WarSquad:
	var stats := WarUnits.stats(unit)
	var squads: Array[WarSquad] = s.squads
	var sq := WarSquad.make(s.d, side, {"members": [{"unit": unit, "design": WarUnits.design(unit), "n": front, "role": "", "stats": stats}]}, at, squads.size())
	sq.hold_line = true
	for p in sq.members():
		(s.d as RigDirector).ward(p)
	if behind > 0:
		var r := WarRanks.new()
		r.setup(unit, side, WarUnits.design(unit), sq.started(), behind, 1, float(stats.health))
		var layer := WarRankLayer.new()
		layer.setup(sq, r, WarUnits.design(unit), Color.WHITE)
		(s.node as Node).add_child(layer)
		sq.attach_ranks(r, layer)
		if (s.d as RigDirector).war_host != null:
			(s.d as RigDirector).war_host.add(sq)
	sq.order(WarSquad.Order.HOLD, at)
	squads.append(sq)
	return sq


## The twin of block(): sixty fighters and no rank, standing at the very places the ranked block's sixty have (a plain squad of sixty would stand in wider rows).
static func plain_block(s: Dictionary) -> WarSquad:
	var sq := block(s, FRONT + RANKS, 0)
	var tmpl := PackedVector2Array(WarFormation.slots(WarUnits.H1, sq._shape, FRONT, false))
	tmpl.append_array(PackedVector2Array(WarFormation.depth_slots(WarUnits.H1, sq._shape, FRONT, RANKS, false)))
	sq._tmpl = tmpl
	var xs := []
	var ys := []
	for at in tmpl:
		if not xs.has(snappedf(at.x, 0.01)):
			xs.append(snappedf(at.x, 0.01))
		if not ys.has(snappedf(at.y, 0.01)):
			ys.append(snappedf(at.y, 0.01))
	sq._files.resize(tmpl.size())
	sq._ranks.resize(tmpl.size())
	for k in tmpl.size():
		sq._files[k] = xs.find(snappedf(tmpl[k].x, 0.01))
		sq._ranks[k] = ys.find(snappedf(tmpl[k].y, 0.01))
	sq._indexed = true
	for p in sq.members():
		p.ground_pos = sq.slot_of(p)
		p.post = p.ground_pos
		p.anchor = p.ground_pos
		p._sync_position()
	return sq


## One step of the world: the squads, their ranks, the host, the people, the crowd's own systems, the rules.
static func step(s: Dictionary, dt := DT, looks := true) -> void:
	Person.frame_no += 1
	for sq: WarSquad in s.squads:
		sq.step(dt)
		if sq.rank_layer != null:
			sq.rank_layer.tick(dt)
	if looks and (s.d as RigDirector).war_host != null:
		(s.d as RigDirector).war_host.step(dt)
	(s.crowd as Crowd).step_people(dt)
	(s.crowd as Crowd).advance(dt)
	(s.rules as Rules).advance(dt)


static func run_for(s: Dictionary, seconds: float, each := Callable(), looks := true) -> void:
	for i in roundi(seconds / DT):
		step(s, DT, looks)
		if each.is_valid():
			each.call()


# --- The table ---------------------------------------------------------------

## What a cast is told besides where: the other end of a lane, a way, a mode, an order.
static func _extra(key: String, at: Vector2) -> Dictionary:
	match key:
		"skylift":
			return {"to": at + Vector2(6.0, 0.0)}
		"windfall":
			return {"dir": Vector2(1.0, 0.0)}
		"mirror":
			return {"dir": Vector2(0.0, 1.0), "to": at + Vector2(4.0, 8.0)}
		"bound":
			return {"to": at + Vector2(0.0, 1.6)}
	return {"to": at + Vector2(3.0, 0.0), "dir": Vector2(1.0, 0.0)}


## The block's men now: how many are in each state (the living from the field, and the ranks, who are men too). `ever` gathers who has been in each (count's name -> the men).
static func _count(s: Dictionary, sq: WarSquad, ever: Dictionary) -> Dictionary:
	var c := {}
	for k: String in COUNTS:
		c[k] = 0
		if not ever.has(k):
			ever[k] = {}
	if not ever.has("who"):
		ever["who"] = {}  # (instance id -> the rank he came out of)
	var living := 0
	for e in (s.field as EnemyField).alive():
		var p := e as Person
		if p == null or p.side != sq.side or p.has_meta(&"decoy"):
			continue
		living += 1
		var place := sq.out_place(p)
		if place >= 0:
			ever.who[p.get_instance_id()] = "rank %d" % place
		_tick(c, ever, str(ever.who.get(p.get_instance_id(), p.get_instance_id())), {  # (a man out of the ranks is the same man when he is back in them, or has taken a place of the front: never counted twice)
			"down": p.is_down(),
			"lifted": p.state == DummyEnemy.State.PULLED or p.state == DummyEnemy.State.KNOCKBACK or p._alt > 0.0,
			"frozen": p.is_frozen() or p.is_dreaded() or p.wait > 0.0,
			"held": p.held_by_god(),
			"burning": p.burning() or p.scorched_left > 0.0,
			"sick": p.sick_left > 0.0 or p.home_sick or p._ill_left > 0.0,
			"whispered": p.whisper_held() or p.mind == Person.Mind.WHISPERED,
			"compelled": p.mind == Person.Mind.COMPELLED,
			"asleep": p.is_asleep(),
			"confused": p.mind == Person.Mind.CONFUSED,
			"scared": p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE,
			"frenzied": p.mind == Person.Mind.FIGHT,
			"marked": not p.statuses.is_empty() or not p.carried_laws.is_empty() or p.law != null,
			"slowed": _slowed(p, sq),
			"calmed": p.fearless_left > 0.0,
			"bent": p.roads_bent(),
			"bound": _bound(s.crowd, p),
			"strayed": _strayed(s, sq, p.ground_pos),
		})
	if sq.ranks != null:
		living += sq.ranks.count_alive()
		var word := sq.ranks.held_left() > 0.0
		for i in sq.ranks.size():
			if sq.ranks.is_living(i):
				_tick(c, ever, "rank %d" % i, {"compelled": word, "held": word, "strayed": _strayed(s, sq, sq.rank_world(i))})
	c.dead = FRONT + RANKS - living
	return c


static func _tick(c: Dictionary, ever: Dictionary, man: String, states: Dictionary) -> void:
	for k: String in states:
		if states[k]:
			c[k] += 1
			ever[k][man] = true


## Whether a man at `at` has strayed: off the ground the block stood on, or, of a block on the march, away from it.
static func _strayed(s: Dictionary, sq: WarSquad, at: Vector2) -> bool:
	var ground: Rect2 = s.ground0
	return not Rect2(ground.position + sq.lead() - (s.lead0 as Vector2), ground.size).has_point(at)


## Whether a law lets `p` leave nowhere.
static func _bound(crowd: Crowd, p: Person) -> bool:
	for z in crowd.laws:
		if z.members.has(p):
			return true
	return false


static func _slowed(p: Person, sq: WarSquad) -> bool:
	for id: Variant in p.pace_holds:
		if int(id) != sq.get_instance_id() and float(p.pace_holds[id]) < 0.999:
			return true
	return false


## One cast of `key` on the block, its forty as ranks or (the twin) awake from the start: what became of it.
static func cast_on_block(key: String, mode: String, twin: bool, off := Vector2.ZERO) -> Dictionary:
	var s := world(not twin)
	var sq := plain_block(s) if twin else block(s)
	var d: RigDirector = s.d
	run_for(s, 0.5)
	var mid := _middle(sq)
	s["ground0"] = _ground(sq)
	s["lead0"] = sq.lead()
	(s.crowd as Crowd).night_mission = NIGHTS.has(key)
	for p in sq.members():  # (every man on his very place, as a rank is: what differs afterwards is no half step he had already taken)
		var home := sq.slot_of(p)
		if home != Vector2.INF:
			p.ground_pos = home
			p._sync_position()
	var bf := FxStage.make(7)
	var ctx := bf.ctx
	ctx.env = s.env
	ctx.field = s.field
	ctx.crowd = s.crowd
	ctx.rules = s.rules
	var rules: Rules = s.rules
	rules.free_play = true
	rules.loadout = PackedStringArray([key])
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline: return FxTimeline.cast(sc, ctx, g, e)
	var why := [""]
	rules.cast_refused.connect(func(_slot: int, reason: String) -> void: why[0] = reason)
	var at: Vector2 = mid + AIM.get(key, Vector2.ZERO)
	if key == "raise" or key == "walker" or key == "gravetide" or key == "serpent":
		var body: Person = null
		for p in sq.members():
			if int(sq._slot_of[p]) < FRONT and (body == null or p.ground_pos.distance_to(mid) < body.ground_pos.distance_to(mid) - 0.01):
				body = p
		at = body.ground_pos
		(s.field as EnemyField).kill(body, &"mob")
		run_for(s, 0.5)
	if MARCHES.has(key):
		sq.shape_from = func() -> int: return WarFormation.Shape.LINE  # (the block goes as it stands)
		sq.order(WarSquad.Order.CHARGE if key == "fenced" else WarSquad.Order.MARCH, sq.lead() + Vector2(14.0, 0.0))
		at = sq.lead() + Vector2(1.5, 0.0)
	at += off
	var extra := _extra(key, at)
	if key == "whisper":
		extra = {"order": "attack", "foe": _whisper_foe(sq, at)}
	if mode != "":
		extra["mode"] = mode
	var fx: FxTimeline = rules.cast(0, at, extra)
	var ever := {}
	var c := _count(s, sq, ever)
	var most := {}
	if fx != null:
		var secs: float = WATCH_OF.get(key, WATCH)
		var late := LONG_WATCH if LASTING.has(key) else 0.0
		for i in roundi(maxf(secs, late) / DT):
			if i == roundi(secs / DT):
				most = _most(c, ever)
			step(s, DT)
			for child: Variant in ctx.overhead.get_children():
				if is_instance_valid(child) and child is FxTimeline and not (child as Node).is_queued_for_deletion():
					(child as FxTimeline)._process(DT)
			c = _count(s, sq, ever)
	if most.is_empty():
		most = _most(c, ever)
	most["late"] = _most(c, ever)
	most["why"] = why[0]
	most["cast"] = fx != null
	most["secs"] = fx.duration if fx != null else 0.0
	FxStage.drop(bf)
	done(s)
	return most


## The counts so far: who has ever been so, and who is missing now.
static func _most(c: Dictionary, ever: Dictionary) -> Dictionary:
	var out := {}
	for k: String in COUNTS:
		out[k] = (ever[k] as Dictionary).size()
	out.dead = c.dead
	return out


## The middle of the forty places behind the front (the ranks', and the same men's of the twin).
static func _middle(sq: WarSquad) -> Vector2:
	var sum := Vector2.ZERO
	for at in WarFormation.depth_slots(WarUnits.H1, sq._shape, FRONT, RANKS, false):
		sum += sq.lead() + Vector2(-sq.facing.y, sq.facing.x) * at.x - sq.facing * at.y
	return sum / float(RANKS)


## The ground the block stands on when the power is cast, with a margin of one unit: whoever is off it has strayed.
static func _ground(sq: WarSquad) -> Rect2:
	var box := Rect2(sq.lead(), Vector2.ZERO)
	for at in WarFormation.slots(WarUnits.H1, sq._shape, FRONT, false):
		box = box.expand(sq.lead() + Vector2(-sq.facing.y, sq.facing.x) * at.x - sq.facing * at.y)
	for at in WarFormation.depth_slots(WarUnits.H1, sq._shape, FRONT, RANKS, false):
		box = box.expand(sq.lead() + Vector2(-sq.facing.y, sq.facing.x) * at.x - sq.facing * at.y)
	return box.grow(1.0)


static func _whisper_foe(sq: WarSquad, at: Vector2) -> Person:
	var foe: Person = null
	for p in sq.members():
		if foe == null or p.ground_pos.distance_to(at) > foe.ground_pos.distance_to(at):
			foe = p
	return foe


## Every key of the tree in every mode it has. KAK_KEYS=smite,voice in the environment casts only those (a power being worked on).
static func _table(t) -> void:
	var only := OS.get_environment("KAK_KEYS").split(",", false)
	print("  key                  cast  %s" % " ".join(PackedStringArray(COUNTS)))
	for spot: Dictionary in GodTree.spots():
		var key := String(spot.key)
		if key == "" or (not only.is_empty() and not only.has(key)):
			continue
		for m: Dictionary in PowerBook.get_power(key).get("modes", [{}]):
			_row(t, key, String(m.get("key", "")))


static func _row(t, power: String, mode: String) -> void:
	var key := power + (":" + mode if mode != "" else "")
	var got := _over_aims(power, mode, false)
	var twin := _over_aims(power, mode, true)
	var row := PackedStringArray()
	var off := PackedStringArray()
	var hit := 0.0
	for k: String in COUNTS:
		var a: float = got[k]
		var b: float = twin[k]
		hit += maxf(a, b)
		row.append("%s/%s" % [_num(a), _num(b)])
		if absf(a - b) > maxf(3.0 if LOOSE.has(k) or LOOSE_FOR.get(power, []).has(k) else 1.0, b * 0.1) + 0.001:
			off.append("%s %s, twin %s" % [k, _num(a), _num(b)])
	print("  %-20s %-5s %s (%.1f s)%s" % [key, "yes" if got.cast else "NO:" + String(got.why), " ".join(row), got.secs, "  <-- " + ", ".join(off) if not off.is_empty() else ""])
	t.check(bool(got.cast) == bool(twin.cast), "%s is cast on the ranks as on the twin (%s / %s)" % [key, got.why, twin.why])
	t.check(off.is_empty(), "%s reaches the ranks as it reaches fighters: %s" % [key, ", ".join(off)])
	if LASTING.has(power):
		var late := PackedStringArray()
		var missed := PackedStringArray()
		for k: String in COUNTS:
			var a: float = got.late[k]
			var b: float = twin.late[k]
			late.append("%s/%s" % [_num(a), _num(b)])
			if absf(a - b) > maxf(3.0, b * 0.1) + 0.001:
				missed.append("%s %s, twin %s" % [k, _num(a), _num(b)])
		print("  %-20s %d s   %s%s" % ["", LONG_WATCH, " ".join(late), "  <-- " + ", ".join(missed) if not missed.is_empty() else ""])
		t.check(missed.is_empty(), "%s goes on among the ranks as among fighters for %d s: %s" % [key, LONG_WATCH, ", ".join(missed)])
	if EMPTY.has(key):
		t.check(hit == 0.0, "%s is listed as touching nobody here (%s), and touches nobody" % [key, EMPTY[key]])
	else:
		t.check(hit > 0.0, "%s touches the block (or is listed with a reason)" % key)


## The averages of one cast over the AIMS (cast: at every one of them).
static func _over_aims(power: String, mode: String, twin: bool) -> Dictionary:
	var out := {"cast": true, "why": "", "secs": 0.0, "late": {}}
	for k: String in COUNTS:
		out[k] = 0.0
		out.late[k] = 0.0
	for off: Vector2 in AIMS:
		var one := cast_on_block(power, mode, twin, off)
		for k: String in COUNTS:
			out[k] += float(one[k]) / AIMS.size()
			out.late[k] += float(one.late[k]) / AIMS.size()
		out.secs = maxf(out.secs, one.secs)
		if not one.cast:
			out.cast = false
			out.why = one.why
	return out


## 4 as "4", 4.2 as "4.2".
static func _num(v: float) -> String:
	return str(roundi(v)) if absf(v - roundf(v)) < 0.05 else "%.1f" % v


# --- The queries -------------------------------------------------------------

## Each waking query answers with the men it woke, wakes all of its area and nobody outside it.
static func _queries(t) -> void:
	for what: String in ["in_radius", "in_rect", "in_rects", "in_lane", "in_cone", "freeze_radius", "knock_from", "pull", "pull_near", "pull_cone", "wake_nearest", "wake_nearest_within", "wake_nearer"]:
		var s := world()
		var sq := block(s)
		run_for(s, 0.5)
		var field: EnemyField = s.field
		var mid := sq.ranks.centroid()
		var at0 := PackedVector2Array()
		for i in sq.ranks.size():
			at0.append(sq.rank_world(i))
		var before := field.alive().size()
		var got: Array = []
		var want := func(_g: Vector2) -> bool: return false
		match what:
			"in_radius":
				got = field.in_radius(mid, 1.6)
				want = func(g: Vector2) -> bool: return g.distance_to(mid) <= 1.6
			"in_rect":
				var r := Rect2(mid - Vector2(1.0, 2.0), Vector2(2.0, 4.0))
				got = field.in_rect(r)
				want = func(g: Vector2) -> bool: return r.has_point(g)
			"in_rects":
				var rects: Array[Rect2] = [Rect2(mid, Vector2(1.5, 1.5)), Rect2(mid - Vector2(1.5, 1.5), Vector2(1.0, 1.0))]
				got = field.in_rects(rects)
				want = func(g: Vector2) -> bool: return rects[0].has_point(g) or rects[1].has_point(g)
			"in_lane":
				var dir := Vector2(1.0, 1.0).normalized()
				got = field.in_lane(mid, dir, 0.8, -2.0, 2.0)
				want = func(g: Vector2) -> bool: return absf((g - mid).dot(dir)) <= 2.0 and absf((g - mid).dot(dir.orthogonal())) <= 0.8
			"in_cone":
				got = field.in_cone(mid, Vector2(0.0, 1.0), 3.0, 0.5)
				want = func(g: Vector2) -> bool: return EnemyField.cone_has(g, mid, Vector2(0.0, 1.0), 3.0, 0.5)
			"freeze_radius":
				var n := field.freeze_radius(mid, 1.6, 2.0)
				for e in field.alive():
					if e.is_frozen():
						got.append(e)
				t.check(n == got.size() and n > 3, "freeze_radius counts the men it woke and froze (%d)" % n)
				want = func(g: Vector2) -> bool: return g.distance_to(mid) <= 1.6
			"knock_from":
				field.knock_from(mid, 0.0, 1.6, 3.0)
				want = func(g: Vector2) -> bool: return g.distance_to(mid) <= 1.6
			"pull":
				field.pull(mid, 1.6, 2.0, 0.0, DT)
				want = func(g: Vector2) -> bool: return g.distance_to(mid) <= 1.6
			"pull_near":
				field.pull_near(mid, 1.6, 2.0, 0.0, DT)
				want = func(g: Vector2) -> bool: return g.distance_to(mid) <= 1.6
			"pull_cone":
				field.pull_cone(mid, Vector2(0.0, 1.0), 3.0, 0.5, 2.0, 0.5, DT)
				want = func(g: Vector2) -> bool: return EnemyField.cone_has(g, mid, Vector2(0.0, 1.0), 3.0, 0.5)
			"wake_nearest":
				var n := field.wake_nearest(mid, 5)
				t.check(n == 5 and sq.ranks.count_alive() == RANKS - 5, "wake_nearest wakes the five nearest and no other (%d)" % n)
				done(s)
				continue
			"wake_nearest_within":
				var far := field.wake_nearest(mid + Vector2(0.0, 14.0), 5, 2.0)
				var close := field.wake_nearest(mid, 5, 0.75)
				var in_reach := 0
				for g in at0:
					in_reach += int(g.distance_to(mid) <= 0.75)
				t.check(far == 0 and in_reach > 0 and close == mini(in_reach, 5) and sq.ranks.count_alive() == RANKS - close, "asked with a reach it wakes nobody beyond it (%d far off; %d near, %d stood there)" % [far, close, in_reach])
				done(s)
				continue
			"wake_nearer":
				var p := field.wake_nearer(mid, 2.0)
				t.check(p != null and sq.ranks.count_alive() == RANKS - 1 and field.wake_nearer(mid + Vector2(12.0, 0.0), 2.0) == null, "wake_nearer wakes the one nearest rank, and nobody out of reach")
				done(s)
				continue
		var woken := field.alive().size() - before
		var should := 0
		var wrong := 0
		for i in sq.ranks.size():
			var inside: bool = want.call(at0[i])
			should += int(inside)
			wrong += int(inside == sq.ranks.is_living(i))
		t.check(should >= 3 and woken == should and wrong == 0, "%s wakes the ranks in its area and nobody else (%d of %d, %d wrong)" % [what, woken, should, wrong])
		if not got.is_empty():
			var missing := 0
			for p in sq.members():
				if sq.out_place(p) >= 0 and not got.has(p):
					missing += 1
			t.check(missing == 0, "%s answers with every man it woke (%d missing)" % [what, missing])
		done(s)


## A maddened man looks no further than he can see: one who raves far from a block wakes nobody in it, one who raves in it finds the rank beside him.
static func _far_madman(t) -> void:
	var s := world()
	var sq := block(s)
	run_for(s, 0.5)
	var crowd: Crowd = s.crowd
	var mid := sq.ranks.centroid()
	var far := crowd.add_soldier(mid + Vector2(0.0, 14.0))
	var near := crowd.add_soldier(mid)
	var none := crowd.madness._nearest_soldier(far)
	var stood := sq.ranks.count_alive()
	var next := crowd.madness._nearest_soldier(near)
	t.check(none == null and stood == RANKS, "a madman far off finds nobody and wakes nobody (%d of %d stand)" % [stood, RANKS])
	t.check(next != null and sq.out_place(next) >= 0 and sq.ranks.count_alive() == RANKS - 1, "one in the ranks goes for the man beside him, and only he wakes (%d stand)" % sq.ranks.count_alive())
	done(s)


## A law holds by the ground a man stands on: a rank that wakes in one is under it like any man beside him.
static func _laws(t) -> void:
	var s := world()
	var sq := block(s)
	run_for(s, 0.5)
	var crowd: Crowd = s.crowd
	crowd.add_law(LawZone.circle(sq.ranks.centroid(), 2.0, [LawZone.DISORDER], 10.0))
	var near := (s.d as RigDirector).wake_rank(sq, sq.ranks.nearest(sq.ranks.centroid(), 2.0), WarSquad.Wake.CONTACT)
	var far := (s.d as RigDirector).wake_rank(sq, sq.ranks.size() - 1, WarSquad.Wake.CONTACT)
	t.check(crowd.in_law(near, LawZone.DISORDER) and not crowd.in_law(far, LawZone.DISORDER), "a rank awake under a law is under it, one awake beside it is not")
	done(s)


## The war's own twins and the counts wake nobody, and neither does the aim's preview.
static func _twins_wake_nobody(t) -> void:
	var s := world()
	var sq := block(s)
	run_for(s, 0.5)
	var field: EnemyField = s.field
	var mid := sq.ranks.centroid()
	var before := field.alive().size()
	var f := field.fighters_in_radius(mid, 30.0).size() + field.fighters_in_rect(Rect2(mid - Vector2(30.0, 30.0), Vector2(60.0, 60.0))).size()
	t.check(f == FRONT * 2 and field.alive().size() == before, "the twins answer with the fighters and wake nobody (%d)" % f)
	t.check(field.count_in_radius(mid, 30.0, WarSquad.SIDE_HALCYON) == FRONT + RANKS and field.count_in_radius(mid, 30.0, 0) == FRONT + RANKS and field.count_in_radius(mid, 30.0, WarSquad.SIDE_OURS) == 0
		and field.alive().size() == before, "count_in_radius counts the ranks and wakes nobody")
	field.peeking = true
	var seen := field.in_radius(mid, 30.0).size()
	field.peeking = false
	t.check(seen == FRONT and field.alive().size() == before, "a preview's look wakes nobody")
	t.check(field.wake_radius(mid + Vector2(15.0, 0.0), 3.0) == 0 and field.alive().size() == before, "a power beside the block wakes nobody")
	done(s)


## With no host in the field every query is the scan it was: the same units in the same order, on a crowd scattered over the map.
static func _no_hosts(t) -> void:
	var s := world(false)
	var field: EnemyField = s.field
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in 160:
		(s.crowd as Crowd).add_soldier(Vector2(dice.randf_range(-20.0, 20.0), dice.randf_range(-15.0, 15.0)))
	var all := field.alive()
	var bad := 0
	for i in 40:
		var at := Vector2(dice.randf_range(-20.0, 20.0), dice.randf_range(-15.0, 15.0))
		var r := dice.randf_range(0.5, 8.0)
		var dir := Vector2.from_angle(dice.randf() * TAU)
		var rect := Rect2(at, Vector2(r, r * 0.5))
		var circle: Array = []
		var box: Array = []
		var lane: Array = []
		var cone: Array = []
		for e in all:
			var rel := e.ground_pos - at
			if e.ground_pos.distance_squared_to(at) <= r * r:
				circle.append(e)
			if EnemyField.cone_has(e.ground_pos, at, dir, r, 0.6) and e.ground_pos.distance_squared_to(at) <= r * r:
				cone.append(e)
			if rel.dot(dir) >= 0.0 and rel.dot(dir) <= r and absf(rel.dot(dir.orthogonal())) <= 1.0:
				lane.append(e)
			if e.ground_pos.x >= rect.position.x and e.ground_pos.x <= rect.end.x and e.ground_pos.y >= rect.position.y and e.ground_pos.y <= rect.end.y:
				box.append(e)
		bad += int(field.in_radius(at, r) != circle) + int(field.in_rect(rect) != box) + int(field.in_lane(at, dir, 1.0, 0.0, r) != lane) + int(field.in_cone(at, dir, r, 0.6) != cone)
	t.check(field.rank_hosts.is_empty() and bad == 0, "with no host in the field every query is the plain scan (%d differ)" % bad)
	done(s)
