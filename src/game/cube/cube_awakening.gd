class_name CubeAwakening
extends Node2D
const BPX111 := preload("res://src/core/bench_prof.gd")
## The awakening (first review, 2026-12-24): the scene a won rite ends in, in place of a held still. The camera comes down to the tree; the tree comes
## apart into light from its foot to its crown and gathers over the court with what the believers give; it breaks in a flash, and the god stands in it
## risen, in their own colour, with their emblem over them and the ring bowed at their feet, while the new tier is named. Any key or click after
## SKIP_AFTER ends it early. Look only: the rite was decided and banked before it began. It counts real seconds (the ending runs in slow motion), and
## draws in the world over the tree; its words and the letterbox are a layer over the interface.

const LENGTH := 10.5
const SKIP_AFTER := 0.8
## The camera's way to the tree, and how near it comes.
const CAM_TIME := 1.8
const CAM_ZOOM := 1.12
const CAM_UP := 74.0
## The tree's coming apart, the light's gathering, the flash, the god's rising out of it, the words, the last fade.
const APART := Vector2(1.2, 3.9)
const GATHER := Vector2(1.0, 4.0)
const FLASH := 4.0
const FLASH_OUT := 1.1
const RISE := Vector2(4.05, 5.6)
const BOW := 5.4
const WORDS := 5.6
const FADE := Vector2(9.8, 10.5)
## The orb over the court (screen px over the tree's foot) and the god's place, size and float.
const ORB := Vector2(0.0, -96.0)
const GOD_FOOT := Vector2(0.0, -22.0)
const GOD_SCALE := 1.6
const EMBLEM_UP := 164.0
## The court darkens round the light, so the god shines: how dark, and when.
const VEIL := 0.62
const VEIL_IN := Vector2(1.0, 3.6)
const FX_FPS := 12.0
const FX_ANCHOR := Vector2(56.0, 118.0)
const STREAMS := 64
const BAR := 34.0
const GOLD := Color(1.0, 0.84, 0.46)
## The god's figure (the God's Paths painting) as a body of light: its greys lifted to a pale glow in the god's colour, its plinth left out, revealed
## from the foot up behind a bright line.
const GOD_SHADER := """shader_type canvas_item;
uniform vec3 tint;
uniform float shown = 0.0;
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float sat = max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b));
	vec3 body = mix(tint * 0.55, vec3(1.0, 0.98, 0.92), smoothstep(0.04, 0.42, l));
	vec3 c = mix(body, t.rgb * 1.35, smoothstep(0.36, 0.58, sat));
	float y = 1.0 - UV.y;
	float edge = smoothstep(shown, shown - 0.05, y);
	c = mix(c, vec3(1.0), smoothstep(shown - 0.14, shown, y));
	COLOR = vec4(c, t.a * edge * smoothstep(0.10, 0.24, y));
}
"""
## A row of the tree lifts away as light: how tall a row is, how far it rises, how long it takes (a share of APART).
const ROW := 3
const ROW_RISE := 70.0
const ROW_TIME := 0.35

var art: CubeArt
var god_type := ""
var lines := PackedStringArray()
var t := 0.0
var col := GOLD

var _bf: Battlefield
var _god: Sprite2D
var _glow: Glow
var _over: Over
## The god's effect at their feet (behind them) and the emblem over their head.
var _fx: Mark
var _emblem: Mark
var _cam_from := Vector2.ZERO
var _zoom_from := 1.0
var _flashed := false
var _bowed_once := false
var _done := false
var _play := Callable()


## The scene over `a`'s tree, for a god of `type`; `words` are the win plate's lines (RiteBook.plate_lines()), `play` sounds a cue: func(cue, db).
static func make(a: CubeArt, bf: Battlefield, type: String, words: PackedStringArray, play := Callable()) -> CubeAwakening:
	var s := CubeAwakening.new()
	s.name = "CubeAwakening"
	s.art = a
	s._bf = bf
	s.god_type = type
	s.lines = words
	s._play = play
	s.col = GodSelectScreen.GOD_COL.get(type, GOLD)
	s.position = Iso.ground_to_screen(a.maze.tree_at() + Vector2(0.4, 0.4))
	s.z_index = 6
	a.add_child(s)
	a.awakening = s
	return s


func _ready() -> void:
	_glow = Glow.new()
	_glow.scene = self
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	add_child(_glow)
	_fx = Mark.new()
	_fx.scene = self
	add_child(_fx)
	var tex := GodSelectArt.texture("statue_" + god_type)
	if tex != null:
		_god = Sprite2D.new()
		_god.texture = tex
		_god.centered = false
		_god.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
		_god.scale = Vector2.ONE * GOD_SCALE
		_god.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sh := Shader.new()
		sh.code = GOD_SHADER
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
		_god.material = mat
		_god.visible = false
		add_child(_god)
	_emblem = Mark.new()
	_emblem.scene = self
	_emblem.emblem = true
	add_child(_emblem)
	if _bf != null:
		_cam_from = _bf.camera.position
		_zoom_from = _bf.camera.logical_zoom()
		_over = Over.new()
		_over.scene = self
		_bf.ui_parent().add_child(_over)
		if _bf.hud_layer != null:
			_bf.hud_layer.visible = false


func _exit_tree() -> void:
	if is_instance_valid(_over):
		_over.queue_free()
	if is_instance_valid(_bf) and _bf.hud_layer != null:
		_bf.hud_layer.visible = true
	if is_instance_valid(art) and art.awakening == self:
		art.awakening = null


## Whether it has played out (or was skipped).
func done() -> bool:
	return _done


## A key or a click: ends the scene once it has begun properly. True when it was taken.
func press(event: InputEvent) -> bool:
	var hit: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)
	if hit and t >= SKIP_AFTER:
		_done = true
	return hit


## Whether the ring bows to the risen god now (CubeArt._step_chant()).
func bowed() -> bool:
	return t >= BOW


func _process(delta: float) -> void:
	var t__ := BPX111.begin()
	_process__raw(delta)
	BPX111.add(&"p:cube_awakening", t__)


func _process__raw(delta: float) -> void:
	advance(delta / maxf(Engine.time_scale, 0.001))


## `real` seconds on: the camera, the god's rising, the flash and the sounds.
func advance(real: float) -> void:
	t += real
	if t >= LENGTH:
		_done = true
	if _bf != null:
		var k := smoothstep(0.0, 1.0, clampf(t / CAM_TIME, 0.0, 1.0))
		var push := 0.1 * smoothstep(RISE.x, FADE.y, t)
		_bf.camera.zoom_to(lerpf(_zoom_from, CAM_ZOOM, k) + push)
		_bf.camera.position = _cam_from.lerp(position + Vector2(0.0, -CAM_UP), k).round()
		_bf.camera.reset_smoothing()
	if not _flashed and t >= FLASH:
		_flashed = true
		if _bf != null:
			_bf.camera.add_trauma(0.7)
		_cue(&"jg_rise", 0.0)
		_cue(&"hd_swell", 0.0)
	if not _bowed_once and t >= BOW:
		_bowed_once = true
		_cue(&"msn_chant", 0.0)
	if _god != null:
		var r := span(RISE)
		_god.visible = r > 0.0
		_god.position = GOD_FOOT + Vector2(0.0, 14.0 * (1.0 - smoothstep(0.0, 1.0, r)) + 2.0 * sin(t * 1.6)).round()
		(_god.material as ShaderMaterial).set_shader_parameter("shown", r * 1.1)
	queue_redraw()
	_glow.queue_redraw()
	_fx.queue_redraw()
	_emblem.queue_redraw()
	if is_instance_valid(_over):
		_over.redraw()


## The night drawn in round the court: clear at the tree, dark toward the edges.
func _draw() -> void:
	var t__ := BPX111.begin()
	_draw__raw()
	BPX111.add(&"d:cube_awakening", t__)
	BPX111.count(&"nd:cube_awakening")


func _draw__raw() -> void:
	var a := VEIL * smoothstep(0.0, 1.0, span(VEIL_IN))
	if a <= 0.0:
		return
	var night := Color(0.03, 0.03, 0.10)
	var c := Vector2(0.0, -40.0)
	var ring := [[0.0, 0.35], [90.0, 0.55], [220.0, 1.0], [1400.0, 1.0]]
	const SIDES := 40
	for j in ring.size() - 1:
		var r0: float = ring[j][0]
		var r1: float = ring[j + 1][0]
		var c0 := Color(night, a * float(ring[j][1]))
		var c1 := Color(night, a * float(ring[j + 1][1]))
		for k in SIDES:
			var d0 := Vector2.from_angle(TAU * float(k) / float(SIDES)) * Vector2(1.0, 0.7)
			var d1 := Vector2.from_angle(TAU * float(k + 1) / float(SIDES)) * Vector2(1.0, 0.7)
			if r0 <= 0.0:
				draw_polygon(PackedVector2Array([c, c + d0 * r1, c + d1 * r1]), PackedColorArray([c0, c1, c1]))
			else:
				draw_polygon(PackedVector2Array([c + d0 * r0, c + d0 * r1, c + d1 * r1, c + d1 * r0]), PackedColorArray([c0, c1, c1, c0]))


## How far through `window` the scene is, 0 to 1.
func span(window: Vector2) -> float:
	return clampf((t - window.x) / (window.y - window.x), 0.0, 1.0)


func _cue(cue: StringName, db: float) -> void:
	if _play.is_valid():
		_play.call(cue, db)


## The tree as it comes apart (CubeArt._draw_tree() hands it over): it whitens, then its rows lift off as light from the foot to the crown.
func draw_tree(p: CanvasItem, tex: Texture2D, at: Vector2, anchor: Vector2, sc: float) -> void:
	var k := span(APART)
	var hot := smoothstep(0.0, 0.25, k)
	var tint := Color(1.0 + hot * 1.2, 1.0 + hot * 1.1, 1.0 + hot * 0.7)
	var h := tex.get_height()
	var w := float(tex.get_width())
	var rows := ceili(float(h) / float(ROW))
	for r in rows:
		var y := float(r * ROW)
		var from_foot := 1.0 - y / float(h)
		var f := clampf((k - from_foot * (1.0 - ROW_TIME)) / ROW_TIME, 0.0, 1.0)
		if f >= 1.0:
			continue
		var src := Rect2(0.0, y, w, minf(float(ROW), float(h) - y))
		var wide := 1.0 - 0.55 * f
		var off := Vector2(sin(float(r) * 1.7 + t * 3.0) * 7.0 * f, -ROW_RISE * f * f)
		var dst := Rect2(at + (Vector2(-anchor.x * wide, y - anchor.y)) * sc + off, Vector2(src.size.x * wide, src.size.y) * sc)
		p.draw_texture_rect_region(tex, dst, src, Color(tint, 1.0 - f))


## The light: streams from the tree and the believers into the orb, the orb, the pillar and the rays round the god, the god's own effect and emblem.
class Glow extends Node2D:
	var scene: CubeAwakening

	func _draw() -> void:
		var t__ := BPX111.begin()
		_draw__raw()
		BPX111.add(&"d:cube_awakening/in", t__)
		BPX111.count(&"nd:cube_awakening/in")


	func _draw__raw() -> void:
		var s := scene
		var t := s.t
		var gold := CubeAwakening.GOLD
		var gather := s.span(CubeAwakening.GATHER)
		if t < CubeAwakening.FLASH + 0.15:
			_streams(gather)
			# The orb swells as it is fed and trembles before it breaks.
			var r := 4.0 + 26.0 * smoothstep(0.1, 1.0, gather) + sin(t * 22.0) * 2.0 * gather
			for j in 6:
				draw_circle(CubeAwakening.ORB, r * (2.6 - 0.42 * float(j)), Color(gold, (0.05 + 0.03 * float(j)) * gather))
			draw_circle(CubeAwakening.ORB, r * 0.45, Color(1.0, 1.0, 0.94, gather))
			# Rings of light draw in over the court toward it.
			for j in 3:
				var f := fposmod(t * 0.7 + float(j) / 3.0, 1.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
				draw_arc(Vector2.ZERO, 150.0 * (1.0 - f) + 8.0, 0.0, TAU, 56, Color(gold, 0.5 * f * gather), 2.0)
				draw_set_transform(Vector2.ZERO)
			return
		var up := s.span(CubeAwakening.RISE)
		var out := 1.0 - s.span(CubeAwakening.FADE)
		var body := CubeAwakening.GOD_FOOT + Vector2(0.0, -70.0)
		# The pillar the god stands in, and rays turning slowly behind.
		var h := 520.0
		for j in 3:
			var w := (46.0 - 13.0 * float(j)) * (0.6 + 0.4 * up)
			var c := (s.col if j == 0 else gold).lerp(Color.WHITE, 0.3 * float(j))
			var foot := -34.0
			draw_polygon(PackedVector2Array([Vector2(-w, foot), Vector2(w, foot), Vector2(w * 0.7, -h), Vector2(-w * 0.7, -h)]),
				PackedColorArray([Color(c, 0.20 * out), Color(c, 0.20 * out), Color(c, 0.0), Color(c, 0.0)]))
			# Its foot fades out over the court.
			draw_polygon(PackedVector2Array([Vector2(-w, foot), Vector2(w, foot), Vector2(w, 14.0), Vector2(-w, 14.0)]),
				PackedColorArray([Color(c, 0.20 * out), Color(c, 0.20 * out), Color(c, 0.0), Color(c, 0.0)]))
		for k in 12:
			var a := TAU * float(k) / 12.0 + t * 0.16
			var dir := Vector2(cos(a), sin(a))
			var side := Vector2(-dir.y, dir.x)
			var length := (120.0 + 36.0 * sin(float(k) * 2.4 + t * 1.1)) * up
			draw_polygon(PackedVector2Array([body + side * 7.0, body - side * 7.0, body + dir * length]),
				PackedColorArray([Color(s.col, 0.15 * out), Color(s.col, 0.15 * out), Color(s.col, 0.0)]))
		for j in 5:
			draw_circle(body, (78.0 - 14.0 * float(j)) * (0.5 + 0.5 * up), Color(s.col.lerp(gold, 0.2 * float(j)), 0.045 * out))
		# The wave the breaking light sends over the court.
		var f := clampf((t - CubeAwakening.FLASH) / 1.6, 0.0, 1.0)
		if f < 1.0:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
			for j in 3:
				draw_arc(Vector2.ZERO, 260.0 * f * (1.0 - 0.08 * float(j)), 0.0, TAU, 72, Color(gold, 0.8 * (1.0 - f) / float(j + 1)), 5.0)
			draw_set_transform(Vector2.ZERO)

	## Motes on spirals: some from the tree's foot and crown, some from each believer, all into the orb.
	func _streams(gather: float) -> void:
		var t := scene.t
		var seats := scene.art.maze.seats()
		for k in CubeAwakening.STREAMS:
			var f := fposmod(t * (0.45 + 0.02 * float(k % 9)) + float(k) * 0.381966, 1.0)
			var from: Vector2
			if k % 2 == 0:
				from = Iso.ground_to_screen(seats[(k / 2) % seats.size()]) - scene.position + Vector2(0.0, -20.0)
			else:
				from = Vector2(26.0 * sin(float(k) * 2.4), -8.0 - 60.0 * fposmod(float(k) * 0.754, 1.0))
			var a := float(k) * 0.9 + f * 5.0
			var at := from.lerp(CubeAwakening.ORB, f * f) + Vector2(cos(a), sin(a) * 0.5) * 22.0 * sin(f * PI)
			var c := Color(CubeAwakening.GOLD, sin(f * PI) * gather)
			var q := at.round()
			draw_rect(Rect2(q - Vector2(1.0, 0.0), Vector2(3.0, 1.0)), c)
			draw_rect(Rect2(q - Vector2(0.0, 1.0), Vector2(1.0, 3.0)), c)


## The god's own marks, painted solid: the power effect at their feet, or the emblem over their head.
class Mark extends Node2D:
	var scene: CubeAwakening
	var emblem := false

	func _draw() -> void:
		var t__ := BPX111.begin()
		_draw__raw()
		BPX111.add(&"d:cube_awakening/in", t__)
		BPX111.count(&"nd:cube_awakening/in")


	func _draw__raw() -> void:
		var up := scene.span(CubeAwakening.RISE)
		if up <= 0.0:
			return
		var out := 1.0 - scene.span(CubeAwakening.FADE)
		if emblem:
			_emblem(up, out)
		else:
			_effect(out)

	## The god's power effect at their feet (God's Paths): its burst once, then its loop.
	func _effect(out: float) -> void:
		var age := scene.t - CubeAwakening.RISE.x
		var burst := GodSelectArt.frame_set("fx_%s_burst" % scene.god_type)
		var loop := GodSelectArt.frame_set("fx_%s_loop" % scene.god_type)
		var i := int(age * CubeAwakening.FX_FPS)
		var tex: Texture2D = null
		if i < burst.size():
			tex = burst[maxi(i, 0)]
		elif not loop.is_empty():
			tex = loop[(i - burst.size()) % loop.size()]
		if tex != null:
			draw_set_transform(CubeAwakening.GOD_FOOT + Vector2(0.0, 6.0), 0.0, Vector2.ONE * CubeAwakening.GOD_SCALE)
			draw_texture(tex, -CubeAwakening.FX_ANCHOR, Color(1.0, 1.0, 1.0, out))
			draw_set_transform(Vector2.ZERO)

	## The emblem, turning over the god's head.
	func _emblem(up: float, out: float) -> void:
		var turn := GodSelectArt.frame_set("emblem_" + scene.god_type)
		if turn.is_empty() or up < 0.5:
			return
		var a := (up - 0.5) * 2.0 * out
		var tex := turn[int(scene.t * CubeAwakening.FX_FPS) % turn.size()]
		var at := Vector2(0.0, -CubeAwakening.EMBLEM_UP + 3.0 * sin(scene.t * 2.0)).round()
		draw_circle(at, 34.0, Color(scene.col, 0.12 * a))
		draw_set_transform(at, 0.0, Vector2.ONE * 0.75)
		draw_texture(tex, -tex.get_size() * 0.5, Color(1.0, 1.0, 1.0, a))
		draw_set_transform(Vector2.ZERO)


## Over the interface: the letterbox, the flash, the words and the last fade.
class Over extends CanvasLayer:
	var scene: CubeAwakening
	var _c: Control

	func _init() -> void:
		layer = 7
		name = "CubeAwakeningWords"
		_c = Control.new()
		_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_c.draw.connect(_paint)
		add_child(_c)

	func redraw() -> void:
		_c.size = UiScale.area()
		_c.queue_redraw()

	func _paint() -> void:
		var s := scene
		if not is_instance_valid(s):
			return
		var view := _c.size
		var f := s.t - CubeAwakening.FLASH
		if f > -0.35 and f < CubeAwakening.FLASH_OUT:
			var a := smoothstep(-0.35, 0.0, f) if f < 0.0 else pow(1.0 - f / CubeAwakening.FLASH_OUT, 1.6)
			_c.draw_rect(Rect2(Vector2.ZERO, view), Color(1.0, 0.96, 0.84, 0.9 * a))
		var bar := CubeAwakening.BAR * smoothstep(0.0, 0.8, s.t)
		_c.draw_rect(Rect2(0.0, 0.0, view.x, bar), Color.BLACK)
		_c.draw_rect(Rect2(0.0, view.y - bar, view.x, bar), Color.BLACK)
		_words(view)
		var out := s.span(CubeAwakening.FADE)
		if out > 0.0:
			_c.draw_rect(Rect2(Vector2.ZERO, view), Color(0.0, 0.0, 0.0, out))

	## The tier's name large under the god, then what was won, line by line.
	func _words(view: Vector2) -> void:
		var s := scene
		var age := s.t - CubeAwakening.WORDS
		if age <= 0.0 or s.lines.is_empty():
			return
		var rest := PackedStringArray()
		for i in range(1, s.lines.size()):
			rest.append_array(UiTheme.wrap(s.lines[i], view.x * 0.7, UiTheme.TEXT_S))
		var y := view.y - CubeAwakening.BAR - 14.0 - UiTheme.LINE_S * float(rest.size())
		var a := smoothstep(0.0, 0.7, age)
		var title := s.lines[0]
		var w := UiTheme.width(title, UiTheme.TEXT_L)
		var wide := maxf(w, 260.0) + 60.0
		# A soft dark band under the words, so they read over the court.
		var top := y - 30.0
		var low := view.y - CubeAwakening.BAR
		var mid := view.x * 0.5
		for side: float in [-1.0, 1.0]:
			_c.draw_polygon(PackedVector2Array([Vector2(mid, top), Vector2(mid + side * wide * 0.8, top), Vector2(mid + side * wide * 0.8, low), Vector2(mid, low)]),
				PackedColorArray([Color(0.02, 0.02, 0.06, 0.62 * a), Color(0.02, 0.02, 0.06, 0.0), Color(0.02, 0.02, 0.06, 0.0), Color(0.02, 0.02, 0.06, 0.62 * a)]))
		UiTheme.text(_c, Vector2(roundf((view.x - w) * 0.5), y - 6.0), title, UiTheme.TEXT_L, Color(UiTheme.COL_GOLD.lightened(0.25), a), a)
		for i in rest.size():
			var b := smoothstep(0.5 + 0.35 * float(i), 1.1 + 0.35 * float(i), age)
			var lw := UiTheme.width(rest[i], UiTheme.TEXT_S)
			UiTheme.text(_c, Vector2(roundf((view.x - lw) * 0.5), y + UiTheme.LINE_S * float(i + 1)), rest[i], UiTheme.TEXT_S, Color(UiTheme.COL_TEXT, b), b)
