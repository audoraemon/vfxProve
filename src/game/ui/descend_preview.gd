class_name DescendPreview
extends Node
## Dev hook (descend transition, Task 1): `--transition-preview[=night|day]` on game.tscn plays the DescendTransition alone over a stand-in
## town picture, looping a God's Chamber round and a screenshot round (a click skips, as in the game). With `--capture-descend` it plays
## the two rounds once, writes PNG frames to res://captures/descend/ and quits. `--descend-town=<png>` picks the stand-in town picture
## (default res://captures/descend/standin_<look>.png; a drawn checker when neither exists). Reads and writes no save or settings file.

const OUT := "res://captures/descend/"
## The stand-in "build": the town is ready this long after the clouds are up.
const READY_AFTER := 0.4
## The town shown at rest between rounds.
const LAND_HOLD := 1.2
const TITLE := "The Warning"
const GOD := "Veil"

var look := Town.Look.NIGHT
var capture := false
var town_path := ""
var _transition: DescendTransition
var _display: TextureRect


## Whether the args ask for the preview (or its capture).
static func wanted(args: PackedStringArray) -> bool:
	for a in args:
		if a.begins_with("--transition-preview") or a == "--capture-descend":
			return true
	return false


static func from_args(args: PackedStringArray) -> DescendPreview:
	var p := DescendPreview.new()
	p.name = "DescendPreview"
	p.look = Town.Look.DAY if Battlefield.arg_value(args, "--transition-preview") == "day" else Town.Look.NIGHT
	p.capture = "--capture-descend" in args
	p.town_path = Battlefield.arg_value(args, "--descend-town")
	return p


func _ready() -> void:
	_display = TextureRect.new()
	_display.name = "StandInDisplay"
	_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_display.stretch_mode = TextureRect.STRETCH_SCALE  # as WorldView.display: uv 0..1 over the rect
	_display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display.texture = _town_texture()
	add_child(_display)
	UiScale.notifier.changed.connect(func(_lay: Dictionary) -> void: _display.size = UiScale.area())
	_display.size = UiScale.area()
	_transition = DescendTransition.new()
	if capture:
		_transition.capture_dir = OUT
	add_child(_transition)
	_loop()


func _look_name() -> String:
	return "day" if look == Town.Look.DAY else "night"


## The stand-in town: a capture of a real town, cropped to the area's aspect (WorldView's display stretches its texture over the area).
func _town_texture() -> Texture2D:
	var path := town_path if town_path != "" else OUT + "standin_%s.png" % _look_name()
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(path)) != OK:
		img = Image.create(64, 36, false, Image.FORMAT_RGBA8)
		for y in 36:
			for x in 64:
				img.set_pixel(x, y, Color(0.3, 0.32, 0.4) if (x / 4 + y / 4) % 2 == 0 else Color(0.5, 0.45, 0.35))
		return ImageTexture.create_from_image(img)
	var a := UiScale.area()
	var want := a.x / a.y
	var w := img.get_width()
	var h := img.get_height()
	var crop := Rect2i(0, 0, w, h)
	if float(w) / float(h) > want:
		crop.size.x = int(round(h * want))
		crop.position.x = (w - crop.size.x) / 2
	else:
		crop.size.y = int(round(w / want))
		crop.position.y = (h - crop.size.y) / 2
	return ImageTexture.create_from_image(img.get_region(crop))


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
		var info := {"title": TITLE, "line": DescendTransition.info_line(look, 1, GOD if chamber else ""), "look": look, "chamber": chamber}
		await _transition.pull_up(info)
		await _wait(READY_AFTER)
		_transition.set_ready()
		await _transition.dive(_display)
		await _wait(LAND_HOLD)
		round_no += 1
		if capture and round_no >= 2:
			print("descend capture: frames in ", ProjectSettings.globalize_path(OUT))
			get_tree().quit()
			return
