class_name WarFieldTerrain
extends RefCounted
## The names of the War Field's grounds: what a texel of WarFieldFloor.zone_map() may hold, and what WarTown, WarVillage and WarHighLand say lies where.
## war_ground_map.gdshader gives each the towns' own ground (GroundSkin) or a crop's.

const T_MEADOW := 1
const T_TRAMPLED := 2
const T_FOREST := 3
const T_BANK := 4
const T_WATER := 5
const T_FORD := 6
const T_ROAD := 7
const T_HILL := 8
const T_WHEAT := 9
const T_PLOW := 10
const T_STUBBLE := 11
const T_BURNT := 12
const T_CAMP := 13
## The besieged town's paving.
const T_COBBLE := 14
## The besieged town's square, its houses' yards and its churchyard (WarTown).
const T_SQUARE := 20
const T_PLOT := 21
const T_LAWN := 22
