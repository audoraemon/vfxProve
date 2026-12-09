class_name SignTests
extends RefCounted
## Which test a sign a mortal saw is (S19, R20, R21): a WONDER or a FEAR, or none. Moved out of MaskDirector.test_of (Tier 2 review, Task B) so
## The Usurper's councillors read the same rule. Pure: reads the event and the Rules' casts only; changes nothing.
##
## - A body, a fire, a wonder, a lift (VANISHING, R20) or fallen goods (a Windfall in goods mode) is a WONDER.
## - Else a loud power, madness, the underworld, plague (B1) or a wall (No Leaving, R21) is a FEAR -- but Breath's air alone is none
##   (BODY_ONLY, R21: its body is the test).

## Signs whose air is no test, only the body they leave (R21: Breath's choking kills CHOKE s after it lands).
const BODY_ONLY := ["breath"]


## The test the WitnessLog event `e` is: &"wonder", &"fear" or &"" for none. `rules` (may be null) answers whether a Windfall fell as goods.
static func test_of(e: Dictionary, rules: Rules) -> StringName:
	var kind: StringName = e.get("kind", &"")
	if kind == &"":
		return &""
	var body := false
	for v: Variant in e.get("victims", []):
		body = body or is_instance_valid(v)
	if body or kind == &"fire" or kind == &"wonder" or kind == &"vanishing" or goods(e, rules):
		return &"wonder"
	var key := String(e.get("key", ""))
	if BODY_ONLY.has(key):
		return &""
	if kind in [&"madness", &"underworld", &"plague", &"wall"] or (key != "" and not PowerBook.is_quiet(key)):
		return &"fear"
	return &""


## A Windfall in goods mode (its crates fall): read from the newest Windfall cast's effect on `rules`' books.
static func goods(e: Dictionary, rules: Rules) -> bool:
	if String(e.get("key", "")) != "windfall" or rules == null:
		return false
	for i in range(rules._casts.size() - 1, -1, -1):
		var c: Dictionary = rules._casts[i]
		if String(c.get("key", "")) != "windfall":
			continue
		var fx: Variant = c.get("fx")
		return is_instance_valid(fx) and "cargo" in (fx as Object) and String((fx as Object).get("cargo")) == "goods"
	return false
