extends RefCounted
## SignKinds (Tier 2 groundwork): one sign kind per power, and every god shows at least three kinds by Tier 2.


static func run(t) -> void:
	var want := {"smite": &"sky", "tornado": &"sky", "windfall": &"sky", "scatter": &"earth", "ember": &"fire", "hellspark": &"fire",
		"deathmark": &"death", "doom": &"death", "breath": &"death", "raise": &"underworld", "gravecall": &"underworld",
		"houndgate": &"underworld", "pestilence": &"plague", "blight": &"plague", "slumber": &"trance", "discord": &"trance",
		"whisper": &"trance", "madness": &"madness", "wisp": &"wonder", "skylift": &"vanishing", "noleave": &"wall",
		"bound": &"one_fate", "redefine": &"judgement", "cloak": &""}
	for k in want:
		t.check(SignKinds.of(k) == want[k], "%s is %s" % [k, want[k]])
	for type in GodTree.RING:
		for key in GodTree.keys_for(type, 2):
			t.check(want.has(key), "%s (%s, Tier 1-2) has a row in the table" % [key, type])
			if want.has(key) and want[key] != &"":
				t.check(SignKinds.KIND_OF.has(key), "%s (%s, Tier 1-2) has a row in SignKinds.KIND_OF" % [key, type])
		t.check(SignKinds.kinds_for(type, 2).size() >= 3, "%s has at least three kinds at Tier 2" % type)
	t.check(SignKinds.kinds_for("ruin", 2) == PackedStringArray(["sky", "fire", "earth"]), "Ruin: sky, fire, earth (spot order)")
	t.check(SignKinds.of("no_such_power") == &"", "an unknown key has no kind")
	t.check(SignKinds.natural(&"sky") and SignKinds.natural(&"earth") and SignKinds.natural(&"fire"), "sky, earth, fire are natural")
	t.check(not SignKinds.natural(&"death") and not SignKinds.natural(&""), "death and no kind are not natural")
