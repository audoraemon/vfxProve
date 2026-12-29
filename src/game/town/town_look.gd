class_name TownLook
extends RefCounted
## The town's lighting looks and their constants (Town.Look: CURRENT, DAY, NIGHT). CURRENT is the game as it is; DAY and
## NIGHT are the lighting proof: they bake the ground neutral and let the look's nodes (shadows, grade, pools, mist)
## supply the colour. `look` below is an untyped Town.Look value (typing it would make Town and TownLook depend on each
## other).

## The look of the town being built, set by Town.build() and put back by Town.teardown(), for the static helpers that
## have no town in hand (TownDecor._bake_low()).
static var active = 0

## Every node a non-CURRENT look adds joins this group.
const GROUP := &"town_look"


static var sun_enabled := true
static var _sun_read := false
static var _sun_off := false


## DAY's sun and shade (docs/superpowers/specs/2026-12-28-sun-and-shade.md): walls turned to the sun warm, walls turned away and every
## shadow in the blue of the sky, the paving grey. `--sun=off`: the day as it was before.
static func sun() -> bool:
	if not _sun_read:
		_sun_read = true
		_sun_off = "--sun=off" in OS.get_cmdline_user_args()
	return sun_enabled and not _sun_off and not City.current().pocket()


## The ground (floor, plants, forest) is baked and modulated by this: today's gold in CURRENT, neutral otherwise.
static func ground_tint(look) -> Color:
	if look == Town.Look.CURRENT:
		return Town.GROUND_EVENING
	if look == Town.Look.DAY:
		# Clean sunlight (round 2): the grass green and the stones grey, barely warm; the grade's tone split lights it.
		return TownHour.pick(look, &"ground", Color(1.02, 1.0, 0.95)) if sun() else Color(1.04, 1.0, 0.92)
	return Color.WHITE


## LightField.tint: what sprites and decor take as the world's light.
static func light_tint(look) -> Color:
	match look:
		Town.Look.DAY:
			# Clear sun, a little warm: no global orange (round 2), the warmth is in the lit faces (grade's tone split).
			return TownHour.pick(look, &"light", Color(1.04, 1.0, 0.94)) if sun() else Color(1.06, 1.0, 0.90)
		Town.Look.NIGHT:
			# Moonlight: cool blue-grey.
			return Color(0.80, 0.88, 1.0)
	return Town.EVENING


## LightField.ambient: 1 is normal.
static func ambient(look) -> float:
	if look == Town.Look.NIGHT:
		return 0.86
	return 1.0


## The darkness of the cast-shadow group (TownShadows): a cool slate at dawn, fainter and darker at night. People's foot
## shadows take it too (Person._draw_shadow).
static func shadow_colour(look) -> Color:
	if look == Town.Look.NIGHT:
		return Color(0.03, 0.05, 0.16, 0.30)
	if sun():  # the sky's blue in the shade
		return TownHour.pick(look, &"shadow", Color(0.125, 0.165, 0.34, 0.58))
	if GroundSkin.here():  # on the rich ground's stones the slate read as violet
		return Color(0.13, 0.13, 0.23, 0.56)
	return Color(0.14, 0.17, 0.38, 0.58)


## The trees' silhouette shadows (TownShadows' tree group, round 4): DAY a dark green-slate tuned to the grass (the
## buildings' cool slate read as blue blotches in the forest), NIGHT the buildings' faint moon shadow.
static func tree_shadow_colour(look) -> Color:
	if look == Town.Look.NIGHT:
		return shadow_colour(look)
	return TownHour.pick(look, &"tree_shadow", Color(0.05, 0.16, 0.13, 0.42))


## The colour grade's uniforms for a look (TownGrade, town_grade.gdshader): lift (added), gain (multiplied), then warm
## highlights and cool darks split at `split` luminance over `spread`; keep_lit saves bright warm pixels (windows, flames)
## from the grade, keep_glare the white-hot heart of a beam or a blast and the bright fire round it.
static func grade(look) -> Dictionary:
	if look == Town.Look.NIGHT:
		return {"lift": Vector3(0.0, 0.01, 0.04), "gain": Vector3(0.44, 0.48, 0.68),
			"warm": Vector3(1.10, 1.02, 0.95), "cool": Vector3(0.96, 1.0, 1.08), "split": 0.45, "spread": 0.3,
			"keep_lit": 0.85, "keep_glare": 0.92, "calm": 0.85}
	# DAY (round 2): clean colour, no global orange. A light warm/cool split, then the sun's tone split on lit content
	# (local_*: a face brighter than round it turns warm and brighter, a darker one cool and deeper), a saturation and a
	# contrast lift, and the shoulder so sunlit paving does not clip.
	# Round 3: softer, toward the concept's golden hour: lower contrast, warmer highlights, a gentler tone split measured
	# over a wider neighbourhood (lod 4) with a wider dead zone, so small details (paving, timber, clutter) are not
	# sharpened into a busy look. The haze is kept.
	# 2026-12-27: the highlights less yellow (warm, local_warm), so that cream cloth reads as linen and shows its folds.
	# 2026-12-28 (sun()): warm in the sun, the sky's blue in the shade; most of the day was one tan.
	return TownHour.mend(look, &"grade", {"lift": Vector3(0.01, 0.008, 0.0), "gain": Vector3(1.02, 1.0, 0.98),
		"warm": Vector3(1.05, 1.01, 0.95) if sun() else Vector3(1.04, 1.01, 0.96),
		"cool": Vector3(0.86, 0.95, 1.12) if sun() else Vector3(0.94, 0.97, 1.04), "split": 0.42, "spread": 0.30,
		"keep_lit": 0.0, "keep_glare": 0.85, "calm": 0.0, "shoulder": 0.24 if sun() else 0.30, "knee": 0.50,
		"local_amt": 0.7, "local_lod": 4.0, "local_dead": 0.09, "local_warm": Vector3(1.04, 1.0, 0.96) if sun() else Vector3(1.05, 1.0, 0.92), "local_cool": Vector3(0.90, 0.95, 1.08),
		"saturation": 1.04, "contrast": 1.09 if sun() else 1.05, "pivot": 0.42})


## The atmosphere of a look over the active city (TownGrade's uniforms, town_grade.gdshader atmosphere()): DAY's haze
## toward the map's edges, its sunbeams outside the walls (the same stripes as TownMist's in the town, beam_stripe()),
## a sun glow in the screen's top left, and a vignette (NIGHT's a little stronger, and nothing else).
static func atmosphere(look) -> Dictionary:
	if look == Town.Look.NIGHT:
		return {"vignette": 0.42}
	if look != Town.Look.DAY:
		return {}
	var city := City.current()
	var keeps := TownMist.keep_outs()
	var out := {"vignette": 0.26, "haze": 0.45, "haze_sat": 0.85, "haze_col": Vector3(0.92, 0.89, 0.80), "haze_start": 3.0, "haze_end": city.border() + 10.0,
		"beam": 0.5, "beam_origin": beam_origin(), "beam_slant": BEAM_SLANT, "beam_period": BEAM_PERIOD,
		"beam_width": BEAM_WIDTH, "beam_keep": _rect4(city.town().grow(BEAM_PAD)), "sun": 0.5, "sun_at": Vector2(0.02, 0.0),
		"sun_radius": 0.5, "lift_cap": LIFT_CAP}
	if CleanAir.on():
		out["beam"] = CleanAir.NOON_BEAM
		out["beam_steps"] = CleanAir.BEAM_STEPS
		out["beam_fade"] = CleanAir.BEAM_FADE
	for i in mini(keeps.size(), 2):
		out["keep_out" if i == 0 else "keep_out2"] = _rect4(keeps[i])
	return TownHour.mend(look, &"atmosphere", out)


## DAY's lift cap (town_grade.gdshader lift_cap, round 6): the beams and the sun glow never lift a channel past this, so the
## brightest ground stays about 10% under white and keeps its detail.
const LIFT_CAP := 0.9


static func _rect4(r: Rect2) -> Vector4:
	return Vector4(r.position.x, r.position.y, r.size.x, r.size.y)


## The sunbeams' layout (world px), shared by the grade (outside the walls) and TownMist (the town's ground plane):
## stripes slanting BEAM_SLANT px right per px down, one every BEAM_PERIOD px across, each about BEAM_WIDTH px half-wide.
## The grade's beams keep BEAM_PAD ground units off the town rect.
const BEAM_SLANT := 0.55
const BEAM_PERIOD := 260.0
const BEAM_WIDTH := 70.0
const BEAM_PAD := 2.5


## Where the beams are laid out from: the active town's centre (world px).
static func beam_origin() -> Vector2:
	return Iso.ground_to_screen(City.current().town().get_center())


## Stripe n's centre (px across the beams from the origin's line, beam_u()) and half-width, as the shader lays it out.
static func beam_stripe(n: int) -> Vector2:
	var hk := fposmod(n * 0.6180340 + 0.31, 1.0)
	var hw := BEAM_WIDTH * (0.6 + 0.8 * fposmod((n + 3.0) * 0.6180340 + 0.31, 1.0))
	return Vector2(n * BEAM_PERIOD + (hk - 0.5) * BEAM_PERIOD * 0.3, hw)


## A point's place across the beams (world px), as the shader measures it.
static func beam_u(p: Vector2, origin: Vector2) -> float:
	return p.x - origin.x - (p.y - origin.y) * BEAM_SLANT


## Lit windows (SpriteView.window_boost): how far a window of a building's glow mask is pushed toward a hot lamp colour.
## NIGHT lights every one; DAY none (round 4: nobody lights a lamp by day).
static func window_boost(look) -> float:
	if look == Town.Look.NIGHT:
		return 1.0
	return 0.0


## The look's sprite-shader settings (SpriteView.look_params, structure_sprite.gdshader; round 3): NIGHT's windows burn
## with a hot core and a halo; a one-pixel rim on the roofs' and wall tops' sun side, DAY warm, NIGHT a faint cool moon.
## Nothing in CURRENT.
static func sprite_params(look) -> Dictionary:
	if look == Town.Look.NIGHT:
		# Round 7: lone_glow_off dims the art's lone warm highlights (eave pixels), which the grade's keep_lit saved as
		# bright specks on the dark roofs.
		return {"window_hot": 0.9, "rim_amt": 0.35, "rim_col": Vector3(0.50, 0.60, 0.85), "lone_glow_off": true, "power_night": true}
	if look == Town.Look.DAY:
		return TownHour.mend(look, &"sprite", {"rim_amt": 0.55, "rim_col": Vector3(1.0, 0.88, 0.58), "sun_amt": 1.0 if sun() else 0.0})
	return {}


## A window's pool on the ground in front (TownPools) against its round-2 strength.
## Round 4: the windows themselves are the warm accents (the sprite's hot window core); their fan on the ground is small.
static func window_pool(look) -> float:
	return 1.0


## The light map (TownPools' buffer, crossfaded in by TownGrade): how strongly it lights the art (the crossfade is
## 1 - exp(-light * gain)), and its warm colour. At NIGHT the lamps, torches and windows light what stands near them. DAY
## has no light map (round 4: nobody lights a lamp by day; the sun grade alone makes the light); an evening and a dawn have a soft one (TownHour).
static func light_gain(look) -> float:
	if look == Town.Look.NIGHT:
		return 2.2
	return TownHour.pick(look, &"lamps", 0.0)


static func light_warm(look) -> Vector3:
	if look == Town.Look.NIGHT:
		# Lamp amber, as the concept's lit streets (round 4: yellower; the deep orange read as fire).
		return Vector3(1.0, 0.74, 0.42)
	return TownHour.pick(look, &"lamp_warm", Vector3(1.0, 0.86, 0.66))


## How the light map's light meets the graded colour (town_grade.gdshader light_replace, light_mono, light_floor):
## NIGHT's lamplight crossfades the cool moon grade to amber where it falls and lights the luminance, so stone reads
## amber, not pink. Round 4: a smooth falloff (light_steps 0, no dither blotches), steepened (light_pow) so the pools stay
## small and the streets between them dark. DAY: none (the shader's defaults, off).
static func light_mix(look) -> Dictionary:
	if look == Town.Look.NIGHT:
		var out := {"light_replace": 0.92, "light_mono": 0.55, "light_floor": 0.14, "light_boost": 2.2,
			"light_knee": 0.6, "light_bend": 1.6, "light_pow": 2.0, "light_steps": 0.0}
		if Moonlit.on(look):
			out.merge(Moonlit.LAMPS, true)
		return out
	return TownHour.mend(look, &"lamp_mix", {})


## The glow (TownBloom, town_bloom.gdshader): the brightness a pixel blooms from, how warm it must be, the halo's strength
## and tint. NIGHT blooms from its flames and windows strongly; DAY lightly from its highlights.
static func bloom(look) -> Dictionary:
	if look == Town.Look.NIGHT:
		# Round 3: the threshold sits over the lamplit ground's brightest (the grade's light_knee), so only flames and
		# windows bloom and the pools never smear.
		return {"threshold": 0.9, "knee": 0.1, "warm_only": 1.0, "strength": 1.0, "tint": Vector3(1.0, 0.78, 0.5)}
	return TownHour.mend(look, &"bloom", {"threshold": 0.8, "knee": 0.15, "warm_only": 0.0, "use_lum": 1.0, "strength": 0.25, "tint": Vector3(1.0, 0.93, 0.80)})
