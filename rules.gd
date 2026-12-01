extends RefCounted

var next_gate := 0
var coins := 0
var recoveries := 0

func cross(index: int) -> bool:
	if index != next_gate:
		return false
	next_gate += 1
	return true

func finished(gate_count: int) -> bool:
	return next_gate == gate_count

static func stars(seconds: float, gold: float, silver: float, recoveries_used: int) -> int:
	if seconds <= gold and recoveries_used == 0:
		return 3
	if seconds <= silver and recoveries_used <= 1:
		return 2
	return 1

static func upgrade_cost(tier: int) -> int:
	return 12 + tier * 10
