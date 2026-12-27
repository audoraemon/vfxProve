extends RefCounted
## Dev-only frame timers for the bench (capital plan, Task 13): `--bench --bench-prof` times each system's share of a
## frame (the people, the crowd's own step and its gates, the structures, the fire and smoke, the floor and decor) and
## Battlefield.bench() prints them as ms a frame. Off -- every other run, and a plain --bench -- each hook is one static
## bool test. Preloaded where used (no class_name, so the global class cache is untouched).

static var on := false
static var _usec := {}
static var _count := {}


## Start timing: the clock now, or 0 when off.
static func begin() -> int:
	return Time.get_ticks_usec() if on else 0


## Add the time since `since` (from begin()) to `key`.
static func add(key: StringName, since: int) -> void:
	if on:
		_usec[key] = int(_usec.get(key, 0)) + Time.get_ticks_usec() - since


## Count `n` of `key` (people stepped, structures processed).
static func count(key: StringName, n := 1) -> void:
	if on:
		_count[key] = int(_count.get(key, 0)) + n


static func reset() -> void:
	_usec.clear()
	_count.clear()


## Every timer as ms a frame and every count as a number a frame, over `frames`, keys sorted.
static func report(frames: int) -> String:
	var parts: PackedStringArray = []
	var keys := _usec.keys()
	keys.sort()
	for k in keys:
		parts.append("%s=%.2fms" % [k, float(_usec[k]) / 1000.0 / maxf(frames, 1)])
	keys = _count.keys()
	keys.sort()
	for k in keys:
		parts.append("%s=%.1f" % [k, float(_count[k]) / maxf(frames, 1)])
	return " ".join(parts)


# --- throwaway: one row a battle step (Task 11) ---
static var _rows := []
static var _last := 0
static var _done := false
static var _hash := 0
static var _n := 0
static var _lines: PackedStringArray = []


## A count, kept beside the times as thousands (the tables show it as a number a frame).
static func tally(key: StringName, n: int) -> void:
	if on:
		_usec[key] = int(_usec.get(key, 0)) + n * 1000


static var _drawn := {}
static var last_moved := 0


## Of the men a layer (no company's: those are drawn by their strips) draws now, how many it did not draw so the last time: another place about it, another facing or way of going, or another frame of the clip.
static func moved(l: Variant) -> int:
	last_moved = -1
	if not l._strips.is_empty():
		return 0
	var id: int = l.get_instance_id()
	var was: Dictionary = _drawn.get(id, {})
	var now := {}
	var n := 0
	var faces: Variant = l.get("_faces")
	for i: int in l._order:
		var how := [l._rel[i], l._gait[i], faces[i] if faces != null else 0, l._anim, l._face_idx, l._base_frame]
		now[i] = how
		n += 0 if was.get(i) == how else 1
	_drawn[id] = now
	last_moved = n
	return n


static func frame(d: Variant) -> void:
	var now := Time.get_ticks_usec()
	if _done:
		return
	if _last > 0:
		_rows.append([d.elapsed, now - _last, _usec])
	_usec = {}
	on = true
	var c0 := Time.get_ticks_usec()
	var x := 7
	for i in 1500:
		x = (x * 31 + i) & 65535
	_usec[&"cal"] = float(Time.get_ticks_usec() - c0)
	_n += 1
	if _n % 60 == 0:
		_check(d)
	var end := OS.get_environment("T11_END").to_float()
	if (end > 0.0 and d.elapsed >= end) or d.phase != 0:
		_write(d)
	_last = Time.get_ticks_usec()


static func _check(d: Variant) -> void:
	for list: Array in [d.halcyon, d.ours]:
		for sq: Variant in list:
			_hash = hash([_hash, sq.lead(), sq.facing, sq.alive_count()])
			for p: Variant in sq.members():
				_hash = hash([_hash, p.ground_pos, p.health])
			if sq.ranks != null:
				_hash = hash([_hash, sq.ranks.pos, sq.ranks.hp, sq.ranks.slot, sq.ranks.state])
	_lines.append("H %.2f %d" % [d.elapsed, _hash])


static func _write(d: Variant) -> void:
	_done = true
	on = false
	var keys := {}
	for r: Array in _rows:
		for k: Variant in r[2]:
			keys[k] = true
	var names := keys.keys()
	names.sort()
	var f := FileAccess.open(OS.get_environment("T11_OUT"), FileAccess.WRITE)
	f.store_line("t,frame," + ",".join(PackedStringArray(names)))
	for r: Array in _rows:
		if r[0] < 55.0:
			continue
		var c: PackedStringArray = ["%.4f" % r[0], str(r[1])]
		for k: Variant in names:
			c.append(str(int(r[2].get(k, 0))))
		f.store_line(",".join(c))
	for l in _lines:
		f.store_line(l)
	f.store_line("END phase=%d reason=%s t=%.2f" % [d.phase, d._reason, d.elapsed])
	f.close()
	OS.kill(OS.get_process_id())
