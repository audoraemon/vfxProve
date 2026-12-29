class_name CityDef
extends RefCounted
## One city's layout: what the town builder, floor, decor, walk grid and crowd read (via City.active).
## Rects are ground cells; every method is deterministic and returns fresh arrays (callers may mutate them).

func id() -> StringName: return &""
## A pocket (the Cube's chambers) is a closed ground, no town: no Citadel, districts, duties, bell, Suspicion, animals,
## children, border woods or shrubs (Cube spec 4, 11). False for every town.
func pocket() -> bool: return false
## The look a pocket always has (a Town.Look); -1 = none, the player's or the clock's look as before.
func fixed_look() -> int: return -1
## The art a pocket stands on its ground (stand-in until the art round); null = none.
func pocket_art() -> Node2D: return null
## A pocket's own colour grade (TownGrade): keys as TownLook.grade() / light_mix() that replace its look's; {} = the look's own.
func look_grade() -> Dictionary: return {}
## A pocket's own light pools (TownPools, as pools_for()'s: pos, g, radius, color, flicker, alpha): drawn only, nothing reads them.
func look_lights() -> Array[Dictionary]: return []
## Whether the town's own sound plays here (Ambience: the day and night beds -- birds, crickets, the town far off -- and the calls of
## birds, night creatures, dogs, cats and children). A place that is not a town (the Cube) keeps only its own atmosphere.
func town_ambience() -> bool: return true
func map() -> Rect2: return Rect2()
func town() -> Rect2: return Rect2()                       # the walled core (Aldermere: TownLayout.TOWN)
func rivers() -> Array[Rect2]: return []
## Ground no power opens when it clears a street (Eminent Domain, Erasing Distance): empty in a town; the War Field's wall, stream, wood and tents.
func fixed_solids() -> Array[Rect2]: return []
func roads() -> Array: return []                           # polylines as in TownLayout.ROADS
func exits() -> Array[Vector2]: return []
func gate_exits() -> Array[Vector2]: return []             # the gates out of the walls (MercyWish's ways out)
func districts() -> Array: return []                       # as TownLayout.DISTRICTS
## The quarters a dawn's thick mist may lie on (DawnMist): the districts; the Capital's own are its blocks, so it names its quarters instead.
func mist_quarters() -> Array: return districts()
func structures() -> Array[Dictionary]: return []          # as TownLayout.structures()
func houses() -> Array[Rect2]: return []
func blockers() -> Array[Rect2]: return []
## The fronts of the homes and shops that are not in houses(), a piece of the building for each of its doors: a trodden way leads to
## each (GroundSkin). Their doors look down the y axis.
func more_doors() -> Array[Rect2]: return []
## The houses() whose door is painted in the wall down the x axis (door_in_side()).
func side_doors() -> Array[Rect2]: return []


## A cottage's picture has its door in the wall down the x axis, a townhouse's in the one down the y axis; on a plot deeper than wide the picture
## is mirrored (SpriteArt) and the door changes walls.
static func door_in_side(r: Rect2, townhouse: bool) -> bool:
	return townhouse != (r.size.x >= r.size.y)


func anchors() -> Dictionary: return {}                    # as TownLayout.anchors()
## Who lives here: district name (a landmark() rect) -> {job (CitizenProfile.JOBS) -> count}. Empty: the crowd deals
## citizens() by CitizenProfile.SHARES into every house, as at Aldermere.
func spawn_roles() -> Dictionary: return {}
## How many citizens and soldiers a crowd spawns by default (Crowd.spawn(), Mission, town_debug).
func citizens() -> int: return Crowd.CITIZENS
## Whether a god's night here hears wishes (World Map + Conquer Progress): off for a town whose wishes are not proved.
func wishes() -> bool: return false
func soldiers() -> int: return Crowd.SOLDIERS
## The soldiers' posts in the crowd's post order (Crowd._soldier_posts()), by group: {"yard", "walls", "citadel",
## "patrol"} -> Array of Vector2. The yard's first give the rescue squads, the walls' first the marshals, the Citadel's
## ring is the rally's, the patrols' first the escorts and the investigators. Empty: Aldermere's own posting
## (Crowd.POST_YARD and the rest).
func soldier_posts() -> Dictionary: return {}
## Wall patrol loops: each {"points": Array of Vector2, a closed loop, "walkers": n}, walked in pairs by the first
## patrols in order (loop_start() is where each pair starts). None by default: every patrol holds its post.
func patrol_loops() -> Array: return []
## Each district's ways out, district name (a landmark()) -> the exits() its people make for (others only if those
## cannot be reached or are much worse, EvacuationManager.DISTRICT_DETOUR). Empty: any exit.
func district_exits() -> Dictionary: return {}
## One person through a gate this often (Crowd's gates; the postern keeps its own pace).
func gate_interval() -> float: return Crowd.GATE_INTERVAL
## An off-screen person is updated every this many frames (Person.offscreen_every, set by Crowd.setup()): Aldermere's
## Person.OFFSCREEN_EVERY, which its deterministic checksums ride on.
func offscreen_every() -> int: return Person.OFFSCREEN_EVERY
## The way out through the gate standing on `gate`: the side its crowd waits on is the other. Vector2.INF: the old rule
## (Crowd.outward_of(), from the town's middle at the origin).
func gate_outward(_gate: Rect2) -> Vector2: return Vector2.INF
## Whether walkers keep to the river's rules (Person): nobody steps from dry ground into the water (_step_blocked()), and one
## stranded in it by a fallen span wades ashore (_plan_exit()). The capital's; Aldermere's walkers never had them and
## turning them on there moves its v0.11 checksums (soldier and bridge-falling nights), so they are off.
func river_rules() -> bool: return false
## Whether a walker's long step lands on its waypoint (DummyEnemy.tick(), _move()): a step that would overshoot by ARRIVE or more stops on
## it, and a slide stops on its line. The capital's, for an off-screen crowd's long steps; Aldermere's walkers never had it and a
## real player's slow frame must not change them (v0.12 C8), so it is off.
func long_steps() -> bool: return false
## The ground a fallen bridge on `footprint` closes (WalkGrid): by default all of it, as at Aldermere.
func fallen_bridge(footprint: Rect2) -> Array[Rect2]: return [footprint]


## Where pair `k` of `pairs` walking a loop of `n` points starts: evenly spaced round it.
static func loop_start(k: int, pairs: int, n: int) -> int:
	return (k * n) / maxi(pairs, 1)

## How far apart a street beat's points lie.
const BEAT_STEP := 3.0


## The beat a street pair walks on `road`: the long-axis centre line from one end to the other, a point every BEAT_STEP
## (n = max(1, round(length / BEAT_STEP)) legs, n + 1 points), then back without repeating the ends, so the walk is a closed
## loop there and back. {"points": Array[Vector2], "start": the point nearest `at`, ties the lowest index}.
static func beat_of_road(road: Rect2, at: Vector2) -> Dictionary:
	var from := Vector2(road.get_center().x, road.position.y) if road.size.y > road.size.x \
			else Vector2(road.position.x, road.get_center().y)
	var to := Vector2(road.get_center().x, road.end.y) if road.size.y > road.size.x \
			else Vector2(road.end.x, road.get_center().y)
	var n := maxi(1, roundi(from.distance_to(to) / BEAT_STEP))
	var points: Array[Vector2] = []
	for i in n + 1:
		points.append(from.lerp(to, float(i) / n))
	for i in range(n - 1, 0, -1):
		points.append(from.lerp(to, float(i) / n))
	var start := 0
	for i in points.size():
		if points[i].distance_to(at) < points[start].distance_to(at):
			start = i
	return {"points": points, "start": start}


## The street pairs' beats, one {"points", "start", "post"} per pair in post order. Aldermere's posting (Crowd._soldier_posts()):
## the streets are the roads inside the walls, pair k walks street k % streets, `post` the point that formula gives; no
## street, no beats.
func street_beats() -> Array:
	var streets: Array[Rect2] = []
	for road: Rect2 in roads():
		if town().encloses(road):
			streets.append(road)
	var out: Array = []
	if streets.is_empty():
		return out
	var pairs := Crowd.POST_PATROL / 2
	for k in pairs:
		var road := streets[k % streets.size()]
		var along := (float(k / streets.size()) + 0.5) / ceilf(float(pairs) / streets.size())
		var at := Vector2(road.get_center().x, lerpf(road.position.y, road.end.y, along)) if road.size.y > road.size.x \
				else Vector2(lerpf(road.position.x, road.end.x, along), road.get_center().y)
		var beat := beat_of_road(road, at)
		out.append({"points": beat.points, "start": beat.start, "post": at})
	return out

func street_props() -> Array[Dictionary]: return []
func gardens() -> Array[Rect2]: return []
func queue_fans(margin := 0.3) -> Array[PackedVector2Array]: return []
func fields() -> Array[Rect2]: return []
func stalls() -> Array[Rect2]: return []
func stall_steps() -> Array[Vector2]: return []            # as TownLayout.STALL_STEPS, one for each of stalls()
func fountains() -> Array[Rect2]: return []
func wells() -> Array[Rect2]: return []
func taverns() -> Array[Rect2]: return []
func pastures() -> Array[Rect2]: return []
func market_piles() -> Array[Rect2]: return []             # market clutter (Aldermere: TownLayout.MARKET_PILES)
func torches() -> Array[Vector2]: return []                # torch posts; the first four are the market's corners
func ship_at() -> Vector2: return Vector2.INF              # where the moored ship lies (INF = no ship)
## Where captured Halcyon banners hang (Crusade War 2): ground points on a wall's outer face beside the gates, in the order they fill
## (TownDecor shows the first Conquest.TROPHY_SHOW). None by default.
func trophy_spots() -> Array[Vector2]: return []
func ship_last() -> bool: return false                  # true: the ship is added to the decor after every other piece (the capital: no seed moves)
func citadel_origin() -> Vector2: return Vector2.INF       # INF = this city has no Aldermere-style Citadel node
func landmark(name: StringName) -> Rect2: return Rect2()   # empty Rect2 = unknown
## A named point missions read (v0.12): the Citadel's gate, the postern, the Citadel's origin. Vector2.INF = unknown. Missions
## reach it through Places.point(), which fails loudly on a misspelt name.
func place(_name: StringName) -> Vector2: return Vector2.INF
## The main gate's towers (Aldermere: TownLayout.GATE_TOWERS); none modelled by default, so a mission needing them is not hostable.
func gate_towers() -> Array[Rect2]: return []
## Farm buildings (Aldermere: TownLayout.BARNS).
func barns() -> Array[Rect2]: return []
## What this town changes in a mission (v0.12): {"def": {property: value}, "director": {town var: value}}, empty for none
## (MissionBook.in_city() applies it). One file per mission in missions_dir(), `static func overrides() -> Dictionary`; none:
## empty. Aldermere never has any (its consts are the source of truth).
func mission_overrides(mission_id: String) -> Dictionary:
	var path := "%s/%s.gd" % [missions_dir(), mission_id]
	if not ResourceLoader.exists(path):
		return {}
	var script: GDScript = load(path)
	if script == null or not script.has_method("overrides"):
		push_error("CityDef.mission_overrides: %s did not load or has no static overrides()" % path)
		return {}
	return script.call("overrides")
## Where this town's overrides files live (v0.12 R11): src/game/town/cities/<city>_missions.
func missions_dir() -> String: return "res://src/game/town/cities/%s_missions" % id()
## Ground the floor paints, name -> Array[Rect2] (a missing key is no such ground):
##   &"plazas"         flagstone squares, open ground (Aldermere: market, citadel court, fountain plaza);
##   &"yards"          sanded working yards, open ground (the barracks yard);
##   &"gate_plazas"    cobbled queue ground inside each gate, one cart-rut salt and rosette per index;
##   &"building_yards" packed-earth yards round the landmark buildings, already grown to their painted size;
##   &"farm"           farm buildings with tilled ground round them (barns, the mills);
##   &"paved"          cobbled ground beyond town(), treated as inside the walls (the capital's second wall ring);
##   &"crossings"      the bridges over the river, where its banks get no pebbles;
##   &"lawns"          grass inside the walls (the capital's royal garden), meadow tufts on it;
##   &"paths"          gravel paths, each {points: polyline, width}, painted as dirt over the lawns and paving.
func floor_areas() -> Dictionary: return {}
## Decor the city lays out itself (the capital's Keep courtyard): each {kind (Decor.Kind), at, size}, and optionally
## "scale" (its drawing's size times this: the capital's practice dummies, polish 3), carried by TownDecor after every
## other piece, so the others keep their seeds; and the ground each piece closes to walkers (also in blockers()). None
## by default.
func court_decor() -> Array[Dictionary]: return []
func court_blockers() -> Array[Rect2]: return []
## Soldiers drilling: each {at, face}, the last of soldier_posts()' "yard" posts in order; the soldier posted there
## stands still at it, facing `face` (a practice dummy), while it holds its post. None by default.
func drill_spots() -> Array[Dictionary]: return []

## The countryside the floor and decor dress the city with (none by default):
func trails() -> Array: return []                          # meadow trails, polylines of Vector2 (fenced, clearable)
func road_trails() -> Array[Dictionary]: return []         # dirt roads beyond the walls: {points: polyline, width}
func outcrops() -> Array: return []                        # rocky outcrops: [centre, radius]
## Each gate plaza's paved rosette, by gate plaza index (drawn only where that plaza holds it): {at, radius, along_y
## (its cart ruts run north-south), across (the line the ruts run along: x when along_y, else y)}.
func rosettes() -> Array[Dictionary]: return []
func boats() -> Array[Vector2]: return []                  # rowing boats on the water
func scarecrows() -> Array[Vector2]: return []             # on the fields' tilled edges
func signposts() -> Array[Vector2]: return []              # by the roads beyond the walls
func carts() -> Array[Vector2]: return []                  # by the farms


## Ground the forest ring leaves open (TownFloor and TownDecor): by default each road reaching beyond town(), 0.8
## either side of it across its length (1.5 from its centre line at Aldermere's 1.4-wide roads).
func forest_gaps() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var t := town()
	for r: Rect2 in roads():
		if t.encloses(r):
			continue
		out.append(r.grow_individual(0.0, FOREST_GAP, 0.0, FOREST_GAP) if r.size.x > r.size.y
			else r.grow_individual(FOREST_GAP, 0.0, FOREST_GAP, 0.0))
	return out


## The country drawn past the map's edge on every side, this many ground units deep (polish 3): TownFloor paints it
## (distant meadow and woods, the water and roads that leave the map carried on through it) and the forest layer
## stands its trees (TownDecor.border_trees()); the camera keeps the view on it (Mission.clamp_view()). Drawing only:
## no walk grid, structure, decor node or random draw. 0 by default: the floor's own FILL_MARGIN only.
func border() -> float: return 0.0


## The whole drawn ground (TownFloor.drawn_area()): what the camera may show. A pocket that paints its own country past the map may say more.
func drawn() -> Rect2: return map().grow(maxf(TownFloor.FILL_MARGIN, border()))


## The floor's meadow shrubs over the house blocks (TownFloor.shrub_spots()): the share of their grid's points that
## get one (Aldermere's TownFloor.SHRUB_CHANCE by default), and ground where none grows (none by default). The capital
## thins them and keeps them out of its pocket gardens and market corners (polish 3).
func shrub_chance() -> float: return TownFloor.SHRUB_CHANCE
func shrub_clear() -> Array[Rect2]: return []


## Ground where no tree stands at all, forest or meadow (TownDecor): none by default. The capital keeps its aqueduct's
## arches clear (polish 2).
func tree_clear() -> Array[Rect2]: return []


## How far past a road's sides the forest stays back (forest_gaps()).
const FOREST_GAP := 0.8
