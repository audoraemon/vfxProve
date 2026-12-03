class_name FeudLedger
extends RefCounted
## The Feud's grudge rules (Tier 2 plan 2). Pure: no Node, no rng, no clock. The director feeds it acts (blamed, attack, shame).
## Each act of a NEW kind in a district adds ACT grudge; the same kind again adds nothing, so two kinds are needed for a brawl at
## BRAWL_AT. One event acts on a district once (Review Focus 1). A brawled district stays brawled. seal() is the Concord: nothing rises.
## Ruling F1: a district calmed to 0 forgets its kinds (Recovery is possible); halving keeps them.
## offer() results: raised, brawl, same_kind, no_kind, spent, brawled, sealed.

const ACT := 50.0
const BRAWL_AT := 100.0
const NEED_BRAWLS := 2

var _grudge: Array[float] = []
var _kinds: Array = []  # per district: Array[StringName]
var _events: Array = []  # per district: Dictionary of event ids already offered
var _brawled: Array[bool] = []
var _sealed := false


func setup(districts: int) -> FeudLedger:
	_grudge.clear()
	_kinds.clear()
	_events.clear()
	_brawled.clear()
	_sealed = false
	for _i in districts:
		_grudge.append(0.0)
		var k: Array[StringName] = []
		_kinds.append(k)
		_events.append({})
		_brawled.append(false)
	return self


func offer(district: int, act: StringName, kind: StringName, event_id: int) -> StringName:
	if _sealed:
		return &"sealed"
	if _brawled[district]:
		return &"brawled"
	if _events[district].has(event_id):
		return &"spent"
	_events[district][event_id] = act
	if kind == &"":
		return &"no_kind"
	if _kinds[district].has(kind):
		return &"same_kind"
	_kinds[district].append(kind)
	_grudge[district] += ACT
	if _grudge[district] >= BRAWL_AT:
		_brawled[district] = true
		return &"brawl"
	return &"raised"


func calm(district: int, amount: float) -> void:
	if _brawled[district]:
		return
	_grudge[district] = maxf(0.0, _grudge[district] - amount)
	if _grudge[district] <= 0.0:
		_kinds[district].clear()


func halve_all() -> void:
	for i in _grudge.size():
		if not _brawled[i]:
			_grudge[i] *= 0.5


func seal() -> void:
	_sealed = true


func grudge(d: int) -> float:
	return _grudge[d]


func kinds(d: int) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_kinds[d])
	return out


func brawled(d: int) -> bool:
	return _brawled[d]


func brawls() -> int:
	var n := 0
	for b in _brawled:
		if b:
			n += 1
	return n


func won() -> bool:
	return brawls() >= NEED_BRAWLS
