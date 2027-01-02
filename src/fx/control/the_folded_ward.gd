class_name FoldedWardFx
extends FxTimeline
## The Folded Ward (Passage, Tier IV): the god folds a square of the town so its edges meet, like a world that wraps
## round. The click lays the square, axis-aligned on the ground grid (a diamond to the eye), HALF to each side of the
## click. It folds over T_FOLD and then holds for SPAN, under the cast's mode (Q/E; extra.mode, NO WAY OUT when none):
##   NO WAY OUT  whoever is inside and walks out across an edge comes back in at the opposite edge, on the same line
##               (out across x = +HALF at y, in at x = -HALF + EDGE_IN at that y; out across a corner, in at the opposite
##               corner), still walking the same way, still going where they were going. They can never leave: they
##               walk out and come back in, again and again. Walking in from outside is free, so the trap fills up.
##   NO WAY IN   whoever is outside and walks in across an edge comes out past the opposite edge, on the same line,
##               EDGE_IN outside it, still walking the same way. Nobody gets in: whoever was only passing through is
##               across in an instant, and whoever meant to be inside (its goal, its street, its post, a hound's prey)
##               is turned away for good -- it walks on outward the way it came out for TURN_AWAY, then mills about
##               outside until the ward is gone, and then goes on to where it meant to be. Leaving is free.
## Where they would come out is not open ground, they come out on the nearest open cell within FoldWard.SEEK on that
## edge's side (inside for NO WAY OUT, outside for NO WAY IN); with none, they are simply stopped at the edge. It takes
## everyone walking there: citizens, soldiers, the town's dogs and cats, visitors from the other side; someone thrown
## across the edge is carried across too. The dead are not moved, and nobody inside a building is touched. Nothing is
## left to luck: the same walk always folds the same way (FoldWard). The god touches nobody and harms nobody: no danger
## and no fright come of the cast; quiet, but for the book entry's "alarm". Use NO WAY OUT under a strike to keep the
## crowd in it, NO WAY IN to keep the guard off a place, or people from a shelter or a gate inside it.
## To the player the square stands as a wall of folded air on all four edges, a person and a half tall (WALL_H), as heavy as
## thick old glass: pleated top to bottom, one face of each fold lit and one in shade, clear enough that the people behind it
## still show, with a cut top, a shadow on the paving and the stones creased along its foot. Cold violet, its top curling in
## and darts of the same glass pointing in through it (NO WAY OUT), or honey, curling and pointing out (NO WAY IN). It
## rises out of the ground as the square folds and sinks back into it as the span ends. Each fold of someone across it
## shows on the wall itself: a ring drawn in where they went into it and a matching one opening on the far wall where
## they come out, with a soft tick. The wall stands in the town's own depth order: its two back edges behind the
## people inside, its two front edges before them (each edge is WALL_SEG-long pieces, each sorted on its own).
## Its level (PowerBook) widens the square (HALF, to each side) and holds it longer (SPAN). Level 5's twist, Pocket
## Square: when the span ends the square folds shut like paper -- its wall collapses into a crease of light standing
## where it was -- and the god sets it down again: a click within POCKET_WAIT (the slot's follow-up) picks where,
## anywhere in town. Everyone inside the square when it folded shut -- citizens and soldiers out in the open, the town's
## dogs and cats, the visitors -- is held folded in it (rooted where it stands) until then, and is unfolded into a square
## of the same size there, each at the same offset from its centre it had in it (on the nearest open ground when that
## spot is not), dazed DAZE. With no click within POCKET_WAIT it opens where it was (they stand dazed where they were).
## The crease unfolds into a sheet of the square's size at the new spot and fades. Under NO WAY OUT that is everyone the
## ward caught. The dead are not carried; nobody inside a building is.

const HALF := 3.0
const SPAN := 25.0
## Pocket Square (level 5): the wait for the click after the span, how long the wall takes to fold shut into the crease,
## how long the sheet takes to unfold, and how long those set down stand dazed.
const POCKET_WAIT := 4.0
const FOLD_SHUT := 0.6
const UNFOLD := 0.6
const DAZE := 1.0
const T_FOLD := 0.8
const EDGE_IN := FoldWard.EDGE_IN
## NO WAY IN: how long one turned away walks on outward before it mills.
const TURN_AWAY := 1.5
const OUT := &"out"
const IN := &"in"
## Seconds the crease takes to fade once the span is over.
const FADE := 1.0
## The soft tick of a fold is heard at most once every TICK_EVERY (a crowd at the edge folds many at once).
const TICK_EVERY := 0.25
## Ripples drawn at most (the rule takes everyone; the eye needs only these), and how long one runs.
const RIPPLES := 32
const RIPPLE_LIFE := 0.6
## The darts through each edge of the wall.
const CHEVRONS := 5
## The wall: its height (px; people are drawn some 18 px tall), the length of each piece it stands in (ground units:
## each piece sorts on its own, so the people inside draw before the front edges and after the back ones), and how far
## the ridge of each piece's fold stands out of the edge line (ground units).
const WALL_H := 30.0
const WALL_SEG := 0.5
const PLEAT := 0.09
## How far its top curls over to the side it keeps people on (ground units).
const CURL := 0.30
## Its glass, dark to light: cold violet for NO WAY OUT, honey for NO WAY IN; and the light the walls round it take.
const GLASS_OUT := [Color("2a1c44"), Color("4f3a7c"), Color("7d66ac"), Color("aa98cf"), Color("ddd2ee")]
const GLASS_IN := [Color("3d280f"), Color("76521f"), Color("ad853f"), Color("d6b56f"), Color("efdfb0")]
const LIGHT_OUT := Color(0.34, 0.27, 0.50)
const LIGHT_IN := Color(0.50, 0.40, 0.22)
const SH_WALL := preload("res://shaders/fold_wall.gdshader")
const SH_FOOT := preload("res://shaders/fold_foot.gdshader")

var mode := OUT
## Whether the fold holds now, and how many it has carried across, and stopped at the edge.
var holding := false
var folds := 0
var stops := 0
## NO WAY IN: how many times someone was turned away.
var turned := 0
var ward: FoldWard

var _tick_in := 0.0
## [point on the wall's foot, age, coming out, edge] for each ring running.
var _ripples: Array = []
var _glow: QuadFx
## The wall's pieces, edge by edge round the square (WallPiece).
var _wall: Array[WallPiece] = []
var _mats: Array[ShaderMaterial] = []
var _foot: QuadFx
var _sheet: QuadFx
var _none: Array = range(12).map(func(_i: int) -> Vector4: return Vector4.ZERO)
## Its numbers at the cast's level (PowerBook.stat()).
var lv_half := HALF
var lv_span := SPAN
## Pocket Square: whether it carries the square away; whether it is folded shut now (waiting for the click); where it
## was set down (Vector2.INF until then), when, and how many it moved there.
var pocket := false
var pocket_shut := false
var pocket_at := Vector2.INF
var pocket_set_t := -1.0
var pocket_moved := 0
## The wind that leans on the folds while they stand (fw_hold, a loop).
var _air: Node
## [body, its offset from the centre] for everyone folded in it; [body, spot, seconds left] for each body held still.
var _folded: Array = []
var _held: Array = []


func _build() -> void:
	mode = IN if String(extra.get("mode", "out")) == "in" else OUT
	lv_half = float(PowerBook.stat(extra, "foldward", "HALF", HALF))
	lv_span = float(PowerBook.stat(extra, "foldward", "SPAN", SPAN))
	pocket = PowerBook.twist_at(extra, "foldward")
	duration = T_FOLD + lv_span + (POCKET_WAIT + UNFOLD + FADE if pocket else FADE)
	busy = T_FOLD
	ward = FoldWard.new(origin, lv_half, FoldWard.Mode.IN if mode == IN else FoldWard.Mode.OUT, _grid(), ctx.env)
	at(T_FOLD, _fold)
	at(T_FOLD + lv_span, _unfold)
	at(T_FOLD + lv_span, _fall_silent)
	if pocket:
		at(T_FOLD + lv_span, _fold_shut)
		at(T_FOLD + lv_span + POCKET_WAIT, func() -> void: _set_down(origin))
	ctx.play(&"q_foldward", origin, 0.0)
	if not DominionParts.staged(self):
		return
	_foot = _ground_quad(false)
	_build_wall()
	_glow = PassageParts.light(self, origin, lv_half * 1.5, LIGHT_OUT if mode == OUT else LIGHT_IN)


## The paving under the ward: its crease and the wall's shadow, or (Pocket Square) the square folding together.
func _ground_quad(folding: bool) -> QuadFx:
	var q := FxParts.quad(self, SH_FOOT, Vector2.ONE * (lv_half + 1.0) * 2.0, ctx.ground)
	q.position = origin
	q.z_index = 4
	q.set_param("middle", Iso.ground_to_screen(origin))
	q.set_param("half_side", lv_half)
	q.set_param("pocket", folding)
	q.set_param("tones", PackedColorArray(tones()))
	return q


## The wall, in pieces WALL_SEG long round the square, each in the world layer at the middle of its foot so the town
## sorts round it piece by piece. A fold is the same all along an edge, so an edge is one material; what is a piece's own
## (its place along the wall, the dart through it) goes in the colour it is drawn with.
func _build_wall() -> void:
	var parent: Node2D = ctx.world if ctx.world != null else ctx.overhead
	var corners := _corners()
	var per := maxi(roundi(lv_half * 2.0 / WALL_SEG), 1)
	var curls := -1.0 if mode == OUT else 1.0
	var sun := Vector2(-0.80, -0.60)
	for e in 4:
		var p := corners[e]
		var q := corners[(e + 1) % 4]
		var normal := ((p + q) * 0.5 - origin).normalized()
		var step := (q - p) / float(per)
		var a := Iso.ground_to_screen(-step * 0.5)
		var m := Iso.ground_to_screen(normal * PLEAT)
		var mat := ShaderMaterial.new()
		mat.shader = SH_WALL
		# The two back edges are seen from inside the square, the two front ones from outside.
		var seen := normal if normal.x + normal.y > 0.0 else -normal
		var lit := []
		for face: Vector2 in [step.normalized() * -0.75, step.normalized() * 0.75]:
			lit.append(clampf(0.52 + 0.46 * Iso.ground_to_screen(seen * 0.6 + face * (1.0 if seen == normal else -1.0)).normalized().dot(sun), 0.06, 0.94))
		var curl := Iso.ground_to_screen(normal * curls * CURL)
		for k: Array in [["foot_a", a], ["foot_m", m], ["foot_b", -a], ["lit_a", lit[0]], ["lit_b", lit[1]], ["curl", curl], ["full", WALL_H],
				["along", step.normalized()], ["points_to", normal * curls], ["tones", PackedColorArray(tones())], ["night", 1.0 if PassageParts.by_night() else 0.0]]:
			mat.set_shader_parameter(k[0], k[1])
		_mats.append(mat)
		for k in per:
			var piece := WallPiece.new()
			piece.position = Iso.ground_to_screen(p + step * (float(k) + 0.5)).round()
			piece.material = mat
			piece.say.r = float(_wall.size()) * absf(a.x) * 2.0 / 4096.0
			track(piece, parent)
			_wall.append(piece)
		for j in CHEVRONS:
			var at := (0.12 + 0.76 * (float(j) + 0.5) / float(CHEVRONS)) * per
			var piece := _wall[e * per + mini(int(at), per - 1)]
			piece.say.g = 0.5 + clampf((at - floorf(at) - 0.5) * WALL_SEG, -0.45, 0.45) * 0.5


## The wall piece whose foot holds the point of the edge nearest ground point `g`, and that point: [point, index].
func _on_wall(g: Vector2) -> Array:
	var d := g - origin
	var e: int
	var along: float
	if absf(d.x) >= absf(d.y):
		e = 1 if d.x > 0.0 else 3
		along = d.y + lv_half if e == 1 else lv_half - d.y
	else:
		e = 2 if d.y > 0.0 else 0
		along = d.x + lv_half if e == 0 else lv_half - d.x
	along = clampf(along, 0.0, lv_half * 2.0)
	var corners := _corners()
	var point := corners[e].lerp(corners[(e + 1) % 4], along / (lv_half * 2.0))
	var per := maxi(roundi(lv_half * 2.0 / WALL_SEG), 1)
	return [point, e * per + clampi(int(along / (lv_half * 2.0) * per), 0, per - 1)]


## The fold takes: from now until the span is over, whoever walks across the edge the forbidden way is folded across.
func _fold() -> void:
	holding = true
	_air = ctx.play(&"fw_hold", origin)
	if not DominionParts.staged(self):
		return
	_flare(origin, 0.8, 1.0)
	for i in 4:
		PassageParts.dust_ring(self, _corners()[i], 0.35, i + 1, 9, Vector2(12, 45), Vector2(3, 5))
	PassageParts.dice(ctx, 4)


## The light the walls round it take as it folds.
func _flare(at_ground: Vector2, strength: float, seconds: float) -> void:
	var l := PassageParts.light(self, at_ground, lv_half * 1.7, LIGHT_OUT if mode == OUT else LIGHT_IN, strength)
	l.tween_param("intensity", strength, 0.0, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	l.life = seconds + 0.05


## The span is over: the square is the town's again.
func _unfold() -> void:
	holding = false
	ward.let_in()
	ward.forget()


## The wind that leans on the folds dies; they fall open, unless the square is about to fold shut (that has a sound of its own).
func _fall_silent() -> void:
	_hush(0.8)
	if not pocket:
		ctx.play(&"fw_open", origin)


## The held wind fades over `seconds`, if the voice is still this ward's.
func _hush(seconds: float) -> void:
	if _air != null and is_instance_valid(_air) and _air.get_meta(&"cue", &"") == &"fw_hold":
		ctx.fade_out(_air, seconds)
	_air = null


func _exit_tree() -> void:
	_hush(0.3)
	super()


func _finish() -> void:
	_hush(0.3)
	_unfold()
	if pocket_shut:
		_set_down(origin)
	_held.clear()
	super()


## Pocket Square: whether the folded square waits for the click that sets it down (the HUD's follow-up).
func can_follow_up() -> bool:
	return pocket_shut and not finished and t < T_FOLD + lv_span + POCKET_WAIT


## Pocket Square: the click sets the square down at `at_pos`, anywhere in town. False when it is not waiting for one.
func follow_up(at_pos: Vector2, _extra: Dictionary) -> bool:
	if not can_follow_up():
		return false
	_set_down(at_pos)
	return true


## Pocket Square's preview: a square of the ward's size.
func follow_up_area() -> Dictionary:
	return {"shape": "square", "half": lv_half}


## Pocket Square: the square folds shut like paper with everyone inside it. Each is kept at its offset from the centre
## and held where it stands until the square is set down.
func _fold_shut() -> void:
	pocket_shut = true
	var r := Rect2(origin - Vector2(lv_half, lv_half), Vector2(lv_half, lv_half) * 2.0)
	var bodies: Array = []
	if ctx.field != null:
		for e in ctx.field.in_rect(r):
			var p := e as Person
			if (p != null and p.inside) or not e.is_alive():
				continue
			bodies.append(e)
	if ctx.crowd != null:
		if ctx.crowd.animals != null and is_instance_valid(ctx.crowd.animals):
			for a: Animal in ctx.crowd.animals.animals:
				if is_instance_valid(a) and a.is_alive() and r.has_point(a.ground_pos):
					bodies.append(a)
		for pack: Visitors in ctx.crowd.visitors:
			for a in pack.living():
				if r.has_point(a.ground_pos):
					bodies.append(a)
	for body: Object in bodies:
		var at_ground: Vector2 = body.ground_pos
		_folded.append([body, at_ground - origin])
		_hold(body, at_ground, POCKET_WAIT + 0.5)
	ctx.play(&"fw_shut", origin)
	if not DominionParts.staged(self):
		return
	_sheet = _ground_quad(true)


## `body` held still at `spot` for `seconds`: a person rooted (its stun, and no step taken), and anything set back on the
## spot each frame should something move it.
func _hold(body: Object, spot: Vector2, seconds: float) -> void:
	var p := body as Person
	if p != null:
		p.stun(seconds)
	_held.append([body, spot, seconds])


## Pocket Square: the folded square is set down at `centre` (its own place when no click came): everyone folded in it
## is unfolded at the same offset from `centre` (on the nearest open ground when that is not), dazed DAZE.
func _set_down(centre: Vector2) -> void:
	if not pocket_shut:
		return
	pocket_shut = false
	pocket_at = centre
	pocket_set_t = t
	_held.clear()
	var moving := centre != origin
	for f: Array in _folded:
		var body: Object = f[0]
		if not is_instance_valid(body) or not body.is_alive():
			continue
		var p := body as Person
		if p != null and p.inside:
			continue
		var spot: Vector2 = origin + (f[1] as Vector2)
		if moving:
			var want: Vector2 = centre + (f[1] as Vector2)
			if not ward.open_ground(want) and ward.grid != null:
				want = ward.grid.nearest_walkable(want, 8)
			if p != null and want != Vector2.INF and ctx.crowd != null:
				want = ctx.crowd.send_point(p, want)  # a maze's send rule (Crowd.send_rule); unset: `want` itself
			if want != Vector2.INF and body.wrap_to(want):
				spot = want
				pocket_moved += 1
		if p != null:
			# The fold's hold lifts; the unfolding dazes.
			p.wait = 0.0
			p.stun(DAZE)
			p.hesitate(DAZE)
		_hold(body, spot, DAZE)
	_folded.clear()
	duration = t + UNFOLD + FADE
	ctx.play(&"fw_open", centre, 2.0)
	if DominionParts.staged(self):
		_flare(centre, 0.6, 0.8)


func _fx_process(delta: float) -> void:
	_tick_in -= delta
	# Pocket Square: those folded in it (or just set down, dazed) stay where they are.
	for i in range(_held.size() - 1, -1, -1):
		var h: Array = _held[i]
		h[2] = float(h[2]) - delta
		var body: Object = h[0]
		if h[2] <= 0.0 or not is_instance_valid(body) or not body.is_alive():
			_held.remove_at(i)
			continue
		var p := body as Person
		if p != null:
			# Its stun roots its mind; this keeps its feet from the step it would take between two thoughts.
			p._idle = maxf(p._idle, 0.1)
		if (body.ground_pos as Vector2) != (h[1] as Vector2):
			body.wrap_to(h[1], false)
	if holding:
		ward.step(ctx.field, ctx.crowd)
		folds += ward.wrapped.size()
		turned += ward.turn_away(T_FOLD + lv_span - t, TURN_AWAY)
		stops += ward.stopped.size()
		for w: Array in ward.wrapped:
			_ripple(w[1], w[2])
		if not ward.wrapped.is_empty() and _tick_in <= 0.0:
			_tick_in = TICK_EVERY
			ctx.play(&"q_mirror_hit", ward.wrapped[ward.wrapped.size() - 1][2], -4.0)
	for i in range(_ripples.size() - 1, -1, -1):
		_ripples[i][1] += delta
		if _ripples[i][1] >= RIPPLE_LIFE:
			_ripples.remove_at(i)
	if is_instance_valid(_glow):
		_glow.set_param("intensity", 0.32 * shown() * (0.85 + 0.15 * sin(t * 2.2)))
	_drive()


## The wall's height, how much of it shows, the rings in it and the paving under it, handed to their shaders.
func _drive() -> void:
	var up := WALL_H * risen()
	var see := shown()
	for e in _mats.size():
		var live := []
		for r: Array in _ripples:
			if int(r[3]) == e and live.size() < 12:
				var at := Iso.ground_to_screen(r[0])
				live.append(Vector4(at.x, at.y, clampf(float(r[1]) / RIPPLE_LIFE, 0.0, 1.0), 1.0 if r[2] else 0.0))
		_mats[e].set_shader_parameter("tall", up)
		_mats[e].set_shader_parameter("shown", see)
		_mats[e].set_shader_parameter("u_time", t)
		if not live.is_empty():
			_mats[e].set_shader_parameter("rings", live + _none.slice(live.size()))
		_mats[e].set_shader_parameter("ring_count", live.size())
	if is_instance_valid(_foot):
		_foot.set_param("tall", up)
		_foot.set_param("shown", see)
	if is_instance_valid(_sheet):
		_sheet.position = sheet_at()
		_sheet.set_param("middle", Iso.ground_to_screen(sheet_at()))
		_sheet.set_param("fold", folded())
		_sheet.set_param("shown", sheet_alpha())


## A fold of someone from `from` to `to`: a ring drawn in on the wall where they went into it, a matching one opening on
## the far wall where they come out.
func _ripple(from: Vector2, to: Vector2) -> void:
	if not DominionParts.staged(self) or _wall.is_empty():
		return
	if _ripples.size() + 2 > RIPPLES:
		_ripples = _ripples.slice(2)
	var went := _on_wall(from)
	var came := _on_wall(to)
	var per := maxi(roundi(lv_half * 2.0 / WALL_SEG), 1)
	_ripples.append([went[0], 0.0, false, int(went[1]) / per])
	_ripples.append([came[0], 0.0, true, int(came[1]) / per])


## The glass of the square, dark to light: violet for NO WAY OUT, honey for NO WAY IN.
func tones() -> Array:
	return GLASS_OUT if mode == OUT else GLASS_IN


## How much of the square shows: in as it folds, out over FADE once the span is over (Pocket Square: over FOLD_SHUT,
## folding into the crease).
func shown() -> float:
	return clampf(minf(t / T_FOLD, (_wall_gone() - t) / _wall_fade()), 0.0, 1.0)


## How far the wall has risen out of the ground (0..1): up as the square folds, back down over FADE at the end.
func risen() -> float:
	var up := clampf(t / T_FOLD, 0.0, 1.0)
	var down := clampf((_wall_gone() - t) / _wall_fade(), 0.0, 1.0)
	return minf(1.0 - (1.0 - up) * (1.0 - up), 1.0 - (1.0 - down) * (1.0 - down))


## When the wall is gone: FADE after the span (FOLD_SHUT under Pocket Square, the wall folding into the crease).
func _wall_gone() -> float:
	return T_FOLD + lv_span + _wall_fade()


func _wall_fade() -> float:
	return FOLD_SHUT if pocket else FADE


## Pocket Square, for the sheet: 0..1 how far the square is folded shut now (1: a crease).
func folded() -> float:
	var shut_t := T_FOLD + lv_span
	if pocket_set_t < 0.0:
		return clampf((t - shut_t) / FOLD_SHUT, 0.0, 1.0)
	return 1.0 - clampf((t - pocket_set_t) / UNFOLD, 0.0, 1.0)


## Pocket Square, for the sheet: where it stands (where the square was set down, or its own place).
func sheet_at() -> Vector2:
	return origin if pocket_at == Vector2.INF else pocket_at


## Pocket Square, for the sheet: its alpha (it fades over FADE once unfolded).
func sheet_alpha() -> float:
	if pocket_set_t < 0.0:
		return 1.0
	return clampf(1.0 - (t - pocket_set_t - UNFOLD) / FADE, 0.0, 1.0)


func _corners() -> Array[Vector2]:
	return [origin + Vector2(-lv_half, -lv_half), origin + Vector2(lv_half, -lv_half), origin + Vector2(lv_half, lv_half),
		origin + Vector2(-lv_half, lv_half)]


## The town's walk grid: the crowd's, or anyone's in the field.
func _grid() -> WalkGrid:
	if ctx.crowd != null and ctx.crowd._grid != null:
		return ctx.crowd._grid
	for e in ctx.field.alive():
		var p := e as Person
		if p != null and p.grid != null:
			return p.grid
	return null


## One piece of the wall, WALL_SEG of the edge long, standing on the ground in the world layer at the middle of its foot (so it sorts with the town by that
## point). Drawn once: its edge's material does the rest (fold_wall.gdshader).
class WallPiece extends Node2D:
	## r: its place along the wall (px / 4096); g: the dart through it, 0 none, else 0.5 + half its place along the piece in ground units.
	var say := Color(0, 0, 0, 1)
	static var _white: ImageTexture

	func _draw() -> void:
		if _white == null:
			var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			img.fill(Color.WHITE)
			_white = ImageTexture.create_from_image(img)
		var wide := 30.0 if say.g > 0.0 else 18.0
		draw_texture_rect(_white, Rect2(-wide, -WALL_H - 18.0, wide * 2.0, WALL_H + 34.0), false, say)
