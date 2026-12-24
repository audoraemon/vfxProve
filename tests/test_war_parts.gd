extends RefCounted
## The engine parts (Crusade War 4 C1, spec 7): assets/pixellab/war/parts/parts.json and the sheets tools/dev/cut_engine_parts.py cuts.

const DIR := "res://assets/pixellab/war/parts/"
const ENGINES := ["ram", "tower", "catapult"]
const FACINGS := ["se", "sw"]
## Each engine's wheel frames are its own strip (F-B1): the ram's and tower's roll rows, the catapult's painted strip (CW4 C3, a quarter turn over its 8 frames).
const WHEEL_FRAMES := {"ram": 8, "tower": 9, "catapult": 8}
## Part strips (frames in a row) and the painted catapult pieces.
const PART_FRAMES := {"ram": {"log": 1}, "tower": {"ramp": 6}, "catapult": {"arm": 2, "stone": 1}}
const WHEEL_STEPS := {"ram": 8, "tower": 9, "catapult": 8}


static func run(t) -> void:
	var meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "parts.json"))
	t.check(meta is Dictionary and meta.has("engines"), "parts.json is valid JSON with an engines table")
	if not (meta is Dictionary and meta.has("engines")):
		return
	for e in ENGINES:
		t.check(meta.engines.has(e), "parts.json has the %s" % e)
		if not meta.engines.has(e):
			continue
		for f in FACINGS:
			t.check(meta.engines[e].has(f), "%s has facing %s" % [e, f])
			if meta.engines[e].has(f):
				_entry(t, e, f, meta.engines[e][f])
	_deterministic(t)


static func _no_magenta(img: Image) -> bool:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.98 and c.g < 0.02 and c.b > 0.98:
				return false
	return true


static func _inside(r: Array, w: int, h: int) -> bool:
	return r.size() == 4 and r[0] >= 0 and r[1] >= 0 and r[2] > 0 and r[3] > 0 and r[0] + r[2] <= w and r[1] + r[3] <= h


static func _entry(t, e: String, f: String, en: Dictionary) -> void:
	var tag := "%s %s" % [e, f]
	var img := Image.load_from_file(ProjectSettings.globalize_path(DIR + str(en.png)))
	t.check(img != null, "%s: the sheet loads" % tag)
	if img == null:
		return
	var w := img.get_width()
	var h := img.get_height()
	t.check([w, h] == [int(en.size[0]), int(en.size[1])], "%s: parts.json knows the sheet size" % tag)
	t.check(_inside(en.body.rect, w, h), "%s: the body rect is inside its sheet" % tag)
	t.check(en.body.has("filled"), "%s: the body says whether it is filled" % tag)
	t.check(int(en.wheel_frames) == WHEEL_FRAMES[e], "%s: %d wheel frames (the engine's own roll row)" % [tag, WHEEL_FRAMES[e]])
	t.check(int(en.wheel_steps) == WHEEL_STEPS[e], "%s: the wheel steps %d times a turn" % [tag, WHEEL_STEPS[e]])
	t.check(en.wheels.size() >= 1, "%s: has a wheel" % tag)
	for wh in en.wheels:
		t.check(int(wh.frames) == int(en.wheel_frames), "%s: every wheel has the engine's frame count" % tag)
		var fw := int(wh.rect[2])
		var fh := int(wh.rect[3])
		for i in range(int(wh.frames)):
			t.check(_inside([int(wh.rect[0]) + i * fw, wh.rect[1], fw, fh], w, h), "%s: wheel frame %d is inside the sheet" % [tag, i])
		t.check(wh.pivot[0] >= 0 and wh.pivot[0] <= fw and wh.pivot[1] >= 0 and wh.pivot[1] <= fh, "%s: the wheel pivot is inside the wheel" % tag)
		t.check(float(wh.radius) > 0.0, "%s: the wheel has a radius" % tag)
	t.check(en.parts.size() >= 1, "%s: has a log, arm or ramp part" % tag)
	for name in en.parts:
		var p: Dictionary = en.parts[name]
		t.check(_inside(p.rect, w, h), "%s: part %s is inside its sheet" % [tag, name])
		t.check(p.pivot[0] >= 0 and p.pivot[0] <= p.rect[2] and p.pivot[1] >= 0 and p.pivot[1] <= p.rect[3], "%s: the %s pivot is inside the part" % [tag, name])
		t.check(p.attach[0] >= 0 and p.attach[0] <= en.cell[0] and p.attach[1] >= 0 and p.attach[1] <= en.cell[1], "%s: the %s attach point is on the body cell" % [tag, name])
	if not bool(en.body.filled):
		t.check(en.body.holes.size() > 0, "%s: an unfilled body names its holes" % tag)
	# CW4 C3: every body is filled whole and no part keeps a hole; parts that are strips say how many frames, and every frame is inside the sheet.
	t.check(bool(en.body.filled) and en.body.holes.size() == 0, "%s: the body is filled and names no hole" % tag)
	t.check(_no_magenta(img), "%s: no hole-marker magenta in the sheet" % tag)
	for name in PART_FRAMES[e]:
		t.check(en.parts.has(name) and int(en.parts[name].frames) == int(PART_FRAMES[e][name]), "%s: part %s has %d frame(s)" % [tag, name, PART_FRAMES[e][name]])
		if en.parts.has(name):
			var pp: Dictionary = en.parts[name]
			t.check(_inside([int(pp.rect[0]) + (int(pp.frames) - 1) * int(pp.rect[2]), pp.rect[1], pp.rect[2], pp.rect[3]], w, h), "%s: the last frame of %s is inside the sheet" % [tag, name])
	if e == "catapult":
		t.check(absf(float(en.wheels[0].turn) - 0.25) < 0.0001, "%s: one loop of the wheel strip is a quarter turn" % tag)
		t.check(en.parts.stone.get("loose", false) and en.parts.arm.variants == ["empty", "loaded"], "%s: the stone is loose, the arm has its empty and loaded frames" % tag)


## The tool twice into two fresh folders (seeded with the committed src/ fills, if any) gives the same pixels, and the same as the
## committed parts. Skips with a printed reason when no python with Pillow is found.
## The python to run the tool: [exe, leading args], from KAK_PYTHON or the PATH (python, python3, py -3); empty when none has Pillow.
static func _python() -> Array:
	var cands: Array = []
	var env := OS.get_environment("KAK_PYTHON")
	if env != "":
		cands.append([env, []])
	cands.append_array([["python", []], ["python3", []], ["py", ["-3"]]])
	for c in cands:
		var o := []
		if OS.execute(c[0], c[1] + ["-c", "import PIL"], o) == 0:
			return c
	return []


static func _pixels(path: String) -> PackedByteArray:
	var im := Image.load_from_file(path)
	return PackedByteArray() if im == null else im.get_data()


static func _deterministic(t) -> void:
	var py := _python()
	if py.is_empty():
		print("test_war_parts: determinism check SKIPPED, no python with Pillow found")
		t.check(true, "no python with Pillow here: the determinism check is skipped")
		return
	var root := ProjectSettings.globalize_path("res://")
	var src := ProjectSettings.globalize_path(DIR + "src/")
	var outs := []
	for i in range(2):
		var d := ProjectSettings.globalize_path("user://test_parts_%d/" % i)
		DirAccess.make_dir_recursive_absolute(d)
		if DirAccess.dir_exists_absolute(src):  # the fills the committed files were cut with
			DirAccess.make_dir_recursive_absolute(d + "src/")
			for n in DirAccess.get_files_at(src):
				DirAccess.copy_absolute(src + n, d + "src/" + n)
		var o := []
		var code := OS.execute(py[0], py[1] + [root + "tools/dev/cut_engine_parts.py", "--spec", root + "assets/pixellab/war/parts/parts_spec.json",
				"--atlas", root + "assets/pixellab/war/atlas.png", "--manifest", root + "assets/pixellab/war/manifest.json", "--out", d], o)
		t.check(code == 0, "the cut tool runs (exit %d)" % code)
		outs.append(d)
	var names := DirAccess.get_files_at(outs[0])
	t.check(names.size() >= 7, "the tool writes the sheets and parts.json")
	for n in names:
		var committed := ProjectSettings.globalize_path(DIR + n)
		if n.ends_with(".png"):
			var a := _pixels(outs[0] + n)
			t.check(a.size() > 0 and a == _pixels(outs[1] + n), "%s: the same pixels twice" % n)
			t.check(a == _pixels(committed), "%s: the committed sheet has the pixels the tool cuts" % n)
		else:
			var b := FileAccess.get_file_as_bytes(outs[0] + n)
			t.check(b == FileAccess.get_file_as_bytes(outs[1] + n), "%s: the same bytes twice" % n)
			t.check(b == FileAccess.get_file_as_bytes(committed), "%s: the committed file is what the tool cuts" % n)
