extends Node3D

const COURSE = preload("res://course.gd")
const VEHICLE = preload("res://vehicle.gd")
const PROFILE = preload("res://profile.gd")
const RULES = preload("res://rules.gd")
const STUNTS = preload("res://stunts.gd")
const CONTROLS = preload("res://controls.gd")
const AUDIO = preload("res://drive_audio.gd")
const GHOST = preload("res://ghost.gd")
const MENU = preload("res://menu.gd")
const QUALITY = preload("res://quality.gd")
const MARKS = preload("res://skid_marks.gd")
const CAMPAIGN = preload("res://campaign.gd")
const MAX_RECOVERIES := 5

var profile := PROFILE.new()
var controls := CONTROLS.new()
var audio := AUDIO.new()
var menu := MENU.new()
var world: Node3D
var sky: WorldEnvironment
var sun: DirectionalLight3D
var camera: Camera3D
var course: COURSE
var vehicle: VEHICLE
var ghost: Node3D
var best_ghost: Array = []
var recording := GHOST.new()
var run := RULES.new()
var stunts := STUNTS.new()
var selected := 3
var selected_world := 0
var quality := 0
var trail: CPUParticles3D
var sparks: CPUParticles3D
var skid_marks: MARKS
var shake := 0.0
var vehicle_index := 0
var ticks := 0
var drive_start := false
var state := "home"
var settings_return := "home"
var recent_message := ""
var message_until := 0
var remap := ""
var cam_aim := Vector3.ZERO
var cam_direction := Vector3.FORWARD
var result_title := ""
var result_description := ""
var save_error := false

func _ready() -> void:
	profile.load_profile()
	var last_stage: String = profile.data.settings.get("last_stage", "")
	if last_stage != "":
		for i in range(COURSE.COURSES.size()):
			if COURSE.COURSES[i].id == last_stage and unlocked(i):
				selected = i
				selected_world = COURSE.COURSES[i].get("world", -1)
				break
	vehicle_index = clampi(int(profile.data.vehicle), 0, VEHICLE.VEHICLES.size() - 1)
	controls.configure(profile.data.settings)
	add_child(audio)
	audio.set_level(profile.data.settings.get("volume", 0.65))
	add_child(menu)
	menu.game = self
	build_world()
	menu.show_page("home")

func build_world() -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world = Node3D.new()
	add_child(world)
	quality = QUALITY.choose(profile.data.settings)
	apply_resolution()
	var high := quality == 2
	course = COURSE.new()
	world.add_child(course)
	course.build(selected, quality)
	sky = WorldEnvironment.new()
	var environment := Environment.new()
	var palette := Color(course.spec.sky)
	environment.background_mode = Environment.BG_SKY
	var horizon := ProceduralSkyMaterial.new()
	horizon.sky_top_color = palette.lerp(Color("448bdb"), 0.31).darkened(0.12)
	horizon.sky_horizon_color = palette.lightened(0.47)
	horizon.ground_horizon_color = palette.lightened(0.47)
	horizon.ground_bottom_color = palette.darkened(0.16)
	var sky_resource := Sky.new()
	sky_resource.sky_material = horizon
	environment.sky = sky_resource
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("e4edff")
	environment.ambient_light_energy = 0.80
	environment.fog_enabled = quality >= 1
	environment.fog_light_color = palette.lightened(0.21)
	environment.fog_density = 0.0018 if quality == 1 else 0.003
	sky.environment = environment
	world.add_child(sky)
	sun = DirectionalLight3D.new()
	world.add_child(sun)
	sun.rotation_degrees = Vector3(-46, -32, 0)
	sun.light_color = Color("fff2d5")
	sun.light_energy = 0.98
	sun.shadow_enabled = quality >= 1
	sun.directional_shadow_max_distance = 88 if high else 46
	vehicle = VEHICLE.new()
	vehicle.configure(vehicle_index, profile, quality)
	vehicle.position = Vector3(0, 0.83, 0)
	world.add_child(vehicle)
	vehicle.freeze = true
	camera = Camera3D.new()
	camera.fov = 66
	camera.far = QUALITY.DRAW_DISTANCE[quality]
	world.add_child(camera)
	camera.make_current()
	reset_camera(Vector3.FORWARD)
	ghost = Node3D.new()
	world.add_child(ghost)
	VEHICLE.make_body(ghost, vehicle_index, true)
	ghost.hide()
	build_trail()

func reset_camera(forward: Vector3) -> void:
	cam_direction = forward
	if trail_view():
		cam_aim = vehicle.position + forward * 3.6 + Vector3.UP * 1.05
		camera.position = trail_camera_position(forward)
		camera.fov = 48.0
		camera.look_at(cam_aim)
		return
	cam_aim = vehicle.position + forward * 6.0 + Vector3.UP * 1.1
	var wide_view := get_viewport().get_visible_rect().size.aspect() > 1.35
	camera.position = vehicle.position - forward * (9.5 if wide_view else 12.0) + Vector3.UP * 4.3
	camera.look_at(cam_aim)

func trail_view() -> bool:
	return profile.data.settings.get("trail_camera", true)

func trail_camera_position(forward: Vector3) -> Vector3:
	var side := forward.cross(Vector3.UP)
	return vehicle.position + side * 16.0 - forward * 5.0 + Vector3.UP * 5.1

func _process(delta: float) -> void:
	if not is_instance_valid(vehicle):
		return
	if state == "race":
		course.move_clouds(delta)
		course.face_coins(camera.position)
		var direction: Vector3 = -vehicle.global_basis.z
		if trail_view():
			direction = course.track_direction(vehicle.position, cam_direction)
		direction.y = 0
		if direction.length_squared() > 0.05:
			cam_direction = cam_direction.slerp(direction.normalized(), 1.0 - exp(-3.6 * delta)).normalized()
		var target: Vector3 = vehicle.position + cam_direction * (5.0 + minf(vehicle.linear_velocity.length() * 0.17, 3.5)) + Vector3.UP * 1.1
		var fov_goal := 48.0 if trail_view() else 64.0 + minf(vehicle.linear_velocity.length() * 0.38, 5.0)
		camera.fov = lerpf(camera.fov, fov_goal, 1.0 - exp(-3.0 * delta))
		shake = move_toward(shake, 0.0, delta * 2.8)
		var desired: Vector3 = vehicle.position - cam_direction * 9.5 + Vector3.UP * (4.3 + sin(ticks * 1.1) * shake * 0.23)
		if trail_view():
			desired = trail_camera_position(cam_direction)
			target = vehicle.position + cam_direction * 3.6 + Vector3.UP * 1.05
		camera.position = camera.position.lerp(desired, 1.0 - exp(-5.0 * delta))
		cam_aim = cam_aim.lerp(target, 1.0 - exp(-6.0 * delta))
		if camera.position.distance_squared_to(cam_aim) > 0.002:
			camera.look_at(cam_aim)
		if ticks >= message_until:
			recent_message = ""
		update_hud()
	if is_instance_valid(trail):
		trail.emitting = state == "race" and vehicle.grounded and vehicle.linear_velocity.length() > 3.2
		trail.position = vehicle.position + vehicle.basis.z * 1.15 - Vector3.UP * 0.63
	audio.drive(vehicle.linear_velocity.length(), vehicle.throttle, state == "race")

func _physics_process(delta: float) -> void:
	if state != "race":
		return
	vehicle.throttle = controls.strength("throttle")
	vehicle.brake = controls.strength("brake")
	vehicle.steer = controls.strength("right") - controls.strength("left")
	var boost_held := controls.strength("boost") > 0.15
	vehicle.air_trick = boost_held
	if not drive_start and (maxf(vehicle.throttle, vehicle.brake) > 0.05 or (boost_held and stunts.charge > 0.0)):
		drive_start = true
	if not drive_start:
		return
	ticks += 1
	if ticks >= run_limit() * 60:
		fail("Time expired. Resume at the last gate with Recover on your next run.")
		return
	if vehicle.position.y < -20 or vehicle.slip_time > 1.35:
		recover()
		return
	if is_instance_valid(skid_marks):
		skid_marks.mark(vehicle, ticks)
	var impact: String = course.tick_features(ticks, vehicle)
	if impact != "":
		recover(impact)
		return
	recording.capture(ticks - 1, vehicle.transform)
	if not best_ghost.is_empty():
		ghost.visible = ticks <= (best_ghost.size() - 1) * GHOST.INTERVAL + 1
		if ghost.visible:
			ghost.transform = GHOST.pose_at(best_ghost, ticks - 1)
	for token in course.tokens:
		if token.visible and vehicle.position.distance_squared_to(token.position) < 1.38:
			token.hide()
			run.coins += 1
			audio.signal_tone(1.27)
	for hazard in course.hazards:
		if vehicle.position.distance_squared_to(hazard) < 2.05:
			recover()
			return
	var trick := stunts.step(ticks, vehicle.wheel_contacts, vehicle.basis, vehicle.linear_velocity, boost_held, vehicle.brake > 0.10, delta)
	vehicle.boost_active = stunts.boosting
	if vehicle.boost_active:
		vehicle.throttle = 1.0
	if not trick.is_empty():
		recent_message = trick
		message_until = ticks + 135
		audio.signal_tone(1.46)
	var index: int = run.next_gate
	var gate_offset: Vector3 = vehicle.position - course.gates[index]
	var axis: Vector3 = course.gate_headings[index]
	var sideways := axis.cross(Vector3.UP)
	if absf(gate_offset.y) < 2.5 and absf(gate_offset.dot(axis)) < 1.85 and absf(gate_offset.dot(sideways)) < course.spec.width * 0.5:
		if run.cross(index):
			if run.finished(course.gates.size()):
				complete()
				return
			course.beacon_materials[index].emission = Color("58ff9c")
			recent_message = "Checkpoint reached"
			message_until = ticks + 100
			audio.signal_tone(0.88)

func update_hud() -> void:
	var speed := int(vehicle.linear_velocity.length() * 3.6)
	menu.status.text = "%05.1f s   Coins %d   Stunts %d" % [ticks / 60.0, run.coins, stunts.score]
	menu.speed_strip.readout(speed, stunts.charge, stunts.boosting)
	if profile.data.settings.get("fps", OS.is_debug_build()):
		menu.status.text += "   %d FPS" % Engine.get_frames_per_second()
	menu.route.text = "%s   /   Gate %d of %d" % [course.spec.name, run.next_gate + 1, course.gates.size()]
	menu.gate_progress.max_value = course.gates.size()
	menu.gate_progress.value = run.next_gate
	menu.show_pedal_input()
	menu.hint.text = ("Accelerate to start" if not drive_start else recent_message)

func apply_resolution() -> void:
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = QUALITY.RESOLUTION[quality]
	get_viewport().mesh_lod_threshold = [3.0, 1.6, 1.0][quality]

func build_trail() -> void:
	trail = null
	sparks = null
	skid_marks = null
	if quality == 0:
		return
	trail = CPUParticles3D.new()
	trail.amount = QUALITY.PARTICLES[quality]
	trail.lifetime = 0.47
	trail.emitting = false
	trail.local_coords = false
	trail.direction = Vector3.UP
	trail.spread = 65
	trail.gravity = Vector3(0, 0.3, 0)
	trail.initial_velocity_min = 0.5
	trail.initial_velocity_max = 1.45
	trail.scale_amount_min = 0.3
	trail.scale_amount_max = 1.0
	var puff := BoxMesh.new()
	puff.size = Vector3(0.17, 0.17, 0.17)
	var scene_world: int = course.spec.get("world", -1)
	var tint := Color(course.spec.ground).lightened(0.24)
	if scene_world in [0,4,5]:
		tint = Color(course.spec.get("accent", course.spec.sky))
	puff.material = COURSE.material(tint)
	trail.mesh = puff
	world.add_child(trail)
	sparks = trail.duplicate()
	var spark := BoxMesh.new()
	spark.size = Vector3(0.036, 0.036, 0.21)
	spark.material = COURSE.material(Color("ffc476"), true)
	sparks.mesh = spark
	sparks.amount = 8 if quality == 1 else 15
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.spread = 90
	sparks.gravity = Vector3.DOWN * 9.8
	sparks.initial_velocity_min = 3.0
	sparks.initial_velocity_max = 6.0
	world.add_child(sparks)
	skid_marks = MARKS.new()
	world.add_child(skid_marks)

func run_limit() -> int:
	return maxi(150, int(course.spec.silver) * 2)

func unlocked(index: int) -> bool:
	return index in [0, 3] or profile.data.records.has(COURSE.COURSES[index - 1].id)

func select_world(index: int) -> void:
	selected_world = posmod(index + 1, CAMPAIGN.WORLDS.size() + 1) - 1
	var first := 0 if selected_world == -1 else 3 + selected_world * 5
	var count := 3 if selected_world == -1 else 5
	selected = first
	for i in range(first, first + count):
		if unlocked(i):
			selected = i
	build_world()
	menu.show_page("home")

func select_course(index: int) -> void:
	selected_world = COURSE.COURSES[index].get("world", -1)
	selected = index
	build_world()
	menu.show_page("home")

func start_run() -> void:
	ticks = 0
	drive_start = false
	run = RULES.new()
	stunts = STUNTS.new()
	recording = GHOST.new()
	var record: Dictionary = profile.data.records.get(COURSE.COURSES[selected].id, {})
	best_ghost = record.get("ghost", [])
	recent_message = ""
	message_until = 0
	controls.fingers.clear()
	build_world()
	state = "race"
	stunts.reset_attempt(vehicle.basis)
	vehicle.freeze = false
	menu.show_page("race")
	update_hud()

func recover(reason := "") -> void:
	if state != "race" or not drive_start:
		return
	if run.recoveries >= MAX_RECOVERIES:
		fail("Recovery limit reached. Try a slower approach to the next obstacle.")
		return
	if reason != "":
		shake = 1.0
		if is_instance_valid(sparks):
			sparks.position = vehicle.position
			sparks.restart()
			sparks.emitting = true
	run.recoveries += 1
	ticks += 150
	var at := Vector3.ZERO
	var direction := Vector3.FORWARD
	if run.next_gate > 0:
		at = course.gates[run.next_gate - 1]
		direction = course.gate_headings[run.next_gate - 1]
		var points: Array = course.spec.points
		var point_index: int = course.spec.gates[run.next_gate - 1]
		var outgoing: Vector3 = points[point_index + 1] - at
		outgoing.y = 0
		direction = outgoing.normalized()
	course.reset_features()
	stunts.recover(Basis.looking_at(direction))
	vehicle.boost_active = false
	vehicle.respawn(at, direction)
	cam_direction = direction
	recent_message = "Recovered  /  +2.5 s" if reason == "" else reason + "  /  +2.5 s"
	message_until = ticks + 140
	audio.signal_tone(0.54)
	# Keep replay timestamps aligned across recovery penalties.
	for i in range(ticks - 150, ticks):
		recording.capture(i - 1, vehicle.transform)

func complete() -> void:
	var stars: int = RULES.stars(ticks / 60.0, course.spec.gold, course.spec.silver, run.recoveries)
	var previous: Dictionary = profile.data.records.get(course.spec.id, {})
	var stunt_best := stunts.score > int(previous.get("stunts", 0))
	var best := profile.record(course.spec.id, ticks, stars, run.coins, recording.frames, stunts.score)
	profile.data.settings["last_stage"] = course.spec.id
	save_profile()
	audio.signal_tone(1.55)
	result_title = "Finish reached"
	var stunt_bonus := STUNTS.bonus_coins(stunts.score)
	result_description = "%.2f seconds   /   %d of 3 stars%s\n%d stunt points%s   /   Best chain x%d\n%d coins banked, including %d stunt bonus." % [ticks / 60.0, stars, "   /   Personal best" if best else "", stunts.score, "   /   New stunt record" if stunt_best else "", stunts.best_chain, run.coins + stars * 3 + stunt_bonus, stunt_bonus]
	show_result()

func fail(reason: String) -> void:
	result_title = "Run ended"
	result_description = reason
	show_result()

func show_result() -> void:
	state = "result"
	vehicle.freeze = true
	controls.fingers.clear()
	menu.show_page("result")

func pause_race() -> void:
	state = "pause"
	vehicle.freeze = true
	controls.fingers.clear()
	menu.show_page("pause")

func resume_race() -> void:
	state = "race"
	vehicle.freeze = false
	menu.show_page("race")
	update_hud()

func home() -> void:
	state = "home"
	build_world()
	menu.show_page("home")

func open_settings() -> void:
	settings_return = state
	state = "settings"
	menu.show_page("settings")

func close_settings() -> void:
	remap = ""
	if settings_return == "pause":
		state = "pause"
		quality = QUALITY.choose(profile.data.settings)
		apply_resolution()
		sun.shadow_enabled = quality >= 1
		sky.environment.fog_enabled = sun.shadow_enabled
		menu.show_page("pause")
	else:
		home()

func save_profile() -> void:
	save_error = not profile.persist()

func _input(event: InputEvent) -> void:
	if remap != "" and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode != KEY_ESCAPE:
			var keys: Dictionary = profile.data.settings.get("keys", {}).duplicate()
			for action in CONTROLS.DEFAULTS:
				if action != remap and int(keys.get(action, CONTROLS.DEFAULTS[action])) == event.physical_keycode:
					keys[action] = controls.bindings.get(remap, CONTROLS.DEFAULTS[remap])
			keys[remap] = event.physical_keycode
			profile.data.settings["keys"] = keys
			controls.configure(profile.data.settings)
			save_profile()
		remap = ""
		menu.show_page("settings")
		get_viewport().set_input_as_handled()
		return
	var pause_pressed: bool = (event is InputEventKey and event.physical_keycode == KEY_ESCAPE and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START and event.pressed)
	if pause_pressed:
		match state:
			"race": pause_race()
			"pause": resume_race()
			"settings": close_settings()
			"garage", "result": home()
		get_viewport().set_input_as_handled()
	elif state == "race":
		if controls.screen_event(event):
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("recover"):
			recover()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		if state == "race":
			pause_race()


