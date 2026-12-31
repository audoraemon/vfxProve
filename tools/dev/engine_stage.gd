extends SceneTree
## Dev: the three siege engines on a bare ground, without a battle: rolling, at work, stuck with arrows, burning, fallen in. Quick to look at (about 20 s).
##   <Godot> --path . --windowed --resolution 1280x720 --fixed-fps 60 -s tools/dev/engine_stage.gd -- --out=<dir> [--prefix=<p>] [--look=night] [--engines=old] [--works=1: the stakes and the barricade instead]

const SQ := preload("res://tests/test_war_squad.gd")
const DT := 1.0 / 60.0
const MAN := "crusader_footman"


func _initialize() -> void:
	_go.call_deferred()


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var dir := Battlefield.arg_value(OS.get_cmdline_user_args(), "--out") as String
	root.get_texture().get_image().save_png(dir.path_join(String(Battlefield.arg_value(OS.get_cmdline_user_args(), "--prefix")) + name + ".png"))
	print("STAGE ", name)


## The field works going up, whole, struck and broken, men standing before and behind them.
func _works(world: Node2D, cam: Camera2D) -> void:
	var field := WarField.new()
	var spots := WarDeploy.work_spots(field)
	cam.zoom = Vector2(3.0, 3.0)
	for what: String in ["stakes", "barricade"]:
		var ends: PackedVector2Array = spots[what]
		cam.position = Iso.ground_to_screen((ends[0] + ends[1]) * 0.5) - Vector2(0, 10)
		var men: Array[Node2D] = []
		for k in 8:
			var m := Node2D.new()
			m.position = Iso.ground_to_screen(ends[0].lerp(ends[1], 0.08 + 0.12 * float(k)) + Vector2(0.55 if k % 2 == 0 else -0.55, 0.0))
			m.draw.connect(func() -> void:
				m.draw_texture_rect_region(PeopleArt.info(MAN)[6], Person.sprite_dst(MAN, Vector2.ZERO), Person.sprite_src(MAN, 0, 1, k)))
			men.append(m)
			world.add_child(m)
		var w := WarWorks.new().setup(field, {"works": {what: 1}}, 0.5)
		world.add_child(w)
		await _shot(what + "_half")
		w.lay(what, 0, 1.0)
		await _shot(what + "_whole")
		if what == "stakes":
			w._hits = 2
			w._row_broken = {2: true, 3: true}
			w._refresh()
		else:
			w.strike_barricade()
		await _shot(what + "_struck")
		if what == "stakes":
			w._hits = WarWorks.STAKE_USES
			w._refresh()
		else:
			w.strike_barricade()
			w.strike_barricade()
		await _shot(what + "_broken")
		w.free()
		for m in men:
			m.free()


func _go() -> void:
	var back := ColorRect.new()
	back.color = Color("6d7a45")
	back.size = Vector2(4000, 4000)
	back.position = -Vector2(2000, 2000)
	back.z_index = -20
	var s: Dictionary = SQ._world()
	var world: Node2D = s.world
	if world.get_parent() == null:
		root.add_child(world)
	world.y_sort_enabled = true
	world.add_child(back)
	var cam := Camera2D.new()
	world.add_child(cam)
	cam.make_current()
	cam.zoom = Vector2(1.6, 1.6)
	cam.position = Iso.ground_to_screen(Vector2(0.5, 0.5)) - Vector2(0, 34)
	if String(Battlefield.arg_value(OS.get_cmdline_user_args(), "--works")) != "":
		await _works(world, cam)
		quit()
		return
	var a := WarRam.new().setup(s.field, world, PackedVector2Array([Vector2(-1.75, 2.75), Vector2(30, 2.75)]), s.crowd)
	var b := WarCatapult.new().setup(s.field, world, PackedVector2Array([Vector2(0.4, 0.4), Vector2(30, 0.4)]), Vector2(28.0, 0.4), s.crowd)
	var c := WarTower.new().setup_tower(s.field, world, PackedVector2Array([Vector2(2.75, -1.75), Vector2(10, -1.75)]), Vector2(30.0, -1.75), s.crowd)
	var all := [a, b, c]
	for e: Variant in all:
		if e.body != null:
			e.body.set_process(false)  # (no crew is here to stand for: this script plays the men's part)
	for k in 40:
		for e: Variant in all:
			if e.body != null:
				_man_it(e.body, true, DT)
		await process_frame
	await _shot("stand")
	for e: Variant in all:
		if e.body == null:
			continue
		for k in 12:
			e.body.stick(e.ground_pos + Vector2(8.0, 1.0 - 0.4 * float(k % 5)))
		_man_it(e.body, false, DT)
	await _shot("arrows")
	for e: Variant in all:
		if e.body != null:
			e.body.wreck()
			(world.get_child(-1) as WarEngineBody).set_process(true)
	for part: Array in [["burn0", 0.6], ["burn1", 3.0], ["fall", 2.05], ["heap", 1.6], ["low", 14.0], ["cold", 14.0]]:
		for k in int(float(part[1]) * 60.0):
			await process_frame
		await _shot(part[0])
	quit()


## The helpers and the men on the top, though no crew is there.
func _man_it(body: WarEngineBody, rolls: bool, delta: float) -> void:
	var n := WarEngineArt.crew_count(body.kind, body.side, &"help")
	while body.helpers.size() < n:
		var h := WarEngineHand.new().setup(body.helpers.size())
		body.helpers.append(h)
		body.add_child(h)
	body.lookouts = WarEngineArt.crew_count(body.kind, body.side, &"top")
	if body._top != null:
		body._top.queue_redraw()
	for i in n:
		body.helpers[i].stand(WarEngineArt.crew_px(body.kind, body.side, &"help", i), body.side == "sw", rolls, delta)
