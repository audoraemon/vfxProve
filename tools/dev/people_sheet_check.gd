extends SceneTree
## Dev: does the graphics card draw the people's pictures as they are in the sheet? Draws the standing, walking and running pictures of every design
## twice, with clip_uv on (Godot's default) and off (what the game does since 2026-12-26), and counts those whose shape is not the sheet's.
## No headless check can see it. On an RTX 4050 with the 3072 x 13056 sheet: 314 of 3072 wrong with it on, none with it off.
## Usage: godot --path . --audio-driver Dummy --resolution 1920x1080 -s tools/dev/people_sheet_check.gd


class Sheet extends Node2D:
	var tex: Texture2D
	var cells: Array[Rect2] = []
	var clip := true

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 1, 0))
		for i in cells.size():
			draw_texture_rect_region(tex, Rect2(Vector2(i % 24, i / 24) * 80.0, Vector2(64, 64)), cells[i], Color.WHITE, false, clip)


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	root.size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var designs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PeopleArt.HD_DIR + "manifest.json")).designs
	var tex: Texture2D = load(PeopleArt.HD_DIR + "atlas.png")
	var img := tex.get_image()
	print("%s, sheet %s" % [RenderingServer.get_video_adapter_name(), tex.get_size()])
	var sheet := Sheet.new()
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sheet.tex = tex
	root.add_child(sheet)
	for clip: bool in [true, false]:
		sheet.clip = clip
		var wrong := {}
		for d: String in designs:
			sheet.cells.clear()
			for k in 96:  # three moves, four ways, eight pictures
				sheet.cells.append(Rect2(designs[d].block[0] + k % 8 * 32, designs[d].block[1] + k / 8 * 32, 32, 32))
			sheet.queue_redraw()
			for f in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var seen := root.get_texture().get_image()
			for i in sheet.cells.size():
				if not _same(img, sheet.cells[i], seen, Vector2i(i % 24, i / 24) * 80):
					wrong[d] = int(wrong.get(d, 0)) + 1
		print("clip_uv %s: wrong pictures %s" % ["on" if clip else "off", wrong if not wrong.is_empty() else "none"])
	quit()


func _same(img: Image, cell: Rect2, seen: Image, at: Vector2i) -> bool:
	for y in 32:
		for x in 32:
			var c := seen.get_pixel(at.x + x * 2, at.y + y * 2)
			if (img.get_pixel(int(cell.position.x) + x, int(cell.position.y) + y).a < 0.5) != (c.g > 0.98 and c.r < 0.02 and c.b < 0.02):
				return false
	return true
