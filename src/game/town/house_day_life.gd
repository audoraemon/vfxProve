class_name HouseDayLife
extends Node2D
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md): day life not tied to people (section 7): washing lines, window boxes, birds, the cat on the step.
## A stub from Task 1 (groundwork): Town.attach_houses() already makes and adds it in the DAY and NIGHT looks; Task 5 (Track D) fills it.

var registry: HouseRegistry
var town: Town


func setup(reg: HouseRegistry, town_: Town) -> HouseDayLife:
	registry = reg
	town = town_
	return self
