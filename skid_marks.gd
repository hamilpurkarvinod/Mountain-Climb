extends MultiMeshInstance3D

const RIBBONS := 32
var next := 0
var previous_frame := -10

func _ready() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("202630")
	paint.roughness = 1.0
	var ribbon := BoxMesh.new()
	ribbon.size = Vector3(0.19, 0.012, 0.52)
	ribbon.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ribbon
	multimesh.instance_count = RIBBONS
	for index in range(RIBBONS):
		multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(0,-1000,0)))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func mark(car: RigidBody3D, tick: int) -> void:
	if tick - previous_frame < 6 or not car.grounded or absf(car.linear_velocity.dot(car.basis.x)) < 1.65:
		return
	previous_frame = tick
	var space := get_world_3d().direct_space_state
	for side in [-1, 1]:
		var origin: Vector3 = car.position + car.basis.z * 0.88 + car.basis.x * side * 0.76
		var ray := PhysicsRayQueryParameters3D.create(origin, origin - Vector3.UP * 1.45, 1, [car.get_rid()])
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			continue
		var normal: Vector3 = hit.normal
		var forward: Vector3 = -car.basis.z.slide(normal).normalized()
		var at: Vector3 = hit.position + normal * 0.012
		multimesh.set_instance_transform(next, Transform3D(Basis.looking_at(forward, normal), at))
		next = (next + 1) % RIBBONS
