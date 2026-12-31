class_name PixelAa
extends RefCounted
## How the world's still painted things are drawn when it is enlarged (WorldView): every texel flat and as wide as the next, with one blended
## screen pixel at its edge (pixel_aa.gdshaderinc). What moves about (people, animals, flames, powers) draws nearest, the world's own default.

const SHADER := preload("res://src/core/pixel_aa.gdshader")
static var _material: ShaderMaterial


## The one material they share, so they still draw in one batch.
static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


## `item` is drawn through a material that reads its texture by pixel_aa: the shader blends the seams itself and needs the linear sampler for it.
static func blend(item: CanvasItem) -> void:
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
