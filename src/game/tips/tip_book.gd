class_name TipBook
extends RefCounted
## The tutorial's card table (spec 5.2, 6, 8): every tip card as data, the lookups the screens use, and the copy rules in one place
## (violations()). Pure: no node, no save, no scene. Tips (the host) decides when a card shows; this says what the card is.
##
## A card: {id, screen, trigger, target, title, text, kind, order, after, until, allow, keys, types}. `target` is a key the host screen's
## tip_rect() resolves (&"" = a centred card). `kind` explain = Next / Got it; action = waits for `until` (a condition the host answers),
## and `allow` says what reaches the screen meanwhile: &"target" (only the hole and the card's `keys`) or &"all". `types` (m_arm, m_cast)
## holds a god type's own {target, text, until}; resolved() folds it in.

const TITLE_MAX := 24
const TEXT_MAX := 120
const LINES_MAX := 2
## The card's text width, at UiTheme.TEXT_S (TipOverlay's CARD_W less its padding).
const TEXT_W := 264.0

const SCREENS := [&"title", &"slots", &"god_select", &"chamber", &"world", &"prepare", &"mission", &"results", &"tree", &"faith", &"cube"]
const KINDS := [&"explain", &"action"]
const ALLOWS := [&"target", &"all"]
## Cards that belong to the account, not a save slot: seen once, whatever god is loaded.
const GLOBAL := [&"slots_new", &"god_ring", &"god_type"]
## The guided first night's cards, in the order it shows them (spec 7).
const GUIDED := [&"m_goal", &"m_task", &"m_clock", &"m_wishes", &"m_keys", &"m_tags", &"m_camera", &"m_bar", &"m_arm", &"m_cast", &"m_ascend"]
## The card whose showing releases the guided night's hold (TUT-8).
const RELEASE_ON := &"m_cast"
## Every trigger name but &"enter" (the screen opens) and &"guided" (the guided night asks for it).
const EVENTS := [&"first_point", &"first_faith", &"awaken_ready", &"notice_half", &"fan_open", &"card_flipped", &"first_tier2_card", &"gauge_night",
	&"first_sealed", &"intro_done", &"first_tag", &"first_cast", &"first_why_not", &"first_gaze", &"keeper_sent", &"first_suspicion",
	&"first_wish", &"first_traits", &"threat_cleared", &"ascend_shown", &"cube_plan", &"first_day", &"first_dawn", &"first_tier2_night",
	&"first_hunt", &"wish_failed"]
## Cards whose `keys` must name the keys they let through to the screen.
const NEEDS_KEYS := [&"m_bar", &"m_arm"]

const CARDS: Array = [
	{"id": &"slots_new", "screen": &"slots", "trigger": &"enter", "target": &"new_slot", "title": "A god sleeps here", "text": "Pick an empty slot to wake a new god. Each slot keeps its own god and its own world.", "kind": &"explain", "order": 1, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"god_ring", "screen": &"god_select", "trigger": &"enter", "target": &"ring", "title": "Choose your god", "text": "Six gods, six ways to play. Hover one to read how it plays.", "kind": &"explain", "order": 1, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"god_type", "screen": &"god_select", "trigger": &"enter", "target": &"detail", "title": "How it plays", "text": "Each god has its own tree of powers. You can learn a neighbour's later, at a higher cost.", "kind": &"explain", "order": 2, "after": &"god_ring", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"ch_room", "screen": &"chamber", "trigger": &"enter", "target": &"", "title": "The God's Chamber", "text": "Between nights you stand here. Each object in the room does one thing.", "kind": &"explain", "order": 1, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"ch_bar", "screen": &"chamber", "trigger": &"enter", "target": &"bar", "title": "Your standing", "text": "Your level, your tier and the Lantern's notice of you.", "kind": &"explain", "order": 2, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"ch_table", "screen": &"chamber", "trigger": &"enter", "target": &"station:descend", "title": "The World Table", "text": "Choose the town and the night you descend into.", "kind": &"explain", "order": 3, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"ch_tree", "screen": &"chamber", "trigger": &"first_point", "target": &"station:tree", "title": "The Ability Tree", "text": "Spend ability points here to learn powers and level them up.", "kind": &"explain", "order": 4, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"ch_faith", "screen": &"chamber", "trigger": &"first_faith", "target": &"station:faith", "title": "The Faith Altar", "text": "Believers give Faith. Spend it here on lasting gifts.", "kind": &"explain", "order": 5, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"ch_door", "screen": &"chamber", "trigger": &"awaken_ready", "target": &"station:awaken", "title": "The Rite Door", "text": "Your god can awaken to a higher tier. The rite is fought here.", "kind": &"explain", "order": 6, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"ch_notice", "screen": &"chamber", "trigger": &"notice_half", "target": &"notice", "title": "The Lantern watches", "text": "Lose nights and the Lantern's notice grows. When it fills, the Lantern hunts you.", "kind": &"explain", "order": 7, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"wm_card", "screen": &"world", "trigger": &"fan_open", "target": &"first_card", "title": "Choose a night", "text": "Each card is a night in a town. Click it (or Space) to read its goal, its tier and its pay.", "kind": &"explain", "order": 1, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"wm_wishes", "screen": &"world", "trigger": &"card_flipped", "target": &"card_pay", "title": "The town's wishes", "text": "Grant wishes during the night for extra believers.", "kind": &"explain", "order": 2, "after": &"wm_card", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"wm_tier", "screen": &"world", "trigger": &"first_tier2_card", "target": &"tier_mark", "title": "Harder nights", "text": "A higher tier is a harder night with more to gain.", "kind": &"explain", "order": 3, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"pr_brief", "screen": &"prepare", "trigger": &"enter", "target": &"briefing", "title": "Read the night", "text": "What the town will do, and what you must stop or make happen.", "kind": &"explain", "order": 1, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"pr_might", "screen": &"prepare", "trigger": &"gauge_night", "target": &"might", "title": "Might", "text": "Every power costs Might. It refills over the night.", "kind": &"explain", "order": 2, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"pr_sealed", "screen": &"prepare", "trigger": &"first_sealed", "target": &"sealed", "title": "Barred", "text": "The Lantern has barred one of your powers for this night.", "kind": &"explain", "order": 3, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"pr_go", "screen": &"prepare", "trigger": &"enter", "target": &"manifest", "title": "Descend", "text": "When you are ready, descend into the town.", "kind": &"explain", "order": 4, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_goal", "screen": &"mission", "trigger": &"intro_done", "target": &"objectives", "title": "Your goal", "text": "This is what wins the night. Read it first.", "kind": &"explain", "order": 1, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_task", "screen": &"mission", "trigger": &"intro_done", "target": &"task", "title": "Do this now", "text": "The gold line says the next thing to do. It changes as you go.", "kind": &"explain", "order": 2, "after": &"m_goal", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_clock", "screen": &"mission", "trigger": &"intro_done", "target": &"clock", "title": "Dawn", "text": "The night ends at dawn. Win before the clock runs out.", "kind": &"explain", "order": 3, "after": &"m_task", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_tags", "screen": &"mission", "trigger": &"first_tag", "target": &"nearest_tag", "title": "Marked people", "text": "Gold marks show who matters. Pan the camera: WASD, arrows or middle-button drag.", "kind": &"action", "order": 4, "after": &"", "until": &"camera_moved", "allow": &"all", "keys": [], "types": {}},
	{"id": &"m_camera", "screen": &"mission", "trigger": &"first_tag", "target": &"", "title": "Look around", "text": "Zoom with the wheel. Pan until the marked one is on screen.", "kind": &"action", "order": 5, "after": &"m_tags", "until": &"watchman_seen", "allow": &"all", "keys": [], "types": {}},
	{"id": &"m_bar", "screen": &"mission", "trigger": &"first_tag", "target": &"bar", "title": "Your powers", "text": "Press Ctrl to open your powers. Z and X turn the page.", "kind": &"action", "order": 6, "after": &"m_camera", "until": &"bar_open", "allow": &"target", "keys": [KEY_CTRL], "types": {}},
	{"id": &"m_arm", "screen": &"mission", "trigger": &"first_tag", "target": &"first_tile", "title": "Ready a power", "text": "Ready it: press its number or click it. Aim with the mouse.", "kind": &"action", "order": 7, "after": &"m_bar", "until": &"armed", "allow": &"target", "keys": [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_Z, KEY_X],
		"types": {
			"ruin": {"target": &"tile:smite", "text": "Ready it: press its number or click it. Aim with the mouse.", "until": &"armed:smite"},
			"death": {"target": &"tile:deathmark", "text": "Ready it: press its number or click it. Aim with the mouse.", "until": &"armed:deathmark"},
			"veil": {"target": &"tile:doom", "text": "Ready it: press its number or click it. Aim with the mouse.", "until": &"armed:doom"},
			"passage": {"target": &"tile:skylift", "text": "Ready it to banish: press its number or click it.", "until": &"armed:skylift"},
			"decree": {"target": &"tile:noleave", "text": "Ready it to seal: press its number or click it.", "until": &"armed:noleave"},
			"dominion": {"target": &"tile:discord", "text": "Ready it to confuse: press its number or click it.", "until": &"armed:discord"}}},
	{"id": &"m_cast", "screen": &"mission", "trigger": &"guided", "target": &"", "title": "Act", "text": "", "kind": &"action", "order": 8, "after": &"m_arm", "until": &"main_done", "allow": &"all", "keys": [],
		"types": {
			"ruin": {"target": &"watchman", "text": "Kill the watchman where no one sees. A seen death passes it on.", "until": &"main_done"},
			"death": {"target": &"watchman", "text": "Kill the watchman at his post. The mark takes time, so cast it early.", "until": &"main_done"},
			"veil": {"target": &"watchman", "text": "Kill the watchman where no one sees. A seen death passes it on.", "until": &"main_done"},
			"passage": {"target": &"watchman_out", "text": "Banish the watchman: click him, then ground outside the walls.", "until": &"main_done"},
			"decree": {"target": &"watchman", "text": "Seal the ground round the watchman, then kill him there.", "until": &"main_done"},
			"dominion": {"target": &"watchman", "text": "Confuse the watchman at his post. He wakes sure he dreamt the star.", "until": &"main_done"}}},
	{"id": &"m_cooldown", "screen": &"mission", "trigger": &"first_cast", "target": &"cast_tile", "title": "Waiting", "text": "A used power must rest before it can be used again, and costs Might.", "kind": &"explain", "order": 9, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_keys", "screen": &"mission", "trigger": &"first_cast", "target": &"", "title": "Help is near", "text": "H shows every mark. I explains this night with pictures. B shows your believers.", "kind": &"explain", "order": 10, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_why_not", "screen": &"mission", "trigger": &"first_why_not", "target": &"banner", "title": "Why it did not count", "text": "When a power lands but does not count, this line says why.", "kind": &"explain", "order": 11, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_gaze", "screen": &"mission", "trigger": &"first_gaze", "target": &"gaze", "title": "Halcyon's Gaze", "text": "Deaths seen by the town draw the Lantern's eye. Act where no one sees.", "kind": &"explain", "order": 12, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_bell", "screen": &"mission", "trigger": &"keeper_sent", "target": &"keeper", "title": "The bell", "text": "A frightened town rings the bell for help. Stop the keeper or the warning spreads.", "kind": &"explain", "order": 13, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_suspicion", "screen": &"mission", "trigger": &"first_suspicion", "target": &"suspicion", "title": "They begin to wonder", "text": "Strange events make the town uneasy. If it fills, they know a god is here.", "kind": &"explain", "order": 14, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_wishes", "screen": &"mission", "trigger": &"first_wish", "target": &"wishes", "title": "The town prays", "text": "These are prayers. Grant them for more believers.", "kind": &"explain", "order": 15, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_traits", "screen": &"mission", "trigger": &"first_traits", "target": &"traits", "title": "This town", "text": "Every town has its own ways. TAB shows them all night.", "kind": &"explain", "order": 16, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_threat", "screen": &"mission", "trigger": &"threat_cleared", "target": &"", "title": "That was close", "text": "Red means you are about to lose. The card says what to stop and how long you have.", "kind": &"explain", "order": 17, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"m_ascend", "screen": &"mission", "trigger": &"ascend_shown", "target": &"ascend", "title": "Ascend", "text": "The night is won. Ascend now, or stay to grant more wishes.", "kind": &"explain", "order": 18, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"lf_day", "screen": &"mission", "trigger": &"first_day", "target": &"clock", "title": "Day", "text": "By day the town sees more and further.", "kind": &"explain", "order": 19, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"lf_tier2", "screen": &"mission", "trigger": &"first_tier2_night", "target": &"rule_plate", "title": "A new rule", "text": "Harder nights add a rule of their own. I explains it.", "kind": &"explain", "order": 20, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"lf_hunt", "screen": &"mission", "trigger": &"first_hunt", "target": &"objectives", "title": "The Lantern hunts", "text": "Tonight the Lantern comes for your believers.", "kind": &"explain", "order": 21, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"lf_wish_fail", "screen": &"mission", "trigger": &"wish_failed", "target": &"struck_wish", "title": "A broken prayer", "text": "Some prayers can be lost. A lost wish costs nothing more, but its believers are gone.", "kind": &"explain", "order": 22, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"lf_dawn", "screen": &"mission", "trigger": &"first_dawn", "target": &"", "title": "Misty dawn", "text": "Thick mist lies on two quarters all morning. People see less far in it. Act there.", "kind": &"explain", "order": 23, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"rs_gain", "screen": &"results", "trigger": &"enter", "target": &"gain", "title": "What you gained", "text": "Divine Power raises your level. Believers stay yours.", "kind": &"explain", "order": 1, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"rs_wishes", "screen": &"results", "trigger": &"enter", "target": &"wish_rows", "title": "Wishes", "text": "Granted wishes are counted here.", "kind": &"explain", "order": 2, "after": &"rs_gain", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"tr_points", "screen": &"tree", "trigger": &"enter", "target": &"points", "title": "Ability points", "text": "Each level gives a point. Spend it to learn a power or level one up.", "kind": &"explain", "order": 1, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"tr_level", "screen": &"tree", "trigger": &"enter", "target": &"learned", "title": "Levels", "text": "A power has five levels. Level five changes how it works.", "kind": &"explain", "order": 2, "after": &"tr_points", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"fa_buy", "screen": &"faith", "trigger": &"enter", "target": &"first_row", "title": "Spend Faith", "text": "Each gift lasts for every night after.", "kind": &"explain", "order": 1, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"cu_plan", "screen": &"cube", "trigger": &"cube_plan", "target": &"maze", "title": "The rite", "text": "Shape the maze before the rite begins.", "kind": &"explain", "order": 1, "after": &"", "until": &"", "allow": &"", "keys": [], "types": {}},
	{"id": &"cu_gate", "screen": &"cube", "trigger": &"cube_plan", "target": &"gate_spot", "title": "Gates", "text": "Place a gate to turn the enemy's path.", "kind": &"action", "order": 2, "after": &"cu_plan", "until": &"gate_set", "allow": &"target", "keys": [], "types": {}},
	{"id": &"cu_tree", "screen": &"cube", "trigger": &"cube_plan", "target": &"tree", "title": "The sacred tree", "text": "Your believers chant and the tree grows. Hold until dawn.", "kind": &"explain", "order": 3, "after": &"cu_gate", "until": &"", "allow": &"", "keys": [], "types": {}},
]


## A card by id, or {} when unknown.
static func card(id: StringName) -> Dictionary:
	for c: Dictionary in CARDS:
		if c.id == id:
			return c
	return {}


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for c: Dictionary in CARDS:
		out.append(c.id)
	return out


## A screen's cards, by order.
static func for_screen(screen: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Dictionary in CARDS:
		if c.screen == screen:
			out.append(c)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.order) < int(b.order))
	return out


## The cards a named event raises, by order.
static func for_event(event: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Dictionary in CARDS:
		if c.trigger == event:
			out.append(c)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.order) < int(b.order))
	return out


## The card with its god type's own target, text and until folded in; a type without a variant keeps the card's own.
static func resolved(id: StringName, god_type: String) -> Dictionary:
	var c := card(id).duplicate(true)
	var types: Dictionary = c.get("types", {})
	if types.has(god_type):
		var v: Dictionary = types[god_type]
		for k in ["target", "text", "until"]:
			if v.has(k):
				c[k] = v[k]
				if k != "text":
					c[k] = StringName(v[k])
	return c


static func is_global(id: StringName) -> bool:
	return GLOBAL.has(id)


## One line per breach of every rule a table must keep (spec 5.2, 8). The test runs it on the real and on a seeded table.
static func violations(cards: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var seen := {}
	var by_screen := {}
	for c: Dictionary in cards:
		var id := StringName(c.get("id", &""))
		if not by_screen.has(StringName(c.get("screen", &""))):
			by_screen[StringName(c.get("screen", &""))] = {}
		by_screen[StringName(c.get("screen", &""))][id] = true
	for c: Dictionary in cards:
		var id := StringName(c.get("id", &""))
		var who := String(id)
		if seen.has(id):
			out.append("%s: id used twice" % who)
		seen[id] = true
		var screen := StringName(c.get("screen", &""))
		if not SCREENS.has(screen):
			out.append("%s: screen '%s' is not one of the screens" % [who, screen])
		var trigger := StringName(c.get("trigger", &""))
		if trigger != &"enter" and trigger != &"guided" and not EVENTS.has(trigger):
			out.append("%s: trigger '%s' is not enter, guided or a known event" % [who, trigger])
		var after := StringName(c.get("after", &""))
		if after != &"" and not (by_screen.get(screen, {}) as Dictionary).has(after):
			out.append("%s: after '%s' is not a card on the same screen" % [who, after])
		var kind := StringName(c.get("kind", &""))
		if not KINDS.has(kind):
			out.append("%s: kind '%s' is not explain or action" % [who, kind])
		if kind == &"action":
			if StringName(c.get("until", &"")) == &"":
				out.append("%s: an action card needs an until" % who)
			if not ALLOWS.has(StringName(c.get("allow", &""))):
				out.append("%s: an action card needs allow target or all" % who)
		if not (c.get("keys", null) is Array):
			out.append("%s: keys is missing (an Array of Key codes, [] by default)" % who)
		elif NEEDS_KEYS.has(id) and (c["keys"] as Array).is_empty():
			out.append("%s: keys must name the keys it lets through" % who)
		_check_title(out, who, String(c.get("title", "")))
		_check_text(out, who, String(c.get("text", "")))
		var types: Dictionary = c.get("types", {})
		for type in types:
			var v: Dictionary = types[type]
			_check_text(out, "%s/%s" % [who, type], String(v.get("text", "")))
	return out


static func _check_title(out: PackedStringArray, who: String, title: String) -> void:
	if title.length() > TITLE_MAX:
		out.append("%s: title is %d characters (max %d)" % [who, title.length(), TITLE_MAX])
	elif UiTheme.width(title, UiTheme.TEXT_L) > TEXT_W:
		out.append("%s: title is wider than the card's text" % who)
	_check_words(out, who, title)


static func _check_text(out: PackedStringArray, who: String, text: String) -> void:
	if text.length() > TEXT_MAX:
		out.append("%s: text is %d characters (max %d)" % [who, text.length(), TEXT_MAX])
	var lines := UiTheme.wrap(text, TEXT_W, UiTheme.TEXT_S).size()
	if lines > LINES_MAX:
		out.append("%s: text is %d lines at the card's width (max %d)" % [who, lines, LINES_MAX])
	_check_words(out, who, text)


static func _check_words(out: PackedStringArray, who: String, text: String) -> void:
	if text.contains("!"):
		out.append("%s: no exclamation marks" % who)
	var power := PowerBook.named_in(text)
	if power != "":
		out.append("%s: names the power '%s'" % [who, power])
