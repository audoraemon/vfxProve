class_name TalkCast
extends RefCounted
## Who is who in a mission or a wish, and what is true now (Mission Talk). A director or a wish fills it in its
## talk_cast(); MissionTalk reads it and adds its own moments. Words about nobody are never said, so only living, known
## people belong here.

## role -> Array of persons. Untyped: any of them may be freed.
var people := {}
## role -> ground Vector2: one who speaks from a place, with no body on the map.
var voices := {}
## role -> ground Vector2 a bystander is sought at.
var near := {}
## What a danger near is feared for.
var places: Array[Vector2] = []
## moment -> true.
var now := {}
## Real seconds the `run` scene has.
var left := INF


func clear() -> void:
	people.clear()
	voices.clear()
	near.clear()
	places.clear()
	now.clear()
	left = INF


## `who` takes `role`, beside those who have it; nothing for null or a freed one.
func put(role: StringName, who: Variant) -> void:
	if not is_instance_valid(who):
		return
	if not people.has(role):
		people[role] = []
	people[role].append(who)
