extends SceneTree

func _initialize() -> void:
	var file := FileAccess.open("res://GODOT-LICENSES.txt", FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_line("Godot Engine")
	file.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		file.store_line(component.name)
		for part in component.parts:
			for credit in part.copyright:
				file.store_line(credit)
			file.store_line("License: " + part.license)
	for id in Engine.get_license_info():
		file.store_line("\n" + id + "\n" + Engine.get_license_info()[id])
	file.close()
	quit()
