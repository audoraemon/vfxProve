class_name HouseHover
extends Node2D
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md): hover a dwelling (section 9): its outline glows and its living residents out in the town get a ring at their feet.
## A stub from Task 1 (groundwork): Town.attach_houses() already makes and adds it in the DAY and NIGHT looks; Task 5 (Track D) fills it.

var registry: HouseRegistry
var town: Town


func setup(reg: HouseRegistry, town_: Town) -> HouseHover:
	registry = reg
	town = town_
	return self
