extends RefCounted
## Veil's pictures only look. A rank of a battle wakes when a power reaches for it (EnemyField.in_radius() and its like), so a picture that asked
## that way would make a recorded battle run another way. The files that hold nothing but pictures never ask; whom to draw is handed to them.

const PICTURES := ["res://src/fx/veil/veil_cast_looks.gd", "res://src/fx/veil/dark_lap.gd", "res://src/fx/veil/rot_creep.gd",
	"res://src/fx/veil/evernight_sky.gd", "res://src/fx/veil/evernight_marks.gd", "res://src/fx/veil/pale_eye.gd", "res://src/game/crowd/dusk.gd"]
const REACHES := ["in_radius(", "in_rect(", "in_lane(", "in_cone("]


static func run(t) -> void:
	for path: String in PICTURES:
		var text := FileAccess.get_file_as_string(path)
		t.check(text.length() > 0, "%s can be read" % path)
		for call_name: String in REACHES:
			t.check(not text.contains("." + call_name), "%s never reaches for people with %s)" % [path.get_file(), call_name])
