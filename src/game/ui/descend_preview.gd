class_name DescendPreview
extends Node
## Dev hook (descend transition, Task 1): `--transition-preview[=night|day]` on game.tscn plays the DescendTransition into a REAL night: the
## pull-up (the God's Chamber, or the screen as it is), the cloud sky while Game builds the mission (`--mission=<id>` picks it, as for the
## photographs; the Capital's too), then the dive with the mission's own camera driven from far above down to where its intro begins
## (Mission.dive_camera, DescendTransition.dive_zoom), and the intro playing on. It loops a Chamber round and a screenshot round; a click
## skips as in the game. With `--capture-descend` it plays the two rounds once, writes PNG frames to res://captures/descend/ and quits.
## Game runs it on the --show test files (user://test_show*.cfg): the player's save and settings are never read or written.

const OUT := "res://captures/descend/"
## The intro playing on after the landing before the next round.
const LAND_HOLD := 2.0
const GOD := "Veil"

var look := Town.Look.NIGHT
var capture := false
var game: Game
var _transition: DescendTransition


## Whether the args ask for the preview (or its capture).
static func wanted(args: PackedStringArray) -> bool:
	for a in args:
		if a.begins_with("--transition-preview") or a == "--capture-descend":
			return true
	return false


static func from_args(args: PackedStringArray, p_game: Game) -> DescendPreview:
	var p := DescendPreview.new()
	p.name = "DescendPreview"
	p.look = Town.Look.DAY if Battlefield.arg_value(args, "--transition-preview") == "day" else Town.Look.NIGHT
	p.capture = "--capture-descend" in args
	p.game = p_game
	return p


func _ready() -> void:
	_transition = DescendTransition.new()
	if capture:
		_transition.capture_dir = OUT
	add_child(_transition)
	_loop()


func _look_name() -> String:
	return "day" if look == Town.Look.DAY else "night"


## Hides the mission's UI (the HUD's layers and items under the world view's ui node) and returns what it hid.
func _hide_hud(m: Mission) -> Array:
	var hidden := []
	var ui := m._bf.ui_parent()
	if ui == m._bf:
		return hidden
	for n in ui.get_children():
		if (n is CanvasItem or n is CanvasLayer) and n.visible:
			n.visible = false
			hidden.append(n)
	return hidden


## The dive's first frame without the clouds: the world viewport at DIVE_FROM_ZOOM, its pixels of the bare clear colour counted (void).
func _void_report(m: Mission) -> void:
	var img := m._bf.get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	var clear := Mission.CLEAR
	var bare := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if absf(c.r - clear.r) < 0.01 and absf(c.g - clear.g) < 0.01 and absf(c.b - clear.b) < 0.01:
				bare += 1
	var total := (img.get_width() / 2) * (img.get_height() / 2)
	print("descend preview: void at zoom %.2f in %s (%s): %d of %d px" % [DescendTransition.DIVE_FROM_ZOOM, game.mission_id,
		City.current().id(), bare, total])
	if capture:
		img.save_png(ProjectSettings.globalize_path(OUT).path_join("void_%s_%s.png" % [_look_name(), String(game.mission_id).replace("@", "_")]))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _loop() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await _wait(0.3)
	var round_no := 0
	while is_inside_tree():
		var chamber := round_no % 2 == 0
		_transition.capture_prefix = "%s_%s" % [_look_name(), "chamber" if chamber else "screen"]
		var def := MissionBook.get_mission(game.mission_id)
		var info := {"title": def.name, "look": look, "chamber": chamber,
			"line": DescendTransition.info_line(look, def.tier, GOD if chamber else "")}
		await _transition.pull_up(info)
		# Under the clouds, as Game will: the mission is built (a frozen frame), its look set before it starts, then held still until the dive.
		var t0 := Time.get_ticks_msec()
		game.go_to(Game.Screen.MISSION)
		var m: Mission = game._mission
		print("descend preview: build_ms=", Time.get_ticks_msec() - t0)
		m.look_override = look
		if not m.started():
			await m.prewarmed
		m.set_frozen(true)
		var hud := _hide_hud(m)  # Task 2 decides what the HUD does over the dive; here it waits for the landing
		m.dive_camera(DescendTransition.DIVE_FROM_ZOOM)
		await get_tree().process_frame
		await get_tree().process_frame
		_void_report(m)
		_transition.set_ready()
		await _transition.dive(func(t: float) -> void:
			if is_instance_valid(m):
				m.dive_camera(DescendTransition.dive_zoom(t)))
		for n: Object in hud:
			if is_instance_valid(n):
				n.set("visible", true)
		if is_instance_valid(m):
			m.set_frozen(false)
		await _wait(LAND_HOLD)
		round_no += 1
		if capture and round_no >= 2:
			print("descend capture: frames in ", ProjectSettings.globalize_path(OUT))
			get_tree().quit()
			return
