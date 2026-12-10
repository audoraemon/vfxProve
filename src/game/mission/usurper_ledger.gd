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
## Tier 2 review (spec 3.1-3.2): a rival who falls in a sworn man's sight is replaced by the director and never reported here; the win needs the
## council's vote besides (won(oren_alive, seated)); ready() is both out with Oren free.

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
	var why := peek(rival, how, kind, alibi)
	_kind[rival] = kind
	if (how == &"death" or how == &"vanish") and SignKinds.natural(kind):
		_natural_deaths += 1
	if why != &"":
		_accused = true
		_why = why  # a later reason (same_hand) replaces an earlier one
		return &"accused"
	if (how == &"death" or how == &"vanish") and SignKinds.natural(kind):
		return &"excused"
	return &"out"


## The accusation fall() would bring for this fall (&"same_hand", &"no_alibi", &"no_accident"), &"" for none. Records nothing: the director's
## why-not banners ask it before a cast lands. &"" too for a fall fall() would not take (no kind, an unknown rival, one already out).
func peek(rival: StringName, how: StringName, kind: StringName, alibi: bool) -> StringName:
	if kind == &"" or not RIVALS.has(rival) or _kind.has(rival):
		return &""
	for other: StringName in RIVALS:
		if other != rival and _kind.get(other, &"") == kind:
			return &"same_hand"
	if how == &"death" or how == &"vanish":
		if SignKinds.natural(kind):
			return &"no_accident" if _natural_deaths >= 1 else &""
		if not alibi:
			return &"no_alibi"
	return &""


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


## Both rivals out of command with Oren alive and free of any accusation: the council may name him (Tier 2 review, spec 3.2; the old won()).
func ready(oren_alive: bool) -> bool:
	return oren_alive and _kind.size() == 2 and not _accused


## The night is won: ready() and the council's vote has seated Oren (the user's rule, decisions 2026-12-07).
func won(oren_alive: bool, seated: bool) -> bool:
	return ready(oren_alive) and seated
