extends "res://tools/dev/behaviour_check.gd"
## Dev: where the armies of a crusade walk: every battle second each living man on the field (fighters and ranks) counts in his 1 x 1 cell. Prints one HEAT row a cell row. Changes nothing.
var _h := {}
var _hd: CrusadeDirector
var _next := 0.0

func _crusade(which: String) -> void:
	process_frame.connect(_count)
	await super(which)
	print("FIELD road=%s ford=%s" % [_hd.field.road(), _hd.field.ford()])
	for y in range(-24, 24):
		var row := PackedStringArray()
		for x in range(-40, 40):
			row.append(str(_h.get(Vector2i(x, y), 0)))
		print("HEAT %d %s" % [y, ",".join(row)])

func _count() -> void:
	if mission == null or mission._rules == null:
		return
	if _hd == null:
		_hd = (mission._rules as Rules).director as CrusadeDirector
	if _hd == null or _hd.elapsed < _next or _hd.phase != CrusadeDirector.Phase.BATTLE:
		return
	_next = _hd.elapsed + 1.0
	for side: Array in [_hd.halcyon, _hd.ours]:
		for sq: WarSquad in side:
			for p in sq.members():
				if is_instance_valid(p) and p.is_alive():
					_add(p.ground_pos)
			if sq.ranks != null:
				for i in sq.ranks.size():
					if sq.ranks.is_living(i):
						_add(sq.rank_world(i))

func _add(g: Vector2) -> void:
	var c := Vector2i(floori(g.x), floori(g.y))
	_h[c] = int(_h.get(c, 0)) + 1
