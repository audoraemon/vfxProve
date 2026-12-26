extends Node
const BPX100 := preload("res://src/core/bench_prof.gd")
## Dev only (the town debug scene's --house-test): an interactive tester for House Life (docs/superpowers/specs/2026-12-01-kak-house-
## life-design.md). The town plays live (HouseLife.moving on); the mouse picks the dwelling or shelter under the cursor (outlined), and
## keys force one state on it, the way --capture-houses stages them (town_debug_houses.gd): night_indoors on its residents, the
## registry's dead/fled records, a danger landing beside it, a frightened or calm shelter, a collapse with people trapped. Gameplay code
## and saves are untouched (this node reads and writes people's flags only; it never touches kak_save.cfg or kak_settings.cfg).
## --house-test-selfcheck applies each key to one house, prints the picked house's line each time, and quits.
## Keys avoid town_debug's own (1-9 0 - pick a power, WASD pan, R rebuild, L look): counts are Shift+0..3, dead is K (D pans), scare is Z (S pans).

const HELP := "House tester keys (act on the house under the mouse; it stays picked when the mouse leaves it)
Shift+0 empty   Shift+1 few   Shift+2 half   Shift+3 full   (plain 0-3 still pick powers)
K dead family   F fled family   Z scare (a danger lands beside it)   P panic the shelter (shelters)
C fill the cathedral to 100%   T trap 2 inside and collapse it (dwellings; R rebuilds)   G go in / come out once
Backspace reset this house   H hide this panel   (D and S are WASD pan, so K and Z)"

var d: Node
var bf: Battlefield
var picked: Structure
var _forced := {}   ## Structure -> {"n": count inside, "show_out": false}
var _holds := {}    ## Structure -> Callable re-applied every frame (shelters, trapped, fled)
var _used := {}     ## people already put in a shelter by this tester
var _toggle := {}   ## Structure -> next G goes out (true) or in
var _label: Label
var _help: Label
var _outline: Outline
var _headless := DisplayServer.get_name() == "headless"
var _last_note := ""


## The picked house's outline, in the space the houses are drawn in.
class Outline extends Node2D:
	var poly := PackedVector2Array()

	func _draw() -> void:
		var t__ := BPX100.begin()
		_draw__raw()
		BPX100.add(&"d:town_debug_house_test/in", t__)
		BPX100.count(&"nd:town_debug_house_test/in")


	func _draw__raw() -> void:
		if poly.size() > 1:
			draw_polyline(poly, Color(1.0, 0.85, 0.3, 0.35), 5.0)
			draw_polyline(poly, Color(1.0, 0.9, 0.4, 0.95), 2.0)


func start(dbg: Node, selfcheck: bool) -> void:
	d = dbg
	bf = d._bf
	name = "HouseTest"
	d.add_child(self)
	HouseLife.moving = true
	_label = bf.add_debug_label()
	_label.position = Vector2(6, 112)
	_help = bf.add_debug_label()
	_help.position = Vector2(6, 150)
	_help.text = HELP
	_help.visible = not selfcheck
	if selfcheck:
		_selfcheck()


func _reg() -> HouseRegistry:
	return d._town.houses if is_instance_valid(d._town) else null


func _life() -> HouseLife:
	return d._town.house_life if is_instance_valid(d._town) else null


func _crowd() -> Crowd:
	return d._crowd


func _find(cls: Variant) -> Node:
	for n in d._town._look_nodes:
		if is_instance_valid(n) and is_instance_of(n, cls):
			return n
	return null


func _process(_dt: float) -> void:
	var t__ := BPX100.begin()
	_process__raw(_dt)
	BPX100.add(&"p:town_debug_house_test", t__)


func _process__raw(_dt: float) -> void:
	var reg := _reg()
	if reg == null:
		_label.text = "House tester: no House Life in this look (start with --look=day or --look=night)"
		return
	if picked != null and not is_instance_valid(picked):
		picked = null
	if not _headless:
		var s := _house_under(bf.mouse_ground())
		if s != null:
			picked = s
	for s: Structure in _forced.keys():
		if is_instance_valid(s):
			_apply(s, _forced[s])
	for s: Structure in _holds.keys():
		if is_instance_valid(s):
			(_holds[s] as Callable).call()
	_update_outline()
	_label.text = hud_text()


## The house whose drawn outline (or footprint) holds the ground point; the nearest to the viewer when several do.
func _house_under(g: Vector2) -> Structure:
	var reg := _reg()
	var at := Iso.ground_to_screen(g)
	var best: Structure = null
	var best_y := -INF
	for s in reg.houses():
		if s.destroyed and not reg.is_dwelling(s):
			continue
		var hit := s.footprint.grow(0.15).has_point(g)
		if not hit:
			var poly: PackedVector2Array = TownDecor._silhouette(s.footprint, s.height)
			hit = poly.size() > 2 and Geometry2D.is_point_in_polygon(at, poly)
		if hit:
			var y := Iso.ground_to_screen(s.center()).y
			if y > best_y:
				best_y = y
				best = s
	return best


func _update_outline() -> void:
	var host: Node = null
	var hov := _find(HouseHover)
	if hov != null:
		host = hov.get_parent()
	if host == null:
		host = d._town
	if _outline == null or _outline.get_parent() != host:
		if _outline != null:
			_outline.queue_free()
		_outline = Outline.new()
		_outline.z_index = 6
		_outline.z_as_relative = false
		host.add_child(_outline)
	if picked == null:
		_outline.poly = PackedVector2Array()
	else:
		var poly: PackedVector2Array = TownDecor._silhouette(picked.footprint, picked.height).duplicate()
		poly.append(poly[0])
		_outline.poly = poly
	_outline.queue_redraw()


func hud_text() -> String:
	var reg := _reg()
	var t := "HOUSE TESTER   (H: keys)"
	if picked == null:
		return t + "\nno house picked: rest the mouse on a house or shelter" + _note()
	var s := picked
	var life := _life()
	var kind := "shelter" if reg.is_shelter(s) and not reg.is_dwelling(s) else "dwelling"
	var smoke := -1
	if d._town.smoke != null:
		smoke = d._town.smoke.level_of(s)
	var slots := HouseLife.slots_of(s)
	var st: String = HouseRegistry.State.keys()[reg.state(s)]
	var forced := "  [forced]" if _forced.has(s) or _holds.has(s) else ""
	var label := String(s.art_tag if s.art_tag != &"" else s.role)
	t += "\n%s %s #%d  at (%.1f, %.1f)%s" % [kind, label if label != "" else "house", s.get_instance_id() % 1000, s.footprint.position.x, s.footprint.position.y, forced]
	t += "\nstate %s   inside %d / %d   lit %d / %d   smoke %s   trapped %d" % [st, reg.inside(s), reg.capacity(s),
		reg.lit(s, slots), slots, "-" if smoke < 0 else str(smoke), reg.trapped(s)]
	if life != null and life._by.has(s):
		var r: HouseLife.Rec = life._by[s]
		if r.fear_t >= 0.0:
			t += "   FEAR %.1f s" % r.fear_t
		if r.fright:
			t += "   FRIGHTENED"
		if r.cathedral:
			t += "   CATHEDRAL"
	return t + _note()


func _note() -> String:
	return "\n" + _last_note if _last_note != "" else ""


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.physical_keycode
	var shift: bool = event.shift_pressed
	var ctrl: bool = event.ctrl_pressed or event.alt_pressed or event.meta_pressed
	if ctrl:
		return
	var key := ""
	if shift and k in [KEY_0, KEY_1, KEY_2, KEY_3]:
		key = str(k - KEY_0)
	elif not shift:
		match k:
			KEY_K: key = "K"
			KEY_F: key = "F"
			KEY_Z: key = "Z"
			KEY_P: key = "P"
			KEY_C: key = "C"
			KEY_T: key = "T"
			KEY_G: key = "G"
			KEY_H: key = "H"
			KEY_BACKSPACE: key = "BS"
	if key == "":
		return
	get_viewport().set_input_as_handled()  # Shift+0..3 must not also pick a power
	act(key)


## Applies one key to the picked house; sets the note line.
func act(key: String) -> void:
	_last_note = ""
	var reg := _reg()
	if key == "H":
		_help.visible = not _help.visible
		return
	if reg == null:
		return
	if key == "C":
		var temple := _temple()
		if temple == null:
			_last_note = "C: no cathedral in this town"
			return
		picked = temple
		_fill_shelter(temple, ShelterManager.capacity(temple), false)
		return
	var s := picked
	if s == null or not is_instance_valid(s):
		_last_note = "pick a house first (rest the mouse on it)"
		return
	var shelter := reg.is_shelter(s) and not reg.is_dwelling(s)
	match key:
		"0", "1", "2", "3":
			var share: float = [0.0, 0.34, 0.5, 1.0][int(key)]
			if shelter:
				_unforce(s)
				if share > 0.0:
					_fill_shelter(s, maxi(1, int(round(ShelterManager.capacity(s) * share))), false)
			else:
				if reg.state(s) in [HouseRegistry.State.DEAD, HouseRegistry.State.FLED]:
					_last_note = "this family is dead or fled for good (R rebuilds the town)"
					return
				var cap := reg.capacity(s)
				var n := 0
				if share >= 1.0:
					n = cap
				elif share > 0.0:
					n = 1 if share < 0.4 else maxi(1, int(round(cap * share)))
				_holds.erase(s)
				_forced[s] = {"n": n, "show_out": false}
		"K":
			if shelter:
				_last_note = "K: dwellings only"
				return
			_forced.erase(s)
			_holds.erase(s)
			for p in reg.residents(s):
				p.night_indoors = false
				p.inside = false
				p.die(&"fire")
				p.visible = false
		"F":
			if shelter:
				_last_note = "F: dwellings only"
				return
			_forced.erase(s)
			for p in reg.residents(s):
				p.night_indoors = false
				p.inside = false
				p.visible = false
				_crowd().escaped.emit(p)
			_holds[s] = func() -> void:
				for p in reg.residents(s):
					p.visible = false
		"Z":
			var pts: Array[Vector2] = [s.center()]
			_crowd().danger_landed.emit("housetest", pts, 2.0)
			if reg.state(s) in [HouseRegistry.State.EMPTY, HouseRegistry.State.DEAD, HouseRegistry.State.FLED]:
				_last_note = "Z: nobody home to be scared (fear needs FEW, HALF or FULL; try Shift+3 first)"
		"P":
			if not shelter:
				_last_note = "P: shelters only"
				return
			_unforce(s)
			_fill_shelter(s, maxi(1, int(ceil(ShelterManager.capacity(s) * 0.6))), true)
		"T":
			_trap(s)
		"G":
			_go(s)
		"BS":
			_reset(s)


func _temple() -> Structure:
	var reg := _reg()
	if picked != null and is_instance_valid(picked) and reg.is_shelter(picked) and (picked.role == &"temple" or picked.kind == Structure.Kind.TEMPLE):
		return picked
	for s in reg.houses():
		if reg.is_shelter(s) and not reg.is_dwelling(s) and (s.role == &"temple" or s.kind == Structure.Kind.TEMPLE):
			return s
	return null


## Fills a shelter with `n` citizens (calm or frightened) and holds them there (as --capture-houses' _shelter()).
func _fill_shelter(s: Structure, n: int, frightened: bool) -> void:
	var crowd := _crowd()
	var reg := _reg()
	_unforce(s)
	if crowd.shelters == null or not crowd.shelters.shelters.has(s):
		_last_note = "this building is no shelter"
		return
	var e: Dictionary = crowd.shelters.shelters[s]
	var who: Array = []
	for p in crowd.citizens:
		if who.size() >= n:
			break
		if is_instance_valid(p) and p.is_alive() and not _used.has(p.get_instance_id()) and not p.inside \
				and reg.house_of(p) != null and not reg.house_of(p).destroyed:
			who.append(p)
			_used[p.get_instance_id()] = true
	e.inside = who
	for p in who:
		p.inside = true
		p.visible = false
		p.ground_pos = s.center()
		crowd.shelters._calm.erase(p.get_instance_id())
		if not frightened:
			crowd.shelters._calm[p.get_instance_id()] = true
	_holds[s] = func() -> void:
		e.clear = 0.0
		for p in who:
			if is_instance_valid(p):
				p.inside = true
				p.visible = false
				p.mind = Person.Mind.SHELTER if frightened else Person.Mind.CALM


## Lets go of whatever this tester holds in `s` (people walk home again).
func _unforce(s: Structure) -> void:
	var reg := _reg()
	_forced.erase(s)
	if _holds.has(s):
		_holds.erase(s)
		if reg.is_shelter(s) and not reg.is_dwelling(s) and _crowd().shelters != null and _crowd().shelters.shelters.has(s):
			var e: Dictionary = _crowd().shelters.shelters[s]
			for p in e.inside:
				if is_instance_valid(p):
					p.inside = false
					p.visible = true
					p.mind = Person.Mind.CALM
					_used.erase(p.get_instance_id())
			e.inside = []


func _reset(s: Structure) -> void:
	var reg := _reg()
	var fled := reg.state(s) == HouseRegistry.State.FLED
	_unforce(s)
	_holds.erase(s)
	_toggle.erase(s)
	for p in reg.residents(s):
		if p.is_alive():
			p.night_indoors = false
			p.rest_indoors = false
			p.inside = false
			p.visible = true
	var life := _life()
	if life != null and life._by.has(s):
		var r: HouseLife.Rec = life._by[s]
		r.fear_t = -1.0
	if fled or s.destroyed or reg.state(s) == HouseRegistry.State.DEAD:
		_last_note = "reset: the people are back in the world, but a dead, fled or fallen family stays so (R rebuilds)"


## Collapses a dwelling with two of its people trapped under it and no squad to dig (as --capture-houses' trapped dust).
func _trap(s: Structure) -> void:
	var reg := _reg()
	var crowd := _crowd()
	if not reg.is_dwelling(s) or s.destroyed or crowd.rescue == null:
		_last_note = "T: a standing dwelling only (R rebuilds the town after a collapse)"
		return
	var folk: Array = []
	for p in reg.residents(s):
		if p.is_alive() and folk.size() < 2:
			folk.append(p)
	if folk.is_empty():
		_last_note = "T: nobody lives here to trap"
		return
	_forced.erase(s)
	crowd.rescue.squads.clear()
	s.destroy(s.center(), &"stone")
	await get_tree().create_timer(0.5).timeout
	crowd.rescue.trap(folk, s)
	_holds[s] = func() -> void:
		for t: Dictionary in crowd.rescue.trapped:
			if t.site == s:
				t.left = 100.0
	_last_note = "trapped %d under the ruin (dust rises); R rebuilds" % folk.size()


## G: a resident goes in, then the next press comes out (the door opens each time).
func _go(s: Structure) -> void:
	var reg := _reg()
	var who: Person = null
	var folk := reg.residents(s)
	if not folk.is_empty():
		who = folk[0]
	elif not _crowd().citizens.is_empty():
		who = _crowd().citizens[0]
	if who == null:
		_last_note = "G: nobody to send through the door"
		return
	var out: bool = _toggle.get(s, false)
	if out:
		reg.came_out.emit(s, who)
	else:
		reg.went_in.emit(s, who)
	_toggle[s] = not out


func _apply(s: Structure, f: Dictionary) -> void:
	var reg := _reg()
	var i := 0
	for p in reg.residents(s):
		if not p.is_alive():
			continue
		if i < int(f.n):
			p.night_indoors = true
			p.inside = true
			p.visible = false
		else:
			p.night_indoors = false
			p.rest_indoors = false
			p.inside = false
			p.visible = false
		i += 1


# --- Scripted check ---------------------------------------------------------

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _selfcheck() -> void:
	await get_tree().create_timer(TownFloor.BAND_DELAY + 2.0).timeout
	var reg := _reg()
	if reg == null:
		print("house-test selfcheck: no House Life in this look")
		await bf.quit(1)
		return
	var dw := reg.houses().filter(func(s: Structure) -> bool: return reg.is_dwelling(s) and not s.destroyed and reg.capacity(s) >= 4 and not reg.residents(s).is_empty())
	var shelters := reg.houses().filter(func(s: Structure) -> bool: return reg.is_shelter(s) and not reg.is_dwelling(s))
	print("house-test selfcheck: %d dwellings (cap>=4), %d shelters, look %s" % [dw.size(), shelters.size(), "night" if d._town.look == Town.Look.NIGHT else "day"])
	var fails := 0
	picked = dw[0]
	print("-- dwelling ", picked.name)
	for k in ["0", "1", "2", "3", "Z", "G", "G", "0", "BS"]:
		act(k)
		await _frames(30)
		print("[%s] %s" % [k, hud_text().replace("\n", " | ")])
	picked = dw[1]
	for k in ["K"]:
		act(k)
		await _frames(30)
		print("[%s] %s" % [k, hud_text().replace("\n", " | ")])
		if reg.state(picked) != HouseRegistry.State.DEAD:
			fails += 1
	picked = dw[2]
	act("F")
	await _frames(30)
	print("[F] %s" % hud_text().replace("\n", " | "))
	if reg.state(picked) != HouseRegistry.State.FLED:
		fails += 1
	picked = dw[3]
	act("T")
	await _frames(240)
	print("[T] %s | dust %d" % [hud_text().replace("\n", " | "), _life().dust_count()])
	if reg.trapped(picked) <= 0:
		fails += 1
	var sh: Structure = null
	for s: Structure in shelters:
		if s != _temple():
			sh = s
			break
	if sh != null:
		picked = sh
		print("-- shelter ", sh.name)
		for k in ["3", "P", "1", "0"]:
			act(k)
			await _frames(30)
			print("[%s] %s" % [k, hud_text().replace("\n", " | ")])
	picked = dw[4] if dw.size() > 4 else dw[0]
	act("C")
	await _frames(40)
	print("[C] %s" % hud_text().replace("\n", " | "))
	act("H")
	print("help visible: ", _help.visible)
	print("house-test selfcheck: done, %d hard failures" % fails)
	await bf.quit(1 if fails > 0 else 0)
