class_name OmensLedger
extends RefCounted
## The Three Omens' sign rules (Tier 2). Pure: no Node, no rng, no clock (it reads e.time). Task 5's director feeds it WitnessLog events.
## A crowd believes when 4+ of its members saw an unnatural sign no priest explained, or a natural sign (SignKinds.natural) that closes
## a pair: an opener of a different kind within PAIR_SECONDS before it. A believing crowd is final. Two crowds never share a kind.
## The director's member arrays are held BY REFERENCE and mutated in place by the director (people join, leave, die); the ledger
## counts witnesses against them at each offer(), so never copy them in.
## Results: believe, opened, pending, held_kind, too_few, other_crowd (the event went to a bigger crowd; no banner, no change).
## interrupted() with nothing pending returns &"none". Crowds that already believe are skipped by offer() (no result entry).

const NEED_WITNESSES := 4
const PAIR_SECONDS := 30.0

var _members: Array = []
var _kind: Array[StringName] = []
var _pending: Array[Dictionary] = []  # per crowd: the event awaiting the priest's explanation, {} if none
var _opener: Array[Dictionary] = []  # per crowd: {kind, time} of the last sign that did not convince, {} if none


func setup(crowds: Array) -> OmensLedger:
	_members = crowds
	_kind.clear()
	_pending.clear()
	_opener.clear()
	for _i in crowds.size():
		_kind.append(&"")
		_pending.append({})
		_opener.append({})
	return self


func offer(e: Dictionary, priest_free: Array[bool]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var counts: Array[int] = []
	var best := -1
	for i in _members.size():
		var n := _count(e, i)
		counts.append(n)
		if _kind[i] == &"" and n >= NEED_WITNESSES and (best < 0 or n > counts[best]):
			best = i  # strict >: ties stay with the lower index
	for i in _members.size():
		if counts[i] == 0 or _kind[i] != &"":
			continue  # unseen, or a crowd that already believes (final)
		if best < 0:
			out.append({"crowd": i, "result": &"too_few"})
		elif i == best:
			if i < priest_free.size() and priest_free[i]:
				_pending[i] = e  # a newer sign replaces the pending one; the director restarts its timer
				out.append({"crowd": i, "result": &"pending"})
			else:
				_pending[i] = {}
				out.append(_apply(i, e))
		else:
			out.append({"crowd": i, "result": &"other_crowd"})
	return out


## The priest explained the pending sign: it counts for nothing and leaves no opener of its own. An earlier, unexplained opener stays.
## A copy of crowd `i`'s opener: {kind, time}, or {} if none.
func opener(crowd: int) -> Dictionary:
	return (_opener[crowd] as Dictionary).duplicate()


func explained(crowd: int) -> void:
	_pending[crowd] = {}


## The priest stopped being free before the 5 s ran out: the pending sign counts as if he were away.
func interrupted(crowd: int) -> Dictionary:
	var p: Dictionary = _pending[crowd]
	if p.is_empty():
		return {"crowd": crowd, "result": &"none"}
	_pending[crowd] = {}
	return _apply(crowd, p)


func kind_of(crowd: int) -> StringName:
	return _kind[crowd]


func believers() -> int:
	var n := 0
	for k in _kind:
		if k != &"":
			n += 1
	return n


func won() -> bool:
	return believers() >= 3


func _count(e: Dictionary, crowd: int) -> int:
	var n := 0
	var members: Array = _members[crowd]
	for w in e.get("witnesses", []):
		if is_instance_valid(w) and members.has(w):
			n += 1
	return n


## What a sign of `kind` at `time` does for `crowd` with its priest away -- the one rule (_apply() acts on it; the why-not banners ask it,
## OmensDirector.why_not): &"opened" (a natural sign with no pair to close), &"held_kind" (another crowd holds the kind) or &"believe". Changes nothing.
func peek(crowd: int, kind: StringName, time: float) -> StringName:
	var closes := true  # an unnatural sign needs no pair
	if SignKinds.natural(kind):
		var op: Dictionary = _opener[crowd]
		closes = not op.is_empty() and op.kind != kind and time - float(op.time) <= PAIR_SECONDS
	if not closes:
		return &"opened"
	return &"held_kind" if _held(kind, crowd) else &"believe"


## Whether another crowd than `except` believes `kind`.
func _held(kind: StringName, except: int) -> bool:
	for i in _kind.size():
		if i != except and _kind[i] == kind:
			return true
	return false


## The priest is away (or was interrupted): decide what the sign does for this crowd.
func _apply(crowd: int, e: Dictionary) -> Dictionary:
	var kind: StringName = e.get("kind", &"")
	var time: float = e.get("time", 0.0)
	var how := peek(crowd, kind, time)
	if how != &"believe":
		_opener[crowd] = {"kind": kind, "time": time}  # it did not convince them, so it still counts as a sign for 30 s
		return {"crowd": crowd, "result": how}
	_kind[crowd] = kind
	_opener[crowd] = {}
	_pending[crowd] = {}
	return {"crowd": crowd, "result": &"believe"}
