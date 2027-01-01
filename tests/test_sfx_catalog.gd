extends RefCounted


static func run(t) -> void:
	var count := 0
	for cue in Sfx.CATALOG:
		for path in Sfx.paths_for(cue):
			count += 1
			t.check(ResourceLoader.exists(path), "sfx file exists: %s" % path)
		var stream := Sfx.load_stream(cue)
		t.check(stream is AudioStreamWAV, "cue %s loads as AudioStreamWAV" % cue)
		if stream is AudioStreamWAV and Sfx.CATALOG[cue].get("loop", false):
			t.check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "cue %s loops" % cue)
			t.check(stream.loop_end > 0, "cue %s loop_end set" % cue)
	t.check(count == 1370, "catalog covers all 1370 generated files (got %d)" % count)
	for cue in [&"orb_hit", &"laser_sizzle"]:
		t.check(Sfx.paths_for(cue).size() > 1, "%s has variants" % cue)

	# Every sound has a source and every source is built into a file the catalog plays. A source is a GodotSfxr
	# resource or score (tools/audio/sfxr/<category>/), a recipe of recordings (tools/audio/foley/<category>/..., the
	# powers' over tools/audio/synth.py's renders), a music score (tools/audio/music/<cue>.score.json) or a procedural
	# script (tools/audio/procedural/<category>/<cue>.py: noise and oscillators only, no recording; the descend
	# transition's, the mission cards', the rain's, the thunder's).
	var played := {}
	for cue in Sfx.CATALOG:
		for path in Sfx.paths_for(cue):
			played[path] = true
	var unbaked := ""
	var unmade := ""
	var sourced := {}
	var from := {"sfxr": 0, "foley": 0, "music": 0, "procedural": 0}
	for kind: String in ["sfxr", "foley", "procedural"]:
		for file in _sources("res://tools/audio/%s/" % kind, ""):
			var rel: String = file.trim_suffix(".score.json").trim_suffix(".json").trim_suffix(".tres").trim_suffix(".py")
			var wav := "res://assets/audio/%s.wav" % rel
			if kind == "procedural" and not _makes(file, rel):
				unmade += " " + rel
				continue
			sourced[wav] = true
			from[kind] += 1
			if not played.has(wav) or not ResourceLoader.exists(wav):
				unbaked += " " + rel
	for file in DirAccess.get_files_at("res://tools/audio/music/"):
		var into: String = {"music": "music", "street": "street"}.get(file.get_slice("_", 0), "")  # (the tunes of the street's players too)
		if into != "" and file.ends_with(".score.json"):
			var wav := "res://assets/audio/%s/%s.wav" % [into, file.trim_suffix(".score.json")]
			sourced[wav] = true
			from["music"] += 1
			if not played.has(wav) or not ResourceLoader.exists(wav):
				unbaked += " " + file
	t.check(unbaked == "", "every source is built and in the catalog (not:%s)" % unbaked)
	t.check(unmade == "", "every procedural script writes its own category/cue and seeds from that cue (not:%s)" % unmade)
	t.check(sourced.size() == 1370 and from["sfxr"] == 2 and from["foley"] == 1332 and from["music"] == 26 and from["procedural"] == 10,
		"all 1370 sounds have a source: 2 GodotSfxr, 1332 recipes of recordings, 26 music, 10 procedural (%d: %s)" % [sourced.size(), from])
	var orphan := ""
	for path: String in played:
		if not sourced.has(path):
			orphan += " " + path.get_file()
	t.check(orphan == "", "and every file the catalog plays has a source (not:%s)" % orphan)


## Every source file under `dir` (a GodotSfxr resource or score, a recipe, or a procedural script), as a path relative to the root it was
## first called with, without "voices" (instruments, not cues) or any folder starting with "_" (set aside).
static func _sources(root: String, rel: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := root + rel
	for sub in DirAccess.get_directories_at(dir):
		if sub == "voices" or sub.begins_with("_"):
			continue
		out.append_array(_sources(root, rel + sub + "/"))
	if rel != "":
		for file in DirAccess.get_files_at(dir):
			if file.get_extension() in ["tres", "json"] or (root.ends_with("/procedural/") and file.get_extension() == "py"):
				out.append(rel + file)
	return out


## Whether the procedural script `file` (relative to tools/audio/procedural/) really makes `rel` (<category>/<cue>): it writes that
## exact category and cue (write("<category>", "<cue>", ...)) and seeds its generator from that cue (rng_for("<cue>")), so a stub or an
## unrelated script with the right name is not taken as the source. tools/dev/descend_sound_check.py rebuilds them and compares bytes.
static func _makes(file: String, rel: String) -> bool:
	var text := FileAccess.get_file_as_string("res://tools/audio/procedural/" + file)
	var category := rel.get_base_dir()
	var cue := rel.get_file()
	return text.contains('write("%s", "%s"' % [category, cue]) and text.contains('rng_for("%s")' % cue)
