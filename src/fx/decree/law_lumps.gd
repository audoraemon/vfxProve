class_name LawLumps
extends Node2D
## What is left of a thing a law made, once it breaks: lumps that fall to the ground beneath them, bounce once, lie where they landed with
## their shadows and sink away. They fall over the houses and lie under the people. One sheet of pieces (PuffArt), so one draw call. It outlives
## its cast (SolarisPit.GROUP: Battlefield.clear_effects() frees it on a restart). A look only.

const SINKS := 1.2
const BOUNCE := 0.28

var pieces: Array = []
var colors: Array = []
var fall := 420.0
var kind := PuffArt.Piece.SHARD
var stay := 7.0
var age := 0.0
## Where they lie once they are down (the ground layer).
var bed: Node2D
var _down := false


func _process(delta: float) -> void:
	age += delta
	if age > stay:
		queue_free()
		return
	# Once all of them lie still there is nothing new to draw until they sink.
	var still := true
	for p: Array in pieces:
		still = still and age > float(p[3]) * (1.0 + 2.0 * BOUNCE) + 0.05
	if not still or age > stay - SINKS:
		queue_redraw()
	elif not _down:
		_down = true
		queue_redraw()
		if bed != null and is_instance_valid(bed):
			z_index = 4
			reparent.call_deferred(bed)


func _draw() -> void:
	if not PuffArt.on():
		return
	var sink := clampf((age - (stay - SINKS)) / SINKS, 0.0, 1.0)
	for i in pieces.size():
		var p: Array = pieces[i]
		var from: Vector2 = p[0]
		var vel: Vector2 = p[1]
		var land := float(p[3])
		var size := maxf(float(p[4]) * (1.0 - sink), 1.0)
		var go := minf(age, land)
		var at := from + Vector2(vel.x * go, vel.y * go + 0.5 * fall * go * go)
		var floor_y := from.y + vel.y * land + 0.5 * fall * land * land
		var after := age - land
		if after > 0.0:
			# One low bounce.
			var up := fall * land * BOUNCE
			var hop := minf(after, 2.0 * up / fall)
			at = Vector2(at.x + vel.x * 0.4 * hop, floor_y - up * hop + 0.5 * fall * hop * hop)
			go += hop
		var shade := maxf(size * 0.9, 1.0)
		draw_rect(Rect2(Vector2(roundf(at.x - shade * 0.6), roundf(floor_y + size * 0.45)), Vector2(roundf(shade * 2.0), 2.0)), Color(0.0, 0.0, 0.0, 0.30 * (1.0 - sink)))
		PuffArt.draw_piece(self, kind, at.round(), size, float(p[2]) * go + float(i) * 0.7, colors[(i + int(p[5])) % colors.size()])
