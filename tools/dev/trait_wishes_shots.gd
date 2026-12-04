extends SceneTree
## Dev capture for Trait Wishes (spec §6): a Tier 4 mission card with its wish row and the prayers plate of a Tier 4 trait night, with a
## fallback note, at the window's real size (a -s script ignores --window unless it is passed after "--").
## The window is sized through DisplayServer, since a -s script does not take --window by itself.
## Usage: godot --path . -s tools/dev/trait_wishes_shots.gd -- --window=1920x1080 --out=docs/superpowers/specs/assets/trait-wishes/1920
## Uses no save file: the board runs on a fresh SaveFile in memory.

func _shot(path: String) -> void:
	get_root().get_texture().get_image().save_png(path)


func _init() -> void:
	UiScale.install(self)
	var size := UiScale.window_arg(OS.get_cmdline_user_args())
	if size != Vector2i.ZERO:
		DisplayServer.window_set_size(size)
		get_root().size = size
	var out := "res://captures/trait_wishes"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	for f in 10:
		await process_frame
	var save := SaveFile.new()
	var board := MissionBoard.new().setup(save, "sermon")
	board.open_tab(4)
	get_root().add_child(board)
	for f in 20:
		await process_frame
	_shot(out + "_card.png")
	board.queue_free()
	await process_frame
	City.use(&"aldermere")
	var forced: Array[TraitDef] = [TraitBook.by_id("festival_night"), TraitBook.by_id("thunderstorm")]
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = "sermon"
	m.board = true
	m.wish_seed = Descent.seed_for(0, "sermon")
	m.forced_trait_defs = forced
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
	m._descent.notes.append(Descent.FALLBACK_NOTE % "Thunderstorm")
	for f in 5:
		await process_frame
	_shot(out + "_prayers_note.png")
	quit()
