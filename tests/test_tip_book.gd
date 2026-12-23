extends RefCounted
## The tutorial's card table (Task 1): the rules every card keeps, the lookups, and the per-god-type guided-night route.


static func run(t) -> void:
	var bad := TipBook.violations(TipBook.CARDS)
	t.check(bad.is_empty(), "the table keeps every rule: %s" % [bad])
	t.check(TipBook.CARDS.size() == 47 and TipBook.ids().size() == TipBook.CARDS.size(), "the table holds the spec's cards")

	var seeded := TipBook.violations([{"id": &"bad", "screen": &"mission", "trigger": &"enter", "target": &"", "title": "x".repeat(25),
		"text": "Cast Smite now", "kind": &"explain", "order": 1, "after": &"nope", "until": &"", "allow": &"", "keys": [], "types": {}}])
	t.check(seeded.size() >= 3, "a bad row is caught three ways: %s" % [seeded])

	for id in TipBook.GUIDED:
		t.check(TipBook.card(id).screen == &"mission", "%s is a mission card" % id)
	for type in GodTree.RING:
		for id in [&"m_arm", &"m_cast"]:
			t.check(TipBook.card(id).types.has(type), "%s has a %s variant" % [id, type])
		# The route is honest (asserted here once; Task 8 does not repeat it): the armed key is a Tier 1 starter, and the text's verb is one
		# that key does.
		var key := String(TipBook.resolved(&"m_arm", type).until).trim_prefix("armed:")
		t.check(GodTree.keys_for(type, 1).has(key), "%s: m_arm readies %s, a Tier 1 starter" % [type, key])
		var does := PackedStringArray()
		for k in GodTree.keys_for(type, 1):
			does.append_array(MissionVerbs.verbs_of(k))
		var named: Array = Array(MissionVerbs.named_in(String(TipBook.resolved(&"m_cast", type).text)))
		t.check(named.any(func(v): return does.has(v)), "%s: m_cast names a verb the starters do (%s vs %s)" % [type, named, does])
		t.check(TipBook.resolved(&"m_arm", type).target == StringName("tile:" + key), "%s: m_arm's target is its tile" % type)
	t.check(TipBook.resolved(&"m_arm", "nobody").text == TipBook.card(&"m_arm").text, "an unknown type keeps the generic text")
	t.check(TipBook.card(&"m_arm").target == &"first_tile" and TipBook.card(&"m_arm").until == &"armed" and TipBook.card(&"m_arm")["keys"].has(KEY_Z), "F5, F4")
	t.check(TipBook.card(&"m_bar")["keys"].has(KEY_CTRL), "m_bar lets Ctrl through")
	t.check(PowerBook.named_in("Spend a point to raise it") == "raise" and PowerBook.named_in(TipBook.card(&"pr_sealed").text) == "", "F1, F3: one sweep")
	t.check(TipBook.card(&"m_gaze").trigger == &"first_gaze" and not TipBook.GUIDED.has(&"m_gaze"), "TUT-4")
	t.check(TipBook.card(&"wm_card").trigger == &"fan_open" and TipBook.card(&"wm_wishes").target == &"card_pay", "TUT-11")
	t.check(TipBook.card(&"wm_wishes").trigger == &"card_flipped" and TipBook.card(&"wm_wishes").after == &"wm_card", "wm_wishes waits for a flip, after wm_card")
	t.check(TipBook.card(&"m_cast").trigger == &"guided" and TipBook.RELEASE_ON == &"m_cast", "TUT-5")
	t.check(TipBook.for_screen(&"chamber")[0].id == &"ch_room", "a screen's cards come in order")
	t.check(TipBook.for_event(&"first_tag").size() == 4 and TipBook.for_event(&"nothing").is_empty(), "an event raises its cards")
	t.check(TipBook.card(&"nope").is_empty() and TipBook.is_global(&"god_ring") and not TipBook.is_global(&"m_goal"), "unknown id, global cards")
