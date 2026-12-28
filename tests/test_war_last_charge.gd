extends RefCounted
## WarLastCharge (the climax, 2026-12-28): when Halcyon's third wave is called, when it sets out, and when its strike may open the lock on his spirit. Pure: no node, no random number.


static func run(t) -> void:
	_the_call(t)
	_the_look(t)


## Steps `c` from `from` to `to` at the game's own frame, the spirit read from `spirit` (elapsed -> points); what step() said and when: [[word, second], ...].
static func _walk(c: WarLastCharge, from: float, to: float, spirit: Callable) -> Array:
	var said: Array = []
	var n := int(roundf((to - from) * 20.0))
	for i in n + 1:
		var at := from + float(i) * 0.05
		var word := c.step(at, float(spirit.call(at)))
		if word != &"":
			said.append([word, at])
	return said


static func _the_call(t) -> void:
	var c := WarLastCharge.new().setup(84.0)
	t.check(c.state == WarLastCharge.State.WAITING and c.called_at == -1.0 and c.out_at == -1.0 and c.open_at == -1.0 and c.how == "", "nothing has happened at the start")
	t.near(c.earliest(), 100.0, 0.0001, "the earliest call is 16 s after the second wave")
	var said := _walk(c, 60.0, 180.0, func(_at: float) -> float: return 50.0)
	t.check(said.size() == 2 and said[0][0] == &"called" and said[1][0] == &"out", "the call and the setting out are told once each (%s)" % [said])
	t.near(c.called_at, 100.0, 0.051, "a spirit at 50 from 60 s on calls them at 100 s")
	t.near(c.out_at, 103.0, 0.051, "and they set out 3 s later")
	t.check(c.state == WarLastCharge.State.RIDING, "they ride")

	c = WarLastCharge.new().setup(84.0)
	_walk(c, 0.0, 180.0, func(_at: float) -> float: return 51.0)
	t.near(c.called_at, 160.0, 0.051, "a spirit at 51 all night: the clock calls them at 160 s")
	t.near(c.out_at, 168.0, 0.051, "and they set out at 168 s")

	c = WarLastCharge.new().setup(70.0)
	_walk(c, 0.0, 120.0, func(_at: float) -> float: return 20.0)
	t.near(c.called_at, 86.0, 0.051, "the Zealot's second wave is earlier, and so is the earliest call: 86 s")
	t.near(c.out_at, 89.0, 0.051, "out at 89 s")

	c = WarLastCharge.new().setup(84.0)
	_walk(c, 0.0, 180.0, func(at: float) -> float: return 50.0 if at >= 159.0 else 51.0)
	t.near(c.called_at, 159.0, 0.051, "a spirit that falls to 50 at 159 s calls them itself")
	t.near(c.out_at, 162.0, 0.051, "and they are out at 162 s, not at 168")

	c = WarLastCharge.new().setup(84.0)
	_walk(c, 0.0, 180.0, func(at: float) -> float: return 50.0 if at >= 161.0 else 51.0)
	t.near(c.out_at, 168.0, 0.051, "a spirit that falls after the clock's own call changes nothing: 168 s")

	c = WarLastCharge.new().setup(84.0)
	_walk(c, 0.0, 180.0, func(at: float) -> float: return 49.0 if at >= 110.0 and at < 111.0 else 60.0)
	t.near(c.called_at, 110.0, 0.051, "a dip to 49 calls them")
	t.near(c.out_at, 113.0, 0.051, "and a spirit that climbs back over 50 changes nothing after the call")


static func _the_look(t) -> void:
	var c := WarLastCharge.new().setup(84.0)
	t.check(not c.look(90.0, 70, 70, 70), "nothing opens before the call")
	_walk(c, 100.0, 101.0, func(_at: float) -> float: return 40.0)
	t.check(c.state == WarLastCharge.State.CALLED and not c.look(101.0, 0, 0, 70), "called and all dead in their camp: the lock stays shut until the rest set out")
	_walk(c, 101.05, 104.0, func(_at: float) -> float: return 40.0)
	t.check(c.look(104.0, 0, 0, 70) and c.how == "spent", "it opens as soon as they are out")

	c = _riding()
	t.check(not c.look(120.0, 2, 70, 70) and c.state == WarLastCharge.State.RIDING, "two knights at our line are no strike")
	t.check(c.look(121.0, 3, 70, 70) and c.how == "strike" and c.state == WarLastCharge.State.OPEN, "three are")
	t.near(c.open_at, 121.0, 0.0001, "and the hour is kept")
	t.check(not c.look(122.0, 9, 0, 70) and c.how == "strike", "once open, look says no more")

	c = _riding()
	t.check(not c.look(120.0, 0, 24, 70), "24 of 70 still able: the charge is not spent")
	t.check(c.look(120.25, 0, 23, 70) and c.how == "spent", "23 of 70: it is (two thirds are gone)")

	c = _riding()
	t.check(not c.look(c.out_at + 59.9, 0, 70, 70), "59.9 s after they set out with nobody near: still shut")
	t.check(c.look(c.out_at + 60.0, 0, 70, 70) and c.how == "late", "60 s: the lock opens by itself")

	c = _riding()
	t.check(c.look(103.5, 0, 0, 0) and c.how == "spent", "a host that never had knights has no charge to wait for")


static func _riding() -> WarLastCharge:
	var c := WarLastCharge.new().setup(84.0)
	_walk(c, 100.0, 103.5, func(_at: float) -> float: return 50.0)
	return c
