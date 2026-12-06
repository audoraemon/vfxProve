class_name MissionWish
extends Wish
## A Tier 1 mission's own wish (Wish Rework spec §5.2): heard in two steps. choose() -- before the director's setup() -- picks the wisher
## and anything the wish owns itself; bind() -- in Descent.attach(), once the director is set up -- names the director's people or places
## it is about. bind() only READS the director (spec §9): it never moves, holds or reserves one of the director's people. A false bind()
## means the town cannot give the wish, and the Descent hears the next compatible candidate in its place.

## bind() succeeded (set by Descent.attach()).
var bound := false
## The Descent's RNG, kept from choose(): bind() draws from it, never from the crowd's (spec §11, ruling 1).
var rng: RandomNumberGenerator
var _town: Town
var _blighted := {}
var _blight_env: EnvironmentField


func choose(crowd: Crowd, town: Town, p_rng: RandomNumberGenerator, taken: Array) -> bool:
	rng = p_rng
	_town = town
	return super(crowd, town, p_rng, taken)


## Virtual: names the director's people and places; false when the town cannot give them.
func bind(_director: MissionDirector, _taken: Array = []) -> bool:
	return true


## Latches every structure Blight lands on from now (Wish.harmed()'s `blighted`).
func _listen_blight() -> void:
	if _crowd == null or _crowd._env == null or _blight_env != null:
		return
	_blight_env = _crowd._env
	if not _blight_env.structure_blighted.is_connected(_on_blighted):
		_blight_env.structure_blighted.connect(_on_blighted)


func _on_blighted(s: Structure) -> void:
	_blighted[s] = true


func release() -> void:
	if is_instance_valid(_blight_env) and _blight_env.structure_blighted.is_connected(_on_blighted):
		_blight_env.structure_blighted.disconnect(_on_blighted)
	_blight_env = null
