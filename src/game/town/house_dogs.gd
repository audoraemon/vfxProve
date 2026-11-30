class_name HouseDogs
extends Node2D
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md): the dog at the door (section 9), a visual-only dog per hashed dwelling that follows its family's story.
## A stub from Task 1 (groundwork): Town.attach_houses() already makes and adds it in the DAY and NIGHT looks; Task 5 (Track D) fills it.

var registry: HouseRegistry
var town: Town


func setup(reg: HouseRegistry, town_: Town) -> HouseDogs:
	registry = reg
	town = town_
	return self
