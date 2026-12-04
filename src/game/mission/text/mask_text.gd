class_name MaskText
extends RefCounted
## The Mask's text (Tier 2 plan 2; pre-flight S10: the five Tier 2 text files are registered once, in plan 1, so plan 2's branches each fill
## only their own). Empty until that mission's branch fills it. Read through MissionText only.

const STEPS := {
	"mask": [
		{"t": "Test a group with two signs", "c": "n"},
		{"t": "Stop the Eyes on the road", "ph": ["walk"], "c": "n"},
	],
}
const LINES := {
	"mask": "Scare a group, then lure or burn before it. Who runs, then ignores it? An Eye: kill, lead or banish him unseen.",
	"mask.walk": "They walk for the Temple. Kill, lure, lead or banish an Eye (red), or seal the door.",
}
