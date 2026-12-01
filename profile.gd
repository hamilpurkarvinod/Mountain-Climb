extends RefCounted

const RULES = preload("res://rules.gd")
const STUNTS = preload("res://stunts.gd")
var path: String
var data := {"wallet": 0, "records": {}, "upgrades": {}, "vehicle": 0, "settings": {}}

func _init(save_path := "user://profile.json") -> void:
	path = save_path

func load_profile() -> void:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if not decoded is Dictionary:
			continue
		for key in data:
			if decoded.has(key) and typeof(decoded[key]) == typeof(data[key]):
				data[key] = decoded[key]
			elif key in ["wallet", "vehicle"] and decoded.get(key) is float:
				data[key] = maxi(0, int(decoded[key]))
		return

func persist() -> bool:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return false
	var target := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		if DirAccess.rename_absolute(target, target + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(target + ".tmp", target) == OK

func tier(vehicle: int, part: String) -> int:
	return clampi(int(data.upgrades.get("%d:%s" % [vehicle, part], 0)), 0, 3)

func upgrade(vehicle: int, part: String) -> bool:
	if part not in ["power", "grip", "travel"]:
		return false
	var current := tier(vehicle, part)
	var cost: int = RULES.upgrade_cost(current)
	if current == 3 or data.wallet < cost:
		return false
	data.wallet -= cost
	data.upgrades["%d:%s" % [vehicle, part]] = current + 1
	return true

func record(course: String, ticks: int, stars: int, coins: int, replay: Array, stunt_score := 0) -> bool:
	var previous: Dictionary = data.records.get(course, {})
	var best := ticks < int(previous.get("ticks", 2147483647))
	var result := previous.duplicate()
	if best:
		result["ticks"] = ticks
		result["ghost"] = replay
	result["stars"] = maxi(stars, int(previous.get("stars", 0)))
	result["coins"] = maxi(coins, int(previous.get("coins", 0)))
	result["stunts"] = maxi(stunt_score, int(previous.get("stunts", 0)))
	data.records[course] = result
	data.wallet += coins + stars * 3 + STUNTS.bonus_coins(stunt_score)
	return best

