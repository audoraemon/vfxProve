class_name QuotaLedger
extends RefCounted
## The quota ledger (Tier 1 rework, G4, P5): bounded units in a few sources (a house's coin, a granary's grain), carried off by carriers and
## secured once delivered. The god wins when the quota can no longer be reached (attainable() < quota) and loses once it has been secured
## (secured >= quota). Pure data, no RNG, and nothing here touches a person: a director calls it, and the objective, the HUD tags and the bots
## only read it. A carrier is any key a director picks (a Person, an id string).
##
## Units: a source starts with `units` (at most its `cap`); carry() moves units from a source to a carrier; secure() banks a carrier's load;
## lose_source() and lose_carried() destroy units for good (a fire, a rot, a dead carrier). fill() raises a source back up to its cap (the
## Harvest's grain comes in after 0:00).

const _NO_AT := Vector2.INF

var quota := 0
var secured := 0
var _src: Dictionary = {}  # id -> {"cap": int, "units": int, "at": Vector2}
var _order: Array = []  # source ids in the order added
var _carried: Dictionary = {}  # who -> int
var _won := false  # latched: once the quota is out of reach, or secured, it stays so (a later fill() cannot undo it)
var _lost := false
var _live := false  # the night has begun (a unit moved or was lost): before it, a ledger still being set up is judged by nothing


func _init(p_quota := 0) -> void:
	quota = p_quota


## A source with a cap, holding `units` (cap by default) at a ground point (for the tags).
func add_source(id: Variant, p_cap: int, p_units := -1, p_at := _NO_AT) -> void:
	_latch()  # a verdict already reached stays, whatever this source adds
	_src[id] = {"cap": maxi(p_cap, 0), "units": clampi(p_cap if p_units < 0 else p_units, 0, maxi(p_cap, 0)), "at": p_at}
	if not _order.has(id):
		_order.append(id)


## Raise a source by `n`, never past its cap; returns how many went in.
func fill(id: Variant, n: int) -> int:
	_latch()  # a verdict already reached stays (before this change can undo it)
	if not _src.has(id):
		return 0
	var s: Dictionary = _src[id]
	var put := clampi(n, 0, int(s.cap) - int(s.units))
	s.units = int(s.units) + put
	return put


## `who` takes up to `n` units from the source; returns how many he took.
func carry(id: Variant, who: Variant, n: int) -> int:
	_latch()  # a verdict already reached stays (before this change can undo it)
	_live = true
	if not _src.has(id):
		return 0
	var s: Dictionary = _src[id]
	var took := clampi(n, 0, int(s.units))
	s.units = int(s.units) - took
	if took > 0:
		_carried[who] = int(_carried.get(who, 0)) + took
	return took


## `who`'s load is delivered: it is secured. Returns the units banked.
func secure(who: Variant) -> int:
	_latch()  # a verdict already reached stays (before this change can undo it)
	_live = true
	var n := int(_carried.get(who, 0))
	_carried.erase(who)
	secured += n
	return n


## `from`'s load passes to `to` (a guard takes up a fallen collector's satchel, Mission Cards R10). Returns the units moved.
func hand_over(from: Variant, to: Variant) -> int:
	var n := int(_carried.get(from, 0))
	_carried.erase(from)
	if n > 0:
		_carried[to] = int(_carried.get(to, 0)) + n
	return n


## A source's remaining units are destroyed. Returns the units lost.
func lose_source(id: Variant) -> int:
	_latch()  # a verdict already reached stays (before this change can undo it)
	_live = true
	if not _src.has(id):
		return 0
	var s: Dictionary = _src[id]
	var n := int(s.units)
	s.units = 0
	s.cap = 0  # a destroyed source takes no more grain
	return n


## `who`'s load is destroyed (he died, he dropped it). Returns the units lost.
func lose_carried(who: Variant) -> int:
	_latch()  # a verdict already reached stays (before this change can undo it)
	_live = true
	var n := int(_carried.get(who, 0))
	_carried.erase(who)
	return n


## What the quota can still reach: everything left in the sources, carried, or secured.
func attainable() -> int:
	return left() + carried() + secured


## The god has won: the quota can no longer be reached.
func won() -> bool:
	_latch()
	return _won


## The god has lost: the quota is secured.
func lost() -> bool:
	_latch()
	return _lost


func _latch() -> void:
	if not _live:
		return
	if quota > 0 and attainable() < quota:
		_won = true
	if quota > 0 and secured >= quota:
		_lost = true


## --- read-only accessors (the why-nots, the bots, the tags) ---

func sources() -> Array:
	return _order.duplicate()


func has_source(id: Variant) -> bool:
	return _src.has(id)


func units(id: Variant) -> int:
	return int(_src[id].units) if _src.has(id) else 0


func cap(id: Variant) -> int:
	return int(_src[id].cap) if _src.has(id) else 0


func at(id: Variant) -> Vector2:
	return _src[id].at if _src.has(id) else _NO_AT


## A source's stock as 0-1 of its cap (the ring); 0 for none.
func fraction(id: Variant) -> float:
	return float(units(id)) / float(cap(id)) if cap(id) > 0 else 0.0


## Units in the sources.
func left() -> int:
	var n := 0
	for id in _order:
		n += int(_src[id].units)
	return n


## Units on the road.
func carried() -> int:
	var n := 0
	for who in _carried:
		n += int(_carried[who])
	return n


func carried_by(who: Variant) -> int:
	return int(_carried.get(who, 0))


## Who carries anything now.
func carriers() -> Array:
	return _carried.keys()


## Units short of the quota for the player's side: how far the god still has to cut (attainable minus the most that may be reached).
## 0 once won().
func to_cut() -> int:
	return maxi(attainable() - quota + 1, 0)


## --- the two looks (map tags; a director adds them in tags()) ---

## Coin per source (the Tribute): a gold tag over each house still holding coin, labelled with its coin.
func coin_tags(color: Color, rise := 0.0) -> Array[MapTag]:
	var out: Array[MapTag] = []
	for id in _order:
		if units(id) > 0 and at(id).is_finite():
			out.append(MapTag.place(at(id), color, "%d" % units(id), rise, false))
	return out


## A satchel tag over each carrier (the Tribute): `person_of(who)` gives his body (a DummyEnemy) or null; the label counts his coin.
func satchel_tags(color: Color, person_of: Callable) -> Array[MapTag]:
	var out: Array[MapTag] = []
	for who in _carried:
		var body: Variant = person_of.call(who)
		if body is DummyEnemy and is_instance_valid(body):
			out.append(MapTag.person(body, color, "SATCHEL %d" % int(_carried[who])))
	return out


## A draining fill ring per source (the Harvest): the tag's ring is the source's stock, 1 full to 0 empty; an empty source shows no tag.
func ring_tags(color: Color, rise := 0.0) -> Array[MapTag]:
	var out: Array[MapTag] = []
	for id in _order:
		if cap(id) > 0 and at(id).is_finite():
			var t := MapTag.place(at(id), color, "", rise, false)
			t.ring = fraction(id)
			out.append(t)
	return out
