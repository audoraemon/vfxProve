class_name BuildingCoat
## Each house its own (2026-12-28; docs/superpowers/specs/2026-12-28-houses-and-walls.md): the town's houses share a few painted
## pictures, so whole rows were one house copied. A coat gives each its own roof tiles, plaster, shutters and moss, and
## the town's walls and towers damp, ivy, rain lines and odd stones, and the market's stalls worn cloth, in the building shader (building_coat.gdshaderinc): no new
## pictures, no more draw calls, and a damaged or fallen house keeps its colours. DAY and NIGHT only. Drawing only: nothing the
## town does reads it, and no dice are thrown (a house's coat comes from where it stands). `--coats=off` has none.

const HOUSE := 1
const STONE := 2
const STALL := 3
## The houses that wear one: the town's own and the Capital's homes (sets whose map tells the roof from the walls).
const HOUSES := ["cottage_red", "cottage_blue", "townhouse_a", "townhouse_b", "gpt_patrician", "gpt_rowhouses", "gpt_shophouse",
	"gpt_manor", "gpt_shacks", "barn", "watermill", "carpenter", "workshop"]
## Town stone by set: a course's height, where the first starts and how high ivy may climb (px).
const STONES := {"town_wall": Vector3(4.8, 9.0, 27.0), "town_postern": Vector3(4.8, 9.0, 0.0), "town_tower_corner": Vector3(4.4, 6.5, 34.0),
	"town_tower": Vector3(4.7, 7.5, 40.0), "town_gate": Vector3(4.1, 7.5, 0.0)}
## What red tiles weather to (0: as painted), and blue slates. Seven each, so a step of 2 across and 3 along never meets its like.
const REDS := [Vector3.ZERO, Vector3(0.62, 0.36, 0.25), Vector3(0.43, 0.22, 0.19), Vector3(0.68, 0.45, 0.30), Vector3(0.47, 0.35, 0.28),
	Vector3(0.58, 0.31, 0.27), Vector3(0.50, 0.44, 0.37)]
const BLUES := [Vector3.ZERO, Vector3(0.38, 0.43, 0.50), Vector3(0.29, 0.32, 0.40), Vector3(0.36, 0.43, 0.41), Vector3(0.49, 0.53, 0.57),
	Vector3(0.38, 0.36, 0.45), Vector3(0.47, 0.41, 0.35)]
const PLASTERS := [Vector3.ONE, Vector3(1.04, 1.08, 1.16), Vector3(1.0, 0.94, 0.80), Vector3(1.0, 0.91, 0.87), Vector3(0.93, 0.97, 0.93)]
const SHUTTERS := [Vector3.ZERO, Vector3(0.30, 0.41, 0.29), Vector3(0.31, 0.39, 0.47), Vector3(0.47, 0.23, 0.19), Vector3.ZERO, Vector3(0.56, 0.43, 0.24)]
## Undyed cloth: linen, bleached, weathered, gone grey.
const LINENS := [Vector3(0.90, 0.81, 0.64), Vector3(0.90, 0.86, 0.76), Vector3(0.85, 0.73, 0.53), Vector3(0.86, 0.80, 0.67)]
const SALT := 131

static var _on := -1


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--coats=off" in OS.get_cmdline_user_args() else 1
	return _on == 1


## The coat of a building that stands at `at` (its front corner, ground units) and draws set `n`: {uniform: value}, {} for none.
static func of(n: String, at: Vector2) -> Dictionary:
	if not on() or TownLook.active == Town.Look.CURRENT:
		return {}
	var px := Iso.ground_to_screen(at).round()
	for k: String in STONES:
		if n.begins_with(k) and (k != "town_tower" or not n.begins_with("town_tower_corner")):
			return {"coat": STONE, "coat_at": px, "stone_rows": STONES[k]}
	if n.begins_with("stall_"):
		var spot := Vector2i((at * 4.0).floor())
		var pick_of := func(salt: int) -> float: return ArtKit.hash01(spot.x * 7919 + spot.y * 104729, SALT + salt)
		return {"coat": STALL, "coat_at": px, "linen": LINENS[int(pick_of.call(7) * 3.99)], "cloth_fade": 0.03 + 0.17 * pick_of.call(8),
			"cloth_seed": pick_of.call(9) * 40.0}
	if not n in HOUSES:
		return {}
	var cell := Vector2i((at + Vector2(200.0, 200.0)).floor())
	var k := cell.x * 2 + cell.y * 3
	var pick := func(salt: int) -> float: return ArtKit.hash01(cell.x * 7919 + cell.y * 104729, SALT + salt)
	return {"coat": HOUSE, "coat_at": px, "roof_red": REDS[k % REDS.size()], "roof_blue": BLUES[(k + 3) % BLUES.size()],
		"roof_moss": maxf(0.0, pick.call(2) * 1.4 - 0.4), "roof_mend": pick.call(3) * 0.11,
		"plaster": PLASTERS[(cell.x * 3 + cell.y * 2) % PLASTERS.size()], "shutter": SHUTTERS[(cell.x + cell.y * 5) % SHUTTERS.size()]}
