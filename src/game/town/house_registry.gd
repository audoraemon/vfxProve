class_name HouseRegistry
extends RefCounted
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md section 3): the one place that knows who lives where
## and who is inside each dwelling and shelter, and so each house's state (EMPTY, FEW, HALF, FULL, DEAD, FLED). Pure reads of
## the crowd: no random number, no write to any person or building. Town.attach_houses() builds it in the DAY and NIGHT looks
## (HouseLife.on) once the crowd has spawned and hands it to the crowd (Crowd.houses); HouseLife steps it.
##
## A dwelling is a house a family lives in: Aldermere's HOUSE-kind houses with no art tag or a townhouse's (RuinWish.fits(s,
## "house")), and the Capital's plots of the sets people live in (CapitalPlots.HOMES). A shelter is what ShelterManager takes in
## (the temple, the barracks, the taverns, the workshop, the townhouses: a townhouse is both).

enum State { EMPTY, FEW, HALF, FULL, DEAD, FLED }

## A citizen's house (spec 3): in a city that deals its people by shares into every house (Aldermere: CityDef.spawn_roles()
## empty), the house Crowd.spawn() dealt it (its profile.family indexes the role-house buildings in field order), when that is a
## dwelling, a farmer at his barn excepted. Measuring would not do there: home points snap to the walk grid's cells and the
## houses stand close, so about one in eight homes lies nearer a neighbour's door. In a city that deals by district (the
## Capital), the dwelling whose door point, snapped to walkable ground as the crowd snaps its anchors, is the home; else (and
## for anyone adopted later) the dwelling whose door point is nearest the home within HOME_REACH ground units.
const HOME_REACH := 2.0
## How often step() looks at the crowd (deaths, who is in).
const HZ := 4.0
## How far in front of its footprint a building's door point stands (Crowd._profile(), TownLayout and CapitalCity anchors()).
const FRONT := 0.35

## A person's count changed for a house at a poll: in (night indoors, sick at home, resting, or sheltering) or out again.
signal went_in(s: Structure, p: Person)
signal came_out(s: Structure, p: Person)

var crowd: Crowd
var env: EnvironmentField
var _dwellings: Array[Structure] = []
var _shelters: Array[Structure] = []
## Every building a home point can stand before (a house of any kind, a Capital plot, a shelter): the nearest one wins, so a
## family dealt a tavern or a barn is never given the dwelling next door.
var _fronts: Array[Structure] = []
## Structure -> Array of {"id": int, "p": Object}: its residents as dealt (a ref may be freed since; read through _valid()).
var _members := {}
## Structure -> its resident count as dealt (the capacity of a lived-in dwelling).
var _count := {}
## Structure -> its door point (the residents' home, else its front centre).
var _door := {}
## Person instance id -> Structure.
var _house := {}
## Structure -> {instance id: true}: residents who died, and who escaped the town, in this mission.
var _dead := {}
var _fled := {}
## Instance id -> [Structure, Person]: who counted inside at the last poll.
var _in := {}
var _poll_in := 0.0


func setup(field: EnvironmentField, crowd_: Crowd) -> HouseRegistry:
	env = field
	crowd = crowd_
	for s in env.structures():
		if dwelling(s):
			_dwellings.append(s)
		if ShelterManager.is_shelter(s):
			_shelters.append(s)
		if s.kind == Structure.Kind.HOUSE or s.role in [&"house", CapitalPlots.ROLE] or ShelterManager.is_shelter(s):
			_fronts.append(s)
	for s in _dwellings:
		_members[s] = []
		_count[s] = 0
		_dead[s] = {}
		_fled[s] = {}
	var dealt: Array[Structure] = []
	var by_snap := {}
	if City.current().spawn_roles().is_empty():
		for s in env.structures():
			if s.role == &"house":
				dealt.append(s)
	else:
		for s in _dwellings:
			var g := _front(s)
			if crowd._grid != null and not crowd._grid.walkable(g):
				g = crowd._grid.nearest_walkable(g)
			if not by_snap.has(g):
				by_snap[g] = s
	for p in crowd.citizens:
		if not is_instance_valid(p) or p.profile == null:
			continue
		var s: Structure = null
		if not dealt.is_empty():
			var fam := p.profile.family
			var barn := _nearest_front(p.profile.home)
			var farmer := p.profile.role == CitizenProfile.Role.FARMER and barn != null and barn.role == &"farm"
			if fam >= 0 and fam < dealt.size() and not farmer and _members.has(dealt[fam]):
				s = dealt[fam]
		else:
			s = by_snap.get(p.profile.home) as Structure
			if s == null:
				s = dwelling_at(p.profile.home)
		if s != null:
			_add(p, s)
	if not crowd.escaped.is_connected(_on_escaped):
		crowd.escaped.connect(_on_escaped)
	_in = _who_is_in()
	return self


## Whether `s` is a dwelling (see the class note).
static func dwelling(s: Structure) -> bool:
	if not is_instance_valid(s):
		return false
	return (s.role == &"house" and s.kind == Structure.Kind.HOUSE and s.art_tag in [&"", &"townhouse"]) \
		or (s.role == CapitalPlots.ROLE and s.art_tag in CapitalPlots.HOMES)


## A citizen arrived after setup() (a mission's visitors or refugees): it lives in the dwelling before its home, if any. Its house.
func adopt(p: Person) -> Structure:
	if not is_instance_valid(p) or p.profile == null or _house.has(p.get_instance_id()):
		return house_of(p)
	var s := dwelling_at(p.profile.home)
	if s != null:
		_add(p, s)
	return s


## The dwelling whose door point is nearest `at` within HOME_REACH, measured among every building a home can stand before; null
## when none is that near or the nearest is no dwelling.
func dwelling_at(at: Vector2) -> Structure:
	var best := _nearest_front(at)
	return best if best != null and _members.has(best) else null


func _nearest_front(at: Vector2) -> Structure:
	var best: Structure = null
	var best_d := HOME_REACH
	for s in _fronts:
		if not is_instance_valid(s):
			continue
		var d := _front(s).distance_to(at)
		if d <= best_d:
			best_d = d
			best = s
	return best


func _add(p: Person, s: Structure) -> void:
	if (_members[s] as Array).is_empty():
		_door[s] = p.profile.home
	(_members[s] as Array).append({"id": p.get_instance_id(), "p": p})
	_count[s] = int(_count[s]) + 1
	_house[p.get_instance_id()] = s


## Dwellings, then the shelters that are not dwellings too; only those still in the world.
func houses() -> Array[Structure]:
	var out: Array[Structure] = []
	for s in _dwellings:
		if is_instance_valid(s):
			out.append(s)
	for s in _shelters:
		if is_instance_valid(s) and not _members.has(s):
			out.append(s)
	return out


func is_dwelling(s: Structure) -> bool:
	return is_instance_valid(s) and _members.has(s)


func is_shelter(s: Structure) -> bool:
	return is_instance_valid(s) and _shelters.has(s)


## Its residents still in the world, living or not (a freed one is left out).
func residents(s: Structure) -> Array[Person]:
	var out: Array[Person] = []
	if not is_instance_valid(s) or not _members.has(s):
		return out
	for m: Dictionary in _members[s]:
		if is_instance_valid(m.p):
			out.append(m.p as Person)
	return out


## The dwelling `p` lives in, or null.
func house_of(p: Person) -> Structure:
	if not is_instance_valid(p):
		return null
	var s: Variant = _house.get(p.get_instance_id())
	return s as Structure if is_instance_valid(s) else null


## How many are inside `s` (spec 3): its shelter occupants, plus its residents kept indoors for the night, sick at home or resting
## indoors. The trapped are not inside (trapped()).
func inside(s: Structure) -> int:
	if not is_instance_valid(s):
		return 0
	var n := 0
	if _shelters.has(s) and crowd.shelters != null:
		n += crowd.shelters.occupants(s)
	for p in residents(s):
		if _resident_in(p):
			n += 1
	return n


## The scale for "full": a lived-in dwelling's resident count; else a shelter's ShelterManager.capacity(); else 1. Never 0.
func capacity(s: Structure) -> int:
	if is_instance_valid(s) and int(_count.get(s, 0)) > 0:
		return int(_count[s])
	if is_shelter(s):
		return maxi(ShelterManager.capacity(s), 1)
	return 1


## Its state: DEAD (every resident died, at least one in this mission) and FLED (every living resident escaped the town) first,
## then by inside / capacity: EMPTY at 0, FULL at capacity or more, HALF from a third, else FEW.
func state(s: Structure) -> int:
	if not is_instance_valid(s):
		return State.EMPTY
	if _members.has(s):
		_refresh(s)
		var total := int(_count[s])
		var dead := (_dead[s] as Dictionary).size()
		var fled := (_fled[s] as Dictionary).size()
		if total > 0 and dead >= total:
			return State.DEAD
		if fled > 0 and dead + fled >= total:
			return State.FLED
	var n := inside(s)
	var cap := capacity(s)
	if n <= 0:
		return State.EMPTY
	if n >= cap:
		return State.FULL
	if n * 3 >= cap:
		return State.HALF
	return State.FEW


## Windows lit of `slots` (spec 4): none when nobody is inside, else at least one, in proportion, never more than `slots`.
func lit(s: Structure, slots: int) -> int:
	var n := inside(s)
	if n <= 0 or slots <= 0:
		return 0
	return mini(maxi(1, ceili(float(slots) * n / capacity(s))), slots)


## How many are trapped under its rubble (RescueManager).
func trapped(s: Structure) -> int:
	if not is_instance_valid(s) or crowd.rescue == null:
		return 0
	return crowd.rescue.trapped_at(s)


## Whether anyone sheltering in `s` came in frightened (ShelterManager.fright_shelter(): not sent in calm by a hallowed house or
## the rain).
func frightened(s: Structure) -> bool:
	if not is_shelter(s) or crowd.shelters == null or not crowd.shelters.shelters.has(s):
		return false
	for p in crowd.shelters.shelters[s].inside:
		if is_instance_valid(p) and crowd.shelters.fright_shelter(p):
			return true
	return false


## Its front centre (ground units): its residents' home when it has residents, else FRONT in front of its footprint's middle.
func door_point(s: Structure) -> Vector2:
	if _door.has(s):
		return _door[s]
	return _front(s) if is_instance_valid(s) else Vector2.INF


## At HZ: records deaths, then emits came_out and went_in for every person whose count changed since the last poll.
func step(dt: float) -> void:
	_poll_in -= dt
	if _poll_in > 0.0:
		return
	_poll_in = 1.0 / HZ
	for s in _dwellings:
		if is_instance_valid(s):
			_refresh(s)
	var now := _who_is_in()
	for id: int in _in:
		var was: Array = _in[id]
		if now.has(id) and (now[id] as Array)[0] == was[0]:
			continue
		if is_instance_valid(was[0]) and is_instance_valid(was[1]):
			came_out.emit(was[0], was[1])
	for id: int in now:
		var at: Array = now[id]
		if _in.has(id) and (_in[id] as Array)[0] == at[0]:
			continue
		went_in.emit(at[0], at[1])
	_in = now


## Lets go of the crowd and every structure (Town.teardown()).
func release() -> void:
	if is_instance_valid(crowd) and crowd.escaped.is_connected(_on_escaped):
		crowd.escaped.disconnect(_on_escaped)
	_dwellings.clear()
	_shelters.clear()
	_fronts.clear()
	_members.clear()
	_count.clear()
	_door.clear()
	_house.clear()
	_dead.clear()
	_fled.clear()
	_in.clear()


func _front(s: Structure) -> Vector2:
	return Vector2(s.center().x, s.footprint.end.y + FRONT)


static func _resident_in(p: Person) -> bool:
	return p.is_alive() and (p.night_indoors or (p.home_sick and p.inside) or p.rest_indoors)


## Instance id -> [house, person] for everyone counted inside now.
func _who_is_in() -> Dictionary:
	var out := {}
	for s in _dwellings:
		if not is_instance_valid(s):
			continue
		for p in residents(s):
			if _resident_in(p):
				out[p.get_instance_id()] = [s, p]
	if crowd.shelters != null:
		for s in _shelters:
			if not is_instance_valid(s) or not crowd.shelters.shelters.has(s):
				continue
			for p in crowd.shelters.shelters[s].inside:
				if is_instance_valid(p) and (p as Person).is_alive():
					out[p.get_instance_id()] = [s, p]
	return out


## Writes down the residents of `s` who died: dead now, or freed without escaping.
func _refresh(s: Structure) -> void:
	var dead: Dictionary = _dead[s]
	var fled: Dictionary = _fled[s]
	for m: Dictionary in _members[s]:
		if dead.has(m.id) or fled.has(m.id):
			continue
		if not is_instance_valid(m.p) or not (m.p as Person).is_alive():
			dead[m.id] = true


func _on_escaped(p: Person) -> void:
	if not is_instance_valid(p):
		return
	var s: Variant = _house.get(p.get_instance_id())
	if s != null and _fled.has(s):
		(_fled[s] as Dictionary)[p.get_instance_id()] = true
