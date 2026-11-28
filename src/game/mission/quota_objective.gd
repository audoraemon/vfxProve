class_name QuotaObjective
extends Objective
## A quota mission's main objective (Tier 1 rework, G4): reads the director's QuotaLedger. DONE once the quota can no longer be reached,
## FAILED once it has been secured. The HUD row is a free label plus the count: "Tribute 15/60 (85 left)" (secured / quota, and what is
## still attainable). A director gives its ledger through `quota_ledger() -> QuotaLedger`; one that keeps none leaves the objective pending.

var count_text := "Tribute"


## `text` is the label, `why` the reason a win gives, `counted` the HUD's words before the count.
func _init(text := "Cut the quota", why := "quota", counted := "Tribute") -> void:
	label = text
	reason = why
	count_text = counted


static func ledger_of(d: MissionDirector) -> QuotaLedger:
	if d != null and d.has_method("quota_ledger"):
		return d.call("quota_ledger") as QuotaLedger
	return null


func check(rules: Rules) -> Status:
	var l := ledger_of(rules.director)
	if l == null:
		return Status.PENDING
	if l.lost():
		return Status.FAILED
	return Status.DONE if l.won() else Status.PENDING


func hud_text(rules: Rules) -> String:
	var l := ledger_of(rules.director)
	if l == null:
		return label
	return "%s %d/%d (%d left)" % [count_text, l.secured, l.quota, l.attainable() - l.secured]
