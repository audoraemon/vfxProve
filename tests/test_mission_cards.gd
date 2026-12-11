extends RefCounted
## Mission Cards §2 (Task 4): the night's cards, one per tier of the god's ladder, drawn from each tier's bag by a seeded pick and played at
## the difficulty floor where the family has the layout; GodNight at the played tier; a family's own wishes at any tier.

const FILE := "user://test_mission_cards_%s.cfg"


static func run(t) -> void:
	GodTree.dev_fill = true
	_one_per_tier(t)
	_floor_raises(t)
	_unsupported_floor_ignored(t)
	_capital_not_raised(t)
	_same_cards_same_save(t)
	_new_night_redraws(t)
	_unplayed_first(t)
	_hunt_only(t)
	_old_tiers_hidden(t)
	_high_hunt_is_witness(t)
	_def_for_tier(t)
	_pay_follows(t)
	_family_wishes_any_tier(t)
	_banking_clears_night_tier(t)
	ScaleBook.force_supported = -1
	GodTree.dev_fill = false


static func _slot(tier := 1, seed_value := 5) -> GodSlot:
	var s := GodSlot.make(1, "ruin", seed_value)
	s.tier = tier
	return s


static func _outcome() -> Dictionary:
	return {"won": true, "descend": {"tier": 1, "main": true, "kept": 0, "earned": 0, "main_time": 150.0}}


static func _one_per_tier(t) -> void:
	var c1 := MissionCards.cards(_slot(1))
	t.check(c1.size() == 1 and c1[0].own_tier == 1 and c1[0].tier == 1 and not c1[0].raised and not c1[0].hunt, "a Tier 1 god has one card at its own tier")
	var c2 := MissionCards.cards(_slot(2))
	t.check(c2.size() == 2 and c2[0].own_tier == 1 and c2[1].own_tier == 2, "a Tier 2 god has two cards, own tiers 1 and 2")
	t.check(c2.size() == 2 and TierBook.tier_of(c2[0].id) == 1 and TierBook.tier_of(c2[1].id) == 2, "each card's mission is of its own tier")
	t.check(GodNight.draw(_slot(2)) == c2[1].id, "draw() returns the god-tier card")


static func _floor_raises(t) -> void:
	ScaleBook.force_supported = 2
	var s := _slot(2)
	s.bought = {"difficulty": 1}
	s.set_floor(2)
	var c := MissionCards.cards(s)
	t.check(c.size() == 2 and c[0].tier == 2 and c[0].raised and c[1].tier == 2 and not c[1].raised, "floor 2 plays card 1 at Tier II, raised (%s)" % [c])
	s.set_floor(1)
	c = MissionCards.cards(s)
	t.check(c[0].tier == 1 and not c[0].raised, "floor 1 leaves card 1 at Tier I")
	ScaleBook.force_supported = -1


static func _unsupported_floor_ignored(t) -> void:
	ScaleBook.force_supported = -1
	var s := _slot(3)
	s.difficulty_floor = 3  # set by hand: the cap would refuse it (no family has a Tier 3 row yet)
	var c := MissionCards.cards(s)
	t.check(c.size() >= 1 and c[0].tier == 2 and c[0].raised, "a floor above every row holds card 1 to its family's top row, Tier II (%s)" % [c])


static func _capital_not_raised(t) -> void:
	ScaleBook.force_supported = 2
	var s := _slot(2)
	s.bought = {"difficulty": 1}
	s.set_floor(2)
	var c := MissionCards.cards(s, "capital")
	t.check(c.size() == 2 and c[0].tier == 1 and not c[0].raised, "in the Capital the Tier I card is not raised")
	t.check(c.size() == 2 and TierBook.RETIRED.has(c[1].id), "in the Capital the Tier II card is a retired Omen (%s)" % [c[1].id if c.size() == 2 else "-"])
	ScaleBook.force_supported = -1


static func _same_cards_same_save(t) -> void:
	var s := _slot(2, 9)
	var a := MissionCards.cards(s)
	var b := MissionCards.cards(s)
	var same := a.size() == b.size()
	for i in a.size():
		same = same and a[i].id == b[i].id and a[i].tier == b[i].tier
	t.check(same, "the same slot gives the same cards twice")
	var file := FILE % "save"
	s.write(file)
	var r := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var c := MissionCards.cards(r)
	var round_same := r != null and c.size() == a.size()
	for i in a.size():
		round_same = round_same and c[i].id == a[i].id
	t.check(round_same, "a write and read of the slot gives the same cards")


static func _new_night_redraws(t) -> void:
	var s := _slot(2, 4)
	var seen := {}
	var bad := 0
	for i in 20:
		s.notice = 0  # the Hunt is proved in _hunt_only
		var c := MissionCards.cards(s)
		seen[c[0].id] = true
		GodNight.bank(s, c[1].id, PackedStringArray(), _outcome())
		var d := MissionCards.cards(s)
		if d.size() != 2 or d[1].id == c[1].id:
			bad += 1
	t.check(bad == 0, "banking card 2 moves to a new card 2 every night (%d repeats)" % bad)
	t.check(seen.size() >= 3, "card 1 shows at least 3 distinct missions over 20 nights (%d)" % seen.size())


static func _unplayed_first(t) -> void:
	var bad := []
	for sd in 8:
		var s := _slot(1, sd + 1)
		var played := PackedStringArray()
		for i in 4:
			s.notice = 0
			var id := MissionCards.cards(s)[0].id
			if played.has(id):
				bad.append([sd, i, id])
			played.append(id)
			GodNight.bank(s, id, PackedStringArray(), _outcome())
		var fifth := MissionCards.cards(s)[0].id
		if played.has(fifth) or TierBook.missions(1).size() != 5:
			bad.append([sd, "fifth", fifth])
	t.check(bad.is_empty(), "four distinct missions banked, the next card is the unplayed fifth (%s)" % [bad])


static func _hunt_only(t) -> void:
	var s := _slot(2)
	s.notice = GodSlot.NOTICE_MAX
	var c := MissionCards.cards(s)
	t.check(c.size() == 1 and c[0].hunt and GodNight.is_hunt(c[0].id) and c[0].tier == 2, "a full Notice makes the Hunt the only card in Aldermere")
	t.check(MissionCards.cards(s, "capital").is_empty(), "no card waits in the Capital while the Hunt is due")


## Endless Night hides the old Tier 3-5 missions while they are reworked (#ideas "Hide old Tier3 - Tier5 Missions"): a god above
## TierBook.ENDLESS_TOP keeps one card per tier, the cards above it dealt from Tiers 1-2, none twice, each at its hardest version.
static func _old_tiers_hidden(t) -> void:
	for tier in [3, 4, 5]:
		for seed_value in [1, 5, 9, 23]:
			var s := _slot(tier, seed_value)
			var c := MissionCards.cards(s)
			var ids := PackedStringArray()
			var ok: bool = c.size() == tier
			for i in c.size():
				var card := c[i]
				ok = ok and TierBook.board_tier(card.id) >= 1 and TierBook.board_tier(card.id) <= TierBook.ENDLESS_TOP and not ids.has(card.id)
				ok = ok and card.own_tier == TierBook.board_tier(card.id) and card.tier == ScaleBook.play_tier(card.id, i + 1)
				ids.append(card.id)
			t.check(ok, "a Tier %d god (seed %d) gets %d cards, all of Tiers 1-2, none twice, each at its top tier (%s)" % [tier, seed_value, tier, ids])
			t.check(not c.is_empty() and GodNight.draw(s) == c.back().id, "draw() is still the last card at Tier %d (seed %d)" % [tier, seed_value])
	var s5 := _slot(5)
	var raised := false
	for card in MissionCards.cards(s5):
		raised = raised or (card.own_tier == 1 and card.tier == 2 and card.raised)
	t.check(raised, "a Tier 1 mission dealt above Tier 2 plays at Tier II, raised")
	t.check(TierBook.missions(3).size() == 5 and HuntBook.at_tier(5).id == MissionBook.FACE_HALCYON, "the old missions stay on the board and in the Hunt book")


## A god above TierBook.ENDLESS_TOP with a full Notice faces Tier 2's Hunt, Silence the Witness, played at Tier II.
static func _high_hunt_is_witness(t) -> void:
	for tier in [3, 5]:
		var s := _slot(tier)
		s.notice = GodSlot.NOTICE_MAX
		var hunt := GodNight.hunt_for(s)
		t.check(String(hunt.get("id", "")) == MissionBook.SILENCE_WITNESS and int(hunt.get("tier", 0)) == 2, "a Tier %d god's Hunt is Silence the Witness at Tier II (%s)" % [tier, hunt])
		var c := MissionCards.cards(s)
		t.check(c.size() == 1 and c[0].hunt and c[0].id == MissionBook.SILENCE_WITNESS and c[0].tier == 2, "its one card is that Hunt at Tier II")


static func _def_for_tier(t) -> void:
	var d := GodNight.def_for(_slot(2), "warning", "aldermere", 2)
	t.check(d != null and d.tier == 2, "def_for at_tier 2 builds the family at Tier II")
	var own := GodNight.def_for(_slot(2), "warning")
	t.check(own != null and own.tier == 1, "def_for without at_tier builds it at its own tier")


## Pay follows the played tier: the def carries it, and TierBook scales believers by it.
static func _pay_follows(t) -> void:
	var d := GodNight.def_for(_slot(2), "warning", "aldermere", 2)
	t.check(d != null and d.tier == 2 and TierBook.believers(10, d.tier) == 15, "a card played at Tier II pays the Tier II believers (10 -> 15)")


static func _family_wishes_any_tier(t) -> void:
	var night := Descent.new().setup(GodNight.def_for(_slot(2), "warning", "aldermere", 2), 7)
	t.check(night._ranked(PackedStringArray(), PackedStringArray()).size() >= TierBook.wishes(2),
		"a family's night at Tier II draws from the shared pool, enough for its Tier II wishes")
	t.check(not WishBook.pool_for(2, "").is_empty(), "a night without a family keeps the pool")


static func _banking_clears_night_tier(t) -> void:
	var s := _slot(2)
	s.in_night = "warning"
	s.in_night_tier = 2
	GodNight.bank(s, "warning", PackedStringArray(), _outcome())
	t.check(s.in_night_tier == 0, "bank() clears the night tier")
	s.in_night = "warning"
	s.in_night_tier = 2
	GodNight.forfeit(s)
	t.check(s.in_night_tier == 0, "forfeit() clears the night tier")
	var cards := MissionCards.cards(s)
	t.check(MissionCards.trait_defs(cards[0], s).is_empty(), "a god's night carries no traits")
