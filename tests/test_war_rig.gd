extends RefCounted
## WarRig (Crusade War 4 C1, spec 7): the engines' pure motion curves.

static func run(t) -> void:
	_wheels(t)
	_ram(t)
	_catapult(t)
	_tower(t)


static func _wheels(t) -> void:
	for frames in [8, 9]:  # the ram's and the tower's own roll rows (F-B1)
		var r := 2.0
		var per := TAU * r / float(frames)
		t.check(WarRig.wheel_frame(0.0, r, frames) == 0, "%d frames: a wheel that has not rolled shows frame 0" % frames)
		for k in range(0, frames * 3 + 1):
			t.check(WarRig.wheel_frame((k + 0.5) * per, r, frames) == k % frames, "%d frames: one frame per 2*pi*r/%d rolled, wrapping (step %d)" % [frames, frames, k])
		var expect: int = int(floorf(5.3 / per)) % frames
		t.check(WarRig.wheel_frame(5.3, r, frames) == expect, "%d frames: 5.3 rolled shows frame %d" % [frames, expect])
		t.check(WarRig.wheel_frame(0.0, r, frames) == 0, "standing still (0 rolled) shows frame 0")
		t.check(WarRig.wheel_frame(-0.5 * per, r, frames) == frames - 1, "%d frames: rolling backwards turns it back" % frames)
	t.check(WarRig.wheel_frame(3.0, 2.0, 1) == 0 and WarRig.wheel_frame(3.0, 0.0, 8) == 0, "a one-frame or a zero-radius wheel stays on frame 0")


static func _ram(t) -> void:
	var inf := INF
	t.near(WarRig.ram_log(inf, inf), 0.0, 0.0001, "the log hangs at 0 with no blow coming")
	t.near(WarRig.ram_log(inf, WarRig.SETTLE), 0.0, 0.0001, "the log is at rest after SETTLE")
	t.near(WarRig.ram_log(inf, WarRig.SETTLE + 3.0), 0.0, 0.0001, "and stays at rest")
	t.near(WarRig.ram_log(WarRig.STRIKE, inf), -WarRig.SWING_BACK, 0.0001, "the log is at -SWING_BACK at STRIKE before the blow")
	t.near(WarRig.ram_log(0.0, inf), 0.0, 0.0001, "the log is back at 0 at the blow")
	t.near(WarRig.ram_log(WarRig.WIND_UP + WarRig.STRIKE, inf), 0.0, 0.0001, "the wind-up starts from 0")
	var prev := 1.0
	var steps := 80
	for i in range(steps + 1):  # time to blow from WIND_UP+STRIKE down to STRIKE
		var tb := WarRig.WIND_UP + WarRig.STRIKE - WarRig.WIND_UP * float(i) / steps
		var a := WarRig.ram_log(tb, inf)
		t.check(a <= prev + 0.00001, "the wind-up only swings back (t_to_blow %.3f)" % tb)
		t.check(a >= -WarRig.SWING_BACK - 0.0001, "the log never swings past SWING_BACK")
		prev = a
	prev = -WarRig.SWING_BACK
	for i in range(steps + 1):  # the strike: STRIKE down to 0
		var a2 := WarRig.ram_log(WarRig.STRIKE * (1.0 - float(i) / steps), inf)
		t.check(a2 >= prev - 0.00001, "the strike only swings forward")
		prev = a2
	var rest_max := 0.0
	for i in range(41):
		rest_max = maxf(rest_max, absf(WarRig.ram_log(inf, WarRig.SETTLE * float(i) / 40.0)))
	t.check(rest_max <= WarRig.SWING_BACK * 0.3, "the settle rock is small")
	t.near(WarRig.ram_jolt(0.0), WarRig.JOLT_PX, 0.0001, "the blow shoves the carriage JOLT_PX")
	t.near(WarRig.ram_jolt(WarRig.SETTLE), 0.0, 0.0001, "the jolt is gone after SETTLE")
	t.near(WarRig.ram_jolt(inf), 0.0, 0.0001, "no blow, no jolt")


static func _catapult(t) -> void:
	for reload in [1.8, 3.0, 6.0]:
		var dt := 0.005
		var plateaus := 0
		var run_len := 0
		var last := -999.0
		var n := int(reload / dt)
		var tops: Array = []
		for i in range(n + 1):
			var a := WarRig.winch(float(i) * dt, reload)
			if absf(a - last) < 0.00001:
				run_len += 1
			else:
				if run_len >= 5:
					plateaus += 1
					tops.append(last)
				run_len = 1
				last = a
		if run_len >= 5:
			plateaus += 1
			tops.append(last)
		t.check(plateaus == WarRig.RATCHET_STEPS, "reload %.1f: the winch has exactly RATCHET_STEPS plateaus (got %d)" % [reload, plateaus])
		t.near(WarRig.winch(reload, reload), WarRig.ARM_COCKED, 0.0001, "reload %.1f: the arm is fully winched by the end" % reload)
		t.near(WarRig.winch(0.0, reload), 0.0, 0.0001, "the arm starts at the crossbar")
		var up := true
		for i in range(tops.size() - 1):
			up = up and tops[i + 1] > tops[i]
		t.check(up, "each click winches the arm further")
	t.near(WarRig.winch(10.0, 3.0), WarRig.ARM_COCKED, 0.0001, "the arm stays cocked past the reload")
	var lo := 0.0
	var hop_max := 0.0
	var th0 := WarRig.throw(0.0)
	t.near(th0.arm, WarRig.ARM_COCKED, 0.0001, "the throw starts cocked")
	for i in range(0, 201):
		var th := WarRig.throw(float(i) * 0.005)
		lo = minf(lo, th.arm)
		hop_max = maxf(hop_max, th.hop)
		if float(i) * 0.005 >= WarRig.SLAM + WarRig.HOP_T:
			t.near(th.hop, 0.0, 0.0001, "the hop lasts HOP_T")
	t.near(lo, 0.0, 0.0001, "the arm never goes past the upright stop")
	t.near(WarRig.throw(WarRig.SLAM)["arm"], 0.0, 0.0001, "the slam reaches the upright stop at SLAM")
	t.near(WarRig.throw(WarRig.SLAM * 0.5)["arm"], WarRig.ARM_COCKED * 0.5, 0.0001, "the let-go arm falls evenly")
	t.near(WarRig.throw(WarRig.SLAM * 0.5)["hop"], 0.0, 0.0001, "the frame has not hopped before the arm hits the stop")
	t.near(hop_max, WarRig.HOP_PX, 0.01, "the hop is HOP_PX high")
	t.near(WarRig.throw(1.0)["arm"], 0.0, 0.0001, "the arm rests at 0 after the throw")
	t.near(WarRig.throw(1.0)["hop"], 0.0, 0.0001, "and the frame is down")
	t.near(WarRig.chocks(0.0), 0.0, 0.0001, "the chocks start out")
	t.near(WarRig.chocks(WarRig.CHOCK_T * 0.5), 0.5, 0.0001, "half in at half CHOCK_T")
	t.near(WarRig.chocks(9.0), 1.0, 0.0001, "the chocks end in")


static func _tower(t) -> void:
	var d := 3.7
	t.near(WarRig.sway(d), WarRig.SWAY_DEG * sin(d * WarRig.SWAY_PER_U), 0.0001, "sway is SWAY_DEG x sin(rolled x SWAY_PER_U): the distance alone")
	t.near(WarRig.sway(0.0), 0.0, 0.0001, "a tower that has not rolled does not sway")
	var mx := 0.0
	for i in range(400):
		mx = maxf(mx, absf(WarRig.sway(float(i) * 0.05)))
	t.near(mx, WarRig.SWAY_DEG, 0.01, "the sway reaches SWAY_DEG and no more")
	t.near(WarRig.ramp(0.0), 0.0, 0.0001, "the ramp starts stowed")
	t.near(WarRig.ramp(WarRig.RAMP_DROP), 90.0, 0.0001, "the ramp is flat after RAMP_DROP")
	t.near(WarRig.ramp(5.0), 90.0, 0.0001, "and stays flat")
	t.check(WarRig.ramp(WarRig.RAMP_DROP * 0.5) < 45.0, "the ramp eases in: under half way at half the time")
	var prev := -1.0
	for i in range(61):
		var a := WarRig.ramp(WarRig.RAMP_DROP * float(i) / 60.0)
		t.check(a >= prev, "the ramp only falls")
		prev = a
	var thuds := 0
	var tp := 0.0
	for i in range(1, 200):
		var tn := float(i) * 0.01
		if WarRig.ramp_thud(tp, tn):
			thuds += 1
		tp = tn
	t.check(thuds == 1, "ramp_thud is true on exactly one step (got %d)" % thuds)
