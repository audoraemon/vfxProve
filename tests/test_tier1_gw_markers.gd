extends RefCounted
## Tier 1 rework groundwork G3 (stubs and markers): TierBook.board() reaches each mission's <m>_board.gd, which is a no-op until its branch fills
## it, and every policy file carries the god gate's markers (`const BOARD`, `const IDLE_MAX`).

const POLICIES := {
	"warning": "res://tools/dev/routes/god_t1/warning.gd", "tax_collector": "res://tools/dev/routes/god_t1/tax.gd",
	"spoiled_harvest": "res://tools/dev/routes/god_t1/harvest.gd", "lost_lamb": "res://tools/dev/routes/god_t1/lamb.gd",
	"first_prayers": "res://tools/dev/routes/god_t1/prayers.gd",
}


static func run(t) -> void:
	_stubs(t)
	_markers(t)


## Each stub leaves the def as TierBook built it (a second apply changes nothing: the arm is a no-op).
static func _stubs(t) -> void:
	# (the Lost Lamb's and First Prayers' are no stubs: tests/test_lost_lamb_rework.gd and test_first_prayers_rework.gd cover them)
	var calls := {"tax_collector": TributeBoard, "spoiled_harvest": HarvestBoard}
	for id: String in calls:
		var m := TierBook.board(id)
		var before := [m.goal, m.goal_label, m.lose, m.director, m.make_objectives, m.make_bonuses, m.mission_tags, m.stretch, m.clock]
		(calls[id] as GDScript).apply(m)
		var after := [m.goal, m.goal_label, m.lose, m.director, m.make_objectives, m.make_bonuses, m.mission_tags, m.stretch, m.clock]
		t.check(m != null and m.id == id and before == after, "%s: its board stub changes nothing" % id)
		t.check(TierBook.board(id).goal == m.goal and TierBook.board(id).bonuses().is_empty(), "%s: board() still builds the single-star def with no bonus" % id)


## `const BOARD` is a bool in each of the four reworked policies (false until a branch flips it); the Warning's always plays its board and keeps
## no marker; IDLE_MAX holds only seconds up to the user's 60 s no-wait limit.
static func _markers(t) -> void:
	for id: String in POLICIES:
		var c := (load(POLICIES[id]) as GDScript).get_script_constant_map()
		if id == "warning":
			t.check(not c.has("IDLE_MAX"), "the Warning plays its board always and needs no idle allowance")
			continue
		# (a branch that has landed its board has its marker true)
		var board_on: bool = id in ["lost_lamb", "first_prayers"]
		t.check(c.get("BOARD") is bool and c["BOARD"] == board_on, "%s: the policy says const BOARD := %s until its branch lands" % [id, str(board_on).to_lower()])
		var idle: Dictionary = c.get("IDLE_MAX", {})
		var ok := true
		for type: String in idle:
			ok = ok and type in GodTree.RING and int(idle[type]) > 45 and int(idle[type]) <= 60
		t.check(ok, "%s: IDLE_MAX names god types and 46-60 s" % id)
	var lamb := (load(POLICIES["lost_lamb"]) as GDScript).get_script_constant_map()["IDLE_MAX"] as Dictionary
	var prayers := (load(POLICIES["first_prayers"]) as GDScript).get_script_constant_map()["IDLE_MAX"] as Dictionary
	t.check(lamb == {"death": 60} and prayers == {"death": 60, "passage": 60}, "the three allowances god_gate.sh once had inline (D34, D40, D46) live in the policies")
