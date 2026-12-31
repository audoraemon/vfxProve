class_name LightField
extends Node
## Dynamic effect lights in ground space. Effects' ground light pools register here automatically,
## so buildings and enemies can be lit by explosions, beams and void glow.

## Each light: {pos, radius, color, intensity, life, quad, getter}
var _lights: Array[Dictionary] = []
## The moving and fading lights (effects): every sample looks at all of them.
var _dynamic: Array[Dictionary] = []
## The static lights (torches, lamps) and the quad lights that never move (register_quad_at()) by the cells their radius
## reaches: a sample looks only at its own cell's.
## The town has dozens of torches and every person and building samples several times a second, so walking all
## of them for every sample was a measurable share of each frame.
var _cells := {}
## _lists_at()'s reused pair.
var _pair: Array = [null, null]
const CELL := 3.0
const _EMPTY: Array[Dictionary] = []
## World ambient 0..1 (1 = normal). Lowered while effects dim the scene; lit things multiply by it.
var ambient := 1.0
## How far an effect dims the whole picture (Impact.dim_level(), Battlefield hands it on): what `ambient` was lowered for, 0-1.
var dimmed := 0.0
## Colour of the world's own light, multiplied into everything lit (the town's warm evening, Town.EVENING).
## White by default, so the sandbox looks as it always has.
var tint := Color.WHITE
var _next_id := 1
var _time := 0.0
## mute(): the static lights with an id below this are the muted ones; -1 while nothing is muted.
var _mute_below := -1
## How many of the static lights are for show only (add_static).
var _shown := 0


## Follow a QuadFx light pool: intensity is read from its shader each frame; position from
## `center` or `getter` (Callable returning a ground Vector2) when the light moves.
func register_quad(quad: QuadFx, center: Vector2, radius: float, color: Color, getter := Callable()) -> void:
	var l := {"pos": center, "radius": radius, "color": color, "intensity": 0.0, "life": -1.0,
		"quad": quad, "getter": getter}
	_lights.append(l)
	_dynamic.append(l)


## A QuadFx light pool that stays where it is (a patch of burning ground): its intensity is read from its shader each
## frame as register_quad()'s, but it is kept in the cells its radius reaches, so a sample far from it never looks at it.
## It goes when its quad is freed.
func register_quad_at(quad: QuadFx, center: Vector2, radius: float, color: Color) -> void:
	var l := {"pos": center, "radius": radius, "color": color, "intensity": 0.0, "life": -1.0, "quad": quad,
		"getter": Callable(), "fixed": true, "cells": _bin(center, radius)}
	_lights.append(l)
	for key: Vector2i in l.cells:
		(_cells[key] as Array[Dictionary]).append(l)


## Short light that fades out linearly over `seconds`.
func pulse(center: Vector2, radius: float, color: Color, intensity: float, seconds: float) -> void:
	var l := {"pos": center, "radius": radius, "color": color, "intensity": intensity,
		"life": seconds, "start": intensity, "duration": seconds, "quad": null, "getter": Callable()}
	_lights.append(l)
	_dynamic.append(l)


## Persistent light (torches, braziers) with optional flicker 0..1. Returns an id for remove(). `shown`: a light that came with a picture and must not change what happens in the night (a wreck's
## fire): it lights as any other, but reaches() names it only to who asks for such lights.
func add_static(center: Vector2, radius: float, color: Color, intensity: float, flicker := 0.0, shown := false) -> int:
	var id := _next_id
	_next_id += 1
	var l := {"pos": center, "radius": radius, "color": color, "intensity": intensity, "base": intensity,
		"life": -1.0, "static": true, "id": id, "flicker": flicker, "quad": null, "getter": Callable()}
	if shown:
		l["shown"] = true
		_shown += 1
	_lights.append(l)
	for key in _bin(center, radius):
		(_cells[key] as Array[Dictionary]).append(l)
	return id


## The cells a light at `center` reaches (each cell's list made if new).
func _bin(center: Vector2, radius: float) -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	var c0 := _cell(center - Vector2(radius, radius))
	var c1 := _cell(center + Vector2(radius, radius))
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			var key := Vector2i(x, y)
			if not _cells.has(key):
				var list: Array[Dictionary] = []
				_cells[key] = list
			keys.append(key)
	return keys


## Take a fixed quad light out of its cells (its quad is gone).
func _unbin(l: Dictionary) -> void:
	for key: Vector2i in l.cells:
		var list: Array[Dictionary] = _cells.get(key, _EMPTY)
		for i in range(list.size() - 1, -1, -1):
			if is_same(list[i], l):
				list.remove_at(i)


## Every static light (torches, lamps) the field held when the muting began burns at `share` of the intensity it was made with (Veil:
## Evernight's lamps die street by street, a call a step; 1.0 gives them back as made and ends the muting). A light added after the
## muting began (Evernight's torches) is never touched by it.
func mute(share: float) -> void:
	if _mute_below < 0:
		_mute_below = _next_id
	for l in _lights:
		if not l.get("static", false) or int(l.id) >= _mute_below:
			continue
		if not l.has("made"):
			l["made"] = l.base
		var was: float = l.base
		l.base = float(l.made) * share
		l.intensity = l.base if was <= 0.0 else float(l.intensity) * l.base / was
	if share >= 1.0:
		_mute_below = -1


func remove(id: int) -> void:
	if _shown > 0:
		for l in _lights:
			if l.get("id", 0) == id and l.has("shown"):
				_shown -= 1
	_lights = _lights.filter(func(l): return l.get("id", 0) != id)
	for key in _cells:
		var list: Array[Dictionary] = _cells[key]
		for i in range(list.size() - 1, -1, -1):
			if list[i].get("id", 0) == id:
				list.remove_at(i)


func clear() -> void:
	_mute_below = -1
	_shown = 0
	_lights.clear()
	_dynamic.clear()
	_cells.clear()


func _cell(g: Vector2) -> Vector2i:
	return Vector2i(floori(g.x / CELL), floori(g.y / CELL))


## The static lights whose radius reaches the cell `g` is in.
func _static_near(g: Vector2) -> Array[Dictionary]:
	return _cells.get(_cell(g), _EMPTY)


## The moving lights and (with_static) the static ones in g's cell, in a list reused between calls (never kept by a
## caller).
func _lists_at(g: Vector2, with_static := true) -> Array:
	_pair[0] = _dynamic
	_pair[1] = _static_near(g) if with_static else _EMPTY
	return _pair


func _process(delta: float) -> void:
	_time += delta
	var keep: Array[Dictionary] = []
	var moving: Array[Dictionary] = []
	for l in _lights:
		if l.get("static", false):
			var f: float = l.flicker
			l.intensity = l.base * (1.0 - f * 0.25 + f * 0.25 * sin(_time * 13.0 + l.id * 1.7) * sin(_time * 7.3 + l.id))
		elif l.quad != null:
			if not is_instance_valid(l.quad):
				if l.get("fixed", false):
					_unbin(l)
				continue
			var v = l.quad.mat.get_shader_parameter("intensity")
			l.intensity = float(v) if v != null else 0.0
			if l.getter.is_valid():
				l.pos = l.getter.call()
		else:
			l.life -= delta
			if l.life <= 0.0:
				continue
			l.intensity = l.start * l.life / l.duration
		keep.append(l)
		if not l.get("static", false) and not l.get("fixed", false):
			moving.append(l)
	_lights = keep
	_dynamic = moving


## Summed light color at a ground point (quadratic falloff to zero at each light's radius). with_static false leaves
## out the torches and lamps (the DAY look's unlit lamps).
## steady takes each static light at its base intensity, without its flicker (the NIGHT look's buildings: the flicker
## blinked on their roofs).
func sample(g: Vector2, with_static := true, steady := false) -> Color:
	var r := 0.0
	var gr := 0.0
	var b := 0.0
	# The moving lights, then the static ones in g's cell, as two plain loops: every person asks several times a
	# second, and building a list of the two lists for each call was a measurable share of that.
	for l in _dynamic:
		var w := _weight(l, g)
		if w > 0.0:
			r += l.color.r * w
			gr += l.color.g * w
			b += l.color.b * w
	for l in _static_near(g) if with_static else _EMPTY:
		var w := _weight(l, g, steady)
		if w > 0.0:
			r += l.color.r * w
			gr += l.color.g * w
			b += l.color.b * w
	return Color(r, gr, b, 1.0)


## Whether the light of anything that burns reaches into `box` (a body of men asks once, and samples for each of them only then). `shown`: whether one that is for show only does (add_static).
func reaches(box: Rect2, shown := false) -> bool:
	if shown and _shown == 0:
		return false
	for l in _dynamic:
		if not shown and _touches(l, box):
			return true
	var c0 := _cell(box.position)
	var c1 := _cell(box.end)
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			for l: Dictionary in _cells.get(Vector2i(x, y), _EMPTY):
				if l.has("shown") == shown and _touches(l, box):
					return true
	return false


static func _touches(l: Dictionary, box: Rect2) -> bool:
	var at: Vector2 = l.pos
	return float(l.intensity) > 0.0 and at.distance_squared_to(at.clamp(box.position, box.end)) < float(l.radius) * float(l.radius)


## Weighted ground direction from `g` toward the lights (not normalized; length ~ strength).
func sample_dir(g: Vector2, with_static := true, steady := false) -> Vector2:
	var dir := Vector2.ZERO
	for list: Array[Dictionary] in _lists_at(g, with_static):
		for l in list:
			var w := _weight(l, g, steady)
			if w > 0.0:
				var to: Vector2 = l.pos - g
				dir += (to.normalized() if to.length() > 0.01 else Vector2.ZERO) * w
	return dir


## Quantized light color and direction at `g` folded into one int: equal values shade a Structure
## identically. One pass over the lights and no allocation, because every building asks every frame.
func sample_signature(g: Vector2, color_steps: float, dir_steps: float, with_static := true, steady := false) -> int:
	var r := 0.0
	var gr := 0.0
	var b := 0.0
	var dir := Vector2.ZERO
	for list: Array[Dictionary] in _lists_at(g, with_static):
		for l in list:
			var intensity: float = l.base if steady and l.get("static", false) else l.intensity
			if intensity <= 0.0:
				continue
			var to: Vector2 = l.pos - g
			var radius: float = l.radius
			var d2 := to.length_squared()
			if d2 >= radius * radius:
				continue
			var dist := sqrt(d2)
			var w := pow(1.0 - dist / radius, 1.4) * intensity
			var col: Color = l.color
			r += col.r * w
			gr += col.g * w
			b += col.b * w
			if dist > 0.01:
				dir += (to / dist) * w
	var sig := int(r * color_steps)
	sig = sig * 1021 + int(gr * color_steps)
	sig = sig * 1021 + int(b * color_steps)
	sig = sig * 1021 + int(dir.x * dir_steps)
	return sig * 1021 + int(dir.y * dir_steps)


func _weight(l: Dictionary, g: Vector2, steady := false) -> float:
	var intensity: float = l.base if steady and l.get("static", false) else l.intensity
	if intensity <= 0.0:
		return 0.0
	var radius: float = l.radius
	# Compare squared distances first: most lights are out of range, and this skips their sqrt and pow.
	var d2 := g.distance_squared_to(l.pos)
	if d2 >= radius * radius:
		return 0.0
	return pow(1.0 - sqrt(d2) / radius, 1.4) * intensity
