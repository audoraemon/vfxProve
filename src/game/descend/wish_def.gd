class_name WishDef
extends RefCounted
## One wish of the pool (v0.11 M1, spec §5.3): its words on the HUD, its kind, its believers before the tier's multiplier,
## the Wish script that runs it with that script's settings, and the mission tags it is never drawn beside.

var id := ""
## "Burn the moneylender's house": the HUD's line, and the results'.
var text := ""
## "ruin", "punish", "rescue", "mercy", "sign", (v0.11 M2) "faith" or (v0.11 M3) "fright".
var kind := ""
var reward := 0
## A Wish script (RuinWish, PunishWish, ...), made fresh for each night the wish is heard.
var runner: GDScript
## The script's own settings: a target's role and label, "unseen", ...
var params := {}
## What a wish is about, for the trait wishes' coverage (Trait Wishes spec §3): every trait wish has one, an ordinary wish none.
const CATEGORIES := [&"salvation", &"vengeance", &"prosperity", &"freedom", &"ambition", &"reunion", &"devotion", &"malice"]

## Mission tags (MissionDef.mission_tags) the wish is never drawn beside.
var clashes := PackedStringArray()
## The lowest tier whose nights can hear it (v0.11 M3): 1 for most, Omen's own two 2. WishBook.pool_for() leaves out the higher
## ones before the draw shuffles, so a Tier 1 night shuffles exactly the wishes it always did.
var min_tier := 1
## Exactly what the player must do (Discord #ideas "Wish not clear", 2026-11-19): shown under the wish on the prayers plate and
## in the opened wish list, naming the act and the tag to look for.
var how := ""
## A power key the wish cannot be granted without ("whisper": only Mind Whisper whispers); "" for none. WishBook.draw() skips
## the wish on a night whose loadout lacks it.
var needs := ""
## One of CATEGORIES for a trait wish, &"" for an ordinary one.
var category: StringName = &""
## The Civilization Trait whose night hears this wish ("" for an ordinary wish): TraitBook's id.
var trait_id := ""
## Ordinary wish ids never heard beside this one (spec §4.4): a wish of the same kind of errand in the same night would share its men.
var shadows := PackedStringArray()
## The plate's words when the town cannot give this wish ("the festival master is not in town tonight"): the night's note names it.
var absent := ""
## The wish names this trait's own people (its goers, preachers, workers): only such a wish may reach them (Descent.taken_for(), ruling R5).
var targets_trait := false


static func make(p_id: String, p_text: String, p_kind: String, p_reward: int, p_runner: GDScript, p_params := {},
		p_clashes := PackedStringArray(), p_min_tier := 1) -> WishDef:
	var d := WishDef.new()
	d.id = p_id
	d.text = p_text
	d.kind = p_kind
	d.reward = p_reward
	d.runner = p_runner
	d.params = p_params
	d.clashes = p_clashes
	d.min_tier = p_min_tier
	return d


## This def with its how-line and, optionally, the power it needs (chained onto make()).
func with_how(p_how: String, p_needs := "") -> WishDef:
	how = p_how
	needs = p_needs
	return self


## This def as a trait's wish (chained onto make()): heard only from Tier 3, with its trait, its category, the plate's fallback words
## and the ordinary wishes never heard beside it.
func for_trait(p_trait_id: String, p_category: StringName, p_absent: String, p_shadows := PackedStringArray()) -> WishDef:
	trait_id = p_trait_id
	category = p_category
	absent = p_absent
	shadows = p_shadows
	min_tier = 3
	return self


## This trait wish reaches its trait's own people (chained onto for_trait()).
func own_people() -> WishDef:
	targets_trait = true
	return self


## The trait's name ("Festival Night"), "" for an ordinary wish or an unknown trait.
func trait_name() -> String:
	if trait_id == "":
		return ""
	var tr := TraitBook.by_id(trait_id)
	return tr.name if tr != null else ""


## The wish's words with its trait named after them ("Ruin the festival (Festival Night)"); `text` for an ordinary wish.
func label() -> String:
	var n := trait_name()
	return text if n == "" else "%s (%s)" % [text, n]


## A fresh Wish for one night, not yet given its people (Wish.choose()).
func instance() -> Wish:
	var w := runner.new() as Wish
	w.def = self
	return w
