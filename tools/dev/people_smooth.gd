extends "res://tools/dev/people_pass.gd"
## Dev: how smoothly people walk on the screen, as the player sees it. For everyone who walks, over every half second: how far each frame's step
## (in pixels of the screen) is from the even one that would have brought him as far; as a share of that even step. 0 is as smooth as a film
## can be. Also "hitches": he goes, stands for 4 to 12 frames, and goes on; and "about": he turns his face and turns it back in half a second.
## Usage: godot --headless --path . --fixed-fps 60 -s tools/dev/people_smooth.gd -- --elbow-room [--smooth-walk] [--id=tax_collector] [--zoom=1]

const SPAN := 30

var _trail := {}
var _uneven := 0.0
var _spans := 0
var _worst := 0
var _faces := {}
var _hitches := 0
var _about := 0
var _walked := 0.0
var _turned := 0.0
var _beside := 0.0


func _overlaps(_people: Array) -> void:
	pass


func _follow(p: Person, f: int, m: Dictionary, s: Dictionary) -> void:
	super(p, f, m, s)
	var id := p.get_instance_id()
	if p._still_t > 0.25 or not p._seen:
		_trail.erase(id)
		_faces.erase(id)
		return
	_walked += 1.0 / 60.0
	_beside += p._lead.length() / 60.0
	var trail: PackedVector2Array = _trail.get(id, PackedVector2Array())
	trail.append((p.position + p._draw_origin - p.draw_shift) * DummyEnemy.screen_px)
	if trail.size() > SPAN:
		var even := (trail[SPAN] - trail[0]) / SPAN
		if even.length() > 0.2:
			var off := 0.0
			for i in SPAN:
				off += (trail[i + 1] - trail[i] - even).length()
			_uneven += off / SPAN / even.length()
			_spans += 1
			_turned += absf((trail[SPAN / 2] - trail[0]).angle_to(trail[SPAN] - trail[SPAN / 2]))
			_worst += int(off / SPAN / even.length() > 1.0)
		trail = PackedVector2Array([trail[SPAN]])
	_trail[id] = trail
	var face := p._sprite_pose_code() & 3
	var was: Array = _faces.get(id, [face, -99, Vector2.INF, 0, 0])
	if face != was[0]:
		_about += int(f - was[1] <= 30)
		was[0] = face
		was[1] = f
	var at := (p.position + p._draw_origin - p.draw_shift) * DummyEnemy.screen_px
	if at.distance_to(was[2]) < 0.1:
		was[3] += 1
	else:
		_hitches += int(was[3] >= 4 and was[3] <= 12 and was[4] > 10)
		was[4] = was[4] + 1 if was[3] <= 12 else 0
		was[3] = 0
		was[2] = at
	_faces[id] = was


func _look(m: Mission, what: String, seconds: float) -> void:
	m._bf.camera.zoom_to(float(_arg("--zoom", "1")))
	Person.straight_off = not "--turn-back" in OS.get_cmdline_user_args()
	Person.EASE = float(_arg("--ease", str(Person.EASE)))
	Person.PULL = float(_arg("--pull", str(Person.PULL)))
	Person.MOST_LEAD = float(_arg("--most", str(Person.MOST_LEAD)))
	Person.FACE_EDGE = float(_arg("--edge", str(Person.FACE_EDGE)))
	_uneven = 0.0
	_spans = 0
	_worst = 0
	_hitches = 0
	_about = 0
	_walked = 0.0
	_turned = 0.0
	_beside = 0.0
	await super(m, what, seconds)
	print("SMOOTH %s: uneven %.0f%% of a step (%d spans, %.0f%% of them worse than a whole step), hitches %.1f and about-turns %.1f a minute, %.0f degrees turned a second, %.1f px beside himself, %.2f screen px" % [
		what, 100.0 * _uneven / maxi(_spans, 1), _spans, 100.0 * _worst / maxi(_spans, 1), _hitches * 60.0 / _walked, _about * 60.0 / _walked, rad_to_deg(_turned) / maxf(_spans * 0.5, 1.0), _beside / _walked, DummyEnemy.screen_px])
