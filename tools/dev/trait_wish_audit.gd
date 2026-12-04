extends SceneTree
## Dev (Civilization Traits step 2, Task 9): the trait wishes' fallback audit. For every Tier 3-5 board mission (TierBook.MISSIONS[2..4]), every
## trait the mission's tags and the town allow (TraitBook's own filters), every wish in that trait's options (WishBook.trait_options()) and the
## mission seeds 1-3, the night is started as the tests start one (a board night, the wish seed Descent.seed_for(night, id), night 0 by default, the trait forced, the
## trait's wish forced to be that one wish alone), and the TSV says whether that wish was heard or fell back to the trait's other
## options / an ordinary wish. Columns: city, mission, trait, wish, seed, heard|fallback, note (the Descent's notes, or the reason).
## Curfew nights also write <out>.curfew.tsv: the trait's counts with the real wish heard against the same night with the wish
## neutralised (share kept indoors of the eligible, the beats' walkers against twice their own) and a verdict.
## Aldermere only (ruling R2): the Capital has no trait night today -- a non-Aldermere board night gets a Descent only on a God Night, and
## God Nights carry no traits (Mission.has_descent(), Mission._trait_defs()) -- so --city=capital writes no rows.
## Usage: godot --headless --path . -s res://tools/dev/trait_wish_audit.gd -- --out=<file.tsv> [--city=aldermere|capital]
##        [--only=<mission id>] [--seeds=1,2,3] [--nights=0,1,2] [--shard=k/n] (night 0 by default: Descent.seed_for(night, id))

const LOADOUT := ["heaven", "tsunami", "cinder", "nova"]
const SHARE_SLACK := 0.02


## A trait wish the town never gives (the neutral wish of the Curfew baseline).
class NoWish extends Wish:
	func choose(_crowd: Crowd, _town: Town, _rng: RandomNumberGenerator, _taken: Array) -> bool:
		return false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := Battlefield.arg_value(args, "--out")
	var city := Battlefield.arg_value(args, "--city")
	var only := Battlefield.arg_value(args, "--only")
	var seeds: Array[int] = [1, 2, 3]
	if Battlefield.arg_value(args, "--seeds") != "":
		seeds.clear()
		for s in Battlefield.arg_value(args, "--seeds").split(","):
			seeds.append(int(s))
	var nights: Array[int] = [0]
	if Battlefield.arg_value(args, "--nights") != "":
		nights.clear()
		for n in Battlefield.arg_value(args, "--nights").split(","):
			nights.append(int(n))
	if city != "" and city != "aldermere" and city != "capital":
		print("AUDIT unknown --city=%s (aldermere or capital)" % city)
		quit(2)
		return
	if out == "":
		print("AUDIT needs --out=<file.tsv>")
		quit(2)
		return
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f == null:
		print("AUDIT cannot write %s" % out)
		quit(2)
		return
	f.store_line("city\tmission\ttrait\twish\tnight\tseed\tresult\tnote")
	if city == "capital":
		print("AUDIT capital: no trait night today (Mission.has_descent(): a non-Aldermere board night has a Descent only on a God Night, and God Nights carry no traits) -- no rows")
		f.close()
		quit(0)
		return
	var cf := FileAccess.open(out.get_basename() + ".curfew.tsv", FileAccess.WRITE)
	cf.store_line("mission\tnight\twish\tseed\theld\tleft\tshare\town\twalking\tpatrols\tbase_share\tbase_own\tbase_walking\tverdict")
	var shard := Battlefield.arg_value(args, "--shard").split("/")  # k/n: this run takes every n-th (mission, trait, wish)
	var combo := 0
	var rows := 0
	var fell := 0
	var curfew_breaks := 0
	var heard_somewhere := {}
	var known := {}
	City.use(&"aldermere")
	for tier_at in [2, 3, 4]:
		for id: String in TierBook.MISSIONS[tier_at]:
			if only != "" and id != only:
				continue
			var tags := TierBook.board(id).mission_tags
			for tr in TraitBook.pool():
				if TraitBook._clashes(tr, tags) or not TraitBook._given(tr, City.by_id(&"aldermere")):
					continue
				for wd in WishBook.trait_options(tr.id, tags):
					known[wd.id] = true
					combo += 1
					if shard.size() == 2 and (combo % int(shard[1])) != int(shard[0]):
						continue
					for night in nights:
						for sd in seeds:
							var one: Array[WishDef] = [wd]
							var m := await _start(id, tr, one, sd, night)
							var d: Descent = m._descent
							var heard := false
							for w in d.wishes:
								heard = heard or w.def == wd
							var note := "; ".join(PackedStringArray(d.notes))
							if heard:
								heard_somewhere[wd.id] = true
							else:
								fell += 1
							if d.def.mission_tags != tags:
								note += " [TAGS DIFFER %s vs %s]" % [d.def.mission_tags, tags]
							f.store_line("aldermere\t%s\t%s\t%s\t%d\t%d\t%s\t%s" % [id, tr.id, wd.id, night, sd, "heard" if heard else "fallback", note])
							rows += 1
							if tr.id == "curfew":
								var line := await _curfew_line(m, id, wd, sd, night)
								cf.store_line(line.row)
								curfew_breaks += 1 if line.verdict.begins_with("BREAK") else 0
							await _free(m)
				f.flush()
				cf.flush()
	var nowhere := []
	for wid in known:
		if not heard_somewhere.has(wid):
			nowhere.append(wid)
	nowhere.sort()
	f.store_line("# rows=%d fallback=%d heard_nowhere=%s curfew_breaks=%d" % [rows, fell, nowhere, curfew_breaks])
	f.close()
	cf.close()
	print("AUDIT done rows=%d fallback=%d heard_nowhere=%s curfew_breaks=%d" % [rows, fell, nowhere, curfew_breaks])
	quit(0)


## Night number `night` of the board mission `id` (wish seed Descent.seed_for(night, id)) with `tr` forced and `wishes` its options, started on crowd seed `sd`.
func _start(id: String, tr: TraitDef, wishes: Array[WishDef], sd: int, night: int) -> Mission:
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = id
	m.board = true
	m.wish_seed = Descent.seed_for(night, id)
	m.traits_mode = "none"
	var defs: Array[TraitDef] = [tr]
	m.forced_trait_defs = defs
	m.forced_trait_wishes = {tr.id: wishes}
	root.add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(PackedStringArray(LOADOUT), sd)
	return m


func _free(m: Mission) -> void:
	m.queue_free()
	await process_frame


## The Curfew counts of `m` (spec §5.2) as the night's own tests read them: the share kept at home of the eligible, and the street beats
## walked by twice their own walkers. With the real wish heard, then the same night with the wish neutralised.
func _curfew_line(m: Mission, id: String, wd: WishDef, sd: int, night: int) -> Dictionary:
	var real := _curfew_counts(m)
	var tr := m._descent.traits[0]
	var none: Array[WishDef] = [WishDef.make("no_wish", "", "sign", 0, NoWish).for_trait("curfew", &"devotion", "")]
	var b := await _start(id, tr.def, none, sd, night)
	var base := _curfew_counts(b)
	await _free(b)
	var ok := _holds(real)
	var base_ok := _holds(base)
	var verdict := "ok"
	if not ok and base_ok:
		verdict = "BREAK (the wish breaks a count the plain night keeps)"
	elif not ok:
		verdict = "short (the plain night short too)"
	var row := "%s\t%d\t%s\t%d\t%d\t%d\t%.3f\t%d\t%d\t%d\t%.3f\t%d\t%d\t%s" % [id, night, wd.id, sd, real.held, real.left, real.share, real.own,
		real.walking, real.patrols, base.share, base.own, base.walking, verdict]
	return {"row": row, "verdict": verdict}


## Half the eligible are kept (within SHARE_SLACK, or nobody to keep) and the beats are walked by CURFEW_PATROL times their own, or the
## spare soldiers ran out (walking below twice own is then not the wish's doing; the baseline says).
func _holds(c: Dictionary) -> bool:
	var share_ok: bool = c.held > 0 and absf(c.share - CurfewTrait.CURFEW_INDOORS) <= SHARE_SLACK
	var beats_ok: bool = c.own > 0 and c.walking == roundi(c.own * CurfewTrait.CURFEW_PATROL)
	return share_ok and beats_ok


func _curfew_counts(m: Mission) -> Dictionary:
	var c := m._descent.traits[0] as CurfewTrait
	var crowd: Crowd = m._crowd
	var held := c.held().size()
	var kept := m._reserved()
	var left := 0
	for p in crowd.citizens:
		left += 1 if NightRules.eligible(p, kept, m._director) else 0
	var walking := 0
	for e: Array in crowd._beats:
		var b: Person = e[0]
		if b.on_beat():
			walking += 1
	# The captain walks a beat but is no patrol of the trait's: he is part of the doubling, not of what was there before.
	var extra := 1 if c.captain_placed and is_instance_valid(c.captain) and c.captain.on_beat() and not c.patrols.has(c.captain) else 0
	var own := walking - c.patrols.size() - extra
	return {"held": held, "left": left, "share": float(held) / maxf(float(held + left), 1.0), "own": own, "walking": walking,
		"patrols": c.patrols.size() + extra}
