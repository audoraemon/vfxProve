class_name Battlefield
extends Node2D
const BPX95 := preload("res://src/core/bench_prof.gd")
## The shared world effects play in: iso ground plane, y-sorted world layer, overhead and distortion layers,
## camera with shake, positional sound, lights, destructible buildings, units, screen glow, impact post and
## screen flash, all wired into one FxContext. The VFX sandbox and the KAK game each add one as a child.

## Canvas layers: the town's look puts its grade (lit by TownPools' light map) at 1 (TownGrade), so the glow, the post
## and the flash (and the HUD) stay above them and spell glows stay bright at night.
const GLOW_LAYER := 3
const BenchProf := preload("res://src/core/bench_prof.gd")

var ctx := FxContext.new()
## Seeds unit spawns and effect randomness; reseeded by reset().
var rng := RandomNumberGenerator.new()
var camera: CameraShake
## A town look's own ambient (TownLook.ambient; Town sets it): the effects' dim scales it. 1.0 in CURRENT.
var base_ambient := 1.0
## Transform Iso.BASIS: floors and ground previews added here are authored in ground units.
var ground_plane: Node2D
## CanvasLayer 6 for HUD controls (empty until the owner adds some).
var hud_layer: CanvasLayer

var _flash_rect: ColorRect
var _flash_tween: Tween


func _ready() -> void:
	ground_plane = Node2D.new()
	ground_plane.name = "GroundPlane"
	ground_plane.transform = Iso.BASIS
	ground_plane.z_index = -10
	add_child(ground_plane)

	var world := Node2D.new()
	world.name = "WorldLayer"
	world.y_sort_enabled = true
	add_child(world)

	# Dim only darkens the ground; buildings and enemies darken themselves via LightField.ambient
	# so effect light on them still reads in the dark.
	var dim_layer := Node2D.new()
	dim_layer.name = "DimLayer"
	dim_layer.z_index = -6
	add_child(dim_layer)

	var overhead_back := Node2D.new()
	overhead_back.name = "OverheadBackLayer"
	overhead_back.z_index = 8
	add_child(overhead_back)

	var overhead := Node2D.new()
	overhead.name = "OverheadLayer"
	overhead.z_index = 10
	add_child(overhead)

	var distort := Node2D.new()
	distort.name = "DistortLayer"
	distort.z_index = 20
	add_child(distort)

	camera = CameraShake.new()
	camera.name = "Camera"
	add_child(camera)
	camera.make_current()
	var listener := AudioListener2D.new()
	camera.add_child(listener)
	listener.make_current()

	var sfx := Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)

	var lights := LightField.new()
	lights.name = "Lights"
	add_child(lights)
	var env := EnvironmentField.new()
	env.name = "Environment"
	add_child(env)
	env.lights = lights
	env.world_parent = world
	env.fx_parent = overhead
	env.fx_back = overhead_back

	var field := EnemyField.new()
	field.env = env
	field.lights = lights
	field.name = "EnemyField"
	add_child(field)

	hud_layer = CanvasLayer.new()
	hud_layer.name = "HudLayer"
	hud_layer.layer = 6
	ui_parent().add_child(hud_layer)

	# Glow sits above the world and effects, below the impact post and flash.
	var glow_layer := CanvasLayer.new()
	glow_layer.layer = GLOW_LAYER
	add_child(glow_layer)
	var glow := ColorRect.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var glow_mat := ShaderMaterial.new()
	glow_mat.shader = preload("res://shaders/glow_post.gdshader")
	glow.material = glow_mat
	glow_layer.add_child(glow)

	var post_layer := CanvasLayer.new()
	post_layer.layer = 4
	add_child(post_layer)
	var impact := Impact.new()
	impact.name = "Impact"
	add_child(impact)
	impact.setup(post_layer, dim_layer, camera)

	var flash_layer := CanvasLayer.new()
	flash_layer.layer = 5
	add_child(flash_layer)
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_layer.add_child(_flash_rect)

	# F3 shows the frame rate.
	var fps_meter := FpsMeter.new()
	fps_meter.name = "FpsMeter"
	ui_parent().add_child(fps_meter)

	# F7 flips the buildings between their sprites and the procedural art (PixelLab structures proof).
	var art_toggle := ArtToggle.new()
	art_toggle.name = "ArtToggle"
	art_toggle.env = env
	ui_parent().add_child(art_toggle)

	ctx.field = field
	ctx.env = env
	ctx.lights = lights
	ctx.shake = camera
	ctx.sfx = sfx
	ctx.ground = ground_plane
	ctx.world = world
	ctx.overhead_back = overhead_back
	ctx.overhead = overhead
	ctx.impact = impact
	ctx.distort = distort
	ctx.rng = rng
	ctx.flash = flash


## Margin (world px) round the camera's view inside which people count as on screen.
const VIEW_MARGIN := 48.0
## When above 0, the "on screen" view is the screen at this zoom instead of the camera's. Missions keep it at the zoom their camera
## had before the zoom cap (2026-11-09, Mission.SIM_PLAY_ZOOM): the cap shows less town, but off-screen people still step at the
## rate the missions were tuned and gated with. 0 (the default): the view is just what the camera shows.
var sim_zoom := 0.0
## The frame the simulation sees, in screen px at zoom 1, whatever the window or the world viewport is (640x360): people step
## by what the 640x360 design view shows, never by the real viewport size, so a wider window changes nothing in the sim.
const SIM_VIEW := Vector2(640, 360)


func sim_view_size() -> Vector2:
	return SIM_VIEW / (sim_zoom if sim_zoom > 0.0 else camera.logical_zoom())


## Where this world's UI goes: the hosting WorldView's ui node, or the battlefield itself when not hosted.
func ui_parent() -> Node:
	return WorldView.ui_parent(self)


## The mouse in world-viewport px.
func mouse_screen() -> Vector2:
	return WorldView.mouse_in_view(self)


func _process(_delta: float) -> void:
	var t__ := BPX95.begin()
	_process__raw(_delta)
	BPX95.add(&"p:battlefield", t__)


func _process__raw(_delta: float) -> void:
	ctx.lights.ambient = base_ambient * (1.0 - ctx.impact.dim_level() * 0.85)
	var size := sim_view_size()
	Person.view = Rect2(camera.get_screen_center_position() - size * 0.5, size).grow(VIEW_MARGIN)
	Structure.view = Person.view


## Full-screen flash of `color` that fades out over `seconds`.
func flash(color: Color, seconds: float) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash_rect.color = color
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_rect, "color:a", 0.0, seconds) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Reseed, lift the dim and clear effects, units, lights and buildings. The owner then builds its map and spawns
## its units (in that order, so spawns avoid the new buildings).
func reset(seed_value: int) -> void:
	rng.seed = seed_value
	ctx.impact.dim(0.0, 100.0)
	clear_effects()
	ctx.field.clear()
	ctx.lights.clear()
	ctx.env.clear()
	ctx.env.rng.seed = seed_value


## Free every effect node in the overhead and distortion layers, and what an effect left in the world for good (the
## Light of Solaris's pit).
func clear_effects() -> void:
	for layer in [ctx.overhead_back, ctx.overhead, ctx.distort]:
		for c in layer.get_children():
			c.queue_free()
	for layer in [ctx.world, ctx.ground]:
		for c in layer.get_children():
			if c.is_in_group(SolarisPit.GROUP):
				c.queue_free()  # the Light of Solaris's pit, Earthshatter's crack
	if ctx.crowd != null and ctx.crowd.fires != null:
		ctx.crowd.fires.clear_patches()  # Dragonfire's ground fire: no unseen fire is left
	if ctx.crowd != null and ctx.crowd.trail_fire != null:
		ctx.crowd.trail_fire.clear()  # Ember's trail fire too


## End every power still playing (v0.09, between the acts of a night): each effect is cut short, freeing what it made,
## so an old act's cast kills nobody in the next act, and the dim it cast is lifted. Fires on buildings and their smoke
## (the structures' own particles in these layers) and ruins are the town's, not effects: they stay.
func end_powers() -> void:
	for c in ctx.overhead.get_children():
		if c is FxTimeline:
			(c as FxTimeline).end_now()
	for layer in [ctx.world, ctx.ground]:
		for c in layer.get_children():
			if c is MoonCraters:
				# The Moon's Face's craters are an act's cast too: they take nobody in the next act (VT5).
				layer.remove_child(c)
				c.queue_free()
	ctx.impact.dim(0.0, 100.0)


## Ground point under the mouse.
func mouse_ground() -> Vector2:
	return Iso.screen_to_ground(get_canvas_transform().affine_inverse() * mouse_screen())


## Small outlined debug text at the top left of the HUD layer.
func add_debug_label() -> Label:
	var label := Label.new()
	label.position = Vector2(6, 4)
	label.add_theme_font_override("font", UiTheme.font())  # the UI face; nothing under 11 u
	label.add_theme_font_size_override("font_size", UiTheme.px(UiTheme.TEXT_S))
	label.add_theme_color_override("font_color", Color("cfd8e8"))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 2)
	hud_layer.add_child(label)
	return label


## Save the next drawn frame of the root (world and UI) to res://captures/<file_name>: window-sized, the root draws at full resolution.
func save_capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_tree().root.get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://captures")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join(file_name)
	img.save_png(path)
	print("captured ", path)


func wait_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Time frames for `seconds` of real time and print one bench line.
func bench(label: String, seconds := 9.0) -> void:
	var worst := 0.0
	var total := 0.0
	var frames := 0
	var times := PackedFloat32Array()  # every frame's ms after the first three, for the slowest 1% (Crusade War CW27)
	# Draw calls and primitives do not depend on how busy the machine is, so they compare across runs when fps won't.
	var calls := 0.0
	var prims := 0.0
	# --bench-prof (capital plan, Task 13): each system's share of the frame (BenchProf), the engine's own process
	# time, and the renderer's CPU and GPU time. Off by default: the timers cost a little themselves.
	var prof := "--bench-prof" in OS.get_cmdline_user_args()
	# --bench-noui (dev): hide the hosted UI for the run, to tell what the HUD and overlays cost (draw calls and fps).
	if "--bench-noui" in OS.get_cmdline_user_args() and WorldView.of(self) != null:
		(WorldView.of(self).ui as Node).process_mode = Node.PROCESS_MODE_DISABLED
		for c in WorldView.of(self).ui.get_children():
			if c is CanvasItem or c is CanvasLayer:
				c.visible = false
	var vp := get_tree().root.get_viewport_rid()  # the root: the window, not the hosted world viewport
	var process_ms := 0.0
	var render_cpu := 0.0
	var render_gpu := 0.0
	if prof:
		RenderingServer.viewport_set_measure_render_time(vp, true)
		BenchProf.reset()
		BenchProf.on = true
	var wvp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(wvp, true)
	var w_cpu := 0.0
	var w_gpu := 0.0
	var slow_rows := []
	var ph := PhaseEnd.new()
	ph.process_priority = 1 << 30
	ph.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(ph)
	RenderingServer.frame_pre_draw.connect(ph.pre)
	RenderingServer.frame_post_draw.connect(ph.post)
	var last := Time.get_ticks_usec()
	var start := last
	while (frames < 540) if DisplayServer.get_name() == "headless" else (Time.get_ticks_usec() - start < int(seconds * 1_000_000.0)):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		slow_rows.append([ms, BenchProf._usec.duplicate(), BenchProf._counts.duplicate()])
		ph.top(now)
		w_cpu += RenderingServer.viewport_get_measured_render_time_cpu(wvp)
		w_gpu += RenderingServer.viewport_get_measured_render_time_gpu(wvp)
		last = now
		if frames > 2:
			worst = maxf(worst, ms)
			times.append(ms)
		total += ms
		frames += 1
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		if prof:
			process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			render_cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
			render_gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var order := range(3, slow_rows.size())
	for q: int in order:
		var parts := []
		for k: Variant in slow_rows[q][1]:
			parts.append([float(int(slow_rows[q][1][k]) - int(slow_rows[q - 1][1].get(k, 0))) / 1000.0, k])
		parts.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		var line := "SLOW frame=%d ms=%.2f" % [q, slow_rows[q][0]]
		for e: Array in parts:
			if float(e[0]) >= 0.04:
				line += " %s:%.2f" % [e[1], e[0]]
		for k: Variant in slow_rows[q][2]:
			var dn := int(slow_rows[q][2][k]) - int(slow_rows[q - 1][2].get(k, 0))
			if dn != 0 and String(k) in ["people_ticked", "path_calls", "nf:war_squad._look", "people_drawn", "nf:war_rank_layer._rebuild"]:
				line += " N%s:%d" % [String(k).replace(":", "."), dn]
		print(line)
	print("phase[%s] nodes=%.2f deferred=%.2f draw=%.2f rest=%.2f world_cpu=%.2f world_gpu=%.2f nodes_n=%d objects=%d items=%d" % [label, ph.a / 1000.0 / frames, ph.b / 1000.0 / frames, ph.c / 1000.0 / frames, ph.d / 1000.0 / frames, w_cpu / frames, w_gpu / frames,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))])
	# The slowest 1% of frames: their mean (low1_ms) and the median frame (med_ms).
	times.sort()
	var tail := maxi(times.size() / 100, 1)
	var low_sum := 0.0
	for i in tail:
		low_sum += times[times.size() - 1 - i]
	var low_ms := low_sum / tail if not times.is_empty() else 0.0
	var med_ms := times[times.size() / 2] if not times.is_empty() else 0.0
	print("bench[%s] frames=%d avg_ms=%.2f avg_fps=%.1f worst_ms=%.2f min_fps=%.1f draw_calls=%d primitives=%d med_ms=%.2f low1_ms=%.2f low1_fps=%.1f bake_ms=%.0f" % [
		label, frames, total / frames, 1000.0 * frames / total, worst, 1000.0 / worst, roundi(calls / frames),
		roundi(prims / frames), med_ms, low_ms, 1000.0 / maxf(low_ms, 0.001), WarFieldFloor.last_bake_ms])
	if prof:
		BenchProf.on = false
		print("prof[%s] process=%.2fms render_cpu=%.2fms render_gpu=%.2fms %s" % [label, process_ms / frames,
			render_cpu / frames, render_gpu / frames, BenchProf.report(frames)])


## Stop voices and effects before quitting so the audio server does not leak playbacks.
func quit(code := 0) -> void:
	ctx.sfx.stop_all("")
	clear_effects()
	await wait_frames(3)
	# Stopped playbacks are released by the audio thread; give it real time (fixed-fps frames can be ~1 ms).
	OS.delay_msec(150)
	await wait_frames(1)
	Sfx.clear_cache()
	get_tree().quit(code)


## Value of a `key=value` command-line argument, or "".
static func arg_value(args: PackedStringArray, key: String) -> String:
	for a in args:
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return ""


## Held WASD / arrow keys as a pan direction (not normalized; zero when none are held).
static func key_pan_dir() -> Vector2:
	var pan := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		pan.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		pan.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		pan.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		pan.y += 1
	return pan


class PhaseEnd:
	extends Node
	var a := 0
	var b := 0
	var c := 0
	var d := 0
	var t0 := 0
	var t1 := 0
	var t2 := 0
	var t3 := 0

	func top(now: int) -> void:
		if t3 > 0:
			d += now - t3
		t0 = now

	func _process(_delta: float) -> void:
		t1 = Time.get_ticks_usec()
		if t0 > 0:
			a += t1 - t0

	func pre() -> void:
		t2 = Time.get_ticks_usec()
		if t1 > 0:
			b += t2 - t1

	func post() -> void:
		t3 = Time.get_ticks_usec()
		if t2 > 0:
			c += t3 - t2
