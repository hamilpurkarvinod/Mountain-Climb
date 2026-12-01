extends SceneTree

const GAME = preload("res://game.tscn")
const PROFILE = preload("res://profile.gd")
var held := {"left": 0.0, "right": 0.0, "throttle": 0.0, "brake": 0.0}

func _initialize() -> void:
	call_deferred("run_courses")

func set_control(action: String, strength: float) -> void:
	held[action] = strength
	if strength > 0.03:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)

func run_courses() -> void:
	var arguments := OS.get_cmdline_user_args()
	var start := int(arguments[0]) if not arguments.is_empty() else 0
	var end := int(arguments[1]) if arguments.size() >= 2 else 3
	var path := "user://drive-test-%d.json" % OS.get_process_id()
	var scene = GAME.instantiate()
	scene.profile = PROFILE.new(path)
	root.add_child(scene)
	await physics_frame
	var failures := 0
	for index in range(start, end):
		scene.select_course(index)
		scene.start_run()
		var points: Array = scene.course.spec.points
		var features: Dictionary = scene.course.spec.get("features", {})
		var leg := 1
		var recoveries := 0
		for tick in range(10400):
			await physics_frame
			if scene.state != "race":
				break
			if scene.run.recoveries != recoveries:
				recoveries = scene.run.recoveries
				leg = 1 if scene.run.next_gate == 0 else scene.course.spec.gates[scene.run.next_gate - 1] + 1
				print("Course %d recovery %d, gate %d" % [index, recoveries, scene.run.next_gate])
				continue
			var current: Vector3 = scene.vehicle.position
			var from: Vector3 = points[leg - 1]
			var to: Vector3 = points[leg]
			var floor_position := Vector2(current.x, current.z)
			var line_vector := Vector2(to.x - from.x, to.z - from.z)
			var along := (floor_position - Vector2(from.x, from.z)).dot(line_vector.normalized())
			if leg < points.size() - 1 and along > line_vector.length() - 1.0:
				leg += 1
				from = to
				to = points[leg]
				line_vector = Vector2(to.x - from.x, to.z - from.z)
				along = 0.0
			var speed: float = scene.vehicle.linear_velocity.length()
			var aim := Vector2(from.x, from.z) + line_vector.normalized() * minf(line_vector.length(), along + clampf(speed * 0.52, 4.0, 10.0))
			if index == 2 and leg in [3, 8]:
				var progress := along / line_vector.length()
				aim += line_vector.normalized().orthogonal() * (1.4 if progress > 0.12 and progress < 0.72 else 0.0)
			var feature: String = features.get(leg - 1, "")
			if feature in ["rockfall", "slag", "vent"]:
				var progress := along / line_vector.length()
				var offset := -2.30 if (leg + recoveries) % 2 == 0 else 2.30
				var blend := smoothstep(0.01, 0.33, progress) * (1.0 - smoothstep(0.68, 0.98, progress))
				aim += line_vector.normalized().orthogonal() * offset * blend
			var flat := aim - floor_position
			var forward: Vector3 = -scene.vehicle.basis.z
			var heading := Vector2(forward.x, forward.z).angle_to(flat)
			var steering := clampf(heading * 1.9, -1.0, 1.0)
			var target_speed := 9.2 if index == 0 else 7.8
			if index == 1 and leg in [5, 6]:
				target_speed = 12.7
			if index >= 3:
				target_speed = 10.6 if feature in ["runway","gap","collapse"] or features.get(leg, "") == "gap" else 7.7
				if feature in ["ice", "ledge"] and features.get(leg, "") != "gap":
					target_speed = 5.7
			if absf(heading) > 0.44:
				target_speed = 4.5
			set_control("left", maxf(-steering, 0.0))
			set_control("right", maxf(steering, 0.0))
			set_control("throttle", clampf((target_speed - speed) * 0.45 + 0.25, 0.0, 1.0))
			set_control("brake", clampf((speed - target_speed - 0.75) * 0.22, 0.0, 0.68))
			if tick % 600 == 599:
				print("Course %d, leg %d, gate %d, position %s, speed %.1f" % [index, leg, scene.run.next_gate, current, speed])
		for action in held:
			set_control(action, 0)
		var won: bool = scene.profile.data.records.has(scene.course.spec.id)
		print("%s: %s, %.2f s, %d recoveries, %d coins" % [scene.course.spec.name, scene.result_title, scene.ticks / 60.0, scene.run.recoveries, scene.run.coins])
		if not won:
			failures += 1
		else:
			var record: Dictionary = scene.profile.data.records[scene.course.spec.id]
			if record.ghost.size() < 20 or record.stars < 1:
				failures += 1
			if index == 12 or index == 32:
				print("Saved stunt points on %s: %d" % [scene.course.spec.name, record.get("stunts", 0)])
				if int(record.get("stunts", 0)) <= 0:
					failures += 1
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	scene.queue_free()
	await process_frame
	print("%d physics-driven runs, %d failures" % [end - start, failures])
	quit(1 if failures else 0)

