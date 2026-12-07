extends SceneTree
## Prints one line per pool wish for tools/dev/wish_gate.sh (Shared Wish Pool SP-6, spec §8):
## `WISHCLAIM <home> <scenario> <tier> <wish id> <god types...>`, the god types whose keys at the home's tier (GodTree.keys_for(type, tier))
## meet one of the wish's `routes` -- every type for a wish with none -- and `WISHPOOL <home> <count>` for every home, so the gate can tell
## an empty pool from a mistake. A wish whose home is none of the ten (a trait's) prints nothing.
## usage: $G --headless --path . -s tools/dev/wish_claims.gd [-- --all-types]
##   --all-types  every claim lists all six god types whatever the routes (the probe run: SP-8)

## The ten homes in order: home mission id -> [behaviour_check scenario, the tier the home is played at].
const HOMES := {
	"warning": ["warning", 1], "tax_collector": ["tax", 1], "spoiled_harvest": ["harvest", 1], "lost_lamb": ["lamb", 1],
	"first_prayers": ["prayers", 1],
	"three_omens": ["omens", 2], "feud": ["feud", 2], "mask": ["mask", 2], "usurper": ["usurper", 2], "trial": ["trial", 2],
}


func _init() -> void:
	var every := "--all-types" in OS.get_cmdline_user_args()
	var pool := WishPool.every() if every else WishPool.all()  # the probe tries the unproven (WishPool.UNPROVEN) again; the gate claims only the pool
	for home: String in HOMES:
		var scenario: String = HOMES[home][0]
		var tier: int = HOMES[home][1]
		var n := 0
		for d in pool:
			if d.home != home:
				continue
			n += 1
		print("WISHPOOL %s %d" % [home, n])
		for d in pool:
			if d.home != home:
				continue
			var types := PackedStringArray()
			for type: String in GodTree.RING:
				if every or WishBook.routable(d, GodTree.keys_for(type, tier)):
					types.append(type)
			print("WISHCLAIM %s %s %d %s %s" % [home, scenario, tier, d.id, " ".join(types)])
	quit()
