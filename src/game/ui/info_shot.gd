class_name InfoShot
extends SubViewport
## One live picture of the Mission Info Panel: a second camera on the night's own world (it shares the world viewport's world_2d), looking
## at a spot's ground, rendered once into a texture. The HUD's map tags live in screen space and are not part of the world, so a picture
## carries none; the panel draws its own ring over it. Headless runs render nothing and get a placeholder texture.

## The least ground box a picture shows (ground units, 4:3), and the margin around the people it frames.
const MIN_BOX := Vector2(6.0, 4.5)
const PAD := 2.0



## Where a spot's picture looks, in ground units: the living people's bounds padded by PAD (at least MIN_BOX, grown to 4:3); else MIN_BOX
## centred on `at`; Rect2() (no picture) for a spot that names neither. A spot's dead or freed people are ignored.
static func frame_for(spot: Dictionary) -> Rect2:
	if spot.is_empty():
		return Rect2()
	var pts: Array[Vector2] = []
	for p in spot.get("people", []):
		if is_instance_valid(p) and p.is_alive():
			pts.append(p.ground_pos)
	var centre: Vector2
	var box := MIN_BOX
	if pts.is_empty():
		if not spot.has("at"):
			return Rect2()
		centre = spot["at"]
	else:
		var lo := pts[0]
		var hi := pts[0]
		for q in pts:
			lo = lo.min(q)
			hi = hi.max(q)
		centre = (lo + hi) * 0.5
		box = (hi - lo + Vector2(PAD, PAD) * 2.0).max(MIN_BOX)
	# 4:3 in ground units: grow the short side.
	if box.x / box.y > MIN_BOX.x / MIN_BOX.y:
		box.y = box.x * MIN_BOX.y / MIN_BOX.x
	else:
		box.x = box.y * MIN_BOX.x / MIN_BOX.y
	return Rect2(centre - box * 0.5, box)


## The screen-space (world pixel) rectangle a ground frame shows at 4:3: its iso bounding box, grown to 4:3 about its centre.
static func view_for(frame: Rect2) -> Rect2:
	var centre := Iso.ground_to_screen(frame.get_center())
	var w := (frame.size.x + frame.size.y) * 32.0
	var h := (frame.size.x + frame.size.y) * 16.0
	if w / h < 4.0 / 3.0:
		w = h * 4.0 / 3.0
	else:
		h = w * 3.0 / 4.0
	return Rect2(centre - Vector2(w, h) * 0.5, Vector2(w, h))


## Whether pictures are really rendered here (not a headless run).
static func renders() -> bool:
	return DisplayServer.get_name() != "headless"


## A neutral stand-in picture of `size`, for runs that cannot render.
static func placeholder(size: Vector2i) -> Texture2D:
	var img := Image.create(maxi(size.x, 1), maxi(size.y, 1), false, Image.FORMAT_RGBA8)
	img.fill(Color(0.16, 0.2, 0.14))
	return ImageTexture.create_from_image(img)


## Aim at `spot` in `world`'s world and render one frame of `size` px; the texture fills in on the next frame. `world` is the world's
## viewport (WorldView.viewport). An empty frame, or a run that cannot render, gives the placeholder.
func shoot(spot: Dictionary, world: Viewport, size: Vector2i) -> Texture2D:
	var frame := frame_for(spot)
	if not renders() or world == null or not frame.has_area():
		return placeholder(size)
	disable_3d = true
	snap_2d_vertices_to_pixel = true
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	world_2d = world.world_2d
	self.size = size
	# Framed by the viewport's own canvas transform, not a Camera2D: a picture is a fixed size, so the screen fit that every camera
	# zoom gets (CameraShake.zoom_to, test_ui_scale's zoom lint) must not apply here.
	var view := view_for(frame)
	var s := float(size.x) / view.size.x
	canvas_transform = Transform2D(0.0, Vector2(s, s), 0.0, -view.position * s)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	return get_texture()
