class_name WarFire
extends MultiMeshInstance2D
## The War Field's fire (polish lane B): the flames on the two burning farmsteads and their rising smoke columns, the camp fires' and the torch posts' flames, and the embers that drift off the big fires (NIGHT:
## every fire, DAY: fewer). Every flame, puff and ember is a slot of one MultiMesh, written once; war_fire.gdshader moves them all from one clock. Put together from little boxes in every picture, as it was until
## 2027-01-02, this cost 1.1 ms fifteen times a second.
##
## With the war's mood (WarMood, grow()) a burning barn's smoke grows into a tall column, and two haystacks and a farmhouse away from the roads catch fire, each with a column of its own. Only north of the
## field: there the smoke rises off the picture of the battle, and from the south it would hang before the men.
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
## A drawn flame's three colours (the torches are painted with them).
const RIM := Color(0.84, 0.20, 0.07)
const BODY := Color(1.0, 0.52, 0.10)
const CORE := Color(1.0, 0.86, 0.34)
const PICTURES := 10
const SEEDS := 3
## The flames are the towns' own (FireArt): for each of SIZES the height (px) of the one it takes.
const TALLS: Array[float] = [15.0, 15.0, 22.0, 32.0]

## The tall columns: so many puffs each, and how far the mood has to go (0-1) before each begins. HAY: which of WarFarm.HAYSTACKS burn, and from where on; STEADS: which of WarFarm.STEADS.
const TALL := 26
const BARN_FROM := 0.15
const HAY := {5: 0.5, 4: 0.9}
const STEADS := {0: 0.72}
const HAY_FLAMES: Array[Vector2] = [Vector2(-7.0, -9.0), Vector2(6.0, -11.0), Vector2(0.0, -17.0)]
const HAY_TOP := Vector2(0.0, -24.0)
## A haystack is charred after so many seconds, to this.
const CHARS := 22.0
const CHARRED := Color(0.30, 0.25, 0.23)

enum Kind { PUFF, FLAME, EMBER, TALL }

static var _sheet: ImageTexture

var night := false
## How many times a slot was written (the tests read that standing still costs nothing).
var written := 0
var _t := 0.0
## {at: screen point, size: float, seed: int, embers: bool, gate (only the wall's fires): whether it burns on the gatehouse, post (only the bridge's): which of its posts, out: it burns no more, slots: its own}
var _flames: Array[Dictionary] = []
## {at: screen point of the column's root, seed: int}
var _smokes: Array[Dictionary] = []
## {at, seed, from: how far the mood goes before it begins}
var _tall: Array[Dictionary] = []
## A steading has caught fire: its picture is another (WarFieldArt).
signal caught(stead: int)

## How far the mood has let them grow (0-1); the haystacks' pictures by their number; the clock's second at which each haystack and steading caught fire.
var grown := 0.0
var hay_nodes: Array[CanvasItem] = []
var _hay_lit := {}
var _steads_lit := {}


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
	for s: Dictionary in WarFarm.STEADS:
		if s.burn and (s.at as Vector2).y < 0.0:
			_tall.append({"at": Iso.ground_to_screen(s.at) + WarFarm.SMOKE_ROOT + Vector2(0.0, 14.0), "seed": _seed(s.at) + 7, "from": BARN_FROM})
	for k: int in HAY:
		var at := Iso.ground_to_screen(WarFarm.HAYSTACKS[k])
		for off in HAY_FLAMES:
			_flames.append({"at": at + off, "size": 1.3, "seed": _seed(WarFarm.HAYSTACKS[k]) + int(off.x), "embers": true, "hay": k, "out": true})
		_tall.append({"at": at + HAY_TOP, "seed": _seed(WarFarm.HAYSTACKS[k]), "from": HAY[k]})
	for k: int in STEADS:
		var s: Dictionary = WarFarm.STEADS[k]
		var foot := Iso.ground_to_screen(s.at)
		for off: Vector2 in WarFarm.BURN_FLAMES[s.set]:
			_flames.append({"at": foot + off, "size": 2.1, "seed": _seed(s.at) + int(off.x), "embers": true, "stead": k, "out": true})
		_tall.append({"at": foot + WarFarm.SMOKE_ROOT + Vector2(0.0, 14.0), "seed": _seed(s.at), "from": STEADS[k]})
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
	var slots: Array[Array] = []  # [at, kind, seed, number, which flame, and a tall column's beginning]
	if PuffArt.on():
		for s in _tall:
			for i in TALL:
				slots.append([s.at, Kind.TALL, int(s.seed) % 89, i, -1, s.from])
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
			var burns := 0.0 if int(s[4]) >= 0 and _flames[s[4]].get("out", false) else 1.0
			multimesh.set_instance_custom_data(n, Color(float(s[1]), float(s[2]), float(s[3]), burns + (float(s[5]) if s.size() > 5 else 0.0)))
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


## The mood lets the smoke grow to `share` (0-1) of its height. What has caught fire burns on, whatever the mood does.
func grow(share: float) -> void:
	if absf(share - grown) < 0.004:
		return
	grown = share
	if material != null:
		(material as ShaderMaterial).set_shader_parameter("grown", grown)
	_catch("hay", HAY, _hay_lit)
	_catch("stead", STEADS, _steads_lit)


func _catch(what: String, all: Dictionary, lit: Dictionary) -> void:
	for k: int in all:
		if grown < float(all[k]) or lit.has(k):
			continue
		lit[k] = _t
		for f in _flames:
			if f.get(what, -1) == k:
				_put_out(f, false)
		if what == "stead":
			caught.emit(k)


## Whether steading `k` burns: from the start, or since the mood said so.
func stead_burns(k: int) -> bool:
	return WarFarm.STEADS[k].burn or _steads_lit.has(k)


## The haystacks and the steadings that caught fire in this battle: [screen px x, y, how bright 0-1].
func hay_burns() -> Array[Vector3]:
	return _burning(_hay_lit, WarFarm.HAYSTACKS)


func stead_fires() -> Array[Vector3]:
	return _burning(_steads_lit, WarFarm.STEADS.map(func(s: Dictionary) -> Vector2: return s.at))


func _burning(lit: Dictionary, places: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k: int in lit:
		var at := Iso.ground_to_screen(places[k])
		out.append(Vector3(at.x, at.y, clampf((_t - lit[k]) / 5.0, 0.0, 1.0)))
	return out


static func _seed(g: Vector2) -> int:
	return absi(hash([roundi(g.x * 10.0), roundi(g.y * 10.0)]))


func _process(delta: float) -> void:
	_t += delta
	if material != null:
		(material as ShaderMaterial).set_shader_parameter("clock", _t)
	for k: int in _hay_lit:
		var burnt: float = (_t - _hay_lit[k]) / CHARS
		if burnt <= 1.1 and k < hay_nodes.size() and is_instance_valid(hay_nodes[k]):
			hay_nodes[k].modulate = Color.WHITE.lerp(CHARRED, clampf(burnt, 0.0, 1.0))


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


## Rows of a cell that lie before the foot: a flame is round below (war_fire.gdshader has the same number).
const UNDER := 4


## The cell of one picture of a flame `size` large: its foot is in the middle, UNDER above its lower edge.
static func cell(size: float) -> Vector2i:
	var wide := 0.0
	var high := 0.0
	for s in SEEDS:
		for c in _pictures(size, s):
			wide = maxf(wide, maxf(-c[2].x, c[2].x + c[1].x))
			high = maxf(high, -c[2].y)
	return Vector2i((ceili(wide) + 1) * 2, ceili(high) + 1 + UNDER)


static func _pictures(size: float, s: int) -> Array[PackedVector2Array]:
	return FireArt.frames_of("flames", TALLS[size_row(size)], (float(s) + 0.5) / float(SEEDS))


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
	FireArt.ready()
	var from := FireArt.sheet.get_image()
	if from.is_compressed():
		from.decompress()
	from.convert(Image.FORMAT_RGBA8)
	var last := cell(SIZES.back())
	var img := Image.create_empty(last.x * PICTURES, int(rows()[SIZES.size() - 1].x) + last.y * SEEDS, false, Image.FORMAT_RGBA8)
	for i in SIZES.size():
		var c := cell(SIZES[i])
		for s in SEEDS:
			var pictures := _pictures(SIZES[i], s)
			for p in PICTURES:
				var one := pictures[p % pictures.size()]
				var foot := Vector2i(p * c.x + c.x / 2, int(rows()[i].x) + (s + 1) * c.y - UNDER)
				var size := Vector2i(int(one[1].x), mini(int(one[1].y), int(-one[2].y) + UNDER))
				img.blit_rect(from, Rect2i(Vector2i(one[0]), size), foot + Vector2i(one[2]))
	_sheet = ImageTexture.create_from_image(img)
	return _sheet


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
