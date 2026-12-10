class_name Descent
extends RefCounted
## One night on the tier board (v0.11 M1, spec §4-§6): its tier, Halcyon's Gaze at Tier 5 for a director that keeps none,
## the wishes heard at the descent, and what the night earns. Mission makes one per board night and hands it to
## each act's Rules (attach()), which step it every frame before the objectives are checked and hold the night open once
## its main objective is done.

## The main objective's believers before the tier's multiplier (spec §4).
const MAIN_REWARD := 10
## Granted wishes lost on a night not ascended (spec §6), by the reason it ended; any clock's end is dawn's.
const LOST := {"gaze": "lost: Halcyon saw you", "bell": "lost: the bell tolled",
	"lantern": "lost: the Lantern heard", "escapes": "lost: the people escaped"}
const LOST_DAWN := "lost: dawn came"
const LOST_ANY := "lost: the night was lost"
## The banners when a wish is granted, and when one fails (spec §5.1-§5.2).
const GRANTED_BANNER := "A WISH IS GRANTED"
const FAILED_BANNER := "A PRAYER GOES UNANSWERED"
## The banner when a keep wish first turns held after being open (spec §10).
const HELD_BANNER := "A WISH IS HELD"
## The reasons that are a clock's end: dawn, Last Judgement's timeout, the Vigil Flame's, Broken Lanterns', the tide, Mira's
## too few.
const DAWNS := ["dawn", "timeout", "late", "relit", "tide", "few"]
## What the night's note says when a trait's wish is not the first the card named (Trait Wishes, rule 3): filled with the first pick's
## words (WishDef.absent), or the trait's name when the trait itself is not in town.
const FALLBACK_NOTE := "%s: another prayer is heard"


## Halcyon's Gaze at Tier 5 (spec §4): a seen death adds TierBook.GAZE_SHARE of GazeMeter.SEEN_DEATH.
class TierGaze extends GazeMeter:
	func seen_death() -> void:
		add(GazeMeter.SEEN_DEATH * TierBook.GAZE_SHARE)


var def: MissionDef
var tier := 1
## The seed the wishes are drawn from (seed_for()).
var wish_seed := 0
## Tier 5's Gaze, shared by every act of the night; null below TierBook.GAZE_TIER.
var gaze: GazeMeter
## The wishes heard at the descent (spec §5), in the order drawn.
var wishes: Array[Wish] = []
## The ledger (spec §6.3): source id -> {state: "granted" or "failed", reward}. A wish is written once, when it ends; earned() and
## report() read it, so a source id pays once however often the wish is checked.
var ledger := {}
## The wishes have been heard: only once a night, at its first act.
var _heard := false
## Seconds the night's earlier acts took (The Long Night), for the time to the main objective.
var _before := 0.0
var _crowd: Crowd
## The Civilization Traits the night carries (spec §5; set_traits()): none below Tier 3, none on a God Night.
var traits: Array[CivTrait] = []
## The traits' setup() has run: once a night, in its first reserve().
var _traits_set := false
## What the plate says about the trait wishes that fell back (FALLBACK_NOTE), one line each, in trait order.
var notes := PackedStringArray()
## Trait id -> Array[WishDef]: a test's or an audit's own options for that trait, its first pick at index 0. Used in place of the pool.
var forced_trait_wishes := {}
## The god type behaviour_check --god=<type>:<tier> names for a def that carries none (the gate and the references see the type; the HUD does not).
var god_override := ""
## The RNG choose() and bind() draw from (seeded `wish_seed`); never the ranking's and never the crowd's.
var _rng: RandomNumberGenerator
## The night's wishes a test or `--wishes=` forces (Wish Rework WR-4; Shared Wish Pool spec §6.1 step 9): heard in place of the pick, on
## any tier, whatever the mission.
var forced_mission_wishes: Array[WishDef] = []
## The ranked wishes not yet heard, in the night's order: the fallbacks and the late ordinary wishes (Shared Wish Pool spec §6.1).
var _rest: Array[WishDef] = []
## The keep wishes seen open and not held (_note_held()), and those whose A WISH IS HELD has been said.
var _unheld := {}
var _told_held := {}
## attach() has bound the mission wishes: once a night.
var _bound := false
var _town: Town


## The seed a board night's wishes are drawn from (spec §5.1): the nights played and the mission, so a restart -- or a night
## abandoned and begun again -- hears the same wishes, and a counted night redraws.
static func seed_for(night: int, id: String) -> int:
	return hash([night, id])


func setup(p_def: MissionDef, p_seed: int) -> Descent:
	def = p_def
	tier = maxi(p_def.tier, 1)
	wish_seed = p_seed
	return self


## The night's traits, made fresh from `defs` (Civilization Traits §4): only at Tier 3 and up, whatever is asked.
func set_traits(defs: Array[TraitDef]) -> void:
	traits.clear()
	if tier < TraitBook.TIER:
		return
	for d in defs:
		traits.append(d.make_trait())


## The seed a trait's wish is drawn from (Trait Wishes): the night's, its own salt and the trait's id, so a trait's wish never moves
## the ordinary draw nor another trait's.
static func trait_seed(night_seed: int, trait_id: String) -> int:
	return night_seed ^ WishBook.TRAIT_SALT ^ hash(trait_id)


## `m` -- the mission, or the act being played -- holds the win (spec §6): a single mission does; a night only in its last act.
func holds(m: MissionDef) -> bool:
	return not (m is ActDef) or (m as ActDef).is_last()


## An act is being built (Mission._build_act(), once its director is made and before its setup()): the first act hears the
## wishes (spec §5.1), and the director reserves their people, so nothing it gathers or appoints in its own setup() --
## escorts, attendants, a mayor, the Faithful -- is a wisher or a wish target. Safe to call again: the wishes are heard once. Its buildings too (v0.11 M2: Wish.places()), so no granary or debtor's house is a wish's.
func reserve(rules: Rules, director: MissionDirector) -> void:
	_crowd = rules.crowd()
	_town = rules.town()
	if not _heard:
		_heard = true
		if director != null:
			director.before_wishes(rules.crowd())  # (a varied night draws its places first: the board Warning's posts)
			rules.crowd().wish_keepout = director.wish_keepout()
		hear(rules.crowd(), rules.town(), rules.loadout, director)
	_reserve_wishes(director)  # the ordinary wishes' people, before the traits' setup() (as ever)
	if not _traits_set:
		# Once a night, after the wishes are heard and their people reserved, so every reserved person is known; each trait on its own RNG.
		_traits_set = true
		var lent: Array = []
		for tr in traits:
			var rng := RandomNumberGenerator.new()
			rng.seed = wish_seed ^ TraitBook.SALT ^ hash(tr.def.id)
			tr.setup(rules.crowd(), rules.town(), director, rng)
			if director != null:
				# Straight after its own setup() (ruling R6): the next trait's people are never this one's.
				for p in tr.people():
					if not director.reserved.has(p):
						director.reserved.append(p)
				# claimed() too, but only until the traits are set up: the festival's goers are not its people() (it reserves no one,
				# step 1's ruling R13), yet no later trait may take them as its own.
				for p in tr.claimed():
					if not director.reserved.has(p):
						director.reserved.append(p)
						lent.append(p)
		for p in lent:
			director.reserved.erase(p)
		hear_traits(rules.crowd(), rules.town(), rules.loadout)
	if director != null:
		_reserve_wishes(director)
		# Every act's director (ruling R13): the traits' people are no one's to gather or appoint.
		for tr in traits:
			for p in tr.people():
				if not director.reserved.has(p):
					director.reserved.append(p)


## Every wish's people and buildings are reserved on `director`.
func _reserve_wishes(director: MissionDirector) -> void:
	if director == null:
		return
	for w in wishes:
		for p in w.people():
			if not director.reserved.has(p):
				director.reserved.append(p)
		for s in w.places():
			if not director.reserved_places.has(s):
				director.reserved_places.append(s)


## An act begins (Mission._build_act(), once its director is set up): its Rules step this night and pass its casts to the
## wishes; at Tier 5 a director with no Gaze of its own gets the night's, one Gaze for every act. It reserves the wishes'
## people too (reserve()), for a director that was not given them before its setup().
func attach(rules: Rules, director: MissionDirector) -> void:
	reserve(rules, director)
	rules.descent = self
	if not rules.cast_made.is_connected(_on_cast):
		rules.cast_made.connect(_on_cast)
	if not _bound and director != null:
		_bound = true
		_bind_mission(director)  # the director is set up: its people and places are known (spec §5.2, step 2)
	if tier >= TierBook.GAZE_TIER and director != null and (director.gaze == null or director.gaze == gaze):
		if gaze == null:
			gaze = TierGaze.new()
		director.gaze = gaze
	if (gaze != null or not traits.is_empty()) and not _crowd._field.enemy_killed.is_connected(_on_killed):
		_crowd._field.enemy_killed.connect(_on_killed)


## The night's town is set (Mission._apply_night_rules(), once, after NightRules): each trait settles it (CivTrait.settle()), so one that
## keeps people indoors (Curfew) takes them from those NightRules left out, and NightRules picks as it would without it.
func settle(reserved: Array, director: MissionDirector) -> void:
	for tr in traits:
		tr.settle(reserved, director)


## The town prays (Shared Wish Pool spec §6.1): the whole pool ranked for the night (WishPool.ranked(): its own RNG, then the tier, the
## mission's tags, the loadout and the town's caps filter it), the first TierBook.wishes(tier) minus the traits' compatible with each other,
## or the forced list. Each def's choose() finds its wisher and what it owns; one the town cannot give is replaced by the next compatible
## wish down the rest, and the plate says so. The director's people are bound later, in attach(). `director` (made and tuned, not yet set up)
## leaves out a wish it already refuses (Mission Cards ruling R11: the Lost Lamb's own on a night of many faithful).
func hear(crowd: Crowd, town: Town, powers := PackedStringArray(), director: MissionDirector = null) -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = wish_seed
	notes = PackedStringArray()
	var picks: Array[WishDef] = forced_mission_wishes.duplicate()
	var ranked := _ranked(powers, first_skip())
	if director != null:
		ranked.assign(ranked.filter(func(d: WishDef) -> bool: return director.wish_fits(d)))
	if picks.is_empty():
		picks = WishPool.pick(ranked, maxi(TierBook.wishes(tier) - traits.size(), 0))
	# A trait's first pick's twin is left for later (hear_traits()): `ranked` already leaves it out.
	_rest = ranked.filter(func(d: WishDef) -> bool: return not _has_def(picks, d))
	var taken: Array = []
	wishes = []
	for i in picks.size():
		var first := picks[i]
		var ahead := picks.slice(i + 1)
		var heard: Wish = null
		if _fits_heard(first, []):  # every pick, as every fallback, is compatible with the wishes already heard
			heard = _try_def(first, crowd, town, taken)
		if heard == null:
			notes.append(FALLBACK_NOTE % _absent(first))
			heard = _next_wish(crowd, town, taken, [], ahead)
		if heard != null:
			wishes.append(heard)


## The night's god type for the draw (ruling P7): the def's (GodNight.def_for), else the harness's (`god_override`, behaviour_check --god), else "" = unknown.
func god() -> String:
	return def.god_type if def.god_type != "" else god_override


## The pool ranked for this night (the town's caps from the active city, the same one the board card reads through `def.city`).
func _ranked(powers: PackedStringArray, skip: PackedStringArray) -> Array[WishDef]:
	var caps := WishPool.caps(def.id, def, City.current())
	return WishPool.ranked(wish_seed, tier, def.mission_tags, powers, caps, skip, def.id, god())


## The shadows of the traits' first picks (WishDef.shadows): ordinary wishes the night leaves out so a trait's first pick stands alone.
func first_skip() -> PackedStringArray:
	var skip := PackedStringArray()
	for d in first_picks():
		skip.append_array(d.shadows)
	return skip


## `defs` has a def with `d`'s id (ruling C17: by id, so a def that was picked and failed is never a fallback).
static func _has_def(defs: Array, d: WishDef) -> bool:
	for x: WishDef in defs:
		if x.id == d.id:
			return true
	return false


## `d` made, given its people (choose()) and heard; null when the town cannot give them.
func _try_def(d: WishDef, crowd: Crowd, town: Town, taken: Array) -> Wish:
	var w := d.instance()
	if not w.choose(crowd, town, _rng, taken):
		return null
	_adopt(w)
	return w


## `d` is compatible with every wish heard but those in `besides`.
func _fits_heard(d: WishDef, besides: Array) -> bool:
	for w in wishes:
		if not besides.has(w) and not WishPool.compatible(w.def, d):
			return false
	return true


## The next candidate down `_rest` that is compatible with every wish heard (but those in `besides`) and with the picks still
## to be heard (`ahead`), and whose choose() finds its people; each one tried leaves the list. Null when none is left.
func _next_wish(crowd: Crowd, town: Town, taken: Array, besides: Array, ahead: Array = []) -> Wish:
	while not _rest.is_empty():
		var d: WishDef = _rest.pop_front()
		var fits := _fits_heard(d, besides)
		for a: WishDef in ahead:
			fits = fits and WishPool.compatible(a, d)
		if not fits:
			continue
		var heard := _try_def(d, crowd, town, taken)
		if heard != null:
			return heard
	return null


## The plate's words for a wish the town could not give (the def's `absent`, else its name).
static func _absent(d: WishDef) -> String:
	return d.absent if d.absent != "" else d.label()


## Binds every mission wish to the director (spec §5.2, step 2; attach(), once, after the director's setup()). A wish the town cannot give
## is dropped for the next compatible candidate, whose wisher is a lay person the director has neither reserved nor appointed, and the
## plate says so. Nothing here moves, holds or reserves one of the director's people.
func _bind_mission(director: MissionDirector) -> void:
	var i := 0
	while i < wishes.size():
		var w := wishes[i] as MissionWish
		if w == null or w.bound:
			i += 1
			continue
		if director.wish_fits(w.def) and w.bind(director, _taken_besides(w)):  # (Mission Cards §6.4: a director may refuse a wish its night cannot keep true)
			w.bound = true
			i += 1
			continue
		w.release()
		notes.append(FALLBACK_NOTE % _absent(w.def))
		var repl := _bind_replacement(w, director)
		if repl == null:
			wishes.remove_at(i)
		else:
			wishes[i] = repl
			i += 1
	for w in wishes:  # a replacement's wisher is set aside as the others' were; no building is (route_points() would move)
		for p in w.people():
			if not director.reserved.has(p):
				director.reserved.append(p)


## The next candidate compatible with the wishes besides `gone`, whose people are lay and none the director's, and whose bind() holds; null
## when none is.
func _bind_replacement(gone: Wish, director: MissionDirector) -> Wish:
	while true:
		var taken := taken_for(null)
		taken.append_array(director.reserved)
		taken.append_array(director.appointed())
		taken.append_array(director.reserved_places)
		var w := _next_wish(_crowd, _town, taken, [gone])
		if w == null:
			return null
		var mw := w as MissionWish
		if mw == null:
			return w
		if director.wish_fits(mw.def) and mw.bind(director, taken):
			mw.bound = true
			return w
		w.release()
	return null


## What the night's other wishes and the traits have set aside, for a wish that chooses its own place at bind() (spec §6.3).
func _taken_besides(w: Wish) -> Array:
	var out: Array = []
	for o in wishes:
		if o != w:
			out.append_array(o.people())
			out.append_array(o.places())
	for tr in traits:
		out.append_array(tr.claimed())
	return out


## A wish just heard: its reward at the night's multiplier, and its source id.
func _adopt(w: Wish) -> void:
	w.reward = reward(w.def.reward)
	w.heard_as(wish_seed, def.id if def != null else "")


## Each trait's first pick (Trait Wishes), in trait order, from the mission's tags; a trait with none adds nothing.
func first_picks() -> Array[WishDef]:
	var out: Array[WishDef] = []
	for tr in traits:
		var d: WishDef = null
		if forced_trait_wishes.has(tr.def.id):
			var forced: Array = forced_trait_wishes[tr.def.id]
			d = forced[0] if not forced.is_empty() else null
		else:
			d = WishBook.trait_pick(tr.def.id, trait_seed(wish_seed, tr.def.id), def.mission_tags)
		if d != null:
			out.append(d)
	return out


## The traits' wishes, then the late ordinary ones (Trait Wishes; called once the traits' setup() has run): each trait heard
## is given its first pick or, when the town cannot give it, the next of its options that fits, and the night says so (notes); a
## trait not in town gives none. The night then goes on down the ordinary order until it holds TierBook.wishes(tier).
func hear_traits(crowd: Crowd, town: Town, powers := PackedStringArray()) -> void:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.seed = wish_seed
		_rest = _ranked(powers, first_skip())
	var ordinary := PackedStringArray()
	for w in wishes:
		ordinary.append(w.def.id)
	for tr in traits:
		if not tr.heard():
			notes.append(FALLBACK_NOTE % tr.def.name)
			continue
		var options: Array[WishDef] = []
		if forced_trait_wishes.has(tr.def.id):
			options.assign(forced_trait_wishes[tr.def.id])
		else:
			options = WishBook.trait_options(tr.def.id, def.mission_tags)
		if options.is_empty():
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = trait_seed(wish_seed, tr.def.id)
		var at := WishBook.pick_index(rng, options.size())
		if forced_trait_wishes.has(tr.def.id):
			at = 0
		var first := options[at]
		var w := WishBook.draw_trait(options, at, tr, crowd, town, rng, taken_for(tr), ordinary)
		if w != null:
			_adopt(w)
			wishes.append(w)
		if w == null or w.def != first:
			notes.append(FALLBACK_NOTE % first.absent)
	# The late ordinary wishes go on down the same rest, compatible with every wish heard (shadows included).
	while wishes.size() < TierBook.wishes(tier):
		var late := _next_wish(crowd, town, taken_for(null), [])
		if late == null:
			break
		wishes.append(late)


## Everyone and everything the night's wishes have set aside, and the people every trait claims but `tr`'s own (`tr` null: all
## traits'): what a wish heard now must leave alone (Trait Wishes, rules R5-R6).
func taken_for(tr: CivTrait) -> Array:
	var out: Array = []
	for w in wishes:
		out.append_array(w.people())
		out.append_array(w.places())
	for o in traits:
		if o != tr:
			out.append_array(o.claimed())
	return out


## An act is over and another follows (The Long Night): its seconds count toward the night's time.
func next_act(rules: Rules) -> void:
	_before += rules.elapsed()


## One frame of the night, from Rules.advance(): Tier 5's Gaze judges the deaths noted, and each open wish runs and is judged
## -- granted (its wisher believes) or failed, each with its banner.
func step(rules: Rules, delta: float) -> void:
	if gaze is TierGaze and _crowd != null:
		gaze.judge_deaths(_crowd)
	for tr in traits:
		tr.step(rules, delta)
	for w in wishes:
		if w.status != Objective.Status.PENDING:
			continue
		w.step(rules, delta)
		match w.check(rules):
			Objective.Status.DONE:
				w.grant()
				_record(w)
				rules.banner.emit(GRANTED_BANNER)
			Objective.Status.FAILED:
				_record(w)
				rules.banner.emit(FAILED_BANNER)
			_:
				_note_held(w, rules)


## A keep wish that was open and not held now holds: its banner, once (spec §10). A wish held from its first frame says nothing.
func _note_held(w: Wish, rules: Rules) -> void:
	if not w.def.keep:
		return
	var held_now := w.held()
	if held_now and _unheld.has(w) and not _told_held.has(w):
		_told_held[w] = true
		rules.banner.emit(HELD_BANNER)
	if not held_now:
		_unheld[w] = true


## Writes an ended wish into the ledger (spec §6.3), once: a source id already there is left as it stands.
func _record(w: Wish) -> void:
	if w.status == Objective.Status.PENDING:
		return
	var id := w.source_id()
	if not ledger.has(id):
		ledger[id] = {"state": Wish.state_name(w.status), "reward": w.reward}


## Every wish that has ended is in the ledger (a wish a test or a caller ended without step()).
func _sync() -> void:
	for w in wishes:
		_record(w)


## The night ends (spec §6.3; Mission, once, before the report): on an ascent every held keep wish becomes granted -- its wisher
## believes, the ledger writes it -- and an unheld one stays open (unanswered). Caught or lost, nothing changes. Safe to call again.
func close(rules: Rules) -> void:
	for w in wishes:  # a deed decided just before the night ended (an at-win wish at main_won) is judged now
		if w.status == Objective.Status.PENDING and not w.def.keep and w.check(rules) == Objective.Status.DONE:
			w.grant()
	if rules.ascended:
		for w in wishes:
			if w.status == Objective.Status.PENDING and w.def.keep and w.held():
				w.status = Objective.Status.DONE
				w.grant()
	_sync()


## Open keep wishes whose thing is safe now (spec §6.1).
func held_count() -> int:
	var n := 0
	for w in wishes:
		if w.status == Objective.Status.PENDING and w.def.keep and w.held():
			n += 1
	return n


func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	if gaze != null:
		gaze.note_death(e.ground_pos)
	for tr in traits:
		tr.on_killed(e, kind)


func _on_cast(_slot: int, key: String, at: Vector2) -> void:
	for tr in traits:
		tr.on_cast(key, at)
	for w in wishes:
		if w.status == Objective.Status.PENDING:
			w.on_cast(key, at)


## The player engages the timed wish `i` (spec §5.2: its tag clicked); true when it was waiting and now runs.
func engage(i: int) -> bool:
	return i >= 0 and i < wishes.size() and wishes[i].engage()


## The wishes' tags (spec §5.1), each open wish's in turn.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	for w in wishes:
		out.append_array(w.tags())
	for tr in traits:
		out.append_array(tr.tags())
	return out


## Lets go of the world's signals (Mission.start() before a fresh night).
func release() -> void:
	for w in wishes:
		w.release()
	for tr in traits:
		tr.release()
	if is_instance_valid(_crowd) and _crowd._field != null and _crowd._field.enemy_killed.is_connected(_on_killed):
		_crowd._field.enemy_killed.disconnect(_on_killed)


## A reward at the night's multiplier (spec §4).
func reward(base: int) -> int:
	return TierBook.believers(base, tier)


func main_reward() -> int:
	return reward(MAIN_REWARD)


## What the night banks (spec §6): nothing before the main objective; its believers once it is done; and, ascended, every
## granted wish's too, and each trait's bonus (Civilization Traits §6) at the same multiplier.
func earned(rules: Rules) -> int:
	if not rules.main_done:
		return 0
	var total := main_reward()
	if rules.ascended:
		_sync()
		for id: String in ledger:
			total += int(ledger[id].reward) if String(ledger[id].state) == "granted" else 0
		for tr in traits:
			total += reward(tr.bonus())
	return total


## Why granted wishes are lost (spec §6), from how the night ended; "" for an ascent.
func lost_text(rules: Rules) -> String:
	if rules.ascended:
		return ""
	var why := rules.caught if rules.main_done else rules.over_reason
	if why in DAWNS:
		return LOST_DAWN
	return String(LOST.get(why, LOST_ANY))


## The night's report for the results and the save (spec §6), merged into the result by Mission: {"descend": {tier, main,
## main_time, main_reward, ascended, caught, wishes, lost_text, earned, kept, sources, traits}}. Each wish is {text, trait, type, source,
## reward, state, lost}, its state "granted", "held" (a keep wish not yet confirmed), "failed" or "unanswered" (still open at the end).
## `lost` marks a granted or held wish not banked; `kept` counts the banked ones, and `sources` lists them as {id, reward} for the save's
## guard (DescendState.bank(), GodNight.bank()). Each trait is {name, gain, cost, bonus}: `bonus` the believers
## its gain banks on an ascent, at the tier's multiplier as earned() adds them (Civilization Traits §6.3, ruling R17).
func report(rules: Rules) -> Dictionary:
	var lost := lost_text(rules)
	var rows := []
	var kept := 0
	var sources := []
	_sync()
	for w in wishes:
		var state := Wish.state_name(w.status, w.def.keep and w.held())
		if state == "open":
			state = "unanswered"
		var gone := (state == "granted" or state == "held") and lost != ""
		if state == "held" and gone:
			state = "lost"  # a held keep wish is confirmed only by an ascent: on any other night it is lost, not held
		if state == "granted" and not gone:
			kept += 1
			sources.append({"id": w.source_id(), "reward": w.reward})
		rows.append({"text": w.def.label(), "trait": w.def.trait_name(), "type": w.def.type_name(), "source": w.source_id(),
			"reward": w.reward, "state": state, "lost": gone,
			"why": w.why_not() if state == "failed" or state == "unanswered" else ""})
	var trait_rows := []
	for tr in traits:
		trait_rows.append({"name": tr.def.name, "gain": tr.gain_text(), "cost": tr.cost_text(), "bonus": reward(tr.bonus())})
	return {"descend": {"tier": tier, "main": rules.main_done, "main_time": _before + rules.main_time if rules.main_done else 0.0,
		"main_reward": main_reward(), "ascended": rules.ascended, "caught": rules.caught, "wishes": rows, "lost_text": lost,
		"earned": earned(rules), "kept": kept, "sources": sources, "traits": trait_rows}}
