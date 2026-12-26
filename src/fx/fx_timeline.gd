class_name FxTimeline
extends Node2D
const BPX14 := preload("res://src/core/bench_prof.gd")
## Base for staged effects. Subclasses schedule callbacks with at() in _build().

var ctx: FxContext
## Cast point in ground units.
var origin := Vector2.ZERO
var extra := {}
var t := 0.0
var duration := 5.0
## Seconds a cast of this effect keeps the other slots locked ("one power at a time"); -1 = its whole duration. A
## power that lingers (a wisp, a thorn wall) locks only while it is cast (v0.06).
var busy := -1.0
var finished := false

## How this effect is heard (LevelSound): [level, main cue, weight cue], set in cast().
var _heard: Array = [1, &"", &""]
var _events: Array = []
var _tracked: Array[Node] = []
var _stand: Node2D


static func cast(script: GDScript, c: FxContext, at_ground: Vector2, extra_data := {}) -> FxTimeline:
	var fx: FxTimeline = script.new()
	fx.ctx = c
	fx.origin = at_ground
	fx.extra = extra_data
	var key := LevelSound.key_of(script)
	if key != "" and PowerBook.has_levels(key):
		fx._heard = [int(extra_data.get("level", 1))] + LevelSound.main_and_weight(key)
	c.overhead.add_child(fx)
	var was := c.hearing()
	c.hear(fx._heard)
	fx._build()
	c.hear(was)
	return fx


## Virtual: schedule stages.
func _build() -> void:
	pass


## Virtual: per-frame work after events fire.
func _fx_process(_delta: float) -> void:
	pass


func at(time: float, fn: Callable) -> void:
	var i := _events.bsearch_custom(time, func(e, v): return e[0] <= v)
	_events.insert(i, [time, fn])


func track(node: Node, parent: Node) -> Node:
	parent.add_child(node)
	_tracked.append(node)
	return node


## Y-sorted layer above the world for effect pieces that stand on the ground (spikes, flames, rubble, titans): no
## building or castle wall ever covers them, and they still sort among themselves. Made on first use.
func stand_layer() -> Node2D:
	if _stand == null or not is_instance_valid(_stand):
		_stand = Node2D.new()
		_stand.y_sort_enabled = true
		track(_stand, ctx.overhead_back)
	return _stand


## Piecewise-linear lookup over [time, value] keys at `time` (defaults to the effect clock).
func curve(keys: Array, time := -1.0) -> float:
	var x := t if time < 0.0 else time
	if x <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if x <= keys[i][0]:
			var k: float = (x - keys[i - 1][0]) / (keys[i][0] - keys[i - 1][0])
			return lerpf(keys[i - 1][1], keys[i][1], k)
	return keys[-1][1]


func ground_screen(g: Vector2) -> Vector2:
	return Iso.ground_to_screen(g)


func _process(delta: float) -> void:
	var t__ := BPX14.begin()
	_process__raw(delta)
	BPX14.add(&"p:fx_timeline", t__)


func _process__raw(delta: float) -> void:
	if finished:
		return
	t += delta
	var was: Array = ctx.hearing() if ctx != null else []
	if ctx != null:
		ctx.hear(_heard)
	while not _events.is_empty() and _events[0][0] <= t:
		var ev: Array = _events.pop_front()
		ev[1].call()
	_fx_process(delta)
	if ctx != null:
		ctx.hear(was)
	if t >= duration:
		_finish()


func _finish() -> void:
	finished = true
	_free_tracked()
	queue_free()


## Cut the effect short now (v0.09: an act of the night ends with it still playing). Its remaining events never fire.
## Virtual for an effect that leaves something in the world beyond its own nodes (Thornwall's brambles).
func end_now() -> void:
	if not finished:
		_finish()


func _exit_tree() -> void:
	# Parents may be mid-teardown here, so never free immediately.
	_free_tracked(true)


func _free_tracked(deferred := false) -> void:
	for n in _tracked:
		if not is_instance_valid(n):
			continue
		if deferred or n.is_inside_tree():
			n.queue_free()
		else:
			n.free()
	_tracked.clear()
