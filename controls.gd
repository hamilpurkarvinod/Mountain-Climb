extends RefCounted

const DEFAULTS := {"throttle": KEY_W, "brake": KEY_S, "left": KEY_A, "right": KEY_D, "recover": KEY_R, "boost": KEY_SHIFT}
const ARROWS := {"throttle": KEY_UP, "brake": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}
const TOUCH := ["left", "right", "brake", "throttle", "boost"]
var fingers := {}
var areas := {}
var bindings := {}
var touch_visible := false
var mirrored := false

func configure(settings: Dictionary) -> void:
	var saved: Dictionary = settings.get("keys", {})
	bindings.clear()
	for action in DEFAULTS:
		if saved.has(action):
			bindings[action] = int(saved[action])
	touch_visible = settings.get("touch", DisplayServer.is_touchscreen_available())
	mirrored = settings.get("mirror", false)
	for action in DEFAULTS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var key := InputEventKey.new()
		key.physical_keycode = int(bindings.get(action, DEFAULTS[action]))
		InputMap.action_add_event(action, key)
		if not bindings.has(action) and ARROWS.has(action) and ARROWS[action] not in bindings.values():
			var arrow := InputEventKey.new()
			arrow.physical_keycode = ARROWS[action]
			InputMap.action_add_event(action, arrow)
		match action:
			"left": add_axis(action, JOY_AXIS_LEFT_X, -1.0)
			"right": add_axis(action, JOY_AXIS_LEFT_X, 1.0)
			"throttle": add_axis(action, JOY_AXIS_TRIGGER_RIGHT, 1.0)
			"brake": add_axis(action, JOY_AXIS_TRIGGER_LEFT, 1.0)
			"recover", "boost":
				var pad := InputEventJoypadButton.new()
				pad.button_index = JOY_BUTTON_Y if action == "recover" else JOY_BUTTON_RIGHT_SHOULDER
				InputMap.action_add_event(action, pad)

func add_axis(action: String, axis: int, direction: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = direction
	InputMap.action_add_event(action, event)

func screen_event(event: InputEvent) -> bool:
	if not touch_visible:
		return false
	if event is InputEventScreenTouch:
		if not event.pressed:
			return fingers.erase(event.index)
		for action in areas:
			if areas[action].has_point(event.position):
				fingers[event.index] = action
				return true
	if event is InputEventScreenDrag and fingers.has(event.index):
		fingers[event.index] = ""
		for action in areas:
			if areas[action].has_point(event.position):
				fingers[event.index] = action
				break
		return true
	return false

func strength(action: String) -> float:
	return 1.0 if action in fingers.values() else Input.get_action_strength(action)
