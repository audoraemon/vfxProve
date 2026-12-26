class_name SceneText
extends RefCounted
## The format of a written scene (a row of TrialScenes or WishScenes): which row fits the moment, what is wrong with a
## row, and how each of its lines feels and looks. Words only live in those two files.
##
## {"when": &"preach", "kind": &"stage", "needs": [&"night"], "not": [&"deputy"], "say": [[&"accuser", "Words."],
## [&"bystander", "Words.", {"mood": &"worry", "pose": &"talk"}]]}
## Also "wish" (a wish's id, or "any"), "set" (react and run: one row a night from each set; stage: another only after a long silence),
## "won" (true: a mission's row may also be said after the win), "anywhere" (true: a `last` row of `witness` alone whose words hold from any street; see
## MissionTalk.finish()), "wide" (true: its speakers may stand MissionTalk.WIDE apart, for those who call to each other across one thing) and "keep" (run: the places in "say" in the order they are given up last).

const KINDS: Array[StringName] = [&"run", &"react", &"stage", &"quiet", &"last"]
## Moments MissionTalk itself puts into every cast; `was_x`, `after_x`, `again_x` and `end_<reason>` besides.
const OWN_MOMENTS: Array[StringName] = [&"night", &"day", &"known", &"won", &"half", &"danger", &"ascended"]
const KEYS: Array[String] = ["when", "kind", "say", "needs", "not", "wish", "set", "won", "keep", "anywhere", "wide"]
## The reasons a night with written words can end with, as Rules gives them: the `end_<reason>` moments a row may ask
## for; a mission that gets words adds its own.
const END_REASONS: Array[StringName] = [&"dawn", &"trial", &"verdict", &"hesta", &"omens", &"sermon", &"feud", &"concord", &"quota",
	&"spoiled", &"fed", &"warning", &"lantern", &"ringers", &"word", &"witnesses", &"lamb_out", &"lamb_taken", &"lamb", &"faithful_out",
	&"faithful_lost", &"believers", &"gaze", &"few", &"mask", &"report", &"usurper", &"oren", &"cells", &"council", &"drained", &"relit",
	&"fair", &"market_closed", &"informer", &"names", &"cold"]
const LETTERS := 42
const MOODS: Array[StringName] = [&"sorrow", &"anger", &"law", &"daily", &"faith", &"worry", &"fear"]
const MARKS := {&"sorrow": &"tear", &"anger": &"angry", &"law": &"gavel", &"faith": &"pray", &"daily": &"dots",
	&"worry": &"dots", &"fear": &"dots"}
const ROLE_MOODS := {&"hesta": &"sorrow", &"accuser": &"anger", &"magistrate": &"law", &"crowd": &"anger",
	&"guard": &"daily", &"carpenter": &"daily", &"bystander": &"daily", &"wisher": &"faith",
	&"explainer": &"worry", &"newpriest": &"worry", &"blamed": &"worry", &"home": &"worry", &"debtor": &"worry", &"lamb": &"worry",
	&"hidden": &"worry", &"halted": &"worry", &"guided": &"worry", &"walker": &"worry", &"watchman": &"worry", &"teller": &"worry",
	&"post": &"worry", &"lamp": &"worry", &"doubter": &"worry", &"afraid": &"worry", &"mourner": &"worry", &"suspect": &"worry",
	&"idle": &"worry", &"contact": &"worry", &"done": &"worry", &"family": &"worry",
	&"angrywatch": &"anger", &"angrywarden": &"anger", &"brawlwatch": &"anger", &"brawlwarden": &"anger", &"captor": &"anger",
	&"searcher": &"anger", &"vey": &"anger", &"brask": &"anger", &"outspoken": &"anger", &"arrested": &"anger", &"prisoner": &"anger",
	&"eye": &"anger", &"informer": &"anger", &"sergeant": &"anger", &"zealot": &"anger",
	&"priest": &"faith", &"believer": &"faith", &"sworn": &"faith", &"freed": &"faith", &"herald": &"faith", &"comer": &"faith",
	&"below": &"faith", &"crier": &"faith", &"bearer": &"faith", &"praying": &"faith", &"kneeler": &"faith",
	&"runner": &"fear", &"caught": &"fear", &"veyinside": &"fear",
	&"inquisitor": &"law", &"investigator": &"law", &"standin": &"law"}
const POSES: Array[StringName] = [&"pray", &"cower", &"point", &"talk"]
const ROLE_POSES := {&"hesta": &"pray", &"wisher": &"pray", &"accuser": &"point",
	&"below": &"pray", &"praying": &"pray", &"kneeler": &"pray", &"comer": &"pray",
	&"lamb": &"cower", &"hidden": &"cower", &"halted": &"cower", &"afraid": &"cower",
	&"explainer": &"point"}


## Whether the row's moment and needs are true in `now`, and nothing it shuns is.
static func fits(row: Dictionary, now: Dictionary) -> bool:
	if not now.get(row.when, false):
		return false
	for moment: StringName in row.get("needs", []):
		if not now.get(moment, false):
			return false
	for moment: StringName in row.get("not", []):
		if now.get(moment, false):
			return false
	return true


## The role without the digit that tells two of a role apart: &"crowd2" is &"crowd".
static func base(role: StringName) -> StringName:
	return StringName(String(role).rstrip("0123456789"))


static func mood(row: Dictionary, i: int) -> StringName:
	var said := _extra(row, i, "mood")
	return said if said != &"" else ROLE_MOODS.get(base(row.say[i][0]), &"daily")


## The picture over the speaker: by the mood, and thanks for a prayer's word once it is granted.
static func mark(row: Dictionary, i: int) -> StringName:
	var said := _extra(row, i, "mark")
	if said != &"":
		return said
	var felt := mood(row, i)
	if felt == &"faith" and row.when == &"granted":
		return &"thanks"
	return MARKS.get(felt, &"dots")


## The move drawn while the line is said, as a place in PeopleArt.ANIMS.
static func pose(row: Dictionary, i: int) -> int:
	var said := _extra(row, i, "pose")
	return PeopleArt.ANIMS.find(said if said != &"" else ROLE_POSES.get(base(row.say[i][0]), &"talk"))


## Which scene goes first: the greater number. A wish's scene goes after the mission's of its own kind, and its reaction
## before the mission's `stage` (M-R28: a granted wish is answered at once).
static func urgency(row: Dictionary) -> int:
	var kind: StringName = row.kind
	var of_wish := 1 if row.has("wish") and (kind == &"react" or kind == &"stage") else 0
	return int({&"run": 6, &"react": 5, &"stage": 3, &"quiet": 1}.get(kind, 0)) - of_wish


## M-R31: whether `row` waits while its source is in danger -- calm talk between two or more (`stage`, `quiet`). A lone
## voice goes on, and so does a row whose `when` or `needs` asks for the danger.
static func waits_in_danger(row: Dictionary) -> bool:
	if not (row.kind == &"stage" or row.kind == &"quiet") or row.when == &"danger" or &"danger" in row.get("needs", []):
		return false
	var first: StringName = row.say[0][0]
	return (row.say as Array).any(func(line: Array) -> bool: return line[0] != first)


static func _extra(row: Dictionary, i: int, key: String) -> StringName:
	var line: Array = row.say[i]
	return StringName((line[2] as Dictionary).get(key, &"")) if line.size() > 2 else &""


## What is wrong with `row`, given the roles and moments its director or wish knows; empty when nothing is.
static func problems(row: Dictionary, roles: Array, moments: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for key: Variant in row:
		if not String(key) in KEYS:
			out.append("unknown key %s" % key)
	var kind := StringName(row.get("kind", &""))
	if not kind in KINDS:
		out.append("unknown kind %s" % kind)
	if not row.has("when"):
		out.append("no when")
	else:
		_check_moment(out, row.when, moments)
	for key: String in ["needs", "not"]:
		for moment: Variant in row.get(key, []):
			_check_moment(out, moment, moments)
	if row.has("set") and (not (row.set is StringName or row.set is String) or not kind in [&"stage", &"react", &"run"]):
		out.append("set is a name, on stage, react and run rows only")
	if row.has("won") and not row.won is bool:
		out.append("won is true or false")
	var say: Array = row.get("say", [])
	if row.has("anywhere") and not (row.anywhere is bool and kind == &"last" and say.all(func(l: Array) -> bool: return base(l[0]) == &"witness")):
		out.append("anywhere is true or false, on a last row of witness alone")
	if row.has("wide") and not (row.wide is bool and say.size() > 1):
		out.append("wide is true or false, on a row of two lines or more")
	var most: int = 6 if kind == &"run" else (1 if kind == &"last" else 4)
	if say.is_empty() or say.size() > most:
		out.append("%d lines (1 to %d)" % [say.size(), most])
	for line: Array in say:
		if line.size() < 2 or line.size() > 3:
			out.append("a line is [role, words] or [role, words, {}]")
			continue
		var role := base(line[0])
		if role != &"bystander" and not role in roles:
			out.append("unknown role %s" % line[0])
		var words := String(line[1])
		if words.is_empty() or words.length() > LETTERS:
			out.append("%d letters: %s" % [words.length(), words])
		if line.size() > 2:
			_check_extra(out, line[2])
	var keep: Array = row.get("keep", [])
	if kind != &"run":
		if row.has("keep"):
			out.append("keep is for run rows")
		return out
	if keep.is_empty():
		out.append("a run row needs keep")
	var seen := {}
	for place: Variant in keep:
		if not place is int or place < 0 or place >= say.size() or seen.has(place):
			out.append("bad place in keep: %s" % place)
		seen[place] = true
	return out


## The moment a made one (`was_x`, `after_x`, `was_after_x`, `again_x`) is made of; any other is itself.
static func moment_of(moment: StringName) -> StringName:
	var name := String(moment)
	for prefix: String in ["again_", "was_", "after_"]:
		name = name.trim_prefix(prefix)
	return StringName(name)


static func _check_moment(out: PackedStringArray, moment: Variant, moments: Array) -> void:
	if String(moment).begins_with("again_after_") or String(moment).begins_with("again_was_"):
		out.append("unknown moment %s" % moment)  # MissionTalk makes `again_` of a plain moment only
		return
	var name := String(moment_of(StringName(moment)))
	var known := StringName(name.trim_prefix("end_")) in END_REASONS if name.begins_with("end_") \
		else StringName(name) in moments or StringName(name) in OWN_MOMENTS
	if known:
		return
	out.append("unknown moment %s" % moment)


static func _check_extra(out: PackedStringArray, extra: Variant) -> void:
	if not extra is Dictionary:
		out.append("a line's third part is a Dictionary")
		return
	for key: Variant in extra:
		var value := StringName(extra[key])
		var known: bool = (key == "mood" and value in MOODS) or (key == "pose" and value in POSES) \
			or (key == "mark" and (value == &"thanks" or value in MARKS.values()))
		if not known:
			out.append("bad %s: %s" % [key, value])
