extends SceneTree

const RULES = preload("res://rules.gd")
const PROFILE = preload("res://profile.gd")
const GHOST = preload("res://ghost.gd")
const GAME = preload("res://game.tscn")
const COURSE = preload("res://course.gd")
const CAMPAIGN = preload("res://campaign.gd")
const QUALITY = preload("res://quality.gd")
const FEATURES = preload("res://track_features.gd")
const STUNTS = preload("res://stunts.gd")
var count := 0
var errors := 0

func verify(result: bool, message: String) -> void:
	count += 1
	if not result:
		errors += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("exercise")

func exercise() -> void:
	var tricks := STUNTS.new()
	var velocity := Vector3(0, 0, -8)
	for tick in range(1, 61):
		tricks.step(tick, 0, Basis(Vector3.RIGHT, TAU * tick / 60.0), velocity, false, false, 1.0 / 60.0)
	verify(tricks.score == 0, "A flip awards nothing while airborne")
	var landing := ""
	for tick in range(61, 68):
		landing = tricks.step(tick, 3, Basis.IDENTITY, velocity, false, false, 1.0 / 60.0)
	verify(landing.begins_with("Flip landing") and tricks.score == 230 and tricks.charge > 0.20, "Stable flip lands, scores and earns charge")
	for tick in range(68, 104):
		tricks.step(tick, 4, Basis.IDENTITY, Vector3(2.8, 0, -8), false, false, 1.0 / 60.0)
	var drift := tricks.step(104, 4, Basis.IDENTITY, velocity, false, false, 1.0 / 60.0)
	verify(drift.begins_with("Controlled drift") and tricks.chain == 2, "Drift links into the active chain")
	var before_boost := tricks.charge
	tricks.step(105, 4, Basis.IDENTITY, velocity, true, true, 1.0 / 60.0)
	verify(not tricks.boosting and tricks.charge == before_boost, "Braking prevents boost and preserves charge")
	tricks.step(106, 4, Basis.IDENTITY, velocity, true, false, 1.0 / 60.0)
	verify(tricks.boosting and tricks.charge < before_boost, "Grounded boost spends charge")
	tricks.step(107, 0, Basis.IDENTITY, velocity, true, false, 1.0 / 60.0)
	verify(not tricks.boosting, "Turbo drive force is grounded")
	var scored := tricks.score
	tricks.recover(Basis.IDENTITY)
	verify(tricks.chain == 0 and tricks.airtime == 0 and tricks.score == scored, "Recovery breaks the chain and pending stunt")
	var stunt_profile := PROFILE.new()
	stunt_profile.record("test-route", 900, 1, 0, [], 240)
	stunt_profile.record("test-route", 800, 1, 0, [], 0)
	verify(stunt_profile.data.records["test-route"].stunts == 240 and stunt_profile.data.wallet == 8, "Stunt best survives a faster run and adds bonus coins")
	verify(CAMPAIGN.WORLDS.size() == 6 and COURSE.COURSES.size() == 33, "Six five-stage worlds and three training routes")
	verify(QUALITY.choose({"high":true}) == 2 and QUALITY.choose({"quality":1}) == 1, "Migrate old graphics setting and select Medium")
	verify(FEATURES.surface("ice").x < FEATURES.surface("mud").x, "Ice has the lowest lateral grip")
	verify(not FEATURES.sample("vent", Vector3.ZERO, Vector3.RIGHT, 0, 0).active and FEATURES.sample("vent", Vector3.ZERO, Vector3.RIGHT, 127, 0).active, "Heat vents have a readable timed cycle")
	var used_ids := {}
	var used_names := {}
	var used_routes := {}
	var shortcuts := 0
	for i in range(3, COURSE.COURSES.size()):
		var stage: Dictionary = COURSE.COURSES[i]
		var route_key := str(stage.points)
		verify(not used_ids.has(stage.id) and not used_names.has(stage.name) and not used_routes.has(route_key), "Unique stage data for %s" % stage.name)
		used_ids[stage.id] = true
		used_names[stage.name] = true
		used_routes[route_key] = true
		var ordered: Array = stage.gates.duplicate()
		ordered.sort()
		verify(ordered == stage.gates and not ordered.is_empty() and ordered.front() > 0 and ordered.back() < stage.points.size() - 1 and stage.gold < stage.silver, "Checkpoints and medal targets for %s" % stage.name)
		if not stage.shortcut.is_empty():
			shortcuts += 1
			verify(not stage.gates.has(stage.shortcut[0] + 1), "Shortcut preserves required gates in %s" % stage.name)
	verify(shortcuts >= 5, "Campaign includes multiple alternate lines")
	var rules := RULES.new()
	verify(not rules.cross(2), "Reject skipped checkpoint")
	verify(rules.cross(0), "Accept first checkpoint")
	verify(not rules.cross(0), "Reject duplicate checkpoint")
	verify(not rules.finished(2), "No finish before last checkpoint")
	verify(rules.cross(1) and rules.finished(2), "Finish after ordered gates")
	verify(RULES.stars(20,24,38,0) == 3, "Gold without recoveries")
	verify(RULES.stars(20,24,38,1) == 2, "Recovery caps medals")
	verify(RULES.stars(50,24,38,0) == 1, "Completion awards a bronze")
	var file := "user://test-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var profile := PROFILE.new(file)
	verify(not profile.upgrade(0, "power"), "Cannot spend unavailable coins")
	verify(profile.record("relay", 1300, 3, 14, [[0,0,0,0,0,0,1]]), "First finish saves record")
	verify(profile.upgrade(0, "power") and profile.data.wallet == 11, "Deduct upgrade price")
	verify(profile.persist(), "Write initial save")
	verify(not profile.record("relay", 1600, 2, 0, []), "Slower finish preserves ghost")
	verify(profile.persist(), "Replace save")
	verify(profile.persist(), "Replace save with a previous backup")
	var loaded := PROFILE.new(file)
	loaded.load_profile()
	verify(loaded.tier(0,"power") == 1 and loaded.data.wallet == 17, "Load wallet and upgrade")
	verify(loaded.data.records.relay.ticks == 1300 and loaded.data.records.relay.ghost.size() == 1, "Load best time and ghost")
	var corrupt := FileAccess.open(file, FileAccess.WRITE)
	corrupt.store_string("null")
	corrupt.close()
	var fallback := PROFILE.new(file)
	fallback.load_profile()
	verify(fallback.data.wallet == 17, "Load backup after damage")
	for suffix in ["", ".bak", ".tmp"]:
		var target := ProjectSettings.globalize_path(file + suffix)
		if FileAccess.file_exists(target):
			DirAccess.remove_absolute(target)
	var replay := GHOST.new()
	replay.capture(0, Transform3D.IDENTITY)
	replay.capture(6, Transform3D(Basis.IDENTITY, Vector3(6,0,0)))
	verify(GHOST.pose_at(replay.frames, 3).origin.is_equal_approx(Vector3(3,0,0)), "Interpolate timestamped ghost")
	var scene = GAME.instantiate()
	scene.profile = PROFILE.new("user://test-scene-%d.json" % OS.get_process_id())
	scene.selected = 0
	scene.selected_world = -1
	root.add_child(scene)
	await process_frame
	verify(scene.state == "home" and scene.course.gates.size() == 4, "Load complete main scene")
	verify(scene.trail_view() and absf(scene.camera.position.x - scene.vehicle.position.x) > 10.0, "Trail camera frames the road from the side")
	scene.profile.data.settings["trail_camera"] = false
	scene.reset_camera(Vector3.FORWARD)
	verify(not scene.trail_view() and absf(scene.camera.position.x - scene.vehicle.position.x) < 0.01, "Chase camera remains available")
	scene.profile.data.settings.erase("trail_camera")
	verify(scene.unlocked(0) and scene.unlocked(3) and not scene.unlocked(4) and not scene.unlocked(8), "Independent training and campaign starts")
	scene.profile.record(COURSE.COURSES[3].id, 1500, 3, 12, [])
	verify(scene.unlocked(4) and not scene.unlocked(5), "Only the next stage unlocks")
	scene.start_run()
	await physics_frame
	scene.pause_race()
	verify(scene.vehicle.freeze and scene.state == "pause", "Pause freezes vehicle")
	scene.resume_race()
	verify(not scene.vehicle.freeze, "Resume releases vehicle")
	Input.action_press("boost")
	for frame in range(23):
		await physics_frame
	Input.action_release("boost")
	verify(scene.drive_start and scene.stunts.charge < 0.20 and scene.vehicle.linear_velocity.length() > 0.8, "Boost launches the real vehicle and spends charge")
	scene.start_run()
	await physics_frame
	var keyboard := InputEventKey.new()
	keyboard.physical_keycode = KEY_I
	scene.profile.data.settings["keys"] = {"throttle": KEY_I}
	scene.controls.configure(scene.profile.data.settings)
	verify(keyboard.is_action("throttle"), "Keyboard remap takes effect")
	var gamepad := InputEventJoypadMotion.new()
	gamepad.axis = JOY_AXIS_TRIGGER_RIGHT
	gamepad.axis_value = 1.0
	verify(gamepad.is_action("throttle"), "Remap preserves controller triggers")
	keyboard.physical_keycode = KEY_DOWN
	scene.profile.data.settings["keys"] = {"throttle": KEY_DOWN}
	scene.controls.configure(scene.profile.data.settings)
	verify(keyboard.is_action("throttle") and not keyboard.is_action("brake"), "Remapping an arrow clears its default alias")
	scene.controls.touch_visible = true
	scene.controls.areas["throttle"] = Rect2(10, 10, 50, 50)
	scene.controls.areas["left"] = Rect2(100, 10, 50, 50)
	var first := InputEventScreenTouch.new()
	first.index = 0
	first.position = Vector2(30, 30)
	first.pressed = true
	var second := InputEventScreenTouch.new()
	second.index = 1
	second.position = Vector2(130, 30)
	second.pressed = true
	verify(scene.controls.screen_event(first) and scene.controls.screen_event(second), "Touch accepts two held inputs")
	verify(scene.controls.strength("left") == 1 and scene.controls.strength("throttle") == 1, "Throttle and steering coexist")
	first.pressed = false
	scene.controls.screen_event(first)
	verify(scene.controls.strength("left") == 1 and scene.controls.strength("throttle") == 0, "Each finger releases its own input")
	scene.controls.fingers.clear()
	scene.controls.touch_visible = false
	scene.drive_start = true
	scene.run.cross(0)
	var gate: Vector3 = scene.course.gates[0]
	var before: int = scene.ticks
	scene.recover()
	verify(scene.ticks == before + 150 and scene.run.recoveries == 1, "Recovery adds its time penalty")
	await physics_frame
	await physics_frame
	verify(scene.vehicle.position.distance_to(gate) < 1.5, "Recovery returns to the checkpoint")
	for i in range(3):
		scene.select_course(i)
		scene.start_run()
		await physics_frame
		verify(scene.course.spec.id != "" and scene.course.gates.size() >= 3, "Build route %d" % i)
	scene.queue_free()
	await process_frame
	print("%d assertions, %d failures" % [count, errors])
	quit(1 if errors else 0)

