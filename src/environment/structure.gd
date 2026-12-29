class_name Structure
extends Node2D
## Destructible iso building/prop drawn as a lit pixel box. Faces pick up light from the LightField
## on the side facing each light. Damage scorches and cracks it; destruction collapses it into
## rubble with dust and debris, reacting to the damage type (blast, beam cut, gravity).

## Emitted once, when the building is destroyed by any cause.
signal broken(s: Structure)
## Damage landed and it still stands (v0.04 P1: fire catches from fire-kind hits).
signal hit(s: Structure, amount: float, kind: StringName)
## It went idle (see idle), for EnvironmentField to check its light from then on.
signal idled(s: Structure)
## Rebuilt from its rubble (restore(); v0.05's engineers).
signal restored(s: Structure)

enum Kind {
	TOWER, BLOCK, WALL, CRATES, KEEP, CASTLE_WALL, HOUSE, TORCH,
	TEMPLE, BARRACKS, MARKET_STALL, GATE, BRIDGE, FARM_FIELD, TREE, FOUNTAIN,
	SHRINE,
}

const RUBBLE_H := 5.0
const COLLAPSE_TIME := 0.8
const COL_CHAR := Color("141112")
const COL_WINDOW := [Color("ffcf7a"), Color("9fe8ff"), Color("ffb060")]
const COL_WINDOW_OFF := Color("1b1f28")
const COL_MOLTEN := Color("ffb040")
const COL_GOLD := Color("d8b23a")
const COL_BEAM := Color("3a2a1e")
## Street lamps and torches: warm wood on a grey stone foot, as the reference's.
const COL_POST := Color("6b4428")
const COL_POST_LIT := Color("94643a")
const COL_STONE_FOOT := Color("8e8a82")
const COL_FLAME := [Color("fff0b0"), Color("ffb040"), Color("ff6a1a")]
## A torch's flame in its iron holder, six frames side by side (tools/dev/landmarks draws it): a frame's size, where its flame's foot lies,
## and how much of it is flame (a torch without a holder of its own shows that part only).
const WALL_TORCH := preload("res://assets/pixellab/wall_torch.png")
## The same as it burns at noon, low; and the fire in a street torch's bowl, high and low (tools/dev/fx_sheets/low_torch.py).
const WALL_TORCH_LOW := preload("res://assets/pixellab/wall_torch_low.png")
const BOWL_FLAME := preload("res://assets/pixellab/bowl_flame.png")
const BOWL_FLAME_SIZE := Vector2(13, 20)
const WALL_TORCH_SIZE := Vector2(15, 24)
const WALL_TORCH_FOOT := Vector2(7, 14)
const COL_IRON_CUP := Color("3a3230")
## A street lamp's post height, px (the reference's lamps stand about twice a person's height).
const LAMP_H := 34.0
const TORCH_LIGHT := Color(1.0, 0.55, 0.22)
## The wayside shrine (v0.10 M3, Broken Lanterns). Its health is a stone post's: sturdier than a torch, under a house,
## and every Ruin power in the night's pool breaks it in one blow. COL_NICHE is its lantern niche's dark.
const SHRINE_HP := 40.0
const COL_NICHE := Color("1a1410")
## Seconds a dropped banner takes to fall and fade.
const BANNER_FALL_TIME := 1.0
## The shake jitter is re-rolled this many times a second instead of every frame. A 1-2 px pixel-art shudder
## reads the same. It moves the node, so a shaking building never repaints for it.
const SHAKE_HZ := 15.0
## How often a quiet building re-checks its light bucket, the way DummyEnemy.LIGHT_HZ throttles units. An
## animating building (shaking, collapsing, molten) always keeps its signature current every frame regardless
## (see _process), so this only trims the ~142-structure cost while nothing is happening to them.
const LIGHT_HZ := 20.0
## A fountain's water moves in steps this often.
const FOUNTAIN_HZ := 12.0
## A torch's flame and a lamp's glow flicker in steps this often.
const TORCH_FLICKER_HZ := 12.0
## A lit lantern's glass steps this often (draw_lamp_glass(), lamp_glass_step()).
const LAMP_GLASS_HZ := 6.0
## Kinds with lit windows; the fantasy ones get framed windows (houses) or arrow slits (keeps).
const WINDOWED := [Kind.TOWER, Kind.BLOCK, Kind.KEEP, Kind.HOUSE, Kind.TEMPLE, Kind.BARRACKS]
const FANTASY_WINDOWS := [Kind.KEEP, Kind.HOUSE, Kind.TEMPLE, Kind.BARRACKS]
## Drawn by the art classes (src/environment/art) while they stand; the rest keep the plain lit box.
const ART_KINDS := [Kind.HOUSE, Kind.KEEP, Kind.CASTLE_WALL, Kind.GATE, Kind.TEMPLE, Kind.BARRACKS,
	Kind.MARKET_STALL, Kind.BRIDGE, Kind.FARM_FIELD, Kind.TREE, Kind.FOUNTAIN]
## Lights the art's unlit geometry (see ArtKit); the rest of a structure's drawing passes through it untouched.
const ART_SHADER := preload("res://src/environment/art/structure_art.gdshader")
## Units walk over these while they stand.
const WALKABLE := [Kind.GATE, Kind.BRIDGE, Kind.FARM_FIELD]
## Flat things people walk on. They are drawn under every person whatever their sort key says: a bridge sorts
## by its far corner, and drew over everyone crossing it.
const FLAT := [Kind.BRIDGE, Kind.FARM_FIELD]
## Nothing to crack on these.
const NO_CRACKS := [Kind.FARM_FIELD, Kind.TREE]
## A building cracks below this share of its health (a sprite field shows its damaged still).
const CRACK_AT := 0.65
## Light buckets the redraw signature quantizes to. Faces are always shaded from the exact sampled
## light; these only decide how far the light has to move before a building rebuilds its drawing.
const SIG_COLOR_STEPS := 48.0
const SIG_DIR_STEPS := 8.0
## The cracks drawn up a damaged building's walls.
const COL_CRACK := Color(0.05, 0.04, 0.05, 0.9)
## Scratch buffers for _quad() and _fan(); canvas drawing is single-threaded, so one shared set is enough.
## The contact shadow (a footprint nudged back). True in the CURRENT town look; the DAY and NIGHT looks (Town.look) turn
## it off, because TownShadows casts the shadow instead. Set by Town.build() before any structure is added.
static var cast_shadows := true
## Whether a torch or lamp throws its warm pool on the ground (_glow) and a flame its halo. True in CURRENT and NIGHT; the
## DAY look turns it off (round 4: nobody lights a lamp by day). Set by Town.build() before any structure is added.
static var lamp_glow := true
## NIGHT (round 10): buildings take the lamps' light without its flicker, which blinked on their roofs.
static var steady_light := false
static var _no_uv := PackedVector2Array()
const SHADOW := Color(0, 0, 0, 0.25)
static var _quad_cols := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
static var _tri := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _tri_cols := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE])

var kind := Kind.BLOCK
var footprint := Rect2()
var max_height := 60.0
var height := 60.0
var max_hp := 100.0
var hp := 100.0
var destroyed := false
var scorch := 0.0
var lights: LightField
## Overhead layer for debris/sparks, and the back layer for dust and smoke. Null in headless tests.
var fx_parent: Node
var fx_back: Node
var rng := RandomNumberGenerator.new()
## Game role for rules and scoring (&"house", &"citadel", ...); empty in the sandbox.
var role := &""
## Units walk over it while it stands (gates, the bridge, fields).
var walkable := false
## Art plan from setup(): pure data hashed from the seed (ArtKit.plan_for), empty for kinds without art.
var art := {}
## The last art drawing and what it was drawn for (_art_key_now()); replayed until its geometry changes.
var _art_cache: Array = []
var _art_key := 0
## Picks a variant of the kind's art: &"keep" (the Citadel keep's flag), &"gate" (the Citadel's gateway),
## &"tavern" and &"smithy" (houses), &"lamp" (a street lamp instead of a torch).
var art_tag := &""
## Sprite set from setup() (SpriteArt.set_for, the PixelLab proof): when it has one, the building is drawn from it by
## its SpriteViews instead of its procedural art. Only the drawing changes; its state and rng stream never do.
var sprite := {}
## Its sprite's views: the building; its ruins, under it while it falls and after; a top a laser sliced off; the keep's
## banners while they fall (drop_banner()).
var _sprite_view: SpriteView
var _ruins_view: SpriteView
var _top_view: SpriteView
var _flag_view: SpriteView
## The last light handed to the views [light, ambient, world tint], for views made after it (the ruins, a top).
var _sprite_light := [Color.BLACK, 1.0, Color.WHITE, Vector2.ZERO]
## Optional owner of this building's health: func(s: Structure, amount: float, source: Vector2, kind: StringName).
## When set, damage() hands every hit to it instead of lowering hp (the Citadel's damage budget).
var damage_filter := Callable()
## Walls that Hold (higher Awakens §5): every blow costs this many times its amount (EnvironmentField hands it over). A building
## whose health someone else owns (damage_filter) keeps its own rules. Exactly 1.0 without the gift.
var damage_scale := 1.0

var _collapse := -1.0
var _collapse_from := 0.0
## What damage kind brought it down (empty while it stands).
var destroy_kind := &""
var _shake := 0.0
var _time := 0.0
var _windows: Array = []
var _cracks: Array[PackedVector2Array] = []
var _rubble: Array = []
## A pile of law rubble's procedural heap (LawRubble.heap_parts()), built on its first drawing; empty for anything else.
var _heap: Array = []
var _top_piece := {}
var _molten := 0.0
var _burning := false
var _s: Array[Vector2] = []
var _emitters: Array[PixelParticles] = []
## The flames among them (untyped: one may be freed).
var _flames: Array = []
## LightField id for torches (0 = none).
var light_id := 0
## Ice coating 0..1 from frost effects.
var frost := 0.0
var _glow: QuadFx
var _banner: Node2D
## A wall torch's flame, on its own node so the wall piece under it stays cached.
var _flame: Node2D
var _flame_step := -1
## A mill's turning sails or wheel, on its own node so the building stays cached.
var _spin: Node2D
var _spin_step := -1
## EnvironmentField.near()'s last query that returned this structure (it counts each structure once without
## searching what it already found).
var near_query := -1
## Last drawn light state; redraw only when it changes or something animates.
var _drawn_sig := -1
## One-shot "redraw once" flag: set it when something changed the drawing (a hit, a crack, a collapse start).
## A state that animates every frame belongs in `_process`'s `animating` expression instead — this is cleared
## after the next redraw.
var _dirty := true
## Seconds since drop_banner() (-1 = the banner still hangs).
var _banner_fall := -1.0
## What a settled sprite building showed when _sync_sprite() last ran (_sprite_settled()); &"" while it changes.
var _synced_state := &""
var _synced_mod := Color.WHITE
var _synced_fallen := false
## Which SHAKE_HZ step the current jitter belongs to (-1 = not shaking).
var _shake_step := -1
## Last drawn banner state, the same idea as _drawn_sig for the keep's banner.
var _banner_sig := -1
## Last drawn flicker step of a torch's or lamp's flame.
var _torch_step := -1
## What the camera shows (world px, grown by a margin), set every frame by the Battlefield. Empty (headless tests,
## the sandbox before its first frame) counts every structure as seen.
static var view := Rect2()
## The wind on the art's moving parts (structure_art.gdshader): 1 in play, 0 for still captures.
static var wind := 1.0
## A structure whose screen box (_view_box) is off screen updates every OFFSCREEN_EVERY frames with the time it
## skipped, and draws nothing until it is seen again (_unseen): most of the town is off screen at play zoom.
const OFFSCREEN_EVERY := 4
const BenchProf := preload("res://src/core/bench_prof.gd")

const VIEW_BOX_MARGIN := 64.0
var _view_box := Rect2()
var _offscreen_delta := 0.0
var _unseen := false
## Off screen with nothing going on, a structure stops processing altogether; EnvironmentField wakes it when it
## comes into view, and anything that happens to it (a hit, a fire, a falling banner) wakes it at once.
var asleep := false
## Its function ruined by Blight (v0.05): a well that gives no water, a bell that cannot ring, a jammed gate, a
## sunk dock, a cathedral that holds no rite. It still stands, rotted grey-green (set_blighted()).
var blighted := false
const BLIGHT_TINT := Color(0.66, 0.78, 0.6)
## Taken away whole, its node kept hidden for whatever still holds it (EnvironmentField.remove()'s keep_node: Eminent
## Domain clearing a street): it is out of the town for good, so restore() does nothing.
var taken := false
## Asleep while in view (_can_idle()): nothing on it moves, so only its light can change what it draws, and
## EnvironmentField checks that LIGHT_HZ times a second (idle_check()) instead of the structure processing every
## frame. A town centre shows ~250 buildings; per-frame processing of them all cost ~3 ms.
var idle := false
## Kinds whose drawing steps with time (a torch's flicker, a tower's blink): never idle.
const NEVER_IDLE := [Kind.TORCH, Kind.TOWER, Kind.BLOCK]
## Where the node stands when still: its front corner. A shudder moves the node off it (_process), so the art and
## effects are placed from here.
var _base := Vector2.ZERO
## Seconds until the next quiet-frame light check (staggered per-instance so all ~142 do not land on one frame).
var _light_in := 0.0


## ChatGPT sets of the capital that are props or open structures, not buildings: when they fall they leave walkable
## rubble as always (soldier jobs, decision 4: only buildings leave a blocked ruin). The one place the exclusion lives.
const NOT_BUILDINGS := [&"gpt_handcart", &"gpt_wagon", &"gpt_noticeboard", &"gpt_tiltbarrier", &"gpt_beehives",
	&"gpt_pens", &"gpt_gallows", &"gpt_crierstage", &"gpt_grandstand", &"gpt_playstage", &"gpt_pavilion",
	&"gpt_latrine", &"gpt_lumberyard", &"gpt_masonyard", &"gpt_crane", &"gpt_dovecote", &"gpt_graveyard"]
## Whether its fallen body stays a blocked ruin (leaves_ruin()), computed once in setup().
var _ruin_blocks := false

## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md section 6): what a dwelling or shelter shows of who is
## inside, set by HouseLife each step in the DAY and NIGHT looks only. The defaults mean "as today": CURRENT never sets them, so it
## draws exactly as before. Windows lit, by slot (-1: today's windows).
var house_lit := -1
## Its window slot count (the sprite's slotted glow mask, or the procedural windows); 0 until one is known.
var house_slots := 0
## 0-1: how far its windows are darkened by fear (spec 5.6).
var house_fear := 0.0
## The phase 0-1 of a shadow crossing a lit window (a full house); -1 is off.
var house_shadow := -1.0
## The full cathedral's extra window glow (spec 5.3).
var house_boost := 0.0
## Frightened people sheltering inside: the windows flicker faster (spec 5.1).
var house_fast := false
## Its door: 0 shut, 1 ajar (a dead family), 2 wide open (a fled family), 3 opening now (someone going in or out).
var house_door := 0
## The DAY look's faint windows (HouseLife.DAY_WINDOW of their night strength).
var house_day := false


## A building (a house, the temple, a barracks, a farm barn or mill; not a gate, wall, tower, stall, tree, bridge or
## Citadel piece, nor a capital prop in NOT_BUILDINGS): when it falls its ground stays closed to walkers.
func leaves_ruin() -> bool:
	return _ruin_blocks


func setup(rect: Rect2, h: float, k: Kind, seed_value: int, role_value := &"", tag_value := &"") -> Structure:
	role = role_value
	art_tag = tag_value
	footprint = rect
	max_height = h
	height = h
	kind = k
	rng.seed = seed_value
	max_hp = {Kind.TOWER: 160.0, Kind.BLOCK: 110.0, Kind.WALL: 60.0, Kind.CRATES: 30.0,
		Kind.KEEP: 180.0, Kind.CASTLE_WALL: 90.0, Kind.HOUSE: 50.0, Kind.TORCH: 10.0,
		Kind.TEMPLE: 200.0, Kind.BARRACKS: 150.0, Kind.MARKET_STALL: 25.0, Kind.GATE: 120.0,
		Kind.BRIDGE: 140.0, Kind.FARM_FIELD: 20.0, Kind.TREE: 30.0, Kind.FOUNTAIN: 80.0, Kind.SHRINE: SHRINE_HP}[k]
	walkable = k in WALKABLE
	var flat := k in FLAT
	# A ChatGPT plot (the capital's, role CapitalPlots.ROLE) takes its building type's health, and whether people walk
	# over it and it lies flat (BuildingTypes). Aldermere has none.
	if role == CapitalPlots.ROLE:
		var type := BuildingTypes.info(tag_value)
		if not type.is_empty():
			max_hp = type.hp
			walkable = type.walkable
			flat = type.flat
	_ruin_blocks = k in [Kind.HOUSE, Kind.TEMPLE, Kind.BARRACKS] and not walkable and role != &"citadel" \
		and not (role == CapitalPlots.ROLE and tag_value in NOT_BUILDINGS)
	hp = max_hp
	z_index = -1 if flat else 0
	var g0 := rect.position
	var g2 := rect.end
	var front := Iso.ground_to_screen(g2)
	position = front
	_base = front
	_s = [Iso.ground_to_screen(g0) - front, Iso.ground_to_screen(Vector2(g2.x, g0.y)) - front,
		Vector2.ZERO, Iso.ground_to_screen(Vector2(g0.x, g2.y)) - front]
	# Everything it can draw on screen: the footprint's diamond raised by its height, with room for roofs, spires,
	# sails, banners, flames and its shadow.
	var x0 := (g0.x - g2.y) * 32.0
	var x1 := (g2.x - g0.y) * 32.0
	var y0 := (g0.x + g0.y) * 16.0 - h
	var y1 := (g2.x + g2.y) * 16.0
	_view_box = Rect2(x0, y0, x1 - x0, y1 - y0).grow(VIEW_BOX_MARGIN)
	if k in WINDOWED:
		_build_windows()
	# After the windows: the plan hashes the seed and must never draw from the rng stream they just used.
	art = ArtKit.plan_for(self)
	sprite = SpriteArt.set_for(self)
	_grow_view_box_for_sprite()
	return self


func _ready() -> void:
	_light_in = float(get_instance_id() % 16) / (LIGHT_HZ * 16.0)
	if kind == Kind.KEEP:
		# The waving banners redraw on their own small node so the keep itself can stay cached.
		_banner = Node2D.new()
		_banner.draw.connect(_draw_banner)
		add_child(_banner)
	_sync_spin()
	if not _flame_tips().is_empty():
		_flame = Node2D.new()
		_flame.draw.connect(_draw_flame)
		add_child(_flame)
		# A warm halo round each flame, lighting the stone and timber near it as the reference's torches do. A street
		# torch or lamp has its own pool of light (_glow) already.
		for tip in _flame_tips() if kind != Kind.TORCH and lamp_glow else []:
			var halo := QuadFx.new().setup(FxParts.SH_LIGHT, Vector2(44, 30))
			halo.set_param("color", TORCH_LIGHT)
			halo.set_param("falloff", 1.8)
			halo.set_param("intensity", 0.35)
			halo.set_param("flicker", 1.0)
			halo.run_on_shader_clock()
			halo.position = tip + Vector2(0, -4)
			_flame.add_child(halo)
	if kind == Kind.TORCH and lamp_glow:
		# Warm pool of light on the ground around the torch; sits above the dim layer so it glows at night.
		_glow = QuadFx.new().setup(FxParts.SH_LIGHT, Vector2(90, 45))
		_glow.set_param("color", TORCH_LIGHT)
		_glow.set_param("falloff", 1.6)
		_glow.set_param("intensity", 0.55)
		_glow.set_param("flicker", 1.0)
		_glow.run_on_shader_clock()
		_glow.z_as_relative = false
		_glow.z_index = -4
		add_child(_glow)
	if not sprite.is_empty():
		_sync_sprite()


func contains(g: Vector2, margin := 0.0) -> bool:
	return footprint.grow(margin).has_point(g)


func center() -> Vector2:
	return footprint.get_center()


func distance_to(g: Vector2) -> float:
	var c := g.clamp(footprint.position, footprint.end)
	return c.distance_to(g)


## `exact` true: `amount` is a sum already worked out against this building's health (Magnify, a crack), so damage_scale leaves it.
func damage(amount: float, source: Vector2, damage_kind: StringName, exact := false) -> void:
	if destroyed:
		return
	wake()
	if damage_filter.is_valid():
		# Someone else (the Citadel) owns this building's health and decides when it falls.
		damage_filter.call(self, amount, source, damage_kind)
		return
	hp -= amount if exact else amount * damage_scale
	mark_hit(amount / max_hp, damage_kind)
	if hp <= 0.0:
		destroy(source, damage_kind)
		return
	hit.emit(self, amount, damage_kind)
	if hp < max_hp * CRACK_AT:
		crack()
	for w in _windows:
		if rng.randf() < 0.3:
			w[3] = false
	if (damage_kind == &"nova" or damage_kind == &"orbital") and hp < max_hp * 0.7 and not _burning:
		_burning = true
		_spawn_fire(Vector2(0, -height), 3.5)


## Hit reaction without health: scorch (or frost, for ice) by `share` of the building, and a shake.
func mark_hit(share: float, damage_kind: StringName) -> void:
	if destroyed:
		return
	wake()
	_dirty = true
	if damage_kind == &"ice":
		frost = minf(frost + share * 3.0, 1.0)
	elif damage_kind != &"water":  # water soaks the walls (Door to the Deep); it leaves no char
		scorch = minf(scorch + share * 0.9, 1.0)
	_shake = maxf(_shake, 2.5)


## Cracks up the visible walls (once).
func crack() -> void:
	wake()
	if destroyed or not _cracks.is_empty() or kind in NO_CRACKS:
		return
	_build_cracks()
	_dirty = true


func shake(amount: float) -> void:
	wake()
	if not destroyed:
		_shake = maxf(_shake, amount)


## Fire and smoke on the building for `seconds`; `offset` is in px from its front corner (its position).
func ignite(offset: Vector2, seconds: float) -> void:
	wake()
	_spawn_fire(offset, seconds)


func dust_burst(amount: float) -> void:
	wake()
	_spawn_dust(amount)


## The banner comes loose and slides down the wall, fading (the Citadel at 20%).
func drop_banner() -> void:
	wake()
	if (is_instance_valid(_banner) or sprite.get("stills", {}).has(&"intact_fallen")) and _banner_fall < 0.0:
		_banner_fall = 0.0


func destroy(source: Vector2, damage_kind: StringName) -> void:
	if destroyed:
		return
	wake()
	destroyed = true
	_dirty = true
	hp = 0.0
	destroy_kind = damage_kind
	if damage_kind != &"ice":
		scorch = maxf(scorch, 0.6)
	for w in _windows:
		w[3] = false
	if light_id != 0 and lights != null:
		lights.remove(light_id)
		light_id = 0
	if is_instance_valid(_glow):
		_glow.queue_free()
	_fall_apart(source, damage_kind)
	broken.emit(self)


## Blighted or clean again (a jammed gate frees itself): the flag the town's responses read, and the rot's tint.
func set_blighted(on: bool) -> void:
	blighted = on
	self_modulate = BLIGHT_TINT if on else Color.WHITE
	wake()
	_dirty = true


## Engineers at work (v0.05): health back by `amount`, up to full. The scorch and frost fade with the damage, and the
## cracks close once it is past the point they opened at. A building whose health someone else owns (a Citadel part)
## is mended through its owner instead (Citadel.repair()).
func repair(amount: float) -> void:
	if destroyed or amount <= 0.0 or hp >= max_hp or damage_filter.is_valid():
		return
	hp = minf(hp + amount, max_hp)
	ease_marks(1.0 - hp / max_hp, 0.35)


## The marks of damage eased to `level` (0: none, 1: as bad as they get): scorch and frost no worse than it, and the
## cracks gone once it is at or under `crack_level`.
func ease_marks(level: float, crack_level: float) -> void:
	if destroyed:
		return
	wake()
	scorch = minf(scorch, level)
	frost = minf(frost, level)
	if level <= crack_level:
		_cracks.clear()
	_dirty = true


## Rebuilt as it was before it fell (v0.05's engineers rebuild the gates and the bridge): standing, at full health and
## height, unmarked, its rubble gone. EnvironmentField relays restored, and the walk grid closes or opens its ground
## again. Not for torches: their light is gone with them, nor for one taken away (taken).
func restore() -> void:
	if not destroyed or taken:
		return
	wake()
	destroyed = false
	hp = max_hp
	height = max_height
	destroy_kind = &""
	scorch = 0.0
	frost = 0.0
	_collapse = -1.0
	_top_piece = {}
	_molten = 0.0
	_shake = 0.0
	_burning = false
	_rubble.clear()
	_cracks.clear()
	_dirty = true
	restored.emit(self)


## Re-read the sprite set (SpriteArt turned on or off, ArtToggle) and redraw either way.
func refresh_sprite() -> void:
	sprite = SpriteArt.set_for(self)
	_grow_view_box_for_sprite()
	for v in [_sprite_view, _ruins_view, _top_view, _flag_view]:
		if is_instance_valid(v):
			v.queue_free()
	_sprite_view = null
	_ruins_view = null
	_top_view = null
	_flag_view = null
	_sync_spin()
	wake()
	_dirty = true
	queue_redraw()


## What a sprite building shows now: &"intact", &"damaged" (cracked), &"falling" (collapsing), &"cut" (a laser's stump;
## only a laser leaves a building destroyed without a collapse) or &"ruins"; &"" without a sprite. A field never cracks
## nor collapses: it shows damaged (trampled, scorched) below the health a building cracks at, and its ruins at once
## when it burns flat (_fall_apart()).
func sprite_state() -> StringName:
	if sprite.is_empty():
		return &""
	if destroyed:
		if kind == Kind.FARM_FIELD:
			return &"ruins"
		if _collapse < 0.0:
			return &"cut"
		return &"falling" if _collapse < 1.0 else &"ruins"
	if kind == Kind.FARM_FIELD:
		return &"damaged" if hp < max_hp * CRACK_AT else &"intact"
	return &"intact" if _cracks.is_empty() else &"damaged"


## Its view box takes in the whole sprite: a spire or a chimney can rise above the procedural box. A strip piece takes in
## only its own stretch of the strip.
func _grow_view_box_for_sprite() -> void:
	if sprite.is_empty():
		return
	var size: Vector2 = sprite.size
	var at: Vector2 = sprite.anchor
	var region: Rect2 = sprite.get("region", Rect2())
	if region.has_area():
		size = region.size
		at -= region.position
	# A set drawn at another size (law rubble) takes the box it is drawn in.
	var fit := float(sprite.get("fit", 1.0))
	size *= fit
	at *= fit
	var x0 := _base.x - (size.x - at.x if sprite.mirror else at.x)
	_view_box = _view_box.merge(Rect2(Vector2(x0, _base.y - at.y), size).grow(VIEW_BOX_MARGIN))


## Points the views at what the building shows now (sprite_state()): standing, damaged, sinking into the ground (gravity
## squeezes it inward as it goes) over its ruins, sliced by a laser with the top sliding off, or its ruins. Setters
## that change nothing redraw nothing, so this can run every processed frame; a settled building skips it
## (_sprite_settled()).
func _sync_sprite() -> void:
	var state := sprite_state()
	if not is_instance_valid(_sprite_view):
		_sprite_view = _new_view()
	# A set's generated collapse ends on its ruins, so it needs none under it; gravity's inward pull keeps the
	# engine's squeeze.
	var played := state == &"falling" and sprite.collapse != null and destroy_kind != &"gravity" \
		and SpriteArt.generated_collapse()
	var ruins := (state == &"falling" and not played) or state == &"ruins"
	if ruins and not is_instance_valid(_ruins_view):
		_ruins_view = _new_view()
		move_child(_ruins_view, _sprite_view.get_index())
		_ruins_view.show_still(&"ruins")
	elif not ruins and is_instance_valid(_ruins_view):
		_ruins_view.queue_free()
		_ruins_view = null
	if is_instance_valid(_ruins_view):
		# It fades in under a collapse; a field burnt flat has none and shows them at once.
		var shown := 1.0 if _collapse < 0.0 else clampf(_collapse * 3.0, 0.0, 1.0)
		_ruins_view.set_color(Color(self_modulate, shown))
	var m := -1.0 if sprite.mirror else 1.0
	_sprite_view.visible = state != &"ruins"
	var lit_post := kind == Kind.TORCH and state != &"ruins" and TownLook.active == Town.Look.NIGHT and String(sprite.get("name", "")).begins_with("street_lamp")
	_sprite_view.set_color(self_modulate * CleanAir.lamp_post() if lit_post else self_modulate)
	# The keep's banners came down (the Citadel at 20%): it stands bannerless from then on, and while they fall they
	# slide down its walls and fade, as the procedural banner does.
	var fallen: bool = _banner_fall >= 0.0 and sprite.stills.has(&"intact_fallen")
	var falling := fallen and _banner_fall < BANNER_FALL_TIME and (state == &"intact" or state == &"damaged")
	if falling and not is_instance_valid(_flag_view):
		_flag_view = _new_view()
	elif not falling and is_instance_valid(_flag_view):
		_flag_view.queue_free()
		_flag_view = null
	if is_instance_valid(_flag_view):
		_flag_view.show_still(StringName("banners_" + state))
		_flag_view.scale = Vector2(m, 1.0)
		_flag_view.position = Vector2(0.0, roundf(90.0 * _banner_fall * _banner_fall))
		_flag_view.set_color(Color(self_modulate, clampf(1.0 - _banner_fall / BANNER_FALL_TIME, 0.0, 1.0)))
	match state:
		&"intact", &"damaged" when fallen:
			_sprite_view.show_still(StringName(state + "_fallen"))
			_sprite_view.position = Vector2.ZERO
			_sprite_view.scale = Vector2(m, 1.0)
			_sprite_view.set_cut(SpriteView.KEEP_ALL, 0.0)
		&"intact":
			# The view's shader steps its idle strip from the shared clock (SpriteView.play_idle()): the structure sleeps.
			_sprite_view.play_idle(_time)
			_sprite_view.position = Vector2.ZERO
			_sprite_view.scale = Vector2(m, 1.0)
			_sprite_view.set_cut(SpriteView.KEEP_ALL, 0.0)
		&"damaged":
			_sprite_view.show_still(state)
			_sprite_view.position = Vector2.ZERO
			_sprite_view.scale = Vector2(m, 1.0)
			_sprite_view.set_cut(SpriteView.KEEP_ALL, 0.0)
		&"falling" when played:
			_sprite_view.show_still(&"collapse", int(_collapse * float(sprite.collapse_frames)))
			_sprite_view.position = Vector2.ZERO
			_sprite_view.scale = Vector2(m, 1.0)
			_sprite_view.set_cut(SpriteView.KEEP_ALL, 0.0)
		&"falling":
			var k := _collapse * _collapse
			var at: Vector2 = sprite.anchor
			var sink := roundf(k * at.y)
			var squeeze := 1.0 - 0.35 * k if destroy_kind == &"gravity" else 1.0
			_sprite_view.show_still(&"damaged")
			_sprite_view.position = Vector2(0.0, sink)
			_sprite_view.scale = Vector2(m * squeeze, 1.0)
			_sprite_view.set_cut(SpriteView.KEEP_ABOVE, sink)
		&"cut":
			_sprite_view.show_still(&"damaged")
			_sprite_view.position = Vector2.ZERO
			_sprite_view.scale = Vector2(m, 1.0)
			_sprite_view.set_cut(SpriteView.KEEP_BELOW, height, _molten)
	var top := state == &"cut" and not _top_piece.is_empty()
	if top and not is_instance_valid(_top_view):
		_top_view = _new_view()
		_top_view.show_still(&"damaged")
		_top_view.set_cut(SpriteView.KEEP_ABOVE, float(_top_piece.h0))
	elif not top and is_instance_valid(_top_view):
		_top_view.queue_free()
		_top_view = null
	if is_instance_valid(_top_view):
		_top_view.position = ((_top_piece.off as Vector2) + Vector2(0.0, float(_top_piece.fall))).round()
		var gone := clampf(float(_top_piece.fall) / (float(_top_piece.h0) + 4.0), 0.0, 1.0)
		_top_view.set_color(Color(self_modulate, 1.0 - gone))


## True when _sync_sprite() would hand its views exactly what they already show: the building is quiet (nothing
## falling, sliding off or cooling), has no banners mid-fall, and shows the state, tint and banners it showed at the
## last sync. Walls and towers on screen process every frame, and syncing each of them anyway cost ~5 us a frame apiece
## (~0.25 ms a frame, -4 fps in the mission bench). An animated set's idle frames are no change here: its shader steps
## them itself (SpriteView.play_idle()).
func _sprite_settled() -> bool:
	if not is_instance_valid(_sprite_view) or not _quiet() \
			or (_banner_fall >= 0.0 and _banner_fall < BANNER_FALL_TIME):
		_synced_state = &""
		return false
	var state := sprite_state()
	var fallen := _banner_fall >= 0.0
	if state == _synced_state and self_modulate == _synced_mod and fallen == _synced_fallen:
		return true
	_synced_state = state
	_synced_mod = self_modulate
	_synced_fallen = fallen
	return false


## A sprite building's ground shadow: its footprint's, or, when the sprite covers less than its plot (the cathedral),
## the building's own footprint from the manifest, centred on the plot (mirrored sprites swap its sides).
func _sprite_shadow() -> PackedVector2Array:
	var own: Vector2 = sprite.get("shadow", Vector2.ZERO)
	if own == Vector2.ZERO:
		return _shadow()
	if sprite.mirror:
		own = Vector2(own.y, own.x)
	var c := footprint.get_center()
	var g0 := c - own * 0.5
	var g2 := c + own * 0.5
	var lean := Vector2(6, -3)
	return PackedVector2Array([Iso.ground_to_screen(g0) - _base,
		Iso.ground_to_screen(Vector2(g2.x, g0.y)) - _base + lean, Iso.ground_to_screen(g2) - _base + lean,
		Iso.ground_to_screen(Vector2(g0.x, g2.y)) - _base])


func _new_view() -> SpriteView:
	var v := SpriteView.new().setup(sprite, _s[3], _s[1])
	v.set_light(_sprite_light[0], _sprite_light[1], scorch, frost, _sprite_light[2], _sprite_light[3])
	add_child(v)
	# Kept flames (a wall torch, the barracks' forge: SpriteArt keep_flames) burn over the sprite, not behind it.
	if is_instance_valid(_flame):
		move_child(_flame, -1)
	return v


## The views that draw it now: the building, its ruins, a cut top, a flag.
func sprite_views() -> Array[SpriteView]:
	var out: Array[SpriteView] = []
	for v in [_sprite_view, _ruins_view, _top_view, _flag_view]:
		if is_instance_valid(v):
			out.append(v)
	return out


## A sprite building's own drawing: its ground shadow while it stands, and the light handed to its views (they draw
## the sprite; see _sync_sprite()).
func _draw_sprite_frame(light: Color, dir := Vector2.ZERO) -> void:
	# Fields lie flat and cast none, as the procedural ones.
	if not destroyed and kind != Kind.FARM_FIELD and cast_shadows:
		_quad(_sprite_shadow(), SHADOW)
	var amb := lights.ambient if lights else 1.0
	var t := lights.tint if lights else Color.WHITE
	_sprite_light = [light, amb, t, dir]
	for v in [_sprite_view, _ruins_view, _top_view, _flag_view]:
		if is_instance_valid(v):
			v.set_light(light, amb, scorch, frost, t, dir)


## How the building comes down: a laser slices the top off; anything else collapses into rubble with debris,
## dust and, for hot damage, fire.
func _fall_apart(source: Vector2, damage_kind: StringName) -> void:
	if kind == Kind.FARM_FIELD:
		# Crops burn flat (or freeze, or drown): no rubble, just a ruined field.
		if damage_kind == &"ice":
			frost = 1.0
		elif damage_kind != &"water":
			scorch = 1.0
			_spawn_fire(Vector2.ZERO, 2.5)
		_spawn_dust(0.4)
		return
	_build_rubble()
	# A ChatGPT orchard (role CapitalPlots.ROLE) is a set with its own ruins: it sinks into them as a building does.
	if kind == Kind.TREE and role != CapitalPlots.ROLE:
		# Felled: a stump among its leaves (the rubble), never sliced or slumped like a building.
		_spawn_dust(0.4)
		if not damage_kind in [&"gravity", &"ice", &"water", &"wind", &"stone", &"smite", &"mob", &"magnify", &"tempest", &"shatter"]:
			_spawn_fire(Vector2.ZERO, 2.0)
	elif damage_kind == &"laser" and max_height > 20.0:
		# Cut clean through: the top slides off and falls, a molten stump remains.
		var cut := clampf(max_height * 0.35, 10.0, 28.0)
		var away := (Iso.ground_to_screen(center()) - Iso.ground_to_screen(source)).normalized()
		_top_piece = {"h0": cut, "h1": max_height, "off": Vector2.ZERO, "vel": away * 55.0, "fall": 0.0, "t": 0.0}
		height = cut
		_molten = 1.0
		_spawn_sparks(Vector2(0, -cut), 26)
	else:
		_collapse = 0.0
		_collapse_from = height
		var toward := damage_kind == &"gravity"
		_spawn_debris(source, toward)
		_spawn_dust(1.0)
		if not damage_kind in [&"gravity", &"ice", &"water", &"wind", &"stone", &"smite", &"mob", &"magnify", &"tempest", &"shatter"]:
			_spawn_fire(Vector2.ZERO, 3.0)


func _process(delta: float) -> void:
	if BenchProf.on:
		var t0 := BenchProf.begin()
		_step(delta)
		BenchProf.add(&"structures", t0)
		BenchProf.count(&"structures_processing")
		return
	_step(delta)


func _step(delta: float) -> void:
	if view.has_area() and not view.intersects(_view_box):
		if _quiet():
			_unseen = true
			asleep = true
			position = _base
			_offscreen_delta = 0.0
			set_process(false)
			return
		# Off screen: keep time and any fall going every few frames, with the time skipped, and draw nothing.
		_offscreen_delta += delta
		if (Engine.get_process_frames() + get_instance_id()) % OFFSCREEN_EVERY != 0:
			return
		delta = _offscreen_delta
		_offscreen_delta = 0.0
		_unseen = true
	else:
		delta += _offscreen_delta
		_offscreen_delta = 0.0
		if _unseen:
			# Back in view: draw everything that changed while nobody looked.
			_unseen = false
			_dirty = true
			position = _base
			_banner_sig = -1
			_spin_step = -1
			_flame_step = -1
			_torch_step = -1
	_time += delta
	_shake = move_toward(_shake, 0.0, 10.0 * delta)
	if _collapse >= 0.0 and _collapse < 1.0:
		_collapse = minf(_collapse + delta / COLLAPSE_TIME, 1.0)
		var k := _collapse * _collapse
		height = lerpf(_collapse_from, RUBBLE_H, k)
		_shake = maxf(_shake, 2.0 * (1.0 - _collapse))
		if _collapse >= 1.0:
			_spawn_dust(0.5)
			# The heap's final shape, drawn once more; from then on it is quiet and can go idle.
			_dirty = true
	if not _top_piece.is_empty():
		_top_piece.t += delta
		_top_piece.off += _top_piece.vel * delta
		if _top_piece.t > 0.35:
			_top_piece.fall += (_top_piece.t - 0.35) * 420.0 * delta
		if _top_piece.fall > _top_piece.h0 + 4.0:
			_spawn_debris(center() - (_top_piece.vel as Vector2).normalized(), false, _top_piece.off)
			_spawn_dust(0.7, _top_piece.off)
			_top_piece = {}
	_molten = maxf(_molten - delta * 0.5, 0.0)
	if is_instance_valid(_banner):
		_banner.visible = not destroyed and sprite.is_empty()
		if _banner_fall >= 0.0:
			_banner_fall += delta
			_banner.position = Vector2(0, roundf(90.0 * _banner_fall * _banner_fall))
			_banner.modulate.a = clampf(1.0 - _banner_fall / BANNER_FALL_TIME, 0.0, 1.0)
			if _banner_fall >= BANNER_FALL_TIME:
				_banner.queue_free()
		else:
			_banner.position = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).round() * _shake if _shake > 0.2 else Vector2.ZERO
		# Sliding or jittering the banner moves the node; only its stepped wave and the light on it
		# change what it draws, so that is all it redraws for.
		var banner_sig := roundi(sin(_time * 3.0)) * 4096 + int((lights.ambient if lights else 1.0) * 48.0) * 64 \
			+ int(scorch * 48.0)
		if banner_sig != _banner_sig and not _unseen:
			_banner_sig = banner_sig
			_banner.queue_redraw()
	if is_instance_valid(_spin):
		_spin.visible = not destroyed and sprite.is_empty()
		var spin_step := int(_time * (FOUNTAIN_HZ if kind == Kind.FOUNTAIN else 8.0))
		if spin_step != _spin_step and not destroyed and not _unseen:
			_spin_step = spin_step
			_spin.queue_redraw()
	if is_instance_valid(_flame):
		# A procedural street torch or lamp draws its own flame (_draw_torch): its flame node is for its sprite only.
		var shown := bool(sprite.keep_flames) if not sprite.is_empty() else kind != Kind.TORCH
		_flame.visible = not destroyed and shown
		var flame_step := int(_time * (TORCH_FLICKER_HZ if kind == Kind.TORCH else 8.0))
		if flame_step != _flame_step and not destroyed and not _unseen:
			_flame_step = flame_step
			_flame.queue_redraw()
	if not sprite.is_empty():
		# A sprite keep's banners fall on their own clock once the procedural banner node is gone (or never was).
		if _banner_fall >= 0.0 and _banner_fall < BANNER_FALL_TIME and not is_instance_valid(_banner):
			_banner_fall += delta
		if not _sprite_settled():
			_sync_sprite()
	var shake_step := int(_time * SHAKE_HZ) if _shake > 0.0 else -1
	var stepped := shake_step != _shake_step
	_shake_step = shake_step
	if _unseen:
		return
	if stepped:
		# The shudder moves the whole node, so shaking alone never repaints: under Cinderfall's stone rain dozens
		# of buildings shake at once. The art and effects are placed from _base, never from the moved position.
		var jitter := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * _shake if _shake > 0.2 else Vector2.ZERO
		position = _base + jitter.round()
	# A finished collapse stays at 1.0: counting it here (<= 1.0) kept every heap of rubble in view repainting itself
	# every frame for the rest of the mission.
	var animating := (_collapse >= 0.0 and _collapse < 1.0) or not _top_piece.is_empty() or _molten > 0.0
	if kind == Kind.TORCH:
		# The flame flickers in steps (TORCH_FLICKER_HZ): redraw on each step, not every frame.
		var torch_step := int(_time * TORCH_FLICKER_HZ)
		if torch_step != _torch_step:
			_torch_step = torch_step
			animating = true
	# A hit sets _dirty (scorch, frost, cracks, a window going dark). Under Cinderfall's stone rain a building
	# can be hit again and again between steps, so while it shakes the repaint rides the next shake step (still
	# <= 1/SHAKE_HZ away); a hit with no shake in progress repaints at once.
	if animating or (_dirty and (stepped or _shake <= 0.0)):
		_dirty = false
		# Keep the light bucket current while animating, or the first quiet frame compares against a
		# stale one and can skip the redraw it needs.
		_drawn_sig = _light_signature()
		queue_redraw()
		return
	if not _dirty and _can_idle():
		_go_idle()
		return
	_light_in -= delta
	if _light_in > 0.0:
		return
	_light_in = 1.0 / LIGHT_HZ
	var sig := _light_signature()
	if sig != _drawn_sig:
		_drawn_sig = sig
		queue_redraw()


## Quantized light + ambient + blink bucket; equal signatures draw identically.
func _light_signature() -> int:
	var sig := int((lights.ambient if lights else 1.0) * 48.0)
	if lights != null:
		sig = sig * 1021 + lights.sample_signature(center(), SIG_COLOR_STEPS, SIG_DIR_STEPS, lamp_glow, steady_light)
	if kind == Kind.TOWER or kind == Kind.BLOCK:
		sig = sig * 1021 + int(_time * 8.0)
	return sig


# --- Drawing -----------------------------------------------------------------

func _palette() -> Array:
	match kind:
		Kind.WALL:
			return [Color("4d525c"), Color("3d424b"), Color("31353d")]
		Kind.CRATES:
			return [Color("6a5638"), Color("56452d"), Color("433523")]
		Kind.KEEP, Kind.CASTLE_WALL, Kind.GATE:
			return [Color("b4aca8"), Color("9f9796"), Color("7f797d")]
		Kind.HOUSE:
			return [Color("7a6a58"), Color("c8b28c"), Color("a8916c")]
		Kind.TORCH:
			return [Color("7a5232"), Color("6a4428"), Color("56361f")]
		Kind.TEMPLE:
			return [Color("a8926a"), Color("d6c08c"), Color("b49c6a")]
		Kind.BARRACKS:
			return [Color("9a9486"), Color("7e796d"), Color("656157")]
		Kind.MARKET_STALL, Kind.BRIDGE:
			return [Color("9a7a4c"), Color("7c6038"), Color("604a2c")]
		Kind.FOUNTAIN:
			return [Color("b4aca8"), Color("9f9796"), Color("7f797d")]
		Kind.SHRINE:
			return [Color("a49c90"), Color("8a8378"), Color("6e685f")]
		Kind.FARM_FIELD:
			return [Color("c9a94f"), Color("7a5c3a"), Color("634a2f")]
		Kind.TREE:
			return [Color("6a9a3a"), Color("54803a"), Color("3e6230")]
		_:
			return [Color("3d4453"), Color("2f3542"), Color("252a34")]


func _face_color(base: Color, normal: Vector2, light: Color, dir: Vector2) -> Color:
	var facing := 0.35
	if normal != Vector2.ZERO and dir.length() > 0.001:
		facing += 0.9 * clampf(dir.normalized().dot(normal), 0.0, 1.0)
	elif normal == Vector2.ZERO:
		facing = 0.9
	var lit := Color(light.r * facing, light.g * facing, light.b * facing)
	# Soft-clip the pooled light per channel so two overlapping torch radii saturate gracefully instead of
	# summing without limit; a channel can get arbitrarily bright but never exceeds 1.0 on its own.
	lit = Color(lit.r / (1.0 + lit.r), lit.g / (1.0 + lit.g), lit.b / (1.0 + lit.b))
	var amb := lights.ambient if lights else 1.0
	# Dark materials take a strong multiplicative boost so unlit night buildings stay readable. Bright stone
	# starts with less boost, and whatever boost it gets is further scaled by its own headroom above white
	# (1.0 - luminance), so a fully lit pale-stone face keeps its masonry and crenellation detail instead of
	# clamping to a flat white slab, while torch pools still read as warm pools of light.
	var headroom := 1.0 - base.get_luminance()
	var gain := lerpf(4.0, 1.2, clampf((base.get_luminance() - 0.25) / 0.4, 0.0, 1.0)) * headroom
	var add := lerpf(0.35, 0.12, clampf((base.get_luminance() - 0.25) / 0.4, 0.0, 1.0)) * headroom
	var c := Color(
		minf(base.r * amb * (1.0 + lit.r * gain) + lit.r * add, 1.0),
		minf(base.g * amb * (1.0 + lit.g * gain) + lit.g * add, 1.0),
		minf(base.b * amb * (1.0 + lit.b * gain) + lit.b * add, 1.0))
	c = c.lerp(COL_CHAR, scorch * 0.65)
	c = c.lerp(Color(0.62, 0.78, 0.92), frost * 0.35)
	var t := lights.tint if lights else Color.WHITE
	return Color(c.r * t.r, c.g * t.g, c.b * t.b)


func _draw() -> void:
	if BenchProf.on:
		var t0 := BenchProf.begin()
		_draw_all()
		BenchProf.add(&"structures_draw", t0)
		BenchProf.count(&"structures_drawn")
		return
	_draw_all()


func _draw_all() -> void:
	# DAY's lamps are unlit (lamp_glow false): their flickering light must not reach the buildings, where the sprite
	# shader's gain made it blink on the roofs.
	var light := lights.sample(center(), lamp_glow, steady_light) if lights else Color.BLACK
	var dir := lights.sample_dir(center(), lamp_glow, steady_light) if lights else Vector2.ZERO
	if not sprite.is_empty():
		_draw_sprite_frame(light, dir)
		return
	var pal := _palette()
	var top_c := _face_color(pal[0], Vector2.ZERO, light, dir)
	var right_c := _face_color(pal[1], Vector2(1, 0), light, dir)
	var left_c := _face_color(pal[2], Vector2(0, 1), light, dir)

	var rubble_top := _collapse >= 0.0
	var art_drawn := not destroyed and not rubble_top and kind in ART_KINDS
	# Ground shadow toward the back (fields lie flat and cast none). Drawn art carries it in its own first batch.
	if kind != Kind.FARM_FIELD and not art_drawn and cast_shadows:
		_quad(_shadow(), SHADOW)
	if art_drawn:
		var key := _art_key_now()
		_light_art(light, dir)
		if key != _art_key or _art_cache.is_empty():
			# This once, the shadow goes down on its own: the recording only takes it in once it is made.
			if kind != Kind.FARM_FIELD and cast_shadows:
				_quad(_shadow(), SHADOW)
			ArtKit.record()
			match kind:
				Kind.HOUSE:
					HouseArt.draw(self)
				Kind.TEMPLE, Kind.BARRACKS:
					CivicArt.draw(self)
				Kind.MARKET_STALL, Kind.BRIDGE, Kind.FARM_FIELD, Kind.TREE, Kind.FOUNTAIN:
					PropArt.draw(self)
				_:
					StoneArt.draw(self)
			_art_cache = ArtKit.take()
			if kind == Kind.HOUSE:
				# A house's layers are few and its lines many: flattened, it is one fill call and one line call.
				_art_cache = ArtKit.flatten(_art_cache)
			if kind != Kind.FARM_FIELD and cast_shadows:
				_art_cache = _with_shadow(_art_cache)
			_art_key = key
		else:
			ArtKit.replay(self, _art_cache)
	elif kind == Kind.TORCH and not destroyed:
		_draw_torch(right_c, left_c)
	elif kind == Kind.TREE:
		_draw_stump()
	elif role == LawRubble.ROLE and not rubble_top and not destroyed:
		_draw_law_heap(light, dir)
	else:
		_draw_box(0.0, height, top_c, right_c, left_c, rubble_top)
	if not rubble_top and kind in WINDOWED and not art_drawn:
		_draw_windows(light)
	_draw_kind_details(top_c, right_c, left_c)
	# Segments, not a polyline: thin lines batch together, while a polyline is a draw call of its own.
	for crack in _cracks:
		for k in crack.size() - 1:
			draw_line(Vector2(crack[k].x, crack[k].y * height), Vector2(crack[k + 1].x, crack[k + 1].y * height),
				COL_CRACK, -1.0)

	if _molten > 0.0:
		var m := COL_MOLTEN
		m.a = _molten
		draw_polyline(PackedVector2Array([_s[3] + Vector2(0, -height), _s[2] + Vector2(0, -height),
			_s[1] + Vector2(0, -height)]), m, -1.0)

	if not _top_piece.is_empty():
		draw_set_transform((_top_piece.off + Vector2(0, _top_piece.fall)).round())
		_draw_box(_top_piece.h0, _top_piece.h1, top_c, right_c, left_c, false)
		draw_set_transform(Vector2.ZERO)

	if _collapse >= 1.0 or (destroyed and _top_piece.is_empty() and _collapse < 0.0):
		for r in _rubble:
			for layer: Array in SmallProps.stone_layers(r[0], r[1].lerp(COL_CHAR, scorch * 0.5)):
				_fan(layer[0], layer[1])
	draw_set_transform(Vector2.ZERO)


## The ground shadow toward the back.
func _shadow() -> PackedVector2Array:
	return PackedVector2Array([_s[0], _s[1] + Vector2(6, -3), _s[2] + Vector2(6, -3), _s[3]])


## The art's recording with the ground shadow as the first thing its first batch fills: one draw call fewer than
## the shadow on its own (every draw call costs the renderer, and the town shows a couple of hundred structures).
## Its UVs are the art shader's pass-through (code 0), as the shadow's own quad had.
func _with_shadow(rec: Array) -> Array:
	var out := rec.duplicate()
	var first: Array = out[0] if not out.is_empty() else [PackedInt32Array(), PackedVector2Array(), PackedColorArray(),
		PackedVector2Array(), PackedVector2Array(), PackedColorArray()]
	var idx := PackedInt32Array([0, 1, 2, 0, 2, 3])
	for i in (first[0] as PackedInt32Array):
		idx.append(i + 4)
	var pts := _shadow()
	pts.append_array(first[1])
	var cols := PackedColorArray([SHADOW, SHADOW, SHADOW, SHADOW])
	cols.append_array(first[2])
	var uvs := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	uvs.append_array(first[3])
	var merged := [idx, pts, cols, uvs, first[4], first[5]]
	if out.is_empty():
		out.append(merged)
	else:
		out[0] = merged
	return out


## This structure's key in ArtTuning: its kind, then its art tag ("house_tavern"), or "_barn" for a farm's house.
func tuning_key() -> String:
	var key := String(Kind.keys()[kind]).to_lower()
	if art_tag != &"":
		return key + "_" + String(art_tag)
	if kind == Kind.HOUSE and role == &"farm":
		return key + "_barn"
	return key


## Everything the art's geometry reads besides the seed: height and which windows are lit. Light, scorch and
## frost only change the shader's uniforms (_light_art), so a building rebuilds its art only when a window goes dark.
func _art_key_now() -> int:
	var lit := 0
	for i in _windows.size():
		if _windows[i][3]:
			lit |= 1 << (i % 60)
	return int(height) * 1000003 + lit


## Hand the light, ambient, scorch and frost to the art shader (created on first use).
func _light_art(light: Color, dir: Vector2) -> void:
	var mat := material as ShaderMaterial
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = ART_SHADER
		material = mat
	mat.set_shader_parameter("light_col", Vector3(light.r, light.g, light.b))
	mat.set_shader_parameter("light_dir", dir)
	mat.set_shader_parameter("ambient", lights.ambient if lights else 1.0)
	mat.set_shader_parameter("scorch", scorch)
	mat.set_shader_parameter("frost", frost)
	var t := lights.tint if lights else Color.WHITE
	mat.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
	var at := ArtTuning.tint(tuning_key())
	mat.set_shader_parameter("art_tint", Vector3(at.r, at.g, at.b))
	mat.set_shader_parameter("wind", wind)


func _draw_box(h0: float, h1: float, top_c: Color, right_c: Color, left_c: Color, jagged: bool) -> void:
	var b := Vector2(0, -h0)
	var t := Vector2(0, -h1)
	_quad(PackedVector2Array([_s[3] + b, _s[2] + b, _s[2] + t, _s[3] + t]), left_c)
	_quad(PackedVector2Array([_s[1] + b, _s[2] + b, _s[2] + t, _s[1] + t]), right_c)
	if jagged:
		# Broken, uneven top while collapsing / as rubble: twelve points, so not a quad.
		var top := PackedVector2Array()
		for i in 4:
			var a := _s[i] + t
			var c := _s[(i + 1) % 4] + t
			for k in 3:
				var p := a.lerp(c, k / 3.0)
				top.append(p + Vector2(0, -fposmod(sin(float(i * 7 + k) * 12.9898) * 43758.5, 5.0)))
		_fan(top, top_c)
	else:
		_quad(PackedVector2Array([_s[0] + t, _s[1] + t, _s[2] + t, _s[3] + t]), top_c)
	var edge := top_c.lightened(0.18)
	# Two segments rather than a polyline: thin lines batch together, a polyline is its own draw call.
	draw_line(_s[3] + t, _s[2] + t, edge, -1.0)
	draw_line(_s[2] + t, _s[1] + t, edge, -1.0)
	draw_line(_s[2] + b, _s[2] + t, right_c.lightened(0.1), -1.0)


func _build_windows() -> void:
	if kind in FANTASY_WINDOWS:
		_build_fantasy_windows()
		return
	var rows := int((max_height - 8.0) / 9.0)
	for face in [[3, 2], [1, 2]]:
		var a: Vector2 = _s[face[0]]
		var b: Vector2 = _s[face[1]]
		var cols := int(absf(b.x - a.x) / 8.0)
		for c in cols:
			for r in rows:
				var u := (c + 0.6) / float(cols)
				var v := (r * 9.0 + 7.0) / max_height
				_windows.append([face[0], u, v, rng.randf() < 0.35, rng.randi() % 3])


func _draw_windows(light: Color) -> void:
	if kind in FANTASY_WINDOWS:
		_draw_fantasy_windows(light)
		return
	for w in _windows:
		if w[2] * max_height > height - 4.0:
			continue
		var a: Vector2 = _s[w[0]]
		var p: Vector2 = a.lerp(_s[2], w[1]) + Vector2(0, -w[2] * max_height)
		var col: Color = COL_WINDOW[w[4]] if w[3] else COL_WINDOW_OFF.lerp(Color(light.r, light.g, light.b), 0.25)
		if w[3] and fmod(_time * 0.7 + w[1] * 13.0, 9.0) < 0.12:
			col = COL_WINDOW_OFF
		draw_rect(Rect2(p.round() + Vector2(-1, -2), Vector2(2, 3)), col)


func _draw_kind_details(top_c: Color, right_c: Color, left_c: Color) -> void:
	if destroyed:
		return
	var roof := _s[0].lerp(_s[2], 0.5) + Vector2(0, -height)
	match kind:
		Kind.TOWER:
			draw_rect(Rect2(roof + Vector2(-4, -4), Vector2(7, 4)), right_c.lightened(0.05))
			draw_rect(Rect2(roof + Vector2(-4, -4), Vector2(7, 1)), top_c.lightened(0.15))
			draw_line(roof + Vector2(5, 0), roof + Vector2(5, -14), left_c.lightened(0.25), -1.0)
			if fmod(_time, 1.2) < 0.5:
				draw_rect(Rect2(roof + Vector2(5, -15), Vector2.ONE), Color("ff3a2a"))
		Kind.WALL:
			# Hazard stripes along the front face.
			for i in 6:
				var u := (i + 0.5) / 6.0
				var p := _s[3].lerp(_s[2], u) + Vector2(0, -height * 0.55)
				draw_rect(Rect2(p.round(), Vector2(2, 2)), Color("c89a2a").lerp(COL_CHAR, scorch))
		Kind.CRATES when role != LawRubble.ROLE:
			draw_line(_s[3].lerp(_s[2], 0.5), _s[3].lerp(_s[2], 0.5) + Vector2(0, -height), left_c.darkened(0.3), -1.0)
			draw_line(_s[1].lerp(_s[2], 0.5), _s[1].lerp(_s[2], 0.5) + Vector2(0, -height), right_c.darkened(0.3), -1.0)
		Kind.SHRINE:
			# A lantern niche in the front face, its flame lit while the shrine stands, under a capstone.
			var niche := (_s[3].lerp(_s[2], 0.5) + Vector2(0, -height * 0.62)).round()
			draw_rect(Rect2(niche + Vector2(-2, -4), Vector2(4, 5)), COL_NICHE)
			draw_rect(Rect2(niche + Vector2(-1, -3), Vector2(2, 3)), COL_FLAME[1])
			draw_rect(Rect2(niche + Vector2(-1, -2), Vector2(1, 1)), COL_FLAME[0])
			draw_rect(Rect2(roof + Vector2(-6, -2), Vector2(12, 2)), top_c.lightened(0.12))


## A pile of law rubble with the sprites off (LawRubble.heap_parts()): a dark foot, jagged stones heaped over its
## footprint, lit by face like the rest of the town, and two broken beams across the top. Built once from the pile's
## hash (no rng), then drawn through _fan() and _quad(), which batch.
func _draw_law_heap(light: Color, dir: Vector2) -> void:
	if _heap.is_empty():
		_heap = LawRubble.heap_parts(footprint, max_height)
	var stone := [Color("8f877b"), Color("746d63"), Color("5a544c")]
	var normals := [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1)]
	var faces := []
	for i in 3:
		faces.append(_face_color(stone[i], normals[i], light, dir))
	var wood := _palette()
	_fan(_heap[2], faces[2].darkened(0.3))
	for st: Array in _heap[0]:
		_fan(st[0], faces[int(st[1])])
	for b: Array in _heap[1]:
		_quad(b[0], _face_color(wood[1 + int(b[1])], normals[1 + int(b[1])], light, dir).darkened(0.15))


## One flat-coloured polygon, star-shaped about its vertices' average (a rubble chunk, a heap's jagged top), as a
## fan of triangles from there. Like _quad(), consecutive primitives share one draw call; draw_colored_polygon cost
## one each, and a heap of rubble has up to 26 chunks -- a town of fallen buildings in view was ~1800 draw calls.
func _fan(p: PackedVector2Array, c: Color) -> void:
	var mid := Vector2.ZERO
	for v in p:
		mid += v
	mid /= p.size()
	_tri_cols[0] = c
	_tri_cols[1] = c
	_tri_cols[2] = c
	_tri[0] = mid
	for i in p.size():
		_tri[1] = p[i]
		_tri[2] = p[(i + 1) % p.size()]
		draw_primitive(_tri, _tri_cols, _no_uv)


## One flat-coloured convex quad. Consecutive quads drawn this way share a single draw call, while a
## polygon per face costs one each -- the town's crenellations alone were 1285 draw calls a frame.
func _quad(p: PackedVector2Array, c: Color) -> void:
	_quad_cols[0] = c
	_quad_cols[1] = c
	_quad_cols[2] = c
	_quad_cols[3] = c
	draw_primitive(p, _quad_cols, _no_uv)


## Nothing is moving, falling, cooling or shaking: an unseen structure can sleep (see asleep).
func _quiet() -> bool:
	return (_collapse < 0.0 or _collapse >= 1.0) and _top_piece.is_empty() and _molten <= 0.0 and _shake <= 0.0 \
		and (_banner_fall < 0.0 or not is_instance_valid(_banner))


## Start processing again (see asleep).
func wake() -> void:
	if asleep:
		asleep = false
		idle = false
		set_process(true)


## In view, quiet, and with no part that steps with time (a banner, sails, a fountain, flames, a torch). A sprite's
## idle strip is no such part: its shader steps it from the shared clock (SpriteView.play_idle()).
func _can_idle() -> bool:
	return _quiet() and not kind in NEVER_IDLE and not is_instance_valid(_banner) and not is_instance_valid(_spin) \
		and not is_instance_valid(_flame)


func _go_idle() -> void:
	# Drawn with the light it has now, so the first idle check compares against what is on screen.
	var sig := _light_signature()
	if sig != _drawn_sig:
		_drawn_sig = sig
		queue_redraw()
	position = _base
	asleep = true
	idle = true
	set_process(false)
	idled.emit(self)


## An idle structure's check, LIGHT_HZ times a second (EnvironmentField): redraw if the light on it changed. False
## once it has left the view `v`: it is then an ordinary off-screen sleeper, woken when it comes back.
func idle_check(v: Rect2) -> bool:
	if v.has_area() and not v.intersects(_view_box):
		idle = false
		_unseen = true
		return false
	var sig := _light_signature()
	if sig != _drawn_sig:
		_drawn_sig = sig
		queue_redraw()
	return true


## Everything it can draw on screen (world px), for deciding whether it is in view.
func view_box() -> Rect2:
	return _view_box


## Where the node stands when still (its front corner, world px); a shudder moves `position` off it.
func base_position() -> Vector2:
	return _base


## Screen position (local) of a ground point at height h.
func _gp(g: Vector2, h: float) -> Vector2:
	return Iso.ground_to_screen(g) - _base + Vector2(0, -h)


func _draw_torch(right_c: Color, left_c: Color) -> void:
	if art_tag == &"lamp":
		_draw_lamp(right_c, left_c)
		return
	# A stout wooden post on a stone foot, an iron cup and a big bright flame, the reference's torch.
	draw_rect(Rect2(-2, -height, 4, height), left_c)
	draw_rect(Rect2(0, -height, 2, height), right_c)
	draw_rect(Rect2(-3, -3, 6, 3), COL_STONE_FOOT.darkened(0.15))
	draw_rect(Rect2(-3, -3, 6, 1), COL_STONE_FOOT)
	draw_rect(Rect2(-3, -height - 2, 6, 3), COL_IRON_CUP)
	var f := int(_time * TORCH_FLICKER_HZ + float(rng.seed % 5)) % 3
	draw_rect(Rect2(-4, -height - 7, 8, 5), COL_FLAME[2])
	draw_rect(Rect2(-3, -height - 11 - f % 2, 6, 7), COL_FLAME[1])
	draw_rect(Rect2(-2 + (f % 2), -height - 14 - f, 3, 6), COL_FLAME[0])
	draw_rect(Rect2(-1, -height - 9, 2, 3), Color.WHITE)


## A street lamp as in the reference: a stout post on a foot with an arm at the top, and a lantern hanging from the
## arm whose glow flickers a little.
func _draw_lamp(right_c: Color, left_c: Color) -> void:
	var post := COL_POST.lerp(COL_CHAR, scorch)
	var lit := COL_POST_LIT.lerp(COL_CHAR, scorch)
	var tall := LAMP_H
	# A warm wooden post on a stone foot, with a bracket arm.
	draw_rect(Rect2(-2, -tall, 4, tall), post)
	draw_rect(Rect2(0, -tall, 1, tall), lit)
	draw_rect(Rect2(-4, -4, 8, 4), COL_STONE_FOOT.darkened(0.15))
	draw_rect(Rect2(-4, -4, 8, 1), COL_STONE_FOOT)
	draw_rect(Rect2(-2, -tall - 2, 13, 3), post)
	draw_rect(Rect2(-2, -tall - 2, 13, 1), lit)
	draw_rect(Rect2(2, -tall + 1, 2, 4), post)
	# The lantern: a dark frame round a bright glow, flickering a little.
	var f := lamp_glass_step(_time, rng.seed)
	var l := Vector2(5, -tall + 2)
	draw_rect(Rect2(l + Vector2(3, -1), Vector2(1, 2)), post)
	draw_rect(Rect2(l, Vector2(8, 11)), right_c.darkened(0.55))
	draw_rect(Rect2(l + Vector2(1, 1), Vector2(6, 9)), COL_FLAME[1] if f != 0 else COL_FLAME[2])
	draw_rect(Rect2(l + Vector2(2, 2), Vector2(4, 6)), COL_FLAME[0])
	draw_rect(Rect2(l + Vector2(-1, -1), Vector2(10, 2)), left_c.darkened(0.35))
	draw_rect(Rect2(l + Vector2(0, 11), Vector2(8, 1)), left_c.darkened(0.35))


## A felled tree's stump (its leaves are the rubble).
func _draw_stump() -> void:
	var base := _gp(center(), 0.0).round()
	draw_rect(Rect2(base + Vector2(-1, -4), Vector2(3, 4)), COL_BEAM.lerp(COL_CHAR, scorch))


func _build_fantasy_windows() -> void:
	var slits := kind == Kind.KEEP
	var rows := int((max_height - 10.0) / (16.0 if slits else 12.0))
	for face in [3, 1]:
		var a: Vector2 = _s[face]
		var cols := int(absf(_s[2].x - a.x) / (12.0 if slits else 14.0))
		for c in cols:
			for r in rows:
				var u := (c + 0.5) / float(cols)
				var v := (r * (16.0 if slits else 12.0) + 10.0) / max_height
				_windows.append([face, u, v, rng.randf() < (0.4 if slits else 0.6), 0])


func _draw_fantasy_windows(light: Color) -> void:
	var slits := kind == Kind.KEEP
	for w in _windows:
		if w[2] * max_height > height - 5.0:
			continue
		var p: Vector2 = (_s[w[0]] as Vector2).lerp(_s[2], w[1]) + Vector2(0, -w[2] * max_height)
		var lit := Color("ffb45a")
		var col: Color = lit if w[3] else Color("1a1614").lerp(Color(light.r, light.g, light.b), 0.25)
		if slits:
			draw_rect(Rect2(p.round() + Vector2(0, -4), Vector2(1, 5)), col)
		else:
			draw_rect(Rect2(p.round() + Vector2(-1, -3), Vector2(3, 3)), col)
			draw_rect(Rect2(p.round() + Vector2(-1, -3), Vector2(3, 3)), COL_BEAM, false, -1.0)


## The keep's banners (and the Citadel keep's flag), drawn by StoneArt onto the banner node.
func _draw_banner() -> void:
	var amb := maxf(lights.ambient, 0.35) if lights else 1.0
	var t := lights.tint if lights else Color.WHITE
	StoneArt.draw_banners(self, _banner, _time, Color(amb * t.r, amb * t.g, amb * t.b))


## A mill's turning sails or wheel, or a fountain's running water: a node of its own only while the procedural art
## draws it. A sprite set draws (and idles) its own, so a sprite building has none and can sleep (_can_idle()).
func _sync_spin() -> void:
	var wants := sprite.is_empty() and (art_tag == &"windmill" or art_tag == &"watermill"
		or (kind == Kind.FOUNTAIN and art_tag != &"well"))
	if wants and not is_instance_valid(_spin):
		_spin = Node2D.new()
		_spin.draw.connect(_draw_spin)
		add_child(_spin)
		# Under the building's other parts, as when _ready() made it first (only a keep has a banner node before it).
		move_child(_spin, 0)
		_spin_step = -1
	elif not wants and is_instance_valid(_spin):
		_spin.queue_free()
		_spin = null


## A mill's sails or wheel, turning a sixteenth of a turn (sails) or a twenty-fourth (the wheel) a step; a
## fountain's running water.
func _draw_spin() -> void:
	var amb := maxf(lights.ambient, 0.35) if lights else 1.0
	var t := lights.tint if lights else Color.WHITE
	if kind == Kind.FOUNTAIN:
		PropArt.fountain_water(self, _spin, _spin_step, Color(amb * t.r, amb * t.g, amb * t.b))
		return
	var step := TAU / (16.0 if art_tag == &"windmill" else 24.0)
	FarmArt.draw_spin(self, _spin, float(_spin_step) * step, Color(amb * t.r, amb * t.g, amb * t.b))


## Where this structure's art has flames: a wall torch, the bridge's corner torches, the forge's furnace, a street
## torch's bowl or lamp's lantern (_post_flame_tip()).
func _flame_tips() -> Array[Vector2]:
	if kind == Kind.TORCH:
		return [_post_flame_tip()]
	if art.get("torch", false):
		return [StoneArt.torch_tip(self)]
	if kind == Kind.BRIDGE:
		return PropArt.flame_tips(self)
	if kind == Kind.BARRACKS:
		return CivicArt.flame_tips(self)
	if art_tag == &"smithy":
		return [HouseArt.forge_tip(self)]
	return []


## A street torch's flame base or a street lamp's lantern glass (its top left), local px: from its sprite (the manifest's
## flame / glass point, moved with the damaged still's lean), else where the procedural post puts its cup.
func _post_flame_tip() -> Vector2:
	if sprite.is_empty():
		return Vector2(0, -height - 2)
	var shift: Vector2 = sprite.damaged_shift if sprite_state() == &"damaged" else Vector2.ZERO
	var at: Vector2 = sprite.anchor
	var p: Vector2 = sprite.flame if art_tag != &"lamp" else (sprite.glass as Rect2).position
	if p == Vector2.INF:
		return Vector2(0, -height - 2)
	p += shift - at
	if sprite.mirror:
		var w := 1.0 if art_tag != &"lamp" else (sprite.glass as Rect2).size.x
		p.x = -p.x - w
	return p


## A sprite street torch's flame (the procedural torch's, on its bowl's rim) or a sprite lamp's lantern glow (filling its
## glass, the lantern's front corner bar over it), flickering as the procedural ones do.
func _draw_post_flame() -> void:
	var tip := _post_flame_tip()
	if art_tag == &"lamp":
		if String(sprite.get("name", "")).begins_with("street_lamp"):  # its pane shows the sky while it is unlit, and faces front: no bar
			if GroundSkin.lamps_lit():
				var step := lamp_glass_step(_time, rng.seed)
				_flame.draw_rect(Rect2(tip, (sprite.glass as Rect2).size), COL_FLAME[1] if step != 0 else COL_FLAME[2])
				_flame.draw_rect(Rect2(tip + Vector2.ONE, Vector2(1, 2)), COL_FLAME[0])
			return
		var glass: Rect2 = sprite.get("glass", Rect2())
		var r := Rect2(tip, glass.size if glass.has_area() else Vector2(6, 9))
		draw_lamp_glass(_flame, r, lamp_glass_step(_time, rng.seed))
		return
	if CleanAir.on():
		var at := Vector2(int(_time * 8.0 + float(rng.seed % 6)) % 6, 1.0 if CleanAir.noon() else 0.0) * BOWL_FLAME_SIZE
		_flame.draw_texture_rect_region(BOWL_FLAME, Rect2((tip - Vector2(6, BOWL_FLAME_SIZE.y)).round(), BOWL_FLAME_SIZE), Rect2(at, BOWL_FLAME_SIZE))
		return
	var f := int(_time * TORCH_FLICKER_HZ + float(rng.seed % 5)) % 3
	_flame.draw_rect(Rect2(tip + Vector2(-4, -5), Vector2(8, 5)), COL_FLAME[2])
	_flame.draw_rect(Rect2(tip + Vector2(-3, -9 - f % 2), Vector2(6, 7)), COL_FLAME[1])
	_flame.draw_rect(Rect2(tip + Vector2(-2 + (f % 2), -12 - f), Vector2(3, 6)), COL_FLAME[0])
	_flame.draw_rect(Rect2(tip + Vector2(-1, -7), Vector2(2, 3)), Color.WHITE)


## A lit lantern's glass step at time `t` (s): one of four, at LAMP_GLASS_HZ, a lamp's `seed` % 5 out of step; step 0
## burns low (draw_lamp_glass()).
static func lamp_glass_step(t: float, seed_value: int) -> int:
	return int(t * LAMP_GLASS_HZ + float(seed_value % 5)) % 4


## A sprite street lamp's lit glass filling `r` on `ci`: amber round a pale core, deep orange on step 0, the lantern's
## front corner bar down its middle (a lamp_post seen corner on). A sprite house lantern (Decor.LampGlass) takes the same
## colours and steps in lamp_glass.gdshader, without the bar: it faces front, its iron painted round the glass.
static func draw_lamp_glass(ci: CanvasItem, r: Rect2, step: int) -> void:
	ci.draw_rect(r, COL_FLAME[1] if step != 0 else COL_FLAME[2])
	ci.draw_rect(r.grow(-1.0), COL_FLAME[0])
	ci.draw_rect(Rect2(r.position + Vector2(floorf(r.size.x * 0.5), 0), Vector2(1, r.size.y)), COL_IRON_CUP)


## The art's flames, flickering in 8 Hz steps, each a little out of step with the others.
func _draw_flame() -> void:
	if kind == Kind.TORCH:
		_draw_post_flame()
		return
	var tips := _flame_tips()
	for i in tips.size():
		var tip: Vector2 = tips[i]
		var f := int(_time * 8.0 + float((rng.seed + i * 3) % 6)) % 6
		var part := Vector2(WALL_TORCH_SIZE.x, WALL_TORCH_SIZE.y if art.get("torch", false) else WALL_TORCH_FOOT.y)
		_flame.draw_texture_rect_region(WALL_TORCH_LOW if CleanAir.noon() else WALL_TORCH, Rect2((tip - WALL_TORCH_FOOT).round(), part), Rect2(Vector2(WALL_TORCH_SIZE.x * f, 0.0), part))


func _build_cracks() -> void:
	for n in 3:
		var face := 3 if n % 2 == 0 else 1
		var u := rng.randf_range(0.15, 0.85)
		var p: Vector2 = _s[face].lerp(_s[2], u)
		var pts := PackedVector2Array()
		var v := rng.randf_range(0.5, 0.9)
		for i in 5:
			pts.append(Vector2(p.x + rng.randf_range(-3, 3), -v))
			v -= rng.randf_range(0.08, 0.16)
		_cracks.append(pts)


func _build_rubble() -> void:
	var count := int(clampf(footprint.get_area() * 10.0, 6.0, 26.0))
	# The corners as they always were computed (grow() would differ by an ulp and move the digest).
	_rubble.append_array(_rubble_between(Vector2(footprint.position.x - 0.25, footprint.position.y - 0.25),
		Vector2(footprint.end.x + 0.25, footprint.end.y + 0.25), _base, _palette(), count, rng))


## `count` chunks of rubble scattered over `area` (ground units), each [screen polygon relative to `origin`, colour from
## `pal`]. The one rng order a building's ruin and a street pile share: x, y, size, five (angle jitter, radius), colour.
static func rubble_polys(area: Rect2, origin: Vector2, pal: Array, count: int, rng: RandomNumberGenerator) -> Array:
	return _rubble_between(area.position, area.end, origin, pal, count, rng)


static func _rubble_between(lo: Vector2, hi: Vector2, origin: Vector2, pal: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in count:
		var g := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
		var c := Iso.ground_to_screen(g) - origin
		var size := rng.randf_range(2.0, 5.5)
		var poly := PackedVector2Array()
		for k in 5:
			var ang := TAU * k / 5.0 + rng.randf() * 0.6
			poly.append(c + Vector2(cos(ang), sin(ang) * 0.7) * size * rng.randf_range(0.6, 1.0) + Vector2(0, -size * 0.4))
		out.append([poly, pal[rng.randi() % 3]])
	return out


# --- Effects -----------------------------------------------------------------

func _particles(parent: Node, shape: PixelParticles.Shape, ramp: Array, offset := Vector2.ZERO) -> PixelParticles:
	var p := PixelParticles.new()
	p.rng.seed = rng.randi()
	p.shape = shape
	p.ramp = PackedColorArray(ramp)
	p.position = _base + offset
	parent.add_child(p)
	return p


func _footprint_radius_px() -> float:
	return maxf(footprint.size.x, footprint.size.y) * FxParts.PX_PER_UNIT_MAJOR * 0.6


func _spawn_debris(source: Vector2, toward: bool, offset := Vector2.ZERO) -> void:
	if fx_parent == null:
		return
	var away := (Iso.ground_to_screen(center()) - Iso.ground_to_screen(source)).normalized()
	if toward:
		away = -away
	var p := _particles(fx_parent, PixelParticles.Shape.CHUNK, FxParts.ROCK, offset + Vector2(0, -height * 0.5))
	p.gravity = 420.0
	p.bounce = true
	p.drag = 0.8
	p.shadows = true
	var count := int(clampf(max_height * 0.5, 10.0, 40.0))
	for i in count:
		var v := (away * rng.randf_range(40.0, 170.0) + Vector2(rng.randf_range(-60, 60), rng.randf_range(-30, 30)))
		p.burst(1, {"radius": _footprint_radius_px(), "velocity": v, "alt": Vector2(0, height * 0.6),
			"alt_speed": Vector2(30, 180), "life": Vector2(1.0, 2.0), "size": Vector2(1.5, 4.5)})


func _spawn_dust(amount: float, offset := Vector2.ZERO) -> void:
	if fx_back == null:
		return
	var ramp: Array = FxParts.MIST_LIFE if destroy_kind == &"ice" else FxParts.DUST_LIFE
	var p := _particles(fx_back, PixelParticles.Shape.PUFF, ramp, offset)
	p.drag = 1.4
	p.burst(int(12.0 * amount * clampf(max_height / 50.0, 0.5, 1.6)), {
		"radius": _footprint_radius_px() * 1.1, "dir": PixelParticles.Dir.OUTWARD, "speed": Vector2(20, 70),
		"alt": Vector2(0, maxf(height * 0.4, 4.0)), "alt_speed": Vector2(4, 22), "life": Vector2(0.9, 1.8),
		"size": Vector2(4, 8), "size_end_mul": 1.5,
	})


func _spawn_sparks(offset: Vector2, count: int) -> void:
	if fx_parent == null:
		return
	var p := _particles(fx_parent, PixelParticles.Shape.STREAK, FxParts.LASER_LIFE, offset)
	p.gravity = 260.0
	p.drag = 1.5
	p.burst(count, {"radius": _footprint_radius_px() * 0.6, "speed": Vector2(60, 200), "alt_speed": Vector2(20, 120),
		"life": Vector2(0.3, 0.7), "size": Vector2(1, 2)})


func _spawn_fire(offset: Vector2, seconds: float) -> void:
	if fx_parent == null or fx_back == null:
		return
	var f := _particles(fx_parent, PixelParticles.Shape.PUFF, FxParts.FIRE_LIFE, offset)
	f.rate = 18.0
	f.emitting = true
	f.spec = {"radius": _footprint_radius_px() * 0.5, "alt_speed": Vector2(20, 50), "speed": Vector2(0, 6),
		"life": Vector2(0.3, 0.6), "size": Vector2(1.5, 3.5), "size_end_mul": 0.3}
	var smoke := _particles(fx_back, PixelParticles.Shape.PUFF, FxParts.SMOKE_LIFE, offset)
	smoke.rate = 6.0
	smoke.emitting = true
	smoke.drag = 0.4
	smoke.spec = {"radius": _footprint_radius_px() * 0.4, "alt": Vector2(4, 10), "alt_speed": Vector2(18, 40),
		"speed": Vector2(2, 10), "life": Vector2(1.2, 2.2), "size": Vector2(3, 5), "size_end_mul": 1.7}
	_emitters.append(f)
	_emitters.append(smoke)
	_flames = _flames.filter(func(e): return is_instance_valid(e) and e.emitting)
	_flames.append(f)
	var tw := create_tween() if is_inside_tree() else null
	if tw:
		tw.tween_interval(seconds)
		tw.tween_callback(_stop_emitters.bind([f, smoke]))


## Whether flames burn on it now (TownPowerLight).
func aflame() -> bool:
	for f in _flames:
		if is_instance_valid(f) and f.emitting:
			return true
	return false


func _stop_emitters(list: Array) -> void:
	for e in list:
		if is_instance_valid(e):
			e.emitting = false


func _exit_tree() -> void:
	# Emitters live in the fx layers; make sure they wind down if this structure goes away first.
	_stop_emitters(_emitters)
