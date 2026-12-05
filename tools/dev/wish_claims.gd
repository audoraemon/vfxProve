extends SceneTree
## Prints one line per Tier 1 candidate for tools/dev/wish_gate.sh (Wish Rework WR-4): `WISHCLAIM <mission id> <scenario> <wish id> <god type> ...`,
## the god types whose two Tier 1 starters (GodTree.keys_for(type, 1)) meet one of the wish's `routes` -- every type for a wish with none.
## and `WISHPOOL <mission id> <count>` for every family, so the gate can tell an empty pool from a mistake.
## usage: $G --headless --path . -s tools/dev/wish_claims.gd

const SCENARIOS := {"warning": "warning", "tax_collector": "tax", "spoiled_harvest": "harvest", "lost_lamb": "lamb", "first_prayers": "prayers"}


func _init() -> void:
	for mission_id: String in MissionWishes.FAMILIES:
		print("WISHPOOL %s %d" % [mission_id, MissionWishes.pool(mission_id).size()])
		for d in MissionWishes.pool(mission_id):
			var types := PackedStringArray()
			for type: String in GodTree.RING:
				if WishBook.routable(d, PackedStringArray(GodTree.keys_for(type, 1))):
					types.append(type)
			print("WISHCLAIM %s %s %s %s" % [mission_id, SCENARIOS[mission_id], d.id, " ".join(types)])
	quit()
