extends "res://tools/dev/people_apart.gd"
## Dev: how people look while they pass each other. Plays a night and, every frame, compares how each person on the screen is DRAWN moving
## with how he walks. Counting overlaps (people_apart.gd) does not see any of this: a crowd can be drawn well apart in every picture and still
## look, in motion, as if everybody shoved everybody.
##  - shoved: drawn sideways or backwards at more than 55% of his own walking speed, as if pushed (share of the time people walk)
##  - on the spot: his legs walk, but he is drawn moving at less than 40% of his speed (share of the time people walk)
##  - wobbles: times a walker is moved to one side and then back to the other, by more than 1.5 px each way, in a minute of walking
##  - shuffles: seconds in a minute that one who stands is drawn moving, and how many who stand are moved at all
##  - turned wrong: one who stands takes steps sideways or backwards to the way he faces (share of those steps)
## It then prints the overlaps too, so that one is not bought with the other.
## Usage: godot --headless --path . --fixed-fps 60 -s tools/dev/people_pass.gd -- --elbow-room --id=tax_collector --calm=30 --fright=12

const WINDOW := 6  # frames a speed is measured over: people are drawn on whole pixels

var _track := {}
var _walk_s := 0.0
var _stand_s := 0.0
var _shoved_s := 0.0
var _spot_s := 0.0
var _wobbles := 0
var _shuffle_s := 0.0
var _wrong_s := 0.0
var _seen_n := 0
var _close_n := 0
var _same_n := 0


func _look(m: Mission, what: String, seconds: float) -> void:
	_track.clear()
	_walk_s = 0.0
	_stand_s = 0.0
	_shoved_s = 0.0
	_spot_s = 0.0
	_wobbles = 0
	_shuffle_s = 0.0
	_wrong_s = 0.0
	_seen_n = 0
	_close_n = 0
	_same_n = 0
	var moved := {}
	var stood := {}
	for f in int(seconds * 60.0):
		await process_frame
		var people: Array = []
		for e: Variant in m._bf.ctx.field.alive():
			if is_instance_valid(e) and e is Person and e.is_alive() and e.visible and not e.inside and e._seen \
					and e.state == DummyEnemy.State.WANDER and e._down_left <= 0.0 and e._getup_left <= 0.0:
				people.append(e)
		for p: Person in people:
			_follow(p, f, moved, stood)
		if f % 30 == 0 and f >= 60:
			_overlaps(people)
	var walked := maxf(_walk_s, 0.001)
	print("PASS %s %s walking=%.0f s shoved=%.2f%% on_the_spot=%.2f%% wobbles=%.2f/min | standing=%.0f s shuffle=%.2f s/min moved=%d of %d turned_wrong=%.0f%% | same_spot=%.2f%% too_close=%.2f%%" % [
		m.mission_id, what, _walk_s, 100.0 * _shoved_s / walked, 100.0 * _spot_s / walked, _wobbles * 60.0 / walked, _stand_s,
		_shuffle_s * 60.0 / maxf(_stand_s, 0.001), moved.size(), stood.size(), 100.0 * _wrong_s / maxf(_shuffle_s, 0.001),
		100.0 * _same_n / maxi(_seen_n, 1), 100.0 * _close_n / maxi(_seen_n, 1)])


## Each entry: [frame, his last true places, his last drawn places, the hand he was last moved to, his step aside when that began].
func _follow(p: Person, f: int, moved: Dictionary, stood: Dictionary) -> void:
	var id := p.get_instance_id()
	var at := Iso.ground_to_screen(p.ground_pos)
	var drawn := at + p.elbow
	var t: Array = _track.get(id, [])
	if t.is_empty() or t[0] != f - 1 or t[1][-1].distance_to(at) > 12.0:
		_track[id] = [f, PackedVector2Array([at]), PackedVector2Array([drawn]), 0, p.elbow]
		return
	t[0] = f
	t[1].append(at)
	t[2].append(drawn)
	if t[1].size() <= WINDOW:
		return
	var span := WINDOW / 60.0
	var own: Vector2 = (at - t[1][-1 - WINDOW]) / span
	var seen: Vector2 = (drawn - t[2][-1 - WINDOW]) / span
	var slide := seen - own
	t[1] = t[1].slice(-WINDOW - 1)
	t[2] = t[2].slice(-WINDOW - 1)
	var dt := 1.0 / 60.0
	if own.length() > 6.0:
		_walk_s += dt
		if Iso.screen_to_ground(slide).length() > Iso.screen_to_ground(own).length() * 0.55:  # over the ground, which is seen at a slant
			_shoved_s += dt
		if seen.dot(own.normalized()) < own.length() * 0.4:
			_spot_s += dt
		# How far he has been moved to one side since he last turned.
		var side := (p.elbow - (t[4] as Vector2)).dot(own.normalized().orthogonal())
		if absf(side) > 1.5:
			var hand := 1 if side > 0.0 else -1
			if t[3] != 0 and hand != t[3]:
				_wobbles += 1
			t[3] = hand
			t[4] = p.elbow
	elif p._still_t >= ElbowRoom.STILL:
		_stand_s += dt
		stood[id] = true
		t[3] = 0
		t[4] = p.elbow
		if slide.length() > 2.0:
			_shuffle_s += dt
			moved[id] = true
			var code := p._sprite_pose_code() & 3
			var right := code == PeopleArt.Facing.SE or code == PeopleArt.Facing.NE
			var up := code == PeopleArt.Facing.NE or code == PeopleArt.Facing.NW
			if (absf(slide.x) > 3.0 and right != (slide.x > 0.0)) or (absf(slide.y) > 3.0 and up != (slide.y < 0.0)):
				_wrong_s += dt


func _overlaps(people: Array) -> void:
	var at := PackedVector2Array()
	for p: Person in people:
		at.append(p.foot_px())
	for i in at.size():
		var best := INF
		var same := false
		for j in at.size():
			if i != j and absf(at[i].x - at[j].x) < 16.0:
				var d := at[i] - at[j]
				best = minf(best, (d / BODY).length())
				same = same or d.length() < 2.0
		_seen_n += 1
		_close_n += int(best < 1.0)
		_same_n += int(same)
