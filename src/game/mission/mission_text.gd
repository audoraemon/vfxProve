class_name MissionText
extends RefCounted
## The fixed registry of the per-mission text files (Tier 1 rework, groundwork G2). MissionSteps.steps() and MissionHints.line() fall through
## to them, so a mission's branch fills only its own file under text/ and never edits the shared tables. This list never grows by a branch:
## the four Tier 1 files, then (Tier 2 plan 1, pre-flight S10) the five Tier 2 files, registered once so plan 2's branches fill only their own.

const FILES := [preload("res://src/game/mission/text/tribute_text.gd"), preload("res://src/game/mission/text/harvest_text.gd"),
	preload("res://src/game/mission/text/lamb_text.gd"), preload("res://src/game/mission/text/prayers_text.gd"),
	preload("res://src/game/mission/text/omens_text.gd"), preload("res://src/game/mission/text/feud_text.gd"),
	preload("res://src/game/mission/text/mask_text.gd"), preload("res://src/game/mission/text/usurper_text.gd"),
	preload("res://src/game/mission/text/trial_text.gd")]

static var _steps: Dictionary = {}
static var _lines: Dictionary = {}
static var _built := false


## Every file's STEPS merged (id -> steps).
static func steps() -> Dictionary:
	_build()
	return _steps


## Every file's LINES merged ("<id>" or "<id>.<phase>" -> line).
static func lines() -> Dictionary:
	_build()
	return _lines


static func _build() -> void:
	if _built:
		return
	_built = true
	for f: GDScript in FILES:
		var c := f.get_script_constant_map()
		_steps.merge(c.get("STEPS", {}) as Dictionary)
		_lines.merge(c.get("LINES", {}) as Dictionary)


## The per-file tables, for the tests: [{"name", "steps", "lines"}].
static func each_file() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f: GDScript in FILES:
		var c := f.get_script_constant_map()
		out.append({"name": str(f.resource_path.get_file()), "steps": c.get("STEPS", {}), "lines": c.get("LINES", {})})
	return out
