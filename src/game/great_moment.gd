class_name GreatMoment
extends Node
## Great moments (docs/superpowers/specs/2026-12-31-drama.md): when a great power strikes, when the bell first rings and at the last blow, black bars
## close, the camera moves in and time slows for a second and a half. Only a way of showing it: no rule reads it, and a scripted run never has one, since
## it slows the clock and moves the camera. The mission says when one may be (Mission.moment_allowed()); a key or a click ends it at once (cut()).
## Options: "Great moments" (Settings.great_moments); `-- --moments=off`.

enum Phase { NONE, IN, HOLD, OUT, LAST }

## A power is great from this much Might up (PowerBook.might() at level 1).
const MIGHT := 4
## Great to look at for less than that.
const SHOWS := ["dragon", "tornado"]
## How a sight is shown, where it is not as the others: `late`, game seconds after it landed; `lift`, px over its foot the camera looks; how much
## `nearer` the camera comes; how long it stays (`hold`) and the clock's share meanwhile (`slow`). The dragon rises a second after the ground
## breaks, for its RISE_TIME (dragonfire_parade.gd), and is as high as the picture.
const OF_SIGHT := {
	"dragon": {"late": 0.95, "lift": 92.0, "nearer": 1.06, "hold": 1.75, "slow": 0.6},
	"tornado": {"late": 0.3, "lift": 78.0, "nearer": 1.0},
	"tsunami": {"lift": 48.0, "nearer": 1.15},
	"serpent": {"lift": 64.0, "nearer": 1.1},
	"heavendoor": {"lift": 52.0, "nearer": 1.1},
	"shatter": {"late": 1.0, "hold": 1.3, "slow": 0.7},  # the ground opens slowly, from its first end
	"tempest": {"nearer": 1.0, "hold": 1.7, "slow": 0.85},  # long enough for two volleys, over as much of the town as before
	"cage": {"nearer": 1.0},
	"bell": {"lift": 82.0},
}
## What strikes along a line is looked at where it begins: this many ground units from its first end.
const BEGINS := 3.0
## Seconds between two (the last blow does not wait).
const APART := 45.0
## Real seconds: the camera moves in, stays, and goes back; a cut one goes back quickly.
const IN := 0.30
const HOLD := 0.95
const OUT := 0.45
const CUT := 0.12
## The clock's share while it lasts, how much nearer the camera comes, and how far of the way to the place it goes.
const SLOW := 0.35
const NEARER := 1.35
const NEAREST := 1.9
const TOWARD := 0.9
## How far past the picture's edge (a share of the picture) a place may lie.
const PAST := 0.4
## A bar's height, a share of the picture's.
const BAR := 0.115
## Seconds until the words on the bar are whole, and how far (a share of the picture's height) their line lies over its foot.
const WRITTEN := 1.4
const FOOT := 0.042
## The bars lie over the HUD (Battlefield.hud_layer, 6) and under the results and the menus (10).
const LAYER := 7
## The last place where something struck, fell or died counts as the last blow for so long (game seconds).
const FRESH := 4.0

var mission: Mission
var phase := Phase.NONE
## 0-1: how far the bars are closed and the camera is in.
var share := 0.0
var bars: CanvasLayer
## How the night ended, written on the lower bar at the last blow (say()).
var words := ""
var _line: Control
var _told := 0.0
var _rects: Array[ColorRect] = []
var _time := 0.0
var _wait := 0.0
var _struck := {}
var _rang := false
var _from := Vector2.ZERO
var _zoom := 1.0
var _to := Vector2.INF
var _lift := 0.0
var _nearer := NEARER
var _hold := HOLD
var _speed := 1.0
var _out := OUT
## A sight that comes later than it lands: its key, where, and the game seconds until then.
var _due := ""
var _due_at := Vector2.INF
var _due_in := 0.0
var _last_at := Vector2.INF
var _last_in := 0.0


static func on(args := OS.get_cmdline_user_args()) -> bool:
	return Settings.live_moments and not "--moments=off" in args and not "--flow-test" in args  # (FLOW times its endings, as it has no transitions)


func setup(m: Mission) -> GreatMoment:
	name = "GreatMoment"
	mission = m
	bars = CanvasLayer.new()
	bars.name = "Bars"
	bars.layer = LAYER
	for i in 2:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bars.add_child(r)
		_rects.append(r)
	_line = Control.new()
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line.draw.connect(_draw_words)
	bars.add_child(_line)
	bars.visible = false
	return self


## The sound's side: how far the town's beds and the music fall away while the bars are closed (dB), the held breath that leads in a sight that comes
## `late` (its own seconds until it breaks off), and the toll of the last blow.
const HUSH := -9.0
const BREATH := 2.0


func _sfx() -> Sfx:
	return mission.battlefield().ctx.sfx as Sfx if is_instance_valid(mission) and is_instance_valid(mission.battlefield()) and is_instance_valid(mission.battlefield().ctx.sfx) else null


## The beds and the music fall away by `db`, or come back (0).
func _hush(db: float) -> void:
	var sfx := _sfx()
	if sfx != null:
		sfx.hush_db = db


## Listens to the town (again after a new act: only what is not yet heard is added).
func listen(crowd: Crowd, field: EnemyField, env: EnvironmentField) -> void:
	if not crowd.danger_landed.is_connected(_on_landed):
		crowd.danger_landed.connect(_on_landed)
	if crowd.bell != null and not crowd.bell.rung.is_connected(_on_bell):
		crowd.bell.rung.connect(_on_bell)
	if not field.enemy_killed.is_connected(_on_killed):
		field.enemy_killed.connect(_on_killed)
	if not env.structure_destroyed.is_connected(_on_fallen):
		env.structure_destroyed.connect(_on_fallen)


## The mission is left in the middle of one: the clock, and the sounds that follow it, run on as before.
func _exit_tree() -> void:
	if running() and is_instance_valid(mission) and is_instance_valid(mission.battlefield()):
		_clock_back()
	_hush(0.0)
	phase = Phase.NONE


func running() -> bool:
	return phase in [Phase.IN, Phase.HOLD]


static func is_great(key: String) -> bool:
	return PowerBook.might(key) >= MIGHT or key in SHOWS


func _on_landed(key: String, points: Array[Vector2], _radius: float) -> void:
	if points.is_empty():
		return
	var mid := Vector2.ZERO
	for p in points:
		mid += p / points.size()
	_note(mid)
	if not is_great(key) or _struck.has(key) or _due != "":
		return
	var late := float((OF_SIGHT.get(key, {}) as Dictionary).get("late", 0.0))
	var seen := points[0].move_toward(points[-1], BEGINS)
	if late > 0.0:
		_due = key
		_due_at = seen
		_due_in = late
		var sfx := _sfx()
		if sfx != null and on() and _wait <= late and near_view(seen):
			var breath: AudioStreamPlayer2D = sfx.play(&"drama_breath", seen)
			if breath != null and breath.is_inside_tree():
				breath.seek(maxf(BREATH - late, 0.0))  # (it breaks off as the sight begins)
	elif begin(seen, key):
		_struck[key] = true


func _on_bell() -> void:
	if not _rang:
		_rang = true
		begin(City.current().landmark(&"bell_tower").get_center(), "bell")


func _on_killed(who: DummyEnemy, _kind: StringName) -> void:
	if is_instance_valid(who):
		_note(who.ground_pos)


func _on_fallen(s: Structure, _kind: StringName) -> void:
	if is_instance_valid(s):
		_note(s.center())


func _note(at: Vector2) -> void:
	_last_at = at
	_last_in = FRESH


## Where the last blow fell, Vector2.INF when nothing has for a while.
func last_place() -> Vector2:
	return _last_at if _last_in > 0.0 else Vector2.INF


## One at the ground point `at`, shown as the `sight` is (OF_SIGHT); false when it may not be now.
func begin(at: Vector2, sight := "") -> bool:
	if phase != Phase.NONE or _wait > 0.0 or not on() or not is_instance_valid(mission) or not mission.moment_allowed() or not near_view(at):
		return false
	_open(at)
	var how: Dictionary = OF_SIGHT.get(sight, {})
	_lift = how.get("lift", 0.0)
	_nearer = how.get("nearer", NEARER)
	_hold = how.get("hold", HOLD)
	_hide(true)
	phase = Phase.IN
	_out = OUT
	_wait = APART
	var impact: Impact = mission.battlefield().ctx.impact
	_speed = impact.base_time_scale
	var slow := _speed * float(how.get("slow", SLOW))
	impact.set_base_time_scale(slow, Impact.heard_at(slow))
	_hush(HUSH)
	return true


## The last blow: the bars close and the camera goes to it (`at`; it stays where it is for Vector2.INF), and stay so until release(). The clock is the
## ending's own.
func last_blow(at: Vector2) -> void:
	if not on() or not is_instance_valid(mission) or mission.battlefield() == null:
		return
	if phase in [Phase.IN, Phase.HOLD]:
		_clock_back()
	_open(at if at != Vector2.INF and near_view(at) else Vector2.INF)
	_hide(true)
	phase = Phase.LAST
	_hush(HUSH)
	var sfx := _sfx()
	if sfx != null:
		sfx.play(&"drama_toll", at if at != Vector2.INF else Iso.screen_to_ground(mission.battlefield().camera.position))


## Writes `text` on the lower bar, slowly up, until the bars go.
func say(text: String) -> void:
	words = text
	_told = 0.0


## The bars go at once and the camera is left where it is (the results come, or another view takes over: `keep_bars`).
func release(keep_bars := false) -> void:
	_hush(0.0)
	if running():
		_clock_back()
	phase = Phase.NONE
	if not keep_bars:
		share = 0.0
		words = ""
		_hide(false)
		_draw_bars()


## The player does something: back to the game now.
func cut() -> void:
	if running():
		_clock_back()
		_hide(false)
		phase = Phase.OUT
		_out = CUT
		_time = 0.0


func _open(at: Vector2) -> void:
	var cam := mission.battlefield().camera
	_from = cam.position
	_zoom = cam.logical_zoom()
	_to = at
	_lift = 0.0
	_nearer = NEARER
	_time = 0.0


func _clock_back() -> void:
	_hush(0.0)
	mission.battlefield().ctx.impact.set_base_time_scale(_speed)


## Only the town is seen in a great moment: the HUD and its tags wait.
func _hide(on_now: bool) -> void:
	if not is_instance_valid(mission) or mission.battlefield() == null:
		return
	mission.battlefield().hud_layer.visible = not on_now and not mission.ui_hidden


## Whether the ground point `at` is in the picture or close to it.
func near_view(at: Vector2) -> bool:
	var bf := mission.battlefield()
	var size: Vector2 = bf.get_viewport().get_visible_rect().size / bf.camera.zoom.x
	return Rect2(bf.camera.position - size * 0.5, size).grow_individual(size.x * PAST, size.y * PAST, size.x * PAST, size.y * PAST).has_point(Iso.ground_to_screen(at))


func _process(delta: float) -> void:
	step(delta / maxf(Engine.time_scale, 0.001), delta)


## `real`: seconds on the wall; `game`: of the game's clock.
func step(real: float, game: float) -> void:
	_wait = maxf(_wait - real, 0.0)
	_last_in = maxf(_last_in - game, 0.0)
	if words != "" and _told < WRITTEN:
		_told += minf(real, 0.05)
		_line.queue_redraw()
	if _due != "":
		_due_in -= game
		if _due_in <= 0.0:
			if begin(_due_at, _due):
				_struck[_due] = true
			_due = ""
	if phase == Phase.NONE:
		return
	real = minf(real, 0.05)
	_time += real
	match phase:
		Phase.IN:
			share = minf(share + real / IN, 1.0)
			if share >= 1.0:
				phase = Phase.HOLD
				_time = 0.0
		Phase.HOLD:
			if _time >= _hold:
				_clock_back()
				phase = Phase.OUT
				_time = 0.0
		Phase.OUT:
			share = maxf(share - real / _out, 0.0)
		Phase.LAST:
			share = minf(share + real / IN, 1.0)
	_move()
	_draw_bars()
	if phase == Phase.OUT and share <= 0.0:
		phase = Phase.NONE
		_hide(false)


func _move() -> void:
	if _to == Vector2.INF:
		return
	var cam := mission.battlefield().camera
	var k := smoothstep(0.0, 1.0, share)
	var z := lerpf(_zoom, clampf(_zoom * _nearer, _zoom, maxf(NEAREST, _zoom)), k)
	cam.zoom_to(z)
	cam.position = mission.keep_view(_from.lerp(Iso.ground_to_screen(_to) - Vector2(0.0, _lift), TOWARD * k)).round() if k > 0.0 else _from


func _draw_words() -> void:
	if words == "":
		return
	var size := _line.size
	var wide := UiTheme.width_in(words, UiTheme.SIZE_BIG, size.x * 0.8)
	var ink := Color(UiTheme.COL_GOLD, smoothstep(0.35 * WRITTEN, WRITTEN, _told))
	UiTheme.text_in(_line, Vector2((size.x - wide) * 0.5, size.y * (1.0 - FOOT)).round(), words, size.x * 0.8, UiTheme.SIZE_BIG, ink)


func _draw_bars() -> void:
	bars.visible = share > 0.0
	if not bars.visible or not bars.is_inside_tree():
		return
	var size: Vector2 = bars.get_viewport().get_visible_rect().size
	var high := ceilf(size.y * BAR * smoothstep(0.0, 1.0, share))
	_rects[0].position = Vector2.ZERO
	_rects[0].size = Vector2(size.x, high)
	_rects[1].position = Vector2(0.0, size.y - high)
	_rects[1].size = Vector2(size.x, high)
