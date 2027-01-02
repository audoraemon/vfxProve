class_name WarFire
extends MultiMeshInstance2D
## The War Field's fire (polish lane B): the flames on the two burning farmsteads and their rising smoke columns, the camp fires' and the torch posts' flames, and the embers that drift off the big fires (NIGHT:
## every fire, DAY: fewer). Every flame, puff and ember is a slot of one MultiMesh, written once; war_fire.gdshader moves them all from one clock. Put together from little boxes in every picture, as it was until
## 2027-01-02, this cost 1.1 ms fifteen times a second.
##
## Pure drawing: it reads nothing of the battle.

## How many pictures of a flame are shown in a second.
const RATE := 15.0
const PUFFS := 13
const EMBERS := 7
const EMBERS_DAY := 3
const RISE := 150.0
## Smoke leans east, over the field (the wind is from the camp).
const LEAN := Vector2(46.0, 0.0)
## The flame sheet: a row for each size and seed, PICTURES in it.
const SIZES: Array[float] = [1.0, 1.1, 1.3, 2.1]
## What the near-grey puffs (PuffArt) are tinted with (war_fire.gdshader has the same two).
const SMOKE_DAY := Color(0.40, 0.375, 0.38)
const SMOKE_NIGHT := Color(0.17, 0.165, 0.21)
const PICTURES := 16
const SEEDS := 4
const RIM := Color(0.84, 0.20, 0.07)
const BODY := Color(1.0, 0.52, 0.10)
const CORE := Color(1.0, 0.86, 0.34)

enum Kind { PUFF, FLAME, EMBER }

static var _sheet: ImageTexture

var night := false
## How many times a slot was written (the tests read that standing still costs nothing).
var written := 0
var _t := 0.0
## {at: screen point, size: float, seed: int, embers: bool, gate (only the wall's fires): whether it burns on the gatehouse, post (only the bridge's): which of its posts, out: it burns no more, slots: its own}
var _flames: Array[Dictionary] = []
## {at: screen point of the column's root, seed: int}
var _smokes: Array[Dictionary] = []


func setup(field: WarField, is_night: bool) -> WarFire:
	night = is_night
	name = "WarFire"
	z_index = 2
	for g: Vector2 in WarFieldArt.fires(field):
		_flames.append({"at": Iso.ground_to_screen(g) + Vector2(0.0, -5.0), "size": 1.0, "seed": _seed(g), "embers": true})
	for f in WarFolk.fires():
		_flames.append({"at": Iso.ground_to_screen(f.g) - Vector2(0.0, f.up), "size": f.size, "seed": _seed(f.g), "embers": float(f.size) > 0.8})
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
	_lay()
	return self


## Every slot, in the order they are drawn: the smoke, the flames before it, the embers over all.
func _lay() -> void:
	var slots: Array[Array] = []  # [at, kind, seed, number, which flame]
	for s in _smokes:
		for i in PUFFS:
			slots.append([s.at, Kind.PUFF, int(s.seed) % 89, i, -1])
	for k in _flames.size():
		_flames[k]["slots"] = []
		slots.append([_flames[k].at, Kind.FLAME, int(_flames[k].seed) % 97, size_row(_flames[k].size), k])
	for k in _flames.size():
		if _flames[k].embers:
			for i in (EMBERS if night else EMBERS_DAY):
				slots.append([_flames[k].at, Kind.EMBER, int(_flames[k].seed) % 83, i, k])
	if DisplayServer.get_name() != "headless":
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		multimesh = MultiMesh.new()
		multimesh.use_custom_data = true
		multimesh.mesh = quad
		multimesh.instance_count = slots.size()
		texture = sheet()
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://src/game/war/war_fire.gdshader")
		mat.set_shader_parameter("night", 1.0 if night else 0.0)
		mat.set_shader_parameter("rows", rows())
		if PuffArt.on():
			mat.set_shader_parameter("puffs", PuffArt.sheet)
			mat.set_shader_parameter("cells", PuffArt.cells())
		material = mat
		RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-4096.0, -2048.0, 8192.0, 4096.0))
	for n in slots.size():
		var s := slots[n]
		if int(s[4]) >= 0:
			(_flames[s[4]].slots as Array).append(n)
		if multimesh != null:
			multimesh.set_instance_transform_2d(n, Transform2D(0.0, (s[0] as Vector2).round()))
			multimesh.set_instance_custom_data(n, Color(float(s[1]), float(s[2]), float(s[3]), 1.0))
		written += 1


## The gate has `blows_left` left: a bracket that fell burns no more.
func set_gate(blows_left: int) -> void:
	var left := WarCurtain.flames(blows_left)
	for f in _flames:
		if f.get("gate", false) and not left.has(f.at):
			_put_out(f, true)


## The bridge's fires that burn (WarStoneBridge.lit).
func set_posts(lit: Array[bool]) -> void:
	for f in _flames:
		if f.has("post"):
			_put_out(f, not lit[f.post])


func _put_out(f: Dictionary, out: bool) -> void:
	if f.get("out", false) == out:
		return
	f.out = out
	for n: int in f.slots:
		written += 1
		if multimesh != null:
			var c := multimesh.get_instance_custom_data(n)
			c.a = 0.0 if out else 1.0
			multimesh.set_instance_custom_data(n, c)


static func _seed(g: Vector2) -> int:
	return absi(hash([roundi(g.x * 10.0), roundi(g.y * 10.0)]))


func _process(delta: float) -> void:
	_t += delta
	if material != null:
		(material as ShaderMaterial).set_shader_parameter("clock", _t)


## How many flames and smoke columns burn, and the puffs of those (the budget the tests read).
func counts() -> Dictionary:
	return {"flames": _flames.filter(func(f: Dictionary) -> bool: return not f.get("out", false)).size(), "smokes": _smokes.size(), "puffs": _smokes.size() * PUFFS}


## Which of SIZES is nearest to `size`.
static func size_row(size: float) -> int:
	var best := 0
	for i in SIZES.size():
		if absf(SIZES[i] - size) < absf(SIZES[best] - size):
			best = i
	return best


## The cell of one picture of a flame `size` large: its foot is in the middle of its lower edge.
static func cell(size: float) -> Vector2i:
	return Vector2i(ceili(9.0 * size) * 2, ceili(14.0 * size))


## For the shader, a size each: where its rows begin (y) and its cell.
static func rows() -> PackedVector3Array:
	var out := PackedVector3Array()
	var y := 0
	for size in SIZES:
		var c := cell(size)
		out.append(Vector3(y, c.x, c.y))
		y += c.y * SEEDS
	return out


static func sheet() -> ImageTexture:
	if _sheet != null:
		return _sheet
	var last := cell(SIZES.back())
	var img := Image.create_empty(last.x * PICTURES, int(rows()[SIZES.size() - 1].x) + last.y * SEEDS, false, Image.FORMAT_RGBA8)
	for i in SIZES.size():
		var c := cell(SIZES[i])
		for s in SEEDS:
			for p in PICTURES:
				flame(img, Vector2i(p * c.x + c.x / 2, int(rows()[i].x) + (s + 1) * c.y), SIZES[i], s * 23 + 7, float(p) / RATE)
	_sheet = ImageTexture.create_from_image(img)
	return _sheet


## A flame of size `sz` whose foot is at `p`, painted into `img` as it is at the time `t_`.
static func flame(img: Image, p: Vector2i, sz: float, sd: int, t_: float) -> void:
	var tongues := 3 if sz >= 1.5 else 2
	var step := 2 if sz >= 1.5 else 1
	for k in tongues:
		var phase := t_ * (9.0 + float(k)) + float(sd) + float(k) * 2.1
		var h := maxi(roundi((8.0 + 3.0 * sin(phase) + 2.0 * sin(phase * 1.9)) * sz), 4)
		var w := maxi(roundi(5.0 * sz), 3)
		var cx := roundi(float(p.x) + (float(k) - float(tongues - 1) * 0.5) * 3.2 * sz + sin(phase * 0.7) * sz)
		# a tapered tongue, row by row from its foot up (a leaning tip), three layers: red rim, orange, yellow core
		var r := 0
		while r < h:
			var t := float(r) / float(h)
			var rw := maxi(roundi(float(w) * (1.0 - pow(t, 1.5))), 1)
			var lean := roundi(sin(phase + t * 2.5) * t * 2.0 * sz)
			var y := p.y - r - step
			img.fill_rect(Rect2i(cx - rw / 2 + lean, y, rw, step), RIM)
			if t < 0.8 and rw > 2:
				img.fill_rect(Rect2i(cx - (rw - 2) / 2 + lean, y, rw - 2, step), BODY)
			if t < 0.5 and rw > 3:
				img.fill_rect(Rect2i(cx - (rw - 4) / 2 + lean, y, rw - 4, step), CORE)
			r += step


## A column of smoke that rises from `root`, drawn on `ci` at the time `t_`, `thick` of its full darkness (an engine's wreck: war_fire.gdshader draws the field's own by the same rule).
static func smoke(ci: CanvasItem, root: Vector2, seed_: int, t_: float, by_night: bool, thick := 1.0) -> void:
	var sd := seed_ % 89
	for i in PUFFS:
		var ph := fposmod(t_ * 0.085 + float(i) / float(PUFFS) + float(sd) * 0.013, 1.0)
		var sway := sin(ph * 7.0 + float(i) * 1.7) * 3.0
		var pos := root + Vector2(0.0, -ph * RISE) + LEAN * ph * ph + Vector2(sway, 0.0)
		var size := roundi(6.0 + ph * 20.0)
		var a := sin(ph * PI) * (0.62 if not by_night else 0.5) * thick
		if PuffArt.on():
			PuffArt.draw_puff(ci, pos.round(), float(size) * 0.5, fposmod(float(i * 7 + sd) * 0.618034, 1.0), ph * 0.9, Color(SMOKE_NIGHT if by_night else SMOKE_DAY, a))
			continue
		var col := Color(0.27, 0.25, 0.26, a) if not by_night else Color(0.10, 0.10, 0.14, a)
		var light := Color(0.42, 0.40, 0.40, a * 0.6) if not by_night else Color(0.20, 0.19, 0.22, a * 0.6)
		# rects, never circles: a rect shares one batch, a circle is a draw call of its own (13 puffs x 6 columns)
		var q := pos.round() - Vector2(size / 2, size / 2)
		ci.draw_rect(Rect2(q + Vector2(0, size / 4), Vector2(size, size / 2)), col)
		ci.draw_rect(Rect2(q + Vector2(size / 4, 0), Vector2(size / 2, size)), col)
		ci.draw_rect(Rect2(q + Vector2(size / 4, size / 4), Vector2(size / 2, size / 3)), light)
