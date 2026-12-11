class_name PocketFixtureCity
extends CityDef
## A test-only pocket (Cube Awaken Task 1): a 64 x 64 closed ground with one blocker and nobody in it, always night.
## Tests register it with City.register() and unregister it at the end (never used by the game).

const ID := &"pocket_fixture"
const MAP := Rect2(-32, -32, 64, 64)


func id() -> StringName: return ID
func pocket() -> bool: return true
func fixed_look() -> int: return Town.Look.NIGHT
func map() -> Rect2: return MAP
func town() -> Rect2: return Rect2(-28, -28, 56, 56)
func citizens() -> int: return 0
func soldiers() -> int: return 0
func blockers() -> Array[Rect2]: return [Rect2(-2, -2, 4, 4)]
