class_name Breakage
extends RefCounted
## What a building breaks into: the pieces that fly (PixelParticles.pieces) and the dust it goes up in. A house throws beams, plaster and the
## tiles of its own roof; a tower its own stones; a stall poles and boards; a tree sticks. The roofs' colours are read off the buildings'
## pictures by tools/dev/fx_sheets/breakage.py.

const COLORS := "res://assets/fx/breakage.json"
const BEAMS := [Color("8a5f3c"), Color("7c5536"), Color("6e4b30")]
const PLASTER := [Color("cdbd9f"), Color("bdae93"), Color("ab9d86")]
const STONES := [Color("a99d8d"), Color("9b9082"), Color("8c8276")]
## Dust: lime and stone; wood, thatch and leaves; what burned.
const PALE := [Color("cabda6"), Color("b7aa95"), Color(0.63, 0.59, 0.52, 0.8), Color(0.56, 0.52, 0.47, 0.5)]
const BROWN := [Color("a08a6c"), Color("8e7a60"), Color(0.48, 0.42, 0.35, 0.8), Color(0.42, 0.37, 0.32, 0.5)]
const SOOTY := [Color("7b6a5c"), Color("665950"), Color(0.33, 0.29, 0.27, 0.8), Color(0.27, 0.25, 0.24, 0.5)]
## These bring a building down cold; every other harm burns it.
const COLD := [&"gravity", &"ice", &"water", &"wind", &"stone", &"smite", &"mob", &"magnify", &"tempest", &"shatter"]

static var _colors := {}


static func _of(s: Structure) -> Color:
	if _colors.is_empty():
		if FileAccess.file_exists(COLORS):
			_colors = JSON.parse_string(FileAccess.get_file_as_string(COLORS))
		_colors["-"] = "a99d8d"
	return Color(String(_colors.get(s.sprite.get("name", "-"), _colors["-"])))


## A ramp of `c`, a little darker as it lies.
static func _ramp(c: Color) -> Array:
	return [c.lightened(0.06), c, c.darkened(0.1)]


static func pieces(s: Structure) -> Array:
	var P := PuffArt.Piece
	match s.kind:
		Structure.Kind.HOUSE, Structure.Kind.BARRACKS:
			return [[P.TILE, 0.40, _ramp(_of(s))], [P.BEAM, 0.30, BEAMS], [P.STONE, 0.30, PLASTER]]
		Structure.Kind.TEMPLE:
			return [[P.STONE, 0.75, PLASTER], [P.TILE, 0.25, _ramp(_of(s))]]
		Structure.Kind.MARKET_STALL, Structure.Kind.CRATES, Structure.Kind.TREE, Structure.Kind.TORCH:
			return [[P.BEAM, 1.0, BEAMS]]
		Structure.Kind.KEEP, Structure.Kind.CASTLE_WALL, Structure.Kind.GATE, Structure.Kind.TOWER, Structure.Kind.WALL:
			return [[P.STONE, 1.0, _ramp(_of(s))]]
	return [[P.STONE, 1.0, STONES]]


static func dust(s: Structure) -> Array:
	if s.destroyed and not s.destroy_kind in COLD:
		return SOOTY
	return BROWN if s.kind in [Structure.Kind.MARKET_STALL, Structure.Kind.CRATES, Structure.Kind.TREE, Structure.Kind.FARM_FIELD] else PALE
