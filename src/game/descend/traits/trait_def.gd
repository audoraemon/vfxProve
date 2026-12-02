class_name TraitDef
extends RefCounted
## One Civilization Trait of the pool (spec §5): its card words, its family, the CivTrait script that runs it, the mission
## tags it is never drawn beside and the town places it needs.

var id := ""
var name := ""
## "crowd", "faith", "weather" or "watch": a night holds at most one trait of a family.
var family: StringName = &""
## The CivTrait script (not `script`: Object owns that name), made fresh for each night (make_trait()).
var runner: GDScript
## The card's two lines: what the trait gives the player, and what it costs.
var gain := ""
var cost := ""
## Mission tags (MissionDef.mission_tags) the trait is never drawn beside.
var tags := PackedStringArray()
## Landmark names (CityDef.landmark()) the town must give, or the trait is left out.
var needs := PackedStringArray()


static func make(p_id: String, p_name: String, p_family: StringName, p_runner: GDScript, p_gain: String, p_cost: String,
		p_tags := PackedStringArray(), p_needs := PackedStringArray()) -> TraitDef:
	var d := TraitDef.new()
	d.id = p_id
	d.name = p_name
	d.family = p_family
	d.runner = p_runner
	d.gain = p_gain
	d.cost = p_cost
	d.tags = p_tags
	d.needs = p_needs
	return d


## A fresh trait for one night, holding this def.
func make_trait() -> CivTrait:
	var t: CivTrait = runner.new()
	t.def = self
	return t
