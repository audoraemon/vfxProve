extends RefCounted
## Mission Talk Task 4: what the player sees. One scene out loud, over the speaker's tag; never on a plate; the mark beside
## an edge arrow; a quiet scene's one mark; the new pictures and colours; and the move drawn while somebody speaks.

const CM := preload("res://tests/test_clear_mind.gd")
const MT := preload("res://tests/test_mission_talk.gd")
const TL := preload("res://tests/test_talk_layer.gd")
const VIEW := Vector2(640, 360)
## The middle of the screen, where nothing of the HUD lies.
const MID := Vector2(330, 250)
const FOUR: Array = [{"when": &"preach", "kind": &"stage", "say": [
	[&"accuser", "She prayed to a god that is not ours!"], [&"magistrate", "What god is that, tell me now?"],
	[&"accuser", "Hesta calls it the one who listens."], [&"magistrate", "Then the law will hear her too."]]}]
const HESTA: Array = [{"when": &"cell", "kind": &"stage", "say": [[&"hesta", "I did nothing. Please hear me."]]}]
const STILL: Array = [{"when": &"preach", "kind": &"quiet", "say": [[&"accuser", "I saw what I saw."]]}]


static func run(t) -> void:
	await t.process_frame  # the tree is live only now: the HUD must be in it for tag_layer_on()
	_atlas(t)
	_pose(t)
	_no_art(t)
	_tags(t)
	_two_at_most(t)
	_above_tag(t)
	_stacked(t)
	_no_room(t)
	_holds_place(t)
	_voice(t)
	_zoom(t)
	_fold(t)
	_town_gives_way(t)
	_corner(t)
	_follows(t)
	_fades_over_mark(t)
	_follows_clear(t)
	_pans(t)
	_call_goes_with_arrow(t)
	_pans_into_a_plate(t)
	_line_in_its_frame(t)
	_freed_between_steps(t)
	_quiet(t)
	_moves(t)
	_even_rows(t)


## M-R30: two rows are about as long as each other, and a text is measured once.
static func _even_rows(t) -> void:
	var layer := TalkLayer.new()
	var line := "Will no one speak for her?"
	var cut: Array = layer._words(line)
	t.check(cut[0] == PackedStringArray(["Will no one", "speak for her?"]), "two rows about as long: %s" % [cut[0]])
	var wide := maxf(UiTheme.width(cut[0][0], UiTheme.TEXT_S), UiTheme.width(cut[0][cut[0].size() - 1], UiTheme.TEXT_S))
	t.check((cut[1] as Vector2).x == wide, "the box is as wide as the wider row")
	t.check(is_same(layer._words(line), cut), "measured once")
	var short := layer._words("Walk.")
	t.check(short[0] == PackedStringArray(["Walk."]), "one row stays one")
	for row: Dictionary in TrialScenes.ROWS:
		for said: Array in row.say:
			var rows: PackedStringArray = layer._words(said[1])[0]
			if rows.size() != UiTheme.wrap(said[1], TalkLayer.WORDS_W, UiTheme.TEXT_S).size() or " ".join(rows) != said[1]:
				t.check(false, "as many rows as before, the same words: %s -> %s" % [said[1], rows])
	layer.free()


## -- the world --


## A town, its HUD and talk layer, Town Talk, and a mission talk with `rows` whose director's cast holds two people, the
## accuser at MID and the magistrate 60 units to his right.
static func _world(t, rows: Array, moment := &"preach", view_size := VIEW) -> Dictionary:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var grid: WalkGrid = made[2]
	var town := Town.new()
	town.build(made[1])
	var rules := Rules.new().setup(PackedStringArray(["heaven", "tsunami", "cinder", "nova"]), null, made[1], made[3], crowd, town)
	var director := MT.Director.new()
	rules.director = director
	rules.time_left = 300.0
	var aim := Targeting.new().setup(rules, crowd)
	var screen := Control.new()
	screen.size = view_size
	t.root.add_child(screen)
	var view := SubViewport.new()
	t.root.add_child(view)
	var hud := Hud.new().setup(rules, crowd, town, aim)
	hud.world_viewport = view
	var memory := TownMemory.new().setup("warning", [], false, -1)
	memory.watch(crowd, made[1], made[3])
	var talk := TownTalk.new().setup(crowd, memory, 5)
	talk.rows = TL.ROWS
	var mission := MissionTalk.new().setup(talk, crowd, 5)
	mission.rows = rows
	mission.attach(rules)
	var camera := CameraShake.new()
	camera.zoom_to(0.85)
	var layer := TalkLayer.new().setup(talk, hud, camera, mission)
	screen.add_child(layer)
	screen.add_child(hud)
	layer.set_process(false)
	hud.set_process(false)
	WorldView.test_mouse = Vector2(4, 200)
	var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var people: Array = []
	for i in crowd.citizens.size():
		var p: Person = crowd.citizens[i]
		p.inside = i >= 2
		if i < 2:
			MT._stand(p, at + Vector2(0.6 * i, 0.0))
			people.append(p)
	# In the tree, as in the game, or the HUD places their tags from the ground; held still.
	var holder := Node2D.new()
	holder.process_mode = Node.PROCESS_MODE_DISABLED
	t.root.add_child(holder)
	var homes: Array = []
	for p: Person in people:
		homes.append(p.get_parent())
		if p.get_parent() != null:
			p.get_parent().remove_child(p)
		holder.add_child(p)
	for i in 2:
		TL._stand(people[i], MID + Vector2(60 * i, 0))
	var cast: TalkCast = director.stub
	cast.put(&"accuser", people[0])
	cast.put(&"magistrate", people[1])
	cast.now[moment] = true
	return {"made": made, "screen": screen, "view": view, "hud": hud, "talk": talk, "mission": mission, "camera": camera,
		"layer": layer, "rules": rules, "cast": cast, "p": people, "holder": holder, "homes": homes}


static func _end(w: Dictionary) -> void:
	WorldView.test_mouse = Vector2.INF
	var mission: MissionTalk = w.mission
	mission.clear()
	mission.free()
	var talk: TownTalk = w.talk
	talk.clear()
	talk.free()
	for i in (w.p as Array).size():
		var p: Person = w.p[i]
		(w.holder as Node).remove_child(p)
		if w.homes[i] != null:
			(w.homes[i] as Node).add_child(p)
	(w.holder as Node).free()
	(w.screen as Node).free()
	(w.view as Node).free()
	(w.camera as Node).free()
	w.rules.free()
	CM._done(w.made)


static func _go(w: Dictionary, seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		(w.mission as MissionTalk).step(0.05)
		(w.layer as TalkLayer).advance(0.05)


## Past the night's first words: the first scene is on screen.
static func _begin(w: Dictionary) -> void:
	_go(w, MissionTalk.FIRST_WORDS + 0.5)


static func _of(w: Dictionary, kind: int) -> Array:
	return TL._of(w.layer, kind)


static func _loud(w: Dictionary, kind := TalkLayer.BUBBLE) -> TalkLayer.Item:
	var scene: MissionTalk.Scene = (w.mission as MissionTalk).loud
	var there := _of(w, kind).filter(func(i: TalkLayer.Item) -> bool:
		return i.wanted and (scene == null or i.talk == scene.get_instance_id()))
	return there[0] if there.size() == 1 else null


## A person's tag as the HUD lays it out.
static func _tag(w: Dictionary, p: Person, label: String) -> Dictionary:
	var tags: Array[MapTag] = [MapTag.person(p, Color.WHITE, label, true)]
	return Hud.tag_layout(tags, (w.hud as Hud).world_xf(), (w.hud as Hud).view_size())[0]


## A place's tag whose diamond stands at `at` on the screen.
static func _place_tag(w: Dictionary, at: Vector2, label: String) -> Dictionary:
	var hud: Hud = w.hud
	var world := hud.world_xf().affine_inverse() * at + Vector2(0.0, MapTag.PLACE_LIFT)
	var tags: Array[MapTag] = [MapTag.place(Iso.screen_to_ground(world), Color.WHITE, label)]
	return Hud.tag_layout(tags, hud.world_xf(), hud.view_size())[0]


static func _inside(w: Dictionary, item: TalkLayer.Item) -> bool:
	return Rect2(Vector2.ZERO, (w.hud as Hud).view_size()).encloses(item.box)


## Whether nothing drawn lies on a plate: every box with its tail.
static func _clear(w: Dictionary) -> bool:
	var plates := (w.hud as Hud).plates()
	for item: TalkLayer.Item in (w.layer as TalkLayer).drawn():
		if not item.wanted:
			continue
		var box := item.box if item.kind == TalkLayer.MARK else item.box.grow_side(SIDE_BOTTOM, 3.0)
		for plate in plates:
			if box.intersects(plate):
				return false
	return true


## -- the tests --


static func _atlas(t) -> void:
	var image := TalkMarks.image()
	var all: Array = TalkMarks.PICTURES.keys()
	for mark: StringName in [&"tear", &"angry", &"gavel", &"pray", &"thanks"]:
		t.check(all.has(mark), "there is a picture of %s" % mark)
	t.check(all.size() == 18 and TalkMarks.MOODS.size() == 7, "18 pictures in 7 moods (%d, %d)" % [all.size(), TalkMarks.MOODS.size()])
	for mood: Array in [[&"sorrow", "9cc4e8"], [&"anger", "f0924a"], [&"law", "d8dce4"]]:
		t.check(TalkLayer.FILL.get(mood[0]) == Color(mood[1]), "the colour of %s" % mood[0])
	var small := true
	for mark: StringName in all:
		var rows: Array = TalkMarks.PICTURES[mark][1]
		for row: String in rows:
			small = small and row.length() <= 11 and rows.size() <= 9
	t.check(small, "no picture is wider than 11 or higher than 9")
	var odd: Array = []  # what is not "." is drawn: a stray space would be a dark pixel
	for mark: StringName in all:
		var rows: Array = TalkMarks.PICTURES[mark][1]
		for row: String in rows:
			if row.length() != (rows[0] as String).length() or row.replace("#", "").replace("x", "").replace(".", "") != "":
				odd.append("%s '%s'" % [mark, row])
	t.check(odd.is_empty(), "rows of one length, of #, x and . only (%s)" % [odd])
	var regions: Array[Rect2] = []
	var own := true
	for mark: StringName in all:
		for mood: StringName in TalkMarks.MOODS:
			var r := TalkMarks.region(mark, mood)
			own = own and Rect2(Vector2.ZERO, image.get_size()).encloses(r) and not r.intersects(TalkMarks.WHITE) \
				and not TalkLayer._meets(r, regions)
			regions.append(r)
	t.check(own, "each picture in each mood has a region of its own, none over the white pixel")
	var white := true
	for x in range(-1, 2):
		for y in range(-1, 2):
			white = white and image.get_pixelv(Vector2i(TalkMarks.WHITE.position) + Vector2i(x, y)) == Color.WHITE
	t.check(white, "the white pixel is white, and all round it")


## The pose drawn: [animation, facing, frame].
static func _shown(p: Person) -> StringName:
	return p._sprite_pose()[0]


static func _still(p: Person, seconds: float) -> void:
	p._track_stride(Vector2.ZERO, seconds)


static func _pose(t) -> void:
	var made := CM._setup()
	var p: Person = (made[0] as Crowd).citizens[0]
	MT._stand(p, p.ground_pos)
	p.mind = Person.Mind.DUTY
	_still(p, 5.0)
	var before := _shown(p)
	t.check(p.acting == -1 and before != &"pray", "nobody acts unasked")
	var pray := PeopleArt.ANIMS.find(&"pray")
	p.act_on(pray)
	t.check(_shown(p) == &"pray" and p._sprite_pose()[2] == 0, "on duty, standing: the pray from its first frame (%s)" % [p._sprite_pose()])
	_still(p, 0.3)
	t.check(p._sprite_pose()[2] > 0, "which plays")
	p.act_on(pray)
	t.check(p._sprite_pose()[2] > 0, "asked again for the same, it does not start over")
	p._track_stride(Vector2(0.1, 0.0), 0.05)
	t.check(_shown(p) == &"walk", "while he strides: his walk (%s)" % _shown(p))
	_still(p, 0.01)
	t.check(_shown(p) == &"pray" and p._sprite_pose()[2] == 0, "and from the start where he stops")
	p.act_off()
	t.check(p.acting == -1 and _shown(p) == before, "act_off: as before (%s)" % _shown(p))
	p.act_on(pray)
	_still(p, 1.0)
	p.mind = Person.Mind.FLEE
	t.check(_shown(p) != &"pray", "never while fleeing")
	p.mind = Person.Mind.PANIC
	t.check(_shown(p) != &"pray", "nor in a panic")
	p.mind = Person.Mind.CONFUSED
	t.check(_shown(p) != &"pray", "nor held by a god")
	p.mind = Person.Mind.DUTY
	p._lift = 20.0
	t.check(_shown(p) != &"pray", "nor lifted")
	p._lift = 0.0
	p._frozen = 1.0
	t.check(_shown(p) != &"pray", "nor frozen")
	p._frozen = 0.0
	p.state = DummyEnemy.State.DEAD
	t.check(_shown(p) == &"death", "nor dead")
	p.state = DummyEnemy.State.WANDER
	CM._done(made)


## A guard has no pray and no point art: he talks.
static func _no_art(t) -> void:
	var made := CM._setup()
	var guard: Person = null
	for one: Person in (made[0] as Crowd).citizens + (made[0] as Crowd).soldiers:
		if one.soldier:
			guard = one
			break
	t.check(guard != null, "there is a guard")
	if guard != null:
		guard.mind = Person.Mind.DUTY
		guard._goal = Vector2.INF
		_still(guard, 5.0)
		t.check(not guard._own_art(PeopleArt.ANIMS.find(&"pray")), "with no pray art")
		guard.act_on(PeopleArt.ANIMS.find(&"pray"))
		t.check(_shown(guard) == &"talk", "asked to pray, he talks (%s)" % _shown(guard))
		guard.act_on(PeopleArt.ANIMS.find(&"point"))
		t.check(_shown(guard) == &"talk", "and to point")
		guard.act_off()
	CM._done(made)


static func _tags(t) -> void:
	var w := _world(t, FOUR)
	var hud: Hud = w.hud
	var p: Person = w.p[0]
	var mine := _tag(w, p, "ACCUSER")
	var door := _place_tag(w, Vector2(200, 250), "CELL DOOR")
	hud._layout = [mine, door]
	var at: Vector2 = (door.tag as MapTag).at
	t.check(hud.tag_of(p) == mine and hud.tag_of(w.p[1]).is_empty() and hud.tag_of(null).is_empty(), "a person's own tag")
	t.check(hud.tag_at(at + Vector2(0.05, 0.0)) == door and hud.tag_at(at + Vector2(0.3, 0.0)).is_empty(), "a place's, within 0.1")
	t.check(hud.tag_at(p.ground_pos).is_empty(), "which is not a person's")
	var head := Vector2(330, 250)
	t.check(TalkPlace.tip({}, head) == head, "no tag: over the head")
	var tip := TalkPlace.tip(mine, head)
	t.check(tip.x == (mine.c as Vector2).x and tip.y < (mine.label as Rect2).position.y and tip == tip.round(), "a tag: over its label and diamond (%s)" % tip)
	_end(w)


## A scene of four lines: the present one, and the one before over its own speaker.
static func _two_at_most(t) -> void:
	var w := _world(t, FOUR)
	var layer: TalkLayer = w.layer
	var mission: MissionTalk = w.mission
	var most := 0
	var answered := 0
	var over := true
	var faint := true
	var kept := {}  # the answering lines that had the one before beside them
	_begin(w)
	for i in 400:
		_go(w, 0.05)
		if mission.loud == null:
			continue
		var boxes := layer.drawn().filter(func(item: TalkLayer.Item) -> bool: return item.kind != TalkLayer.MARK)
		most = maxi(most, boxes.size())
		var before := _loud(w, TalkLayer.BEFORE)
		var now := _loud(w)
		if before != null and now != null and mission.loud.waited > 0.5:
			kept[mission.loud.line] = true
			answered = kept.size()
			var p: Person = mission.loud.speaker_before()
			over = over and absf(before.box.get_center().x - p.position.x) <= 1.0
			faint = faint and before.alpha() == 0.75 and now.alpha() == 1.0
	t.check(mission.played == 1 and most == 2, "never more than 2 bubbles (%d)" % most)
	t.check(answered == 3, "each answer keeps the line before, to the last (%d)" % answered)
	t.check(over, "over its own speaker")
	t.check(faint, "at three quarters of its strength")
	_end(w)


static func _above_tag(t) -> void:
	var w := _world(t, FOUR)
	var hud: Hud = w.hud
	var p: Person = w.p[0]
	var tag := _tag(w, p, "ACCUSER - DO NOT KILL")
	hud._layout = [tag]
	_begin(w)
	var bubble := _loud(w)
	t.check(bubble != null, "he speaks out loud")
	if bubble != null:
		t.check(bubble.box.end.y + 3.0 <= (tag.label as Rect2).position.y, "the tail ends above the tag's label (%s %s)" % [bubble.box, tag.label])
		t.check(bubble.stem == 0.0, "with room just over the tag it needs no stem (%s)" % bubble.stem)
		t.check(_clear(w), "the box meets no plate")
	_end(w)


static func _stacked(t) -> void:
	var w := _world(t, FOUR)
	var hud: Hud = w.hud
	var p: Person = w.p[0]
	var mine := _tag(w, p, "MAGISTRATE")
	var up: float = (mine.label as Rect2).position.y
	hud._layout = [mine, _place_tag(w, Vector2(MID.x, up - 6.0), "PLATFORM"), _place_tag(w, Vector2(MID.x, up - 24.0), "VERDICT IN 2:10")]
	_begin(w)
	var bubble := _loud(w)
	t.check(bubble != null, "under a stack of tags it still speaks")
	if bubble != null:
		t.check(bubble.stem > 0.0, "standing higher, with a stem (%s)" % bubble.stem)
		t.check(_clear(w) and _inside(w, bubble), "clear of them all")
	t.check(_of(w, TalkLayer.MARK).is_empty(), "not a mark")
	_end(w)


static func _no_room(t) -> void:
	var w := _world(t, FOUR)
	var hud: Hud = w.hud
	var walls: Array = []
	for x in range(130, 540, 30):
		for y in range(150, 228, 14):
			walls.append(_place_tag(w, Vector2(x, y), "VERDICT"))
	hud._layout = walls
	_begin(w)
	t.check((w.mission as MissionTalk).loud != null, "the scene is said all the same")
	t.check(_of(w, TalkLayer.BUBBLE).is_empty() and _of(w, TalkLayer.BEFORE).is_empty() and _clear(w), "plates all round: no bubble")
	hud._layout = []
	_go(w, 0.2)
	t.check(_loud(w) != null, "and it comes as soon as the plates go")
	_end(w)


static func _holds_place(t) -> void:
	var w := _world(t, FOUR)
	var hud: Hud = w.hud
	var plate := _place_tag(w, Vector2(MID.x - 55.0, MID.y - 14.0), "PLATFORM")
	hud._layout = [plate]
	_begin(w)
	var bubble := _loud(w)
	t.check(bubble != null and bubble.box.get_center().x > MID.x + 1.0, "it slides off the plate (%s)" % [bubble.box if bubble else null])
	if bubble != null:
		var was := bubble.box.position
		var held := true
		for nudge: float in [-1.0, 0.0, -1.0, 1.0]:
			var label: Rect2 = plate.label
			label.position.x += nudge
			plate.label = label
			_go(w, 0.2)
			held = held and _loud(w) != null and _loud(w).box.position == was
		t.check(held, "a plate moving by a unit does not move it while its place is free")
		hud._layout = []
		_go(w, 0.2)
		t.check(_loud(w).box.position == was, "nor one going away")
	_end(w)


static func _voice(t) -> void:
	for seen: bool in [true, false]:
		var w := _world(t, HESTA, &"cell")
		var hud: Hud = w.hud
		var view: SubViewport = w.view
		var mission: MissionTalk = w.mission
		var door := _place_tag(w, Vector2(200, 250), "CELL DOOR")
		var cast: TalkCast = w.cast
		cast.people.clear()
		cast.voices[&"hesta"] = (door.tag as MapTag).at
		if not seen:
			view.canvas_transform = Transform2D(0.0, Vector2(1500, 0))
			door = Hud.tag_layout([door.tag] as Array[MapTag], hud.world_xf(), VIEW)[0]
		hud._layout = [door]
		_begin(w)
		if seen:
			var bubble := _loud(w)
			t.check(bubble != null and bubble.box.end.y + 3.0 <= (door.label as Rect2).position.y
				and absf(bubble.box.get_center().x - (door.c as Vector2).x) <= 1.0, "her voice stands over the cell door's tag")
		else:
			t.check(mission.loud == null and door.mode == "arrow", "off the screen: nothing said, an arrow")
			var marks := _of(w, TalkLayer.MARK)
			t.check(marks.size() == 1 and marks[0].mark == &"tear" and marks[0].mood == &"sorrow", "a tear beside it")
			if marks.size() == 1:
				var disc: Vector2 = (door.arrow as Vector2) - (door.dir as Vector2) * 5.0
				t.check(marks[0].box.get_center().distance_to(disc) <= 40.0 and _inside(w, marks[0]) and _clear(w),
					"near the arrow, on the screen, off the plates (%s %s)" % [marks[0].box, disc])
			hud._layout = []
			_go(w, 1.0)
			t.check(_of(w, TalkLayer.MARK).is_empty(), "without the arrow there is no mark")
		_end(w)


static func _zoom(t) -> void:
	var w := _world(t, FOUR)
	var camera: CameraShake = w.camera
	camera.zoom_to(0.68)
	_begin(w)
	t.check((w.mission as MissionTalk).loud == null and _of(w, TalkLayer.BUBBLE).is_empty(), "from 0.68 nothing opens")
	camera.zoom_to(0.70)
	_go(w, 0.5)
	t.check(_loud(w) != null, "it opens at 0.70")
	camera.zoom_to(0.66)
	_go(w, 0.5)
	t.check(_loud(w) != null, "stays at 0.66")
	camera.zoom_to(0.64)
	_go(w, 0.5)
	t.check(_of(w, TalkLayer.BUBBLE).is_empty() and _of(w, TalkLayer.BEFORE).is_empty() and _of(w, TalkLayer.MARK).size() == 1, "a mark at 0.64")
	_end(w)


static func _fold(t) -> void:
	var w := _world(t, FOUR)
	var layer: TalkLayer = w.layer
	var mission: MissionTalk = w.mission
	_begin(w)
	var line := mission.loud.line
	var words := mission.loud.text()
	layer.folded = func() -> bool: return true
	_go(w, 3.0)
	t.check(_of(w, TalkLayer.BUBBLE).is_empty() and _of(w, TalkLayer.MARK).size() == 1, "aiming: no bubble, a mark")
	t.check(mission.folded, "and the talk is told")
	layer.folded = func() -> bool: return false
	_go(w, 0.2)
	t.check(mission.loud != null and mission.loud.line == line and _loud(w) != null
		and " ".join(_loud(w).rows) == words, "after it the same line again")
	_end(w)


static func _town_gives_way(t) -> void:
	var w := _world(t, FOUR)
	var talk: TownTalk = w.talk
	var crowd: Crowd = w.made[0]
	var near := TownTalk.Talk.new()
	for i in 2:
		var p: Person = crowd.citizens[10 + i]
		MT._stand(p, w.p[0].ground_pos + Vector2(3.0 + 0.5 * i, 0.0))
		TL._stand(p, MID + Vector2(-20 - 7 * i, -12))
		near.people.append(p)
		near.ids.append(p.get_instance_id())
	near.topic = &"daily"
	near.mark = &"dots"
	near.mood = &"daily"
	near.facts = {"role": [], "people": 2, "solo": false, "light": &"day", "state": &"calm"}
	talk.talks.append(near)
	(w.camera as CameraShake).zoom_to(1.2)
	var met := false
	var loud := 0
	_begin(w)
	for i in 160:
		_go(w, 0.05)
		var bubble := _loud(w) if (w.mission as MissionTalk).loud != null else null
		if bubble == null:
			continue
		loud += 1
		var box := bubble.box.grow_side(SIDE_BOTTOM, 3.0)
		for item: TalkLayer.Item in (w.layer as TalkLayer).drawn():
			met = met or (item.talk == near.get_instance_id() and item.box.intersects(box))
	t.check(loud > 100 and not met, "a Town Talk bubble or mark never meets a loud one (%d)" % loud)
	_end(w)


static func _corner(t) -> void:
	for size: Vector2 in [Vector2(640, 360), Vector2(2560, 1080)]:
		var low := size.y - 70.0  # over the slot bar, feet and all: under it nobody is seen
		# The last two stand just under the left stack: in its middle, and by its right end.
		var spots: Array = [Vector2(3, 6), Vector2(size.x - 3, 6), Vector2(3, low), Vector2(size.x - 3, low),
			Vector2(40, 100), Vector2(275, 100)]
		for spot: Vector2 in spots:
			var w := _world(t, FOUR, &"preach", size)
			var hud: Hud = w.hud
			TL._stand(w.p[0], spot)
			TL._stand(w.p[1], spot + Vector2(20 if spot.x < size.x * 0.5 else -20, 0))
			_begin(w)
			var drawn: Array = (w.layer as TalkLayer).drawn()
			var whole := true
			for item: TalkLayer.Item in drawn:
				whole = whole and _inside(w, item)
			t.check((w.mission as MissionTalk).loud != null and whole and _clear(w),
				"a speaker at %s of %s: inside the screen and off the plates (%s)" % [spot, size,
				drawn.map(func(i: TalkLayer.Item) -> Rect2: return i.box)])
			# A head under a plate of the HUD is not on the screen for the player, and no mark may lie on the plate.
			var tip := TalkLayer._tip(hud.world_xf(), (w.p[0] as Person).tag_top())
			var mark := TalkLayer._mark_box(tip)
			mark.position = mark.position.clamp(Vector2.ZERO, size - mark.size)
			var hidden := TalkLayer._meets(mark, hud.plates())
			t.check(Rect2(Vector2.ZERO, size).has_point(tip) and (not drawn.is_empty()) != hidden,
				"a bubble or a mark where the head is seen, at %s of %s (hidden %s, drawn %d)" % [spot, size, hidden, drawn.size()])
			if spot.y == 100.0:
				var stack := hud.stack_rect()
				var over := TalkLayer.bubble(Vector2(100, 24), tip, size).grow_side(SIDE_BOTTOM, 3.0)
				t.check(stack.has_area() and hud.plates().has(stack) and over.intersects(stack) and not hidden,
					"the left stack is there, over where the bubble would stand (%s %s)" % [stack, over])
				if spot.x > 200.0:
					var bubble := _loud(w)
					t.check(bubble != null and absf(bubble.box.get_center().x - tip.x) > 8.0, "by its end the bubble moves aside")
				else:
					t.check(_of(w, TalkLayer.MARK).size() == 1 and _loud(w) == null, "under its middle it is a mark")
			_end(w)


static func _follows(t) -> void:
	var w := _world(t, FOUR)
	var hud: Hud = w.hud
	var layer: TalkLayer = w.layer
	var p: Person = w.p[0]
	hud._layout = [_tag(w, p, "ACCUSER")]
	_begin(w)
	var bubble := _loud(w)
	var was := bubble.box.position
	var c := Hud.tag_point((hud._layout[0] as Dictionary).tag, hud.world_xf())
	var follows := true
	for i in 30:
		p.position.x += 1.3
		layer.advance(1.0 / 60.0)
		var now := Hud.tag_point((hud._layout[0] as Dictionary).tag, hud.world_xf())
		var box := _loud(w).box
		follows = follows and box.position == was + (now - c) and box.position == box.position.round()
		hud._layout = [_tag(w, p, "ACCUSER")]
	t.check(follows, "a walking speaker: the bubble goes with his tag every frame, in whole pixels")
	_end(w)


## Folded or far out, the closing bubble fades over its own mark, as Town Talk's does: it does not pop.
static func _fades_over_mark(t) -> void:
	for far: bool in [false, true]:
		var w := _world(t, FOUR)
		var layer: TalkLayer = w.layer
		_begin(w)
		if far:
			(w.camera as CameraShake).zoom_to(0.64)
		else:
			layer.folded = func() -> bool: return true
		_go(w, 0.1)
		var closing := _of(w, TalkLayer.BUBBLE)
		t.check(_of(w, TalkLayer.MARK).size() == 1 and closing.size() == 1 and closing[0].alpha() > 0.0 and closing[0].alpha() < 1.0,
			"%s: the bubble fades while its mark comes in (%d)" % ["far out" if far else "aiming", closing.size()])
		_go(w, 0.5)
		t.check(_of(w, TalkLayer.BUBBLE).is_empty() and _of(w, TalkLayer.MARK).size() == 1, "and then only the mark is left")
		_end(w)


## Between two thoughts a walking speaker's bubble keeps to the screen and off the plates.
static func _follows_clear(t) -> void:
	var w := _world(t, FOUR)
	var layer: TalkLayer = w.layer
	var p: Person = w.p[0]
	_begin(w)
	var thoughts := layer.thoughts
	while layer.thoughts == thoughts:  # just after a thought, so that the next frame is between two
		layer.advance(1.0 / 60.0)
	thoughts = layer.thoughts
	p.position.x += 630.0 - TalkLayer._tip((w.hud as Hud).world_xf(), p.tag_top()).x
	layer.advance(1.0 / 60.0)
	var bubble := _loud(w)
	t.check(bubble != null and _inside(w, bubble), "walking to the screen's edge it stays inside (%s)" % [bubble.box if bubble else null])
	_end(w)
	w = _world(t, FOUR)
	layer = w.layer
	p = w.p[0]
	var hud: Hud = w.hud
	hud._layout = [_place_tag(w, Vector2(MID.x + 130.0, MID.y - 14.0), "PLATFORM")]
	_begin(w)
	thoughts = layer.thoughts
	while layer.thoughts == thoughts:
		layer.advance(1.0 / 60.0)
	thoughts = layer.thoughts
	p.position.x += 1.0
	layer.advance(1.0 / 60.0)
	t.check(layer.thoughts == thoughts, "a step in the open asks for no thought")
	p.position.x += 100.0
	layer.advance(1.0 / 60.0)
	t.check(layer.thoughts == thoughts + 1 and _clear(w), "walking into a plate: it thinks at once and keeps off it")
	_end(w)


## Task 9: a panning camera. The bubbles go with it, inside the screen and off the fixed plates on every frame, and the
## layer does not think afresh for each frame.
static func _pans(t) -> void:
	for way: float in [-1.0, 1.0]:
		var w := _world(t, FOUR)
		var layer: TalkLayer = w.layer
		var view: SubViewport = w.view
		_begin(w)
		for i in 30:
			layer.advance(1.0 / 60.0)
		var fixed := (w.hud as Hud).fixed_plates()
		var good := true
		var shown := 0
		var wrong: Array = []
		for i in 30:  # 200 px in half a second
			view.canvas_transform = Transform2D(0.0, Vector2(way * 200.0 * (i + 1) / 30.0, 0.0))
			(w.mission as MissionTalk).step(1.0 / 60.0)
			layer.advance(1.0 / 60.0)
			for item: TalkLayer.Item in _of(w, TalkLayer.BUBBLE):
				if not item.wanted:
					continue
				shown += 1
				var box := item.box.grow_side(SIDE_BOTTOM, 3.0)
				var bad := not _inside(w, item) or fixed.any(func(r: Rect2) -> bool: return box.intersects(r))
				good = good and not bad
				if bad:
					wrong.append([i, item.box])
		t.check(good and shown >= 25, "panning %+.0f: the bubble inside and off the plates on every frame (%d, %s)" % [way, shown, wrong])
		view.canvas_transform = Transform2D.IDENTITY
		_end(w)
	var w := _world(t, FOUR)
	var layer: TalkLayer = w.layer
	var view: SubViewport = w.view
	_begin(w)
	for i in 30:
		layer.advance(1.0 / 60.0)
	var thoughts := layer.thoughts
	var at := _loud(w).box.position
	var goes := true
	for i in 60:  # a second of an open pan, meeting nothing
		view.canvas_transform = Transform2D(0.0, Vector2(-i - 1, 0))
		layer.advance(1.0 / 60.0)
		goes = goes and _loud(w) != null and _loud(w).box.position.is_equal_approx(at + Vector2(-i - 1, 0))
	t.check(goes, "in the open the bubble goes with the camera each frame")
	t.check(layer.thoughts - thoughts <= ceili(1.0 / TalkLayer.THINK_EVERY) + 1, "with no more thoughts than a still one (%d in a second)" % (layer.thoughts - thoughts))
	view.canvas_transform = Transform2D.IDENTITY
	_end(w)


## A plate in the path of a panning camera: the bubble is placed anew the frame it meets it.
static func _pans_into_a_plate(t) -> void:
	var w := _world(t, FOUR)
	var layer: TalkLayer = w.layer
	var view: SubViewport = w.view
	_begin(w)
	for i in 30:
		layer.advance(1.0 / 60.0)
	var box := _loud(w).box
	var plate := Rect2(box.position - Vector2(70, 0), Vector2(30, box.size.y))
	layer._fixed.append(plate)
	layer._fixed_age = -100.0  # it stands for the whole pan
	var clear := true
	var shown := 0
	for i in 30:
		view.canvas_transform = Transform2D(0.0, Vector2(-4 * (i + 1), 0))
		layer.advance(1.0 / 60.0)
		for item: TalkLayer.Item in _of(w, TalkLayer.BUBBLE):
			if item.wanted:
				shown += 1
				clear = clear and not item.box.grow_side(SIDE_BOTTOM, 3.0).intersects(plate)
	t.check(clear and shown > 0, "panned into a plate, the bubble is never on it (%d)" % shown)
	view.canvas_transform = Transform2D.IDENTITY
	_end(w)


## A line is on the screen in the frame it is said, and gone from it when its scene ends, not at the next thought.
static func _line_in_its_frame(t) -> void:
	var w := _world(t, FOUR)
	var layer: TalkLayer = w.layer
	var mission: MissionTalk = w.mission
	_begin(w)
	for line in 2:
		while layer._since > 0.001:  # just after a thought
			layer.advance(1.0 / 60.0)
			mission.screen = mission.screen
		var was := mission.loud.text()
		while mission.loud.text() == was:
			mission.step(0.05)
		layer.advance(0.001)
		var bubble := _loud(w)
		t.check(bubble != null and " ".join(bubble.rows) == mission.loud.text(), "the new line at once: %s" % mission.loud.text())
	while layer._since > 0.001:
		layer.advance(1.0 / 60.0)
	(w.p[0] as Person).state = DummyEnemy.State.DEAD
	mission.step(0.05)
	layer.advance(0.001)
	t.check(mission.loud == null and _of(w, TalkLayer.BUBBLE).all(func(i: TalkLayer.Item) -> bool: return not i.wanted),
		"a scene that ends is not wanted in the same frame")
	_end(w)


## The talk steps every third frame: a speaker may be freed between two steps, and the layer draws on.
static func _freed_between_steps(t) -> void:
	for quiet: bool in [false, true]:
		var w := _world(t, STILL if quiet else FOUR)
		var layer: TalkLayer = w.layer
		var one := Person.new()
		one.profile = CitizenProfile.new()
		(w.holder as Node).add_child(one)
		TL._stand(one, MID + Vector2(-40, 0))
		MT._stand(one, one.ground_pos)
		var cast: TalkCast = w.cast
		cast.people.erase(&"accuser")
		cast.put(&"accuser", one)
		_begin(w)
		var there: bool = (w.mission as MissionTalk).quiet.size() == 1 if quiet else (w.mission as MissionTalk).loud != null
		one.free()
		(w.camera as CameraShake).zoom_to(1.2)  # a thought at once: a mark would be opened
		for i in 20:
			layer.advance(1.0 / 60.0)
		t.check(there and _of(w, TalkLayer.BUBBLE).all(func(i: TalkLayer.Item) -> bool: return not i.wanted),
			"its speaker freed between two steps (%s): no words, no error" % ("quiet" if quiet else "loud"))
		cast.people.erase(&"accuser")
		_end(w)


## The mark beside an edge arrow goes with its arrow between thoughts.
static func _call_goes_with_arrow(t) -> void:
	var w := _world(t, FOUR)
	var layer: TalkLayer = w.layer
	var view: SubViewport = w.view
	var p: Person = w.p[0]
	var hud: Hud = w.hud
	TL._stand(p, Vector2(900, 180))
	var arrow := _tag(w, p, "ACCUSER")
	hud._layout = [arrow]
	_begin(w)
	_go(w, 0.5)
	var marks := _of(w, TalkLayer.MARK).filter(func(i: TalkLayer.Item) -> bool: return i.pinned and i.wanted)
	t.check(marks.size() == 1, "a call by the arrow (%d)" % marks.size())
	if marks.size() == 1:
		var item: TalkLayer.Item = marks[0]
		var was := item.box.position
		while layer._since > 0.001:
			layer.advance(1.0 / 60.0)
		var thoughts := layer.thoughts
		var moved: Dictionary = arrow.duplicate()
		moved.arrow = (arrow.arrow as Vector2) + Vector2(0, 7)
		hud._layout = [moved]
		view.canvas_transform = Transform2D(0.0, Vector2(0, 1))
		layer.advance(1.0 / 60.0)
		t.check(layer.thoughts == thoughts and item.box.position == was + Vector2(0, 7), "it moves as far as the arrow did")
		var there: Dictionary = moved.duplicate()
		there.mode = "map"
		hud._layout = [there]
		view.canvas_transform = Transform2D(0.0, Vector2(0, 2))
		layer.advance(1.0 / 60.0)
		t.check(not item.wanted, "the arrow gone, its mark is not wanted that same frame")
	view.canvas_transform = Transform2D.IDENTITY
	_end(w)


## A quiet scene is one mark over its first speaker, and its words open as a Town Talk group's do.
static func _quiet(t) -> void:
	var w := _world(t, STILL)
	var hud: Hud = w.hud
	var mission: MissionTalk = w.mission
	var tag := _tag(w, w.p[0], "ACCUSER")
	hud._layout = [tag]
	_go(w, 1.0)
	var marks := _of(w, TalkLayer.MARK)
	t.check(mission.quiet.size() == 1 and marks.size() == 1 and _of(w, TalkLayer.BUBBLE).is_empty(), "a quiet scene: one mark")
	if marks.size() == 1:
		t.check(marks[0].mark == &"angry" and marks[0].mood == &"anger" and marks[0].box.end.y <= (tag.label as Rect2).position.y,
			"his anger, over his tag (%s)" % marks[0].box)
		t.check(mission.quiet[0].lines.is_empty(), "its words not asked for")
		(w.camera as CameraShake).zoom_to(1.2)
		_go(w, 0.5)
		var bubble := _loud(w)
		t.check(bubble != null and " ".join(bubble.rows) == "I saw what I saw." and _clear(w), "close up they open")
		t.check(_of(w, TalkLayer.MARK).is_empty(), "in place of the mark")
	_end(w)


## The speakers move and turn to each other from a line's start, and stop at the scene's end.
static func _moves(t) -> void:
	var w := _world(t, FOUR)
	var mission: MissionTalk = w.mission
	var a: Person = w.p[0]
	var m: Person = w.p[1]
	_begin(w)
	t.check(a.acting == PeopleArt.ANIMS.find(&"point") and m.acting == -1, "the accuser points as he begins")
	t.check(a._facing == 1 and m._facing == -1, "they face each other")
	_go(w, TownTalk.seconds(FOUR[0].say[0][1]))
	t.check(m.acting == PeopleArt.ANIMS.find(&"talk"), "the magistrate talks on his line")
	mission.clear()
	t.check(a.acting == -1 and m.acting == -1, "and at the scene's end all stop")
	_end(w)
