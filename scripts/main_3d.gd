extends Node3D

# WILD SURVIVAL - first true 3D environment prototype.
# Placeholder geometry is used until licensed animal/environment assets are added.

var player: CharacterBody3D
var camera: Camera3D
var move_vector := Vector2.ZERO
var hunger := 100.0
var thirst := 100.0
var energy := 100.0
var elapsed := 0.0
var hud: Label

func _ready() -> void:
	_build_world()
	_build_player()
	_build_camera()
	_build_hud()

func _process(delta: float) -> void:
	hunger = maxf(0.0, hunger - delta * 0.12)
	thirst = maxf(0.0, thirst - delta * 0.16)
	energy = maxf(0.0, energy - delta * 0.05)
	elapsed += delta
	if is_instance_valid(hud):
		hud.text = "WILD SURVIVAL   |   LAPAR %d%%   HAUS %d%%   ENERGI %d%%" % [roundi(hunger), roundi(thirst), roundi(energy)]

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var direction := Vector3(move_vector.x, 0.0, move_vector.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	player.velocity.x = direction.x * 4.0
	player.velocity.z = direction.z * 4.0
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	else:
		player.velocity.y = -0.1
	player.move_and_slide()
	if direction.length() > 0.05:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-direction.x, -direction.z), delta * 8.0)
	if is_instance_valid(camera):
		var target := player.global_position + Vector3(0, 3.0, 7.0)
		camera.global_position = camera.global_position.lerp(target, delta * 4.0)
		camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)

func _build_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.69, 0.72)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	var ground := StaticBody3D.new()
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.20, 0.31, 0.16)
	grass.roughness = 1.0
	plane.material = grass
	ground_mesh.mesh = plane
	ground.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(180, 1, 180)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.5
	ground.add_child(ground_collision)
	ground.position.y = -0.5
	add_child(ground)

	# Rolling terrain mounds.
	for i in range(16):
		var hill := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		hill.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.16, 0.27, 0.14)
		mat.roughness = 1.0
		hill.material_override = mat
		var x := float((i * 23) % 110) - 55.0
		var z := float((i * 37) % 110) - 55.0
		hill.position = Vector3(x, -0.2, z)
		hill.scale = Vector3(8.0 + float(i % 4) * 2.0, 1.4, 7.0 + float(i % 3) * 2.0)
		add_child(hill)

	# A small stream with a reflective blue-green surface.
	var water := MeshInstance3D.new()
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(9, 90)
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.08, 0.34, 0.39, 0.82)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.22
	water_mat.metallic = 0.12
	water_mesh.material = water_mat
	water.mesh = water_mesh
	water.position = Vector3(-18, 0.04, 0)
	add_child(water)

	for i in range(75):
		var x := float((i * 17) % 150) - 75.0
		var z := float((i * 29) % 150) - 75.0
		if absf(x + 18.0) < 8.0:
			continue
		_add_tree(Vector3(x, 0, z), 0.75 + float(i % 5) * 0.12)

func _add_tree(pos: Vector3, scale_factor: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * scale_factor
	add_child(tree)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.0
	trunk.mesh = trunk_mesh
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.25, 0.16, 0.09)
	bark.roughness = 1.0
	trunk.material_override = bark
	trunk.position.y = 1.5
	tree.add_child(trunk)
	for j in range(3):
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 1.45 - float(j) * 0.16
		crown_mesh.height = 2.0
		crown.mesh = crown_mesh
		var leaves := StandardMaterial3D.new()
		leaves.albedo_color = Color(0.10 + float(j) * 0.025, 0.25 + float(j) * 0.035, 0.12)
		leaves.roughness = 1.0
		crown.material_override = leaves
		crown.position = Vector3(0, 3.0 + float(j) * 0.75, 0)
		tree.add_child(crown)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1.0, 8)
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.48
	body_mesh.height = 1.5
	body.mesh = body_mesh
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.55, 0.43, 0.28)
	body_mat.roughness = 0.9
	body.material_override = body_mat
	body.rotation_degrees.x = 90
	body.position.y = 0.8
	player.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.5
	collision.shape = shape
	collision.position.y = 0.8
	player.add_child(collision)
	add_child(player)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70
	add_child(camera)
	camera.global_position = Vector3(0, 4, 15)
	camera.look_at(Vector3(0, 1, 8), Vector3.UP)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(24, 20)
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(hud)
	var pad := GridContainer.new()
	pad.columns = 3
	pad.position = Vector2(24, 500)
	pad.add_theme_constant_override("h_separation", 8)
	pad.add_theme_constant_override("v_separation", 8)
	layer.add_child(pad)
	_add_move_button(pad, "", Vector2.ZERO)
	_add_move_button(pad, "MAJU", Vector2(0, -1))
	_add_move_button(pad, "", Vector2.ZERO)
	_add_move_button(pad, "KIRI", Vector2(-1, 0))
	_add_move_button(pad, "MUNDUR", Vector2(0, 1))
	_add_move_button(pad, "KANAN", Vector2(1, 0))

func _add_move_button(parent: GridContainer, title: String, dir: Vector2) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(90, 54)
	button.add_theme_font_size_override("font_size", 14)
	button.button_down.connect(func(): move_vector = dir)
	button.button_up.connect(func(): move_vector = Vector2.ZERO)
	parent.add_child(button)
