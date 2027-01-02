class_name WarTorches
extends MultiMeshInstance2D
## Every small fire of the War Field by night (WarNight): the torches in the men's hands, in the ranks and out of them, those that fell with their man and burn on, arrows that burn in the ground, the
## archers' bowls of fire, the helpers' lanterns. One MultiMesh: war_torches.gdshader shows the flames over the figures, and the same slots, drawn once more by war_torch_light.gdshader into the towns'
## light map (TownPools.buffer), are their light. The battle's own lights (LightField) know none of them.
##
## A block of ranks has an anchor that goes with it, so its men's slots are written only when they stand otherwise than before. It reads the battle and is read by nothing.

enum Row { THEIRS, OURS, FALLEN, STUCK, BOWL, LANTERN, SMOKE }

## How many fires there are room for, and blocks and engines (the largest battle has 130 torches in 34 blocks and 40 more in fighters' hands). Both go to the graphics card at every frame.
const CAP := 288
const ANCHORS := 64
const FLOATS := 16
const DARKS := 16
## Out of the picture.
const FAR := Vector2(-20000.0, -20000.0)
## The shader's clock goes round after this long (WarDust says why).
const ROUND := 64.0
## How long a fallen torch burns on, and an arrow in the ground; then it smokes. And how many there are of each at the most.
const FALLEN := 6.0
const FALLEN_MOST := 48
const STUCK := 4.0
const STUCK_MOST := 40
const SMOKE := 3.0
## The bearers among the fighters are looked up so often, in the squads where someone was dressed anew (one who wakes out of the ranks is told at once: take()).
const SCAN := 0.25
## The light map is drawn again for torches that move at most this often (seconds).
const LIGHT_EVERY := 1.0 / 20.0
## A dark power that leaves a fire less than this of its light has put it out.
const OUT_BELOW := 0.35
## Where a bearer is, is looked at every frame, so that his torch stays in his hand; all else about him (which way he faces, whether he still stands) every so many, and what may hide a flame.
## Of a man's place in his block (the block's own way is its anchor's) every third frame is enough. A step of no time (step(0.0)) looks at everything.
const LOOK_EVERY := 12
const PLACE_EVERY := 3
const BOXES_EVERY := 12
## A man lifted higher than this (px) tumbles (DummyEnemy): his torch is out of his hand.
const LIFTED := 8.0
## The figures' pixel, in world pixels.
const PIXEL := 0.65025
const CELL := Vector2i(20, 34)
const PICTURES := 8
## How high over the cell's lower edge the hand is, and the flame's foot.
const GRIP := 5
const TIP := 15
## What stands before the men: farms by their foot (world px: left, top, right, lower edge off it), the curtain wall by its line (ground x) and its height (px).
const STEAD := Rect2(-44.0, -62.0, 88.0, 62.0)
const WALL_HIGH := 46.0
const BOXES := 12
## The light of each row (war_torch_light.gdshader): how wide its pool is (px), how strong, how strong what stands in it is lit, how high the fire is.
const POOL: Array[Vector4] = [Vector4(54.0, 0.34, 0.18, 17.0), Vector4(54.0, 0.34, 0.18, 17.0), Vector4(42.0, 0.40, 0.20, 4.0), Vector4(26.0, 0.34, 0.12, 4.0), Vector4(62.0, 0.44, 0.30, 12.0),
	Vector4(34.0, 0.32, 0.22, 8.0), Vector4.ZERO]

static var here: WarTorches
static var _sheet: ImageTexture


class Block:
	extends RefCounted
	var layer: Variant  # (untyped: it may be gone)
	var ranks: WarRanks
	var anchor := 0
	var size := -1
	var changes := -1
	var facing := -1
	var owed := false  # (its men were only moved: who faces where is to be looked at yet)
	var row := Row.THEIRS
	var hands: Array[Vector2] = []
	var who := PackedInt32Array()
	var slots := PackedInt32Array()
	var offs := PackedVector2Array()
	var faces := PackedInt32Array()
	var fades := PackedFloat32Array()
	var walks := false


class Man:
	extends RefCounted
	var p: Variant
	var r: WarRout.Man  # (the battle is won: the man WarRout draws)
	var id := 0
	var look := -1
	var hands: Array[Vector2] = []  # (by the way he faces)
	var slot := -1
	var at := Vector2.INF
	var face := -1
	var goes := false
	var aloft := false
	var fade := 1.0
	var spent := false  # his torch has fallen: he has no other


## What the slots are, as the MultiMesh holds them (a 2D transform: 8 floats, the place the 4th and the 8th; the colour; the custom data): it goes over once a frame, which costs as much as
## a dozen slots told one by one.
var _buf := PackedFloat32Array()
var _told := true
## The light of them, in the towns' light map.
var light: MultiMeshInstance2D
## How many slots were written so far (the tests read that a block that goes on costs none).
var written := 0
var _pools: TownPools
var _dref: WeakRef
var _clock := 0.0
var _free := PackedInt32Array()
var _blocks := {}  # layer's instance id -> Block
var _men := {}  # the fighter's instance id -> Man
var _list: Array[Man] = []  # the same, to go through in turns; old when one came or went
var _list_old := false
var _fresh: Array[Man] = []  # who came since the last frame
var _goers: Array[Man] = []  # who was on his way when he was looked at last
var _runners: Array[Man] = []  # the bearers among those WarRout draws
var _routed := false
var _engines := {}  # an engine's body's instance id -> [the body, its anchor]
var _anchors := PackedVector2Array()
var _free_anchors := PackedInt32Array()
var _fallen: Array[Vector2] = []  # [slot, when it is over], the oldest first
var _stuck: Array[Vector2] = []
var _bowls := 0
var _lanterns := {}  # the pair's instance id -> [slot, place]
var _scan_in := 0.0
var _turn := 0
var _moved := true
var _dirty := true
var _light_in := 0.0
var _light_dark := true
var _glowed := false
## The dark powers over the field, as the shaders read them (war_torches.gdshaderinc), and whether everywhere is dark (Evernight).
var _darks := PackedVector4Array()
var _all_out := false
var _boxes := []


## For the battle of `d`; `pools` is the light map (null: none, as in a test).
func setup(d: CrusadeDirector, pools: TownPools) -> WarTorches:
	name = "WarTorches"
	z_index = 2
	process_priority = 1  # after the men have stepped and the blocks are laid, or a torch trails its man by a frame
	_dref = weakref(d)
	_pools = pools
	here = self
	_anchors.resize(ANCHORS)
	_anchors.fill(FAR)
	_anchors[0] = Vector2.ZERO
	for i in range(ANCHORS - 1, 0, -1):
		_free_anchors.append(i)
	for i in range(CAP - 1, -1, -1):
		_free.append(i)
	if DisplayServer.get_name() != "headless":
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		multimesh = MultiMesh.new()
		multimesh.use_colors = true
		multimesh.use_custom_data = true
		multimesh.mesh = quad
		multimesh.custom_aabb = AABB(Vector3(-4096.0, -2048.0, -1.0), Vector3(8192.0, 4096.0, 2.0))  # (or it is reckoned anew for every slot that moves)
		multimesh.instance_count = CAP
		_buf.resize(CAP * FLOATS)
		for i in CAP:
			_buf[i * FLOATS] = 1.0
			_buf[i * FLOATS + 5] = 1.0
			_buf[i * FLOATS + 14] = -1.0
		_told = false
		_dress(self, preload("res://src/game/war/war_torches.gdshader"))
		texture = sheet()
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-4096.0, -2048.0, 8192.0, 4096.0))
	if pools != null:
		light = MultiMeshInstance2D.new()
		light.name = "Torches"
		light.multimesh = multimesh
		if multimesh != null:
			_dress(light, preload("res://src/game/war/war_torch_light.gdshader"))
			RenderingServer.canvas_item_set_custom_rect(light.get_canvas_item(), true, Rect2(-4096.0, -2048.0, 8192.0, 4096.0))
		pools.add_light(light)
	_set_boxes()
	add_bowls(bowl_places(), true)
	return self


func _dress(on: MultiMeshInstance2D, shader: Shader) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter(&"anchors", _anchors)
	mat.set_shader_parameter(&"wall", Vector2(WarTown.WALK_IN, WALL_HIGH))
	mat.set_shader_parameter(&"pool", PackedVector4Array(POOL))
	on.material = mat


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if here == self:
			here = null
		if is_instance_valid(light):
			if light.is_inside_tree():
				light.queue_free()
			else:
				light.free()


func _director() -> CrusadeDirector:
	return _dref.get_ref() as CrusadeDirector if _dref != null else null


# ---- slots

func _take_slot() -> int:
	if _free.is_empty():
		return -1
	var s := _free[_free.size() - 1]
	_free.remove_at(_free.size() - 1)
	return s


func _give(slot: int) -> void:
	if slot < 0:
		return
	_free.append(slot)
	_dirty = true
	_told = false
	if multimesh != null:
		_buf[slot * FLOATS + 14] = -1.0


## Slot `slot` burns at `at` off its anchor: `hand` is where it is held, off the feet (ZERO: it stands on the ground itself); `life` how long (0: until it is given back).
func _write(slot: int, anchor: int, at: Vector2, row: Row, hand: Vector2, fade: float, walks: bool, aloft: bool, life := 0.0) -> void:
	written += 1
	_dirty = true
	if multimesh == null:
		return
	_told = false
	var o := slot * FLOATS
	_buf[o + 3] = at.x
	_buf[o + 7] = at.y
	_buf[o + 8] = life
	_buf[o + 9] = hand.x
	_buf[o + 10] = hand.y
	_buf[o + 11] = fade
	_buf[o + 12] = anchor
	_buf[o + 13] = float(slot * 37 % 64) / 64.0 + (1.0 if walks else 0.0) + (2.0 if aloft else 0.0)
	_buf[o + 14] = row
	_buf[o + 15] = fposmod(_clock, ROUND)


## Slot `slot` is as it was, in another place.
func _move(slot: int, at: Vector2) -> void:
	written += 1
	_dirty = true
	_told = false
	if multimesh != null:
		_buf[slot * FLOATS + 3] = at.x
		_buf[slot * FLOATS + 7] = at.y


# ---- the ranks

## The layer of a block, or of a front at rest, has drawn its men anew (WarRankLayer.tick); `placed`: their places are made anew too, and not only their step and their light;
## `full`: every man of it is looked at now.
func layer_laid(layer: WarRankLayer, placed := true, full := false) -> void:
	if _routed and not layer.visible:
		return
	var b: Block = _blocks.get(layer.get_instance_id())
	if b == null:
		b = _block_for(layer)
		if b == null:
			return
	var ranks := b.ranks
	var walks := layer._anim != WarRankLayer.ANIM_IDLE
	if walks == b.walks and b.size == ranks.size() and b.facing == layer._face_idx and (b.changes == ranks.changes or not layer.rigid) and not full:
		if not placed and b.changes == ranks.changes:
			return
		var turn := (_turn + b.anchor) % LOOK_EVERY
		if turn != 0 and (turn % PLACE_EVERY != 0 or _only_moved(b, layer._rel)):
			b.owed = true
			return
	b.owed = false
	b.facing = layer._face_idx
	if b.size != ranks.size() or (b.changes != ranks.changes and layer.rigid):  # (in a front at rest a row is now one man, now another)
		_muster(b)
	b.changes = ranks.changes
	var all := walks != b.walks
	b.walks = walks
	var state := ranks.state
	var rel := layer._rel
	var fade := layer._fade
	var veiled := not fade.is_empty()
	for k in b.who.size():
		var i := b.who[k]
		var slot := b.slots[k]
		var s := state[i]
		if s == WarRanks.State.DEAD or s == WarRanks.State.GONE or s == WarRanks.State.OUT or i >= rel.size():
			if slot >= 0:
				if s == WarRanks.State.DEAD:
					drop(_anchors[b.anchor] + b.offs[k])
				_give(slot)
				b.slots[k] = -1
			continue
		var here_is := 1.0
		if veiled:
			here_is = fade[i] if i < fade.size() and ranks.pos[i].x >= ranks.veil_x else 0.0
		if here_is <= 0.0:
			if slot >= 0:
				_give(slot)
				b.slots[k] = -1
			continue
		var face := layer.face_of(i)
		if slot < 0:
			slot = _take_slot()
			if slot < 0:
				continue
			b.slots[k] = slot
		elif not all and rel[i] == b.offs[k] and face == b.faces[k] and here_is == b.fades[k]:
			continue
		b.offs[k] = rel[i]
		b.faces[k] = face
		b.fades[k] = here_is
		_write(slot, b.anchor, rel[i], b.row, b.hands[face], here_is, walks, false)


## The layer of a block goes on.
func layer_moved(layer: WarRankLayer) -> void:
	var b: Block = _blocks.get(layer.get_instance_id())
	if b != null and layer.visible:
		_anchors[b.anchor] = layer.position
		_moved = true


## The torches of `b` go with their men, whose places are `rel` now. False: a man has fallen or is no more in the rank, which is for layer_laid().
func _only_moved(b: Block, rel: PackedVector2Array) -> bool:
	var state := b.ranks.state
	var who := b.who
	var slots := b.slots
	for k in who.size():
		if slots[k] < 0:
			continue
		var i := who[k]
		if i >= rel.size() or state[i] > WarRanks.State.STEPPING:
			return false
		var at := rel[i]
		if at != b.offs[k]:
			b.offs[k] = at
			_move(slots[k], at)
	return true


func _block_for(layer: WarRankLayer) -> Block:
	if layer._ranks == null or layer._sq == null or _free_anchors.is_empty() or not WarNight.carries(layer._design):
		return null
	var b := Block.new()
	b.layer = layer
	b.ranks = layer._ranks
	b.anchor = _free_anchors[_free_anchors.size() - 1]
	_free_anchors.remove_at(_free_anchors.size() - 1)
	b.row = Row.OURS if layer._sq.side == WarSquad.SIDE_OURS else Row.THEIRS
	for face in 4:
		b.hands.append(WarNight.hand(layer._design, face))
	_blocks[layer.get_instance_id()] = b
	_anchors[b.anchor] = layer.position if layer.visible else FAR
	_moved = true
	return b


## The bearers among the men of `b`, each with the slot he has already.
func _muster(b: Block) -> void:
	var had := {}
	for k in b.who.size():
		if b.slots[k] >= 0:
			had[b.who[k]] = k
	var who := PackedInt32Array()
	var slots := PackedInt32Array()
	var offs := PackedVector2Array()
	var faces := PackedInt32Array()
	var fades := PackedFloat32Array()
	var look := b.ranks.look
	for i in look.size():
		if not WarNight.bears(look[i]):
			continue
		var k: int = had.get(i, -1)
		had.erase(i)
		who.append(i)
		slots.append(b.slots[k] if k >= 0 else -1)
		offs.append(b.offs[k] if k >= 0 else Vector2.INF)
		faces.append(b.faces[k] if k >= 0 else -1)
		fades.append(b.fades[k] if k >= 0 else 0.0)
	for i: int in had:  # (his row is another man's now)
		_give(b.slots[had[i]])
	b.who = who
	b.slots = slots
	b.offs = offs
	b.faces = faces
	b.fades = fades
	b.size = b.ranks.size()


func _drop_block(id: int) -> void:
	var b: Block = _blocks[id]
	for s in b.slots:
		_give(s)
	_anchors[b.anchor] = FAR
	_free_anchors.append(b.anchor)
	_moved = true
	_blocks.erase(id)


# ---- the fighters

## `p` is a fighter with a number of his own: if it is a bearer's he carries his torch from now on. `from` and `rank`: he has just woken out of that rank.
func take(p: Person, from: WarRankLayer = null, rank := -1) -> void:
	if not WarNight.bears(p.war_look) or not p.is_alive():
		return
	if from != null:
		var b: Block = _blocks.get(from.get_instance_id())
		var k := b.who.find(rank) if b != null else -1
		if k >= 0 and b.slots[k] >= 0:
			_give(b.slots[k])
			b.slots[k] = -1
	var id := p.get_instance_id()
	if _men.has(id) or not WarNight.carries(p.design_wanted):
		return
	var m := Man.new()
	m.p = p
	m.id = id
	m.look = p.war_look
	for face in 4:
		m.hands.append(WarNight.hand(p.design_wanted, face))
	_men[id] = m
	_list_old = true
	_fresh.append(m)


func _feet(p: Person) -> Vector2:
	return p.position - Vector2(0.0, roundf(p.sort_bias))


## Who is new or whose turn it is, is looked at; who goes takes his torch with him; and of those who stand a third is asked whether they still do.
func _step_men(all: bool) -> void:
	if not _fresh.is_empty():
		for m in _fresh:
			_look_at(m)
		_fresh.clear()
	if _list_old:  # (after them: who is lost already is not looked at again)
		_list_old = false
		_list.assign(_men.values())
	var n := _list.size()
	var i := 0 if all else _turn % PLACE_EVERY
	while i < n:
		var m := _list[i]
		if all or (i + LOOK_EVERY - _turn % LOOK_EVERY) % LOOK_EVERY == 0:
			_look_at(m)
		elif m.slot < 0:
			if not m.spent:
				_look_at(m)
		elif not m.goes and is_instance_valid(m.p) and m.p.position != m.at:
			m.goes = true
			_goers.append(m)
		i += 1 if all else PLACE_EVERY
	for k in range(_goers.size() - 1, -1, -1):
		var m := _goers[k]
		if not m.goes or m.slot < 0 or not is_instance_valid(m.p):
			m.goes = false
			_goers.remove_at(k)
			continue
		var p: Person = m.p
		var to := p.position
		if to != m.at:
			m.at = to
			_move(m.slot, to - Vector2(0.0, roundf(p.sort_bias) + p.deck_h))


func _look_at(m: Man) -> void:
	var p: Variant = m.p
	if not is_instance_valid(p) or p.war_look != m.look:  # (he left, or the figure is another man now)
		_lose(m)
		return
	if not p.is_alive():
		if not m.spent and p.deck_h <= 0.0 and p.visible and p.modulate.a >= 0.5:  # (a power may wake and kill him in one call, before he has a slot)
			drop(_feet(p))
		_lose(m)
		return
	if m.spent:
		_give(m.slot)  # (he may have thrown it away as one of WarRout's men)
		m.slot = -1
		return
	if p.parked or not p.visible:
		if m.slot >= 0:
			_give(m.slot)
			m.slot = -1
			m.at = Vector2.INF
		return
	if p.is_down() or p._lift > LIFTED:
		if p.deck_h <= 0.0:
			drop(_feet(p))
		_give(m.slot)
		m.slot = -1
		m.spent = true
		return
	var at: Vector2 = p.position
	var fade: float = p.modulate.a
	var aloft: bool = p.deck_h > 0.0
	var moved := at != m.at
	var face: int = p._pose_drawn & 3 if p._pose_drawn >= 0 else p.drawn_facing()
	if not moved and face == m.face and not m.goes and fade == m.fade and aloft == m.aloft and m.slot >= 0:
		return
	if m.slot < 0:
		m.slot = _take_slot()
		if m.slot < 0:
			return
	m.at = at
	m.face = face
	if moved and not m.goes:
		_goers.append(m)
	m.goes = moved
	m.fade = fade
	m.aloft = aloft
	_write(m.slot, 0, _feet(p) - Vector2(0.0, p.deck_h), Row.OURS if p.side == WarSquad.SIDE_OURS else Row.THEIRS, m.hands[face & 3], fade, moved, aloft)


## `m` is no bearer any more.
func _lose(m: Man) -> void:
	_give(m.slot)
	m.slot = -1
	_men.erase(m.id)
	_list_old = true


## The battle is won and WarRout draws the men: ours keep their torches as they cheer, and of those who flee every other one throws his down as he turns to run.
func _step_rout(d: CrusadeDirector) -> void:
	var rout: WarRout = d.rout if d != null else null
	if rout == null:
		return
	if not _routed:
		_routed = true
		_step_men(true)  # (the figures WarRout draws now have their torches from it, in this very frame)
		for id: int in _blocks.keys():
			var layer: Variant = (_blocks[id] as Block).layer
			if not is_instance_valid(layer) or not layer.visible:
				_drop_block(id)
		for r in rout._men:
			if WarNight.bears(r.look) and WarNight.carries(r.design):
				var new := Man.new()
				new.r = r
				_runners.append(new)
	for m in _runners:
		var r := m.r
		if m.spent or not r.drawn or r.does == WarRout.Do.GONE:  # (who shows himself is a fighter: _step_men)
			_give(m.slot)
			m.slot = -1
			m.at = Vector2.INF
			continue
		var flees := r.does == WarRout.Do.FLEE
		if flees and r.h < 0.5 and rout._t >= r.wait:
			drop(r.px)
			m.spent = true
			if r.figure and is_instance_valid(r.p) and _men.has(r.p.get_instance_id()):
				(_men[r.p.get_instance_id()] as Man).spent = true
			continue
		var at := r.px.round() + Vector2(0.0, r.hop)
		var moved := at != m.at
		if not moved and r.face == m.face and not m.goes:
			continue
		if m.slot < 0:
			m.slot = _take_slot()
			if m.slot < 0:
				continue
		m.at = at
		m.face = r.face
		m.goes = moved
		_write(m.slot, 0, at, Row.THEIRS if flees else Row.OURS, WarNight.hand(r.design, r.face), 1.0, moved, false)


## Looks for bearers among the fighters of the squads in which someone was given his number since (`all`: of every squad).
func _scan(all: bool) -> void:
	var d := _director()
	if d == null:
		return
	for list: Array in [d.halcyon, d.ours, d.host_reserve, d.wall_archers]:
		for sq: WarSquad in list:
			if not sq.looks_new and not all:
				continue
			sq.looks_new = false
			for p: Variant in sq.members():
				if is_instance_valid(p) and p.war_look >= 0 and not _men.has(p.get_instance_id()):
					take(p)


# ---- what burns on the ground

## A torch falls where its man did (world px) and burns on, but not on water.
func drop(at: Vector2) -> void:
	if at == Vector2.INF or at.x < FAR.x * 0.5 or WarLand.wet(Iso.screen_to_ground(at)):
		return
	_burn_down(_fallen, FALLEN_MOST, at, Row.FALLEN, FALLEN)


## An arrow that burns stands at the ground point `g`, or `up` px over it in the wood of the engine `on`, and goes with it.
func stuck(g: Vector2, up := 0.0, on: Node2D = null) -> void:
	if on == null and WarLand.wet(g):
		return
	var anchor := _anchor_on(on)
	_burn_down(_stuck, STUCK_MOST, Iso.ground_to_screen(g).round() - Vector2(0.0, up) - _anchors[anchor], Row.STUCK, STUCK, up > 0.0, anchor)


func _anchor_on(on: Node2D) -> int:
	if on == null:
		return 0
	var id := on.get_instance_id()
	if not _engines.has(id):
		if _free_anchors.is_empty():
			return 0
		var a := _free_anchors[_free_anchors.size() - 1]
		_free_anchors.remove_at(_free_anchors.size() - 1)
		_engines[id] = [on, a]
	var anchor: int = _engines[id][1]
	_anchors[anchor] = on.position  # (no one looked where it is while nothing burned in it)
	_moved = true
	return anchor


func _burn_down(list: Array[Vector2], most: int, at: Vector2, row: Row, life: float, aloft := false, anchor := 0) -> void:
	if list.size() >= most:
		_give(int(list.pop_front().x))
	var slot := _take_slot()
	if slot < 0:
		return
	list.append(Vector2(slot, _clock + life + SMOKE))
	_write(slot, anchor, at, row, Vector2.ZERO, 1.0, false, aloft, life)


func _step_ground() -> void:
	for list: Array[Vector2] in [_fallen, _stuck]:
		while not list.is_empty() and _clock >= list[0].y:
			_give(int(list.pop_front().x))


## Bowls of fire that stand all night (world px; on the wall walk: `aloft`).
func add_bowls(at: PackedVector2Array, aloft: bool) -> void:
	for g in at:
		var slot := _take_slot()
		if slot >= 0:
			_bowls += 1
			_write(slot, 0, g, Row.BOWL, Vector2.ZERO, 1.0, false, aloft)


## The helpers with a stretcher have a lantern on it.
func _step_lanterns(d: CrusadeDirector) -> void:
	var strays: WarStrays = d.strays if d != null and is_instance_valid(d.strays) else null
	var folk: WarFolk = d.folk if d != null and is_instance_valid(d.folk) else null
	if _lanterns.is_empty() and (strays == null or strays.strays.is_empty()) and (folk == null or folk.lamps.is_empty()):
		return
	var seen := {}
	if strays != null:
		for s: WarStrays.Stray in strays.strays:
			if s.horse or not is_instance_valid(s):
				continue
			var id := s.get_instance_id()
			seen[id] = true
			var mine: Array = _lanterns.get(id, [])
			if mine.is_empty():
				mine = [_take_slot(), Vector2.INF, 1.0]
				_lanterns[id] = mine
			if mine[0] >= 0 and (mine[1] != s.position or mine[2] != s.left):
				mine[1] = s.position
				mine[2] = s.left
				_write(mine[0], 0, s.position, Row.LANTERN, Vector2(0.0, -7.0), clampf(s.left, 0.0, 1.0), false, false)
	if folk != null:
		for o in folk.lamps:
			if not o.visible or not (o.get_parent() as Node2D).visible:
				continue
			var id := o.get_instance_id()
			seen[id] = true
			var its: Array = _lanterns.get(id, [])
			if its.is_empty():
				its = [_take_slot(), Vector2.INF, 1.0]
				_lanterns[id] = its
			if its[0] >= 0 and (its[1] != o.position or its[2] != o.left):
				its[1] = o.position
				its[2] = o.left
				_write(its[0], 0, o.position, Row.LANTERN, Vector2(-5.0 if o.facing % 2 == 0 else 5.0, -6.0), clampf(o.left, 0.0, 1.0), false, false)
	for id: int in _lanterns.keys():
		if not seen.has(id):
			_give(int(_lanterns[id][0]))
			_lanterns.erase(id)


## The first volley of the night is lit as soon as there is one.
func _step_arrows(d: CrusadeDirector) -> void:
	var v: WarVolley = d.shots.volley if d != null and is_instance_valid(d.shots) else null
	if v == null:
		return
	if not v.burning:
		v.ignite(_pools)
	elif v.glow != null and (v.burn() > 0 or _glowed):  # (and once more when the last has come down)
		_glowed = v.burn() > 0
		_dirty = true


## Between the archers' places on the wall walk, every other one, over the gate's both sides: where a bowl of fire stands (world px).
static func bowl_places() -> PackedVector2Array:
	var out := PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var y := side * (WarWallWalk.Y_FIRST + 1.5 + 3.0 * float(k))
			out.append(Iso.ground_to_screen(Vector2(WarWallWalk.FRONT_X, y)).round() - Vector2(0.0, WarWallWalk.deck_h(y)))
	return out


# ---- each frame

func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_clock += delta
	_turn += 1
	var all := delta <= 0.0
	_scan_in -= delta
	if _scan_in <= 0.0 or all:
		_scan_in = SCAN
		_scan(all)
	if all or _turn % LOOK_EVERY == 0:
		_step_blocks()
	if not _stuck.is_empty():
		for id: int in _engines:
			var e: Array = _engines[id]
			if is_instance_valid(e[0]) and e[0].position != _anchors[e[1]]:
				_anchors[e[1]] = e[0].position
				_moved = true
	_step_men(all)
	var d := _director()
	_step_rout(d)
	_step_ground()
	_step_lanterns(d)
	_step_arrows(d)
	_show(delta, all)


## Blocks that are gone or out of sight (one that goes on says so itself: layer_moved()), and those that stand still since their men were only moved.
func _step_blocks() -> void:
	for id: int in _blocks.keys():
		var b: Block = _blocks[id]
		if not is_instance_valid(b.layer):
			_drop_block(id)
			continue
		var layer: WarRankLayer = b.layer
		if b.owed:
			layer_laid(layer, true, true)
		var at := layer.position if layer.visible else FAR
		if at != _anchors[b.anchor]:
			_anchors[b.anchor] = at
			_moved = true


## What moved is told to the two shaders: the flames at once, their light at most LIGHT_EVERY.
func _show(delta: float, all := false) -> void:
	var timed := not _fallen.is_empty() or not _stuck.is_empty()
	_light_in -= delta
	var dark := (all or _turn % PLACE_EVERY == 0) and _look_for_dark()
	if dark:
		_dirty = true  # (their light is told at its next turn, if not now)
	if multimesh == null:
		return
	if not _told:
		_told = true
		multimesh.buffer = _buf
	var mat := material as ShaderMaterial
	mat.set_shader_parameter(&"clock", fposmod(_clock, ROUND))
	if _moved:
		mat.set_shader_parameter(&"anchors", _anchors)
	if dark:
		_tell_dark(mat)
		_light_dark = true
	if all or _turn % BOXES_EVERY == 0:
		_set_boxes()
	if light == null or not (_moved or _dirty or timed) or _light_in > 0.0:
		return
	_light_in = LIGHT_EVERY
	var lit := light.material as ShaderMaterial
	lit.set_shader_parameter(&"clock", fposmod(_clock, ROUND))
	lit.set_shader_parameter(&"anchors", _anchors)
	if _light_dark:
		_light_dark = false
		_tell_dark(lit)
	_moved = false
	_dirty = false
	_pools.touch_once()


## Every darkness laid over the field now: Veil's dusk, in which no fire burns, and what dims the towns' lamps (TownPools.dim()), but for the dims that are a fire of the field's own that is out. Whether
## any of it has changed.
func _look_for_dark() -> bool:
	var now := PackedVector4Array()
	var d := _director()
	var dusk: Dusk = d.crowd.dusk if d != null and is_instance_valid(d.crowd) and is_instance_valid(d.crowd.dusk) else null
	var everywhere := dusk != null and dusk.everywhere
	if dusk != null:
		for p: Dictionary in dusk._patches:
			now.append(Vector4(p.at.x, p.at.y, p.r, -1.0))
	var dims := TownPools.dims()
	if now.is_empty() and dims.is_empty() and _darks.is_empty() and everywhere == _all_out:
		return false
	for who: int in dims:
		if not WarAir.doused.has(who):
			now.append(Vector4(dims[who][0].x, dims[who][0].y, dims[who][1], dims[who][2]))
	if now == _darks and everywhere == _all_out:
		return false
	_darks = now
	_all_out = everywhere
	return true


func _tell_dark(mat: ShaderMaterial) -> void:
	var list := _darks.slice(0, DARKS)
	mat.set_shader_parameter(&"darks", list.size())
	mat.set_shader_parameter(&"all_out", _all_out)
	list.resize(DARKS)
	mat.set_shader_parameter(&"dark", list)


## How much of its light a fire at ground point `g` keeps now (as the shaders reckon it); it is out below OUT_BELOW.
func strength_at(g: Vector2) -> float:
	var k := 0.0 if _all_out else 1.0
	for v in _darks:
		var off := g.distance_to(Vector2(v.x, v.y))
		if off < v.z:
			k *= 0.0 if v.w < 0.0 else 1.0 - v.w * (1.0 - off / v.z)
	return k


## What may stand before a flame: the engines, where each is now, and the farms.
func _set_boxes() -> void:
	var boxes := PackedVector4Array()
	var feet := PackedVector2Array()
	for id: int in WarEngineBody.standing:
		var e: Variant = WarEngineBody.standing[id]
		if not is_instance_valid(e) or boxes.size() >= BOXES - WarFarm.STEADS.size():
			continue
		var r: Array = e.extent()
		boxes.append(r[0])
		feet.append(r[1])
	for s: Dictionary in WarFarm.STEADS:
		var f := Iso.ground_to_screen(s.at)
		boxes.append(Vector4(f.x + STEAD.position.x, f.y + STEAD.position.y, f.x + STEAD.end.x, f.y + STEAD.end.y))
		feet.append(Vector2(f.y, f.y))
	var now := [boxes, feet]
	if now == _boxes:
		return
	_boxes = now.duplicate(true)
	_dirty = true
	if multimesh == null:
		return
	var n := boxes.size()
	boxes.resize(BOXES)
	feet.resize(BOXES)
	for on: CanvasItem in [self, light]:
		if on != null:
			var mat := on.material as ShaderMaterial
			mat.set_shader_parameter(&"boxes", n)
			mat.set_shader_parameter(&"box", boxes)
			mat.set_shader_parameter(&"foot_line", feet)


## What burns now.
func pools() -> TownPools:
	return _pools


## Every torch leaves the field with those who carry it (WarAftermath).
func put_away() -> void:
	set_process(false)
	visible = false
	if is_instance_valid(light):
		light.visible = false
	if is_instance_valid(_pools):
		_pools.touch()


func counts() -> Dictionary:
	var carried := 0
	for id: int in _blocks:
		for s in (_blocks[id] as Block).slots:
			carried += int(s >= 0)
	var fighters := 0
	for id: int in _men:
		fighters += int((_men[id] as Man).slot >= 0)
	for m in _runners:
		carried += int(m.slot >= 0)
	return {"carried": carried + fighters, "fighters": fighters, "fallen": _fallen.size(), "stuck": _stuck.size(), "bowls": _bowls, "lanterns": _lanterns.size(), "free": _free.size()}


# ---- the pictures

## Picture `p` of a flame whose foot is at `foot`: one tongue about `high` px high and `wide` wide, and a small one that licks up at either side. The pictures follow each other round without a jump.
static func _flame(img: Image, foot: Vector2i, high: int, wide: int, p: int) -> void:
	var turn := TAU * float(p) / float(PICTURES)
	for k: int in [-1, 1, 0]:
		var h := roundi(float(high) * (0.82 + 0.18 * sin(turn * 2.0))) if k == 0 else roundi(float(high) * (0.34 + 0.20 * sin(turn * float(2 + k) + 1.3 * float(k))))
		var w := wide if k == 0 else maxi(wide - 2, 2)
		for r in h:
			var t := float(r) / float(h)
			var half := float(w) * (1.0 - pow(t, 1.5)) * 0.5
			var x := float(foot.x) + 0.5 + float(k) * float(wide) * 0.42 + sin(turn + t * 2.6 + float(k)) * t * 2.0
			var y := foot.y - r - 1
			for px in range(floori(x - half), ceili(x + half)):
				var off := absf(float(px) + 0.5 - x)
				if off >= maxf(half, 0.5) or px < 0 or y < 0:
					continue
				img.set_pixel(px, y, WarFire.CORE if t < 0.45 and off < half - 1.6 else (WarFire.BODY if t < 0.78 and off < half - 0.8 else WarFire.RIM))


static func sheet() -> ImageTexture:
	if _sheet != null:
		return _sheet
	var img := Image.create_empty(CELL.x * (PICTURES + 1), CELL.y * Row.size(), false, Image.FORMAT_RGBA8)
	for row: int in Row.size():
		for p in PICTURES + 1:
			var foot := Vector2i(p * CELL.x + CELL.x / 2, (row + 1) * CELL.y)
			var burns := p < PICTURES  # (the last picture of a row is the thing with its fire out)
			match row:
				Row.THEIRS, Row.OURS:
					img.fill_rect(Rect2i(foot.x - 1, foot.y - TIP, 3, TIP), Color("1c1210"))
					img.fill_rect(Rect2i(foot.x, foot.y - TIP + 1, 1, TIP - 2), Color("7a5230"))
					img.fill_rect(Rect2i(foot.x - 1, foot.y - TIP - 2, 3, 3), Color("2a1a14"))  # (the wrapped head)
					var skin := Color("8f96a8") if row == Row.THEIRS else Color("c98d66")
					img.fill_rect(Rect2i(foot.x - 1, foot.y - GRIP - 1, 3, 3), skin)
					img.fill_rect(Rect2i(foot.x - 1, foot.y - GRIP + 1, 3, 1), skin.darkened(0.45))
					if burns:
						_flame(img, foot - Vector2i(0, TIP), 12, 5, p)
					else:
						img.set_pixel(foot.x, foot.y - TIP - 1, Color(0.84, 0.25, 0.08))
				Row.FALLEN:
					img.fill_rect(Rect2i(foot.x - 7, foot.y - 3, 10, 2), Color("1c1210"))
					img.fill_rect(Rect2i(foot.x - 6, foot.y - 3, 9, 1), Color("5c3c24"))
					if burns:
						_flame(img, foot + Vector2i(3, -1), 10, 5, p)
				Row.STUCK:
					if burns:
						_flame(img, foot - Vector2i(0, 1), 7, 4, p)
				Row.BOWL:
					for k in 3:  # (three legs, the outer two aslant)
						for y in 6:
							img.fill_rect(Rect2i(foot.x + [-3 - y / 3, 0, 3 + y / 3][k] - 1, foot.y - 6 + y, 3, 1), Color("15131a"))
							img.set_pixel(foot.x + [-3 - y / 3, 0, 3 + y / 3][k], foot.y - 6 + y, Color("4a4656"))
					for y in 5:
						var half: int = [6, 6, 6, 5, 3][y]
						img.fill_rect(Rect2i(foot.x - half, foot.y - 12 + y, half * 2 + 1, 1), Color("15131a"))
						if y > 0:
							img.fill_rect(Rect2i(foot.x - half + 1, foot.y - 12 + y, half * 2 - 1, 1), [Color("15131a"), Color("8a8296"), Color("4a4656"), Color("38343f"), Color("2b2833")][y])
					if burns:
						_flame(img, foot - Vector2i(0, 11), 13, 8, p)
				Row.LANTERN:
					img.fill_rect(Rect2i(foot.x - 2, foot.y - 8, 5, 7), Color("1a1418"))
					img.fill_rect(Rect2i(foot.x - 1, foot.y - 6, 3, 4), Color(1.0, 0.66, 0.20) if burns else Color("3a2c26"))
					img.set_pixel(foot.x, foot.y - 9, Color("1a1418"))
					if burns:
						img.fill_rect(Rect2i(foot.x, foot.y - 5 + p % 2, 1, 2), WarFire.CORE)
				Row.SMOKE:
					for j in 3:
						var k := float(p) * 0.11 - float(j) * 0.14
						if k < 0.0 or not burns:
							continue
						var s := 2 + int(k * 4.0)
						var c := Color(0.42, 0.42, 0.50, 0.55 * (1.0 - float(p) / float(PICTURES)))
						img.fill_rect(Rect2i(foot.x - s / 2 + roundi(sin(k * 5.0 + float(j)) * 2.0 + k * 3.0), foot.y - 3 - int(k * 26.0), s, s), c)
	_sheet = ImageTexture.create_from_image(img)
	return _sheet
