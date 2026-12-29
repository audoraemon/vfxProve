class_name WarStoneBridge
extends Node2D
## The stone bridge the road crosses the river on, at whichever crossing the night draws. Looks only: the crossing is WarField's own open ground (the
## code still calls it the ford), the two parapets stand in the river's own blockers. Two pictures (tools/dev/landmarks/war_bridge.py, in the field's
## one atlas): the deck, level with the road, on the ground under everyone, and the near parapet, sorted with the figures so it hides the feet of
## whoever crosses behind it. While a pit or a crack lies across the crossing it is seen broken; when the hole closes it is whole again.

## The pictures' anchor, off the crossing's middle: the near parapet's outer face at the bridge's east end.
const ANCHOR := Vector2(2.1, 2.2)
## How often it looks at the holes in the ground (seconds).
const LOOK := 0.2
## The ways over it that are looked at for a hole, off its middle line (ground units).
const LANES := [-2.0, -1.0, 0.0, 1.0, 2.0]
## The near parapet's west end is a piece of its own, this many columns of the picture wide: whoever stands on the west bank before it is drawn before
## it, though the parapet's east end is nearer to the viewer than he is.
const POST_W := 28.0
const POST_FOOT := Vector2(-3.5, 0.0)
## The middles of the four end posts' caps, off the anchor's place on the screen (px): the far parapet's two, then the near one's. An iron fire basket
## stands on each (a broken bridge keeps its posts; a fire goes out when the ground opens under its post).
const POSTS: Array[Vector2] = [Vector2(7, -145), Vector2(133, -84), Vector2(-127, -78), Vector2(-1, -17)]
## A basket's height, and how high its flame burns over the meadow (px).
const BASKET := 7.0
const HIGH := 22.0

## A fire went out or burns again (`lit`).
signal fires_changed

var field: WarField
## Which of the POSTS' fires burn.
var lit: Array[bool] = [true, true, true, true]
var _director: WeakRef
var _broken := false
var _wait := 0.0
var _deck: Piece
var _rail: Piece
var _post: Piece


class Piece extends Node2D:
	var set_name := ""
	var foot := Vector2.ZERO
	## The columns of the picture it draws, from x to y (y 0: all of it).
	var cols := Vector2.ZERO
	## Which of the POSTS' fire baskets stand on it.
	var baskets: Array[int] = []

	func _draw() -> void:
		_stone()
		for i in baskets:
			WarFieldAtlas.draw(self, "bridge_basket", foot + POSTS[i])

	func _stone() -> void:
		if cols.y <= 0.0:
			WarFieldAtlas.draw(self, set_name, foot)
			return
		var r := WarFieldAtlas.rect(set_name)
		var part := Rect2(r.position + Vector2(cols.x, 0.0), Vector2(minf(cols.y, r.size.x) - cols.x, r.size.y))
		draw_texture_rect_region(WarFieldAtlas.texture(), Rect2((foot - WarFieldAtlas.anchor(set_name)).round() + Vector2(cols.x, 0.0), part.size), part)


func setup(f: WarField) -> WarStoneBridge:
	field = f
	name = "StoneBridge"
	y_sort_enabled = true
	var at := Iso.ground_to_screen(spot(f))
	# The deck is ground: over the painted ground and the river, under everything else that lies on the ground, a power's flood and frost too. It sorts
	# at the world's middle, as the ground does and right after it (sorted at its own foot, the northern crossing's lay under the river).
	_deck = _piece("Deck", Vector2.ZERO, WarFieldArt.FLAT_Z)
	_deck.foot = at
	_deck.baskets = [0, 1]
	_rail = _piece("Rail", at, 0)
	_rail.cols = Vector2(POST_W, 9999.0)
	_rail.baskets = [3]
	var west := Iso.ground_to_screen(spot(f) + POST_FOOT)
	_post = _piece("Post", west, 0)
	_post.foot = at - west
	_post.cols = Vector2(0.0, POST_W)
	_post.baskets = [2]
	_show()
	return self


## The ground point the pictures' anchor stands on.
static func spot(f: WarField) -> Vector2:
	return Vector2(WarField.STREAM_X + WarField.STREAM_W * 0.5, f.ford_y()) + ANCHOR


## Where the flames on the end posts stand (screen px), in the POSTS' order.
static func fires(f: WarField) -> Array[Vector2]:
	var at := Iso.ground_to_screen(spot(f))
	var out: Array[Vector2] = []
	for p in POSTS:
		out.append(at + p - Vector2(0.0, BASKET))
	return out


## The ground point post `i` stands on.
static func post_ground(f: WarField, i: int) -> Vector2:
	return Iso.screen_to_ground(fires(f)[i] + Vector2(0.0, HIGH))


func _piece(n: String, at: Vector2, z: int) -> Piece:
	var p := Piece.new()
	p.name = n
	p.position = at
	p.z_index = z
	add_child(p)
	return p


func _show() -> void:
	_deck.set_name = "bridge_deck_broken" if _broken else "bridge_deck"
	for p: Piece in [_rail, _post]:
		p.set_name = "bridge_rail_broken" if _broken else "bridge_rail"
		p.z_index = WarFieldArt.BACK_Z if _broken else 0  # (what is left of it goes down with the ground: a pit is drawn over it)
	_deck.queue_redraw()
	_rail.queue_redraw()
	_post.queue_redraw()


## Keeps an eye on the holes the battle opens in the ground.
func watch(d: CrusadeDirector) -> void:
	_director = weakref(d)
	look()


func is_broken() -> bool:
	return _broken


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK
		look()


## Broken while a hole lies anywhere on the crossing.
func look() -> void:
	var d: CrusadeDirector = _director.get_ref() if _director != null else null
	if d == null or d.hazards == null:
		return
	var hole := false
	var r := field.ford()
	for y: float in LANES:
		hole = hole or not d.hazards.blocks(Vector2(r.position.x, field.ford_y() + y), Vector2(r.end.x, field.ford_y() + y), 0.0).is_empty()
	if hole != _broken:
		_broken = hole
		_show()
	var changed := false
	for i in lit.size():
		var burns: bool = not d.hazards.hole_at(post_ground(field, i))
		changed = changed or burns != lit[i]
		lit[i] = burns
	if changed:
		fires_changed.emit()
