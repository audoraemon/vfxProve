class_name MissionPrewarm
extends RefCounted
## The descend transition (spec "Game wiring", step 1): what a night's build reads from disk on the main thread -- the mission scene, the
## buildings' and the decor's sprite sets, the people's atlases and the animals' sheets, which Town.build and Crowd load() synchronously
## (SpriteArt.sprite(), DecorSprites.decor_set(), PeopleArt.manifest(), Animal.sheet()) -- asked for on other threads the moment the player
## commits (MANIFEST, Again, Restart, Remember), so the frozen frame of the build mostly finds them loaded. Modelled on ChamberPrewarm.
## A load() of a path still loading here waits for that load instead of starting its own, and one already loaded is served from the cache
## (measured: 220 building stills, 0 ms instead of 343 ms), so nothing is read twice. collect() takes what has finished and holds it -- the
## town is built only when the mission's shader prewarm ends, ~80 frames after go_to(), and a texture let go before then is freed and read
## again -- and release() lets it go once the mission has started: the town keeps what it uses (its art caches are static for the session,
## so after the first night most of this is already in memory and a request returns at once). Asking twice is harmless: a path still pending is not asked again. Nothing runs headless
## (the suite, the references and the gates build as before), unless a test sets `force`; `disabled` (the --no-mission-prewarm dev flag) turns
## it off to measure the build without it.

## Tests only: run under the headless display too. Always put it back.
static var force := false
## --no-mission-prewarm: off, to measure descend_build_ms without it.
static var disabled := false
## How many paths start() asked to load, all told, and how many times it was called (tests).
static var requested := 0
static var calls := 0
static var _pending := {}
static var _held := {}
static var _paths := PackedStringArray()


static func active() -> bool:
	return (force or DisplayServer.get_name() != "headless") and not disabled


## Every path a night's build may read synchronously (worked out once per session: the manifests do not change while the game runs).
static func paths() -> PackedStringArray:
	if not _paths.is_empty():
		return _paths
	var out := PackedStringArray([Game.MISSION_SCENE, PeopleArt.DIR + "atlas.png"])
	if PeopleArt.hd:
		out.append(PeopleArt.HD_DIR + "atlas.png")
	for n: String in SpriteArt.manifest():
		var dir := SpriteArt.DIR + n + "/"
		for st: StringName in SpriteArt.STILLS + SpriteArt.BANNER_STILLS:
			out.append(dir + String(st) + ".png")
		for extra in ["glow_mask", "glow_mask_look", "idle", "collapse"]:
			out.append(dir + extra + ".png")
	for n: String in DecorSprites.manifest():
		out.append(DecorSprites.DIR + n + "/intact.png")
		out.append(DecorSprites.DIR + n + "/stump.png")
	for b: Animal.Breed in Animal.SHEETS:
		out.append(Animal.sheet_path(b))
	_paths = PackedStringArray()
	for path in out:
		if ResourceLoader.exists(path):
			_paths.append(path)
	return _paths


## Starts loading paths() on other threads (those not already pending or held). Returns how many it asked for now: 0 headless, and 0 for
## a second call before release().
## `only`: these paths instead (tests: the headless dummy renderer cannot take textures loaded on other threads).
static func start(only := PackedStringArray()) -> int:
	calls += 1
	if not active():
		return 0
	collect()
	var n := 0
	for path in (only if not only.is_empty() else paths()):
		if _pending.has(path) or _held.has(path):
			continue  # still loading, or loaded and held for the night being built
		if ResourceLoader.load_threaded_request(path) != OK:
			continue
		_pending[path] = true
		n += 1
	requested += n
	return n


## Takes every load that has finished (never waits for one still running) and holds it until release(). True when nothing is left pending.
static func collect() -> bool:
	for path: String in _pending.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_pending.erase(path)
		if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			var res := ResourceLoader.load_threaded_get(path)  # loaded or failed: either way the loader's task is closed
			if res != null:
				_held[path] = res
	return _pending.is_empty()


## The mission has started: what has loaded is let go (the town holds what it uses). A load still running is collected later.
static func release() -> void:
	collect()
	_held.clear()


## Whether `path` has loaded and is held (tests).
static func held(path: String) -> bool:
	return _held.has(path)


## How many asked-for paths are still pending.
static func pending() -> int:
	return _pending.size()


## Whether `path` was asked for and not yet collected (tests).
static func is_pending(path: String) -> bool:
	return _pending.has(path)


## Tests only: wait out every load still under way and forget everything.
static func reset() -> void:
	for path: String in _pending:
		ResourceLoader.load_threaded_get(path)
	_pending.clear()
	_held.clear()
	requested = 0
	calls = 0
