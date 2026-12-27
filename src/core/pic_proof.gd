extends RefCounted
## Throwaway: what the layers of ranks have drawn, frame by frame.
static var _layers: Array[int] = []
static var _cmd := {}
static var _tex := {}
static var _id := 0
static var _f: FileAccess = null
static var _done := false
static var _n := 0
static var _calls := 0
static var _marks := 0
static var _rings := 0


static func enter(layer: Node) -> void:
	if not _layers.has(layer.get_instance_id()):
		_layers.append(layer.get_instance_id())


static func begin(ci: CanvasItem) -> void:
	_id = ci.get_instance_id()
	_cmd[_id] = 1


static func rect(ci: CanvasItem, tex: Texture2D, at: Rect2, src: Rect2, col: Color, a: bool, b: bool) -> void:
	if not _tex.has(tex):
		_tex[tex] = hash([tex.resource_path, tex.get_size()])
	_cmd[_id] = hash([_cmd[_id], _tex[tex], at, src, col, a, b])
	_calls += 1
	ci.draw_texture_rect_region(tex, at, src, col, a, b)


static func marks(m: Variant) -> void:
	_marks = hash([m._ring_pos, m._ring_px, m._ring_col, m._ring_outline, m._pen_pos, m._pen_col, m._pen_outline, m._pen_glyph])
	_rings += m._ring_pos.size()


static func frame(d: Variant) -> void:
	if _done:
		return
	if _f == null:
		_f = FileAccess.open(OS.get_environment("T11_PIC"), FileAccess.WRITE)
	_n += 1
	var out: PackedStringArray = ["%.3f" % d.elapsed]
	var men := 0
	var war := 0
	for list: Array in [d.halcyon, d.ours, d.host_reserve]:
		for sq: Variant in list:
			war = hash([war, sq.lead(), sq.facing, sq.alive_count()])
			if sq.ranks != null:
				war = hash([war, sq.ranks.pos, sq.ranks.hp, sq.ranks.slot, sq.ranks.state, sq.ranks.phase])
			for p: Variant in sq.members():
				men = hash([men, p.position, p.ground_pos, p._anim, p._facing, p._back, p.modulate, p.lag, p._walk_face, p.visible, p.health, p.mind])
	out.append(str(war))
	out.append(str(men))
	out.append(str(_marks))
	for id in _layers:
		var l: Variant = instance_from_id(id)
		if l == null:
			out.append("-")
			continue
		var h := hash([l.position, l.modulate, l.visible, l.is_inside_tree(), l.get_index() if l.is_inside_tree() else -1, _cmd.get(id, 0), l._strips.size()])
		for st: Variant in l._strips:
			h = hash([h, st.position, st.modulate, st.visible, st.get_index(), _cmd.get(st.get_instance_id(), 0)])
		out.append(str(h))
	_f.store_line(",".join(out))
	var end := OS.get_environment("T11_END").to_float()
	if (end > 0.0 and d.elapsed >= end) or d.phase != 0:
		_done = true
		_f.store_line("END phase=%d reason=%s t=%.2f layers=%d calls=%d rings=%d" % [d.phase, d._reason, d.elapsed, _layers.size(), _calls, _rings])
		_f.close()
		OS.kill(OS.get_process_id())
	elif _n % 120 == 0:
		_f.flush()
