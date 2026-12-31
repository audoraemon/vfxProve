class_name WarEngineArt
extends RefCounted
## The siege engines' pictures (battle visuals, round 1): assets/pixellab/war/engines, drawn by tools/dev/engines/build.py. engines.json tells for each engine and side ("se", "sw") where in its sheet
## the still base lies, the wheels at each step of half a turn, the moving part (the ram's log, the catapult's arm, the tower's bridge) at each place it takes, the 6 frames of its wreck, its shadow, and
## where on it things are: points, the places of its crew, where arrows stick and fires burn. All in px from the engine's foot, its ground point. Drawing only.
## `--engines=old` shows the engines as they were (WarParts).

const DIR := "res://assets/pixellab/war/engines/"
## How far each engine's wheels are from its middle line, in units (ram.py, catapult.py, tower.py).
const GAUGE := {"ram": 0.267, "catapult": 0.298, "tower": 0.595}

static var _on := not "--engines=old" in OS.get_cmdline_user_args()
static var _table := {}
static var _read := false


static func on() -> bool:
	return _on and WarParts.enabled()


## A test's switch.
static func set_on(yes: bool) -> void:
	_on = yes


static func table() -> Dictionary:
	if not _read:
		_read = true
		if FileAccess.file_exists(DIR + "engines.json"):
			var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "engines.json"))
			if got is Dictionary:
				_table = got
	return _table


## The engine's table for `side`, its sheet as `tex` in it; {} when the old engines are drawn.
static func engine(name: String, side: String) -> Dictionary:
	if not on() or not table().has(name):
		return {}
	var e: Dictionary = _table[name][side]
	if not e.has("tex"):
		e["tex"] = load(DIR + String(e.png))
	return e


static func has(name: String) -> bool:
	return on() and table().has(name)


## The field works' table (WarWorkRow), its sheet as `tex` in it; {} when the old ones are drawn.
static func works() -> Dictionary:
	if not has("works"):
		return {}
	var e: Dictionary = _table.works
	if not e.has("tex"):
		e["tex"] = load(DIR + String(e.png))
	return e


## The flames' table (WarEngineBody.paint_fire), as works().
static func flames() -> Dictionary:
	if not has("flames"):
		return {}
	var e: Dictionary = _table.flames
	if not e.has("tex"):
		e["tex"] = load(DIR + String(e.png))
	return e


static func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


## The named point of the engine (INF: it has none of that name).
static func point(name: String, side: String, key: String) -> Vector2:
	var e := engine(name, side)
	return _v(e.points[key]) if not e.is_empty() and e.points.has(key) else Vector2.INF


## Where the `k`th man of `kind` (&"push", &"haul", &"load", &"help", &"top") stands; INF when there is none. More men than places go round them again.
static func crew_px(name: String, side: String, kind: StringName, k: int) -> Vector2:
	var e := engine(name, side)
	if e.is_empty() or not e.crew.has(String(kind)):
		return Vector2.INF
	var list: Array = e.crew[String(kind)]
	return _v(list[posmod(k, list.size())])


static func crew_count(name: String, side: String, kind: StringName) -> int:
	var e := engine(name, side)
	return (e.crew[String(kind)] as Array).size() if not e.is_empty() and e.crew.has(String(kind)) else 0


## How high over its foot its roof is (px).
static func height(name: String) -> float:
	return -point(name, "se", "roof").y + 6.0 if has(name) else 0.0


static func wheel_steps() -> int:
	return int(table().wheel_steps)


## The step its wheels show after `rolled` px: they look the same after half a turn.
static func wheel(name: String, rolled: float) -> int:
	return WarRig.wheel_frame(rolled, float(table().wheel_half_turn_px[name]) / TAU, wheel_steps())


## The picture of the ram's log swung `degrees` (0: at rest, below 0: drawn back).
static func swing(degrees: float) -> int:
	return _nearest(table().swings, degrees)


## The picture of the catapult's arm wound down `angle` degrees, with the stone in its cup or without.
static func arm(angle: float, loaded: bool) -> int:
	var best := 0
	var off := INF
	var arms: Array = table().arms
	for i in arms.size():
		if (int(arms[i][1]) == 1) == loaded and absf(float(arms[i][0]) - angle) < off:
			off = absf(float(arms[i][0]) - angle)
			best = i
	return best


## The middle of the stone in the catapult's cup, the arm wound down `angle` degrees.
static func cup(side: String, angle: float) -> Vector2:
	var e := engine("catapult", side)
	return _v(e.cups[arm(angle, false)]) if not e.is_empty() else Vector2.INF


static func _nearest(list: Array, x: float) -> int:
	var best := 0
	for i in list.size():
		if absf(float(list[i]) - x) < absf(float(list[best]) - x):
			best = i
	return best


## The loose stone: {tex, rect, pivot} as WarParts.stone() ({} with the old engines).
static func stone(side := "se") -> Dictionary:
	var e := engine("catapult", side)
	if e.is_empty():
		return {}
	var f: Array = e.frames.stone[0]
	return {"tex": e.tex, "rect": Rect2(f[0], f[1], f[2], f[3]), "pivot": Vector2(floorf(float(f[2]) * 0.5), floorf(float(f[3]) * 0.5))}


## Draws the columns `x0` to `x1` (px from the foot) of the engine `e` on `ci`, its foot where `at` puts it. `pose`: {wheel, part, wreck (a frame of the wreck instead, from 0; -1: none)}.
static func draw(ci: CanvasItem, e: Dictionary, pose: Dictionary, at: Transform2D, x0 := -4096.0, x1 := 4096.0) -> void:
	ci.draw_set_transform_matrix(at)
	var f: Dictionary = e.frames
	if int(pose.get("wreck", -1)) >= 0:
		_piece(ci, e.tex, f.wreck[int(pose.wreck)], x0, x1)
	else:
		_piece(ci, e.tex, f.base[0], x0, x1)
		_piece(ci, e.tex, f.wheels[int(pose.wheel)], x0, x1)
		_piece(ci, e.tex, f.part[int(pose.part)], x0, x1)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _piece(ci: CanvasItem, tex: Texture2D, f: Array, x0: float, x1: float) -> void:
	var a := maxf(float(f[4]), x0)
	var b := minf(float(f[4]) + float(f[2]), x1)
	if b > a:
		var size := Vector2(b - a, f[3])
		ci.draw_texture_rect_region(tex, Rect2(Vector2(a, f[5]), size), Rect2(Vector2(float(f[0]) + a - float(f[4]), f[1]), size), Color.WHITE, false, false)
