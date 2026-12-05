extends SceneTree
## Dev capture for Wish Rework WR-10 (spec §10): a Tier 1 card with its wish row, the prayers plate of a Tier 1 night, the HUD with a held
## wish (its hollow tick and HELD), and the results with every state (granted, held then granted, failed, unanswered; then the same
## night not ascended, every granted wish lost). The wishes are stand-ins, as no Tier 1 family has its real five in this branch.
## Usage: godot --path . -s tools/dev/wish_rework_shots.gd -- --window=1920x1080 --out=captures/wish_rework_1920
## Uses no save file: the board runs on a fresh SaveFile in memory.


## A keep wish the shots hold by hand.
class HeldWish extends MissionWish:
	var on := false

	func held() -> bool:
		return on


func _shot(path: String) -> void:
	get_root().get_texture().get_image().save_png(path)


func _def(id: String, title: String, text: String, how: String, cat: StringName, keep := false) -> WishDef:
	var d := WishDef.make(id, text, cat, 10, HeldWish).with_how(how)
	d.title = title
	d.keep = keep
	return d


func _result(ascended: bool) -> Dictionary:
	var wishes := [
		{"text": "Unheard Omen", "type": "Malice", "state": "granted", "reward": 10, "lost": not ascended, "why": ""},
		{"text": "Peaceful Streets", "type": "Salvation", "state": "granted", "reward": 10, "lost": not ascended, "why": ""},
		{"text": "The Rider Who Never Came", "type": "Reunion", "state": "failed", "reward": 10, "lost": false, "why": "Your father did not get home"},
		{"text": "Bread for the Hungry Quarter", "type": "Prosperity", "state": "unanswered", "reward": 10, "lost": false, "why": "No wonder was seen"}]
	return {"mission": "warning", "won": true, "goal": {"label": "Warn the Temple"},
		"descend": {"tier": 1, "main": true, "main_reward": 20, "ascended": ascended, "caught": "" if ascended else "dawn", "wishes": wishes,
			"lost_text": "" if ascended else "lost: dawn came", "earned": 40 if ascended else 20, "kept": 2 if ascended else 0, "traits": [],
			"bank": {"believers": 40 if ascended else 20, "total": 120, "night": 3, "progress": "", "bests": PackedStringArray()}}}


func _init() -> void:
	UiScale.install(self)
	var size := UiScale.window_arg(OS.get_cmdline_user_args())
	if size != Vector2i.ZERO:
		DisplayServer.window_set_size(size)
		get_root().size = size
	var out := "res://captures/wish_rework"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var defs: Array[WishDef] = [
		_def("omen", "Unheard Omen", "Let the Temple's warning go unheard", "Stop the rider before he reaches the Temple (look for the RIDER tag)", &"malice"),
		_def("streets", "Peaceful Streets", "Keep the market quarter calm", "Keep every street quiet until you ascend", &"salvation", true)]
	MissionWishes.register_for_test("warning", defs)
	for f in 10:
		await process_frame
	var save := SaveFile.new()
	var board := MissionBoard.new().setup(save, "warning")
	board.open_tab(1)
	get_root().add_child(board)
	for f in 20:
		await process_frame
	_shot(out + "_card.png")
	board.queue_free()
	await process_frame
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = "warning"
	m.board = true
	m.wish_seed = Descent.seed_for(0, "warning")
	m.forced_mission_wishes = defs
	get_root().add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(PackedStringArray(["heaven", "tsunami", "cinder", "nova"]), 7)
	var waited := 0
	while not m._hud.praying and waited < 6000:
		await process_frame
		waited += 1
	for f in 20:
		await process_frame
	_shot(out + "_prayers.png")
	waited = 0
	while m._hud.praying and waited < 6000:
		await process_frame
		waited += 1
	Hud.details = true
	for w in m._descent.wishes:
		if w.def.keep:
			(w as HeldWish).on = true
	for f in 30:
		await process_frame
	_shot(out + "_held.png")
	Hud.details = false
	for f in 10:
		await process_frame
	_shot(out + "_held_collapsed.png")
	m.queue_free()
	await process_frame
	for k in 2:
		var res := ResultsScreen.new()
		get_root().add_child(res)
		res.setup(_result(k == 0))
		for f in 20:
			await process_frame
		_shot(out + ("_results.png" if k == 0 else "_results_lost.png"))
		res.queue_free()
		await process_frame
	quit()
