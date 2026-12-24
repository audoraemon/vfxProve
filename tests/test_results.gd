extends RefCounted
## The Results screen's words: the right ending for each way a mission ends, and scores written the way the
## spec writes them.


static func run(t) -> void:
	_old_deploy_outcome(t)
	t.check(ResultsScreen.title_for(true, "citadel") == "THE CITY HAS FALLEN", "a win reads THE CITY HAS FALLEN")
	t.check(ResultsScreen.title_for(false, "escapes") == "THE PEOPLE ESCAPED", "the escape reads THE PEOPLE ESCAPED")
	t.check(ResultsScreen.title_for(false, "timeout") == "MANIFESTATION ENDED", "the clock reads MANIFESTATION ENDED")
	# The Warning (v0.08): both of its wins read THE WARNING DIES, its loss THE BELL TOLLS.
	t.check(ResultsScreen.title_for(true, "warning") == "THE WARNING DIES"
		and ResultsScreen.title_for(true, "omen") == "THE WARNING DIES",
		"The Warning's wins read THE WARNING DIES (%s, %s)" % [ResultsScreen.title_for(true, "warning"),
		ResultsScreen.title_for(true, "omen")])
	t.check(ResultsScreen.title_for(false, "bell") == "THE BELL TOLLS", "and its loss THE BELL TOLLS")
	t.check(ResultsScreen.title_for(false, "dawn") == "DAWN COMES", "dawn with the warning alive reads DAWN COMES (v0.11 M1)")
	t.check(ResultsScreen.solved_text({"won": true, "solved_by": PackedStringArray(["VEIL", "DISORDER"])}) == "VEIL, DISORDER"
		and ResultsScreen.solved_text({"won": true, "solved_by": PackedStringArray()}) == ResultsScreen.NOBODY
		and ResultsScreen.solved_text({"won": false, "solved_by": PackedStringArray(["VEIL"])}) == ResultsScreen.NOBODY,
		"Solved by lists the Authorities of a win, and nobody for a loss or none")

	# The night (v0.09): its path is named for the table; the other endings read as before.
	t.check(ResultsScreen.path_name("festival") == "The Festival" and ResultsScreen.path_name("procession") == "The Procession"
		and ResultsScreen.path_name("") == "", "a night's path is named (%s)" % ResultsScreen.path_name("festival"))
	t.check(ResultsScreen.title_for(true, "citadel") == "THE CITY HAS FALLEN", "the night's win reads as Last Judgement's")
	# Act II's endings have their own words on the act-end banner (v0.09 final review): a won Festival or Procession no
	# longer reads THE CITY HAS FALLEN, nor a lost one MANIFESTATION ENDED.
	for k: Array in [[true, "festival", "THE FEAST IS BROKEN"], [false, "closed", "THE SQUARE IS CLOSED"],
			[true, "prince", "THE PRINCE IS DEAD"], [false, "sailed", "THE PRINCE HAS SAILED"],
			[false, "tide", "THE TIDE HAS TURNED"]]:
		var title := ResultsScreen.title_for(bool(k[0]), String(k[1]))
		t.check(title == String(k[2]), "Act II's %s reads %s (%s)" % [k[1], k[2], title])

	_hunt_titles(t)

	t.check(ResultsScreen.thousands(12450) == "12,450", "scores get a thousands comma (%s)" % ResultsScreen.thousands(12450))
	t.check(ResultsScreen.thousands(999) == "999" and ResultsScreen.thousands(0) == "0", "small ones do not")
	t.check(ResultsScreen.thousands(1234567) == "1,234,567", "and big ones get every comma (%s)" % ResultsScreen.thousands(1234567))
	t.check(ResultsScreen.thousands(-3000) == "-3,000", "a negative keeps its sign in front (%s)" % ResultsScreen.thousands(-3000))

	# Every interface sound is in the catalog and on disk (recordings since natural sound pass 6; test_sfx_catalog checks the sources).
	var missing := ""
	for cue: StringName in UiSound.CUES:
		if not Sfx.CATALOG.has(cue):
			missing += " %s(catalog)" % cue
		elif not ResourceLoader.exists(String(Sfx.CATALOG[cue].path)):
			missing += " %s(file)" % cue
	t.check(missing == "", "every interface sound exists (missing:%s)" % missing)
	t.check(UiSound.CUES.size() == 14, "fourteen of them (%d)" % UiSound.CUES.size())


## God P5 (MS §1 R43): each Lantern Hunt's won and lost reasons have their own title line, so a won Hunt never reads THE CITY HAS FALLEN and a
## lost one never MANIFESTATION ENDED. The reasons are the ones the five directors really end with (Hunt 1's lost_reason() "faithful_lost" is
## the Escort objective's own "faithful_out" won; Hunt 2's WitnessObjective "witnesses"/"word"; Hunt 3's AssassinateObjective "expelled"/
## "captain_safe"; Hunt 4's HuntObjective "standards" and lost_word "houses"; Hunt 5's "freed" and lost_reason() "burned").
## Crusade War 4 (D1): an outcome from before the captains, with the old `deploy` key in its crusade report and god dict, still renders.
static func _old_deploy_outcome(t) -> void:
	var old := {"mission": "crusade", "won": true, "reason": "cleared", "goal": {"label": "x", "done": true},
		"crusade": {"won": true, "deploy": {"at": "hill", "works": {"stakes": 1}, "price": 10}},
		"god": {"divine_power": 0, "levels": PackedInt32Array(), "lost": 0, "capped": false, "night": 8, "faith": 20, "faith_total": 40,
			"crusade": {"town": "aldermere", "won": true, "faith": 20, "veterans": 3, "percent_before": 90, "percent": 90, "next_in": 5, "deploy": {"at": "hill", "works": {}, "price": 10}}}}
	var text := "\n".join(ResultsScreen.god_lines(old))
	t.check(text != "" and not text.contains("Works:"), "an old outcome that still has `deploy` renders and spends nothing (%s)" % text)


static func _hunt_titles(t) -> void:
	for k: Array in [["faithful_out", "THE FAITHFUL ARE HIDDEN", true], ["faithful_lost", "THE INQUISITION TAKES THEM", false],
			["witnesses", "THE WITNESSES ARE SILENT", true], ["word", "WORD REACHES THE TEMPLE", false],
			["expelled", "THE INQUISITOR IS GONE", true], ["captain_safe", "THE CAPTAIN REACHES THE CITADEL", false],
			["standards", "THE STANDARDS ARE BROKEN", true], ["houses", "THE HUNT TAKES THEIR HOUSES", false],
			["freed", "THE PYRE STAYS COLD", true], ["burned", "THE PYRE BURNS", false]]:
		var won := bool(k[2])
		var title := ResultsScreen.title_for(won, String(k[0]))
		t.check(title == String(k[1]), "the Hunt's %s (%s) reads %s (%s)" % [k[0], "won" if won else "lost", k[1], title])
		t.check(title != "THE CITY HAS FALLEN" and title != "MANIFESTATION ENDED", "and is not a generic title (%s)" % title)
	# Dawn and the Gaze keep their titles.
	t.check(ResultsScreen.title_for(false, "dawn") == "DAWN COMES" and ResultsScreen.title_for(false, "gaze") == "THE LANTERN LOOKS",
		"Dawn and the Gaze keep their titles (%s, %s)" % [ResultsScreen.title_for(false, "dawn"), ResultsScreen.title_for(false, "gaze")])
