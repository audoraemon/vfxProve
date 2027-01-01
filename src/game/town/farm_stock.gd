class_name FarmStock
extends RefCounted
## The farm animals' painted sheets (tools/dev/make_farm_sheet.py; docs/superpowers/specs/2026-12-29-living-countryside.md) and how one
## is drawn: feet on its ground point, a third smaller than painted as the townspeople and the pets are, mirrored for the west-facing
## views. Drawing only.

enum Row { STILL, WALK_SE, WALK_NE, GRAZE_SE, GRAZE_NE, IDLE, LIE }
const DIR := "res://assets/pixellab/farm/"
const SHEEP: Array[String] = ["sheep_white", "sheep_white", "sheep_cream", "sheep_white", "sheep_black"]
const COWS: Array[String] = ["cow_red", "cow_black", "cow_tan"]
## A lamb and a calf against the grown ones.
const YOUNG := 0.66
## The shadow under a grown one, pixels as painted: half its length, and its depth.
const SHADOW := {true: Vector2(12.0, 4.0), false: Vector2(8.0, 3.0)}
const FALLEN := Color(0.62, 0.56, 0.56)

static var _sheets := {}


static func sheet(name: String) -> Dictionary:
	if not _sheets.has(name):
		var out := {}
		var path := DIR + name + ".png"
		if ResourceLoader.exists(path) and FileAccess.file_exists(path + ".json"):
			var m: Variant = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
			if m is Dictionary:
				out = {"tex": load(path), "cell": int(m.cell), "foot": Vector2(m.foot[0], m.foot[1]), "frames": m.frames}
		_sheets[name] = out
	return _sheets[name]


static func is_cow(name: String) -> bool:
	return name.begins_with("cow")


static func frames(name: String, row: int) -> int:
	var s := sheet(name)
	return int(s.frames[row]) if not s.is_empty() else 0


## Draws frame (`row`, `col`) with its feet at `at` on the canvas item; `size` 1 for a grown one. `fallen`: it lies dead on its side.
static func draw(c: CanvasItem, name: String, row: int, col: int, facing: int, size: float, fallen := false, at := Vector2.ZERO) -> void:
	var s := sheet(name)
	if s.is_empty():
		return
	var k := PeopleArt.hd_scale * size
	var half: Vector2 = SHADOW[is_cow(name)] * k
	var cell: int = s.cell
	var foot: Vector2 = s.foot
	var src := Rect2(col * cell, row * cell, cell, cell)
	if PeopleArt.casts() and not fallen:
		PeopleArt.draw_cast(c, s.tex, src, foot, k, facing, at)
		c.draw_set_transform(at, 0.0, Vector2(facing, 1.0))
		c.draw_texture_rect_region(s.tex, Rect2(-foot.x * k, -foot.y * k, cell * k, cell * k), src)
		c.draw_set_transform(Vector2.ZERO)
		return
	var shadow := Person.foot_shadow(Rect2(at + Vector2(-half.x, -half.y * 0.6), Vector2(half.x * 2.0, half.y)), Color(0.0, 0.0, 0.0, 0.28))
	# Line by line, narrower at its near and far side: a beast's shadow is as long as a person's is not, and a bar shows.
	var bar := Rect2((shadow[0] as Rect2).position.round(), (shadow[0] as Rect2).size.round())
	for i in int(bar.size.y):
		var off := absf(i + 0.5 - bar.size.y * 0.5) / maxf(bar.size.y * 0.5, 0.5)
		var cut := roundf(bar.size.x * 0.5 * (1.0 - sqrt(maxf(1.0 - off * off, 0.0))))
		c.draw_rect(Rect2(bar.position + Vector2(cut, i), Vector2(bar.size.x - cut * 2.0, 1.0)), shadow[1])
	if fallen:
		c.draw_set_transform(at + Vector2(0.0, -2.0), PI * 0.5 * facing, Vector2(0.8, 1.0))
		c.draw_texture_rect_region(s.tex, Rect2(-foot.x * k, -foot.y * 0.62 * k, cell * k, cell * k), src, FALLEN)
	else:
		c.draw_set_transform(at, 0.0, Vector2(facing, 1.0))
		c.draw_texture_rect_region(s.tex, Rect2(-foot.x * k, -foot.y * k, cell * k, cell * k), src)
	c.draw_set_transform(Vector2.ZERO)
