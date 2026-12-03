extends SceneTree
## Prints one line per god type for the shell gates: `<type> <key> <key> ...`, GodTree.keys_for(type, <tier>) (tier from --tier=N, default 2).
## usage: $G --headless --path . -s tools/dev/god_keys.gd -- --tier=2


func _init() -> void:
	var tier := 2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tier="):
			tier = int(a.substr(7))
	for type: String in GodTree.RING:
		print("GODKEYS %s %s" % [type, " ".join(GodTree.keys_for(type, tier))])
	quit()
