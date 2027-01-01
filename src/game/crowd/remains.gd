class_name Remains
extends Node2D
## The town's whole dead (Death authority, spec §4). A death that leaves the body whole is written down here as a value
## copy -- where, when, who, what killed them -- so the body stays usable for LIFE seconds (its soul for SOUL) after the
## Person node has freed. Death's powers pick a remain, raise it or move it. Always on in a mission (Rules turns it on for every
## loadout: a beat pair finds bodies everywhere); with the ledger off (a test, the sandbox) nothing is recorded, stepped or drawn.

## How long a body can be used, and how long its soul is still near.
const LIFE := 45.0
const SOUL := 15.0
## At most this many remains are kept; past it the oldest lapses first.
const MAX := 60
## A click takes the nearest remain within this.
const PICK_R := 1.0
## Only a death that leaves the body whole is recorded: Death's own quiet kills (the Walking Corpse's grave kill among them),
## the mob's and a fight's, and Decree's (choked, struck by the Sealed Verdict, killed by the bond, crushed by the Closing Cage
## or Erasing Distance's fold), and the withering's (R36), and the Veil's Dreamless (the sleeper found dead). A blast, a fire, the
## pit, a door of stars or the Veil's silent takes (Crowd.SILENT_KINDS) leave nothing to raise.
const BODY_KINDS: Array[StringName] = [&"deathmark", &"plague", &"mob", &"frenzy", &"pale", &"shadow", &"grave", &"choke",
	&"verdict", &"bound", &"crushed", &"wither", &"dreamless"]
## The powers that need the ledger on (Pale Reign: its dead rise as servants; The Gate Below: its withered leave a body,
## ready to rise, R36).
const WANTED_BY: Array[String] = ["raise", "walker", "gravetide", "pale", "gatebelow"]


## One body: values only. `body` is a WeakRef to the dead Person, used for one thing -- hiding that node when the remain is
## taken (a risen body leaves no corpse behind) -- and it never keeps the node alive: once the node frees it resolves null.
class Remain:
	var pos := Vector2.ZERO
	var born := 0.0
	var role := 0
	var soldier := false
	var kind: StringName = &""
	## The look it lies in. Its owner may rewrite it (Borrowed Life: the walker lies down as its last victim).
	var design := ""
	var facing := 0
	var sick := false
	var hidden := false
	## Whether the town heard of the death (a kill that reached the alarm, not a hushed or veiled one): a body found later adds the
	## alarm it never gave only when this is false (soldier duties).
	var counted := false
	## Whether a beat pair has reported it (a body is reported once, however often it is dropped and found).
	var reported := false
	var body: WeakRef


var enabled := false
## The ledger is never switched off (Rules sets it for every loadout): a Death power that lit it for itself puts it back only when
## this is false.
var always := false

var _field: EnemyField
var _list: Array[Remain] = []
var _clock := 0.0
var _shown := 0


func setup(field: EnemyField) -> Remains:
	_field = field
	Moonlit.wear(self)
	field.enemy_killed.connect(_on_killed)
	return self


## True if any of the loadout's keys is a power that raises or moves bodies.
static func wants(keys: Array) -> bool:
	for k in keys:
		if WANTED_BY.has(String(k)):
			return true
	return false


func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	if not enabled or not BODY_KINDS.has(kind):
		return
	var p := e as Person
	if p == null:
		return
	var r := Remain.new()
	r.pos = p.ground_pos
	r.born = _clock
	r.role = p.profile.role if p.profile != null else 0
	r.soldier = p.soldier
	r.kind = kind
	r.design = p._design()
	r.facing = p.remain_facing()
	r.sick = p.sick_left > 0.0
	r.body = weakref(p)
	_list.append(r)
	if _list.size() > MAX:
		_list.erase(_oldest())
	_dirty()


## A body written down by value alone (no Person: a rank of the Great Host that fell): where, in what design, which way it faced (a PeopleArt facing), what it was. The ledger being off, nothing is written (null).
## Like any remain it lies drawn there for LIFE seconds and counts toward MAX.
func add_value(pos: Vector2, design: String, facing: int, soldier: bool, kind: StringName) -> Remain:
	if not enabled or not BODY_KINDS.has(kind):
		return null
	var r := Remain.new()
	r.pos = pos
	r.born = _clock
	r.soldier = soldier
	r.kind = kind
	r.design = design
	r.facing = facing
	r.body = null
	_list.append(r)
	if _list.size() > MAX:
		_list.erase(_oldest())
	_dirty()
	return r


func _oldest() -> Remain:
	var best: Remain = _list[0]
	for r in _list:
		if r.born < best.born:
			best = r
	return best


## For the eye alone, and only where a war asks for it (WarScars): about one in four of those a blade or an arrow felled is not dead at once. He props himself up once or twice, and sinks back.
## _back(): how many pictures before the last of his fall he shows now.
var stirs := false
var _stir_in := 0.0
var _stir_seen := 0
const STIR_TICK := 0.12
const STIR_ROUND := 1.9


func _back(r: Remain) -> int:
	if not stirs or r.kind != &"frenzy":
		return 0
	var h := absi(hash(Vector2i((r.pos * 16.0).round())))
	if h % 4 != 0:
		return 0
	var t := age(r) - 2.2 - 0.15 * float(h / 4 % 10)
	var long := 4.0 + 0.9 * float(h / 40 % 6)
	if t < 0.0 or t >= long:
		return 0
	var u := fmod(t, STIR_ROUND)
	return 0 if u >= 1.25 else (2 if u >= 0.25 and u < 1.0 and t < long - STIR_ROUND else 1)


func _stir(delta: float) -> void:
	_stir_in -= delta
	if _stir_in > 0.0:
		return
	_stir_in = STIR_TICK
	var seen := 0
	for r in _list:
		seen = (seen * 3 + _back(r)) % 1000003
	if seen != _stir_seen:
		_stir_seen = seen
		_dirty()


## Ages the remains; one lapses after LIFE.
func step(delta: float) -> void:
	if not enabled:
		return
	_clock += delta
	var i := _list.size() - 1
	while i >= 0:
		if age(_list[i]) >= LIFE:
			_list.remove_at(i)
			_dirty()
		i -= 1
	if stirs:
		_stir(delta)
	if is_inside_tree() and _shown_count() != _shown:
		queue_redraw()


func age(r: Remain) -> float:
	return _clock - r.born


func has_soul(r: Remain) -> bool:
	return age(r) < SOUL


## The newest remain written down for `p`'s death, or null (a body whose person is not yet or no longer here, or one taken up).
func of_body(p: Person) -> Remain:
	var i := _list.size() - 1
	while i >= 0:
		if _list[i].body != null and _list[i].body.get_ref() == p:
			return _list[i]
		i -= 1
	return null


## Whether `r` is on the ledger now (not taken up, not lapsed).
func holds(r: Remain) -> bool:
	return _list.has(r)


## The nearest unhidden remain within `reach` (PICK_R) of `at` (one with its soul still near, if `need_soul`; a hidden one too, if
## `hidden_too`: Walking Corpse alone walks a hidden body back out), or null. Ties go to the older one.
func pick(at: Vector2, need_soul := false, hidden_too := false, reach := PICK_R) -> Remain:
	var best: Remain = null
	var best_d := reach * reach
	for r in _list:
		if (r.hidden and not hidden_too) or (need_soul and not has_soul(r)):
			continue
		var d := r.pos.distance_squared_to(at)
		if d < best_d or (best != null and d == best_d and r.born < best.born):
			best = r
			best_d = d
	return best


## The ring (Raise the Dead, R28): the unhidden remains within `r` of `at` (each with its soul still near, if `need_soul`), the
## oldest first (a tie in ledger order), at most `most` of them.
func ring(at: Vector2, r: float, need_soul: bool, most: int) -> Array[Remain]:
	var found: Array[Remain] = []
	for b in _list:
		if not b.hidden and (not need_soul or has_soul(b)) and b.pos.distance_to(at) <= r:
			found.append(b)
	# Array.sort_custom is not stable: break a tie by the ledger's own order.
	var order := {}
	for i in found.size():
		order[found[i]] = i
	found.sort_custom(func(a: Remain, b: Remain) -> bool:
		return order[a] < order[b] if a.born == b.born else a.born < b.born)
	return found.slice(0, mini(most, found.size()))


## The unhidden remains within `r` of `at`, nearest first.
func near(at: Vector2, r: float) -> Array[Remain]:
	var out: Array[Remain] = []
	for b in _list:
		if not b.hidden and b.pos.distance_to(at) <= r:
			out.append(b)
	var order := {}
	for i in _list.size():
		order[_list[i]] = i
	out.sort_custom(func(a: Remain, b: Remain) -> bool:
		var da := a.pos.distance_squared_to(at)
		var db := b.pos.distance_squared_to(at)
		if da != db:
			return da < db
		return order[a] < order[b] if a.born == b.born else a.born < b.born)
	return out


## Every unhidden remain, the oldest first.
func all() -> Array[Remain]:
	var out: Array[Remain] = []
	for r in _list:
		if not r.hidden:
			out.append(r)
	out.sort_custom(func(a: Remain, b: Remain) -> bool: return a.born < b.born)
	return out


## Uses a remain up. Its person's own corpse, still lying there (DummyEnemy's DEATH_FADE, or BODY_HOLD for its
## HELD_KINDS), is hidden at once: the body has got up, or gone, so it does not lie in two places. The node's own timer
## still frees it.
func take(r: Remain) -> void:
	var node := _body_node(r)
	if node != null and node.state == DummyEnemy.State.DEAD:
		node.visible = false
	if _list.has(r):
		_list.erase(r)
		_dirty()


## Moves a remain (hidden, if it is carried or buried) and restarts its clock. A remain taken up meanwhile (a body walking:
## Walking Corpse take()s it at the cast so no other power can pick it while it walks) is put back on the ledger here.
func move(r: Remain, to: Vector2, hidden: bool) -> void:
	r.pos = to
	r.hidden = hidden
	r.born = _clock
	if not _list.has(r):
		_list.append(r)
		if _list.size() > MAX:
			_list.erase(_oldest())
	_dirty()


func _dirty() -> void:
	if is_inside_tree():
		queue_redraw()


## How many remains are drawn: lying there once the person's own corpse no longer shows (_drawn()).
func _shown_count() -> int:
	var n := 0
	for r in _list:
		if _drawn(r):
			n += 1
	return n


## A remain lies drawn when it is not hidden and its person's own corpse no longer shows: the node has freed (after
## DEATH_FADE, or BODY_HOLD for DummyEnemy.HELD_KINDS) or was hidden (take()), or there never was one.
func _drawn(r: Remain) -> bool:
	if r.hidden:
		return false
	var node := _body_node(r)
	return node == null or not node.visible


## The remain's person node while it has not freed, else null.
static func _body_node(r: Remain) -> DummyEnemy:
	if r.body == null:
		return null
	var o: Variant = r.body.get_ref()
	return o as DummyEnemy if is_instance_valid(o) else null


## Each remain lies as its person's own death pose, last frame. Drawn only on a stage (a headless test has none).
func _draw() -> void:
	if not enabled or not is_inside_tree() or not SpriteArt.on() or not PeopleArt.ready():
		return
	_shown = 0
	for r in _list:
		if not _drawn(r) or not PeopleArt.has(r.design):
			continue
		var info := PeopleArt.info(r.design)
		var row := 4 * 4 + r.facing  # the "death" animation's row
		var n: int = info[4][row]
		var cell: Vector2 = info[3]
		var frame := maxi(n - 1 - _back(r), 0)
		var src := Rect2(info[0] + Vector2(frame * cell.x, info[9][row] * cell.y), cell)
		var dst := PeopleArt.dst(info, Iso.ground_to_screen(r.pos))
		draw_texture_rect_region(info[6], dst, src, Color.WHITE, false, false)
		PeopleArt.draw_cloth(self, info, row, frame, dst)
		_shown += 1
