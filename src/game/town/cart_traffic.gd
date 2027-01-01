class_name CartTraffic
extends Node2D
## Carts in the streets (docs/superpowers/specs/2027-01-01-lively-town.md). Farmers bring the harvest through the gates to the market, traders and
## labourers fetch their wares: each pushes a hand cart or leads a donkey before one. Nobody is added to the town and nobody goes anywhere he would not
## have gone (RoutineManager.sent_on): the cart goes with him. He leaves it standing where he stops, it is unloaded there, and he takes it along when he
## goes on. Whoever is frightened lets go of it; a danger that lands on it leaves a wreck, and one that lands on the donkey kills it.
## A cart comes and goes only where nobody looks. Drawing only: who goes with one is a hash of his own seed, no rule reads it and nobody bumps into it
## (ElbowRoom has people drawn beside it, not in it). DAY and NIGHT. `--traffic=off`: the streets as before.

const SHEET := "res://assets/pixellab/town_life/carts.png"
const TABLE := "res://assets/pixellab/town_life/manifest.json"
const SEED := 0xca27
enum Kind { HAND, DONKEY }
enum { ROLLING, STANDING, WRECKED }
enum Part { SHADE, BODY, FAR, NEAR, BEAST }
const NAMES: Array[String] = ["hand", "donkey"]
## So many at once by day and by night, and so many of them behind a donkey.
const MOST := {false: 10, true: 5}
const MOST_DONKEYS := {false: 4, true: 2}
## Who takes one along: a farmer to the market always, to his field and home from it now and then; the others to their work and from it.
const TO_FIELD := 0.3
const TO_WORK := 0.35
const TO_STALL := 0.3
const LED := 0.5
## Ground units: how far before his feet a man has the axle, how far behind him the donkey walks, and how far behind its middle the axle is.
const BEFORE := 0.47
const LEAD := 0.6
const HITCH := 0.54
## He takes it along again if he sets off no farther from it than this.
const REACH := 1.3
## Radians a second in which each turns, how sharp a donkey can stand to its cart, and how much the cart looks the way it is painted.
const SWING := 6.0
const TURN := 3.2
const CART_TURN := 3.6
const SHARP := 1.3
const SQUARE := 0.6
## Ground units a second in which it comes into his hands.
const TO_HAND := 1.4
## Ground units in which the next spoke stands where this one stood (twice as slow as true, or the wheel would seem to stand), and in which the donkey has
## gone through its walk.
const SPOKE := 0.2
const STRIDE := 0.44
## So many of the carts behind a donkey have a horse instead, and its walk is this long.
const HORSES := 0.5
const HORSE_STRIDE := 0.6
## The ways a cart is painted, by PeopleArt.Facing, as angles over the ground; and how much nearer another must be before it turns.
const WAYS: Array[float] = [0.0, PI * 0.5, -PI * 0.5, PI]
const KEEP := 0.2
## Seconds: he has arrived when he has had nowhere to go for so long; the donkey stands when he has not moved for so long (a calm walker does not step in
## every frame); between one ear and the next; out of sight before a cart is gone; and the load's going.
const ARRIVED := 0.5
const RESTS := 0.2
const EAR := Vector2(3.5, 9.0)
const EAR_FPS := 7.0
const FORGOTTEN := 3.0
const UNLOADS := 0.9
## A danger smashes and kills inside this share of its radius (Herds).
const HIT_SHARE := 0.6

static var _on := -1
static var _sheet: Texture2D
static var _table := {}

var carts: Array[Cart] = []
var _crowd: Crowd
var _env: EnvironmentField
var _night := false


class Cart:
	var kind := Kind.HAND
	## The one it belongs to (he may be freed).
	var owner: Variant = null
	var state := STANDING
	## Where he is going with it (RoutineManager.Place).
	var to := -1
	## Over the ground: under the axle, the way it is turned as it is drawn, and which picture that is.
	var at := Vector2.ZERO
	var way := 0.0
	var face := 0
	var rolled := 0.0
	## How far it still is from his hands, and where his feet were.
	var slip := Vector2.ZERO
	var foot := Vector2.ZERO
	var still := 0.0
	var rest := 0.0
	## The donkey: under its middle, the way it goes, its picture, how far it has walked, whether it walks now; and the cart's own place behind it.
	var beast := Vector2.ZERO
	## The coat of the horse that goes there instead of a donkey (Critters.COATS), or "".
	var horse := ""
	var beast_way := 0.0
	var beast_face := 0
	var walked := 0.0
	var walks := false
	var dead := false
	var pulled := Vector2.ZERO
	var ear := 0.0
	## 1 loaded, 0 empty; what it shall be, and in how many seconds that begins.
	var load := 1.0
	var wish := 1.0
	var wait := 0.0
	var unseen := 0.0
	## How much lower each is counted in the order for the walls about it (Person.sort_bias_for()), and in how many seconds that is asked again.
	var bias := 0.0
	var beast_bias := 0.0
	var due := 0.0
	var parts: Array[Piece] = []

	func man() -> Person:
		return owner if is_instance_valid(owner) else null


class Piece extends Node2D:
	var cart: Cart
	var part := Part.BODY
	var shown := []
	var off := 0.0

	func _draw() -> void:
		draw_set_transform(Vector2(0.0, -off))
		CartTraffic._paint(self, cart, part, Vector2(0.0, -off))


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--traffic=off" in OS.get_cmdline_user_args() else 1
	return _on == 1 and TownLook.active != Town.Look.CURRENT and not City.current().pocket() and not table().is_empty() and not FarmStock.sheet("donkey").is_empty()


static func table() -> Dictionary:
	if _table.is_empty() and ResourceLoader.exists(SHEET) and FileAccess.file_exists(TABLE):
		var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
		if all is Dictionary and all.has("carts"):
			_sheet = load(SHEET)
			_table = all.carts
	return _table


func setup(crowd: Crowd, env: EnvironmentField) -> CartTraffic:
	name = "CartTraffic"
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_priority = 1  # after the people have stepped
	_crowd = crowd
	_env = env
	_night = TownLook.active == Town.Look.NIGHT
	crowd.carts = self
	if crowd.routine != null:
		crowd.routine.sent_on.connect(_on_sent)
	crowd.danger_landed.connect(_on_danger)
	return self


func _exit_tree() -> void:
	for c in carts:
		_let_go(c)
	if is_instance_valid(_crowd):
		if _crowd.carts == self:
			_crowd.carts = null
		if _crowd.danger_landed.is_connected(_on_danger):
			_crowd.danger_landed.disconnect(_on_danger)
		if _crowd.routine != null and _crowd.routine.sent_on.is_connected(_on_sent):
			_crowd.routine.sent_on.disconnect(_on_sent)


# --- Who goes with one ------------------------------------------------------------

## What `p` takes along on the `trip`-th way, from a stay at `from` to one at `to` (RoutineManager.Place): a Kind, or -1. By their own seed: no dice.
static func wants(p: Person, from: int, to: int, trip: int) -> int:
	if p.soldier or p.profile == null or p.is_child() or not to in [RoutineManager.Place.HOME, RoutineManager.Place.WORK, RoutineManager.Place.ERRAND]:
		return -1
	var key := int(p.rng.seed) ^ SEED
	var pushes := PeopleArt.has_anim(p._design(), Person.CART_ANIM, PeopleArt.Facing.NE)
	var share := 0.0
	var led := 0.0
	match p.profile.role:
		CitizenProfile.Role.FARMER:
			share = 1.0 if to == RoutineManager.Place.ERRAND else TO_FIELD
			led = LED
		CitizenProfile.Role.MERCHANT:
			share = TO_WORK if to == RoutineManager.Place.WORK and from != RoutineManager.Place.LEISURE else 0.0
			led = 1.0
		CitizenProfile.Role.LABORER, CitizenProfile.Role.DOCKWORKER:
			share = TO_STALL if to != RoutineManager.Place.HOME else 0.0
	if ArtKit.hash01(key, trip * 3) >= share:
		return -1
	var kind := Kind.DONKEY if ArtKit.hash01(key, trip * 3 + 1) < led else Kind.HAND
	return kind if kind == Kind.DONKEY or pushes else -1


## Whether one who sets off from `from` to `to` has something on the cart.
static func laden(p: Person, from: int, to: int) -> bool:
	if p.profile.role == CitizenProfile.Role.FARMER:
		return to == RoutineManager.Place.ERRAND or (from == RoutineManager.Place.WORK and to == RoutineManager.Place.HOME)
	return to != RoutineManager.Place.HOME


func cart_of(p: Person) -> Cart:
	for c in carts:
		if c.state != WRECKED and c.man() == p:
			return c
	return null


func _on_sent(p: Person, from: int, to: int) -> void:
	var c := cart_of(p)
	if c != null:
		if to != RoutineManager.Place.LEISURE and not c.dead and c.at.distance_to(p.seen_ground()) <= REACH + (LEAD + HITCH if c.kind == Kind.DONKEY else 0.0):
			_take(c, p, to)
		else:
			_let_go(c)
		return
	var kind := wants(p, from, to, p.trips)
	if kind < 0 or carts.size() >= int(MOST[_night]) or _seen(p.ground_pos):
		return
	if kind == Kind.DONKEY and carts.filter(func(o: Cart) -> bool: return o.kind == Kind.DONKEY).size() >= int(MOST_DONKEYS[_night]):
		return
	add(p, kind, to, laden(p, from, to))


## A new cart for `p`, who sets off to `to` with it.
func add(p: Person, kind: int, to: int, full: bool) -> Cart:
	var c := Cart.new()
	c.kind = kind
	c.owner = p
	c.load = 1.0 if full else 0.0
	c.wish = c.load
	c.face = p.drawn_facing()
	c.way = WAYS[c.face]
	c.foot = p.seen_ground()
	var on_ := Vector2.from_angle(c.way)
	if kind == Kind.DONKEY and Critters.on() and ArtKit.hash01(int(p.rng.seed), SEED + 1) < HORSES:
		c.horse = Critters.COATS.horse[int(ArtKit.hash01(int(p.rng.seed), SEED + 2) * 2.0)]
	c.beast = c.foot - on_ * LEAD
	c.beast_way = c.way
	c.beast_face = c.face
	c.pulled = c.beast - on_ * HITCH
	c.at = c.foot + on_ * BEFORE if kind == Kind.HAND else c.pulled
	c.ear = 1.0 + ArtKit.hash01(int(p.rng.seed), SEED) * 4.0
	for part: int in ([Part.SHADE, Part.BODY, Part.FAR, Part.NEAR] if kind == Kind.HAND else [Part.SHADE, Part.BODY, Part.FAR, Part.NEAR, Part.BEAST]):
		var n := Piece.new()
		n.cart = c
		n.part = part
		if part == Part.BEAST:  # (a cart is a thing of the street, as dark as the rest of it)
			if c.horse == "":
				Moonlit.wear(n)
			elif Moonlit.on():
				n.material = Moonlit.beasts()
		c.parts.append(n)
		add_child(n)
	carts.append(c)
	_take(c, p, to)
	_place(c, 0.0)
	return c


func _take(c: Cart, p: Person, to: int) -> void:
	c.state = ROLLING
	c.to = to
	c.still = 0.0
	c.rest = 0.0
	c.wait = 0.0
	c.wish = c.load if c.load in [0.0, 1.0] else c.wish
	c.foot = p.seen_ground()
	c.slip = c.at - c.foot - Vector2.from_angle(c.way) * BEFORE if c.kind == Kind.HAND else Vector2.ZERO
	p.with_cart = 1 + c.kind


## He lets go of it: it stands where it is.
func _let_go(c: Cart) -> void:
	if c.state == ROLLING:
		c.state = STANDING
	c.walks = false
	var p := c.man()
	if p != null:
		p.with_cart = 0


## He is where he was going: it is unloaded there, or loaded.
func _arrive(c: Cart, p: Person) -> void:
	_let_go(c)
	var farmer := p.profile != null and p.profile.role == CitizenProfile.Role.FARMER
	match c.to:
		RoutineManager.Place.ERRAND:
			c.wish = 0.0
			c.wait = 2.5
		RoutineManager.Place.WORK:
			c.wish = 1.0 if farmer else 0.0
			c.wait = 8.0 if farmer else 3.0
		RoutineManager.Place.HOME:
			c.wish = 0.0 if farmer else 1.0
			c.wait = 5.0


# --- As they go -------------------------------------------------------------------

func _process(delta: float) -> void:
	if HouseLife.moving:
		step(minf(delta, 0.1))


func step(dt: float) -> void:
	for i in range(carts.size() - 1, -1, -1):
		var c := carts[i]
		var p := c.man()
		if c.state == ROLLING:
			if p == null or Loads.lets_go(p) or p.soldier or p.inside or not p.visible or p.kept:
				_let_go(c)
			else:
				_roll(c, p, dt)
				if p.has_goal():
					c.still = 0.0
				else:
					c.still += dt
					if c.still > ARRIVED:
						_arrive(c, p)
		elif c.state == STANDING and c.load != c.wish:
			c.wait -= dt
			if c.wait <= 0.0:
				c.load = move_toward(c.load, c.wish, dt / UNLOADS)
		if c.kind == Kind.DONKEY and not c.walks and not c.dead:
			c.ear -= dt
			if c.ear < -float(FarmStock.frames("donkey", 3) if c.horse == "" else Critters.row(c.horse, "idle", false).y) / EAR_FPS:
				c.ear = lerpf(EAR.x, EAR.y, ArtKit.hash01(roundi(c.walked * 100.0), int(c.at.x * 7.0) + roundi(c.unseen)))
		if c.state == STANDING and (p == null or not p.is_alive() or p.inside or p.seen_ground().distance_to(c.at) > REACH + 2.5):
			c.unseen = 0.0 if _seen(c.at) or _seen(c.beast) else c.unseen + dt
			if c.unseen > FORGOTTEN:
				_forget(i)
				continue
		_place(c, dt)


func _roll(c: Cart, p: Person, dt: float) -> void:
	var foot := p.seen_ground()
	var went := foot.distance_to(c.foot)
	c.foot = foot
	if went < 0.0004:
		c.rest += dt
		if c.rest > RESTS:
			c.walks = false
		return
	c.rest = 0.0
	var was := c.at
	if c.kind == Kind.HAND:
		c.way = rotate_toward(c.way, WAYS[p.drawn_facing()], SWING * dt)
		c.slip = c.slip.move_toward(Vector2.ZERO, TO_HAND * dt)
		c.at = foot + Vector2.from_angle(c.way) * BEFORE + c.slip
		c.face = facing(c.way, c.face)
	else:
		_pull(c, foot, dt)
	c.rolled += was.distance_to(c.at)


## The donkey comes after him on its rope, and the cart after the donkey, as on two hinges.
func _pull(c: Cart, foot: Vector2, dt: float) -> void:
	var to := foot - c.beast
	var far := to.length()
	if far <= LEAD:
		return
	c.walks = true
	var step_ := to / far * minf(far - LEAD, 3.0 * dt)  # (one who has run off some way is caught up with)
	c.beast += step_
	c.walked += step_.length()
	c.beast_way = rotate_toward(c.beast_way, to.angle(), TURN * dt)
	c.beast_face = facing(c.beast_way, c.beast_face)
	var behind := (c.beast - c.pulled).angle()
	var bent := wrapf(behind - c.beast_way, -PI, PI)
	behind = c.beast_way + clampf(bent, -SHARP, SHARP)
	c.pulled = c.beast - Vector2.from_angle(behind) * HITCH
	c.face = facing(behind, c.face)
	c.way = rotate_toward(c.way, lerp_angle(behind, WAYS[c.face], SQUARE), CART_TURN * dt)
	c.at = c.beast - Vector2.from_angle(c.way) * HITCH


## The picture (PeopleArt.Facing) for one turned to `angle` who showed `now`.
static func facing(angle: float, now: int) -> int:
	var best := now
	var near := absf(wrapf(angle - WAYS[now], -PI, PI)) - KEEP
	for f in 4:
		var off := absf(wrapf(angle - WAYS[f], -PI, PI))
		if off < near:
			near = off
			best = f
	return best


func _forget(i: int) -> void:
	for n in carts[i].parts:
		n.queue_free()
	carts.remove_at(i)


## Whether the ground point `g` is in the picture, or nearly.
func _seen(g: Vector2) -> bool:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return false
	var view: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	return view.grow(80.0).has_point(Iso.ground_to_screen(g))


# --- Dangers ----------------------------------------------------------------------

func _on_danger(_key: String, points: Array, radius: float) -> void:
	for c in carts:
		for g: Vector2 in points:
			if c.state != WRECKED and c.at.distance_to(g) <= radius * HIT_SHARE:
				_let_go(c)
				c.state = WRECKED
			if c.kind == Kind.DONKEY and not c.dead and c.beast.distance_to(g) <= radius * HIT_SHARE:
				c.dead = true
				_let_go(c)
		_place(c, 0.0)


# --- For the others ---------------------------------------------------------------

## For ElbowRoom: [where (screen pixels), how fast it goes there (pixels a second), whose it is] for each thing people should not be drawn in.
func bodies() -> Array:
	var out := []
	for c in carts:
		var p := c.man()
		var go := Vector2.ZERO
		if c.state == ROLLING and p != null and p.has_goal() and p._target != p.ground_pos:
			go = Iso.ground_to_screen((p._target - p.ground_pos).normalized() * p.walk_speed)
		var on_ := Vector2.from_angle(WAYS[c.face]) * 0.11
		out.append([Iso.ground_to_screen(c.at + on_), go, p])
		out.append([Iso.ground_to_screen(c.at - on_), go, p])
		if c.kind == Kind.DONKEY:
			out.append([Iso.ground_to_screen(c.beast), go, p])
	return out


## Whether `c` is on its way now, not only in his hands.
static func rolls(c: Cart) -> bool:
	return c.state == ROLLING and c.still <= 0.0 and (c.walks or c.kind == Kind.HAND)


## How many roll now, and how far the nearest of them is from `g`: [count, ground units].
func rolling(g: Vector2) -> Array:
	var n := 0
	var near := INF
	for c in carts:
		if rolls(c):
			n += 1
			near = minf(near, c.at.distance_to(g))
	return [n, near]


# --- The pictures -----------------------------------------------------------------

## Puts the pieces where they are drawn, each in its place in the order: the shadow under all, the far shaft behind the one between the shafts, the near one
## before him.
func _place(c: Cart, dt: float) -> void:
	var k := DummyEnemy.screen_px
	var at := _px(c.at, k)
	var beast := _px(c.beast, k)
	c.due -= dt
	if _env != null and c.due <= 0.0:
		c.due = 0.2 if c.state == ROLLING else 1.0
		c.bias = roundf(Person.sort_bias_for(c.at, _env.near(c.at, Person.SORT_REACH), Person.SORT_REACH))
		if c.kind == Kind.DONKEY:
			c.beast_bias = roundf(Person.sort_bias_for(c.beast, _env.near(c.beast, Person.SORT_REACH), Person.SORT_REACH))
	var p := c.man()
	var mid := at.y + c.bias
	if c.kind == Kind.DONKEY:
		mid = beast.y + c.beast_bias
	elif c.state == ROLLING and p != null:
		mid = p.position.y
	var turn := int(c.rolled / SPOKE * float(table().turns)) % int(table().turns)
	for n in c.parts:
		var order := at.y + c.bias
		match n.part:
			Part.SHADE: order = minf(order, mid) - 0.7
			Part.FAR: order = mid - 0.4
			Part.NEAR: order = mid + 0.4
			Part.BEAST: order = mid
		var base := beast if n.part == Part.BEAST else at
		n.position = Vector2(base.x, order)
		var off := order - base.y
		var now: Array = [c.beast_face, c.dead, int(beast_frame(c).x), int(beast_frame(c).y)] if n.part == Part.BEAST else [c.face, c.state == WRECKED, turn, c.load]
		if now != n.shown or off != n.off:
			n.shown = now
			n.off = off
			n.queue_redraw()


static func _px(g: Vector2, k: float) -> Vector2:
	var at := Iso.ground_to_screen(g)
	return at.round() if k == 1.0 else (at * k).round() / k


## The donkey's picture now: row and column of its sheet (make_carts.py: still, walk and idle, each from before and from behind).
static func beast_frame(c: Cart) -> Vector2i:
	if c.horse != "":
		return _horse_frame(c)
	var back := 1 if c.beast_face >= PeopleArt.Facing.NE else 0
	if c.dead:
		return Vector2i(0, back)
	if c.walks:
		var n := FarmStock.frames("donkey", 1 + back)
		return Vector2i(1 + back, int(c.walked / STRIDE * float(n)) % maxi(n, 1))
	if c.ear < 0.0:
		return Vector2i(3 + back, clampi(int(-c.ear * EAR_FPS), 0, FarmStock.frames("donkey", 3 + back) - 1))
	return Vector2i(0, back)


## How far the beast goes in one walk of its four hooves.
static func stride_of(c: Cart) -> float:
	return STRIDE if c.horse == "" else HORSE_STRIDE


static func _horse_frame(c: Cart) -> Vector2i:
	var from_behind := c.beast_face >= PeopleArt.Facing.NE
	var r := Critters.row(c.horse, "walk" if c.walks and not c.dead else "idle", from_behind)
	if c.dead:
		return Vector2i(r.x, 0)
	if c.walks:
		return Vector2i(r.x, int(c.walked / stride_of(c) * float(r.y)) % maxi(r.y, 1))
	return Vector2i(r.x, clampi(int(-c.ear * EAR_FPS), 0, r.y - 1) if c.ear < 0.0 else 0)


static func _paint(on_: CanvasItem, c: Cart, part: int, back: Vector2) -> void:
	var t := table()
	if part == Part.BEAST:
		var f := beast_frame(c)
		var way_ := 1 if c.beast_face % 2 == 0 else -1
		if c.horse != "":
			Critters.paint(on_, c.horse, f, way_, float(Critters.KINDS.horse.k), 0.0, c.dead, back)
			return
		FarmStock.draw(on_, "donkey", f.x, f.y, way_, 1.0, c.dead, back)
		return
	var cell := Vector2(t.cell[0], t.cell[1])
	var foot := Vector2(t.foot[0], t.foot[1])
	var k: float = t.scale
	var turns := int(t.turns)
	var dst := Rect2(-foot * k, cell * k)
	if c.state == WRECKED:
		if part == Part.BODY:
			var which: Array = t.wreck[NAMES[c.kind]]
			on_.draw_texture_rect_region(_sheet, dst, Rect2(Vector2(int(which[c.face % 2]), int(t.wreck.row)) * cell, cell))
		return
	var row := int(t[NAMES[c.kind]].row) + c.face
	var turn := int(c.rolled / SPOKE * float(turns)) % turns
	match part:
		Part.SHADE:
			var src := Rect2(Vector2(turns if c.load < 0.5 else 0, row) * cell, cell)
			if PeopleArt.casts():
				PeopleArt.draw_cast(on_, _sheet, src, foot, k, 1, Vector2.ZERO, back)
			else:
				on_.draw_rect(Rect2(-9.0, -3.0, 18.0, 5.0), Color(0.0, 0.0, 0.0, 0.26))
		Part.BODY:
			if c.load < 1.0:
				on_.draw_texture_rect_region(_sheet, dst, Rect2(Vector2(turns + turn, row) * cell, cell))
			if c.load > 0.0:
				on_.draw_texture_rect_region(_sheet, dst, Rect2(Vector2(turn, row) * cell, cell), Color(1.0, 1.0, 1.0, c.load))
		Part.FAR, Part.NEAR:
			on_.draw_texture_rect_region(_sheet, dst, Rect2(Vector2(turns * 2 + (0 if part == Part.FAR else 1), row) * cell, cell))
