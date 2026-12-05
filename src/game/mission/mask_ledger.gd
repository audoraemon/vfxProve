class_name MaskLedger
extends RefCounted
## The Mask's tells (Tier 2). Pure: no Node logic, no rng, no clock. The director (Task 3B) feeds it one test per group per event.
## A suspect who saw a test reacts per REACT (fear, wonder). One who reacts like a PLAIN person in a test is CLEARED for good.
## Ruling M2: a group reacts once to each sign kind; a later test of a kind it already saw is same_kind and changes nothing, so two
## signs of one kind (Breath's air and body, both DEATH) can never unmask anyone. Unmasked = the one suspect of the group left
## uncleared after reacting in a fear test and a wonder test (of different kinds, by the rule above).
## Results: tested, same_kind, too_few (not every living member of the group saw it: R27, nothing is recorded, the kind is not used up), no_kind (cloak or an unknown power).

enum Role { PLAIN, TIMID, ALOOF, EYE }

## What each role does at (fear, wonder). Plain folk run home and stare; the timid run for the Temple at a fear but stare;
## the aloof run home but pass a wonder by; an Eye runs for the Temple at a fear and passes a wonder by.
const REACT := {
	Role.PLAIN: [&"home", &"stare"],
	Role.TIMID: [&"temple", &"stare"],
	Role.ALOOF: [&"home", &"pass"],
	Role.EYE: [&"temple", &"pass"],
}
const MIN_SEEN := 2  # kept for the policies' first aim and the why-not floor; the ledger itself wants every living member (R27)

var _groups: Array = []
var _roles: Dictionary = {}  # instance id -> Role
var _cleared: Dictionary = {}  # instance id -> true
var _kinds: Array[Dictionary] = []  # per group: sign kinds it has reacted to
var _reacted: Dictionary = {}  # instance id -> {fear, wonder} -> true once that suspect reacted in that test
var _done: Array[Dictionary] = []  # per group: {fear, wonder} -> true once that test ran


func setup(groups: Array, roles: Dictionary) -> MaskLedger:
	_groups = groups
	_roles = roles
	_cleared.clear()
	_reacted.clear()
	_kinds.clear()
	_done.clear()
	for _i in groups.size():
		_kinds.append({})
		_done.append({})
	return self


func test(group: int, test: StringName, kind: StringName, seen: Array[Person]) -> Dictionary:
	var out := {"result": &"no_kind", "reactions": {}}
	if kind == &"" or (test != &"fear" and test != &"wonder"):
		return out
	var mine: Array[Person] = []
	var living := 0
	for p: Variant in _groups[group]:
		if not (is_instance_valid(p) and (p as Person).is_alive()):
			continue
		living += 1
		if seen.has(p):
			mine.append(p as Person)
	if living == 0 or mine.size() < living:  # R27: every living member must have seen it
		out.result = &"too_few"
		return out
	if (_kinds[group] as Dictionary).has(kind):
		out.result = &"same_kind"
		return out
	_kinds[group][kind] = true
	_done[group][test] = true
	var idx := 0 if test == &"fear" else 1
	var plain: StringName = REACT[Role.PLAIN][idx]
	for p in mine:
		var id := p.get_instance_id()
		var r: StringName = REACT[_roles.get(id, Role.PLAIN)][idx]
		out.reactions[id] = r
		(_reacted.get_or_add(id, {}) as Dictionary)[test] = true
		if r == plain:
			_cleared[id] = true
	out.result = &"tested"
	return out


func cleared(p: Person) -> bool:
	return _cleared.has(p.get_instance_id())


## The suspects of `group` not yet cleared, in group order.
func candidates(group: int) -> Array[Person]:
	var out: Array[Person] = []
	for p: Variant in _groups[group]:
		if is_instance_valid(p) and not cleared(p as Person):  # a member freed since the last test is nobody (the group's array is the director's, pruned on a sign)
			out.append(p as Person)
	return out


## True for the one suspect left in a group that has had both a fear test and a wonder test.
func unmasked(p: Person) -> bool:
	for g in _groups.size():
		if (_groups[g] as Array).has(p):
			if not (_done[g].has(&"fear") and _done[g].has(&"wonder")):
				return false
			var seen: Dictionary = _reacted.get(p.get_instance_id(), {})
			if not (seen.has(&"fear") and seen.has(&"wonder")):
				return false  # left by elimination without seeing both tests: no proof
			var c := candidates(g)
			return c.size() == 1 and c[0] == p
	return false


## Whether `p` still wears his mask (R19): not unmasked. Every innocent always does; an Eye until both tests of his group unmask him.
func masked(p: Person) -> bool:
	return not unmasked(p)


## Group `g` has had a `test` (&"fear" or &"wonder") of any kind (a read for the policies).
func tested(group: int, test: StringName) -> bool:
	return group >= 0 and group < _done.size() and (_done[group] as Dictionary).has(test)


## Group `g` has already reacted to a sign of `kind` (a read for the director's why-not words).
func has_seen(group: int, kind: StringName) -> bool:
	return group >= 0 and group < _kinds.size() and (_kinds[group] as Dictionary).has(kind)
