class_name UsurperLedger
extends RefCounted
## The Usurper's command and accusation rules (Tier 2, spec 5.4). Pure: no Node, no rng, no clock. The director reports each fall.
## fall(rival, how, kind, alibi) -> out | excused | accused | already_out | none (kind &"" is a cloak: no fall, nothing recorded).
## - The first death or vanishing of a natural kind (SignKinds.natural) is excused; a second natural one is no_accident.
## - Any other death or vanishing without an alibi is no_alibi.
## - Both rivals out by the same kind, by any means, is same_hand whatever the alibi.
## - Disgrace and unfit bring no accusation of their own.
## Freeing Oren (Ruling R3): a same_hand accusation clears only for an act of a third kind, one that took neither rival (freed(kind));
## no_alibi and no_accident clear on any freed(). The first accusation stands until freed; same_hand replaces an earlier reason.

const RIVALS := [&"vey", &"brask"]

var _kind := {}  # rival -> the sign kind that took him out
var _natural_deaths := 0
var _accused := false
var _why: StringName = &""


func fall(rival: StringName, how: StringName, kind: StringName, alibi: bool) -> StringName:
	if kind == &"" or not RIVALS.has(rival):
		return &"none"
	if _kind.has(rival):
		return &"already_out"
	_kind[rival] = kind
	var why: StringName = &""
	if how == &"death" or how == &"vanish":
		if SignKinds.natural(kind):
			_natural_deaths += 1
			if _natural_deaths > 1:
				why = &"no_accident"
		elif not alibi:
			why = &"no_alibi"
	if _kind.size() == 2 and _kind[&"vey"] == _kind[&"brask"]:
		why = &"same_hand"
	if why != &"":
		_accused = true
		_why = why  # a later reason (same_hand) replaces an earlier one
		return &"accused"
	if (how == &"death" or how == &"vanish") and SignKinds.natural(kind):
		return &"excused"
	return &"out"


func out(rival: StringName) -> bool:
	return _kind.has(rival)


## The rival that fell first, or &"" if none has.
func first_out() -> StringName:
	for r in _kind:  # insertion order
		return r
	return &""


## The sign kind that took `rival` out, or &"" if he is not out.
func kind_of(rival: StringName) -> StringName:
	return _kind.get(rival, &"")


func accused() -> bool:
	return _accused


func accused_why() -> StringName:
	return _why


## Oren is freed on the march. A same_hand accusation needs `kind`: an act of a third kind (not &"", not a kind that took either
## rival); otherwise it stays. Returns whether Oren is now clear.
func freed(kind: StringName = &"") -> bool:
	if not _accused:
		return true
	if _why == &"same_hand" and (kind == &"" or kind == _kind.get(&"vey", &"") or kind == _kind.get(&"brask", &"")):
		return false
	_accused = false
	_why = &""
	return true


func won(oren_alive: bool) -> bool:
	return oren_alive and _kind.size() == 2 and not _accused
