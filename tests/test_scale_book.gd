extends RefCounted
## ScaleBook (Mission Cards §5): the tier profiles and their lookups, and Tier 1's hooks staying plain.


static func run(t) -> void:
	t.check(ScaleBook.profile("warning", 1).has("card_lines"), "warning has a tier 1 row")
	t.check(ScaleBook.profile("warning", 3).is_empty(), "no tier 3 row")
	t.check(ScaleBook.knobs(ScaleBook.profile("warning", 2)) == {"escorts_per_watchman": 1}, "the warning's tier 2 row: one escort per watchman")
	t.check(ScaleBook.top_tier("feud") == 2, "a Tier 2 family's top is its own tier")
	t.check(ScaleBook.top_tier("warning") == 2, "warning tops at 2")
	t.check(ScaleBook.play_tier("warning", 2) == 2, "warning plays at 2 when raised")
	t.check(ScaleBook.play_tier("feud", 1) == 2, "never below own tier")
	_supported_two(t)
	t.check(ScaleBook.supported(1), "floor 1 always supported")
	t.check(ScaleBook.knobs({"card_lines": [], "towns": [], "info": {}, "escorts_per_watchman": 1}) == {"escorts_per_watchman": 1}, "knobs strip the display keys")
	var p := ScaleBook.profile("warning", 1)
	p["card_lines"].append("x")
	t.check(ScaleBook.card_lines("warning", 1).size() == 2, "profile() returns a copy")
	for tier in [1, 2]:
		for id in TierBook.missions(tier):
			t.check(ScaleBook.card_lines(id, tier).size() == 2, "%s has two card lines at its own tier %d" % [id, tier])
	t.check(ScaleBook.top_tier("feud", "capital") == 2, "own tier holds in any town")
	for id in TierBook.missions(1):
		var m := TierBook.board(id)
		t.check(not m.tune.is_valid(), "%s at tier 1 installs no tune" % id)
	t.check(TierBook.board("tax_collector", null, 2).stretch == 1.0, "the Tribute hook keeps stretch 1.0 at tier 2")
	_install_knobs(t)


## install_knobs sets a knob on the director and keeps a tune that was already there.
static func _install_knobs(t) -> void:
	var m := MissionDef.new()
	var ran := [false]
	m.tune = func(_d: MissionDirector) -> void:
		ran[0] = true
	ScaleBook.install_knobs(m, {"card_lines": ["a", "b"], "stretch": 2.5})
	var d := MissionDirector.new()
	m.tune.call(d)
	t.check(is_equal_approx(d.stretch, 2.5), "install_knobs sets the knob on the director")
	t.check(ran[0], "install_knobs keeps the tune that was already there")
	var plain := MissionDef.new()
	ScaleBook.install_knobs(plain, {"card_lines": ["a", "b"]})
	t.check(not plain.tune.is_valid(), "no knobs installs no tune")


## Mission Cards Task 14: with the five Tier 1 families' Tier 2 rows in, floor 2 is playable on the tables alone (no seam); floor 3 is not.
static func _supported_two(t) -> void:
	ScaleBook.force_supported = -1
	t.check(ScaleBook.supported(2), "floor 2 supported by the five Tier 2 rows")
	t.check(not ScaleBook.supported(3), "floor 3 unsupported: no Tier 3 rows yet")
	for id in TierBook.missions(1):
		t.check(ScaleBook.top_tier(id) == 2 and ScaleBook.top_tier(id, "capital") == 1, "%s tops at II in Aldermere, I in the Capital" % id)
