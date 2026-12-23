class_name MissionCards
extends RefCounted
## The night's cards (Mission Cards §2): one per tier of the god's ladder, each the seeded pick of that tier's shuffle bag, played at the
## difficulty floor where the family has a layout in the town. Pure: the same save gives the same cards until a night counts.


## The cards for `slot` in `town`. A due Lantern Hunt is the only card, Aldermere's alone ([] elsewhere); then a besieged town's crusade is its only card. Otherwise one card per tier
## 1..slot.tier, a tier the town hosts nothing of left out.
static func cards(slot: GodSlot, town := Conquest.HOME) -> Array[MissionCard]:
	var out: Array[MissionCard] = []
	var hosts := func(id: String) -> bool: return GodNight.can_host(town, id)
	if slot.tutorial_night == TutorialNight.GUIDED and town == Conquest.HOME:  # the guided first night is the only card (TUT-6)
		out.append(TutorialNight.card())
		return out
	var hunt := GodNight.hunt_for(slot)
	if not hunt.is_empty():
		var hid := String(hunt.id)
		if hosts.call(hid):
			out.append(MissionCard.make(hid, int(hunt.tier), int(hunt.tier), true))
		return out
	if Conquest.besieged(slot, town):  # Crusade War (CW3): the besieged town's night is the crusade, its only card
		out.append(MissionCard.make(CrusadeBook.ID, slot.tier, slot.tier, false, true))
		return out
	for k in range(1, slot.tier + 1):
		var id := pick(slot, k, hosts)
		if id == "":
			continue
		var wanted := maxi(k, slot.difficulty_floor)
		var own := k if k <= TierBook.ENDLESS_TOP else TierBook.board_tier(id)  # a stand-in card shows its mission's own tier
		out.append(MissionCard.make(id, own, ScaleBook.play_tier(id, wanted, town)))
	return out


## The mission of tier `k` this night: the first choice of the bag's unplayed missions that `hosts` accepts and that is not the last one
## played (the one before a Hunt is passed over too while another is left), picked by a generator seeded with the god's seed, `k`, the night
## count and "card" -- so the same save gives the same pick and a new night draws anew. With nothing left in the bag the town hosts: any
## hosted live mission of the tier but the last (leaving the bag as it is), then the tier's retired missions it still hosts. "" for none.
static func pick(slot: GodSlot, k: int, hosts: Callable) -> String:
	if k > TierBook.ENDLESS_TOP:
		return _stand_in(slot, k, hosts)
	var pool := PackedStringArray()
	var held := PackedStringArray()  # the mission before a Hunt: only if nothing else is left
	for id in slot.bag_left(k):
		if id == slot.last_mission or not hosts.call(id):
			continue
		if id == slot.before_hunt:
			held.append(id)
		else:
			pool.append(id)
	if pool.is_empty():
		pool = held
	if pool.is_empty():
		for id in TierBook.missions(k):
			if id != slot.last_mission and id != slot.before_hunt and hosts.call(id):
				pool.append(id)
	if pool.is_empty():  # a tier with one hostable mission: nothing else to draw
		for id in TierBook.missions(k):
			if hosts.call(id):
				pool.append(id)
	if pool.is_empty():  # the town hosts none of the tier's live missions: the tier's retired ones it still hosts
		pool = GodNight.retired_hosted(k, hosts, [slot.last_mission, slot.before_hunt])
	if pool.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([slot.seed, k, slot.night, "card"])
	return pool[rng.randi_range(0, pool.size() - 1)]


## The trait defs a card carries: none, as Mission._trait_defs() gives none to a god's night (`god_night`), which every card is played as.
## Here so a card's list says the same thing as the night it starts.
static func trait_defs(_card: MissionCard, _slot: GodSlot) -> Array[TraitDef]:
	var out: Array[TraitDef] = []
	return out


## The card of tier `k` above TierBook.ENDLESS_TOP while the old Tier 3-5 missions are hidden: a seeded pick (as pick()'s) among the bags of
## Tiers 1..ENDLESS_TOP, never a mission already on a lower card of the night, never the last one played (the one before a Hunt passed over
## while another is left). With nothing left in those bags: any hosted live mission of those tiers not yet dealt, then their retired ones.
static func _stand_in(slot: GodSlot, k: int, hosts: Callable) -> String:
	var dealt := PackedStringArray()
	for j in range(1, k):
		var id := pick(slot, j, hosts)
		if id != "":
			dealt.append(id)
	var ok := func(id: String) -> bool: return not dealt.has(id) and hosts.call(id)
	var pool := PackedStringArray()
	var held := PackedStringArray()
	for t in range(1, TierBook.ENDLESS_TOP + 1):
		for id in slot.bag_left(t):
			if id == slot.last_mission or not ok.call(id):
				continue
			if id == slot.before_hunt:
				held.append(id)
			else:
				pool.append(id)
	if pool.is_empty():
		pool = held
	if pool.is_empty():
		for t in range(1, TierBook.ENDLESS_TOP + 1):
			for id in TierBook.missions(t):
				if id != slot.last_mission and ok.call(id):
					pool.append(id)
	if pool.is_empty():
		for t in range(1, TierBook.ENDLESS_TOP + 1):
			for id in GodNight.retired_hosted(t, hosts, dealt):
				if not dealt.has(id):
					pool.append(id)
	if pool.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([slot.seed, k, slot.night, "card"])
	return pool[rng.randi_range(0, pool.size() - 1)]
