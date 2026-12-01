extends Node3D

const CAMPAIGN = preload("res://campaign.gd")
const FEATURES = preload("res://track_features.gd")
const WATER = preload("res://basin.gdshader")
const ROCK_CUT = preload("res://rock_cut.gdshader")
const TRAINING := [
	{"id":"relay", "name":"Juniper Relay", "brief":"A wide pine road leads to an old survey bridge.", "gold":24.0, "silver":38.0, "width":9.0, "sky":"8fc9db", "ground":"4f806a", "road":"344650",
	"points":[Vector3(0,0,4), Vector3(0,0,-15), Vector3(0,4,-36), Vector3(0,8,-58), Vector3(0,8,-76), Vector3(8,10,-95), Vector3(17,14,-119), Vector3(17,14,-139)], "gates":[2,4,6], "bridge":3, "gap":-1},
	{"id":"copper", "name":"Copper Narrows", "brief":"Brake for tight bends, then clear the broken ridge.", "gold":29.0, "silver":48.0, "width":7.5, "sky":"e5a981", "ground":"a45547", "road":"563e42",
	"points":[Vector3(0,0,4), Vector3(0,0,-14), Vector3(-12,3,-30), Vector3(-24,8,-46), Vector3(-24,8,-65), Vector3(-24,10,-79), Vector3(-24,8,-83), Vector3(-24,8,-107), Vector3(-10,12,-128), Vector3(5,16,-150), Vector3(5,16,-171)], "gates":[3,7,9], "bridge":7, "gap":5},
	{"id":"frost", "name":"Frostline Station", "brief":"Climb a narrow, icy traverse above the cloud deck.", "gold":34.0, "silver":58.0, "width":6.5, "sky":"b7cce8", "ground":"858ba8", "road":"424c68",
	"points":[Vector3(0,0,4), Vector3(0,0,-17), Vector3(16,6,-35), Vector3(27,11,-54), Vector3(25,14,-74), Vector3(10,20,-91), Vector3(-18,30,-107), Vector3(-18,30,-127), Vector3(-1,34,-150), Vector3(18,42,-173), Vector3(18,42,-195)], "gates":[3,6,8,9], "bridge":6, "gap":-1}
]
static var COURSES: Array = TRAINING + CAMPAIGN.expand()

var dynamic_hazards: Array[Dictionary] = []
var spans: Array[Dictionary] = []
var clouds: Array[Node3D] = []
var spec: Dictionary
var gates: Array[Vector3] = []
var gate_headings: Array[Vector3] = []
var tokens: Array[MeshInstance3D] = []
var hazards: Array[Vector3] = []
var beacon_materials: Array[StandardMaterial3D] = []

static func material(color: Color, emissive := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.35
	return mat

static func shape(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = mat
	parent.add_child(model)
	model.position = at
	return model

static func block(parent: Node3D, size: Vector3, mat: Material, at: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return shape(parent, mesh, mat, at)

func track_direction(at: Vector3, fallback: Vector3) -> Vector3:
	var points: Array = spec.points
	var best := INF
	var heading := fallback
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var distance := Geometry3D.get_closest_point_to_segment(at, a, b).distance_squared_to(at)
		if distance < best:
			best = distance
			heading = Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	return heading

func build(index: int, quality: int) -> void:
	spec = COURSES[index]
	var high := quality == 2
	var world_index: int = spec.get("world", -1)
	var accent := Color(spec.get("accent", "6aeade"))
	var features: Dictionary = spec.get("features", {})
	var points: Array = spec.points
	var road := material(Color(spec.road).lerp(Color("555777"), 0.20))
	var stripe := material(Color("ffd584"), true)
	var coin_gold := material(Color("ffb52d"), true)
	var side := material(accent, true)
	var timber := material(Color("836855"))
	var ground_color := Color(spec.ground)
	var ground := material(Color.from_hsv(ground_color.h, minf(ground_color.s * 1.27 + 0.04, 0.85), minf(ground_color.v * 1.07, 1.0)))
	var shade := material(ground.albedo_color.darkened(0.23))
	var strata := ShaderMaterial.new()
	strata.shader = ROCK_CUT
	strata.set_shader_parameter("stone", ground.albedo_color)
	strata.set_shader_parameter("seam", shade.albedo_color)
	for i in range(points.size() - 1):
		var feature: String = features.get(i, "")
		if i == spec.gap or feature == "gap":
			continue
		var start: Vector3 = points[i]
		var end: Vector3 = points[i + 1]
		var length := start.distance_to(end)
		var piece := StaticBody3D.new()
		add_child(piece)
		piece.position = (start + end) * 0.5
		piece.basis = Basis.looking_at(end - start)
		var width: float = spec.width * (0.82 if feature == "ledge" else 1.0)
		var bridge: bool = i == spec.bridge or feature in FEATURES.BRIDGES
		var deck_mat := timber if bridge else surface_material(feature, road)
		var deck := Vector3(width, 0.9, length + 0.7)
		piece.set_meta("surface", FEATURES.surface(feature))
		piece.set_meta("dusty", feature in ["mud", "ash"])
		block(piece, deck, deck_mat, Vector3.DOWN * 0.45)
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = deck
		collider.shape = box
		piece.add_child(collider)
		collider.position.y = -0.45
		if not bridge and world_index < 5:
			block(piece, Vector3(width * 0.92, 9, length + 0.25), strata, Vector3.DOWN * 5.4)
		for sign_value in [-1, 1]:
			block(piece, Vector3(0.14, 0.055, length), side, Vector3(sign_value * (width * 0.5 - 0.23), 0.03, 0))
			if bridge:
				block(piece, Vector3(0.15, 0.17, length), timber, Vector3(sign_value * width * 0.5, 0.55, 0))
		if bridge and quality > 0:
			for plank in range(int(length / 2.5)):
				block(piece, Vector3(width - 0.32, 0.03, 0.10), road, Vector3(0, 0.027, length * 0.5 - (plank + 0.5) * 2.5))
		if feature in FEATURES.HAZARDS:
			add_hazard(piece, feature, i, accent)
		if feature == "roots":
			for offset in [-3.2, 3.6]:
				block(piece, Vector3(width * 0.64, 0.12, 0.25), timber, Vector3(0, 0.05, offset)).rotation.y = 0.24
				var root := CollisionShape3D.new()
				var bump := BoxShape3D.new()
				bump.size = Vector3(width * 0.64, 0.12, 0.25)
				root.shape = bump
				piece.add_child(root)
				root.position = Vector3(0, 0.05, offset)
				root.rotation.y = 0.24
		if feature in ["collapse", "wind"]:
			spans.append({"body": piece, "collision": collider, "feature": feature, "length": length, "width": width, "start": -1})
		if features.get(i + 1, "") == "gap":
			for side_sign in [-1, 1]:
				var arrow := block(piece, Vector3(0.17, 0.036, 1.6), stripe, Vector3(side_sign * 0.40, 0.042, -length * 0.5 + 2.0))
				arrow.rotation.y = side_sign * 0.54
		var marks := int(length / 4)
		for line in range(marks):
			block(piece, Vector3(0.13, 0.03, 1.25), stripe, Vector3(0, 0.025, (line + 0.5) * length / marks - length / 2))
		if i >= 1 and feature not in FEATURES.HAZARDS:
			for fraction in [0.27, 0.51, 0.75]:
				var coin_mesh := CylinderMesh.new()
				coin_mesh.top_radius = 0.27
				coin_mesh.bottom_radius = 0.27
				coin_mesh.height = 0.10
				coin_mesh.radial_segments = 10
				start = points[i]
				var coin := shape(self, coin_mesh, coin_gold, start.lerp(end, fraction) + Vector3.UP * 0.7)
				coin.rotation.x = PI / 2
				tokens.append(coin)
		if (index == 1 and i == 3) or (index == 2 and i in [2, 7]):
			var rock_at := (start + end) * 0.5 + piece.basis.x * width * 0.29
			var rock := SphereMesh.new()
			rock.radius = 0.8
			rock.height = 1.35
			rock.radial_segments = 6
			rock.rings = 3
			shape(self, rock, shade, rock_at + Vector3.UP * 0.4)
			hazards.append(rock_at)
	var shortcut: Array = spec.get("shortcut", [])
	if not shortcut.is_empty():
		add_shortcut(points[shortcut[0]], points[shortcut[1]], accent, road)
	var indices: Array = spec.gates.duplicate()
	indices.append(points.size() - 1)
	for point_index in indices:
		var forward: Vector3 = points[mini(point_index + 1, points.size() - 1)] - points[maxi(point_index - 1, 0)]
		forward.y = 0
		forward = forward.normalized()
		var gate := Node3D.new()
		add_child(gate)
		gate.position = points[point_index]
		gate.basis = Basis.looking_at(forward)
		gates.append(gate.position)
		gate_headings.append(forward)
		var finish: bool = point_index == points.size() - 1
		var glow := material(Color("ffdd91") if finish else accent, true)
		beacon_materials.append(glow)
		for sign_value in [-1, 1]:
			block(gate, Vector3(0.22, 3.2, 0.25), glow, Vector3(sign_value * spec.width * 0.49, 1.6, 0))
		block(gate, Vector3(spec.width, 0.22, 0.25), glow, Vector3(0, 3.2, 0))
		if finish:
			for tile in range(10):
				if tile % 2 == 0:
					block(gate, Vector3(spec.width / 10, 0.1, 0.29), road, Vector3((tile - 4.5) * spec.width / 10, 3.2, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 951 + index
	if world_index >= 0:
		landscape(world_index, quality, rng, ground, shade, accent)
		return
	for i in range(42 if high else 19):
		var mountain := CylinderMesh.new()
		mountain.top_radius = rng.randf_range(1, 13)
		mountain.bottom_radius = rng.randf_range(18, 53)
		mountain.height = rng.randf_range(16, 68)
		mountain.radial_segments = 5
		var flank: float = -1.0 if i % 2 == 0 else 1.0
		var model := shape(self, mountain, ground if i % 3 == 0 else shade, Vector3(flank * rng.randf_range(66, 245), rng.randf_range(-49, -22), rng.randf_range(-290, 37)))
		model.rotation.y = rng.randf_range(0, TAU)
	for i in range(16 if high else 7):
		var p: Vector3 = points[i % (points.size() - 1)]
		var cone := CylinderMesh.new()
		cone.top_radius = 0.1
		cone.bottom_radius = 1.3
		cone.height = 3.8
		cone.radial_segments = 5
		var lateral := 1 if i % 2 == 0 else -1
		var tree_at := p + Vector3(lateral * rng.randf_range(5.3,11.5), -2.0, rng.randf_range(-5,4))
		block(self, Vector3(2.8, 6, 2.8), ground, tree_at + Vector3.DOWN * 4.1)
		shape(self, cone, shade, tree_at)


func surface_material(feature: String, road: StandardMaterial3D) -> StandardMaterial3D:
	match feature:
		"ice":
			var ice := material(Color("587f9d"))
			ice.roughness = 0.28
			return ice
		"mud": return material(Color("685142"))
		"ash": return material(Color("66585f"))
		"ledge": return material(road.albedo_color.darkened(0.15))
	return road

func add_shortcut(start: Vector3, end: Vector3, accent: Color, road: StandardMaterial3D) -> void:
	var branch := StaticBody3D.new()
	add_child(branch)
	branch.position = (start + end) * 0.5 - Vector3.UP * 0.10
	branch.basis = Basis.looking_at(end - start)
	var size := Vector3(4.1, 0.55, start.distance_to(end) + 0.4)
	block(branch, size, material(road.albedo_color.lightened(0.13)), Vector3.DOWN * 0.275)
	var shape_node := CollisionShape3D.new()
	var hull := BoxShape3D.new()
	hull.size = size
	shape_node.shape = hull
	branch.add_child(shape_node)
	shape_node.position.y = -0.275
	var signal_mat := material(accent, true)
	for side in [-1, 1]:
		block(branch, Vector3(0.12, 0.035, size.z), signal_mat, Vector3(side * 1.94, 0.03, 0))
	for end_sign in [-1, 1]:
		block(branch, Vector3(0.2, 1.6, 0.2), signal_mat, Vector3(-1.92, 0.8, end_sign * (size.z * 0.5 - 2.5)))

func add_hazard(piece: Node3D, feature: String, index: int, accent: Color) -> void:
	var at := piece.position
	var warning := material(Color("f2a367"), true)
	var hazard_mat := material(accent.lerp(Color("ff903f"), 0.33), feature in ["vent", "slag"])
	var model := Node3D.new()
	add_child(model)
	if feature in ["vent", "wash"]:
		var jet := CylinderMesh.new()
		jet.radial_segments = 9
		jet.top_radius = 0.20 if feature == "vent" else 0.72
		jet.bottom_radius = 0.72
		jet.height = 1.6 if feature == "vent" else 0.46
		if feature == "wash":
			hazard_mat.albedo_color = Color("92e8ef")
		shape(model, jet, hazard_mat, Vector3.ZERO)
	else:
		var rock := SphereMesh.new()
		rock.radius = 0.8
		rock.height = 1.5
		rock.radial_segments = 6
		rock.rings = 3
		shape(model, rock, hazard_mat, Vector3.ZERO)
	for side in [-1, 1]:
		block(piece, Vector3(1.05, 0.032, 0.17), warning, Vector3(side * (spec.width * 0.5 - 0.7), 0.04, 0))
	var lamp := block(piece, Vector3(0.24, 0.65, 0.24), warning, Vector3(spec.width * 0.5 - 0.17, 0.35, 0))
	dynamic_hazards.append({"type": feature, "model": model, "center": at, "right": piece.basis.x, "offset": index * 43, "lamp": lamp})
	var initial: Dictionary = FEATURES.sample(feature, at, piece.basis.x, 0, index * 43)
	model.position = initial.at
	model.visible = initial.active

func tick_features(tick: int, car: RigidBody3D) -> String:
	for item in dynamic_hazards:
		var sample: Dictionary = FEATURES.sample(item.type, item.center, item.right, tick, item.offset)
		var model: Node3D = item.model
		model.position = sample.at
		model.visible = sample.active
		model.rotation.z = sin(tick * 0.065) * 0.35
		item.lamp.scale.y = 1.5 if sample.active else 0.65
		if sample.active and model.position.distance_squared_to(car.position) < 1.42:
			if item.type == "wash":
				var across: Vector3 = item.right
				car.apply_central_force(across * car.mass * 5.0)
			else:
				return "Rockfall" if item.type == "rockfall" else ("Heat vent" if item.type == "vent" else "Moving slag")
	for span in spans:
		var body: StaticBody3D = span.body
		var local := body.to_local(car.position)
		var on_span: bool = absf(local.z) < span.length * 0.5 and absf(local.x) < span.width * 0.57 and local.y > -0.85 and local.y < 2.8
		if span.feature == "wind":
			if on_span:
				car.apply_central_force(body.basis.x * car.mass * (0.8 + 1.35 * sin(tick * 0.043)))
		elif span.start >= 0:
			if tick - span.start >= 465:
				var collider: CollisionShape3D = span.collision
				if not collider.disabled:
					collider.set_deferred("disabled", true)
					# Keep world coordinates stable for checkpoints while the deck falls away.
				body.position.y = float(body.get_meta("deck_y")) - minf(9.0, (tick - span.start - 465) * 0.11)
			elif tick - span.start >= 280 and on_span:
				body.rotation.z = sin(tick * 0.32) * 0.012
		elif on_span:
			span.start = tick
			body.set_meta("deck_y", body.position.y)
			body.set_meta("deck_basis", body.basis)
	return ""

func reset_features() -> void:
	for span in spans:
		if span.feature == "collapse" and span.start >= 0:
			var body: StaticBody3D = span.body
			body.position.y = body.get_meta("deck_y")
			body.basis = body.get_meta("deck_basis")
			span.collision.set_deferred("disabled", false)
			span.start = -1

func move_clouds(delta: float) -> void:
	for cloud in clouds:
		cloud.position.x += delta * float(cloud.get_meta("drift"))
		if cloud.position.x > 230:
			cloud.position.x = -230

func face_coins(viewpoint: Vector3) -> void:
	for coin in tokens:
		if coin.visible:
			var offset := viewpoint - coin.position
			coin.rotation.y = atan2(offset.x, offset.z)

func cone(radius: float, top: float, height: float, sides: int) -> CylinderMesh:
	var model := CylinderMesh.new()
	model.bottom_radius = radius
	model.top_radius = top
	model.height = height
	model.radial_segments = sides
	return model

func scenery(mesh: Mesh, mat: Material, at: Vector3, extent: float, shadow := false) -> MeshInstance3D:
	var model := shape(self, mesh, mat, at)
	model.visibility_range_end = extent
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return model

func landscape(world: int, quality: int, rng: RandomNumberGenerator, ground: StandardMaterial3D, shade: StandardMaterial3D, accent: Color) -> void:
	var points: Array = spec.points
	var last: Vector3 = points.back()
	var ridge := cone(1.0, 0.22, 1.0, 5 if quality == 0 else 7)
	var peak := cone(1.0, 0.08, 1.0, 6)
	var peak_cap := cone(1.0, 0.24, 1.0, 6)
	var pale := material(ground.albedo_color.lightened(0.28))
	var detail := material(accent.darkened(0.25))
	var cloud := material(Color(spec.sky).lightened(0.63))
	cloud.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fog_mesh := SphereMesh.new()
	fog_mesh.radial_segments = 10
	fog_mesh.rings = 5
	var basin_y := -43.0 if world == 5 else (-15.0 if world in [3,4] else -20.0)
	var basin := material(Color(["93b2cf","c68c6c","377f69","d85231","2c91a7","b8b8ef"][world]), world == 3)
	basin.roughness = 0.36 if quality > 0 and world in [2,3,4] else 1.0
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(530, absf(last.z) + 375)
	var basin_surface: Material = basin
	if quality > 0 and world in [2,3,4]:
		var waves := ShaderMaterial.new()
		waves.shader = WATER
		waves.set_shader_parameter("deep_color", basin.albedo_color.darkened(0.15))
		waves.set_shader_parameter("light_color", accent.lightened(0.18))
		waves.set_shader_parameter("detail", 0.23 if quality == 1 else 0.45)
		basin_surface = waves
	scenery(floor_mesh, basin_surface, Vector3(0, basin_y, last.z * 0.5), 610)
	for i in range([19, 28, 39][quality]):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x: float = side * rng.randf_range(54, 178)
		var z := rng.randf_range(last.z - 80, 35)
		var h := rng.randf_range(26, 66) * (1.28 if world in [0,3] else 1.0)
		var width := rng.randf_range(13, 44)
		var at := Vector3(x, basin_y + h * 0.43, z)
		var rock := scenery(peak if world in [0,3] else ridge, ground if i % 3 else shade, at, 525)
		rock.scale = Vector3(width, h, width * rng.randf_range(0.75, 1.32))
		rock.rotation.y = rng.randf_range(0, TAU)
		if world == 0 and i % 2 == 0:
			var cap := scenery(peak_cap, cloud, at + Vector3.UP * (h * 0.345), 470)
			cap.rotation.y = rock.rotation.y
			cap.scale = Vector3(width * 0.412, h * 0.32, rock.scale.z * 0.412)
		if world == 1 and i % 2 == 0:
			var band := scenery(ridge, pale, at + Vector3.UP * h * 0.05, 380)
			band.scale = Vector3(width * 0.76, h * 0.12, width * 0.76)
	for i in range([7, 13, 22][quality]):
		var point: Vector3 = points[(i * 3 + 1) % points.size()]
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := point + Vector3(side * rng.randf_range(7.5, 17.0), -3.0, rng.randf_range(-3, 3))
		if world == 5:
			var beacon := scenery(ridge, detail, at + Vector3.DOWN * 3, 102)
			beacon.scale = Vector3(2.5, 5, 2.5)
			continue
		var pillar := scenery(ridge, shade, at + Vector3.DOWN * 5, 120)
		pillar.scale = Vector3(2.0, 9.5, 2.1)
		if world in [0,2,4]:
			var tree := scenery(peak if world == 0 else fog_mesh, detail if world == 2 else pale, at + Vector3.UP * 1.1, 125, quality == 2)
			tree.scale = Vector3(1.4, 3.9 if world == 0 else 2.1, 1.4)
		else:
			var stone := scenery(ridge, pale, at + Vector3.UP * 0.8, 120)
			stone.scale = Vector3(1.4, 2.2, 1.8)
	for i in range([3, 6, 10][quality]):
		var at := Vector3(rng.randf_range(-120,120), basin_y + rng.randf_range(5,14), rng.randf_range(last.z - 65, 10))
		var mist := scenery(fog_mesh, cloud if world != 3 else pale, at, 365)
		mist.scale = Vector3(rng.randf_range(11,28), rng.randf_range(1.2,3.5), rng.randf_range(7,18))
		mist.set_meta("drift", 0.7 + i * 0.18)
		clouds.append(mist)
	add_landmark(world, quality, points[int(points.size() * 0.5)], pale, detail)
	var signpost := Label3D.new()
	signpost.text = spec.name
	signpost.font_size = 31
	signpost.outline_size = 7
	signpost.modulate = accent
	signpost.pixel_size = 0.017
	signpost.position = Vector3(spec.width * 0.44, 2.0, -8)
	signpost.visibility_range_end = 40
	add_child(signpost)

func add_landmark(world: int, quality: int, point: Vector3, stone: Material, accent: Material) -> void:
	var at := point + Vector3(21 if int(spec.level) % 2 == 0 else -21, -4, -2)
	match world:
		0, 5:
			var mast := cone(0.85, 0.42, 10.0, 6)
			scenery(mast, stone, at + Vector3.UP * 3.1, 250)
			var lamp := SphereMesh.new()
			lamp.radius = 1.1
			lamp.height = 2.2
			scenery(lamp, accent, at + Vector3.UP * 9, 250)
		1:
			var arch := TorusMesh.new()
			arch.inner_radius = 4.8
			arch.outer_radius = 6.2
			arch.rings = 12
			arch.ring_segments = 7
			var rock := scenery(arch, stone, at + Vector3.UP * 6, 245)
			rock.rotation.x = PI / 2
		2:
			scenery(cone(5.0, 3.0, 19.0, 7), stone, at - Vector3.UP * 2, 220)
			for i in range(2 + quality):
				var fall := Vector3(at.x - 3 - i * 0.5, at.y - 2, at.z + i * 1.5)
				var falls := block(self, Vector3(0.30, 16.5 - i, 1.2), material(Color("99dedb"), true), fall)
				falls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var plunge := scenery(SphereMesh.new(), material(Color("c3f5ef")), at - Vector3.UP * 10.4, 145)
			plunge.scale = Vector3(4.2, 0.30, 4.2)
		3:
			scenery(cone(9, 2.8, 14, 8), stone, at - Vector3.UP * 1.8, 250)
			scenery(cone(3.2, 1.4, 0.4, 8), material(Color("ff7340"), true), at + Vector3.UP * 5.3, 220)
		4:
			scenery(cone(2.25, 1.5, 13, 9), stone, at + Vector3.UP * 2, 280)
			scenery(cone(1.65, 0.2, 2.3, 9), accent, at + Vector3.UP * 9, 280)
