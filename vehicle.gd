extends RigidBody3D

const ART = preload("res://course.gd")
const VEHICLES := [
	{"name":"Kestrel", "description":"Balanced ridge scout", "paint":"ed8a52", "power":4200.0, "grip":4.8, "travel":0.91, "mass":960.0},
	{"name":"Tern", "description":"Light and quick, with less grip", "paint":"65c4ea", "power":4350.0, "grip":3.6, "travel":0.82, "mass":830.0},
	{"name":"Moraine", "description":"Long travel for rough climbs", "paint":"dbcb6d", "power":4800.0, "grip":5.4, "travel":1.10, "mass":1140.0}
]
const WHEELS := [Vector3(-0.76, 0, -1.01), Vector3(0.76, 0, -1.01), Vector3(-0.76, 0, 1.04), Vector3(0.76, 0, 1.04)]
var throttle := 0.0
var brake := 0.0
var steer := 0.0
var drive_power := 0.0
var grip := 0.0
var travel := 0.0
var grounded := false
var wheel_contacts := 0
var boost_active := false
var air_trick := false
var wheel_models: Array[Node3D] = []
var reset_target: Transform3D
var pending_reset := false
var slip_time := 0.0
var surface_grip := 1.0
var brake_lamps: StandardMaterial3D
var body_paint: StandardMaterial3D
var clean_paint: Color
var dirt := 0.0
var spin := 0.0

func configure(index: int, profile: RefCounted, quality := 2) -> void:
	var spec: Dictionary = VEHICLES[index]
	mass = spec.mass
	drive_power = spec.power * (1.0 + 0.075 * profile.tier(index, "power"))
	grip = spec.grip * (1.0 + 0.09 * profile.tier(index, "grip"))
	travel = spec.travel + 0.075 * profile.tier(index, "travel")
	can_sleep = false
	continuous_cd = true
	linear_damp = 0.16
	angular_damp = 1.5
	var collision := CollisionShape3D.new()
	var hull := BoxShape3D.new()
	hull.size = Vector3(1.60, 0.68, 2.85)
	collision.shape = hull
	collision.position.y = 0.22
	add_child(collision)
	brake_lamps = make_body(self, index, false, quality)
	body_paint = get_meta("body_paint")
	clean_paint = body_paint.albedo_color
	var rubber := ART.material(Color("162126"))
	var hub := ART.material(Color("a7b4b4"))
	for offset in WHEELS:
		var wheel := Node3D.new()
		add_child(wheel)
		wheel.position = offset + Vector3.DOWN * 0.45
		var tire := CylinderMesh.new()
		tire.height = 0.37
		tire.top_radius = 0.36
		tire.bottom_radius = 0.36
		tire.radial_segments = 14
		ART.shape(wheel, tire, rubber, Vector3.ZERO).rotation.z = PI / 2
		var cap := CylinderMesh.new()
		cap.height = 0.38
		cap.top_radius = 0.19
		cap.bottom_radius = 0.19
		cap.radial_segments = 10
		ART.shape(wheel, cap, hub, Vector3.ZERO).rotation.z = PI / 2
		ART.block(wheel, Vector3(0.41, 0.07, 0.28), rubber, Vector3.ZERO)
		wheel_models.append(wheel)

static func make_body(parent: Node3D, index: int, ghost: bool, quality := 2) -> StandardMaterial3D:
	var paint := ART.material(Color(VEHICLES[index].paint))
	paint.metallic = [0.0, 0.13, 0.28][quality]
	paint.roughness = [0.82, 0.52, 0.32][quality]
	var trim := ART.material(Color("273349"))
	var glass := ART.material(Color("318aad"))
	var body_accent := ART.material(Color(["ffe5a3", "b4f1e1", "fff5d3"][index]))
	var lamps := ART.material(Color("fff1b3"), true)
	if ghost:
		paint.albedo_color = Color(0.30, 0.94, 0.99, 0.36)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ART.block(parent, Vector3(1.7, 0.53, 2.85), paint, Vector3(0, 0.17, 0))
		ART.block(parent, Vector3(1.28, 0.52, 1.23), paint, Vector3(0, 0.67, 0.13))
		return paint
	parent.set_meta("body_paint", paint)
	ART.block(parent, Vector3(1.67, 0.52, 3.0), paint, Vector3(0, 0.20, 0))
	ART.block(parent, Vector3(1.86, 0.23, 0.37), trim, Vector3(0, 0.0, -1.44))
	ART.block(parent, Vector3(1.86, 0.20, 0.28), trim, Vector3(0, 0.02, 1.43))
	ART.block(parent, Vector3(1.32, 0.52, 1.23), glass, Vector3(0, 0.66, 0.12))
	ART.block(parent, Vector3(1.41, 0.14, 1.30), paint, Vector3(0, 0.98, 0.12))
	ART.block(parent, Vector3(0.28, 0.022, 1.16), body_accent, Vector3(0, 1.053, 0.12))
	ART.block(parent, Vector3(0.69, 0.15, 0.038), body_accent, Vector3(0, 0.29, 1.51))
	ART.block(parent, Vector3(0.17, 0.03, 0.73), lamps, Vector3(0.17, 0.47, -0.92))
	var brake_glow := ART.material(Color("ef6554"), true)
	if index == 1:
		ART.block(parent, Vector3(1.45, 0.12, 0.28), trim, Vector3(0, 0.62, 1.22))
	elif index == 2:
		ART.block(parent, Vector3(1.42, 0.17, 1.02), trim, Vector3(0, 1.10, 0.17))
	for side in [-1,1]:
		ART.block(parent, Vector3(0.025, 0.10, 1.3), body_accent, Vector3(side * 0.84, 0.30, 0.12))
		ART.block(parent, Vector3(0.29, 0.16, 0.05), lamps, Vector3(side * 0.56, 0.28, -1.52))
		ART.block(parent, Vector3(0.27, 0.13, 0.05), brake_glow, Vector3(side * 0.59, 0.22, 1.52))

	return brake_glow

func respawn(at: Vector3, direction: Vector3) -> void:
	reset_target = Transform3D(Basis.looking_at(direction), at + Vector3.UP * 0.83)
	pending_reset = true
	slip_time = 0

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if pending_reset:
		state.transform = reset_target
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		pending_reset = false
	var pose := state.transform
	var body_up := pose.basis.y
	var space := state.get_space_state()
	var contacts := 0
	var summed_grip := 0.0
	var grime_contacts := 0
	spin += state.linear_velocity.dot(-pose.basis.z) * state.step / 0.36
	if brake_lamps:
		brake_lamps.emission_energy_multiplier = 1.7 if brake > 0.08 else 0.24
	for wheel in range(WHEELS.size()):
		var offset: Vector3 = pose.basis * WHEELS[wheel]
		var origin := pose.origin + offset
		var ray := PhysicsRayQueryParameters3D.create(origin, origin - body_up * (travel + 0.32), 1, [get_rid()])
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			wheel_models[wheel].position.y = -travel + 0.28
			continue
		contacts += 1
		var conditions: Vector2 = hit.collider.get_meta("surface", Vector2.ONE)
		if hit.collider.get_meta("dusty", false):
			grime_contacts += 1
		summed_grip += conditions.x
		wheel_models[wheel].rotation.x = spin
		var hit_at: Vector3 = hit.position
		var normal: Vector3 = hit.normal
		var contact_velocity := state.linear_velocity + state.angular_velocity.cross(offset)
		var depth := origin.distance_to(hit_at)
		var pressure := clampf((travel - depth) * mass * 23.0 - contact_velocity.dot(normal) * mass * 2.35, 0, mass * 8.5)
		state.apply_force(normal * pressure, offset)
		wheel_models[wheel].position.y = -depth + 0.34
		var forward := -pose.basis.z
		if wheel < 2:
			forward = forward.rotated(body_up, -steer * 0.43)
			wheel_models[wheel].rotation.y = -steer * 0.43
		forward = forward.slide(normal).normalized()
		var right := forward.cross(normal)
		var speed := contact_velocity.dot(forward)
		var power_scale := 1.48 if boost_active else 1.0
		var speed_limit := 29.0 if boost_active else 25.0
		var engine := throttle * drive_power * conditions.y * power_scale * clampf(1.0 - absf(speed) / speed_limit, 0.10, 1.0) / 4.0
		if brake > 0.0:
			engine -= brake * (minf(speed * mass * 2.0, 2700) if speed > 0.6 else 670.0 * clampf(1.0 + speed / 7.0, 0.0, 1.0))
		engine -= speed * (32.0 if throttle < 0.05 else 15.0)
		var sideways := clampf(-contact_velocity.dot(right) * mass * grip * conditions.x / 4.0, -pressure * 0.95 * conditions.x, pressure * 0.95 * conditions.x)
		state.apply_force(forward * clampf(engine, -pressure, pressure) + right * sideways, offset)
	grounded = contacts > 0
	wheel_contacts = contacts
	surface_grip = summed_grip / contacts if grounded else 1.0
	if grime_contacts > 0 and state.linear_velocity.length_squared() > 4.0 and dirt < 0.34:
		dirt = minf(0.34, dirt + state.step * grime_contacts * 0.026)
		body_paint.albedo_color = clean_paint.lerp(Color("766553"), dirt)
	if grounded and absf(steer) > 0.02:
		var drive_direction := signf(state.linear_velocity.dot(-pose.basis.z))
		state.apply_torque(body_up * -steer * drive_direction * mass * 0.46)
	elif not grounded:
		var pitch_power := 9.0 if air_trick else 0.47
		state.apply_torque(pose.basis.z * steer * mass * 0.46 + pose.basis.x * (throttle - brake) * mass * pitch_power)
	if body_up.dot(Vector3.UP) < 0.38 and state.linear_velocity.length() < 3.0:
		slip_time += state.step
	else:
		slip_time = 0.0
