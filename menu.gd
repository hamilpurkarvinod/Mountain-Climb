extends CanvasLayer

const COURSE = preload("res://course.gd")
const VEHICLE = preload("res://vehicle.gd")
const CONTROLS = preload("res://controls.gd")
const RULES = preload("res://rules.gd")
const CAMPAIGN = preload("res://campaign.gd")
const QUALITY = preload("res://quality.gd")
const INK := Color("232a43")
const DIM := Color("505a70")
const ACCENT := Color("15635c")
const NIGHT := Color("26304a")
const PAPER := Color("fff3d8")
const GOLD := Color("ffc854")
const SPEED_STRIP = preload("res://speed_strip.gd")
var game
var root: Control
var status: Label
var route: Label
var hint: Label
var gate_progress: ProgressBar
var speed_strip: SPEED_STRIP
var focus_target: Control
var skin: Theme
var touch_buttons := {}

func _ready() -> void:
	skin = Theme.new()
	skin.default_font_size = 20
	var rounded := FontVariation.new()
	rounded.base_font = ThemeDB.fallback_font
	rounded.variation_embolden = 0.45
	skin.default_font = rounded
	for element in ["Button", "CheckButton"]:
		skin.set_color("font_color", element, INK)
		skin.set_color("font_hover_color", element, INK)
		skin.set_color("font_pressed_color", element, INK)
		skin.set_color("font_focus_color", element, INK)
		skin.set_color("font_disabled_color", element, Color("687085"))
	for mode in ["normal", "hover", "pressed", "disabled", "focus"]:
		var background := Color("fffdf4")
		var edge := Color("68758d")
		match mode:
			"hover": background = Color("e3f5ef")
			"pressed": background = Color("a3ddd0")
			"disabled":
				background = Color("e9e4da")
				edge = Color("c1b9ac")
			"focus":
				background = Color.TRANSPARENT
				edge = Color("097671")
		skin.set_stylebox(mode, "Button", box_style(background, edge, 10))
	var card := box_style(PAPER, NIGHT, 18)
	card.shadow_color = Color("20294594")
	card.shadow_size = 7
	card.shadow_offset = Vector2(0, 6)
	skin.set_stylebox("panel", "PanelContainer", card)
	skin.set_color("font_color", "Label", INK)

func box_style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

func label(parent: Control, words: String, size: int, color := INK) -> Label:
	var node := Label.new()
	node.text = words
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	parent.add_child(node)
	return node

func line(parent: Control, words: String, color := DIM) -> Label:
	var node := label(parent, words, 17, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node

func button(parent: Control, words: String, callback: Callable, enabled := true, primary := false) -> Button:
	var node := Button.new()
	node.text = words
	node.custom_minimum_size.y = 43
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.disabled = not enabled
	if enabled:
		if primary:
			node.add_theme_stylebox_override("normal", box_style(GOLD, NIGHT, 12))
			node.add_theme_stylebox_override("hover", box_style(Color("ffde82"), NIGHT, 12))
			node.add_theme_stylebox_override("pressed", box_style(Color("eba54a"), NIGHT, 12))
		node.pressed.connect(callback)
		if focus_target == null:
			focus_target = node
	parent.add_child(node)
	return node

func show_page(page: String) -> void:
	if is_instance_valid(root):
		remove_child(root)
		root.queue_free()
	touch_buttons.clear()
	game.controls.areas.clear()
	focus_target = null
	root = Control.new()
	root.theme = skin
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport_width := get_viewport().get_visible_rect().size.x
	var show_vehicle := page == "home" and viewport_width >= 1000
	game.camera.h_offset = -4.2 if show_vehicle else 0.0
	if page == "race":
		race_hud()
		return
	var dimmer := ColorRect.new()
	dimmer.color = Color(0.08, 0.15, 0.29, 0.23)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dimmer)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	root.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	var center := CenterContainer.new()
	scroll.add_child(center)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var card_parent: Control = center
	if show_vehicle:
		var row := HBoxContainer.new()
		row.custom_minimum_size.x = viewport_width - 56.0
		center.add_child(row)
		card_parent = row
	var panel := PanelContainer.new()
	card_parent.add_child(panel)
	var scale_factor: float = clampf(game.profile.data.settings.get("scale", 1.0), 0.85, 1.25)
	panel.custom_minimum_size.x = minf(550.0 * scale_factor, viewport_width - 24.0)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	margin.add_child(body)
	var local_theme := skin.duplicate() as Theme
	local_theme.default_font_size = int(20 * scale_factor)
	body.theme = local_theme
	match page:
		"home": home_page(body, scale_factor)
		"garage": garage_page(body, scale_factor)
		"settings": settings_page(body, scale_factor)
		"pause":
			label(body, "Run paused", int(37 * scale_factor))
			button(body, "Resume", game.resume_race, true, true)
			button(body, "Restart course", game.start_run)
			button(body, "Settings", game.open_settings)
			button(body, "Course selection", game.home)
		"result":
			label(body, game.result_title, int(37 * scale_factor))
			line(body, game.result_description)
			if game.save_error:
				line(body, "Progress could not be written to local storage.", Color("923e29"))
			if game.result_title == "Finish reached" and game.selected + 1 < COURSE.COURSES.size() and game.unlocked(game.selected + 1):
				button(body, "Next stage", start_next, true, true)
			button(body, "Run again", game.start_run)
			button(body, "Course selection", game.home)
	if is_instance_valid(focus_target):
		restore_focus.call_deferred(focus_target)

func start_next() -> void:
	game.selected += 1
	game.selected_world = COURSE.COURSES[game.selected].get("world", -1)
	game.start_run()

func restore_focus(target: Control) -> void:
	if is_instance_valid(target) and target.is_inside_tree() and target == focus_target:
		target.grab_focus()

func home_page(body: VBoxContainer, scale_factor: float) -> void:
	label(body, "SWITCHBACK SIGNAL", int(39 * scale_factor), INK)
	line(body, "%d coins in your garage" % game.profile.data.wallet)
	var world: int = game.selected_world
	var first := 0 if world == -1 else 3 + world * 5
	var section := HBoxContainer.new()
	body.add_child(section)
	button(section, "Previous", game.select_world.bind(world - 1))
	var heading := label(section, "Training Routes" if world == -1 else CAMPAIGN.WORLDS[world][0], 19, ACCENT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(section, "Next", game.select_world.bind(world + 1))
	if world >= 0:
		line(body, "World %d of %d   /   %s" % [world + 1, CAMPAIGN.WORLDS.size(), CAMPAIGN.WORLDS[world][5]])
	for i in range(first, first + (3 if world == -1 else 5)):
		var spec: Dictionary = COURSE.COURSES[i]
		var available: bool = game.unlocked(i)
		var record: Dictionary = game.profile.data.records.get(spec.id, {})
		var detail := "   /   Locked"
		if available:
			detail = "   /   %.2f s / %d/3 stars" % [record.ticks / 60.0, record.stars] if not record.is_empty() else ""
		var stage := button(body, spec.name + detail, game.select_course.bind(i), available)
		if game.selected == i and available:
			stage.add_theme_stylebox_override("normal", box_style(Color("c4ede0"), ACCENT, 10))
	var selected: Dictionary = COURSE.COURSES[game.selected]
	var selected_result: Dictionary = game.profile.data.records.get(selected.id, {})
	line(body, selected.brief)
	if selected_result.has("coins"):
		line(body, "Best haul %d coins   /   Best stunts %d" % [selected_result.coins, selected_result.get("stunts", 0)])
	line(body, "Difficulty %d/10   /   Gold %d s   /   Silver %d s" % [selected.get("difficulty", 1), selected.gold, selected.silver], ACCENT)
	var row := HBoxContainer.new()
	body.add_child(row)
	var drive := button(row, "Drive", game.start_run, game.unlocked(game.selected), true)
	if not drive.disabled:
		focus_target = drive
	button(row, "Garage", func(): game.state = "garage"; show_page("garage"))
	button(row, "Settings", game.open_settings)
	line(body, "Gold allows no recoveries. Silver allows one.")

func garage_page(body: VBoxContainer, scale_factor: float) -> void:
	label(body, "Garage", int(38 * scale_factor), ACCENT)
	line(body, "%d coins available" % game.profile.data.wallet)
	for i in range(VEHICLE.VEHICLES.size()):
		var spec: Dictionary = VEHICLE.VEHICLES[i]
		button(body, "%s%s   /   %s" % [" > " if i == game.vehicle_index else "", spec.name, spec.description], select_vehicle.bind(i))
	for part in ["power", "grip", "travel"]:
		var tier: int = game.profile.tier(game.vehicle_index, part)
		var price: int = RULES.upgrade_cost(tier)
		var effect: String = {"power":"Engine  +7.5% drive force", "grip":"Tires  +9% lateral grip", "travel":"Suspension  +7.5 cm travel"}[part]
		button(body, "%s   /   %d of 3   /   %s" % [effect, tier, "%d coins" % price if tier < 3 else "Max"], buy.bind(part), tier < 3 and game.profile.data.wallet >= price)
	if game.save_error:
		line(body, "Progress could not be written to local storage.", Color("923e29"))
	button(body, "Back", game.home)

func select_vehicle(index: int) -> void:
	game.vehicle_index = index
	game.profile.data.vehicle = index
	game.save_profile()
	game.build_world()
	show_page("garage")

func buy(part: String) -> void:
	if game.profile.upgrade(game.vehicle_index, part):
		game.save_profile()
	show_page("garage")

func settings_page(body: VBoxContainer, scale_factor: float) -> void:
	label(body, "Settings", int(37 * scale_factor), ACCENT)
	var settings: Dictionary = game.profile.data.settings
	var volume := label(body, "Master volume", 18)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.05
	slider.value = settings.get("volume", 0.65)
	slider.custom_minimum_size.y = 28
	body.add_child(slider)
	slider.value_changed.connect(func(value: float):
		settings["volume"] = value
		game.audio.set_level(value)
		game.save_profile())
	focus_target = slider
	volume.tooltip_text = "Use left and right arrows to adjust."
	var options := HBoxContainer.new()
	body.add_child(options)
	var quality: int = QUALITY.choose(settings)
	button(options, "Graphics  %s" % QUALITY.NAMES[quality], setting.bind("quality", (quality + 1) % 3))
	button(options, "Interface  %d%%" % int(scale_factor * 100), setting.bind("scale", 0.85 if scale_factor >= 1.25 else (1.0 if scale_factor < 1.0 else 1.25)))
	var trail_camera: bool = settings.get("trail_camera", true)
	button(body, "Camera  %s" % ("Trail" if trail_camera else "Chase"), setting.bind("trail_camera", not trail_camera))
	var touch := HBoxContainer.new()
	body.add_child(touch)
	button(touch, "Touch  %s" % ("On" if game.controls.touch_visible else "Off"), setting.bind("touch", not game.controls.touch_visible))
	button(touch, "Pedals on %s" % ("left" if game.controls.mirrored else "right"), setting.bind("mirror", not game.controls.mirrored))
	button(touch, "FPS %s" % ("On" if settings.get("fps", OS.is_debug_build()) else "Off"), setting.bind("fps", not settings.get("fps", OS.is_debug_build())))
	var key_grid := GridContainer.new()
	key_grid.columns = 2
	body.add_child(key_grid)
	for action in CONTROLS.DEFAULTS:
		var key: int = game.controls.bindings.get(action, CONTROLS.DEFAULTS[action])
		button(key_grid, "%s  %s" % [action.capitalize(), OS.get_keycode_string(key)], bind_key.bind(action))
	button(key_grid, "Reset keys", setting.bind("keys", {}))
	line(body, "Press a key for %s, or Esc to cancel." % game.remap if game.remap != "" else "Gamepad boost uses the right shoulder button.")
	button(body, "Done", game.close_settings)

func bind_key(action: String) -> void:
	game.remap = action
	show_page("settings")

func setting(key: String, value: Variant) -> void:
	game.profile.data.settings[key] = value
	game.controls.configure(game.profile.data.settings)
	game.save_profile()
	show_page("settings")

func race_hud() -> void:
	var top := PanelContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	top.position = Vector2(18, 15)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(stack)
	var factor: float = game.profile.data.settings.get("scale", 1.0)
	route = label(stack, "", int(16 * factor), ACCENT)
	status = label(stack, "", int(23 * factor))
	gate_progress = ProgressBar.new()
	gate_progress.show_percentage = false
	gate_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gate_progress.custom_minimum_size.y = 8
	gate_progress.add_theme_stylebox_override("background", track_style(Color("e2d9bf")))
	gate_progress.add_theme_stylebox_override("fill", track_style(Color("159988")))
	stack.add_child(gate_progress)
	hint = label(stack, "", int(16 * factor), Color("923e29"))
	speed_strip = SPEED_STRIP.new()
	speed_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(speed_strip)
	speed_strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	speed_strip.offset_left = -88 * factor
	speed_strip.offset_right = 88 * factor
	speed_strip.offset_top = -86 * maxf(factor, 1.0)
	speed_strip.offset_bottom = -16
	var actions := HBoxContainer.new()
	root.add_child(actions)
	actions.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	actions.offset_left = -228
	actions.offset_right = -18
	actions.offset_top = 15
	button(actions, "Recover", game.recover).focus_mode = Control.FOCUS_NONE
	button(actions, "Pause", game.pause_race).focus_mode = Control.FOCUS_NONE
	if not game.controls.touch_visible:
		return
	for action in CONTROLS.TOUCH:
		var node := Label.new()
		node.text = {"left":"<", "right":">", "brake":"Brake", "throttle":"Drive", "boost":"Boost"}[action]
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		node.add_theme_color_override("font_color", INK)
		node.add_theme_font_size_override("font_size", 21 if action == "boost" else 27)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(node)
		touch_buttons[action] = node
	style_pedals()
	root.resized.connect(layout_touch)
	layout_touch.call_deferred()

func track_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	return style

func style_pedals() -> void:
	for action in touch_buttons:
		var pedal: Label = touch_buttons[action]
		var fill := GOLD if action == "throttle" else Color("ffab91") if action == "brake" else PAPER
		if action == "boost":
			fill = Color("8fe8d1")
		var style := box_style(fill, NIGHT, 16)
		style.shadow_color = Color("26304aa0")
		style.shadow_size = 4
		style.shadow_offset = Vector2(0, 3)
		pedal.add_theme_stylebox_override("normal", style)

func show_pedal_input() -> void:
	for action in touch_buttons:
		var pressed: bool = game.controls.strength(action) > 0.15
		touch_buttons[action].modulate = Color("dec798") if pressed else Color.WHITE

func layout_touch() -> void:
	if touch_buttons.is_empty():
		return
	for i in range(CONTROLS.TOUCH.size()):
		var action: String = CONTROLS.TOUCH[i]
		var on_right: bool = (i >= 2) != game.controls.mirrored
		var node: Label = touch_buttons[action]
		var width := minf(root.size.x / 5.5, 115)
		if action == "boost":
			node.size = Vector2(width, 50)
			node.position = Vector2(18 + width + 8 if game.controls.mirrored else root.size.x - width - 26, root.size.y - 164)
			game.controls.areas[action] = node.get_global_rect()
			continue
		node.size = Vector2(width, 86)
		node.position = Vector2(root.size.x - 18 - (2 - i % 2) * (width + 8) if on_right else 18 + (i % 2) * (width + 8), root.size.y - 104)
		game.controls.areas[action] = node.get_global_rect()


