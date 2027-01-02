class_name Critters
extends Node2D
## The small life of the town (docs/superpowers/specs/2027-01-01-town-folk.md), in the DAY and NIGHT looks: hens, a cock and chicks by the barns (the
## hens of the house yards are painted there, HouseYards), pigs and goats there too, geese on the bank, cart horses beside the parked carts, pigeons on the squares, ravens in the fields, and by
## night rats at the market's piles and at the quay. They peck, scratch, root and lie down; they make way for whoever comes too near, and the birds
## fly up, circle off and come back. A danger near them scatters them, and one that lands on them kills them.
## Drawing only, as the herds are (Herds): no structures, no people and no animals of the town's pack, nothing counts or reads them, and every number is
## drawn from their own generator. A flock out of the picture stands still. While HouseLife.moving is off (FLOW, --capture, headless) nothing moves.
## `--critters=off`: none.

const DIR := "res://assets/pixellab/critters/"
const SEED := 41077
enum { STAND, EAT, WALK, FLEE, LIE, CALL, FLY, AWAY, LAND, DEAD }

## Each kind: how large it is drawn (canvas px to a painted one), ground units a second at its ease and in fear, units in one round of the walk, what its
## clips are called, how near one who walks may come, the room round each, how long it eats (rounds of the clip) and how readily it lies down. `flies`: it
## takes wing instead of running. `bed`: by night it is indoors.
const KINDS := {
	"hen": {"k": 0.52, "pace": 0.3, "bolt": 1.5, "stride": 0.2, "walk": "walk", "eat": "peck", "scare": "flutter", "shy": 0.34, "room": 0.3, "bed": true},
	"cock": {"k": 0.54, "pace": 0.3, "bolt": 1.6, "stride": 0.22, "walk": "walk", "eat": "peck", "call": "crow", "shy": 0.34, "room": 0.34, "bed": true},
	"chick": {"k": 0.46, "pace": 0.5, "bolt": 1.5, "stride": 0.12, "walk": "walk", "eat": "", "shy": 0.34, "room": 0.13, "bed": true},
	"goose": {"k": 0.58, "pace": 0.32, "bolt": 1.4, "stride": 0.24, "walk": "walk", "eat": "eat", "scare": "flap", "call": "flap", "shy": 0.5, "room": 0.4, "bed": true},
	"pigeon": {"k": 0.46, "pace": 0.26, "bolt": 2.4, "stride": 0.14, "walk": "walk", "eat": "peck", "wing": "wing", "shy": 0.5, "room": 0.24, "flies": true, "bed": true},
	"raven": {"k": 0.52, "pace": 0.5, "bolt": 2.6, "stride": 0.3, "walk": "hop", "eat": "peck", "wing": "fly", "shy": 1.1, "room": 0.5, "flies": true, "bed": true},
	"pig": {"k": 0.54, "pace": 0.3, "bolt": 1.5, "stride": 0.36, "walk": "walk", "eat": "root", "idle": "idle", "lie": "lie", "shy": 0.3, "room": 0.62, "lies": 0.16},
	"goat": {"k": 0.56, "pace": 0.34, "bolt": 1.9, "stride": 0.34, "walk": "walk", "eat": "eat", "idle": "idle", "lie": "lie", "shy": 0.34, "room": 0.56, "lies": 0.12},
	"horse": {"k": 0.66, "pace": 0.0, "bolt": 0.0, "stride": 0.6, "walk": "walk", "eat": "eat", "idle": "idle", "shy": 0.0, "room": 0.9},
	"rat": {"k": 0.46, "pace": 1.1, "bolt": 2.0, "stride": 0.3, "walk": "run", "eat": "sniff", "shy": 1.0, "room": 0.2},
}
const COATS := {"hen": ["hen", "hen", "hen_white", "hen_black"], "goat": ["goat", "goat_brown", "goat"], "horse": ["horse", "horse_grey"]}
## Seconds one stands, lies, and flies; how high (px) and how far off (ground units) it goes, and how long it stays away.
const STANDS := Vector2(0.8, 3.4)
const LIES := Vector2(16.0, 45.0)
const FLIES := Vector2(1.7, 2.4)
const HIGH := Vector2(70.0, 120.0)
const OFF := Vector2(5.0, 8.0)
const GONE := Vector2(7.0, 18.0)
const EAT_FPS := 8.0
const IDLE_FPS := 5.0
const WING_FPS := 16.0
const SCARE_FPS := 14.0
## People are asked for so often, seconds.
const WATCH := 0.2
## One who is afraid or runs is shunned from so many times as far.
const WILD := 2.2
## A danger kills inside this share of its radius and frightens this far past it.
const KILL_SHARE := 0.5
const FRIGHT := 3.5
## These keep together: within so far of their heart, a place in the open that they change when they come back from the air.
const GATHER := {"pigeon": 1.25, "raven": 1.7}
## Crumbs bring the pigeons from as far as their square goes; they are back from the air this soon.
const HASTE := Vector2(0.3, 2.2)
## Town pigeons know people: this share of the times one comes too near they only step aside, and after a flock took wing for one it does not do so
## again for so many seconds; at crumbs they only step aside. A danger, or one who runs, always makes them fly.
const BOLD := 0.95
const CALM := Vector2(25.0, 50.0)
## A place of which trees, rocks and fences hide more than this is moved, as far as the last of these (ground units), to where less is hidden;
## where nearly all stays hidden nothing lives.
const SEEN := 0.4
const MOVES := [1.2, 2.4, 3.6]
const TOO_HIDDEN := 0.15
## A field's fence stands so far outside it.
const FIELD_EDGE := 0.45
## These keep to themselves, so far from one another's ground.
const KEEPS := ["hen", "pig", "goat", "goose", "horse"]
const APART := 0.3
## Half of how wide each stands, px.
const WIDE := {"horse": 13.0, "pig": 9.0, "goat": 9.0}
## In flight they are above the roofs.
const ALOFT := 40
const SHADE := Color(0.0, 0.0, 0.0, 0.26)
const FALLEN := Color(0.62, 0.56, 0.56)

static var _on := -1
static var _sheets := {}


class Critter extends Node2D:
	var kind := ""
	var coat := ""
	var about: Dictionary
	var size := 1.0
	var at := Vector2.ZERO
	var goal := Vector2.ZERO
	var state := STAND
	var t := 0.0
	var left := 0.0
	var wait := 0.0
	var gone := 0.0
	var facing := 1
	var back := false
	## In the air: where it took off or comes from, how long it flies, how high it is and was to go.
	var from := Vector2.ZERO
	var takes := 1.0
	var high := 0.0
	var lift := 0.0
	## The one a chick runs after.
	var lead: Critter
	var nth := 0
	var frame := Vector2i(-1, 0)

	func _draw() -> void:
		Critters.paint(self, coat, frame, facing, float(about.k) * size, lift, state == DEAD)


class Flock:
	var kind := ""
	var area := Rect2()
	var box := Rect2()
	var all: Array[Critter] = []
	var watch := 0.0
	## Where those who keep together are (INF: everywhere in `area`), and whether somebody feeds them there.
	var heart := Vector2.INF
	var fed := false
	var calm := 0.0
	## What hides them there: [[box on screen, the line its foot stands on], ...].
	var screens := []


var flocks: Array[Flock] = []
var _rng := RandomNumberGenerator.new()
var _crowd: Crowd
var _env: EnvironmentField
var _night := false
var _screens := []


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--critters=off" in OS.get_cmdline_user_args() else 1
	return _on == 1 and TownLook.active != Town.Look.CURRENT and not City.current().pocket() and not sheet("hen").is_empty()


static func sheet(name_: String) -> Dictionary:
	if not _sheets.has(name_):
		var out := {}
		var path := DIR + name_ + ".png"
		if ResourceLoader.exists(path) and FileAccess.file_exists(DIR + name_ + ".json"):
			var m: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + name_ + ".json"))
			if m is Dictionary:
				out = {"tex": load(path), "cell": int(m.cell), "foot": Vector2(m.foot[0], m.foot[1]), "rows": m.rows}
		_sheets[name_] = out
	return _sheets[name_]


## The row of `move` seen from behind or from the front, and its pictures; the other side's when it is not drawn from this one. (-1, 0): no such clip.
static func row(coat: String, move: String, back: bool) -> Vector2i:
	var rows: Dictionary = sheet(coat).get("rows", {})
	var r: Variant = rows.get(move + ("_ne" if back else "_se"), rows.get(move + "_se", null))
	return Vector2i(-1, 0) if r == null else Vector2i(int(r[0]), int(r[1]))


func setup(env: EnvironmentField, crowd: Crowd = null, screens := []) -> Critters:
	name = "Critters"
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.seed = SEED
	_night = TownLook.active == Town.Look.NIGHT
	_env = env
	_crowd = crowd
	_screens = screens
	for f: Array in places(City.current(), _night):
		_add(f[0], f[1], f[2])
	if is_instance_valid(crowd):
		crowd.danger_landed.connect(_on_danger)
	return self


func _exit_tree() -> void:
	if is_instance_valid(_crowd) and _crowd.danger_landed.is_connected(_on_danger):
		_crowd.danger_landed.disconnect(_on_danger)


func count(kind := "") -> int:
	var n := 0
	for f in flocks:
		n += f.all.size() if kind == "" or f.kind == kind else 0
	return n


## Where those of `kind` are who are about, on the ground.
func where(kind: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for f in flocks:
		for c in f.all:
			if c.kind == kind and c.state not in [FLY, AWAY, LAND, DEAD]:
				out.append(c.at)
	return out


## Where those of `kind` are who fly up.
func rising(kind: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for f in flocks:
		for c in f.all:
			if c.kind == kind and c.state == FLY:
				out.append(c.from)
	return out


## Who lives where in `city`: [[kind, ground, how many], ...], read from what the city is made of.
static func places(city: CityDef, night: bool) -> Array:
	var out := []
	var farms := city.barns()
	if night:
		for p: Rect2 in city.market_piles().slice(0, 3):
			out.append(["rat", p.grow(1.3), 3])
		var quay := city.landmark(&"dock_wait")
		if quay.has_area():
			out.append(["rat", quay, 3])
	else:
		for p: Rect2 in city.floor_areas().get("plazas", []):
			if p.get_area() > 8.0:
				out.append(["pigeon", p.grow(-0.4), 7])
		var water: Dictionary = RiverLife.WATERS.get(city.id(), {})
		for r: Rect2 in (water.get("ducks", []) as Array).slice(0, 2):
			out.append(["goose", Rect2(r.position + Vector2(0.0, -2.9), Vector2(maxf(r.size.x, 3.0), 2.0)), 5])
		for s in city.scarecrows().slice(0, 2):
			out.append(["raven", Rect2(s - Vector2(1.6, 1.6), Vector2(3.2, 3.2)), 4])
		for i in farms.size():
			out.append(["hen", Rect2(farms[i].position + Vector2(farms[i].size.x, 0.0), Vector2(2.4, 2.6)), 5])
	for i in farms.size():
		var yard := Rect2(farms[i].position + Vector2(-0.8, farms[i].size.y + 0.1), Vector2(3.2, 2.4))
		out.append(["pig" if i % 2 == 0 else "goat", yard, 3])
	for c in city.carts():
		out.append(["horse", Rect2(c + Vector2(0.95, -0.25), Vector2(0.35, 0.35)), 1])
	return out


func _add(kind: String, area: Rect2, many: int) -> void:
	var f := Flock.new()
	f.kind = kind
	f.area = area
	if not _clear(f):
		return
	area = f.area
	var a := Iso.ground_to_screen(Vector2(area.position.x, area.end.y)).x
	var b := Iso.ground_to_screen(Vector2(area.end.x, area.position.y)).x
	f.box = Rect2(a, Iso.ground_to_screen(area.position).y, b - a, (area.size.x + area.size.y) * 16.0).grow(60.0)
	if GATHER.has(kind) and not _settle(f):
		return  # (nowhere to be seen: the court behind the Citadel)
	for i in many:
		if _join(f, "cock" if kind == "hen" and i == 1 else kind) == null:
			break
	if kind == "hen" and many > 4 and not f.all.is_empty():
		for i in _rng.randi_range(3, 5):
			var c := _join(f, "chick", f.all[0].at + Vector2(0.14 * (i % 2), 0.12 * i))
			if c != null:
				c.lead = f.all[0]
				c.nth = i
	if not f.all.is_empty():
		flocks.append(f)


## Moves the flock's place to where it can be seen, and keeps what hides it there. False when there is no such place.
func _clear(f: Flock) -> bool:
	if _screens.is_empty():
		return true
	var c := Iso.ground_to_screen(f.area.get_center())
	var reach := (f.area.size.x + f.area.size.y + 4.0 * float(MOVES[-1])) * Vector2(16.0, 8.0) + Vector2(70.0, 70.0)
	var about := Rect2(c - reach, reach * 2.0)
	f.screens = _screens.filter(func(s: Array) -> bool: return about.intersects(s[0]))
	if f.kind == "pigeon" or f.screens.is_empty():
		return true
	var most := _share_seen(f, f.area)
	if f.kind == "horse":
		return most >= SEEN  # (it belongs to its cart)
	var best := f.area
	for far: float in MOVES:
		if most >= SEEN:
			break
		for i in 8:
			var r := Rect2(f.area.position + Vector2.from_angle(i * TAU / 8.0) * far, f.area.size)
			var share := _share_seen(f, r)
			if share > most:
				most = share
				best = r
	f.area = best
	return most >= TOO_HIDDEN


func _share_seen(f: Flock, r: Rect2) -> float:
	var n := 0
	for i in 25:
		var g := r.position + r.size * Vector2((i % 5 + 0.5) / 5.0, (i / 5 + 0.5) / 5.0)
		n += 1 if _open(g) and _seen(f, g) else 0
	return n / 25.0


## Whether no tree, rock or fence stands before one of the flock at `g`, and it is neither in a crop (only ravens go there) nor where another kind lives.
func _seen(f: Flock, g: Vector2) -> bool:
	if f.kind != "raven":
		for r in City.current().fields():
			if r.grow(FIELD_EDGE).has_point(g):
				return false
	for o in flocks:
		if o == f:
			break  # (who came first has the ground)
		if o.kind in KEEPS and f.kind in KEEPS and o.area.grow(APART).has_point(g):
			return false
	var p := Iso.ground_to_screen(g)
	var half := float(WIDE.get(f.kind, 6.0))
	var body := Rect2(p - Vector2(half, 8.0), Vector2(half * 2.0, 8.0))
	for s: Array in f.screens:
		if s[1] > p.y and body.intersects(s[0]):
			return false
	return true


## Whether the way from `a` to `b` stays in sight (one who is out of sight already may go any way).
func _way(f: Flock, a: Vector2, b: Vector2) -> bool:
	if f.screens.is_empty() or not _seen(f, a):
		return true
	var n := int(ceilf(a.distance_to(b) / 0.3))
	for i in range(1, n):
		if not _seen(f, a.lerp(b, float(i) / n)):
			return false
	return true


func _join(f: Flock, kind: String, at := Vector2.INF) -> Critter:
	var c := Critter.new()
	c.kind = kind
	c.about = KINDS[kind]
	if at == Vector2.INF:
		at = _spot(f, c)
	if at == Vector2.INF or not _open(at):
		c.free()
		return null
	var coats: Array = COATS.get(kind, [kind])
	c.coat = coats[_rng.randi_range(0, coats.size() - 1)]
	c.size = _rng.randf_range(0.94, 1.05)
	c.at = at
	c.goal = at
	c.facing = 1 if _rng.randf() < 0.5 else -1
	c.back = _rng.randf() < 0.25 and kind != "horse"
	if kind == "horse":
		c.facing = 1  # (between the shafts, away from its cart)
	f.all.append(c)
	if c.about.has("lies") and _rng.randf() < (0.85 if _night else 0.2):
		_begin(c, LIE)
		c.t = 30.0
		c.left = _rng.randf_range(LIES.x, LIES.y) * (6.0 if _night else 1.0)
	else:
		_begin(c, EAT if _rng.randf() < 0.6 else STAND)
		c.t = _rng.randf_range(0.0, 2.0)
	if Moonlit.on():
		c.material = Moonlit.beasts()
	_show(c)
	add_child(c)
	return c


## A new heart for a flock that keeps together: open ground in its place that nothing hides and where nobody stands.
func _settle(f: Flock) -> bool:
	for i in 24:
		var g := f.area.position + f.area.size * Vector2(_rng.randf(), _rng.randf())
		if _open(g) and _seen(f, g) and (_env == null or StreetLife.open_view(g, _env)) and not _peopled(g, 1.0):
			f.heart = g
			return true
	return false


## Dry, free ground in the flock's place, with room from the others; INF when there is none.
func _spot(f: Flock, c: Critter) -> Vector2:
	var best := Vector2.INF
	var most := 0.02
	var walks := c.state != AWAY and f.all.has(c)  # (one who is new, or in the air, comes by no way on the ground)
	var place := f.area
	if f.heart != Vector2.INF:
		var far := float(GATHER[f.kind])
		place = Rect2(f.heart - Vector2(far, far), Vector2(far, far) * 2.0).intersection(f.area.grow(0.3))
	for i in 10:
		var g := place.position + place.size * Vector2(_rng.randf(), _rng.randf())
		if not _open(g) or not _seen(f, g) or (walks and not _way(f, c.at, g)):
			continue
		var room := 9.0
		for o in f.all:
			if o != c and o.state != AWAY:
				room = minf(room, (o.goal if o.state == WALK else o.at).distance_to(g) / float(c.about.room))
		if room > most:
			most = room
			best = g
		if room > 1.0 and i > 2:
			break
	return best


func _open(g: Vector2) -> bool:
	if _env == null:
		return true
	if _env.blocked(g, 0.12):
		return false
	for r in City.current().rivers():
		if r.grow(0.1).has_point(g):
			return false
	for r in City.current().pastures():
		if r.has_point(g):
			return false  # (the sheep and the cows have it to themselves)
	return not (Herds.on() and FarFarms.clears(g, true))


func _process(delta: float) -> void:
	if HouseLife.moving:
		step(minf(delta, 0.1))


func step(dt: float) -> void:
	var view := Rect2()
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		view = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	for f in flocks:
		if view.has_area() and not view.intersects(f.box):
			continue
		f.watch -= dt
		f.calm -= dt
		if f.watch <= 0.0:
			f.watch = WATCH
			_look_round(f)
		for c in f.all:
			if c.state != DEAD:
				_step(f, c, dt)


## Who of the flock somebody comes too near to.
func _look_round(f: Flock) -> void:
	if not is_instance_valid(_crowd):
		return
	if f.kind == "pigeon":
		_crumbs(f)
	var shy := float(KINDS[f.kind].shy)
	if shy <= 0.0:
		return
	var near := f.area.grow(shy * WILD)
	for p: Variant in _crowd.citizens:
		if not is_instance_valid(p) or not near.has_point(p.ground_pos) or p.inside or not p.is_alive():
			continue
		var wild: bool = p.mind != Person.Mind.CALM
		if not wild and not p.has_goal():
			continue  # (one who stands there is no danger)
		for c in f.all:
			if c.state in [FLEE, FLY, AWAY, LAND, DEAD]:
				continue
			if c.at.distance_to(p.ground_pos) < float(c.about.shy) * (WILD if wild else 0.6 if f.fed else 1.0):
				_scare(f, c, p.ground_pos, wild)


## Somebody throws crumbs on their square: they come.
func _crumbs(f: Flock) -> void:
	f.fed = false
	if not is_instance_valid(_crowd.street):
		return
	for at: Vector2 in _crowd.street.feeding():
		if not f.area.grow(StreetLife.NEAR[&"birds"]).has_point(at):
			continue
		f.fed = true
		if f.heart.distance_to(at) > 1.0:
			f.heart = at
			for c in f.all:
				if c.state in [STAND, EAT, WALK] and c.at.distance_to(at) > float(GATHER.pigeon):
					_take_off(c, c.at * 2.0 - at, _rng.randf_range(0.0, 1.0))
		return


## `c` makes way for what comes from `from`; a bird takes wing, and most of its flock with it, or steps aside (BOLD, CALM).
func _scare(f: Flock, c: Critter, from: Vector2, wild: bool) -> void:
	if c.about.get("flies", false) and (wild or not f.fed and f.calm <= 0.0 and (f.kind != "pigeon" or _rng.randf() > BOLD)):
		if not wild:
			f.calm = _rng.randf_range(CALM.x, CALM.y)
		for o in f.all:
			if o.state in [STAND, EAT, WALK] and (o == c or _rng.randf() < 0.75):
				_take_off(o, from, _rng.randf_range(0.0, 0.3) if o != c else 0.0)
		return
	if float(c.about.bolt) <= 0.0:
		return
	var away := (c.at - from).normalized() if c.at != from else Vector2.from_angle(_rng.randf() * TAU)
	var far := _rng.randf_range(1.4, 2.6) if wild else _rng.randf_range(0.3, 0.5) if f.fed else _rng.randf_range(0.5, 0.9)
	var best := c.at
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var g := (c.at + away.rotated(turn) * far).clamp(f.area.position - Vector2(0.4, 0.4), f.area.end + Vector2(0.4, 0.4))
		if _open(g) and g.distance_to(from) > best.distance_to(from):
			best = g
			if _way(f, c.at, g) and _seen(f, g):
				break
	_begin(c, FLEE)
	c.goal = best
	c.wait = _rng.randf_range(0.0, 0.12)


func _take_off(c: Critter, from: Vector2, wait: float) -> void:
	var away := (c.at - from).normalized() if c.at != from else Vector2.RIGHT
	_begin(c, FLY)
	c.wait = wait
	c.from = c.at
	c.goal = c.at + away.rotated(_rng.randf_range(-0.8, 0.8)) * _rng.randf_range(OFF.x, OFF.y)
	c.takes = _rng.randf_range(FLIES.x, FLIES.y)
	c.high = _rng.randf_range(HIGH.x, HIGH.y)
	_face(c, c.goal - c.at)


func _begin(c: Critter, state: int) -> void:
	c.state = state
	c.t = 0.0
	c.wait = 0.0
	match state:
		STAND:
			c.left = _rng.randf_range(STANDS.x, STANDS.y)
		EAT:
			c.left = float(maxi(row(c.coat, c.about.eat, c.back).y, 1)) / EAT_FPS * _rng.randi_range(1, 3)
		LIE:
			c.left = _rng.randf_range(LIES.x, LIES.y)
		CALL:
			c.left = float(maxi(row(c.coat, c.about.call, false).y, 1)) / (EAT_FPS if c.kind == "cock" else SCARE_FPS * 0.7)
			c.back = false


func _step(f: Flock, c: Critter, dt: float) -> void:
	if c.wait > 0.0:
		c.wait -= dt
		return
	c.t += dt
	match c.state:
		WALK, FLEE:
			_walk(f, c, dt)
		FLY, LAND:
			var k := clampf(c.t / c.takes, 0.0, 1.0)
			c.at = c.from.lerp(c.goal, k)
			c.lift = c.high * (sin(k * PI * 0.5) if c.state == FLY else 1.0 - sin(k * PI * 0.5))
			c.modulate.a = clampf((1.0 - k) * 3.0, 0.0, 1.0) if c.state == FLY else clampf(k * 3.0, 0.0, 1.0)
			if k >= 1.0:
				if c.state == FLY:
					_begin(c, AWAY)
					c.left = _rng.randf_range(HASTE.x, HASTE.y) if f.fed else _rng.randf_range(GONE.x, GONE.y)
				else:
					c.lift = 0.0
					c.modulate.a = 1.0
					_begin(c, EAT)
		AWAY:
			c.left -= dt
			if c.left <= 0.0:
				if f.heart != Vector2.INF and not f.fed and f.all.all(func(o: Critter) -> bool: return o.state in [FLY, AWAY, DEAD]):
					_settle(f)  # (the first to come back chooses)
				var g := _spot(f, c)
				if g == Vector2.INF or _peopled(g, float(c.about.shy) * (0.7 if f.fed else 1.4)):  # (crumbs make them bold)
					c.left = 2.0
				else:
					_begin(c, LAND)
					c.from = g + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(OFF.x, OFF.y)
					c.goal = g
					c.at = c.from
					c.takes = _rng.randf_range(FLIES.x, FLIES.y)
					c.high = _rng.randf_range(HIGH.x, HIGH.y)
					_face(c, c.goal - c.from)
		_:
			if c.lead != null and is_instance_valid(c.lead) and c.lead.state != DEAD:
				var to := c.lead.at + Vector2(0.12 * (c.nth % 3 - 1), 0.1 + 0.09 * (c.nth / 2))
				if c.at.distance_to(to) > 0.24:
					_begin(c, WALK)
					c.goal = to
			else:
				c.left -= dt
				if c.left <= 0.0:
					_next(f, c)
	_show(c)


## What it does next.
func _next(f: Flock, c: Critter) -> void:
	var r := _rng.randf()
	if _night and c.about.has("lies"):
		_begin(c, LIE)
		c.left *= 4.0
	elif c.state != CALL and c.about.has("call") and r < 0.07:
		_begin(c, CALL)
	elif c.about.has("lies") and c.state != LIE and r < float(c.about.lies):
		_begin(c, LIE)
	elif c.state == EAT and r < 0.55 and float(c.about.pace) > 0.0:
		var g := _spot(f, c)
		if g == Vector2.INF:
			_begin(c, STAND)
			return
		_begin(c, WALK)
		c.goal = c.at + (g - c.at).limit_length(2.6 if c.kind == "rat" else 1.3)
	elif c.state == EAT or c.about.eat == "":
		_begin(c, STAND)
	else:
		_begin(c, EAT)


func _walk(f: Flock, c: Critter, dt: float) -> void:
	var to := c.goal - c.at
	var pace := float(c.about.pace if c.state == WALK else c.about.bolt) * dt
	if to.length() <= pace or c.t > 6.0:
		if to.length() <= pace:
			c.at = c.goal
		_begin(c, STAND if c.state == FLEE or c.lead != null else EAT)
		return
	var dir := to.normalized()
	for o in f.all:
		if o == c or o.state in [DEAD, AWAY, FLY]:
			continue
		var d := c.at - o.at
		var near := d.length()
		var room := float(c.about.room) * 0.7
		if near < room and near > 0.001 and d.dot(dir) < 0.0:
			var side := Vector2(-dir.y, dir.x)
			dir += side * signf(side.dot(d) + 0.0001) * (1.0 - near / room)
	dir = dir.normalized()
	var g := c.at + dir * pace
	if not _open(g):
		_begin(c, STAND)
		return
	c.at = g
	c.gone += pace
	_face(c, dir)


static func _face(c: Critter, dir: Vector2) -> void:
	var s := Iso.ground_to_screen(dir.normalized())
	if absf(s.x) > 5.0:
		c.facing = 1 if s.x > 0.0 else -1
	if absf(s.y) > 3.0:
		c.back = s.y < 0.0


func _peopled(g: Vector2, reach: float) -> bool:
	if not is_instance_valid(_crowd):
		return false
	for p: Variant in _crowd.citizens:
		if is_instance_valid(p) and not p.inside and p.ground_pos.distance_squared_to(g) < reach * reach:
			return true
	return false


## The picture it shows now; drawn again only when that changes, or while it is in the air.
func _show(c: Critter) -> void:
	var a := c.about
	var still := row(c.coat, a.get("idle", a.eat if a.eat != "" else a.walk), c.back)
	var f := Vector2i(still.x, 0)
	match c.state:
		WALK, FLEE:
			var move: String = a.scare if c.state == FLEE and a.has("scare") else a.walk
			var r := row(c.coat, move, c.back)
			if c.wait <= 0.0:
				f = Vector2i(r.x, int(c.t * SCARE_FPS) % maxi(r.y, 1) if move != a.walk else int(c.gone / (float(a.stride) * c.size) * r.y) % maxi(r.y, 1))
		EAT:
			if a.eat != "":
				var r := row(c.coat, a.eat, c.back)
				f = Vector2i(r.x, int(c.t * EAT_FPS) % maxi(r.y, 1))
		STAND:
			if a.has("idle"):
				f.y = int(c.t * IDLE_FPS) % maxi(still.y, 1)
		LIE:
			var r := row(c.coat, a.lie, c.back)
			# It gets up as it lay down, the other way round.
			f = Vector2i(r.x, clampi(int(minf(c.t, c.left) * EAT_FPS), 0, r.y - 1))
		CALL:
			var r := row(c.coat, a.call, false)
			f = Vector2i(r.x, clampi(int(c.t * (EAT_FPS if c.kind == "cock" else SCARE_FPS * 0.7)), 0, r.y - 1))
		FLY, LAND:
			var r := row(c.coat, a.wing, c.back)
			f = Vector2i(r.x, int(c.t * WING_FPS) % maxi(r.y, 1))
	c.visible = c.state != AWAY
	c.z_index = ALOFT if c.state in [FLY, LAND] and c.lift > 6.0 else 0
	c.position = Iso.ground_to_screen(c.at)
	if f != c.frame or c.state in [FLY, LAND]:
		c.frame = f
		c.queue_redraw()


func _on_danger(_key: String, points: Array, radius: float) -> void:
	for f in flocks:
		for g: Vector2 in points:
			if not f.area.grow(radius + FRIGHT).has_point(g):
				continue
			for c in f.all:
				if c.state in [DEAD, FLY, AWAY, LAND]:
					continue
				var far := c.at.distance_to(g)
				if far <= radius * KILL_SHARE:
					c.state = DEAD
					c.frame = Vector2i(row(c.coat, c.about.eat if c.about.eat != "" else c.about.walk, false).x, 0)
					c.queue_redraw()
				elif far <= radius + FRIGHT:
					_scare(f, c, g, true)


## Draws picture `frame` (row, picture) of `coat` with its feet at `at`, `k` canvas px to a painted one, `lift` px above its shadow.
static func paint(c: CanvasItem, coat: String, frame: Vector2i, facing: int, k: float, lift := 0.0, fallen := false, at := Vector2.ZERO) -> void:
	var s := sheet(coat)
	if s.is_empty() or frame.x < 0:
		return
	var cell: int = s.cell
	var foot: Vector2 = s.foot
	var src := Rect2(frame.y * cell, frame.x * cell, cell, cell)
	var to := Rect2(-foot * k, Vector2(cell, cell) * k)
	if fallen:
		c.draw_set_transform(at + Vector2(0.0, -1.0), PI * 0.5 * facing, Vector2(0.8, 1.0))
		c.draw_texture_rect_region(s.tex, Rect2(Vector2(-foot.x, -foot.y * 0.66) * k, to.size), src, FALLEN)
		c.draw_set_transform(Vector2.ZERO)
		return
	if PeopleArt.casts() and lift <= 0.0:
		PeopleArt.draw_cast(c, s.tex, src, foot, k, facing, at)
	else:
		var wide := cell * k * 0.2
		c.draw_rect(Rect2(at + Vector2(-wide, -1.0), Vector2(wide * 2.0, 2.0)), Color(SHADE, SHADE.a * (1.0 - clampf(lift / HIGH.y, 0.0, 0.8))))
	c.draw_set_transform(at + Vector2(0.0, -lift), 0.0, Vector2(facing, 1.0))
	c.draw_texture_rect_region(s.tex, to, src)
	c.draw_set_transform(Vector2.ZERO)
