extends Logger
## A helper for tests (not a suite, never registered in run_all.gd): counts the engine's own complaints of a freed object while it is added with
## OS.add_logger() -- "Lambda capture at index 0 was freed", a typed array searched for a freed one. They are no script errors, so
## tests/script_error_log.gd does not see them and a suite passes over them.

var n := 0
var first := ""


func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int,
		_script_backtraces: Array[ScriptBacktrace]) -> void:
	var text := rationale if rationale != "" else code
	if not (code + rationale).contains("freed"):
		return
	n += 1
	if first == "":
		first = "%s (%s:%d)" % [text, file, line]


func _log_message(_message: String, _error: bool) -> void:
	pass
