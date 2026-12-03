extends SceneTree
## Dev capture for Civilization Traits (spec §6): a Tier 4 mission card, the night traits plate and the TAB list at 640x360 (a -s script ignores --window, so larger sizes need a hosted scene).
## Usage: godot --path . -s tools/dev/civ_traits_shots.gd -- --out=docs/superpowers/specs/assets/civ-traits/640
## Uses no save file: the board runs on a fresh SaveFile in memory.

func _init() -> void:
	UiScale.install(self)
	var out := "res://captures/civ_traits"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var save := SaveFile.new()
	var board := MissionBoard.new().setup(save, "sermon")
	board.open_tab(4)
	get_root().add_child(board)
	for f in 20:
		await process_frame
	UiScale.root_image(get_root()).save_png(out + "_card.png")
	board.queue_free()
	await process_frame
	City.use(&"aldermere")
	var forced: Array[TraitDef] = [TraitBook.by_id("festival_night"), TraitBook.by_id("thunderstorm")]
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = "prisoner"
	m.board = true
	m.wish_seed = Descent.seed_for(0, "prisoner")
	m.forced_trait_defs = forced
	get_root().add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(PackedStringArray(["heaven", "tsunami", "cinder", "nova"]), 7)
	var waited := 0
	while (m._hud.intro or not m._hud._played) and waited < 3000:
		await process_frame
		waited += 1
	for f in 30:
		await process_frame
	UiScale.root_image(get_root()).save_png(out + "_plate.png")
	m._hud.advance(9.0)
	Hud.details = true
	for f in 10:
		await process_frame
	UiScale.root_image(get_root()).save_png(out + "_tab.png")
	quit()
