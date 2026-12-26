class_name WarBridge
extends DummyEnemy
const BPX156 := preload("res://src/core/bench_prof.gd")
## A plank bridge over a pit or a crack that closes the only way (Crusade War 4, spec §6). A block halts at the lip with no way round and asks for it: BRIDGE_CREW fighters come
## from the block, walk to the timber pile by their camp's road (WarField.TIMBER; ours TIMBER_OURS), carry planks back at CARRY_PACE of the march and build in view under a
## countdown tag: BRIDGE_SECONDS from the timber's arrival at the lip, counted only while a builder stands there. Then it STANDS: the walk grid opens a strip BRIDGE_W wide
## over the hazard, the hazard's own node spares whoever stands on it, and blocks cross in column and the engines follow.
##
## A field target like the ram (a DummyEnemy in the EnemyField, so the powers find it; it never counts as a fighter). While it builds and while it stands, a fire kind wrecks it
## at once and any other damaging kind takes one of BRIDGE_HP (one cast counts once). Wrecked, the strip is hazard ground again and whoever is on it falls with it. If the whole
## crew dies the bridge goes back to CALLED and a new crew comes after BRIDGE_RETRY; the timber stays where it fell, the planks laid stay laid. If the hazard ends first it is
## ABANDONED. Sound: existing one-shots only. Nothing here draws a loop, a bar that fills or a key colour.

signal stood
signal wrecked_bridge

enum Stage { CALLED, CARRYING, BUILDING, STANDING, WRECKED, ABANDONED }

## Seconds of building once the timber is at the lip.
const BRIDGE_SECONDS := 12.0
## Builders asked of the block at the lip.
const BRIDGE_CREW := 4
## The carriers' pace as a share of the march.
const CARRY_PACE := 0.8
## Blows a bridge takes (a fire kind wrecks it at once).
const BRIDGE_HP := 3
## Seconds after the whole crew is lost (or a bridge is wrecked and asked again) before a new crew comes.
const BRIDGE_RETRY := 10.0
## Seconds with no spare line squad before the crew may come from any squad of the side (a block that asked, a tower's crew: anyone with 3 alive).
const NO_CREW_FALLBACK := 10.0
## The width of the strip, in ground units.
const BRIDGE_W := 2.0
## The deck's half width: the open cells of the walk grid, the ground the hazard spares and the drawn planks are all this wide either side of the line (a walker pushed off it falls).
const HALF := BRIDGE_W * 0.5
## The strip runs this far past each lip, so the ground meets the bridge; where the way meets the hole aslant, further (_end_reach), at most END_REACH + REACH_MORE.
const END_REACH := 0.7
const REACH_MORE := 2.0
## The builders stand this far short of the lip (the block's halt gap and room for four abreast).
const WORK_BACK := 1.6
## A builder counts as at the work within this of its stand.
const CREW_NEAR := 3.5
## Two blows of one cast count once; so do two within this many seconds.
const BLOW_GAP := 0.4
## The kinds of death that burn a wooden bridge down at once (the tower's are fire and burn; cinder is an ember).
const FIRE_KINDS: Array[StringName] = [&"fire", &"burn", &"cinder"]
## The plank's length along the bridge, and how many planks the timber pile holds.
## A wreck lies broken this long, then fades over WRECK_FADE seconds and is gone.
const WRECK_HOLD := 20.0
const WRECK_FADE := 6.0
const PLANK_STEP := 0.55
## The front rank of the builders stands this far short of the edge of the planks laid, on the last plank.
const STAND_BACK := 0.25
## The plank just laid slides in from the near lip over this many seconds.
const SLIDE := 0.45
## How often the bridge looks for a figure standing over the open hole beside its deck.
const WATCH := 0.2
## The planks tumble into the hole this long after the wreck.
const TUMBLE := 1.1
const PILE_PLANKS := 12
## The wood palette of the war atlas (WarWorks' and the ram's wood), a pale plank and its edge: no key green.
const WOOD := Color("5a3f28")
const WOOD_DARK := Color("3a2818")
const PLANK := Color("8a6238")
const PLANK_HI := Color("a87c48")
const ROPE := Color("c9b27a")
const OUTLINE := Color("1e140c")
const NAIL := Color("24180e")

var lip := Vector2.ZERO
var far := Vector2.ZERO
var side := WarSquad.SIDE_HALCYON
var hazard_id := 0
## Where the mover that asked was heading (the crew's way on once it is done), Vector2.INF when it is unknown.
var goal := Vector2.INF
## Seconds a new bridge waits before its first crew comes (zero for a first call; the director sets BRIDGE_RETRY for a bridge asked again after a wreck).
var first_wait := 0.0
## Callable() -> int: the number of the cast now (one cast is one blow); empty: only BLOW_GAP separates blows.
var cast_serial := Callable()

var _d = null
## The field it is a target of, and what that field's area queries give for its deck (DeckPart).
var _target_of: EnemyField = null
var _part: DeckPart = null
var _dir := Vector2.RIGHT
var _stage := Stage.CALLED
var _left := BRIDGE_SECONDS
var _hp := BRIDGE_HP
var _wait := 0.0
var _crew: WarSquad = null
## Where the timber lies: the pile at first, then wherever it fell.
var _timber_at := Vector2.ZERO
var _carrying := false
var _last_lead := Vector2.ZERO
var _work_at := Vector2.ZERO
var _planks := 0
var _plank_total := 0
var _reach_a := END_REACH  # how far the strip runs past the lip, and past the far edge (_end_reach)
var _reach_b := END_REACH
var _laid_show := 0.0
var _clock := 0.0
var _last_blow := -100.0
var _last_cast := -1
var _crews_sent := 0
var _no_crew := 0.0
var _pace0 := {}
var _stood_at := -1.0
var _stand_cmd := Vector2.INF
var _look := 0.0
var _deck: Node2D = null
var _rail: Node2D = null
var _deck_sig := -1
var _units := {}
var _rails := {}
var _stubs := {}


## The bridge over hazard `hazard_id_` from `lip_` (the near edge, where the way meets it) to `far_` (the far edge) for `side_` (a WarSquad.SIDE_*), asked by `d` (the director).
func setup(d, hazard_id_: int, lip_: Vector2, far_: Vector2, side_: int) -> WarBridge:
	_d = d
	hazard_id = hazard_id_
	lip = lip_
	far = far_
	side = side_
	_dir = (far - lip).normalized() if lip.distance_to(far) > 0.01 else Vector2.RIGHT
	ground_pos = (lip + far) * 0.5
	_work_at = lip - _dir * WORK_BACK
	_timber_at = timber_for(side)
	_reach_a = _end_reach(lip, -_dir)
	_reach_b = _end_reach(far, _dir)
	_plank_total = maxi(4, roundi((lip.distance_to(far) + _reach_a + _reach_b) / PLANK_STEP))
	_wait = 0.0
	name = "WarBridge"
	look = Look.TROOPER
	return self


## The timber pile of a side: Halcyon's by their camp's road, ours by the wall.
static func timber_for(side_: int) -> Vector2:
	return WarField.TIMBER if side_ == WarSquad.SIDE_HALCYON else WarField.TIMBER_OURS


## Puts the bridge in `field` (a target for the powers) and under `parent` (drawn there).
func place(field: EnemyField, parent: Node) -> WarBridge:
	if field != null:
		field.add(self)
		_target_of = field
		_part = DeckPart.new()
		_part.br = self
		field.wide.append(self)
	if parent != null:
		parent.add_child(self)
	_wait = first_wait
	_sync_position()
	if parent != null:
		_deck = BridgeDeck.new()
		_deck.set("br", self)
		_deck.name = "BridgeDeck"
		parent.add_child(_deck)  # (a sibling: the deck is ground, sorted just after the hole and so under every figure)
		_rail = BridgeRail.new()
		_rail.set("br", self)
		_rail.name = "BridgeRail"
		_rail.z_index = 1  # (the near rope rail is the one thing that passes in front of the figures on the deck)
		add_child(_rail)
		_place_deck()
	return self


func _ready() -> void:
	_sync_position()


func _exit_tree() -> void:
	free_art()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_leave_field()
		if _part != null and is_instance_valid(_part):
			_part.free()


## The field's queries look for its deck no more.
func _leave_field() -> void:
	if _target_of != null and is_instance_valid(_target_of):
		_target_of.wide.erase(self)
	_target_of = null


## The deck node (a sibling of the bridge) goes with it.
func free_art() -> void:
	if _deck != null and is_instance_valid(_deck):
		if _deck.get_parent() != null:
			_deck.queue_free()  # (never remove_child here: the tree may be tearing the parent down, which is "busy removing children")
		else:
			_deck.free()
	_deck = null


## The deck sorts just after a hole that stands in the world layer beside it (a pit is sorted at its far rim). A crack is drawn in the ground, under everything: over it, or with no node, the deck
## hangs well above every point of its planks. Its z is the figures' own, never the hole's (a crack's 4 is a place among the ground's marks: here it put the planks over the men).
func _place_deck() -> void:
	var mid := Iso.ground_to_screen(ground_pos).round()
	var key := minf(mid.y - 120.0, minf(Iso.ground_to_screen(strip_a()).y, Iso.ground_to_screen(strip_b()).y) - 40.0)
	var node: Node2D = _d.hazards.node_of(hazard_id) if _d != null and _d.hazards != null else null
	if node != null and _d.hazards.area_of(hazard_id).get("kind") == &"pit":
		key = node.position.y + 1.0
	_deck.position = Vector2(mid.x, key)


func stage() -> int:
	return _stage


## Seconds of building left (BRIDGE_SECONDS until the timber arrives).
func left() -> float:
	return _left


func hp_left() -> int:
	return _hp


func dir() -> Vector2:
	return _dir


## The line of the bridge's strip, END_REACH (or more, _end_reach) past each lip.
func strip_a() -> Vector2:
	return lip - _dir * _reach_a


func strip_b() -> Vector2:
	return far + _dir * _reach_b


## How far past `at` (a lip) along `out` the strip must run for both corners of the deck's end to stand WarHazards.KEEP_PAST beyond the drawn edge: END_REACH where the way meets the
## hole square, more where it meets it aslant (I1: a deck laid aslant over a crack ended with one corner over the crack, and a man stepping off the planks there stood in it).
## At END_REACH + REACH_MORE it stops even so (a way that meets the hole almost along its edge), with that corner still inside the drawn rim: no walking step leaves the planks
## there (WarHazards.deeper keeps a step from the strip out of the rim), and a man pushed off it rests on the lip, which walks him out past the edge (_scan_lip), or falls if he is over the hole.
func _end_reach(at: Vector2, out: Vector2) -> float:
	var hz: WarHazards = _d.hazards if _d != null and "hazards" in _d else null
	if hz == null:
		return END_REACH
	var across := Vector2(-out.y, out.x) * HALF
	var r := END_REACH
	while r < END_REACH + REACH_MORE - 0.001:
		var end := at + out * r
		if minf(hz.past_edge(hazard_id, end + across), hz.past_edge(hazard_id, end - across)) >= WarHazards.KEEP_PAST:
			break
		r += 0.1
	return r


func work_at() -> Vector2:
	return _work_at


## Where the map tag sits: over the work, just short of the lip.
func tag_at() -> Vector2:
	return lip - _dir * 0.6


func timber_at() -> Vector2:
	return _timber_at


func crew() -> WarSquad:
	return _crew


## The director has taken the crew back into the line: the bridge lets go of it.
func release_crew() -> void:
	_drop_pace()
	_crew = null
	_carrying = false


## How many planks lie across the pit now, of how many it takes.
func planks_laid() -> int:
	return _planks


func plank_total() -> int:
	return _plank_total


## Whether the bridge is still to be built or stands (the powers can hit it; the host waits for it).
func live() -> bool:
	return _stage != Stage.WRECKED and _stage != Stage.ABANDONED


## Whether `g` is over the finished deck now.
func carries(g: Vector2) -> bool:
	return _stage == Stage.STANDING and Geometry2D.get_closest_point_to_segment(g, strip_a(), strip_b()).distance_to(g) <= HALF


## The far end of the planks laid so far (the near end of the strip while none is).
func edge() -> Vector2:
	return strip_a().lerp(strip_b(), float(_planks) / float(maxi(_plank_total, 1)))


## Where the front rank of the builders stands: on the last plank laid, STAND_BACK short of the edge.
func stand_at() -> Vector2:
	return edge() - _dir * STAND_BACK


## The words of the map tag: the countdown while it builds, the timber on its way, the new crew's wait; empty once it stands or is gone.
func tag_words() -> String:
	match _stage:
		Stage.CALLED:
			return "NEW CREW %d" % ceili(_wait) if _wait > 0.0 else "BRIDGE - TIMBER"
		Stage.CARRYING:
			return "BRIDGE - TIMBER"
		Stage.BUILDING:
			var s := ceili(_left)
			return "BRIDGE %d:%02d" % [s / 60, s % 60]
	return ""


# --- the powers ----------------------------------------------------------------------------------------------------------------------

## A power's kill lands here (EnemyField.kill()). The pit's own taking and melee never hurt a bridge.
func die(kind: StringName, _source := Vector2.INF) -> void:
	if kind == &"frenzy" or kind == &"pit":
		return
	hit(kind)


## One blow of a power: counted while it builds or stands, and while planks lie waiting for their next builders. A fire kind wrecks it at once, any other takes one of BRIDGE_HP (one cast, or
## blows within BLOW_GAP, count once).
func hit(kind: StringName) -> void:
	if _stage != Stage.BUILDING and _stage != Stage.STANDING and not (live() and _planks > 0):
		return
	if kind in FIRE_KINDS:
		_wreck()
		return
	var serial := int(cast_serial.call()) if cast_serial.is_valid() else 0
	if _clock - _last_blow < BLOW_GAP or (serial > 0 and serial == _last_cast):
		return
	_last_cast = serial
	_last_blow = _clock
	_hp -= 1
	_flash = 0.12
	if _hp <= 0:
		_wreck()


## Broken: the strip is hazard ground again (whoever stands on it falls at the hazard's next look), the crew goes on as a squad.
func _wreck() -> void:
	if _stage == Stage.WRECKED or _stage == Stage.ABANDONED:
		return
	var was := _stage
	_stage = Stage.WRECKED
	_drop_pace()
	if _d != null and _d.hazards != null:
		_d.hazards.unbridge(hazard_id)
		_drop_riders()  # (a ring or a champion's wounds guard against a power, not against missing ground: everyone over the hole falls now)
	super.die(&"fire")
	_leave_field()
	z_index = 0  # (the wreck sorts with the world, over the hole, not under the ground as a corpse of fire does)
	if _deck != null:
		_deck.visible = false
	wrecked_bridge.emit()
	if _d != null:
		_d.bridge_wrecked(self, was == Stage.STANDING)


## The bridge nobody needs: the hazard ended before it was done (or while it stood).
func abandon() -> void:
	if _stage == Stage.WRECKED or _stage == Stage.ABANDONED:
		return
	_stage = Stage.ABANDONED
	_leave_field()
	_drop_pace()
	if _d != null and _d.hazards != null:
		_d.hazards.unbridge(hazard_id)
	visible = false
	if _deck != null:
		_deck.visible = false
	if _d != null:
		_d.bridge_abandoned(self)


## It is too heavy to move: no power shoves, drags, folds or lifts it.
func knock(_v: Vector2) -> void:
	pass


func pull_step(_center: Vector2, _strength: float, _swirl: float, _delta: float) -> void:
	pass


func fold(_to: Vector2) -> bool:
	return false


func wrap_to(_to: Vector2, _walk_on := true) -> bool:
	return false


## Where the planks lie now, as a box along the bridge: {"a", "b"} the ends of its middle line, HALF to either side; {} while none is laid or once it is gone.
func deck() -> Dictionary:
	if not live() or _planks <= 0:
		return {}
	return {"a": strip_a(), "b": strip_b() if _stage == Stage.STANDING else edge()}


## The point of the deck nearest to `at`, Vector2.INF while there is none.
func deck_near(at: Vector2) -> Vector2:
	var dk := deck()
	if dk.is_empty():
		return Vector2.INF
	var rel: Vector2 = at - dk.a
	var side_v := _dir.orthogonal()
	return dk.a + _dir * clampf(rel.dot(_dir), 0.0, (dk.a as Vector2).distance_to(dk.b)) + side_v * clampf(rel.dot(side_v), -HALF, HALF)


## Where a power aimed at `at` would land on the deck: the nearest point of the planks within `reach`, else Vector2.INF.
func takes(at: Vector2, reach: float) -> Vector2:
	var q := deck_near(at)
	return q if q != Vector2.INF and q.distance_to(at) <= reach else Vector2.INF


## EnemyField.wide: what an area query has of the bridge when its circle / its convex shape touches the planks anywhere, else null.
func part_in_circle(center: Vector2, r: float) -> DummyEnemy:
	var q := takes(center, r)
	return _part.at(q) if q != Vector2.INF else null


func part_in_poly(poly: PackedVector2Array) -> DummyEnemy:
	var dk := deck()
	if dk.is_empty():
		return null
	var best := PackedVector2Array()
	for hit_part: PackedVector2Array in Geometry2D.intersect_polygons(EnemyField.strip_poly(dk.a, dk.b, HALF), poly):
		if hit_part.size() > best.size():
			best = hit_part
	if best.is_empty():
		return null
	var mid := Vector2.ZERO
	for q in best:
		mid += q
	return _part.at(mid / float(best.size()))


# --- the work ------------------------------------------------------------------------------------------------------------------------

## The broken planks lie where they fell a good while (DummyEnemy's corpse fades at once), the embers rise, then they fade out.
func _tick_death(delta: float) -> void:
	_dead_time += delta
	for i in _embers.size():
		var e := _embers[i]
		_embers[i] = Vector3(e.x + sin(_dead_time * 9.0 + i) * 6.0 * delta, e.y - 22.0 * delta, e.z - delta * 0.8)
	modulate.a = clampf(1.0 - (_dead_time - WRECK_HOLD) / WRECK_FADE, 0.0, 1.0)
	if _dead_time >= WRECK_HOLD + WRECK_FADE and is_inside_tree():
		queue_free()


func tick(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_laid_show = maxf(_laid_show - delta, 0.0)
	if state == State.DEAD:
		_tick_death(delta)
	_sync_position()
	var sig := _planks * 131 + int(_laid_show * 60.0) * 7 + int(_flash * 40.0) + _stage
	if sig != _deck_sig:
		_deck_sig = sig
		if _deck != null:
			_deck.queue_redraw()
		if _rail != null:
			_rail.queue_redraw()


## One step of the bridge's work, driven by the director (never by the node's own frames): crew, carry, build, stand.
func step(delta: float) -> void:
	if not live():
		return
	_clock += delta
	ground_pos = (lip + far) * 0.5  # (some powers write where their catch stands: a bridge stays where it was built)
	if _part != null and _part.is_frozen():
		_part.tick(delta)  # (ice on the planks runs out as on anyone)
	if _d == null or _d.hazards == null or not _d.hazards.has(hazard_id):
		abandon()
		return
	if _stage == Stage.STANDING or (_stage == Stage.BUILDING and _planks > 0):
		_look -= delta
		if _look <= 0.0:
			_look = WATCH
			_fall_off()
	if _stage == Stage.STANDING:
		return
	if _stage == Stage.CALLED:
		_wait = maxf(_wait - delta, 0.0)
		if _wait <= 0.0:
			_send_crew()
		return
	if _crew == null or _crew.alive() == 0:
		_crew_lost()
		return
	_last_lead = _crew.lead()
	if _stage == Stage.CARRYING:
		_carry()
	elif _stage == Stage.BUILDING:
		_build(delta)


func _send_crew() -> void:
	var c: WarSquad = _d.bridge_crew(self, _no_crew >= NO_CREW_FALLBACK)
	if c == null:
		_no_crew += 1.0
		_wait = 1.0  # (no block can spare builders now: it looks again in a second, and after NO_CREW_FALLBACK s takes them from any squad)
		return
	_no_crew = 0.0
	_crew = c
	_crews_sent += 1
	_last_lead = c.lead()
	_carrying = false
	if _timber_at.distance_to(_work_at) < 2.0:  # (the timber lies at the work already: the new crew picks it up where it fell)
		_have_timber()
		return
	_stage = Stage.CARRYING
	c.order(WarSquad.Order.MARCH, _timber_at)


## The crew walks to the timber, takes planks up and carries them to the work at CARRY_PACE.
func _carry() -> void:
	if not _carrying:
		if _crew.lead().distance_to(_timber_at) <= 1.0 and _near(_timber_at) > 0:
			_carrying = true
			_slow_down()
			_crew.order(WarSquad.Order.MARCH, _work_at)
			_d.bridge_cue(&"plank", _timber_at)
			_d.bridge_pile(side, PILE_PLANKS - 2 * BRIDGE_CREW)
		return
	for p in _crew.members():
		if is_instance_valid(p) and p.is_alive() and p.has_method(&"show_carry"):
			p.call(&"show_carry", 0.35)  # (a plank on each carrier's shoulder)
	if _crew.lead().distance_to(_work_at) <= 1.0 and _near(_work_at) > 0:
		_have_timber()


## The timber is at the lip: the crew builds, and the countdown starts (or goes on, if it was started before the crew was lost).
func _have_timber() -> void:
	_carrying = false
	_drop_pace()
	_timber_at = _work_at
	_stage = Stage.BUILDING
	_stand_cmd = Vector2.INF
	_crew.order(WarSquad.Order.MARCH, _work_at)


## BUILDING: the builders stand at the edge of the planks laid (two a side on the last plank, the work clip), the countdown runs while one of them is there, and a plank is laid each
## share of it: it slides in from the near lip and the strip of open ground grows with it.
func _build(delta: float) -> void:
	var stand := stand_at()
	if stand.distance_to(_stand_cmd) > 0.05:
		_stand_cmd = stand
		_crew.facing = _dir
		_crew.order(WarSquad.Order.HOLD, stand)
	var here := _near(stand)
	for p in _crew.members():
		if is_instance_valid(p) and p.is_alive() and p.has_method(&"show_crew") and p.ground_pos.distance_to(stand) <= CREW_NEAR:
			p.call(&"show_crew", 14, 0.35)  # (the work clip: PeopleArt.ANIMS index 14)
	if here <= 0:
		return
	_left = maxf(_left - delta, 0.0)
	var want := mini(int(floor((1.0 - _left / BRIDGE_SECONDS) * float(_plank_total))), _plank_total)
	var laid := false
	while _planks < want:
		_planks += 1
		_laid_show = SLIDE
		laid = true
		_d.bridge_cue(&"plank", _plank_at(_planks - 1))
	if _left <= 0.0:
		_planks = _plank_total
		laid = true
	if laid and _left > 0.0:
		_d.hazards.bridge(hazard_id, strip_a(), edge(), HALF, false)  # (the open strip grows with the planks: the builders stand on them)
	if _left <= 0.0:
		_stand()


func _stand() -> void:
	_stage = Stage.STANDING
	_stood_at = _clock
	if _d.hazards.bridge(hazard_id, strip_a(), strip_b(), HALF):
		stood.emit()
		_d.bridge_stands(self)
	else:
		abandon()


## The whole crew is gone: the countdown stops where it is, the timber stays where it fell, and a new crew comes after BRIDGE_RETRY.
func _crew_lost() -> void:
	if _carrying:
		_timber_at = _last_lead
	_carrying = false
	_pace0.clear()
	_crew = null
	_stand_cmd = Vector2.INF
	_stage = Stage.CALLED
	_wait = BRIDGE_RETRY
	_d.bridge_crew_lost(self)


## How many living builders stand within CREW_NEAR of `at`.
func _near(at: Vector2) -> int:
	var n := 0
	for p in _crew.members():
		if is_instance_valid(p) and p.is_alive() and not p.inside and p.ground_pos.distance_to(at) <= CREW_NEAR:
			n += 1
	return n


func _slow_down() -> void:
	for p in _crew.members():
		if is_instance_valid(p) and not _pace0.has(p.get_instance_id()):
			_pace0[p.get_instance_id()] = CARRY_PACE  # (what was applied: undone as a share, so a rescale made meanwhile stays)
			p.pace *= CARRY_PACE


func _drop_pace() -> void:
	for id: int in _pace0.keys():  # (keyed by instance id: a freed figure's address can be reused, its id never)
		var p: Variant = instance_from_id(id)
		if p != null and is_instance_valid(p):
			(p as Person).pace /= float(_pace0[id])
	_pace0.clear()


## The ground point of plank `k` (its middle), along the line from the near lip's side to the far.
func _plank_at(k: int) -> Vector2:
	var n := maxi(_plank_total, 1)
	return strip_a().lerp(strip_b(), (float(k) + 0.5) / float(n))


# --- the field's people over the hole --------------------------------------------------------------------------------------------------

## The enemy field of the director's crowd (null in a bare world).
func _field() -> EnemyField:
	return _d.crowd._field if _d != null and _d.crowd != null else null


## Whether `g` is over the open hole of this bridge's hazard (the hazard's own look, with the strip spared only while it is bridged).
func _over_hole(g: Vector2) -> bool:
	return _d.hazards.falls(hazard_id, g)  # (the node's own fall line: the lip between it and the drawn edge is walked clear of, never fallen into)


## Everyone near the deck whose ground is the open hole (not on the strip) falls, a ring's protection or a champion's wounds notwithstanding. A walker pushed off the deck falls like anyone else.
func _fall_off() -> void:
	var f := _field()
	if f == null:
		return
	var reach := lip.distance_to(far) * 0.5 + 3.0
	if not f.rank_hosts.is_empty():
		f.wake_falling(ground_pos, reach, _over_hole)
	for e in f.fighters_in_radius(ground_pos, reach):
		var p := e as Person
		if p != null and not p.inside and _over_hole(p.ground_pos):
			_force_fall(p)


## The wreck: whoever is over the hole after the strip is shut falls at once.
func _drop_riders() -> void:
	_fall_off()


## `p` falls into the hole: any spare on his death (the sanctum ring, the Champion's wounds, our host's god-proofing) is put aside for this one fall.
func _force_fall(p: Person) -> void:
	var spare := p.deathless
	var all := p.deathless_all
	p.deathless = Callable()
	p.deathless_all = false
	var f := _field()
	var at := ground_pos
	var area: Dictionary = _d.hazards.area_of(hazard_id)
	if not area.is_empty():
		at = area.at if area.shape == &"circle" else (area.a as Vector2).lerp(area.b, 0.5)
	f.kill(p, &"pit", at)
	if is_instance_valid(p) and p.is_alive():
		p.deathless = spare
		p.deathless_all = all


## The deck as an area query's answer (EnemyField.wide): a unit that stands where the area touched the planks. A blow on it is the bridge's; what else a power does to its catch (carries it, lifts it, freezes
## it) stays with this stand-in, which is in no scene and drawn by nobody. One for the bridge, so a power that remembers whom it caught knows it again.
class DeckPart extends DummyEnemy:
	var br: WarBridge

	func at(g: Vector2) -> DeckPart:
		ground_pos = g
		return self

	func is_alive() -> bool:
		return is_instance_valid(br) and br.is_alive()

	## (The crack a power tears open kills as a pit does; a hole's own taking never comes here, WarBridge.die() passes that over.)
	func die(kind: StringName, source := Vector2.INF) -> void:
		if is_instance_valid(br):
			br.die(&"shatter" if kind == &"pit" else kind, source)

	func knock(_v: Vector2) -> void:
		pass

	func pull_step(_center: Vector2, _strength: float, _swirl: float, _delta: float) -> void:
		pass

	func fold(_to: Vector2) -> bool:
		return false

	func wrap_to(_to: Vector2, _walk_on := true) -> bool:
		return false

	func tick(delta: float) -> void:
		state = State.WANDER
		if _frozen > 0.0:
			super.tick(delta)


# --- the drawing ---------------------------------------------------------------------------------------------------------------------
## The deck is built once into pixels on the field's own grid (one texel one art pixel, drawn nearest): a plank at a time (a dark outline, a light upper-left edge, a dark lower-right
## edge, a few grain flecks, two nails, uneven ends, the odd narrow or darker plank) over the two beams that show at the lips. The deck node is ground: it sorts just after the
## hole, under every figure; the near rope rail is the rail node, z 1, the one part that passes in front of them.

func _in_view() -> bool:
	return true


func _art_signature() -> int:
	var sig := _stage * 7 + _hp * 3 + int(_flash * 40.0)
	if state == State.DEAD:
		return sig + int(minf(_dead_time, TUMBLE + 0.2) * 24.0) * 31 + 1
	return sig + _planks * 131


## A cheap whole-number hash for the look of a plank.
static func _h(a: int, b: int, c: int) -> int:
	return ((a * 73856093) ^ (b * 19349663) ^ (c * 83492791)) & 0x7fffffff


func _unit_len() -> float:
	return strip_a().distance_to(strip_b()) / float(maxi(_plank_total, 1))


## The plank `k` with the beam pieces under it: {tex, off} (off is the absolute screen pixel of the texture's corner).
func _unit(k: int) -> Dictionary:
	if _units.has(k):
		return _units[k]
	var c := _plank_at(k)
	var step := _unit_len()
	var side_v := Vector2(-_dir.y, _dir.x)
	var ext_a := 0.25 if k == 0 else 0.0
	var ext_b := 0.25 if k == _plank_total - 1 else 0.0
	var corners: Array[Vector2] = []
	for su: float in [-1.0, 1.0]:
		for sv: float in [-1.0, 1.0]:
			var ua := step * 0.5 + (ext_a if su < 0.0 else ext_b)
			corners.append(Iso.ground_to_screen(c + _dir * (su * ua) + side_v * (sv * 1.16)))
	var box := _box(corners)
	var w := int(box.size.x)
	var h := int(box.size.y)
	var org := box.position
	var csc := Iso.ground_to_screen(c)
	var mp := PackedByteArray()
	var mb := PackedByteArray()
	mp.resize(w * h)
	mb.resize(w * h)
	var narrow := k % 6 == 4
	var half_len := step * 0.5 - 0.03
	if narrow:
		half_len *= 0.72  # (the odd narrow plank: the beams and the dark show either side of it)
	for j in h:
		for i in w:
			var g := Iso.screen_to_ground(org + Vector2(float(i) + 0.5, float(j) + 0.5) - csc)
			var u := g.dot(_dir)
			var v := g.dot(side_v)
			var av := absf(v)
			if av >= 0.78 and av <= 1.14 and u >= -(step * 0.5 + ext_a) and u <= step * 0.5 + ext_b:
				mb[j * w + i] = 1
			if av <= HALF:
				var band := int(floorf((v + HALF) * 3.0))
				var lim_a := half_len - 0.03 * float(_h(k, band, 1) % 3)
				var lim_b := half_len - 0.03 * float(_h(k, band, 2) % 3)
				if u >= -lim_a and u <= lim_b:
					mp[j * w + i] = 1
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	_shade(img, mb, w, h, WOOD, WOOD.lightened(0.16), WOOD.darkened(0.2), k * 5 + 1)
	var tones := [PLANK, PLANK.darkened(0.1), PLANK.lightened(0.04)]
	var tone: Color = tones[_h(k, 3, 7) % 3]
	if k % 7 == 3:
		tone = PLANK.darkened(0.3)  # (a darker plank, older wood)
	_shade(img, mp, w, h, tone, PLANK_HI, tone.darkened(0.22), k * 5 + 3)
	for sv: float in [-0.82, 0.82]:  # the nails over the beams
		var np := (Iso.ground_to_screen(c + side_v * sv) - org).floor()
		var nx := int(np.x)
		var ny := int(np.y)
		if nx >= 0 and ny >= 0 and nx + 1 < w and ny < h and mp[ny * w + nx] == 1:
			img.set_pixel(nx, ny, NAIL)
			if mp[ny * w + nx + 1] == 1:
				img.set_pixel(nx + 1, ny, tone.lightened(0.18))
	var out := {"tex": ImageTexture.create_from_image(img), "off": org}
	_units[k] = out
	return out


## The pixel box (position, size, whole pixels) round `pts` with a pixel of margin.
static func _box(pts: Array[Vector2]) -> Rect2:
	var lo := pts[0]
	var hi := pts[0]
	for q in pts:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	lo = (lo - Vector2.ONE).floor()
	hi = (hi + Vector2(2.0, 2.0)).ceil()
	return Rect2(lo, hi - lo)


## Shades a mask into `img`: the outline where a neighbour is outside the mask, a light edge below an outline above or left, a dark one above an outline below or right, grain flecks.
static func _shade(img: Image, m: PackedByteArray, w: int, h: int, tone: Color, hi: Color, dark: Color, seed_: int) -> void:
	for j in h:
		for i in w:
			if m[j * w + i] == 0:
				continue
			if _edge_at(m, w, h, i, j):
				img.set_pixel(i, j, OUTLINE)
				continue
			var col := tone
			if _edge_at(m, w, h, i, j - 1) or _edge_at(m, w, h, i - 1, j):
				col = hi
			elif _edge_at(m, w, h, i, j + 1) or _edge_at(m, w, h, i + 1, j):
				col = dark
			else:
				var hh := _h(i + seed_ * 3, j, seed_)
				if hh % 17 == 0:
					col = tone.darkened(0.14)
				elif hh % 29 == 0:
					col = tone.lightened(0.08)
			img.set_pixel(i, j, col)


## Whether (i, j) is a mask pixel with a neighbour outside the mask (or the image).
static func _edge_at(m: PackedByteArray, w: int, h: int, i: int, j: int) -> bool:
	if i < 0 or j < 0 or i >= w or j >= h or m[j * w + i] == 0:
		return false
	return i == 0 or j == 0 or i == w - 1 or j == h - 1 or m[j * w + i - 1] == 0 or m[j * w + i + 1] == 0 or m[(j - 1) * w + i] == 0 or m[(j + 1) * w + i] == 0


## The rope rail of one side as pixels: posts (2 wide, 9 high) every third plank and one on the last, a 1 px rope at 7 px with a one pixel sag. {tex, off}, for the planks laid now.
func _rail_tex(near: bool) -> Dictionary:
	var have: Dictionary = _rails.get(near, {})
	if not have.is_empty() and int(have.planks) == _planks:
		return have
	var side_v := Vector2(-_dir.y, _dir.x)
	var lower := (side_v.x + side_v.y) > 0.0  # (the +side_v side lies lower on the screen)
	var sgn := 1.0 if lower == near else -1.0
	var ks: Array[int] = []
	for k in range(0, _planks, 3):
		ks.append(k)
	if _planks > 1 and (_planks - 1) % 3 != 0:
		ks.append(_planks - 1)
	if ks.is_empty():
		have = {"planks": _planks}
		_rails[near] = have
		return have
	var bases: Array[Vector2] = []
	var pts: Array[Vector2] = []
	for k in ks:
		var b := Iso.ground_to_screen(_plank_at(k) + side_v * (sgn * (HALF + 0.12))).floor()
		bases.append(b)
		pts.append(b + Vector2(-1.0, -10.0))
		pts.append(b + Vector2(1.0, 1.0))
	var box := _box(pts)
	var w := int(box.size.x)
	var h := int(box.size.y)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for b in bases:
		var x := int(b.x - box.position.x)
		var y := int(b.y - box.position.y)
		for r in 10:
			img.set_pixel(x - 1, y - r, WOOD.lightened(0.1) if r < 9 else PLANK_HI)
			img.set_pixel(x, y - r, WOOD_DARK if r < 9 else PLANK)
		img.set_pixel(x - 2, y - 9, OUTLINE)
	for q in range(1, bases.size()):
		var p0 := bases[q - 1] - box.position + Vector2(0.0, -7.0)
		var p1 := bases[q] - box.position + Vector2(0.0, -7.0)
		var steps := int(maxf(absf(p1.x - p0.x), absf(p1.y - p0.y)))
		for n in range(steps + 1):
			var t := float(n) / float(maxi(steps, 1))
			var pt := p0.lerp(p1, t)
			var sag := roundi(sin(t * PI) * 1.0)
			var rx := int(roundf(pt.x))
			var ry := int(roundf(pt.y)) + sag
			if rx >= 0 and ry >= 0 and rx < w and ry < h:
				img.set_pixel(rx, ry, ROPE)
	have = {"planks": _planks, "tex": ImageTexture.create_from_image(img), "off": box.position}
	_rails[near] = have
	return have


## The deck's draw: the planks laid (the last sliding in from the near lip) and the far rail.
func _draw_deck(n: Node2D) -> void:
	if _planks == 0 or not live() or DisplayServer.get_name() == "headless":
		return
	var tint := Color(1.6, 1.6, 1.6) if _flash > 0.0 else Color.WHITE
	for k in _planks:
		var u := _unit(k)
		var at: Vector2 = (u.off as Vector2) - n.position
		if k == _planks - 1 and _laid_show > 0.0:
			var p := _laid_show / SLIDE
			var back := _plank_at(k).distance_to(strip_a()) * p * p
			at += (Iso.ground_to_screen(_plank_at(k) - _dir * back) - Iso.ground_to_screen(_plank_at(k))).round()
		n.draw_texture(u.tex, at, tint)
	var far := _rail_tex(false)
	if far.has("tex"):
		n.draw_texture(far.tex, (far.off as Vector2) - n.position, tint)


func _draw_rail(n: Node2D) -> void:
	if _planks == 0 or not live() or DisplayServer.get_name() == "headless":
		return
	var near := _rail_tex(true)
	if near.has("tex"):
		n.draw_texture(near.tex, (near.off as Vector2) - position, Color(1.6, 1.6, 1.6) if _flash > 0.0 else Color.WHITE)  # (the rail is the bridge's child: its origin is the bridge's own)


## The bridge node's own drawing: the timber lying where it fell and by the work, and the wreck.
func _draw_all() -> void:
	draw_set_transform(_draw_origin)
	if _stage == Stage.ABANDONED:
		return
	if state == State.DEAD:
		_draw_wreck()
		return
	if live() and not _carrying and _stage != Stage.BUILDING and _timber_at.distance_to(timber_for(side)) > 1.5:
		_draw_stack(_timber_at, 3)  # (the timber lies where its carriers fell)
	if _stage == Stage.BUILDING and _crew != null and _crew.alive() > 0:
		_draw_stack(_work_at + Vector2(-_dir.y, _dir.x) * 1.4, 2)


## The screen offset from the node of ground point `g`.
func _px_at(g: Vector2) -> Vector2:
	return (Iso.ground_to_screen(g) - Iso.ground_to_screen(ground_pos)).round()


## A little stack of planks put down by the work.
func _draw_stack(g: Vector2, n: int) -> void:
	var o := _px_at(g)
	for i in n:
		draw_rect(Rect2(o + Vector2(-6, -2 - i * 2), Vector2(12, 2)), PLANK if i % 2 == 0 else PLANK.darkened(0.15))
		draw_rect(Rect2(o + Vector2(-6, -2 - i * 2), Vector2(12, 1)), PLANK_HI)
	draw_rect(Rect2(o + Vector2(-6, 0), Vector2(12, 1)), COL_SHADOW)


## The broken end of a beam at each lip with a plank or two hanging off it (the stubs: pixels, built once), and for TUMBLE seconds the planks going down into the hole.
func _draw_wreck() -> void:
	if DisplayServer.get_name() == "headless" or _plank_total == 0:
		return
	for e in [-1, 1]:
		var st := _stub(e)
		draw_texture(st.tex, (st.off as Vector2) - position)
	if _dead_time < TUMBLE:
		var n := mini(_plank_total, 9)
		for i in n:
			var k := (i * _plank_total) / n
			var delay := float(i % 4) * 0.07
			var t := maxf(_dead_time - delay, 0.0)
			var u := _unit(k)
			var fall := Vector2(float((i % 3) - 1) * 5.0 * t, 70.0 * t * t * (1.0 + 0.25 * float(i % 3))).round()
			var a := clampf(1.0 - (t - 0.45) / 0.55, 0.0, 1.0)
			var sz: Vector2 = (u.tex as Texture2D).get_size()
			var flip := int((t + float(i) * 0.13) * 7.0) % 4
			var rect := Rect2((u.off as Vector2) - position + fall, sz)
			if flip == 1 or flip == 3:
				rect = Rect2(rect.position + Vector2(0.0, sz.y), Vector2(sz.x, -sz.y))
			if flip == 2 or flip == 3:
				rect = Rect2(rect.position + Vector2(sz.x, 0.0), Vector2(-sz.x, rect.size.y))
			draw_texture_rect(u.tex, rect, false, Color(1.0, 1.0, 1.0, a))
	for e in _embers:
		if e.z > 0.0:
			draw_rect(Rect2(_px_at(ground_pos) + Vector2(e.x, e.y), Vector2(1, 1)), Color(COL_EMBER, clampf(e.z, 0.0, 1.0)))


## The broken beams at one lip (`e` -1 the near, +1 the far): two beams slanting off in a splintered end over the hole and a plank hanging off each by a nail or two. {tex, off}.
func _stub(e: int) -> Dictionary:
	if _stubs.has(e):
		return _stubs[e]
	var anc := lip if e < 0 else far
	var into := _dir if e < 0 else -_dir
	var side_v := Vector2(-_dir.y, _dir.x)
	var corners: Array[Vector2] = []
	for t: float in [-1.0, 1.7]:
		for sv: float in [-1.2, 1.2]:
			corners.append(Iso.ground_to_screen(anc + into * t + side_v * sv))
	var box := _box(corners)
	box.size.y += 18.0
	var w := int(box.size.x)
	var h := int(box.size.y)
	var org := box.position
	var asc := Iso.ground_to_screen(anc)
	var mb := PackedByteArray()
	mb.resize(w * h)
	var tips := {}
	for j in h:
		for i in w:
			var g := Iso.screen_to_ground(org + Vector2(float(i) + 0.5, float(j) + 0.5) - asc)
			var t := g.dot(into)
			var v := g.dot(side_v)
			var av := absf(v)
			if av >= 0.78 and av <= 1.14:
				var s := 1 if v > 0.0 else 0
				var reach := 0.3 + 0.2 * float(_h(e + 3, s, 5) % 3) + (av - 0.78) * 1.1  # (a slanted, splintered end)
				if t >= -0.6 and t <= reach and not (t > reach - 0.14 and _h(i, j, e + 21) % 3 == 0):
					mb[j * w + i] = 1
					if not tips.has(s) or t > float(tips[s].t):
						tips[s] = {"t": t, "i": i, "j": j}
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	_shade(img, mb, w, h, WOOD, WOOD.lightened(0.16), WOOD.darkened(0.2), e + 11)
	for s: int in tips.keys():
		var tip: Dictionary = tips[s]
		var hang := 9 + _h(e + 5, s, 9) % 5
		var x0 := int(tip.i) - 1
		var y0 := int(tip.j) + 1
		for r in hang:
			for cx in 4:
				var x := x0 + cx
				var y := y0 + r
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var edge_px := cx == 0 or cx == 3 or r == hang - 1 or r == 0
				var col := OUTLINE if edge_px else (PLANK_HI if cx == 1 else (PLANK if r % 5 != 4 else PLANK.darkened(0.2)))
				img.set_pixel(x, y, col)
		if int(tip.i) >= 0 and int(tip.i) < w and int(tip.j) + 2 < h:
			img.set_pixel(int(tip.i), int(tip.j) + 2, NAIL)
	var out := {"tex": ImageTexture.create_from_image(img), "off": org}
	_stubs[e] = out
	return out


## The deck node: ground, a sibling of the bridge (see _place_deck).
class BridgeDeck extends Node2D:
	var br: WarBridge = null

	func _draw() -> void:
		var t__ := BPX156.begin()
		_draw__raw()
		BPX156.add(&"d:war_bridge/in", t__)
		BPX156.count(&"nd:war_bridge/in")


	func _draw__raw() -> void:
		if br != null and is_instance_valid(br):
			br._draw_deck(self)


## The near rope rail, a child of the bridge at z 1: in front of the figures.
class BridgeRail extends Node2D:
	var br: WarBridge = null

	func _draw() -> void:
		var t__ := BPX156.begin()
		_draw__raw()
		BPX156.add(&"d:war_bridge/in", t__)
		BPX156.count(&"nd:war_bridge/in")


	func _draw__raw() -> void:
		if br != null and is_instance_valid(br):
			br._draw_rail(self)


## The timber pile (ground units; its own node, so it sorts where it lies): planks stacked in a rack and a few logs, fewer as the crew takes them.
class TimberPile extends Node2D:
	var planks := PILE_PLANKS
	var at := Vector2.ZERO

	func place(g: Vector2, parent: Node) -> TimberPile:
		at = g
		name = "TimberPile"
		position = Iso.ground_to_screen(g).round()
		parent.add_child(self)
		return self

	func set_planks(n: int) -> void:
		if n != planks:
			planks = n
			queue_redraw()

	func _draw() -> void:
		var t__ := BPX156.begin()
		_draw__raw()
		BPX156.add(&"d:war_bridge/in", t__)
		BPX156.count(&"nd:war_bridge/in")


	func _draw__raw() -> void:
		draw_rect(Rect2(-14, -1, 28, 3), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(-12, -4, 3, 4), WarBridge.WOOD_DARK)  # the rack's feet
		draw_rect(Rect2(9, -4, 3, 4), WarBridge.WOOD_DARK)
		for i in planks:
			var row := i / 4
			var col := i % 4
			var x := -10 + col * 5 + (row % 2) * 2
			var y := -5 - row * 3
			draw_rect(Rect2(x, y, 11, 3), WarBridge.PLANK if (i + row) % 2 == 0 else WarBridge.PLANK.darkened(0.14))
			draw_rect(Rect2(x, y, 11, 1), WarBridge.PLANK_HI)
		draw_rect(Rect2(-13, -6, 26, 1), WarBridge.WOOD)
		draw_rect(Rect2(-7, -13 - (planks / 4) * 3, 2, 4), WarBridge.WOOD)
