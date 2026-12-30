class_name CrackNet
extends Node2D
## A network of cracks in the paving: jagged, with side forks and splinters, drawn in whole art pixels on the ground layer (see `place`). The far
## lip's broken stone, the glow of the deep between, its light on the lips. `progress` spreads it out from the centre; `heat` cools it to dark
## cracks and `charge` flickers blue lightning through it.

## Polylines: {pts: screen px from the centre, d: ground units from the centre along the cracks, w: width 0..1}.
var lines: Array[Dictionary] = []
## Distance from the centre the growth front reaches at `progress` 1.
var reach := 0.0
var progress := 0.0
var heat := 1.0
## White-hot growth front; faded out once the cracks have opened.
var hot := 1.0
var charge := 0.0
var fade := 1.0
## Kept for the effects that set them: no star is drawn where cracks meet, and nothing is drawn again once the mask is made.
var star := true
var redraw_every := 0.0
## The mask's margin round the cracks, for their light on the paving (px).
const MARGIN := 8
const SH := preload("res://shaders/crack.gdshader")
var _time := 0.0
var _mask: ImageTexture
var _corner := Vector2.ZERO
var _mat: ShaderMaterial


func _process(delta: float) -> void:
	_time += delta
	if _mask == null:
		if lines.is_empty():
			return
		_make_mask()
	visible = progress > 0.0 and fade > 0.0
	_mat.set_shader_parameter(&"u_time", _time)
	_mat.set_shader_parameter(&"front", progress)
	_mat.set_shader_parameter(&"heat", heat)
	_mat.set_shader_parameter(&"hot", hot)
	_mat.set_shader_parameter(&"charge", charge)
	_mat.set_shader_parameter(&"fade", fade)


## Draws the cracks once into a mask of whole pixels (crack.gdshader reads it): widest where they start, the narrow ones first, so a wide crack
## lies over its forks.
func _make_mask() -> void:
	var box := Rect2(Vector2.ZERO, Vector2.ZERO)
	for line in lines:
		for p: Vector2 in line.pts:
			box = box.expand(p)
	_corner = box.position.floor() - Vector2.ONE * MARGIN
	var size := Vector2i((box.end - _corner).ceil()) + Vector2i.ONE * MARGIN
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for n in range(lines.size() - 1, -1, -1):
		var pts: PackedVector2Array = lines[n].pts
		var ds: PackedFloat32Array = lines[n].d
		var ws: PackedFloat32Array = lines[n].w
		for i in pts.size() - 1:
			var steps := maxi(ceili(maxf(absf(pts[i + 1].x - pts[i].x), absf(pts[i + 1].y - pts[i].y))), 1)
			for k in steps + 1:
				var f := float(k) / steps
				var w := lerpf(ws[i], ws[i + 1], f)
				var across := 1.0 + 5.5 * w
				var tall := 1.0 + 3.6 * w
				var p := pts[i].lerp(pts[i + 1], f) - _corner
				img.fill_rect(Rect2i(roundi(p.x - across * 0.5), roundi(p.y - tall * 0.5), maxi(roundi(across), 1), maxi(roundi(tall), 1)),
					Color(minf(lerpf(ds[i], ds[i + 1], f) / reach, 1.0), minf(w, 1.0), 0.0))
	_mask = ImageTexture.create_from_image(img)
	_mat = ShaderMaterial.new()
	_mat.shader = SH
	material = _mat
	queue_redraw()


func _draw() -> void:
	if _mask != null:
		draw_texture(_mask, _corner)


## Puts the net on the ground layer centred on ground point `at`, drawing in screen pixels from there.
func place(at: Vector2) -> void:
	transform = Iso.BASIS.affine_inverse()
	position = Iso.BASIS.affine_inverse() * Iso.ground_to_screen(at).round()  # on whole pixels


## Builds `count` long cracks radiating from the centre (starting at `base_angle`), each with side forks that
## sometimes split again, plus short splinters round the centre. `width` scales how wide the cracks start.
## Returns the main cracks as ground polylines from the centre.
func build_radial(rng: RandomNumberGenerator, count: int, length: float, base_angle: float, width := 1.0,
		splinters := 12, step := 0.24, forks := Vector2i(3, 5)) -> Array[PackedVector2Array]:
	var mains: Array[PackedVector2Array] = []
	for i in count:
		var a := base_angle + TAU * i / count + rng.randf_range(-0.1, 0.1)
		var main := crack_line(rng, Vector2.ZERO, a, length * rng.randf_range(0.86, 1.08), step, width, 0.15 * width, 0.0)
		lines.append(main)
		var g: PackedVector2Array = main.g
		var ds: PackedFloat32Array = main.d
		var ws: PackedFloat32Array = main.w
		mains.append(g)
		reach = maxf(reach, ds[ds.size() - 1])
		# Side forks, some splitting again.
		for f in rng.randi_range(forks.x, forks.y):
			var k := rng.randi_range(int(g.size() * 0.12), int(g.size() * 0.85))
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var fa := a + side * rng.randf_range(0.45, 1.05)
			var fork := crack_line(rng, g[k], fa, rng.randf_range(0.5, 1.5) * (1.0 - 0.45 * float(k) / g.size()) * length / 5.6,
				step / 1.5, ws[k] * 0.7, 0.06 * width, ds[k])
			lines.append(fork)
			var fg: PackedVector2Array = fork.g
			if rng.randf() < 0.45 and fg.size() > 3:
				var m := int(fg.size() * 0.5)
				var fws: PackedFloat32Array = fork.w
				var fds: PackedFloat32Array = fork.d
				lines.append(crack_line(rng, fg[m], fa - side * rng.randf_range(0.5, 0.95),
					rng.randf_range(0.3, 0.6) * length / 5.6, step * 0.54, fws[m] * 0.7, 0.05 * width, fds[m]))
	# Short splinters round the centre.
	for i in splinters:
		var a := base_angle + TAU * (i + 0.5) / splinters + rng.randf_range(-0.15, 0.15)
		lines.append(crack_line(rng, Vector2.ZERO, a, rng.randf_range(0.35, 0.95) * length / 5.6, step * 0.58, 0.6 * width,
			0.06 * width, 0.0))
	reach = maxf(reach, 0.01)
	return mains


## One jagged crack: zig-zag steps that mostly alternate sides around a slowly drifting heading.
## Returns {g: ground points from the centre, pts: screen px from the centre, d: distance from the centre, w: 0..1}.
static func crack_line(rng: RandomNumberGenerator, start: Vector2, angle: float, length: float, step: float, w0: float,
		w1: float, d0: float) -> Dictionary:
	var g := PackedVector2Array([start])
	var pts := PackedVector2Array([Iso.ground_to_screen(start)])
	var ds := PackedFloat32Array([d0])
	var ws := PackedFloat32Array([w0])
	var p := start
	var dev := rng.randf_range(-0.4, 0.4)
	var drift := 0.0
	var run := 0.0
	while run < length:
		var flip := rng.randf() < 0.7
		var side := (-1.0 if dev > 0.0 else 1.0) if flip else (1.0 if dev > 0.0 else -1.0)
		dev = side * (rng.randf_range(0.2, 0.7) if flip else rng.randf_range(0.1, 0.45))
		drift = clampf(drift + rng.randf_range(-0.08, 0.08), -0.18, 0.18)
		var s := minf(step * rng.randf_range(0.6, 1.4), length - run + 0.01)
		p += Vector2.from_angle(angle + drift + dev) * s
		run += s
		g.append(p)
		pts.append(Iso.ground_to_screen(p))
		ds.append(d0 + run)
		ws.append(lerpf(w0, w1, clampf(run / length, 0.0, 1.0)))
	return {"g": g, "pts": pts, "d": ds, "w": ws}
