extends RefCounted
## The Crusade's battle by night as it is shown (docs/superpowers/specs/2027-01-02-kak-war-night-look-design.md): the field's fires, the torches in the men's hands, the arrows that burn and the light of
## all of them. None of it is read by a rule.

const CDT := preload("res://tests/test_crusade_director.gd")
const DT := 0.1


static func run(t) -> void:
	_fires(t)
	_bearers(t)
	_carried(t)
	_same_man(t)
	_falls(t)
	_out_of_hand(t)
	_sparing(t)
	_won(t)
	_light(t)
	_arrows_burn(t)
	_bowls(t)
	_gold_is_cloth(t)
	_again(t)


static func _fires(t) -> void:
	var f := WarField.new()
	var w := WarFire.new().setup(f, true)
	var c := w.counts()
	var hay := w._flames.filter(func(x: Dictionary) -> bool: return x.has("hay") or x.has("stead")).size()  # (they burn once the war's mood says so)
	t.check(c.flames == w._flames.size() - hay and c.smokes == 3 and c.puffs == 3 * WarFire.PUFFS, "every fire of the field burns (%s)" % c)
	var posts := w._flames.filter(func(x: Dictionary) -> bool: return x.has("post")).size()
	var gate := w._flames.filter(func(x: Dictionary) -> bool: return x.get("gate", false)).size()
	t.check(posts > 0 and gate > 0, "some on the bridge (%d), some at the gate (%d)" % [posts, gate])
	var before := w.written
	for i in 100:
		w._process(1.0 / 60.0)
	t.check(w.written == before, "they burn without a slot written anew")
	var lit: Array[bool] = []
	lit.resize(posts)
	w.set_posts(lit)
	t.check(w.counts().flames == c.flames - posts, "the bridge's fires go out")
	lit.fill(true)
	w.set_posts(lit)
	t.check(w.counts().flames == c.flames, "and burn again")
	w.set_gate(0)
	t.check(w.counts().flames == c.flames - gate + WarCurtain.flames(0).size() - WarCurtain.TOWERS.size(), "the gate's fall with it")
	w.free()
	var day := WarFire.new().setup(f, false)
	t.check(day.counts() == c, "by day the same fires burn")
	day.free()
	var img := WarFire.sheet().get_image()
	for i in WarFire.SIZES.size():
		var cell := WarFire.cell(WarFire.SIZES[i])
		var high := 0
		var same := 0
		var last: PackedByteArray
		for p in WarFire.PICTURES:
			var one := img.get_region(Rect2i(p * cell.x, int(WarFire.rows()[i].x), cell.x, cell.y))
			var used := one.get_used_rect()
			high = maxi(high, used.size.y)
			t.check(used.end.y > cell.y - WarFire.UNDER and used.end.y <= cell.y and used.position.x > 0 and used.end.x < cell.x, "size %.1f, picture %d: it stands on its foot and is whole (%s of %s)" % [WarFire.SIZES[i], p, used, cell])
			same += int(one.get_data() == last)
			last = one.get_data()
		t.check(high >= roundi(8.0 * WarFire.SIZES[i]) and same == 0, "size %.1f: %d px high at the most, no picture twice running" % [WarFire.SIZES[i], high])


static func _bearers(t) -> void:
	var heads := {}
	var others := {}
	var n := 0
	for look in WarNight.NUMBERS:
		if WarNight.bears(look):
			n += 1
			heads[look % 5] = true
			others[look % 4] = true
	t.check(WarNight.on and n * 10 == WarNight.NUMBERS, "one man in ten carries a torch (%d of %d)" % [n, WarNight.NUMBERS])
	t.check(heads.size() == 5 and others.size() == 4 and not WarNight.bears(-1), "under every headgear, and nobody without a number")
	var dealt := 0
	for salt in 40:
		for k in 150:
			dealt += int(WarNight.bears(WarRanks.look_for(salt, k)))
	t.check(dealt > 480 and dealt < 720, "and so it is among forty companies of 150 (%d of 6000)" % dealt)
	for kind: String in WarNight.CARRY:
		var right := WarNight.hand(kind, PeopleArt.Facing.SE)
		t.check(WarNight.hand(kind + "~3", PeopleArt.Facing.SW).x == -right.x and right.y < 0.0 and WarNight.carries(kind + "~2"), "%s turns about, and so does his hand" % kind)
	t.check(not WarNight.carries("champion") and not WarNight.carries("prophet") and not WarNight.carries("villager_m"), "no captain and no townsman carries one")


## How many ought to carry one now: [in the ranks, out of them].
static func _ought(d: CrusadeDirector) -> Array:
	var ranked := 0
	var fighters := 0
	for list: Array in [d.halcyon, d.ours, d.host_reserve, d.wall_archers]:
		for sq: WarSquad in list:
			for l: WarRankLayer in [sq.rank_layer, sq.rest_layer]:
				if not is_instance_valid(l) or not WarNight.carries(l._design):
					continue
				var r := l._ranks
				for i in r.size():
					ranked += int(r.is_living(i) and WarNight.bears(r.look[i]) and (l._fade.is_empty() or (r.pos[i].x >= r.veil_x and l._fade[i] > 0.0)) and i < l._rel.size())
			for p in sq.members():
				fighters += int(is_instance_valid(p) and p.is_alive() and not p.parked and p.visible and WarNight.bears(p.war_look) and WarNight.carries(p.design_wanted))
	return [ranked, fighters]


static func _slots_of(w: WarTorches) -> Array:
	var all := []
	for id: int in w._blocks:
		for x in (w._blocks[id] as WarTorches.Block).slots:
			if x >= 0:
				all.append(x)
	for id: int in w._men:
		if (w._men[id] as WarTorches.Man).slot >= 0:
			all.append((w._men[id] as WarTorches.Man).slot)
	for v: Vector2 in w._fallen + w._stuck:
		all.append(int(v.x))
	return all


static func _carried(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var w := d.torches
	t.check(w != null and WarTorches.here == w, "a night battle has its torches")
	if w == null:
		CDT._done(s)
		return
	var worst := 0
	var twice := 0
	var seen := [0]
	for k in 12:
		CDT._run(s, 1.0, func() -> void: w.step(DT))
		var ought := _ought(d)
		var c := w.counts()
		worst = maxi(worst, absi(c.carried - ought[0] - ought[1]))
		seen[0] = maxi(seen[0], c.carried)
		var all := _slots_of(w)
		var one := {}
		for x: int in all:
			one[x] = true
		twice += all.size() - one.size()
		t.check(all.size() + int(c.free) + int(c.bowls) + int(c.lanterns) == WarTorches.CAP, "second %d: every slot is in use or free (%s)" % [k, c])
	t.check(seen[0] > 10 and worst <= 2, "every bearer carries his (%d at the most, off by %d at the worst moment)" % [seen[0], worst])
	t.check(twice == 0, "no slot is two men's")
	# A block that stands writes nothing, whatever its breath.
	var l: WarRankLayer = null
	for sq: WarSquad in d.halcyon + d.ours:
		if l == null and is_instance_valid(sq.rank_layer) and w._blocks.has(sq.rank_layer.get_instance_id()) and (w._blocks[sq.rank_layer.get_instance_id()] as WarTorches.Block).slots.count(-1) < (w._blocks[sq.rank_layer.get_instance_id()] as WarTorches.Block).slots.size():
			l = sq.rank_layer
	t.check(l != null, "(a block with a bearer)")
	if l != null:
		w.layer_laid(l)
		var before := w.written
		for k in 20:
			w.layer_laid(l)
		t.check(w.written == before, "a block laid anew in the same places costs no slot")
		l.position += Vector2(7.0, 3.0)
		w.step(0.0)
		var b: WarTorches.Block = w._blocks[l.get_instance_id()]
		t.check(w._anchors[b.anchor] == l.position, "a block that goes on takes its torches with it, by one number")
	CDT._done(s)
	t.check(WarTorches.here == null, "and after the battle there are none")
	var day := CDT._world(1, [], null, Town.Look.DAY)
	t.check((day.d as CrusadeDirector).torches == null and WarTorches.here == null, "nor by day")
	CDT._done(day)
	WarNight.on = false
	var old := CDT._world(1)
	t.check((old.d as CrusadeDirector).torches == null, "nor with --night=old")
	CDT._done(old)
	WarNight.on = true


## A bearer in the ranks of a block on the field: [squad, rank], or [].
static func _bearer(d: CrusadeDirector) -> Array:
	for sq: WarSquad in d.halcyon + d.ours:
		if sq.ranks == null or not is_instance_valid(sq.rank_layer) or not WarNight.carries(sq.rank_layer._design):
			continue
		for i in sq.ranks.size():
			if sq.ranks.is_living(i) and WarNight.bears(sq.ranks.look[i]) and (sq.rank_layer._fade.is_empty() or sq.rank_layer._fade[i] >= 1.0):
				return [sq, i]
	return []


static func _same_man(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var w := d.torches
	CDT._run(s, 2.0, func() -> void: w.step(DT))
	var who := _bearer(d)
	t.check(not who.is_empty(), "(a bearer in the ranks)")
	if not who.is_empty():
		var sq: WarSquad = who[0]
		var was: Dictionary = w.counts()
		var p := d.war_host.wake(sq, who[1], WarSquad.Wake.POWER)
		w.step(0.0)
		var now: Dictionary = w.counts()
		t.check(p != null and WarNight.bears(p.war_look) and now.carried == was.carried and now.fighters == was.fighters + 1, "he wakes out of the ranks, and his torch is his in the same frame (%s, %s)" % [was, now])
		t.check(now.fallen == was.fallen, "and none falls for it")
		p.war_look = 0 if not WarNight.bears(0) else 1
		w.step(0.0)
		t.check(w.counts().fighters == was.fighters, "a figure that becomes another man gives it up")
	CDT._done(s)


static func _falls(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var w := d.torches
	CDT._run(s, 2.0, func() -> void: w.step(DT))
	var who := _bearer(d)
	if not who.is_empty():
		var sq: WarSquad = who[0]
		sq.ranks.kill(who[1])
		sq.rank_layer.record_now()
		t.check(w.counts().fallen == 1, "a bearer killed in the ranks lets his torch fall (%s)" % w.counts())
		var next := _bearer(d)
		if not next.is_empty():
			var p := d.war_host.wake(next[0], next[1], WarSquad.Wake.POWER)
			w.step(0.0)
			p.state = DummyEnemy.State.DEAD
			w.step(0.0)
			t.check(w.counts().fallen == 2, "and so does one killed as a fighter")
			w.step(WarTorches.SCAN)
			w.step(0.0)
			t.check(w.counts().fallen == 2, "once, however long he lies there")
		next = _bearer(d)
		if not next.is_empty():
			var p := d.war_host.wake(next[0], next[1], WarSquad.Wake.POWER)
			p.state = DummyEnemy.State.DEAD
			w.step(0.0)
			t.check(w.counts().fallen == 3, "and one whom a power wakes and kills in one call")
		w.step(WarTorches.FALLEN + WarTorches.SMOKE + 0.1)
		t.check(w.counts().fallen == 0, "they burn out")
	for k in 60:
		w.drop(Vector2(float(k) * 20.0, 900.0))
	t.check(w.counts().fallen == WarTorches.FALLEN_MOST, "sixty at once: %d burn" % WarTorches.FALLEN_MOST)
	WarLand.here = (City.current() as WarFieldCity).field  # (a headless run has none)
	var wet := Vector2.INF
	for k in 200:
		var g := Vector2(WarField.STREAM_X + WarField.STREAM_W * 0.5, -20.0 + 0.2 * float(k))
		if wet == Vector2.INF and WarLand.wet(g):
			wet = g
	t.check(wet != Vector2.INF, "(the river)")
	w.step(20.0)
	w.drop(Iso.ground_to_screen(wet))
	w.stuck(wet)
	w.drop(Vector2.INF)
	t.check(w.counts().fallen == 0 and w.counts().stuck == 0, "nothing burns on the water")
	WarLand.here = null
	for k in 60:
		w.stuck(Vector2(20.0, float(k) * 0.1))
	t.check(w.counts().stuck == WarTorches.STUCK_MOST, "at most %d arrows burn in the ground" % WarTorches.STUCK_MOST)
	CDT._done(s)


## Who is thrown to the ground or into the air has no torch in his hand, and finds it no more.
static func _out_of_hand(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var w := d.torches
	CDT._run(s, 2.0, func() -> void: w.step(DT))
	t.check(w.process_priority > 0, "the torches follow the men's step of the same frame")
	for how: String in ["up", "down"]:
		var who := _bearer(d)
		t.check(not who.is_empty(), "(a bearer)")
		if who.is_empty():
			continue
		var p := d.war_host.wake(who[0], who[1], WarSquad.Wake.POWER)
		p.modulate.a = 0.25
		w.step(0.0)
		var m: WarTorches.Man = w._men.get(p.get_instance_id())
		t.check(m != null and m.slot >= 0 and m.fade == 0.25, "%s: a man who fades in brings his torch with him, as faint as he is" % how)
		p.modulate.a = 1.0
		w.step(0.0)
		t.check(m.fade == 1.0, "and as bright")
		var was: int = w.counts().fallen
		if how == "up":
			p._lift = 20.0
		else:
			p._down_left = 1.0
		w.step(0.0)
		t.check(m.slot < 0 and w.counts().fallen == was + 1, "%s: his torch falls" % how)
		p._lift = 0.0
		p._down_left = 0.0
		for k in 8:
			p.position.x += 1.0
			w.step(0.0)
		t.check(m.slot < 0 and w.counts().fallen == was + 1, "%s: he fights on without" % how)
	CDT._done(s)


## Most frames only move the torches; all else is looked at in turns, and nothing is missed by it.
static func _sparing(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var w := d.torches
	CDT._run(s, 2.0, func() -> void: w.step(DT))
	var who := _bearer(d)
	t.check(not who.is_empty(), "(a bearer)")
	if who.is_empty():
		CDT._done(s)
		return
	var p := d.war_host.wake(who[0], who[1], WarSquad.Wake.POWER)
	w.step(0.001)
	var m: WarTorches.Man = w._men.get(p.get_instance_id())
	t.check(m != null and m.slot >= 0, "who wakes has his torch in the next frame")
	if m == null:
		CDT._done(s)
		return
	var behind := 0
	for k in 40:
		p.position.x += 1.0
		w.step(0.001)
		behind += int(k >= WarTorches.PLACE_EVERY and m.at != p.position)
	t.check(behind == 0, "a torch is never behind the man who goes (%d frames of 40)" % behind)
	p.position.x += 1.0
	w.step(0.001)
	for k in WarTorches.LOOK_EVERY + 1:
		w.step(0.001)
	t.check(not m.goes and m.at == p.position, "and he comes to rest with it")
	var was: int = w.counts().fallen
	p.state = DummyEnemy.State.DEAD
	for k in WarTorches.LOOK_EVERY:
		w.step(0.001)
	t.check(w.counts().fallen == was + 1 and not w._men.has(p.get_instance_id()), "who dies is seen within %d frames" % WarTorches.LOOK_EVERY)
	# One who is dressed anew is found by his squad's word.
	w.step(WarTorches.SCAN)  # (the one who woke was dressed too)
	var look := 0
	while not WarNight.bears(look):
		look += 1
	for sq: WarSquad in d.halcyon + d.ours:
		for q in sq.members():
			if not w._men.has(q.get_instance_id()) and not WarNight.bears(q.war_look) and WarNight.carries(q.design_wanted):
				q.war_look = look
				w.step(WarTorches.SCAN)
				t.check(not w._men.has(q.get_instance_id()), "no squad is searched without a cause")
				sq.looks_new = true
				w.step(WarTorches.SCAN)
				t.check(w._men.has(q.get_instance_id()), "a squad that was dressed anew is searched for its bearers")
				CDT._done(s)
				return
	t.check(false, "(a fighter without a torch)")
	CDT._done(s)


## The battle is won: ours cheer with their torches, half of those who flee throw theirs down.
static func _won(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var w := d.torches
	CDT._run(s, 2.0, func() -> void: w.step(DT))
	d._end(CrusadeDirector.Phase.WON, "broken")
	d.ending_step(0.0)
	w.step(0.0)
	var bearers := d.rout._men.filter(func(m: WarRout.Man) -> bool: return m.drawn and WarNight.bears(m.look) and WarNight.carries(m.design))
	var theirs := bearers.filter(func(m: WarRout.Man) -> bool: return m.does == WarRout.Do.FLEE)
	var c := w.counts()
	t.check(not theirs.is_empty() and theirs.size() < bearers.size() and c.carried >= bearers.size() and c.carried + c.free <= WarTorches.CAP, "as the battle is won all torches are still there (%s for %d men)" % [c, bearers.size()])
	t.check(w._blocks.values().all(func(b: WarTorches.Block) -> bool: return b.layer.visible), "none is left to a block that is drawn no more")
	for i in 30:
		d.ending_step(DT)
		w.step(DT)
	var thrown := theirs.filter(func(m: WarRout.Man) -> bool: return m.h < 0.5).size()
	c = w.counts()
	t.check(thrown > 0 and thrown < theirs.size() and c.fallen > 0 and c.fallen <= mini(thrown, WarTorches.FALLEN_MOST), "%d of the %d who flee throw theirs down (%s)" % [thrown, theirs.size(), c])
	t.check(w._runners.all(func(m: WarTorches.Man) -> bool: return m.slot < 0 or (m.r.does != WarRout.Do.GONE and m.at == m.r.px.round() + Vector2(0.0, m.r.hop))), "the others' are where they run")
	t.check(w._runners.any(func(m: WarTorches.Man) -> bool: return m.slot >= 0 and m.r.does != WarRout.Do.FLEE), "and ours hold theirs")
	CDT._done(s)


static func _light(t) -> void:
	var at := []
	for on: bool in [true, false]:
		WarNight.on = on
		var s := CDT._world(1)
		var d := s.d as CrusadeDirector
		(s.field as EnemyField).lights = LightField.new()
		CDT._run(s, 3.0, func() -> void:
			if d.torches != null:
				d.torches.step(DT))
		var spots := []
		for sq: WarSquad in d.halcyon + d.ours:
			spots.append([sq.lead(), sq.alive_count()])
		var lights := (s.field as EnemyField).lights
		at.append([lights._lights.size(), spots, (s.crowd as Crowd)._rng.state])
		if on and d.torches != null and d.torches._pools != null:
			var buffer := d.torches._pools.buffer
			var wet := d.torches._pools._wet
			t.check(d.torches.light.get_parent() == buffer and (wet == null or d.torches.light.get_index() < wet.get_index()), "their light is in the towns' light map, and the river drinks it")
		if on and d.torches != null:
			_dark(t, d)
		(s.field as EnemyField).lights = null
		CDT._done(s)
		lights.free()
	WarNight.on = true
	t.check(at[0] == at[1], "the battle's lights, its men and its dice know nothing of them")


static func _dark(t, d: CrusadeDirector) -> void:
	var w := d.torches
	var in_it := Vector2(10.0, 0.0)
	var beside := Vector2(15.0, 0.0)
	w._dirty = false
	w._light_in = 10.0
	TownPools.dim(99, in_it, 4.0, 1.0)
	w.step(0.0)
	t.check(w._dirty, "a darkness that falls between two turns of the light is not forgotten")
	t.check(w.strength_at(in_it) == 0.0 and w.strength_at(beside) == 1.0, "a darkness over the lamps puts out what is in it, and nothing else")
	WarAir.doused[99] = true
	w.step(0.0)
	t.check(w.strength_at(in_it) == 1.0, "but not where only a fire of the field's own is out")
	WarAir.doused.erase(99)
	TownPools.undim(99)
	var dusk := d.crowd.dusk
	var was := dusk.enabled
	dusk.enabled = true
	var id := dusk.lay(in_it, 3.0, -1.0)
	w.step(0.0)
	t.check(id != 0 and w.strength_at(in_it) == 0.0 and w.strength_at(in_it + Vector2(2.9, 0.0)) == 0.0 and w.strength_at(beside) == 1.0, "no torch burns in the dusk a power of Veil leaves")
	dusk.end(id)
	w.step(0.0)
	t.check(w.strength_at(in_it) == 1.0, "and when it is over they burn again")
	dusk.everywhere = true
	w.step(0.0)
	t.check(w.strength_at(beside) == 0.0, "in Evernight none burns")
	dusk.everywhere = false
	dusk.enabled = was
	w.step(0.0)
	t.check(w.strength_at(beside) == 1.0, "till the dawn")


static func _again(t) -> void:
	var one := CDT._world(1)
	var first := (one.d as CrusadeDirector).torches
	CDT._done(one)
	var two := CDT._world(2)
	var second := (two.d as CrusadeDirector).torches
	t.check(second != null and WarTorches.here == second and not is_instance_valid(first), "a battle begun again has torches of its own")
	CDT._done(two)
	t.check(WarTorches.here == null, "and leaves none")


static func _arrows_burn(t) -> void:
	var v := WarVolley.new()
	var told := []
	v.landed = func(from: Vector2, to: Vector2, kind: int) -> void: told.append([from, to, kind, v.last_burnt])
	for k in 30:
		v.loose(Vector2(float(k), 0.0), Vector2(float(k), 8.0), WarShots.Kind.ARROW, 0.6, 8.0, 6.0)
	t.check(v.burn() == 0, "by day no arrow burns")
	v.step(1.0)
	v.ignite(null)
	for k in 30:
		v.loose(Vector2(float(k), 0.0), Vector2(float(k), 8.0), WarShots.Kind.ARROW, 0.6, 8.0, 6.0)
		v.loose(Vector2(float(k), 0.0), Vector2(float(k), 8.0), WarShots.Kind.BOLT, 0.6, 8.0, 6.0)
	t.check(v.burn() == 10, "by night every third arrow does, and no bolt (%d of 30)" % v.burn())
	told.clear()
	v.step(1.0)
	var burnt := told.filter(func(e: Array) -> bool: return e[3])
	t.check(told.size() == 60 and burnt.size() == 10 and burnt.all(func(e: Array) -> bool: return e[2] == WarShots.Kind.ARROW) and not v.last_burnt, "whoever is told of a landing knows whether it burns (%d of %d)" % [burnt.size(), told.size()])
	v.free()
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	var w := d.torches
	w.step(DT)
	t.check(d.shots.volley == null or d.shots.volley.burning, "the night's volley is lit")
	var was := [d.elapsed, d.morale.ours, d.morale.theirs, (s.env as EnvironmentField)._structures.size(), (s.field as EnemyField).lights, (s.field as EnemyField)._enemies.size()]
	var dry := Vector2(12.0, 9.0)
	w.stuck(dry)
	w.step(WarTorches.STUCK * 0.5)
	t.check(w.counts().stuck == 1 and not WarLand.wet(dry), "an arrow burns in the grass")
	w.step(WarTorches.STUCK + WarTorches.SMOKE)
	t.check(w.counts().stuck == 0, "%d seconds, and some smoke" % int(WarTorches.STUCK))
	var wood := Node2D.new()
	wood.position = Vector2(100.0, 50.0)
	w.stuck(dry, 14.0, wood)
	var anchor := w._anchor_on(wood)
	wood.position.x += 30.0
	w.step(0.0)
	t.check(anchor > 0 and w._anchors[anchor] == wood.position and w.counts().stuck == 1, "one in an engine's wood goes with the engine")
	wood.free()
	w.step(WarTorches.STUCK + WarTorches.SMOKE + 0.1)
	t.check(w.counts().stuck == 0, "and burns out when the engine is gone")
	var ctx := FxContext.new()
	var m := WarMoments.new().setup(d, ctx)
	d.shots.loose(Vector2(20.0, 0.0), Vector2(10.0, 0.0), WarShots.Kind.ARROW, 0.1)  # (the first makes the volley)
	for k in 200:
		d.shots.volley.last_burnt = true
		m._arrow_landed(Vector2(20.0, float(k % 20) - 10.0), Vector2(8.0 + float(k / 20), float(k % 20) - 10.0), WarShots.Kind.ARROW)
	d.shots.volley.last_burnt = false
	t.check(w.counts().stuck > 0 and w.counts().stuck <= WarTorches.STUCK_MOST, "of 200 that come down burning some burn in the ground (%s)" % w.counts())
	m.free()
	t.check(was == [d.elapsed, d.morale.ours, d.morale.theirs, (s.env as EnvironmentField)._structures.size(), (s.field as EnemyField).lights, (s.field as EnemyField)._enemies.size()], "and sets nothing on fire")
	CDT._done(s)


static func _bowls(t) -> void:
	var s := CDT._world(1)
	var d := s.d as CrusadeDirector
	t.check(d.torches.counts().bowls == 6, "six bowls of fire on the wall")
	var near := 1000.0
	for at in WarTorches.bowl_places():
		for slot in WarWallWalk.slots():
			near = minf(near, at.distance_to(Iso.ground_to_screen(slot) - Vector2(0.0, WarWallWalk.deck_h(slot.y))))
	t.check(near >= 12.0, "none where an archer stands (%.1f px at the nearest)" % near)
	CDT._done(s)


static func _gold_is_cloth(t) -> void:
	var was: int = TownLook.active
	TownLook.active = Town.Look.NIGHT
	for c: Color in [WarPalette.HALCYON_GOLD, WarBanners.GOLD, WarFlags.SUN_GOLD, TownFloor.FLOWERS[1], TownFloor.FLOWERS[2]]:
		var shown := WarNight.unlit(c)
		t.check(shown.r <= WarNight.DULL + 0.001 and absf(shown.h - c.h) < 0.01, "%s is no light by night" % c.to_html(false))
	for c: Color in [WarBanners.IVORY, TownFloor.FLOWERS[0], TownFloor.FLOWERS[4], Color("7a1f1f")]:
		t.check(WarNight.unlit(c).is_equal_approx(c) or WarNight.unlit(c).r >= minf(c.r, WarNight.DULL) - 0.001, "%s is what it was, or no darker than the rest" % c.to_html(false))
	TownLook.active = Town.Look.DAY
	t.check(WarNight.unlit(WarPalette.HALCYON_GOLD) == WarPalette.HALCYON_GOLD, "by day gold is gold")
	TownLook.active = was
