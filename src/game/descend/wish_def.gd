class_name WishDef
extends RefCounted
## One wish of the pool (v0.11 M1, spec §5.3): its words on the HUD, its type, its believers before the tier's multiplier,
## the Wish script that runs it with that script's settings, and the mission tags it is never drawn beside.

var id := ""
## "Burn the moneylender's house": the HUD's line, and the results'.
var text := ""
var reward := 0
## A Wish script (RuinWish, PunishWish, ...), made fresh for each night the wish is heard.
var runner: GDScript
## The script's own settings: a target's role and label, "unseen", ...
var params := {}
## The eight types of wish (Wish Rework spec §3.1), the GDD's wish types.
const CATEGORIES := [&"salvation", &"vengeance", &"prosperity", &"freedom", &"ambition", &"reunion", &"devotion", &"malice"]

## Mission tags (MissionDef.mission_tags) the wish is never drawn beside.
var clashes := PackedStringArray()
## The lowest tier whose nights can hear it (v0.11 M3): 1 for most, Omen's own two 2. WishBook.pool_for() leaves out the higher
## ones before the draw shuffles, so a Tier 1 night shuffles exactly the wishes it always did.
var min_tier := 1
## Exactly what the player must do (Discord #ideas "Wish not clear", 2026-11-19): shown under the wish on the prayers plate and
## in the opened wish list, naming the act and the tag to look for.
var how := ""
## Routes (Wish Rework spec §2): each a set of power keys one of which is enough to grant the wish; empty for a wish any route can
## reach (every wish today). WishBook.routable() skips a wish none of whose sets lie inside the night's loadout.
var routes: Array[PackedStringArray] = []
## The god types that proved the wish (Shared Wish Pool, ruling P7): a night whose MissionDef.god_type is one of them may hear it; an unknown
## type ("": a test world, --god-draft) skips nothing, and an empty list is no filter. Set by WishPool from its PROVEN table.
var gods := PackedStringArray()
## A keep wish (spec §6.2): never granted before the ascent; Descent.close() grants it then if Wish.held().
var keep := false
## An at-win deed (spec §6.2): judged once, when the main objective is won.
var at_win := false
## The GDD's name for a mission wish ("Unheard Omen"); "" for an ordinary or trait wish, whose `text` is its name.
var title := ""
## The mission whose night hears this wish; "" for an ordinary or trait wish.
var mission_id := ""
## The wish's type: one of CATEGORIES, never empty (every wish has one).
var category: StringName = &""
## The Civilization Trait whose night hears this wish ("" for an ordinary wish): TraitBook's id.
var trait_id := ""
## Ordinary wish ids never heard beside this one (spec §4.4): a wish of the same kind of errand in the same night would share its men.
var shadows := PackedStringArray()
## The plate's words when the town cannot give this wish ("the festival master is not in town tonight"): the night's note names it.
var absent := ""
## The wish names this trait's own people (its goers, preachers, workers): only such a wish may reach them (Descent.taken_for(), ruling R5).
var targets_trait := false
## The caps the wish needs (Shared Wish Pool spec §4, §5): town caps a CityDef or the mission def gives ("temple", "soldiers", ...) and
## mission caps only one mission's director gives ("watchmen", "collectors", ...). Not the old power `needs` the Wish Rework removed.
## WishPool.eligible() leaves a wish out of the draw when the night lacks one.
var requires := PackedStringArray()
## The mission this wish is proven on with every god (spec §8); "" for a trait wish.
var home := ""


static func make(p_id: String, p_text: String, p_category: StringName, p_reward: int, p_runner: GDScript, p_params := {},
		p_clashes := PackedStringArray(), p_min_tier := 1) -> WishDef:
	var d := WishDef.new()
	d.id = p_id
	d.text = p_text
	d.category = p_category
	d.reward = p_reward
	d.runner = p_runner
	d.params = p_params
	d.clashes = p_clashes
	d.min_tier = p_min_tier
	return d


## This def with its how-line (chained onto make()).
func with_how(p_how: String) -> WishDef:
	how = p_how
	return self


## This def needing `p` (chained onto make()).
func needs_caps(p: PackedStringArray) -> WishDef:
	requires = p
	return self


## This def proven on mission `p` (chained onto make()).
func homed(p: String) -> WishDef:
	home = p
	return self


## No `requires` entry is a mission cap (WishPool.MISSION_CAP_WORDS): the wish can be heard on any board night whose town and tags allow it.
func general() -> bool:
	for c in requires:
		if WishPool.MISSION_CAP_WORDS.has(c):
			return false
	return true


## This def as a trait's wish (chained onto make()): heard only from Tier 3, with its trait, the plate's fallback words
## and the ordinary wishes never heard beside it.
func for_trait(p_trait_id: String, p_absent: String, p_shadows := PackedStringArray()) -> WishDef:
	trait_id = p_trait_id
	absent = p_absent
	shadows = p_shadows
	min_tier = 3
	return self


## This trait wish reaches its trait's own people (chained onto for_trait()).
func own_people() -> WishDef:
	targets_trait = true
	return self


## The type's name for the screens ("Salvation", "Vengeance", ...): the category capitalised.
func type_name() -> String:
	return String(category).capitalize()


## The trait's name ("Festival Night"), "" for an ordinary wish or an unknown trait.
func trait_name() -> String:
	if trait_id == "":
		return ""
	var tr := TraitBook.by_id(trait_id)
	return tr.name if tr != null else ""


## The wish's name: its `title` when it has one; else its words with its trait named after them ("Ruin the festival (Festival
## Night)"), `text` for an ordinary wish.
func label() -> String:
	if title != "":
		return title
	var n := trait_name()
	return text if n == "" else "%s (%s)" % [text, n]


## A fresh Wish for one night, not yet given its people (Wish.choose()).
func instance() -> Wish:
	var w := runner.new() as Wish
	w.def = self
	return w
