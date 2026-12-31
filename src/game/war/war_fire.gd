class_name WarFire
extends Node2D
## The War Field's fire (polish lane B): the flames on the two burning farmsteads and their rising smoke columns, the camp fires' and the torch posts' flames, and the embers that drift off the big fires (NIGHT: many, DAY: a few). One node, drawn as pixel rects ~15 times a second, so the whole field's
## fire is one canvas item; the lists are built once, nothing is pooled per frame because nothing is spawned: every puff and ember is a fixed slot on a phase.
##
## Pure drawing: it reads nothing of the battle.

const REDRAW := 1.0 / 15.0
const PUFFS := 13
const EMBERS := 7
const RISE := 150.0
## Smoke leans east, over the field (the wind is from the camp).
const LEAN := Vector2(46.0, 0.0)

var night := false
var _t := 0.0
var _acc := 0.0
## {at: screen point, size: float, seed: int, embers: bool, gate (only the wall's fires): whether it burns on the gatehouse, post (only the bridge's): which of its posts, out: it burns no more}
var _flames: Array[Dictionary] = []
## {at: screen point of the column's root, seed: int}
var _smokes: Array[Dictionary] = []


func setup(field: WarField, is_night: bool) -> WarFire:
	night = is_night
	name = "WarFire"
	z_index = 2
	for g: Vector2 in WarFieldArt.fires(field):
		_flames.append({"at": Iso.ground_to_screen(g) + Vector2(0.0, -5.0), "size": 1.0, "seed": _seed(g), "embers": true})
	for g: Vector2 in WarFarm.TORCH_POSTS:
		_flames.append({"at": Iso.ground_to_screen(g) + WarFarm.POST_FLAME, "size": 1.1, "seed": _seed(g), "embers": false})
	for s: Dictionary in WarFarm.STEADS:
		if not s.burn:
			continue
		var foot := Iso.ground_to_screen(s.at)
		for off: Vector2 in WarFarm.BURN_FLAMES[s.set]:
			_flames.append({"at": foot + off, "size": 2.1, "seed": _seed(s.at) + int(off.x), "embers": true})
		_smokes.append({"at": foot + WarFarm.SMOKE_ROOT, "seed": _seed(s.at)})
	# the bridge's baskets, the wall's beacons, and the brackets by the gate while they hang
	var posts := WarStoneBridge.fires(field)
	for i in posts.size():
		_flames.append({"at": posts[i], "size": 1.0, "seed": _seed(posts[i]), "embers": false, "post": i})
	var walls := WarCurtain.flames()
	for i in walls.size():
		_flames.append({"at": walls[i], "size": 1.3 if i < WarCurtain.TOWERS.size() else 1.0, "seed": 31 * i + 5, "embers": false, "gate": i >= WarCurtain.TOWERS.size()})
	# the burnt field's last smoulder
	var f: Rect2 = WarFarm.FIELDS[5].rect
	_smokes.append({"at": Iso.ground_to_screen(f.get_center()), "seed": 77})
	return self


## The gate has `blows_left` left: a bracket that fell burns no more.
func set_gate(blows_left: int) -> void:
	var left := WarCurtain.flames(blows_left)
	for i in range(_flames.size() - 1, -1, -1):
		if _flames[i].get("gate", false) and not left.has(_flames[i].at):
			_flames.remove_at(i)
			queue_redraw()


## The bridge's fires that burn (WarStoneBridge.lit).
func set_posts(lit: Array[bool]) -> void:
	for f in _flames:
		if f.has("post"):
			f.out = not lit[f.post]
	queue_redraw()


static func _seed(g: Vector2) -> int:
	return absi(hash([roundi(g.x * 10.0), roundi(g.y * 10.0)]))


func _process(delta: float) -> void:
	_t += delta
	_acc += delta
	if _acc >= REDRAW:
		_acc = 0.0
		queue_redraw()


## How many flames, smoke columns and embers one frame draws (the budget the tests read).
func counts() -> Dictionary:
	return {"flames": _flames.filter(func(f: Dictionary) -> bool: return not f.get("out", false)).size(), "smokes": _smokes.size(), "puffs": _smokes.size() * PUFFS}


func _draw() -> void:
	for s: Dictionary in _smokes:
		_smoke(s)
	for f: Dictionary in _flames:
		if not f.get("out", false):
			_flame(f)
	for f: Dictionary in _flames:
		if f.embers:
			_embers(f)


func _flame(f: Dictionary) -> void:
	flame(self, f.at, f.size, f.seed, _t)


## A flame of size `sz` whose foot is at `p`, drawn on `ci` at the time `t_`.
static func flame(ci: CanvasItem, p: Vector2, sz: float, seed_: int, t_: float) -> void:
	var sd := seed_ % 97
	var tongues := 3 if sz >= 1.5 else 2
	var step := 2 if sz >= 1.5 else 1
	for k in tongues:
		var phase := t_ * (9.0 + float(k)) + float(sd) + float(k) * 2.1
		var h := maxi(roundi((8.0 + 3.0 * sin(phase) + 2.0 * sin(phase * 1.9)) * sz), 4)
		var w := maxi(roundi(5.0 * sz), 3)
		var cx := roundi(p.x + (float(k) - float(tongues - 1) * 0.5) * 3.2 * sz + sin(phase * 0.7) * sz)
		var base := roundi(p.y)
		# a tapered tongue, row by row from its foot up (a leaning tip), three layers: red rim, orange, yellow core
		var r := 0
		while r < h:
			var t := float(r) / float(h)
			var rw := maxi(roundi(float(w) * (1.0 - pow(t, 1.5))), 1)
			var lean := roundi(sin(phase + t * 2.5) * t * 2.0 * sz)
			var y := base - r - step
			ci.draw_rect(Rect2(cx - rw / 2 + lean, y, rw, step), Color(0.84, 0.20, 0.07))
			if t < 0.8 and rw > 2:
				ci.draw_rect(Rect2(cx - (rw - 2) / 2 + lean, y, rw - 2, step), Color(1.0, 0.52, 0.10))
			if t < 0.5 and rw > 3:
				ci.draw_rect(Rect2(cx - (rw - 4) / 2 + lean, y, rw - 4, step), Color(1.0, 0.86, 0.34))
			r += step


func _smoke(s: Dictionary) -> void:
	smoke(self, s.at, s.seed, _t, night)


## A column of smoke that rises from `root`, drawn on `ci` at the time `t_`, `thick` of its full darkness.
static func smoke(ci: CanvasItem, root: Vector2, seed_: int, t_: float, by_night: bool, thick := 1.0) -> void:
	var sd := seed_ % 89
	for i in PUFFS:
		var ph := fposmod(t_ * 0.085 + float(i) / float(PUFFS) + float(sd) * 0.013, 1.0)
		var sway := sin(ph * 7.0 + float(i) * 1.7) * 3.0
		var pos := root + Vector2(0.0, -ph * RISE) + LEAN * ph * ph + Vector2(sway, 0.0)
		var size := roundi(6.0 + ph * 20.0)
		var a := sin(ph * PI) * (0.62 if not by_night else 0.5) * thick
		var col := Color(0.27, 0.25, 0.26, a) if not by_night else Color(0.10, 0.10, 0.14, a)
		var light := Color(0.42, 0.40, 0.40, a * 0.6) if not by_night else Color(0.20, 0.19, 0.22, a * 0.6)
		# rects, never circles: a rect shares one batch, a circle is a draw call of its own (13 puffs x 6 columns)
		var q := pos.round() - Vector2(size / 2, size / 2)
		ci.draw_rect(Rect2(q + Vector2(0, size / 4), Vector2(size, size / 2)), col)
		ci.draw_rect(Rect2(q + Vector2(size / 4, 0), Vector2(size / 2, size)), col)
		ci.draw_rect(Rect2(q + Vector2(size / 4, size / 4), Vector2(size / 2, size / 3)), light)


func _embers(f: Dictionary) -> void:
	var p: Vector2 = f.at
	var sd: int = f.seed % 83
	var n := EMBERS if night else 3
	for i in n:
		var ph := fposmod(_t * (0.3 + float(i % 3) * 0.07) + float(i) * 0.37 + float(sd) * 0.017, 1.0)
		var pos := p + Vector2(sin(ph * 8.0 + float(i) * 2.3) * 9.0 + ph * 26.0, -4.0 - ph * 78.0)
		var a := (1.0 - ph) * (1.0 if night else 0.6)
		var col := Color(1.0, 0.62 + 0.3 * (1.0 - ph), 0.2, a)
		var sz := 2 if ph < 0.45 else 1
		draw_rect(Rect2(roundi(pos.x), roundi(pos.y), sz, sz), col)
