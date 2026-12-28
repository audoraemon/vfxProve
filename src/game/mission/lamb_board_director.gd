class_name LambBoardDirector
extends LostLambDirector
## The Lost Lamb on the Tier 1 board (Tier 1 rework, spec lost-lamb.md Revision 1; plan L-R1..L-R5). A board-only subclass: LambBoard.apply() sets it
## as the def's director, so the single-star Lost Lamb, The Prisoner and Exodus (which share the Escort and Lost Lamb bases) play as ever.
##
## Two ways out, each with a state: the Side Gate (one warden at its mouth, crossed by an east patrol) and the West Gate (its two posts, crossed by the
## south and market patrols). A way is CLEAR when none of its watchers is on watch, WATCHED otherwise. The acolyte guides himself: he hides at the
## fountain and, the moment a way is CLEAR, sets out for it (the nearer first); he halts rather than walk into a soldier's sight; stalled, he tries the
## other way, then a road clear of every sight, then the nearest doorway; startled, or with the investigator within BOLT_REACH, he bolts (no timer). The
## god clears a way, guides him (a whisper or a light: GUIDED, then he re-plans) or carries him out (a banish within ESCAPE_REACH of a CLEAR way's out).
## A watcher confused at his post forgets the watch for the night (T1-R2); a watcher found outside the walls, away from his post, is sent off the map (P4).
## The Church investigator (T1-R9) leaves the Temple door at 0:00, searches doorways while the acolyte hides, then walks to him; once the acolyte is on the
## move he pursues, faster than the acolyte walks. Seized, the acolyte is marched to the Temple as ever; win at either way's out; no 1:00 bolt, no watch
## change, no 2:30 searchers (L-R4).
##
## Tier 2 (Mission Cards §6.4, "three faithful and organized searches"): `faithful_count` charges, each hiding at his own drawn start (no two the same) and
## leaving under the rules above, each on his own; `need` of them out wins, and the night is lost once fewer than `need` can still get out (a death or
## a taking back), with a plain banner after the first such loss; `searchers` brings the Temple's searchers back (hunt_at, hunt_size), each after
## his own faithful, and a searcher at a hidden one's door finds him as the investigator does. The one-acolyte state below is the focused charge's
## (_look_at()): each charge's own lives in `_lambs` while another is looked at. At Tier 1 (`faithful` 1) `_lambs` is empty and nothing changes.

## The names a town's overrides may set on the board's Lamb (Overrides joins this list with LostLambDirector's): the Side Gate's mouth, its way out, its warden's post
## and the east patrol's beat. Aldermere's are the consts below; the Capital's are BOARD_TOWNS (so the single-star Lamb's capital override file, which these names are
## not valid in, stays as it is).
const LAMB_BOARD_TOWN_VARS := ["side_mouth", "side_out", "side_post", "east_beat"]
## The Capital's Side Gate (the harbour gate Exodus uses there: its capital override's gate 2) and the east patrol's beat (Exodus's second one: ground its patrols walk).
const BOARD_TOWNS := {&"capital": {"side_mouth": Vector2(16.4, -9.0), "side_out": Vector2(19.6, -9.0), "side_post": Vector2(16.4, -9.0),
	"east_beat": [Vector2(2.0, -7.0), Vector2(12.0, -7.0)]}}
## The Side Gate (Exodus's: ExodusDirector.GATE_MOUTHS[1], GATE_EXITS[1], L-R3); the east patrol's beat (verified walkable by the tests).
const SIDE_MOUTH := Vector2(14.4, 9.0)
const SIDE_OUT := Vector2(17.6, 9.0)
const EAST_BEAT := [Vector2(13.5, -4.0), Vector2(13.5, 7.0)]
## How far ahead along his road the acolyte looks for a soldier who would see him (units of road), and how long (s) he may stand still while trying to
## leave before he re-plans.
const HALT_AHEAD := 1.5
const STALL := 4.0
## How near a soldier's own post a warden is "at" it (a confused one there forgets the watch); how far from it a watcher outside the walls is a stray
## to send off the map (the West Gate's outer post lies outside the walls and is not a stray).
const DREAM_R := 2.0
const POST_STAY := 3.0
## The investigator: doorways he searches on his way to the fountain, seconds he searches each, how many times the acolyte's walking pace his own is,
## how often he is re-aimed at the acolyte, and how near a doorway he is to be searching it.
const SEARCH_DOORS := 3
const SEARCH_EACH := 8.0
const INVESTIGATOR_RATIO := 1.5
const RETARGET := 0.5
const SEARCH_REACH := 1.0
## No patrol man starts nearer the fountain than this (SIGHT + 4): the acolyte is unseen at 0:00.
const START_CLEAR := 6.5
## Seconds he stays where a whisper or a light left him before he looks for a way again; how far from him a doorway to hide in may be.
const GUIDE_LINGER := 3.0
const HIDE_REACH := 8.0
## The least he stays in a doorway (s), and how much road he checks for sight before he comes out of one (units).
const HIDE_MIN := 2.0
const OUT_AHEAD := 6.0
## How long (s) he may take to reach a doorway he set out for, how far he must have walked from the fountain under the god's hand to count as afoot,
## and the least gap (mission s) between two HE SEES A WAY OUT banners, and between two doorway searches that found nothing.
const DOOR_TIMEOUT := 8.0
## How far past his stall spot he must get before a later stall counts as a new episode (the tiers start again with the other way): a jostle is not one.
const REPLAN_MOVE := 1.5
const GUIDE_AFOOT := 2.0
const SAY_GAP := 10.0
const HIDE_RETRY := 1.0
const SEIZER_LOST := 6.0
## How far he steps back from a soldier closing on him when there is no doorway; the longest he stays indoors while a watcher stands near his road (s).
const BACK_OFF := 3.0
const SET_DOWN := 3.0
const INDOOR_MAX := 20.0
## Night-to-night variety in Aldermere (T1-R14, L-R25), drawn at setup from NightVariety.of(crowd, "lost_lamb") in this order: where he hides, where
## the investigator sets out, and the patrols' beats. Every choice is vetted fair: each start lies 23-30 u of road from the Side Gate and 8-18 u from
## the Temple, with START_CLEAR of every beat; each investigator start lies 5-23 u of road from every hiding place; every beat walks clear of every start
## (11 u and more) and one of each set crosses the Side road. The tests walk every choice.
const STARTS := [Vector2(11.4, -10.0), Vector2(9.0, -12.0), Vector2(14.0, -12.0)]
const START_NAMES := ["the north-east fountain", "the north lane", "the north-east corner"]
const INV_STARTS := [Vector2(0.8, -5.0), Vector2(3.75, -2.25), Vector2(-3.25, -6.25)]
const INV_NAMES := ["the Temple's door", "the market lane", "the Temple's west side"]
## Each set: the south beat, the market beat, the east beat.
const BEAT_SETS := [
	[[Vector2(-6.0, 9.0), Vector2(10.0, 9.0)], [Vector2(2.7, 0.0), Vector2(2.7, 8.0)], [Vector2(13.5, -4.0), Vector2(13.5, 7.0)]],
	[[Vector2(-6.0, 7.0), Vector2(10.0, 7.0)], [Vector2(0.5, 0.0), Vector2(0.5, 8.0)], [Vector2(15.0, -3.0), Vector2(15.0, 6.0)]],
	[[Vector2(-8.0, 11.0), Vector2(8.0, 11.0)], [Vector2(5.5, -1.0), Vector2(5.5, 7.0)], [Vector2(13.5, -4.0), Vector2(13.5, 7.0)]],
]
## A test sets the night's stream (NightVariety.fixed()); null draws from the crowd's night seed.
static var variety: NightVariety = null
## The Tier 2 gate's `--layout=<i>` (Mission Cards R3, god_t2.force_layout): 0-2 plays STARTS[i], INV_STARTS[i] and BEAT_SETS[i] (the other
## faithful's starts still drawn); -1 (the default) the night's own draw.
static var forced_layout := -1
## Where the acolyte is, for the tags and the hint.
enum State { HIDING, SETTING_OUT, HALTED, HIDDEN_IN_DOOR, BOLTING, GUIDED, SEIZED }

## One way out (L-R3): where it opens inside the walls, the point past it that counts as out, its name, who watches it (Variants: any may be freed)
## and the post of each.
class Way:
	extends RefCounted
	var mouth := Vector2.INF
	var out := Vector2.INF
	var label := ""
	var watchers: Array = []
	var posts: Array[Vector2] = []

## [SIDE, WEST], in that order.
var ways: Array[Way] = []
var side_mouth := SIDE_MOUTH
var side_out := SIDE_OUT
var side_post := SIDE_MOUTH
var east_beat: Array = EAST_BEAT
var state := State.HIDING
## The Church investigator (a soldier; a Variant: the body may be freed, so it is read only through _alive()).
var investigator: Variant = null
## The way he sets out for, or runs for (index into `ways`), -1 for none.
var target := -1
## Who has forgotten the watch (by instance id), and who has been told to go home since.
var _forgot := {}
var _dismissed := {}
var _last_at := {}
## Seconds he has not moved while trying to leave; where he stood when it began; how many re-plans since he last got going.
var _stall := 0.0
var _stall_at := Vector2.INF
var _replans := 0
## Where the current stall episode began (REPLAN_MOVE), and the seconds allowed for the walk to the chosen doorway.
var _episode_at := Vector2.INF
var _door_limit := DOOR_TIMEOUT
## The road he follows round a soldier's sight (waypoints), and where he is on it.
var _detour := PackedVector2Array()
var _detour_i := 0
## Seconds more that he stays where the god left him; the way he bolts for.
var _guided_left := 0.0
var _bolt_way := -1
## The house he hides in and its door.
var _hide_house: Structure = null
var _door := Vector2.INF
var _hid_for := 0.0
## Seconds spent walking to the doorway; houses that could not be reached (never chosen again); when HE SEES A WAY OUT was last said, and when a doorway may be looked for again.
var _door_for := 0.0
var _bad_houses: Array[Structure] = []
var _said_at := -100.0
var _hide_after := 0.0
## The investigator's search: [{"at": door, "s": house}], the one he is at, seconds left there, the roads between them (units), and whether he pursues.
var _search: Array[Dictionary] = []
var _search_i := 0
var _search_left := SEARCH_EACH
var _legs: Array[float] = []
var _inv_pursuing := false
var _inv_retarget := 0.0
## The seizer whose pace is held to the acolyte's on the march back (L-R27), so the two walk together and the march's count is what the player sees.
var _paced: Person = null
## Mission Talk: the moments talk_cast() reports and the roles it fills.
const TALK_MOMENTS: Array[StringName] = [&"hiding", &"search", &"guard", &"patrol", &"hunters", &"walking", &"halted", &"bolting", &"guided",
	&"doorway", &"pursued", &"seized", &"taken", &"dead", &"one_out", &"dreamt", &"many"]
const TALK_ROLES: Array[StringName] = [&"lamb", &"walker", &"halted", &"hidden", &"guided", &"captor", &"caught", &"freed", &"other",
	&"investigator", &"warden", &"patrol", &"searcher", &"dreamer", &"witness"]
## How near the investigator the boy must be for the chase to be seen (ground units; SIGHT is where he is seized), and how near the Temple's
## door the man who has delivered one still stands.
const TALK_CHASE := 10.0
const TALK_TEMPLE := 4.0
## Only the talk reads these: the faithful once freed of a seizer (by instance id), and where one of them died.
var _talk_freed := {}
var _talk_fell := Vector2.INF
## The night's drawn layout (indices into STARTS, INV_STARTS, BEAT_SETS; [] where nothing was drawn, as in the Capital) and where the investigator sets
## out (Vector2.INF: the Temple's door).
var layout: Array = []
## Each faithful's start (indices into STARTS, in charge order; the first is layout[0]); [] where nothing was drawn.
var starts: Array = []
var inv_start := Vector2.INF
var inv_start_name := ""

## The tier's knobs (Mission Cards §6.4; ScaleBook sets them before setup; the spec's `faithful` is `faithful_count`, MissionDirector's `faithful` being
## Halcyon's list): how many faithful hide, how many must get out, and whether the Temple's
## searchers set out (EscortDirector.hunt_at / hunt_size; off on the Tier 1 board, L-R4).
var faithful_count := 1
var need := 1
var searchers := false
## The one-charge fields each faithful keeps for himself (Mission Cards §6.4): the focused charge's live in the fields, every other's in `_lambs`.
const PER_LAMB := ["state", "target", "_stall", "_stall_at", "_replans", "_episode_at", "_door_limit", "_detour", "_detour_i", "_guided_left",
	"_bolt_way", "_hide_house", "_door", "_hid_for", "_door_for", "_bad_houses", "_hide_after", "_paced", "bolting", "led", "fountain", "_wisp_watch",
	"charge_start", "hideout_name"]
## Each charge's own state by index (PER_LAMB), [] on a night of one (Tier 1: nothing is ever swapped).
var _lambs: Array[Dictionary] = []
## The charge the investigator is after (index), and how many losses the banner has told.
var _quarry := 0
var _losses_said := 0


## The Lamb's places, with the board's: no timers (L-R4), the Side Gate's warden, the east patrol.
func _plan() -> void:
	var own: Dictionary = BOARD_TOWNS.get(City.current().id(), {})
	if charge_start == LostLambDirector.START and own.is_empty():
		_draw_layout()  # (Aldermere's; a town whose overrides set its own start keeps its places)
	super()
	watch_changes = false
	if not searchers:
		hunt_at = -1.0  # (L-R4; Tier 2's organized searches keep the tuned hour, Mission Cards §6.4)
	if faithful_count > 1:
		charge_label = "FAITHFUL"
	if not own.is_empty() and side_mouth == SIDE_MOUTH:
		# (a town's own Side Gate, unless its overrides already set one: the names are LAMB_BOARD_TOWN_VARS)
		side_mouth = own["side_mouth"]
		side_out = own["side_out"]
		side_post = own["side_post"]
		east_beat = own["east_beat"]
	if watch_posts.size() < 3:
		watch_posts.append(side_post)
	var line := PackedVector2Array()
	for at: Vector2 in east_beat:
		line.append(_walkable(at))
	beats.append(line)


## The night's layout (T1-R14): one stream, three draws in a fixed order, all at setup.
func _draw_layout() -> void:
	var v := _variety()
	var a := int(v.pick([0, 1, 2]))
	var i := int(v.pick([0, 1, 2]))
	var b := int(v.pick([0, 1, 2]))
	layout = [a, i, b]
	charge_start = STARTS[a]
	hideout_name = START_NAMES[a]
	inv_start = INV_STARTS[i]
	inv_start_name = INV_NAMES[i]
	var set_: Array = BEAT_SETS[b]
	beat_spots = [(set_[0] as Array).duplicate(), (set_[1] as Array).duplicate()]
	east_beat = (set_[2] as Array).duplicate()
	# (Mission Cards §6.4) every further faithful draws his own start from the ones left, after the three draws above: none shares one.
	starts = [a]
	var rest: Array = [0, 1, 2]
	rest.erase(a)
	while starts.size() < mini(faithful_count, STARTS.size()):
		var k := int(v.pick(rest))
		rest.erase(k)
		starts.append(k)


## The night's variety stream: a test's `variety`, a dev run's `--lamb-variety=a,b,c` (forced picks; default off, never on a player's command line), else
## the crowd's night seed.
func _variety() -> NightVariety:
	if variety != null:
		return variety
	if forced_layout >= 0:
		return NightVariety.fixed([forced_layout, forced_layout, forced_layout], crowd._seed, "lost_lamb")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--lamb-variety="):
			var picks: Array = []
			for x in arg.trim_prefix("--lamb-variety=").split(","):
				picks.append(int(x))
			return NightVariety.fixed(picks, crowd._seed, "lost_lamb")
	return NightVariety.of(crowd, "lost_lamb")


## Where the investigator sets out: the drawn spot, else the Temple's door.
func _inv_from() -> Vector2:
	return return_to if inv_start == Vector2.INF else _walkable(inv_start)


## The board's acolyte never bolts by the clock (L-R4): LostLambDirector's event is left off.
func _bolt_timed() -> bool:
	return false


# --- many faithful (Mission Cards §6.4) ---------------------------------------------------------------------------------------------------

## The one-charge fields now speak for charge `i` (theirs saved to `_lambs`, his loaded); the index looked at before, to hand back. Nothing on a
## night of one.
func _look_at(i: int) -> int:
	var was := _focus
	if _lambs.is_empty() or i == _focus or i < 0 or i >= _lambs.size():
		return was
	var cur := _lambs[_focus]
	for k: String in PER_LAMB:
		cur[k] = _kept(get(k))
	_focus = i
	var nxt := _lambs[i]
	for k: String in PER_LAMB:
		set(k, nxt[k])
	return was


## A value to keep for a charge: a freed body or place is kept as none (a typed field cannot take one back).
static func _kept(v: Variant) -> Variant:
	if typeof(v) == TYPE_OBJECT and not is_instance_valid(v):
		return null
	return v


## The record the one-charge fields speak for (charges[0] on a night of one).
func _cur() -> Charge:
	return charges[_focus]


## How many charges there are to look at (one on a night of one, even before setup).
func _count() -> int:
	return maxi(_lambs.size(), 1)


## Charge `i`'s field `k`, whoever is looked at.
func lamb_value(i: int, k: String) -> Variant:
	if _lambs.is_empty() or i == _focus:
		return get(k)
	return _lambs[i][k]


## The bots' public reads (tools/dev/routes/god_t2/lamb_t2.gd; test_god_routes: a policy reads no private member). Each forwards to the
## private one of the same name.
func clock() -> float:
	return _clock


func live() -> Array[int]:
	return _live()


## Focuses charge `i`'s per-lamb state, as _look_at(); returns the focus before.
func look_at(i: int) -> int:
	return _look_at(i)


func looking(v: Variant) -> bool:
	return _looking(v)


func is_seizer(v: Variant) -> bool:
	return _is_seizer(v)


func walkable(g: Vector2) -> Vector2:
	return _walkable(g)


func quarry_index() -> int:
	return _quarry


## The charges still in play: not out, not taken back, alive (indices).
func _live() -> Array[int]:
	var out: Array[int] = []
	for i in charges.size():
		if not _resolved(charges[i]):
			out.append(i)
	return out


## How many charges can no longer get out: taken back, or dead before they were out.
func lost_count() -> int:
	var n := 0
	for c in charges:
		if c.taken or (not c.escaped and not _alive(c.man)):
			n += 1
	return n


## `v` is marching one of the charges back.
func _is_seizer(v: Variant) -> bool:
	if v == null:
		return false
	for c in charges:
		if c.held and c.seizer == v:
			return true
	return false


## Each faithful at his own drawn start (Mission Cards §6.4): the cleric nearest it, none taken twice. One on a night of one (Tier 1, as ever).
func _appoint_charges() -> Array[Person]:
	if faithful_count <= 1 or starts.size() <= 1:
		return super()
	var out: Array[Person] = []
	var base := {}
	for k: String in PER_LAMB:
		base[k] = get(k)
	for i in starts.size():
		var at: Vector2 = STARTS[starts[i]]
		var man := _citizen_near(at, CitizenProfile.Role.CLERGY, out)
		if man == null:
			continue
		var own := base.duplicate()
		own["_bad_houses"] = (base["_bad_houses"] as Array).duplicate()
		own["charge_start"] = at
		own["hideout_name"] = START_NAMES[starts[i]]
		_lambs.append(own)
		out.append(man)
	if not _lambs.is_empty():
		charge_start = _lambs[0]["charge_start"]
		hideout_name = _lambs[0]["hideout_name"]
	if out.size() < starts.size():
		# Fewer clerics than starts (never in Aldermere): the night asks only what the town gave, never more out than there are faithful.
		push_error("LambBoardDirector: %d of %d faithful appointed; need held to %d" % [out.size(), starts.size(), mini(need, out.size())])
		faithful_count = out.size()
		need = mini(need, out.size())
		for o in rules.objectives:
			if o is EscortObjective:
				(o as EscortObjective).need = mini((o as EscortObjective).need, maxi(out.size(), 1))
	return out


## Each charge set down at his own start (the fields speak for him while LostLambDirector places him).
func _place_charge(c: Charge) -> void:
	var was := _look_at(charges.find(c))
	super(c)
	_look_at(was)


## What startles, leads or lights one faithful reaches each of them (LostLambDirector's, looked at one by one).
func _on_light(slot: int, key: String, at: Vector2) -> void:
	for i in _count():
		var was := _look_at(i)
		super(slot, key, at)
		_look_at(was)


func _on_danger(key: String, points: Array[Vector2], radius := 0.0) -> void:
	for i in _count():
		var was := _look_at(i)
		super(key, points, radius)
		_look_at(was)


func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	for c in charges:
		if not c.escaped and not c.taken and is_instance_valid(c.man) and c.man == e:
			_talk_fell = e.ground_pos
	for i in _count():
		var was := _look_at(i)
		super(e, kind)
		_look_at(was)


func _on_blighted(s: Structure) -> void:
	for i in _count():
		var was := _look_at(i)
		super(s)
		_look_at(was)


func _note_led(delta: float) -> void:
	for i in _count():
		var was := _look_at(i)
		super(delta)
		_look_at(was)


## The Temple's searchers set out (Tier 2's organized searches, Mission Cards §6.4): EscortDirector's men, each after a faithful of his own.
func _hunt() -> void:
	if _lambs.is_empty():
		super()
		return
	hunters.clear()
	hunters = _appoint_hunters(charge, hunt_size)
	_step_hunters()


## Each searcher after his own faithful (the j-th of those in play and free, round again: they spread, so no one blow takes them all), walking to
## where he is -- at a hidden one's door he finds him (_finder_at()). One in a mind not his own is left be. A night of one: EscortDirector's.
func _step_hunters() -> void:
	if _lambs.is_empty():
		super()
		return
	var free: Array[int] = []
	for i in _live():
		if not charges[i].held and not (charges[i].man as Person).hidden_from_watch():
			free.append(i)
	if free.is_empty():
		return
	for j in hunters.size():
		var v: Variant = hunters[j]
		if not _alive(v) or _is_seizer(v):
			continue
		var h := v as Person
		if h.soldier and h.held_by_god():
			continue
		var k := free[j % free.size()]
		var man := charges[k].man as Person
		var to := man.ground_pos
		if man.inside and lamb_value(k, "_hide_house") != null:
			to = lamb_value(k, "_door")  # (hidden behind a door: the door is searched)
		if h.mind == Person.Mind.DUTY or h.mind in POST_MINDS:
			if h.mind != Person.Mind.DUTY or h.anchor.distance_to(to) > 1.0:
				h.go_duty(to)


## Each start's ground: every faithful's.
func _starts_at() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in _count():
		out.append(lamb_value(i, "charge_start"))
	return out


## The setup, and then the two ways, the investigator's search and the wardens standing at their posts at 0:00.
func _begin() -> void:
	super()
	if charges.is_empty():
		return
	var west := Way.new()
	west.mouth = gate_at
	west.out = exit_at
	west.label = "WEST GATE"
	var side := Way.new()
	side.mouth = _walkable(side_mouth)
	side.out = _walkable(side_out)
	side.label = "SIDE GATE"
	for i in watch.size():
		var post := _walkable(watch_posts[i])
		var w := side if i == 2 else west
		w.watchers.append(watch[i])
		w.posts.append(post)
		_set_at_post(watch[i], post)
	ways = [side, west]
	_plan_search()


## `p` stands at his post at once (a soldier set down, not walking there), as the 0:00 state of the board wants the ways' states to read.
func _set_at_post(p: Person, at: Vector2) -> void:
	_set_down(p, at)
	p.send_to_post(at, false, false)


## The investigator first (the soldier nearest the Temple's door, set down there), then the gate watch: the West Gate's two and the Side Gate's one.
func _appoint_watch(c: Person, n: int) -> Array[Person]:
	var inv := _free_soldiers(_inv_from(), 1, _in_use(c))
	if not inv.is_empty():
		investigator = inv[0]
		_set_down(investigator, _inv_from())
		investigator.send_to_post(_inv_from(), false, false)
		investigator.pace = c.pace * INVESTIGATOR_RATIO
	var out: Array[Person] = []
	var west := _free_soldiers(gate_at, maxi(n - 1, 0), _in_use(c))
	out.append_array(west)
	var skip := _in_use(c)
	skip.append_array(west)
	out.append_array(_free_soldiers(_walkable(side_post), 1, skip))
	return out


## A patrol's men: the free soldiers nearest its first point who do not stand within START_CLEAR of the fountain (one who does would seize him at 0:00).
func _appoint_patrol(c: Person, beat: PackedVector2Array, n: int) -> Array[Person]:
	var skip := _in_use(c)
	var at := _starts_at()  # (every faithful's start, Mission Cards §6.4)
	for s in crowd.soldiers:
		if not is_instance_valid(s):
			continue
		for g in at:
			if s.ground_pos.distance_to(g) <= START_CLEAR:
				skip.append(s)
				break
	return _free_soldiers(beat[0], n, skip)


## Everyone at the night's work: the base's, and the investigator.
func _in_use(c: Person) -> Array:
	var out := super(c)
	out.append(investigator)
	return out


## Every soldier who would seize him: the watch, the patrols and the investigator -- not one who has forgotten the watch or been sent off the map.
func _watchers() -> Array:
	var out: Array = []
	for v: Variant in super():
		if not _forgotten(v) and not is_leaving(v):
			out.append(v)
	if investigator != null and not is_leaving(investigator) and not _forgotten(investigator):
		out.append(investigator)
	return out


## `v` has forgotten the watch (T1-R2).
func _forgotten(v: Variant) -> bool:
	return is_instance_valid(v) and _forgot.has((v as Object).get_instance_id())


## `v` is on watch for him: on the errand and looking (_watching()), not a soldier turned blind by the Veil, not one who has forgotten it or is walking off.
func _looking(v: Variant) -> bool:
	return _watching(v) and not _forgotten(v) and not is_leaving(v) and not _blind_veil(v)


## Whether way `i` is CLEAR: none of its watchers is on watch, standing within SIGHT + 1 of his post. A sealed man still sees (he is not blind), a
## confused or whispered one does not.
func way_clear(i: int) -> bool:
	var w := ways[i]
	for k in w.watchers.size():
		var v: Variant = w.watchers[k]
		if _looking(v) and (v as Person).ground_pos.distance_to(w.posts[k]) <= SIGHT + 1.0:
			return false
	return true


## The soldier on watch at way `i` nearest `at` (null for none).
func _watcher_of(i: int, at: Vector2) -> Person:
	var best: Person = null
	for v: Variant in ways[i].watchers:
		if _looking(v) and (best == null or (v as Person).ground_pos.distance_to(at) < best.ground_pos.distance_to(at)):
			best = v as Person
	return best


## The ways that are CLEAR now, by index.
func clear_ways() -> Array[int]:
	var out: Array[int] = []
	for i in ways.size():
		if way_clear(i):
			out.append(i)
	return out


## A way's index by its out, or -1.
func _way_near(at: Vector2) -> int:
	for i in ways.size():
		if at.distance_to(ways[i].out) <= ESCAPE_REACH:
			return i
	return -1


## He is within reach of any way's out.
func _exit_reached(c: Charge) -> bool:
	return _way_near((c.man as Person).ground_pos) >= 0


# --- the step ---------------------------------------------------------------------------------------------------------------------------

## Every frame: strays off the map, the dreaming, the investigator; then the Lamb's and the Escort's step.
func step(delta: float) -> void:
	for i in _count():
		var was := _look_at(i)
		if _paced != null and (not held or seizer != _paced):
			_unpace_march()
		_look_at(was)
	if not charges.is_empty() and not _all_resolved():
		send_off_watchers(_strays())
		_note_dreams()
		_note_set_down()
		_step_investigator(delta)
	_step_leaving()
	super(delta)
	_note_losses()


## A night of many (Mission Cards §6.4): the first faithful lost (taken back or dead) while the night still stands is said plainly -- one more loses it.
func _note_losses() -> void:
	if _lambs.is_empty():
		return
	var lost := lost_count()
	if lost > _losses_said:
		_losses_said = lost
		if lost_reason() == "":
			rules.banner.emit("A FAITHFUL IS LOST: %s" % ("ONE MORE LOST LOSES THE NIGHT" if charges.size() - lost - need <= 0 else "%d MORE MAY BE LOST" % (charges.size() - lost - need)))


## Many faithful (Mission Cards §6.4): the night is lost once fewer than `need` can still get out -- "lamb_taken" if one was taken back, else
## "lamb". "" on a night of one (EscortObjective judges him itself).
func lost_reason() -> String:
	if _lambs.is_empty():
		return super()
	if charges.size() - lost_count() >= need:
		return ""
	for c in charges:
		if c.taken:
			return "lamb_taken"
	return "lamb"


## How many more takings back lose the night (the loss warning, Mission Cards §6.4): every loss counts, a death too.
func takings_to_lose() -> int:
	if _lambs.is_empty():
		return super()
	return maxi(charges.size() - lost_count() - need + 1, 0)


## The HUD's row on a night of many: how many are out and how many are lost, against the need.
func hud_line() -> String:
	if _lambs.is_empty():
		return super()
	return "Get %d of %d out: %d out, %d lost" % [need, charges.size(), out_count(), lost_count()]


## The searchers set out while any faithful is still in play.
func _hunt_due() -> bool:
	if _lambs.is_empty():
		return super()
	return not _all_resolved()


## The watchers who have strayed: a warden away from his post, a patrol or the investigator, to be sent off the map if they stand outside the walls.
func _strays() -> Array:
	var out: Array = []
	for w in ways:
		for k in w.watchers.size():
			var v: Variant = w.watchers[k]
			if _alive(v) and (v as Person).ground_pos.distance_to(w.posts[k]) > POST_STAY:
				out.append(v)
	for squad: Array in patrols:
		out.append_array(squad)
	out.append(investigator)
	out.append_array(hunters)  # (Tier 2's searchers; none on the Tier 1 board)
	return out


## A warden confused at his post forgets the watch for the night (T1-R2): the banner, and when the confusion has worn off he goes home.
func _note_dreams() -> void:
	for wi in ways.size():
		var w := ways[wi]
		for k in w.watchers.size():
			var v: Variant = w.watchers[k]
			if not _alive(v):
				continue
			var id := (v as Object).get_instance_id()
			if not _forgot.has(id) and confused_at(v, w.posts[k], DREAM_R):
				_forgot[id] = true
				rules.banner.emit(DREAMT % ("WARDEN" if wi == 0 else "WATCHMAN"))
			elif _forgot.has(id) and not _dismissed.has(id) and not (v as Person).held_by_god():
				_dismissed[id] = true
				var p := v as Person
				p.stay_left = 0.0
				p.send_to_post(p.post if p.post != Vector2.INF else p.ground_pos)


## A warden who has been set down (moved more than SET_DOWN in a frame) inside the walls and away from his post: HE WILL FIND HIS WAY BACK, once. Not said
## at the cast (the HUD asks at the take point, where every warden stands inside the walls): a lift that sets him down outside the walls sends him off instead.
func _note_set_down() -> void:
	for w in ways:
		for k in w.watchers.size():
			var v: Variant = w.watchers[k]
			if not _alive(v):
				continue
			var p := v as Person
			var id := p.get_instance_id()
			var was: Vector2 = _last_at.get(id, p.ground_pos)
			_last_at[id] = p.ground_pos
			if was.distance_to(p.ground_pos) > SET_DOWN and not Walls.outside(p.ground_pos) and p.ground_pos.distance_to(w.posts[k]) > POST_STAY \
					and not is_leaving(p) and not _forgotten(p):
				rules.banner.emit("HE WILL FIND HIS WAY BACK")


## The wardens at their posts (the forgetful left be, a stray not called back).
func _step_watch_posts() -> void:
	for i in watch.size():
		var v: Variant = watch[i]
		if not _alive(v) or reserved.has(v) or _forgotten(v) or is_leaving(v):
			continue
		var w := v as Person
		if not _takes_post(w):
			continue
		var spot := _walkable(watch_posts[i])
		# (a warden set down away from his post with no walk left -- a banish, a drag -- finds his way back, though his post never changed)
		if w.anchor.distance_to(spot) > MOVE or (w.ground_pos.distance_to(spot) > POST_STAY and not w.has_goal()):
			_post_to(w, spot, false)


## He is seized: the run is over, the road and the doorway forgotten.
func _seize(c: Charge, by: Person) -> void:
	var was := _look_at(charges.find(c))
	_seize_one(c, by)
	_look_at(was)


func _seize_one(c: Charge, by: Person) -> void:
	bolting = false
	_hide_house = null
	state = State.SEIZED
	_detour = PackedVector2Array()
	_guided_left = 0.0
	super._seize(c, by)
	_pace_march()


## The seizer walks the acolyte back at the acolyte's own pace (L-R27): the march is no faster than he walks, and its count reads true.
func _pace_march() -> void:
	_unpace_march()
	if not _alive(seizer) or not _alive(charge):
		return
	var s := seizer as Person
	var full := maxf(s.walk_speed / maxf(s.pace_hold(), 0.05), 0.05)
	_paced = s
	s.hold_pace(get_instance_id(), clampf(charge.walk_speed / full, 0.05, 1.0))


func _unpace_march() -> void:
	if _paced != null and is_instance_valid(_paced):
		_paced.free_pace(get_instance_id())
	_paced = null


## Held: a seizer sent off the map (set down outside the walls, P4) or set down more than SEIZER_LOST from him (a banish inside the walls) has lost him:
## he is freed where he stands (design 3.3: a banished seizer frees him). The seizer is not called back on duty: he is let go as he is.
func _step_held(c: Charge) -> void:
	var was := _look_at(charges.find(c))
	_step_held_one(c)
	_look_at(was)


func _step_held_one(c: Charge) -> void:
	if _alive(c.seizer) and (is_leaving(c.seizer) or (c.seizer as Person).ground_pos.distance_to((c.man as Person).ground_pos) > SEIZER_LOST):
		c.seizer = null
		_release(c)
		return
	super._step_held(c)


## Freed of his seizer: he looks for a way again at once.
func _release(c: Charge) -> void:
	var was := _look_at(charges.find(c))
	_release_one(c)
	_look_at(was)


func _release_one(c: Charge) -> void:
	super._release(c)
	if _alive(c.man):
		_talk_freed[(c.man as Person).get_instance_id()] = true
	_hide_house = null
	state = State.HIDING
	_stall = 0.0
	_replans = 0
	_stall_at = Vector2.INF
	target = -1


## The god's hand is on him (a whisper or a light): he stays where it leaves him a while, then looks for a way again (GUIDED; not a bolt for good).
func _lead() -> void:
	bolting = false
	_guided_left = GUIDE_LINGER
	_detour = PackedVector2Array()


## Whether the god's hand is on him now or only just left.
func _guided() -> bool:
	return _guided_left > 0.0 or (_alive(charge) and charge.held_by_god())


## Free: his own look. Inside a doorway or sheltering he is unseen; at a way's out he escapes unless a watcher sees him; seen, he is seized; else he decides.
func _step_free(c: Charge) -> void:
	var was := _look_at(charges.find(c))
	_step_free_one(c)
	_look_at(was)


func _step_free_one(c: Charge) -> void:
	var p := c.man as Person
	if p.inside:
		_step_inside(c)
		return
	if Walls.outside(p.ground_pos) and _way_near(p.ground_pos) < 0 and _seen_by(c) == null:
		# Set down outside the walls away from every way (only a lift puts him there): he is out of the town, and the night is won at once (L-R26).
		_escape(c)
		return
	if _exit_reached(c):
		# At a way's out: out only while that way is CLEAR. At a WATCHED way a soldier who sees him there seizes him, and so does its nearest watcher
		# when the post stands a little back from the out (the Side warden stands 3.2 from it, his sight 2.5): a way is not clear for being out of reach.
		var wi := _way_near(p.ground_pos)
		var at_exit := _seen_by(c)
		if at_exit == null and wi >= 0 and not way_clear(wi):
			at_exit = _watcher_of(wi, p.ground_pos)
		if at_exit != null:
			if wi >= 0 and not way_clear(wi):
				rules.banner.emit("THE GATE IS WATCHED")
			_seize(c, at_exit)
		else:
			_escape(c)
		return
	var by := _seen_by(c)
	if by != null:
		_seize(c, by)
		return
	if p.answers_lure and p.mind == Person.Mind.OBSERVE:
		p.anchor = p.ground_pos
		c.hold_at = p.ground_pos
	_burning_near()
	if _guided():
		_step_guided(c)
		return
	if bolting:
		state = State.BOLTING
		_run_for_it(c)
		_note_bolt_stall(p)
		return
	if _looking(investigator) and p.ground_pos.distance_to(investigator.ground_pos) <= BOLT_REACH and not p.shaken():
		_start_bolt(true)
		return
	_step_free_eval(c)


## His road to the way he bolts for is shut (a heap, rubble, a crowd): not moved for STALL seconds, the bolt is over and he decides again.
func _note_bolt_stall(p: Person) -> void:
	if _stall_at == Vector2.INF or p.ground_pos.distance_to(_stall_at) > 0.3:
		_stall_at = p.ground_pos
		_stall = 0.0
		return
	_stall += TICK
	if _stall >= STALL:
		bolting = false
		state = State.HIDING
		target = -1
		_stall = 0.0
		_stall_at = Vector2.INF
		_replans = 0


## Where the god left him: he holds, then (after the linger) looks for a way again.
func _step_guided(c: Charge) -> void:
	var p := c.man as Person
	state = State.GUIDED
	if p.mind in HOLD_FROM:
		c.hold_at = p.ground_pos
		p.go_duty(c.hold_at)
	if not p.held_by_god():
		_guided_left = maxf(_guided_left - TICK, 0.0)
	if _guided_left <= 0.0 and not p.held_by_god():
		state = State.HIDING
		target = -1
		_stall = 0.0
		_replans = 0
		_stall_at = Vector2.INF


## His own decision: a CLEAR way sets him out for it (the nearer first), a halt keeps him out of sight, a stall re-plans.
func _step_free_eval(c: Charge) -> void:
	var p := c.man as Person
	if state == State.HIDDEN_IN_DOOR:
		_step_to_door(c)
		return
	var clear := clear_ways()
	if clear.is_empty():
		target = -1
		_detour = PackedVector2Array()
		state = State.HIDING
		_wait_here(c)
		if _threat_close(p.ground_pos):
			_hide(c)
			if state != State.HIDDEN_IN_DOOR:
				_back_off(c)
		return
	if target < 0 or not clear.has(target):
		var was := state
		target = _nearest_way(p.ground_pos, clear)
		_detour = PackedVector2Array()
		_stall = 0.0
		_stall_at = p.ground_pos
		_replans = 0
		if was != State.SETTING_OUT and was != State.HALTED and _clock - _said_at >= SAY_GAP:
			_said_at = _clock
			rules.banner.emit("HE SEES A WAY OUT")
	var goal := _goal_point(p)
	if _blocked_ahead(p.ground_pos, goal):
		if state != State.HALTED:
			_wait_here(c)
		state = State.HALTED
		if _threat_close(p.ground_pos):
			_hide(c)  # a soldier walking up to him: he never stands in sight waiting (design 3.2)
			if state == State.HIDDEN_IN_DOOR:
				return
			_back_off(c)
	else:
		state = State.SETTING_OUT
		c.hold_at = goal
		if p.mind != Person.Mind.DUTY or p.anchor.distance_to(goal) > MOVE:
			p.go_duty(goal)
	_note_stall(c, p)


## The point he walks to now: the next waypoint of his road round the sights, else the way's out.
func _goal_point(p: Person) -> Vector2:
	while _detour_i < _detour.size() and p.ground_pos.distance_to(_detour[_detour_i]) <= 1.0:
		_detour_i += 1
	if _detour_i < _detour.size():
		var j := _detour_i
		while j + 1 < _detour.size() and _detour[j].distance_to(p.ground_pos) < 2.0:
			j += 1
		return _detour[j]
	return ways[target].out


## He has not moved more than 0.3 for STALL seconds while trying to leave: he re-plans (the other way, a road clear of the sights, a doorway).
func _note_stall(c: Charge, p: Person) -> void:
	if _stall_at == Vector2.INF or p.ground_pos.distance_to(_stall_at) > 0.3:
		if _episode_at == Vector2.INF or p.ground_pos.distance_to(_episode_at) > REPLAN_MOVE:
			_replans = 0  # a new stall episode (he got well away) starts again with the other way
			_episode_at = p.ground_pos
		_stall_at = p.ground_pos
		_stall = 0.0
		return
	_stall += TICK
	if _stall < STALL:
		return
	_stall = 0.0
	_replans += 1
	var other := 1 - target
	if _replans == 1 and other >= 0 and other < ways.size() and way_clear(other):
		target = other
		_detour = PackedVector2Array()
		return
	if _replans <= 2:
		var road := _road_round_sights(p.ground_pos, ways[target].out)
		if road.size() > 1:
			_detour = road
			_detour_i = 0
			return
	_hide(c)


## No doorway to hide in and a soldier on watch closing on him: he steps back, away from the nearest, rather than stand until he is seen (design 3.2).
func _back_off(c: Charge) -> void:
	var p := c.man as Person
	var near: Person = null
	for v: Variant in _watchers():
		if _looking(v) and (near == null or (v as Person).ground_pos.distance_to(p.ground_pos) < near.ground_pos.distance_to(p.ground_pos)):
			near = v as Person
	if near == null:
		return
	var away := p.ground_pos - near.ground_pos
	var spot := _walkable(p.ground_pos + (away.normalized() if away.length() > 0.1 else Vector2.RIGHT) * BACK_OFF)
	if spot.distance_to(near.ground_pos) <= p.ground_pos.distance_to(near.ground_pos):
		return
	c.hold_at = spot
	p.go_duty(spot)


## He holds where he stands.
func _wait_here(c: Charge) -> void:
	var p := c.man as Person
	if p.mind in HOLD_FROM or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(p.ground_pos) > MOVE):
		c.hold_at = p.ground_pos
		p.go_duty(c.hold_at)


## The clear way nearest to `at` by the road (the first of `among` when no road is found).
func _nearest_way(at: Vector2, among: Array[int]) -> int:
	var best := among[0]
	var best_len := INF
	for i in among:
		var d := _road_length(at, ways[i].out)
		if d < best_len:
			best_len = d
			best = i
	return best


## The length of the grid's road from `a` to `b` (straight where there is none), uncached: the acolyte moves.
func _road_length(a: Vector2, b: Vector2) -> float:
	if crowd._grid == null:
		return a.distance_to(b)
	var total := 0.0
	var at := a
	for pt in crowd._grid.path(a, b):
		total += at.distance_to(pt)
		at = pt
	return total + at.distance_to(b)


## The points along his next `ahead` units of road from `from` to `to`, every half unit.
func _road_ahead(from: Vector2, to: Vector2, ahead := HALT_AHEAD) -> Array[Vector2]:
	var pts: Array[Vector2] = [from]
	var left := ahead
	var at := from
	var path: PackedVector2Array = crowd._grid.path(from, to) if crowd._grid != null else PackedVector2Array([to])
	for pt in path:
		var seg := at.distance_to(pt)
		while seg > 0.001 and left > 0.0:
			var step := minf(0.5, left)
			if step >= seg:
				break
			at = at.move_toward(pt, step)
			pts.append(at)
			seg -= step
			left -= step
		if left <= 0.0:
			break
		left -= seg
		at = pt
		pts.append(at)
	return pts


## A soldier on watch would see him on his next few steps: one stands within SIGHT + 1 of a point of the road ahead.
func _blocked_ahead(from: Vector2, to: Vector2, ahead := HALT_AHEAD) -> bool:
	var pts := _road_ahead(from, to, ahead)
	for v: Variant in _watchers():
		if not _looking(v):
			continue
		for pt in pts:
			if (v as Person).ground_pos.distance_to(pt) <= _sight_to(v as Person, pt) + 1.0:
				return true
	return false


## A soldier on watch is about to see him where he stands (within SIGHT + 1.5).
func _threat_close(at: Vector2) -> bool:
	for v: Variant in _watchers():
		if _looking(v) and (v as Person).ground_pos.distance_to(at) <= _sight_to(v as Person, at) + 1.5:
			return true
	return false


## A road from `from` to `to` that stays out of every soldier's sight (their circles are shut on the grid for one search), or empty.
func _road_round_sights(from: Vector2, to: Vector2) -> PackedVector2Array:
	var wg: WalkGrid = crowd._grid
	if wg == null:
		return PackedVector2Array()
	var shut: Array[Vector2i] = []
	var r := SIGHT + 0.5
	for v: Variant in _watchers():
		if not _looking(v):
			continue
		var centre := (v as Person).ground_pos
		var lo := wg.world_to_id(centre - Vector2(r, r))
		var hi := wg.world_to_id(centre + Vector2(r, r))
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				var id := Vector2i(x, y)
				if wg.grid.is_in_boundsv(id) and not wg.grid.is_point_solid(id) and wg.id_to_world(id).distance_to(centre) <= r \
						and wg.id_to_world(id).distance_to(from) > 1.0 and wg.id_to_world(id).distance_to(to) > 1.0:
					wg.grid.set_point_solid(id, true)
					shut.append(id)
	var road := wg.path(from, to)
	for id in shut:
		wg.grid.set_point_solid(id, false)
	return road


# --- hiding in a doorway ----------------------------------------------------------------------------------------------------------------

## He goes for the nearest doorway out of sight and hides there.
func _hide(c: Charge) -> void:
	if _clock < _hide_after:
		return
	var p := c.man as Person
	var best: Structure = null
	var best_door := Vector2.INF
	var best_d := HIDE_REACH
	for s: Structure in town._built:
		if not is_instance_valid(s) or s.destroyed or not RuinWish.fits(s, "house") or reserved_places.has(s) or _bad_houses.has(s):
			continue
		var d := s.center().distance_to(p.ground_pos)
		if d >= best_d:
			continue
		var door := _open_door(s, p.ground_pos)
		if door == Vector2.INF or _threat_close(door):
			continue
		best = s
		best_door = door
		best_d = d
	if best == null:
		_hide_after = _clock + HIDE_RETRY
		return
	_hide_house = best
	_door = best_door
	_door_for = 0.0
	# The walk there at his pace, and DOOR_TIMEOUT to spare: a far door is not given up mid-walk.
	_door_limit = DOOR_TIMEOUT + 1.5 * p.ground_pos.distance_to(best_door) / maxf(p.walk_speed, 0.05)
	_stall = 0.0
	_stall_at = p.ground_pos
	state = State.HIDDEN_IN_DOOR
	_detour = PackedVector2Array()
	c.hold_at = _door
	p.go_duty(_door)


## On his way to the doorway: at it, he goes in.
func _step_to_door(c: Charge) -> void:
	var p := c.man as Person
	if _hide_house == null or not is_instance_valid(_hide_house) or _hide_house.destroyed:
		_hide_house = null
		state = State.HIDING
		return
	if p.ground_pos.distance_to(_door) <= 0.9:
		_take_inside(p, _hide_house)
		_hid_for = 0.0
		return
	if p.mind != Person.Mind.DUTY or p.anchor.distance_to(_door) > MOVE:
		p.go_duty(_door)
	# A door he cannot reach (a crowd, a fire, rubble, a fright): no stall, no timeout, no standing in sight -- he gives the house up and the tiers run again.
	_door_for += TICK
	if p.ground_pos.distance_to(_stall_at) > 0.3:
		_stall_at = p.ground_pos
		_stall = 0.0
	else:
		_stall += TICK
	if _stall >= STALL or _door_for >= _door_limit or _threat_close(_door):
		_bad_houses.append(_hide_house)
		_hide_house = null
		state = State.HIDING
		_replans = 3
		_stall = 0.0
		_stall_at = p.ground_pos
		_wait_here(c)


## Who finds him behind the door at `door`: the investigator standing at it, else a searcher not marching another (Tier 2's organized searches,
## Mission Cards §6.4); null for none.
func _finder_at(door: Vector2) -> Person:
	if _looking(investigator) and investigator.ground_pos.distance_to(door) <= _sight_to(investigator, door):
		return investigator
	for v: Variant in hunters:
		if _looking(v) and not _is_seizer(v) and (v as Person).ground_pos.distance_to(door) <= _sight_to(v as Person, door):
			return v as Person
	return null


## Indoors: found if the investigator stands at the door; he comes out as soon as a way is CLEAR and the road from the door is out of sight.
func _step_inside(c: Charge) -> void:
	var p := c.man as Person
	if _hide_house == null:
		return  # sheltering from a fright, as the base: nothing to do until he comes out
	var finder := _finder_at(_door)
	if finder != null:
		_bring_out(p, _door)
		_hide_house = null
		_seize(c, finder)
		return
	_hid_for += TICK
	if _hid_for >= HIDE_MIN and _focus == _quarry:
		_inv_pursuing = false  # he is out of sight again: the investigator searches (spec: while the acolyte hides)
	var clear := clear_ways()
	if _hid_for < HIDE_MIN or clear.is_empty() or (_threat_close(_door) and _hid_for < INDOOR_MAX):
		return
	var order: Array[int] = []
	order.assign(clear)
	order.sort_custom(func(a: int, b: int) -> bool: return _road_length(_door, ways[a].out) < _road_length(_door, ways[b].out))
	var way := -1
	for i in order:
		if not _blocked_ahead(_door, ways[i].out, OUT_AHEAD):
			way = i
			break
	if way < 0:
		if _hid_for < INDOOR_MAX:
			return  # a watcher stands near every road: he waits, but not for ever
		way = order[0]
	target = way
	_bring_out(p, _door)
	_hide_house = null
	state = State.HIDING
	_stall = 0.0
	_stall_at = Vector2.INF
	_replans = 0
	c.hold_at = _door
	p.go_duty(_door)


# --- the bolt ---------------------------------------------------------------------------------------------------------------------------

## A startle within BOLT_REACH: he bolts unless the god's hand is on him (no led-for-ever: GUIDED lasts the linger).
func _startle(gap: float) -> void:
	if bolting or escaped or taken or held or bound_by != null or not _alive(charge) or charge.inside or _guided():
		return
	if gap <= BOLT_REACH:
		_start_bolt(true)


## He runs, past fear, for the nearest CLEAR way, else the nearer way (a seen man is still seized).
func _start_bolt(say: bool) -> void:
	if bolting or held or not _alive(charge) or _guided():
		return
	var all: Array[int] = []
	for i in ways.size():
		all.append(i)
	var clear := clear_ways()
	if clear.is_empty() and not charge.inside:
		# Both gates watched: a run would end in a soldier's hands at the gate, so he makes for a doorway near him instead, as the player sees him do;
		# the investigator must find that door (L-R27). With none in reach he runs as before.
		if state == State.HIDDEN_IN_DOOR:
			return  # on his way to a doorway already
		var was := state
		_hide(_first())
		if state == State.HIDDEN_IN_DOOR:
			if say:
				rules.banner.emit("HE RUNS TO HIDE")
			return
		state = was
	_bolt_way = _nearest_way(charge.ground_pos, clear if not clear.is_empty() else all)
	target = _bolt_way
	bolting = true
	state = State.BOLTING
	_detour = PackedVector2Array()
	_stall = 0.0
	_stall_at = charge.ground_pos
	_sound(&"msn_bolt", charge.ground_pos)
	if say:
		rules.banner.emit("HE BOLTS FOR THE %s" % ways[_bolt_way].label)
	_run_for_it(_first())


## While he bolts: on duty for the way's out, a fright not sending him indoors or off his run.
func _run_for_it(c: Charge) -> void:
	var p := c.man as Person
	var at := ways[_bolt_way].out if _bolt_way >= 0 else exit_at
	p.fearless_left = maxf(p.fearless_left, BOUND_HOLD)
	if p.inside or p.held_by_god() or c.held:
		return
	c.hold_at = at
	if p.mind != Person.Mind.DUTY or p.anchor.distance_to(at) > MOVE:
		p.go_duty(at)


# --- the investigator ---------------------------------------------------------------------------------------------------------------------

## The three doorways he searches (the houses with the least detour between the Temple's door and the fountain, none within BOLT_REACH + 1 of the fountain
## -- he would bolt at the door itself -- nearest the Temple first).
func _plan_search() -> void:
	_search.clear()
	_legs.clear()
	var picks: Array[Dictionary] = []
	var home := _inv_from()
	var base := home.distance_to(charge_start)
	for s: Structure in town._built:
		if not is_instance_valid(s) or s.destroyed or not RuinWish.fits(s, "house") or reserved_places.has(s):
			continue
		var door := _open_door(s, home)
		if door == Vector2.INF or door.distance_to(charge_start) <= BOLT_REACH + 1.0:
			continue
		picks.append({"at": door, "s": s, "cost": home.distance_to(door) + door.distance_to(charge_start) - base})
	picks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.cost) < float(b.cost))
	var chosen: Array[Dictionary] = []
	for pk in picks:
		var apart := true
		for o in chosen:
			apart = apart and (o.at as Vector2).distance_to(pk.at) > 3.0
		if apart:
			chosen.append(pk)
		if chosen.size() >= SEARCH_DOORS:
			break
	chosen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return home.distance_to(a.at) < home.distance_to(b.at))
	var from := home
	for pk in chosen:
		_search.append({"at": pk.at, "s": pk.s})
		_legs.append(road_len(from, pk.at))
		from = pk.at
	_legs.append(road_len(from, charge_start))
	_search_i = 0
	_search_left = SEARCH_EACH


## He is on the move or out of his hiding place: he goes after the acolyte for good.
func _acolyte_afoot() -> bool:
	if state == State.GUIDED:
		return _alive(charge) and charge.ground_pos.distance_to(charge_start) > GUIDE_AFOOT  # led a step is not leaving: he must have walked
	return state == State.SETTING_OUT or state == State.BOLTING


## One frame of the investigator: search the doorways, then walk to the acolyte; pursue once he is afoot. Held by the god, seizing or taken by the
## town, he is let be.
func _step_investigator(delta: float) -> void:
	var q := _pick_quarry()
	if q < 0:
		return
	var was := _look_at(q)
	_step_investigator_one(delta)
	_look_at(was)


## The charge the investigator is after (Mission Cards §6.4): on a night of one, him. Of many: none while the investigator marches one back; the
## one he is after while that one is in play, free and afoot; else the nearest free one afoot; else the one he was after while still free; else the
## nearest free one. A change of quarry starts him searching again (he pursues once the new one is afoot).
func _pick_quarry() -> int:
	if _lambs.is_empty():
		return 0
	if _is_seizer(investigator) or not _alive(investigator):
		return -1
	var free: Array[int] = []
	for i in _live():
		if not charges[i].held:
			free.append(i)
	if free.is_empty():
		return -1
	var at := (investigator as Person).ground_pos
	var pick := -1
	if free.has(_quarry) and _afoot(_quarry):
		pick = _quarry
	if pick < 0:
		for i in free:
			if _afoot(i) and (pick < 0 or _dist_to(i, at) < _dist_to(pick, at)):
				pick = i
	if pick < 0 and free.has(_quarry):
		pick = _quarry
	if pick < 0:
		for i in free:
			if pick < 0 or _dist_to(i, at) < _dist_to(pick, at):
				pick = i
	if pick != _quarry:
		_quarry = pick
		_inv_pursuing = false
	return pick


## Charge `i` is afoot, as the investigator reads it (_acolyte_afoot()).
func _afoot(i: int) -> bool:
	var was := _look_at(i)
	var out := _acolyte_afoot()
	_look_at(was)
	return out


## How far charge `i` stands from `at` (INF when his body is gone).
func _dist_to(i: int, at: Vector2) -> float:
	return (charges[i].man as Person).ground_pos.distance_to(at) if _alive(charges[i].man) else INF


func _step_investigator_one(delta: float) -> void:
	var who: Variant = investigator
	if not _alive(who) or _resolved(_cur()) or _cur().held:
		return
	var inv := who as Person
	if inv.held_by_god() or inv.inside or not (inv.mind == Person.Mind.DUTY or inv.mind in POST_MINDS) or inv.corps != Person.Corps.NONE:
		return
	if not _inv_pursuing and _acolyte_afoot():
		_inv_pursuing = true
	_inv_retarget -= delta
	if _inv_pursuing:
		if _inv_retarget <= 0.0:
			_inv_retarget = RETARGET
			_inv_go(inv, _acolyte_spot())
		return
	if _search_i < _search.size():
		var spot: Vector2 = _search[_search_i].at
		if inv.ground_pos.distance_to(spot) > SEARCH_REACH:
			_inv_go(inv, spot)
		else:
			_search_left -= delta
			if _search_left <= 0.0:
				_search_i += 1
				_search_left = SEARCH_EACH
		return
	if _inv_retarget <= 0.0:
		_inv_retarget = RETARGET
		_inv_go(inv, _acolyte_spot())


## Where the investigator aims: the acolyte, or the door he is hiding behind.
func _acolyte_spot() -> Vector2:
	return _door if _hide_house != null and charge.inside else charge.ground_pos


## `p` is on duty for `at`, set again only when it has moved.
func _inv_go(p: Person, at: Vector2) -> void:
	if p.mind != Person.Mind.DUTY or p.anchor.distance_to(at) > MOVE:
		p.go_duty(at)


## The investigator's speed now (units per second).
func _inv_speed() -> float:
	return maxf(investigator.walk_speed, 0.05) if _alive(investigator) else 0.05


## Mission seconds until he finds the acolyte hiding -- comes within BOLT_REACH of him, when he bolts and is seized a moment on: the walk to the doorway he
## is at, the searching still to do, the walks between and the last one to the fountain; INF once he pursues, is gone or the acolyte is held. Only reads.
func find_eta() -> float:
	if not _inv_after_him() or _inv_pursuing or charges.is_empty() or _focus != _quarry or _resolved(_cur()) or _cur().held:
		return INF
	var v := _inv_speed()
	var t := 0.0
	var i := _search_i
	if i < _search.size():
		var spot: Vector2 = _search[i].at
		var near: bool = investigator.ground_pos.distance_to(spot) <= SEARCH_REACH
		var walk := 0.0
		if not near:
			walk = walk_left(investigator, spot) if investigator.has_goal() else _road_length(investigator.ground_pos, spot) / v
		t += (_search_left if near else walk + SEARCH_EACH)
		for k in range(i + 1, _search.size()):
			t += _legs[k] / v + SEARCH_EACH
		t += _legs[_legs.size() - 1] / v
	else:
		var at := _acolyte_spot()
		t += walk_left(investigator, at) if investigator.has_goal() else _road_length(investigator.ground_pos, at) / v
	return maxf(t - BOLT_REACH / v, 0.0) * mission_delta(1.0)


## Mission seconds until he catches the acolyte afoot: the road between them, less his sight, over how much faster he walks; INF when he gains
## nothing. Only reads.
func catch_eta() -> float:
	if not _alive(investigator) or not _alive(charge) or charges.is_empty() or _focus != _quarry or _resolved(_cur()):
		return INF
	var vi := _inv_speed()
	var gap := maxf(walk_left(investigator, charge.ground_pos) * vi - SIGHT, 0.0)
	var va := charge.walk_speed if (charge.has_goal() and not _cur().held and not charge.inside) else 0.0
	var closing := vi - va
	if closing <= 0.05:
		return INF
	return gap / closing * mission_delta(1.0)


# --- the board's face -------------------------------------------------------------------------------------------------------------------

## What the acolyte's tag says he is doing.
func _status() -> String:
	match state:
		State.SETTING_OUT, State.BOLTING:
			var w := target if target >= 0 else _bolt_way
			return "RUNS FOR THE %s" % ways[w].label if w >= 0 and w < ways.size() else "RUNS"
		State.HALTED:
			return "WAITS: PATROL AHEAD"
		State.HIDDEN_IN_DOOR:
			return "HIDES"
		State.GUIDED:
			return "WAITS WHERE YOU LEFT HIM"
		State.SEIZED:
			return "CAUGHT"
	return "WAITS: BOTH GATES WATCHED"


## His death loses when it leaves fewer faithful than the night needs (EscortObjective's "lamb"; one faithful at Tier 1): the house a faithful hides in is
## tagged ACOLYTE INSIDE - DO NOT DESTROY then (t2review A, with the Tier 2 count: a night of three needs two).
func loses_on_death(p: Person) -> bool:
	for c in charges:
		if c.man == p:
			return not _resolved(c) and charges.size() - lost_count() - 1 < need
	return false


func inside_name(_p: Person) -> String:
	return charge_label


## The map tags: the acolyte (each faithful), each way with its state, each seizer and the Temple, the investigator with his count, the searchers, and
## every soldier who would seize him.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	var live := _live()
	if live.is_empty() or ways.is_empty():
		return out
	for i in live:
		var was := _look_at(i)
		if held:
			out.append(MapTag.person(charge, MARK_WATCHED, charge_label + " - CAUGHT", true))
		elif charge.inside and _hide_house != null:
			out.append(MapTag.place(_door, MARK_CHARGE, charge_label + " - HIDES", 0.0, true))
		else:
			out.append(MapTag.person(charge, MARK_CHARGE, "%s - %s" % [charge_label, _status()], true))
		_look_at(was)
	for i in ways.size():
		var clear := way_clear(i)
		out.append(MapTag.place(ways[i].out, MARK_CLEAR if clear else MARK_WATCHED, ways[i].label + (" - CLEAR" if clear else " - WATCHED"), 0.0, true))
	var marched := false
	for i in live:
		var was := _look_at(i)
		if held and _alive(seizer):
			var back := march_eta(_cur())
			out.append(MapTag.person((seizer as Person), MARK_WATCHED, "TAKING HIM BACK" if back == INF else "TAKING HIM BACK - AT THE TEMPLE IN %s" % UiTheme.clock(back), true))
			marched = true
		_look_at(was)
	if marched:
		out.append(MapTag.place(return_to, MARK_WATCHED, return_label))
	var was_q := _look_at(_quarry)
	if _inv_after_him() and not _is_seizer(investigator) and not investigator.inside:
		var eta := catch_eta() if _inv_pursuing else find_eta()
		var words := "CATCHES HIM IN " if _inv_pursuing else "FINDS HIM IN "
		out.append(MapTag.person(investigator, MARK_WATCHED, "INVESTIGATOR" if eta == INF else "INVESTIGATOR - %s%s" % [words, UiTheme.clock(eta)], true))
	_look_at(was_q)
	for v: Variant in hunters:
		if _alive(v) and not _is_seizer(v) and not (v as Person).inside:
			out.append(MapTag.person((v as Person), MARK_WATCHED, "SEARCHER", true))
	for squad: Array in patrols:
		var named := false
		for v: Variant in squad:
			if _alive(v) and not _is_seizer(v) and not (v as Person).inside:
				out.append(MapTag.person((v as Person), MARK_WATCHED, "" if named else "PATROL"))
				named = true
	for v: Variant in watch:
		if _alive(v) and not _is_seizer(v) and not (v as Person).inside and not _forgotten(v):
			out.append(MapTag.person((v as Person), MARK_WATCHED))
	return out


## Whether the investigator is still after him: alive and not sent off the map (a banished one is no pursuer).
func _inv_after_him() -> bool:
	return _alive(investigator) and not is_leaving(investigator)


## The hint's phase: seized, pursued by the investigator, guided by the god, fleeing for a way, or hidden -- of the faithful the hint speaks for
## (_ui_lamb(): the most pressed).
func hint_phase() -> String:
	var was := _look_at(_ui_lamb())
	var out := _hint_phase_one()
	_look_at(was)
	return out


## The phases, most pressed first (the order _ui_lamb() ranks the faithful by).
const PHASE_RANK := ["seized", "pursued", "fleeing", "guided", "hidden", "hidden_safe"]


## The faithful the hint and the info card speak for (Mission Cards §6.4): the most pressed of those in play by PHASE_RANK, the first on a tie; the
## one charge on a night of one.
func _ui_lamb() -> int:
	if _lambs.is_empty():
		return 0
	var best := -1
	var rank := PHASE_RANK.size()
	for i in _live():
		var was := _look_at(i)
		var r := PHASE_RANK.find(_hint_phase_one())
		_look_at(was)
		if r >= 0 and r < rank:
			rank = r
			best = i
	return best if best >= 0 else 0


## The phase of the faithful looked at.
func _hint_phase_one() -> String:
	if escaped or taken or not _alive(charge):
		return ""
	if held:
		return "seized"
	if _focus == _quarry and _inv_pursuing and _inv_after_him() and catch_eta() < INF:
		return "pursued"
	if state == State.GUIDED:
		return "guided"
	if state == State.SETTING_OUT or state == State.BOLTING:
		return "fleeing"
	# Halted by a patrol (or on the way to a doorway) while a gate is CLEAR he is still making for it: his road is what is to be kept clear.
	if target >= 0 and (state == State.HALTED or state == State.HIDDEN_IN_DOOR) and not clear_ways().is_empty():
		return "fleeing"
	return "hidden" if _inv_after_him() and _focus == _quarry else "hidden_safe"


func hint_phases() -> PackedStringArray:
	return PackedStringArray(["hidden", "hidden_safe", "fleeing", "pursued", "guided", "seized"])


## The seconds the hint counts down: to the find while he hides, to the catch while he is pursued.
func hint_seconds() -> float:
	var was := _look_at(_ui_lamb())
	var out := 0.0
	match _hint_phase_one():
		"hidden":
			var e := find_eta()
			out = e if e < INF else 0.0
		"pursued":
			var e := catch_eta() if _inv_after_him() else INF
			out = e if e < INF else 0.0
		"seized":
			var e := march_eta(_cur())
			out = e if e < INF else 0.0
	_look_at(was)
	return out


## Why a cast that reached one of his helpers or foes did not count (read-only). A seal on a watcher leaves him seeing, a banished warden set down inside the
## walls walks back, a banish on the acolyte onto a watched way is seen; a kill reaching him is never wanted; a spark on a watcher runs him burning.
func why_not(key: String, at: Vector2) -> String:
	var near := 0
	for k in _live():
		if _dist_to(k, at) < _dist_to(near, at) or _resolved(charges[near]):
			near = k
	var was := _look_at(near)
	var out := _why_not_one(key, at)
	_look_at(was)
	return out


## Why not, for the faithful looked at (the one nearest the cast).
func _why_not_one(key: String, at: Vector2) -> String:
	if escaped or taken or not _alive(charge) or ways.is_empty():
		return ""
	if charge.inside:
		return collapse_why(key, at)  # t2review A: a cast that would bring his hiding house down on him
	var verbs := MissionVerbs.verbs_of(key)
	if held:
		return super.why_not(key, at)
	if "kill" in verbs and _may_kill(key, at, charge.ground_pos):
		return "DO NOT KILL"
	var seers: Array = []
	for v: Variant in _watchers():
		if _looking(v):
			seers.append(v)
	var burn := burn_why(key, at, seers)
	if burn != "":
		return burn
	if "banish" in verbs and _cast_reaches(key, at, charge.ground_pos):
		# Where the lift sets him down (the cast's own `to`, as the HUD asks after the cast is made): at a WATCHED way's out, the gate is watched.
		var fx := _this_cast(key, at)
		if fx != null and "to" in fx:
			var wi := _way_near(Vector2(fx.get("to")) + (charge.ground_pos - at))
			if wi >= 0 and not way_clear(wi):
				return "THE GATE IS WATCHED"
	if "seal" in verbs:
		for v: Variant in seers:
			if _cast_reaches(key, at, (v as Person).ground_pos):
				return "HE STILL SEES"
	return super.why_not(key, at)


## The tour: him (each faithful where he hides), the two gates, the investigator, the Temple (and its searchers' hour on a night that has them).
func tour() -> Array:
	var out := []
	if _lambs.is_empty():
		if _alive(charge):
			out.append([charge.ground_pos, "The runaway acolyte hides by %s." % hideout_name])
	else:
		for i in _live():
			out.append([(charges[i].man as Person).ground_pos, "One of the faithful hides by %s." % String(lamb_value(i, "hideout_name"))])
	for w in ways:
		out.append([w.mouth, "The %s. A soldier on watch there sees him." % w.label.capitalize()])
	if _alive(investigator):
		out.append([investigator.ground_pos, "The investigator sets out from %s at once." % (inv_start_name if inv_start_name != "" else "the Temple's door")])
	if hunt_at >= 0.0:
		out.append([return_to, "The Temple. At %s it sends searchers after them." % UiTheme.clock(hunt_at)])
	else:
		out.append([return_to, "The Temple, where a soldier takes him back."])
	return out


func _opening_banner() -> String:
	return "GET THE LOST LAMB OUT" if _lambs.is_empty() else "GET TWO OF THE FAITHFUL OUT" if need == 2 else "GET THE FAITHFUL OUT"


## The banners on a night of many speak of one faithful among them (Mission Cards §6.4); LostLambDirector's of the one lamb.
func _caught_banner() -> String:
	return super() if _lambs.is_empty() else "A FAITHFUL IS CAUGHT"


func _freed_banner() -> String:
	return super() if _lambs.is_empty() else "A FAITHFUL IS FREE"


func _taken_banner() -> String:
	return super() if _lambs.is_empty() else "A FAITHFUL IS TAKEN BACK"


func _escape_banner() -> String:
	return super() if _lambs.is_empty() else "A FAITHFUL IS OUT"


## The chase while he runs (any faithful) or the investigator pursues, or the searchers are out.
func music_mood() -> StringName:
	var run := false
	for i in _count():
		run = run or bool(lamb_value(i, "bolting"))
	if run or (_inv_pursuing and _alive(investigator)):
		return &"chase"
	return super.music_mood() if not hunters.is_empty() else &""


# --- read-only accessors for the Tier 1 wishes (Wish Rework spec §9; no behaviour change) ---------------------------------------------------

## The acolyte (null once he is out or his body is freed).
func acolyte() -> Person:
	return charge


## His drawn hiding place: where the night's layout set him down.
func hide_spot() -> Vector2:
	return charge_start


## The wishes' focus (Shared Wish Pool): his hiding place alone.
func wish_focus() -> Array[Vector2]:
	return focus_clean([hide_spot()] as Array[Vector2])


## The men hunting him: each warden, each patrolman and the investigator (spec §9's `hunters()`; EscortDirector's own `hunters` is the searchers'
## field, so the accessor is named for what they do). KeepAliveWish reads it once at bind() and keeps the men by instance id.
func pursuers() -> Array[Person]:
	var out: Array[Person] = []
	var all: Array = []
	for w in ways:
		all.append_array(w.watchers)
	for squad: Array in patrols:
		all.append_array(squad)
	all.append(investigator)
	for v: Variant in all:
		if is_instance_valid(v) and v is Person and not out.has(v):
			out.append(v as Person)
	return out


## Everyone the director appointed (Wish Rework C14): the acolyte, his hunters, the watch, the patrols and the searchers.
func appointed() -> Array[Person]:
	var out: Array[Person] = []
	var all: Array = [charge]
	for c in charges:
		all.append(c.man)  # (every faithful, Mission Cards §6.4; the one acolyte again on a night of one)
	all.append_array(pursuers())
	all.append_array(watch)
	for squad: Array in patrols:
		all.append_array(squad)
	all.append_array(hunters)
	for v: Variant in all:
		if is_instance_valid(v) and v is Person and not out.has(v):
			out.append(v as Person)
	return out


## The investigator is after him now: he has set out in pursuit and is on the errand and looking (not held by the god, blind, confused, indoors,
## sent off the map or dead). Searching the doorways is not pursuit.
func pursuing() -> bool:
	if not _lambs.is_empty():
		# (Mission Cards §6.4: every faithful) the investigator after any of them, or a searcher on the errand and looking
		for v: Variant in hunters:
			if _looking(v):
				return true
	return _inv_pursuing and is_instance_valid(investigator) and _looking(investigator)


## A seizer holds him now (any faithful, on a night of many).
func seized() -> bool:
	if not _lambs.is_empty():
		for c in charges:
			if c.held and not _resolved(c) and _alive(c.seizer):
				return true
	return held and _alive(seizer)


## The Lost Lamb's wishes are worded for one acolyte and bound to him (his friend, his shelter, "him" in every text): on a night of many faithful
## (Mission Cards §6.4) none of them is heard -- Descent drops one this answers false for, as a wish whose bind() fails. Every other def fits.
## Tuned before the wishes are heard (`faithful_count`, MissionDef.make_director()), so a night of many never hears them at all (ruling R11).
func wish_fits(def: WishDef) -> bool:
	return (faithful_count <= 1 and _lambs.is_empty()) or def == null or def.mission_id != "lost_lamb"


## What the director adds to the results: the Escort's, and the board's state.
func report() -> Dictionary:
	var out := super()
	out["ways_clear"] = clear_ways().size()
	out["investigator_alive"] = _alive(investigator)
	out["state"] = State.keys()[state]
	if not _lambs.is_empty():
		out["out_count"] = out_count()
		out["lost"] = lost_count()
	return out


## Where an info card's picture looks (Mission Info Panel): "acolyte" (blue, or red when caught), "way:<i>" (a way out, green while CLEAR, else red),
## "investigator", "patrol" and "searcher" (red). Only what the tags mark; {} once he is out, taken or dead. Of many faithful, the one the hint speaks for.
func info_spot(key: String) -> Dictionary:
	var was := _look_at(_ui_lamb())
	var out := _info_spot_one(key)
	_look_at(was)
	return out


func _info_spot_one(key: String) -> Dictionary:
	if escaped or taken or not _alive(charge) or ways.is_empty():
		return {}
	if key == "acolyte":
		if held:
			return {"at": charge.ground_pos, "people": [charge], "color": MARK_WATCHED}
		if charge.inside and _hide_house != null:
			return {"at": _door, "people": [], "color": MARK_CHARGE}
		return {"at": charge.ground_pos, "people": [charge], "color": MARK_CHARGE}
	if key.begins_with("way:"):
		var i := int(key.get_slice(":", 1))
		if i < 0 or i >= ways.size():
			return {}
		return {"at": ways[i].out, "people": [], "color": MARK_CLEAR if way_clear(i) else MARK_WATCHED}
	if key == "investigator":
		if _inv_after_him() and not _is_seizer(investigator) and not investigator.inside:
			return {"at": investigator.ground_pos, "people": [investigator], "color": MARK_WATCHED}
		return {}
	if key == "patrol":
		for squad: Array in patrols:
			for v: Variant in squad:
				if _alive(v) and not _is_seizer(v) and not (v as Person).inside:
					return {"at": (v as Person).ground_pos, "people": [v], "color": MARK_WATCHED}
		return {}
	if key == "searcher":
		for v: Variant in hunters:
			if _alive(v) and not _is_seizer(v) and not (v as Person).inside:
				return {"at": (v as Person).ground_pos, "people": [v], "color": MARK_WATCHED}
		return {}
	return super.info_spot(key)


# --- Mission Talk --------------------------------------------------------------------------------------------------------------------------

func talk_rows() -> Array:
	return LambScenes.ROWS


## Mission Talk: who is who tonight and which of TALK_MOMENTS are true now. Read only; MissionTalk adds its own moments.
func talk_cast(cast: TalkCast) -> void:
	if ways.is_empty():
		return
	var any_taken := charges.any(func(c: Charge) -> bool: return c.taken)
	cast.near[&"witness"] = return_to if any_taken or _talk_fell == Vector2.INF else _talk_fell
	if charges.size() > 1:
		cast.now[&"many"] = true
	var free := _talk_charges(cast)  # some faithful is still neither held, out, taken nor dead
	_talk_watch(cast, free)
	if rules.main_done or rules.won:
		# The row of two bystanders needs a place to be sought at: by the investigator, else at the Temple's door, where people stand.
		var by: Array = cast.people.get(&"investigator", [])
		cast.near[&"bystander"] = (by[0] as Person).ground_pos if not by.is_empty() else return_to
	elif out_count() > 0:
		cast.now[&"one_out"] = true


## The faithful and whoever holds one of them; true when one of them is still free. Once the night is lost by a taking back, `captor` is the
## man who delivered him; until then he and `caught` are of one seizure, the one nearest the eye.
func _talk_charges(cast: TalkCast) -> bool:
	var free := false
	var doors: Array[Vector2] = []
	var takers: Array = []
	var held_one: Charge = null
	for i in charges.size():
		var c := charges[i]
		if c.escaped:
			continue
		if c.taken:
			cast.now[&"taken"] = true
			takers.append(c.seizer)  # (his body may be freed by now: nothing more is read of him)
			continue
		if not _alive(c.man):
			cast.now[&"dead"] = true
			continue
		var man := c.man as Person
		if c.held:
			cast.now[&"seized"] = true
			if held_one == null or cast.eye != Vector2.INF \
					and man.ground_pos.distance_squared_to(cast.eye) < (held_one.man as Person).ground_pos.distance_squared_to(cast.eye):
				held_one = c
			continue
		free = true
		var at := man.ground_pos
		if man.inside and lamb_value(i, "_hide_house") != null:
			at = lamb_value(i, "_door")
			doors.append(at)
		cast.places.append(at)
		if not _talk_there(man):
			continue
		cast.put(&"other", man)
		if _talk_freed.has(man.get_instance_id()):
			cast.put(&"freed", man)
		match lamb_value(i, "state"):
			State.HIDING:
				_talk_is(cast, &"hiding", &"lamb", man)
			State.SETTING_OUT:
				_talk_is(cast, &"walking", &"walker", man)
			State.BOLTING:
				_talk_is(cast, &"bolting", &"walker", man)
			State.HALTED:
				_talk_is(cast, &"halted", &"halted", man)
			State.GUIDED:
				_talk_is(cast, &"guided", &"guided", man)
	if not doors.is_empty():
		cast.now[&"doorway"] = true
		cast.voice_near(&"hidden", doors)
	if not takers.is_empty() and (_lambs.is_empty() or lost_reason() != ""):
		for v: Variant in takers:
			if _talk_there(v) and (v as Person).ground_pos.distance_to(return_to) <= TALK_TEMPLE:
				cast.put(&"captor", v)
	elif held_one != null:
		if _talk_there(held_one.seizer, true):
			cast.put(&"captor", held_one.seizer)
		if _talk_there(held_one.man, true):
			cast.put(&"caught", held_one.man)
	return free


func _talk_is(cast: TalkCast, moment: StringName, role: StringName, who: Person) -> void:
	cast.now[moment] = true
	cast.put(role, who)


## The one the investigator is after is out of doors, free, and near enough to him to be seen.
func _talk_seen_by(inv: Person) -> bool:
	if _quarry >= charges.size():
		return false
	var c := charges[_quarry]
	return not c.held and not c.taken and _talk_there(c.man) and (c.man as Person).ground_pos.distance_to(inv.ground_pos) <= TALK_CHASE


## The Temple's men. Their moments are of the looking for him, so they need one who is still free.
func _talk_watch(cast: TalkCast, free: bool) -> void:
	var inv: Variant = investigator
	if _talk_there(inv) and not _forgotten(inv) and not _is_seizer(inv):
		cast.put(&"investigator", inv)
		if free and not _inv_pursuing and _looking(inv):
			cast.now[&"search"] = true
		# (pursuing() is true for Tier 2's searchers too: the words are the investigator's own chase)
		if free and _inv_pursuing and pursuing() and _looking(inv) and _talk_seen_by(inv as Person):
			cast.now[&"pursued"] = true
	for w in ways:
		for k in w.watchers.size():
			var v: Variant = w.watchers[k]
			if _talk_there(v, true) and _looking(v) and not _is_seizer(v) and (v as Person).ground_pos.distance_to(w.posts[k]) <= SIGHT + 1.0:
				cast.put(&"warden", v)
				if free:
					cast.now[&"guard"] = true
	for squad: Array in patrols:
		for v: Variant in squad:
			if _talk_there(v) and _looking(v) and not _is_seizer(v):
				cast.put(&"patrol", v)
				if free:
					cast.now[&"patrol"] = true
	for v: Variant in hunters:
		if _talk_there(v) and _looking(v) and not _is_seizer(v):
			cast.put(&"searcher", v)
			if free:
				cast.now[&"hunters"] = true
	var all: Array = [investigator]
	for w in ways:
		all.append_array(w.watchers)
	for squad: Array in patrols:
		all.append_array(squad)
	for v: Variant in all:
		if _talk_there(v, true) and _forgotten(v):
			_talk_is(cast, &"dreamt", &"dreamer", v as Person)
