class_name HouseSounds
extends Node2D
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md): house sounds (section 8): muffled voices from lived-in houses near the camera, a knock from a trapped ruin.
## A stub from Task 1 (groundwork): Town.attach_houses() already makes and adds it in the DAY and NIGHT looks; Task 6 (Track E) fills it.

var registry: HouseRegistry
var town: Town


func setup(reg: HouseRegistry, town_: Town) -> HouseSounds:
	registry = reg
	town = town_
	return self
