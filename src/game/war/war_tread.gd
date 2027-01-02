class_name WarTread
extends Node
## What feet leave on the War Field (docs/superpowers/specs/2026-12-30-kak-army-marks-the-land-design.md): a small picture of the field, SPOT ground units
## a texel, that says how much each spot was trodden in this battle. The ground's shader (war_tread.gdshader) reads it and wears the grass down to
## earth and mud and lays the wheat flat. Every man is counted once in ROUND seconds, a few squads each frame: a fighter by himself, a rank by his
## place as it was last drawn. It only looks: nothing of the battle is asked to change, no random number is drawn, and a headless run counts nothing.

const SPOT := 0.25
const ROUND := 0.5
## The picture reaches this far past the map; its rim is never trodden, so no mark is smeared out over the country.
const RIM := 2.0
## What one passing adds to a spot (of 255): a man, a horse. And what a man adds who stands and fights, each time he is counted.
const FOOT := 7
const HORSE := 18
const BLOWS := 4
## Who stands further than this from where he was last counted was carried there: he left no marks on the way.
const CARRIED := 3.0
## The picture goes to the graphics card this often (seconds), if anything changed.
const SHOW := 0.25

var _worn := PackedByteArray()
var _wide := 0
var _deep := 0
var _tex: ImageTexture
var _changed := false
var _since := 0.0
var _director: WeakRef
## Told of every man who walks or fights: the dust, the clods and the water he throws up.
var dust: WarDust
## Told of every squad as it is counted: the dust bank and the steel of a host on its way.
var arrival: WarArrival
## Whose turn it is, and the share of a squad's turn left over from the last frame.
var _turn := 0
var _due := 0.0
## Where everyone was when last counted: a fighter's instance id -> Vector2, a squad's ranks' instance id -> their places.
var _men := {}
var _ranks := {}


static func area() -> Rect2:
	return WarField.MAP.grow(RIM)


func _init() -> void:
	name = "WarTread"
	_wide = roundi(area().size.x / SPOT)
	_deep = roundi(area().size.y / SPOT)
	_worn.resize(_wide * _deep)


func watch(d: CrusadeDirector) -> WarTread:
	_director = weakref(d)
	return self


## Whose men these are.
func director() -> CrusadeDirector:
	return _director.get_ref() if _director != null else null


## The picture for the ground's shader.
func texture() -> ImageTexture:
	if _tex == null:
		_tex = ImageTexture.create_from_image(Image.create_from_data(_wide, _deep, false, Image.FORMAT_R8, _worn))
	return _tex


## How trodden the ground is at `g`: 0 to 1.
func at(g: Vector2) -> float:
	var i := _spot(g)
	return float(_worn[i]) / 255.0 if i >= 0 else 0.0


## Someone went from `from` to `to`: every spot on his way is trodden once.
func walk(from: Vector2, to: Vector2, weight: int) -> void:
	var n := maxi(ceili(from.distance_to(to) / SPOT), 1)
	var last := -1
	for k in n:
		var i := _spot(from.lerp(to, float(k + 1) / float(n)))
		if i >= 0 and i != last:
			_worn[i] = mini(_worn[i] + weight, 255)
			last = i
	_changed = true


func _spot(g: Vector2) -> int:
	if not WarField.MAP.has_point(g):
		return -1
	var o := area().position
	return floori((g.y - o.y) / SPOT) * _wide + floori((g.x - o.x) / SPOT)


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	step(delta)
	_since += delta
	if _changed and _since >= SHOW and _tex != null:
		_since = 0.0
		_changed = false
		_tex.update(Image.create_from_data(_wide, _deep, false, Image.FORMAT_R8, _worn))


## Counts the squads whose turn it is, so that everyone's comes once in ROUND seconds.
func step(delta: float) -> void:
	var d := director()
	if d == null:
		return
	var hosts := d.halcyon.size()
	var n := hosts + d.ours.size()
	if n == 0:
		return
	_due = minf(_due + delta / ROUND * float(n), float(n))
	while _due >= 1.0:
		_due -= 1.0
		_turn = (_turn + 1) % n
		count(d.halcyon[_turn] if _turn < hosts else d.ours[_turn - hosts])


## Everyone in `sq` has trodden the ground from where he was last counted to where he stands.
func count(sq: WarSquad) -> void:
	if sq.offstage:
		return
	if is_instance_valid(arrival):
		arrival.passed(sq)
	var weight := HORSE if sq.mounted() else FOOT
	for p: Variant in sq.roster():
		if not is_instance_valid(p) or not p.is_alive():
			continue
		var id: int = p.get_instance_id()
		var now: Vector2 = p.ground_pos
		_go(_men.get(id, now), now, weight, p.mind == Person.Mind.FIGHT)
		_men[id] = now
	if sq.ranks == null:
		return
	var r := sq.ranks
	var places := r.pos  # (as they were last drawn: refresh() is the battle's to call)
	var was: PackedVector2Array = _ranks.get(r.get_instance_id(), places)
	if was.size() == places.size():
		var front := sq.fighting_front()
		var blows := front >= 0 and sq.fighting() > 0
		for i in places.size():
			if r.shown(i):
				_go(was[i], places[i], weight, blows and sq.rank_fights(i, front))
	_ranks[r.get_instance_id()] = places.duplicate()


func _go(was: Vector2, now: Vector2, weight: int, fights: bool) -> void:
	var way := was.distance_squared_to(now)
	if way > CARRIED * CARRIED:
		return
	if is_instance_valid(dust) and WarLand.wet(now):
		dust.splash(now, way > 0.0025)
	elif way > 0.0025:
		walk(was, now, weight)
		if is_instance_valid(dust):
			dust.walked(now, now - was, weight == HORSE, at(now))
	elif fights:
		walk(now, now, BLOWS)
		if is_instance_valid(dust):
			dust.fought(now, at(now))
