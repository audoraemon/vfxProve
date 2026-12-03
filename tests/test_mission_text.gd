extends RefCounted
## Tier 1 rework groundwork G2: the per-mission text files (MissionText), their fall-through in MissionSteps and MissionHints, the verb-to-playstyle
## table (MissionPlaystyles) and the three-playstyles rule for every board hint line (T1-R12 for the Warning).


static func run(t) -> void:
	_registry(t)
	_merged(t)
	_playstyles(t)
	_board_lines(t)


static func _registry(t) -> void:
	var names := PackedStringArray()
	for f in MissionText.each_file():
		names.append(String(f.name))
	t.check(names == PackedStringArray(["tribute_text.gd", "harvest_text.gd", "lamb_text.gd", "prayers_text.gd", "omens_text.gd", "feud_text.gd",
		"mask_text.gd", "usurper_text.gd", "trial_text.gd"]), "the registry lists the four Tier 1 and five Tier 2 text files, in order (%s)" % ", ".join(names))


## The merged tables are the base tables plus the files', and a file never overrides a base key (board phases use new keys).
static func _merged(t) -> void:
	var clash := PackedStringArray()
	var extra_lines := 0
	var extra_steps := 0
	for f in MissionText.each_file():
		for key: String in f.lines:
			extra_lines += 1
			if MissionHints.LINES.has(key):
				clash.append(String(f.name) + ":" + key)
		for key: String in f.steps:
			extra_steps += 1
			if MissionSteps.STEPS.has(key):
				clash.append(String(f.name) + ":" + key)
	t.check(clash.is_empty(), "no text file reuses a single-star key (%s)" % ", ".join(clash))
	t.check(MissionHints.all().size() == MissionHints.LINES.size() + extra_lines, "the merged hints are LINES plus the files' (%d)" % MissionHints.all().size())
	t.check(MissionSteps.all().size() == MissionSteps.STEPS.size() + extra_steps, "the merged steps are STEPS plus the files' (%d)" % MissionSteps.all().size())
	var same := true
	for key: String in MissionHints.LINES:
		same = same and MissionHints.all()[key] == MissionHints.LINES[key] and MissionHints.line(key) == String(MissionHints.LINES[key])
	for key: String in MissionSteps.STEPS:
		same = same and MissionSteps.all()[key] == MissionSteps.STEPS[key] and MissionSteps.steps(key) == MissionSteps.STEPS[key]
	t.check(same, "every single-star line and step reads back unchanged through the lookups")
	t.check(MissionSteps.steps("warning@capital") == MissionSteps.STEPS["warning"], "a city twin still reads its base's steps")


static func _playstyles(t) -> void:
	var every := true
	for v in MissionVerbs.verbs():
		every = every and MissionPlaystyles.of(v) != ""
	t.check(every, "every verb has a playstyle")
	t.check(MissionPlaystyles.of("kill") == "Elimination" and MissionPlaystyles.of("burn") == "Destruction" and MissionPlaystyles.of("rot") == "Sabotage"
		and MissionPlaystyles.of("seal") == "Containment" and MissionPlaystyles.of("lure") == "Manipulation" and MissionPlaystyles.of("scare") == "Chaos",
		"the table matches the GDD's rows")
	t.check(MissionPlaystyles.of("nonsense") == "", "an unknown verb has none")
	t.check(MissionPlaystyles.in_text("Kill him, lead or banish him, or confuse him.").size() == 3, "kill, lead, banish and confuse stand for three playstyles")
	t.check(MissionPlaystyles.in_text("Kill him. Kill her.").size() == 1, "one verb twice is one playstyle")


## Every board hint line names verbs from at least three playstyles. The board lines are the text files' (all new, board-only) and the Warning's
## board-only relay and bell lines (T1-R12); the Warning's shared single-star lines are exempt, and so is every other single-star line.
static func _board_lines(t) -> void:
	var lines: Dictionary = {}
	for f in MissionText.each_file():
		lines.merge(f.lines)
	for key: String in MissionHints.BOARD_LINES:
		lines["board:" + key] = MissionHints.BOARD_LINES[key]
	var thin := PackedStringArray()
	for key: String in lines:
		if MissionPlaystyles.in_text(String(lines[key])).size() < MissionPlaystyles.MIN_STYLES:
			thin.append(key)
	t.check(thin.is_empty(), "every board hint line names verbs of at least %d playstyles (thin: %s)" % [MissionPlaystyles.MIN_STYLES, ", ".join(thin)])
	t.check(lines.size() >= 2, "the Warning's board-only lines are among them")
	# The shared single-star lines never move.
	t.check(MissionHints.line("warning", "relay") == MissionHints.WARNING_RELAY and MissionHints.line("warning", "bell") == MissionHints.WARNING_BELL,
		"off the board the Warning keeps its shared relay and bell lines")
	t.check(MissionHints.line("warning", "relay", true) == MissionHints.BOARD_LINES["warning.relay"]
		and MissionHints.line("warning", "bell", true) == MissionHints.BOARD_LINES["warning.bell"], "on the board it reads its own")
	t.check(MissionHints.line("warning", "posts", true) == MissionHints.LINES["warning.posts"], "a phase with no board-only line reads the shared one")
	var long := PackedStringArray()
	for key: String in MissionHints.BOARD_LINES:
		if UiTheme.wrap(String(MissionHints.BOARD_LINES[key]), Hud.HINT_W, UiTheme.TEXT_S).size() > Hud.HINT_LINES:
			long.append(key)
	t.check(long.is_empty(), "the board-only lines fit the plate (%s)" % ", ".join(long))
