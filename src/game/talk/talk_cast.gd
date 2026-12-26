class_name TalkCast
extends RefCounted
## Who is who in a mission or a wish, and what is true now (Mission Talk). A director or a wish fills it in its
## talk_cast(); MissionTalk reads it and adds its own moments. Words about nobody are never said, so only living, known
## people belong here.

## role -> Array of persons. Untyped: any of them may be freed.
var people := {}
## role -> ground Vector2: one who speaks from a place, with no body on the map.
var voices := {}
## role -> ground Vector2 a bystander is sought at to take that role. &"bystander": where a scene of bystanders alone is sought.
var near := {}
## What a danger near is feared for.
var places: Array[Vector2] = []
## moment -> true.
var now := {}
## Real seconds the `run` scene has.
var left := INF
## Ground point in the middle of what the player sees, INF when nobody knows. MissionTalk's to set; clear() leaves it.
var eye := Vector2.INF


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


## The one of `spots` nearest the eye (the first when nobody knows where that is); INF for no spots.
func nearest(spots: Array[Vector2]) -> Vector2:
	if spots.is_empty():
		return Vector2.INF
	var best := spots[0]
	if eye != Vector2.INF:
		for spot in spots:
			if spot.distance_squared_to(eye) < best.distance_squared_to(eye):
				best = spot
	return best


## Gives `role` a voice at the one of `spots` nearest the eye and returns that spot; INF, and no voice, for no spots.
func voice_near(role: StringName, spots: Array[Vector2]) -> Vector2:
	var best := nearest(spots)
	if best != Vector2.INF:
		voices[role] = best
	return best
