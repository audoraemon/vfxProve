class_name TrialLedger
extends RefCounted
## The Trial's conditions (Tier 2, Ruling T1). Pure: no Node, no rng, no clock. Task 5B's director feeds it the breaking acts.
## Four categories: the people who accuse (Accuser, deputy, Magistrate, second magistrate: ONE category), the place (platform),
## the crowd, and the accused (Hesta). Each category keeps the set of sign kinds of the DURABLE acts that broke it.
## won() is true when two durably broken categories hold kinds a and b with a != b. Two categories broken by one kind never win.
## A break that does not last (a hold) marks the category broken but not durable and records no kind. restored() clears everything
## of that category (a replacement arrived, or the rebuild finished): the old acts no longer count.

enum Cat { PEOPLE, PLACE, CROWD, ACCUSED }

var _durable := {}  # Cat -> bool
var _kinds := {}  # Cat -> Array[StringName]


func _init() -> void:
	for c in Cat.values():
		_durable[c] = false
		_kinds[c] = [] as Array[StringName]


## Result: &"broken" (a hold: the category is broken only while it holds; nothing is recorded and it never counts), &"durable" (the first durable
## break of the category), &"no_kind" (an act with no sign kind, e.g. cloak: nothing counts), &"already" (the category is already durably broken;
## a new durable kind is still recorded, so "already" can still change won(): a caller re-reads won() after every broke()).
func broke(cat: Cat, kind: StringName, durable: bool) -> StringName:
	if kind == &"":
		return &"no_kind"
	if _durable[cat]:
		if durable:
			_add_kind(cat, kind)
		return &"already"
	if not durable:
		return &"broken"
	_durable[cat] = true
	_add_kind(cat, kind)
	return &"durable"


func restored(cat: Cat) -> void:
	_durable[cat] = false
	var k: Array[StringName] = []
	_kinds[cat] = k


func durable(cat: Cat) -> bool:
	return _durable[cat]


func kinds(cat: Cat) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_kinds[cat])
	return out


func won() -> bool:
	var cats: Array = []
	for c in Cat.values():
		if _durable[c]:
			cats.append(c)
	for i in cats.size():
		for j in range(i + 1, cats.size()):
			for a in _kinds[cats[i]]:
				for b in _kinds[cats[j]]:
					if a != b:
						return true
	return false


func _add_kind(cat: Cat, kind: StringName) -> void:
	if not _kinds[cat].has(kind):
		_kinds[cat].append(kind)
