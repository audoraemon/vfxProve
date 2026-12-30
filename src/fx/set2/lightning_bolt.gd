class_name LightningBolt
extends Node2D
## A stroke of lightning between two screen points, in whole art pixels: a white-hot channel that wanders in steps, side branches that thin out
## to nothing, a thin blue-violet skin and a faint glow in the air. It stands in one place, as a real one does: it flickers as the stroke runs down
## the same channel again, and at the end it breaks up into beads. All its spans go to the renderer as one triangle array, made once.

var from := Vector2.ZERO
var to := Vector2.ZERO
var life := 0.2
var thickness := 1.0
var branches := 2
var glow := Color("5aa8ff")
## Kept for the effects that set it; the channel no longer jumps to a new shape.
var jitter_every := 0.045
## Fork length range as a fraction of the bolt, and how far forks may swing off the bolt's direction (radians).
var fork_reach := Vector2(0.15, 0.35)
var fork_angle := 0.9
var rng := RandomNumberGenerator.new()

## From this share of its life on the channel is only an afterglow, and from LATE broken into beads.
const AFTER := 0.55
const LATE := 0.78
var _age := 0.0
var _stage := -1
var _next_flicker := 0.0
## Per stroke: its spans, [y or x, from, to, half width there] each a whole pixel; the main channel first.
var _strokes: Array[PackedVector2Array] = []
var _widths: Array[Vector2] = []
var _beads := 0


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	if _strokes.is_empty():
		_build()
	var k := _age / life
	var stage := 0 if k < AFTER else (1 if k < LATE else 2)
	if stage != _stage:
		_stage = stage
		queue_redraw()
	# The stroke runs down the same channel again and again.
	_next_flicker -= delta
	if _next_flicker <= 0.0:
		_next_flicker = rng.randf_range(0.03, 0.06)
		modulate.a = (1.0 if rng.randf() < 0.68 else 0.55) if stage == 0 else 0.9


func _build() -> void:
	_beads = rng.randi_range(0, 1023)
	var dist := from.distance_to(to)
	var main := _jag(from, to, dist * (0.085 if thickness > 0.0 else 0.045))
	_strokes.append(main)
	_widths.append(Vector2(thickness, thickness) * 0.5 + Vector2(0.4, 0.8))
	for i in branches:
		var k := rng.randi_range(1, maxi(int(main.size() * 0.75), 1))
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var dir := (to - from).normalized().rotated(side * rng.randf_range(0.35, 1.0) * fork_angle)
		var fork_len := dist * rng.randf_range(fork_reach.x, fork_reach.y)
		var fork := _jag(main[mini(k, main.size() - 1)], main[mini(k, main.size() - 1)] + dir * fork_len, fork_len * 0.13)
		_strokes.append(fork)
		_widths.append(Vector2(maxf(thickness * 0.35, 0.3), -0.35))
		if fork.size() > 6:  # and a twig on it
			var j := rng.randi_range(2, fork.size() - 3)
			var twig := dir.rotated(-side * rng.randf_range(0.4, 0.9)) * fork_len * rng.randf_range(0.25, 0.5)
			_strokes.append(_jag(fork[j], fork[j] + twig, fork_len * 0.05))
			_widths.append(Vector2(0.1, -0.4))


## Midpoint displacement between a and b, down to steps of about 5 px.
func _jag(a: Vector2, b: Vector2, amp: float) -> PackedVector2Array:
	var pts := PackedVector2Array([a, b])
	var push := amp
	var step := a.distance_to(b)
	while step > 5.5:
		var next := PackedVector2Array([pts[0]])
		for i in pts.size() - 1:
			var across := (pts[i + 1] - pts[i]).orthogonal().normalized()
			next.append((pts[i] + pts[i + 1]) * 0.5 + across * rng.randf_range(-push, push))
			next.append(pts[i + 1])
		pts = next
		push *= 0.54
		step *= 0.5
	return pts


func _draw() -> void:
	if _strokes.is_empty():
		return
	var skin := glow.lerp(Color(0.44, 0.50, 1.0), 0.45)
	var layers := []  # [grown by px, colour, main channel only]
	match _stage:
		0:
			if thickness <= 0.0:  # a faint stroke beside the main one: no white heart
				layers = [[1.4, Color(skin, 0.14), false], [0.0, Color(skin.lightened(0.35), 0.75), false]]
			else:
				layers = [[5.0, Color(skin, 0.10), false], [2.6, Color(skin, 0.20), false], [1.0, Color(skin.lightened(0.12), 1.0), false], [0.0, Color(1, 1, 1), false]]
		1:
			layers = [[2.6, Color(skin, 0.10), false], [0.7, Color(skin.darkened(0.25), 0.8), false], [-0.5, Color(0.86, 0.90, 1.0), true]]
		_:
			layers = [[0.2, Color(skin.darkened(0.35), 0.7), false], [-0.6, Color(0.70, 0.76, 1.0, 0.9), true]]
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for layer: Array in layers:
		for s in _strokes.size():
			if s > 0 and layer[2]:
				break
			_spans(_strokes[s], _widths[s] + Vector2.ONE * float(layer[0]), layer[1], pts, cols, idx)
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)


## One stroke as whole-pixel spans across its run: a row for each pixel it falls (or a column, where it runs flat), so no pixel is laid twice.
func _spans(path: PackedVector2Array, wide: Vector2, col: Color, pts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	var whole := path[path.size() - 1] - path[0]
	var down := absf(whole.y) >= absf(whole.x)
	var lows := {}
	var highs := {}
	var n := path.size() - 1
	for i in n:
		var a := path[i]
		var b := path[i + 1]
		if not down:
			a = Vector2(a.y, a.x)
			b = Vector2(b.y, b.x)
		var half := lerpf(wide.x, wide.y, float(i) / n)
		if half < 0.0:
			continue
		var steps := maxi(ceili(absf(b.y - a.y)), 1)
		for j in steps + 1:
			var p := a.lerp(b, float(j) / steps)
			var row := floori(p.y)
			var lo := roundi(p.x - half - 0.5)
			var hi := maxi(roundi(p.x + half + 0.5), lo + 1)
			if not lows.has(row):
				lows[row] = lo
				highs[row] = hi
			else:
				lows[row] = mini(lows[row], lo)
				highs[row] = maxi(highs[row], hi)
	for row: int in lows:
		if _stage == 2 and posmod((row + _beads) * 7919 >> 3, 11) < 6:
			continue  # beads
		var x0 := float(lows[row])
		var x1 := float(highs[row])
		var k := pts.size()
		if down:
			pts.append_array([Vector2(x0, row), Vector2(x1, row), Vector2(x1, row + 1), Vector2(x0, row + 1)])
		else:
			pts.append_array([Vector2(row, x0), Vector2(row, x1), Vector2(row + 1, x1), Vector2(row + 1, x0)])
		cols.append_array([col, col, col, col])
		idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
