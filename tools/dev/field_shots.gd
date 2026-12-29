extends "res://tools/dev/cw4_shots.gd"
## Dev: photographs the War Field's ground: the whole map, and its places close, at --sec=<battle second> (default 2: nobody in the way). --out=<dir>.
func _crusade(which: String) -> void:
	if which != "field":
		await super(which)
		return
	var args := OS.get_cmdline_user_args()
	_out = String(Battlefield.arg_value(args, "--out"))
	_prefix = String(Battlefield.arg_value(args, "--prefix"))
	DirAccess.make_dir_recursive_absolute(_out)
	_dir = (mission._rules as Rules).director as CrusadeDirector
	(mission._rules as Rules).free_play = true
	mission._bench_zoomed = true
	if not _crusade_captains():
		return
	var sec := String(Battlefield.arg_value(args, "--sec"))
	await _await_battle(func() -> bool: return _dir.elapsed >= (float(sec) if sec != "" else 2.0), INF)
	for s: Array in ([["n_edge", Vector2(-10, -20), 0.35], ["s_edge", Vector2(-10, 20), 0.35], ["e_edge", Vector2(34, 6), 0.35], ["w_edge", Vector2(-34, 0), 0.35], ["all", Vector2.ZERO, 0.24]] if "--edges" in args else [["whole", Vector2.ZERO, 0.4], ["ford", _dir.field.ford().get_center(), 2.0], ["hill", WarField.HILL.get_center(), 1.6], ["wood", WarField.WOOD.get_center(), 1.6],
			["gate", Vector2(30, 0), 1.6], ["camp", Vector2(-34, 0), 1.6], ["mid", Vector2(8, 0), 1.6], ["play", Vector2(18, 0), 1.0]]):
		await _shoot(s[0], s[1], s[2])
	print("FIELD done")
