class_name PaleEye
extends Node2D
## The Pale Eye (Veil ability levels, VS 6, VL5-VL7): the dark watches back. Whoever notices a level-5 Veil power is shown to the player
## with a pale almond eye over his head, and the power answers him. One node per crowd (Crowd.pale_eye), made by the first mark(): it
## holds the ledger (one entry per person and cast, VL5), draws every open eye in one _draw(), and asks for the cue once a CUE_GAP.
## An eyed man off the view gets an eye on the edge of the screen pointing to him. Quiet: nothing here alarms, frightens or changes a
## mind; the badge (Person.set_badge) is not touched. Headless the ledger works and nothing is drawn.

## How long an eye stays open by default; the cue; the least gap between two cue requests (eye clock); the layer's z (under Targeting's 5);
## the margin an edge eye keeps from the border.
const TIME := 4.0
const CUE := &"v_pale_eye"
const CUE_GAP := 1.0
const Z := 4
const EDGE_MARGIN := 12.0
const HEAD := Vector2(0.0, -34.0)
const FADE := 0.4
const WHITE := Color("e9e4ff")

## The eye's three pictures, painted at the first look.
static var _looks: Array[ImageTexture] = []

## Every eye ever opened: {"id": person instance id, "key": the power's key, "fx": the cast's (owner's) instance id, "at": crowd clock}.
## Kept after an eye closes (the ledger of who the dark saw).
var record: Array[Dictionary] = []
## Cue requests made (tests).
var cues := 0

## Open eyes: {"p": Person, "id": int, "owner": int, "left": float (INF = until unmark/release), "pos": ground point he last stood on}.
var _open: Array[Dictionary] = []
## Eyes whose person died or was taken, lingering where he last stood for FADE, drawn fading (VL69): {"id": int, "pos": Vector2, "left": float}.
## Not counted as open: is_eyed(), eyed() and held_by() see them closed at once.
var _fading: Array[Dictionary] = []
## (owner, person) pairs closed for good ("owner:id" -> true): the person was taken, died or went inside.
var _gone := {}
var _crowd: Crowd
var _clock := 0.0
var _last_cue := -INF
var _edges := 0
var _headless := DisplayServer.get_name() == "headless"


func _init() -> void:
	name = "PaleEye"
	z_index = Z
	z_as_relative = false


## Opens (or keeps open) `fx`'s eye on `p` for `seconds` (INF: until unmark()/release()). True when `p` is eyed by this cast after the
## call; false with no crowd, no layer, nobody, a dead or indoor person or one this cast's eye closed for good (VL5).
static func mark(fx: FxTimeline, p: Person, key: String, seconds := TIME) -> bool:
	if fx == null or fx.ctx == null:
		return false
	var layer: Node = fx.ctx.overhead_back if fx.ctx.overhead_back != null else fx.ctx.overhead
	return mark_by(fx.ctx.crowd, fx.get_instance_id(), p, key, seconds, layer)


## mark() for an owner that is no cast (Blight's rot watch outlives its cast, VL12): `owner_id` stands for the cast's instance id.
static func mark_by(crowd: Crowd, owner_id: int, p: Person, key: String, seconds := TIME, layer: Node = null) -> bool:
	if crowd == null or p == null or not is_instance_valid(p) or not p.is_alive() or p.inside:
		return false
	var eye := of(crowd)
	if eye == null:
		if layer == null or not is_instance_valid(layer):
			return false
		eye = PaleEye.new()
		eye._crowd = crowd
		crowd.pale_eye = eye
		layer.add_child(eye)
		eye._keep_last()
	var opened := eye._open_eye(owner_id, p, key, seconds)
	eye._keep_last()
	return opened


## Closes `fx`'s eye on `p` (not for good: the cast may mark him again).
static func unmark(fx: FxTimeline, p: Person) -> void:
	if fx != null and fx.ctx != null:
		unmark_by(fx.ctx.crowd, fx.get_instance_id(), p)


static func unmark_by(crowd: Crowd, owner_id: int, p: Person) -> void:
	var eye := of(crowd)
	if eye != null and p != null and is_instance_valid(p):
		eye._close(owner_id, p.get_instance_id())


## Closes `fx`'s open-ended (INF) eyes; its timed ones run out.
static func release(fx: FxTimeline) -> void:
	if fx != null and fx.ctx != null:
		release_by(fx.ctx.crowd, fx.get_instance_id())


static func release_by(crowd: Crowd, owner_id: int) -> void:
	var eye := of(crowd)
	if eye == null:
		return
	var keep: Array[Dictionary] = []
	for e in eye._open:
		if int(e["owner"]) == owner_id and is_inf(float(e["left"])):
			continue
		keep.append(e)
	eye._open = keep


## The crowd's ledger, or null; never makes one.
static func of(crowd: Crowd) -> PaleEye:
	if crowd == null or not is_instance_valid(crowd):
		return null
	var e := crowd.pale_eye
	if e == null or not is_instance_valid(e) or e.is_queued_for_deletion():
		return null
	return e


## Where an eye for the screen point `screen` sits when the view is `view`: where it is when on the view, else on the ray from the view's
## centre to it, `margin` inside the border.
static func edge_point(view: Rect2, screen: Vector2, margin := EDGE_MARGIN) -> Vector2:
	if view.has_point(screen):
		return screen
	var c := view.get_center()
	var d := screen - c
	var inner := view.grow(-margin)
	var hx := inner.size.x * 0.5
	var hy := inner.size.y * 0.5
	var t := 1.0
	if absf(d.x) > 0.0001:
		t = minf(t, hx / absf(d.x))
	if absf(d.y) > 0.0001:
		t = minf(t, hy / absf(d.y))
	return c + d * t


func is_eyed(p: Person) -> bool:
	if p == null or not is_instance_valid(p):
		return false
	var id := p.get_instance_id()
	for e in _open:
		if int(e["id"]) == id:
			return true
	return false


## Every open eye's person, once each, by instance id.
func eyed() -> Array[Person]:
	var seen := {}
	var ids: Array[int] = []
	for e in _open:
		if not seen.has(e["id"]):
			seen[e["id"]] = e["p"]
			ids.append(int(e["id"]))
	ids.sort()
	var out: Array[Person] = []
	for id in ids:
		out.append(seen[id])
	return out


## Open eyes the cast with instance id `fx_id` holds.
func held_by(fx_id: int) -> int:
	var n := 0
	for e in _open:
		if int(e["owner"]) == fx_id:
			n += 1
	return n


## Off-screen markers drawn last frame (0 headless).
func edge_marks() -> int:
	return _edges


func _process(delta: float) -> void:
	step(delta)


## Runs the eye clock: timed eyes run down; an eye on someone taken, dead or indoors closes for good for its cast.
func step(delta: float) -> void:
	_clock += delta
	if not _open.is_empty():
		var keep: Array[Dictionary] = []
		for e in _open:
			var p: Person = e["p"] if is_instance_valid(e["p"]) else null
			if p == null or not p.is_alive() or p.inside:
				_gone["%d:%d" % [e["owner"], e["id"]]] = true
				if (p == null or not p.is_alive()):
					# Died or taken: the eye lingers where he last stood and fades (VL69). Going indoors closes at once.
					_fading.append({"id": e["id"], "pos": p.ground_pos if p != null else e["pos"], "left": FADE})
				continue
			e["pos"] = p.ground_pos
			if not is_inf(float(e["left"])):
				e["left"] = float(e["left"]) - delta
				if float(e["left"]) <= 0.0:
					continue
			keep.append(e)
		_open = keep
	if not _fading.is_empty():
		var still: Array[Dictionary] = []
		for f in _fading:
			f["left"] = float(f["left"]) - delta
			if float(f["left"]) > 0.0:
				still.append(f)
		_fading = still
	_keep_last()
	if not _headless:
		queue_redraw()


func _open_eye(owner_id: int, p: Person, key: String, seconds: float) -> bool:
	var id := p.get_instance_id()
	if _gone.has("%d:%d" % [owner_id, id]):
		return false
	for e in _open:
		if int(e["owner"]) == owner_id and int(e["id"]) == id:
			e["left"] = maxf(float(e["left"]), seconds)
			return true
	_open.append({"p": p, "id": id, "owner": owner_id, "left": seconds, "pos": p.ground_pos})
	record.append({"id": id, "key": key, "fx": owner_id, "at": _crowd.clock() if _crowd != null else 0.0})
	_cue(p)
	return true


func _close(owner_id: int, id: int) -> void:
	for i in _open.size():
		if int(_open[i]["owner"]) == owner_id and int(_open[i]["id"]) == id:
			_open.remove_at(i)
			return


## The cue for an eye that just opened: at most once a CUE_GAP of the eye clock, at the man when he is on the view, else at the
## ground point of the view's centre.
func _cue(p: Person) -> void:
	if _clock - _last_cue < CUE_GAP:
		return
	_last_cue = _clock
	cues += 1
	if _crowd == null or _crowd.sfx == null:
		return
	var at := p.ground_pos
	if is_inside_tree() and not _headless:
		var xf := get_global_transform_with_canvas()
		var view := get_viewport_rect()
		if not view.has_point(xf * (p.foot_px() + HEAD)):
			at = Iso.screen_to_ground(xf.affine_inverse() * view.get_center())
	_crowd.sfx.play(&"v_pale_eye", at)  # (the literal cue: test_power_sounds reads it; CUE is the same name)


## The layer's last child, so a blanket or wall at the same z never covers the eyes (VL6).
func _keep_last() -> void:
	var par := get_parent()
	if par != null and par.get_child_count() > 0 and par.get_child(par.get_child_count() - 1) != self:
		par.move_child(self, par.get_child_count() - 1)


## What is drawn now, one entry per person (he may be eyed by two casts: the largest alpha of his entries): {"id", "at": his ground
## point (where he last stood, for a fading eye), "a": alpha}. Open eyes fade over their last FADE seconds, a dead man's eye over FADE.
func drawn() -> Array[Dictionary]:
	var best := {}
	for e in _open:
		if not is_instance_valid(e["p"]):
			continue
		var life := float(e["left"])
		var a := clampf(life / FADE, 0.0, 1.0) if not is_inf(life) else 1.0
		var at: Vector2 = (e["p"] as Person).ground_pos
		if not best.has(e["id"]) or a > float(best[e["id"]]["a"]):
			best[e["id"]] = {"id": e["id"], "at": at, "a": a}
	for f in _fading:
		var a := clampf(float(f["left"]) / FADE, 0.0, 1.0)
		if not best.has(f["id"]) or a > float(best[f["id"]]["a"]):
			best[f["id"]] = {"id": f["id"], "at": f["pos"], "a": a}
	var ids: Array = best.keys()
	ids.sort()
	var out: Array[Dictionary] = []
	for id in ids:
		out.append(best[id])
	return out


func _draw() -> void:
	_edges = 0
	if _headless or (_open.is_empty() and _fading.is_empty()) or not is_inside_tree():
		return
	var xf := get_global_transform_with_canvas()
	var inv := xf.affine_inverse()
	var view := get_viewport_rect()
	for d in drawn():
		var local := Iso.ground_to_screen(d["at"]) + HEAD
		var on := xf * local
		var a := float(d["a"])
		if view.has_point(on):
			_eye(local, a, int(d["id"]) % 97)
		else:
			var at := edge_point(view, on)
			var dir := (on - view.get_center()).normalized()
			var l := inv * at
			_eye(l, a, int(d["id"]) % 97)
			var tip := l + (inv.basis_xform(dir)).normalized() * 11.0
			var side := inv.basis_xform(dir).orthogonal().normalized() * 3.5
			draw_colored_polygon(PackedVector2Array([tip, l + side + inv.basis_xform(dir).normalized() * 5.0, l - side + inv.basis_xform(dir).normalized() * 5.0]), Color(WHITE, 0.8 * a))
			_edges += 1


## One wet eye centred at `c`, at alpha `a`: it opens out of a little dark, looks down at him and blinks now and then (`own` keeps the eyes
## from blinking together).
func _eye(c: Vector2, a: float, own := 0) -> void:
	var lid := 2
	var beat := fposmod(_clock * 0.21 + float(own) * 0.618034, 1.0)
	if a < 0.34 or beat < 0.012 or (beat > 0.030 and beat < 0.042):
		lid = 1
	elif beat < 0.030:
		lid = 0
	var tex := _look(lid)
	draw_texture(tex, (c - tex.get_size() * 0.5).round(), Color(1.0, 1.0, 1.0, a))


## The eye's picture with its lids shut (0), half open (1) or open (2), painted once, pixel by pixel: the white round as a ball, in shade
## under the upper lid and toward the right; the iris with its dark rim, lighter low down where the light comes through; the drop of light;
## the lids' dark edges, and a little of the Dark round it.
static func _look(lid: int) -> ImageTexture:
	if _looks.is_empty():
		for k in 3:
			_looks.append(ImageTexture.create_from_image(_paint([0.0, 0.5, 1.0][k])))
	return _looks[lid]


## One such picture, its upper lid `open` (0..1), `k` times as large as the eye over a man's head.
static func _paint(open: float, k := 1.0) -> Image:
	var img := Image.create(roundi(20.0 * k) + 1, roundi(14.0 * k) + 1, false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var p := Vector2(float(x) / k - 10.0, float(y) / k - 7.0)
			var arch := maxf(1.0 - pow(p.x / 7.4, 2.0), 0.0)
			var top := -lerpf(-0.6, 4.1, open) * arch
			var low := 2.9 * arch
			var c := Color(0, 0, 0, 0)
			if open <= 0.0 and arch > 0.0 and p.y > -2.9 * arch and p.y < low + 0.3:
				# Shut: the lid itself, dim, round over the ball, and the black line where it lies on the lower one.
				var skin := 0.47 - 0.020 * (p.x + 7.0) - 0.030 * absf(p.y + 1.2)
				c = Color(skin, skin * 0.93, skin * 1.12)
				if p.y < -2.9 * arch + 0.95:
					c = c.darkened(0.62)  # the fold over it
				elif p.y > low - 0.6:
					c = Color(0.02, 0.018, 0.03)
			elif open <= 0.0 and arch > 0.10 and p.y >= low + 0.3 and p.y < low + 2.0 * arch + 0.3:
				# Its lashes, spread out over the shade under the eye.
				var root := p.x - 0.16 * p.x * (p.y - low) / 2.0
				c = Color(0.02, 0.018, 0.03) if absf(fposmod(root + 1.3, 2.6) - 1.3) < 0.45 else Color(0.185, 0.17, 0.225)
			elif arch > 0.0 and p.y > top and p.y < low:
				# The ball of the eye.
				var v := 0.86 - 0.030 * (p.x + 7.0) - 0.05 * absf(p.y)
				if p.y < top + 1.4:
					v -= 0.30
				c = Color(v, v * 0.985, minf(v * 1.07, 1.0))
				var d := Vector2(p.x, p.y - 0.3).length()
				if d < 3.1:
					c = Color("231c33") if d > 2.4 else Color("6c5f92") if p.y < 0.5 else Color("a092c8")
					if absf(p.x) < 0.8 and absf(p.y - 0.2) < 2.1:
						c = Color("08060d")
					if absf(p.x + 1.0) < 0.5 and absf(p.y + 1.0) < 0.5 and open > 0.9:
						c = Color("ffffff")
			elif arch > 0.0 and p.y > top - 1.2 and p.y < low + 1.2:
				c = Color(0.05, 0.045, 0.075) if p.y < 0.0 or open <= 0.0 else Color(0.20, 0.18, 0.27)
			else:
				# The Dark it looks out of.
				var e := Vector2(p.x / 9.6, p.y / 6.2).length() + 0.14 * sin(float(x) * 0.95 + float(y) * 0.6) * cos(float(y) * 0.8 - float(x) * 0.3)
				if e < 1.0:
					c = Color(0.03, 0.03, 0.05, 0.62 if e < 0.84 else 0.34)
			img.set_pixel(x, y, c)
	return img
