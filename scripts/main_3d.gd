extends Node3D

# WILD SURVIVAL - mobile gameplay foundation (Godot 4.3)
# Procedural placeholder lion; replace meshes with licensed animated assets later.

const WALK_SPEED := 4.2
const RUN_SPEED := 6.4
const RIVER_CENTER := Vector3(-18.0, 0.0, 0.0)

var player: CharacterBody3D
var camera: Camera3D
var move_vector := Vector2.ZERO
var hunger := 100.0
var thirst := 100.0
var energy := 100.0
var stamina := 100.0
var is_running := false
var is_crouching := false
var night_vision := false
var hud: Label
var message_label: Label
var status_time := 0.0
var world_environment: WorldEnvironment
var lion_visual: Node3D
var body_material: StandardMaterial3D

func _ready() -> void:
	_build_world()
	_build_player()
	_build_camera()
	_build_hud()
	_spawn_wildlife()
	_show_message("Kamu adalah singa. Jelajahi alam liar dan bertahan hidup.")

func _process(delta: float) -> void:
	hunger = maxf(0.0, hunger - delta * 0.035)
	thirst = maxf(0.0, thirst - delta * 0.055)
	if is_running and move_vector.length() > 0.1 and stamina > 0.0:
		stamina = maxf(0.0, stamina - delta * 8.0)
	else:
		stamina = minf(100.0, stamina + delta * 4.0)
	if move_vector.length() < 0.05:
		energy = minf(100.0, energy + delta * 0.35)
	else:
		energy = maxf(0.0, energy - delta * 0.08)
	status_time += delta
	if is_instance_valid(hud) and status_time >= 0.15:
		status_time = 0.0
		var area_text := "Dekat sungai" if _near_water() else "Hutan liar"
		hud.text = "WILD SURVIVAL  |  SINGA\nLapar %d%%   Haus %d%%\nEnergi %d%%   Stamina %d%%\n%s" % [roundi(hunger), roundi(thirst), roundi(energy), roundi(stamina), area_text]

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var direction := Vector3(move_vector.x, 0.0, move_vector.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	var speed := WALK_SPEED
	if is_running and stamina > 1.0 and not is_crouching:
		speed = RUN_SPEED
	if is_crouching:
		speed = 1.7
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	else:
		player.velocity.y = -0.1
	player.move_and_slide()
	if direction.length() > 0.05:
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-direction.x, -direction.z), delta * 8.0)
	if is_instance_valid(camera):
		var target := player.global_position + Vector3(0.0, 4.2, 7.5)
		camera.global_position = camera.global_position.lerp(target, delta * 4.5)
		camera.look_at(player.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)
	if is_instance_valid(lion_visual):
		var bob := 0.035 * sin(Time.get_ticks_msec() * 0.012) if direction.length() > 0.05 else 0.0
		lion_visual.position.y = bob

func _build_world() -> void:
	world_environment = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.69, 0.72)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = env
	add_child(world_environment)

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
		hill.position = Vector3(float((i * 23) % 110) - 55.0, -0.2, float((i * 37) % 110) - 55.0)
		hill.scale = Vector3(8.0 + float(i % 4) * 2.0, 1.4, 7.0 + float(i % 3) * 2.0)
		add_child(hill)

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

func _make_part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, part_scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	part.material_override = mat
	part.position = pos
	part.scale = part_scale
	parent.add_child(part)
	return part

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 0.2, 8)
	lion_visual = Node3D.new()
	player.add_child(lion_visual)
	body_material = StandardMaterial3D.new()
	body_material.albedo_color = Color(0.68, 0.48, 0.23)
	body_material.roughness = 0.9
	var body := SphereMesh.new()
	body.radius = 0.75
	body.height = 1.55
	var body_part := _make_part(lion_visual, body, Color(0.68, 0.48, 0.23), Vector3(0, 0.95, 0), Vector3(1.0, 0.72, 1.45))
	var mane := SphereMesh.new()
	mane.radius = 0.68
	mane.height = 1.35
	_make_part(lion_visual, mane, Color(0.32, 0.17, 0.08), Vector3(0, 1.15, -0.82), Vector3(1.0, 1.0, 0.85))
	var head := SphereMesh.new()
	head.radius = 0.43
	head.height = 0.8
	_make_part(lion_visual, head, Color(0.78, 0.57, 0.30), Vector3(0, 1.25, -1.22), Vector3(0.88, 0.82, 1.0))
	var muzzle := SphereMesh.new()
	muzzle.radius = 0.19
	muzzle.height = 0.3
	_make_part(lion_visual, muzzle, Color(0.24, 0.16, 0.12), Vector3(0, 1.08, -1.55), Vector3(1.0, 0.7, 0.8))
	for side in [-1.0, 1.0]:
		var ear := SphereMesh.new()
		ear.radius = 0.14
		ear.height = 0.22
		_make_part(lion_visual, ear, Color(0.35, 0.19, 0.10), Vector3(side * 0.31, 1.58, -1.12))
		for leg_z in [-0.45, 0.55]:
			var leg := CylinderMesh.new()
			leg.top_radius = 0.14
			leg.bottom_radius = 0.17
			leg.height = 0.75
			_make_part(lion_visual, leg, Color(0.62, 0.43, 0.22), Vector3(side * 0.43, 0.42, leg_z), Vector3(1, 1, 1))
	var tail := CylinderMesh.new()
	tail.top_radius = 0.055
	tail.bottom_radius = 0.075
	tail.height = 1.0
	var tail_part := _make_part(lion_visual, tail, Color(0.58, 0.38, 0.18), Vector3(0, 0.92, 0.95))
	tail_part.rotation.x = -0.9
	var tail_tip := SphereMesh.new()
	tail_tip.radius = 0.13
	tail_tip.height = 0.25
	_make_part(lion_visual, tail_tip, Color(0.12, 0.08, 0.05), Vector3(0, 1.34, 1.35))

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.55
	shape.height = 1.65
	collision.shape = shape
	collision.position.y = 0.85
	player.add_child(collision)
	add_child(player)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70.0
	add_child(camera)
	camera.global_position = Vector3(0, 4.5, 15.5)
	camera.look_at(Vector3(0, 1, 8), Vector3.UP)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(18, 16)
	hud.add_theme_font_size_override("font_size", 18)
	hud.add_theme_color_override("font_color", Color.WHITE)
	hud.add_theme_color_override("font_shadow_color", Color.BLACK)
	hud.add_theme_constant_override("shadow_offset_x", 2)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(hud)

	message_label = Label.new()
	message_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	message_label.position = Vector2(-260, 112)
	message_label.size = Vector2(520, 36)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 16)
	message_label.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(message_label)

	var pad := GridContainer.new()
	pad.columns = 3
	pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pad.position = Vector2(18, -190)
	pad.add_theme_constant_override("h_separation", 7)
	pad.add_theme_constant_override("v_separation", 7)
	layer.add_child(pad)
	_add_move_button(pad, "", Vector2.ZERO)
	_add_move_button(pad, "▲", Vector2(0, -1))
	_add_move_button(pad, "", Vector2.ZERO)
	_add_move_button(pad, "◀", Vector2(-1, 0))
	_add_move_button(pad, "▼", Vector2(0, 1))
	_add_move_button(pad, "▶", Vector2(1, 0))

	var actions := VBoxContainer.new()
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.position = Vector2(-142, -250)
	actions.add_theme_constant_override("separation", 8)
	layer.add_child(actions)
	_add_action_button(actions, "LARI", _toggle_run)
	_add_action_button(actions, "MAKAN", _eat)
	_add_action_button(actions, "MINUM", _drink)
	_add_action_button(actions, "AUM", _roar)
	_add_action_button(actions, "MERUNDUK", _toggle_crouch)
	_add_action_button(actions, "INDRA", _toggle_scent)
	_add_action_button(actions, "MALAM", _toggle_night_vision)

func _add_move_button(parent: GridContainer, title: String, dir: Vector2) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(58, 54)
	button.add_theme_font_size_override("font_size", 20)
	button.button_down.connect(func(): move_vector = dir)
	button.button_up.connect(func(): move_vector = Vector2.ZERO)
	parent.add_child(button)

func _add_action_button(parent: VBoxContainer, title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(112, 40)
	button.add_theme_font_size_override("font_size", 13)
	button.pressed.connect(action)
	parent.add_child(button)

func _toggle_run() -> void:
	is_running = not is_running
	_show_message("Lari aktif" if is_running else "Lari nonaktif")

func _eat() -> void:
	if hunger >= 98.0:
		_show_message("Kamu belum lapar.")
		return
	hunger = minf(100.0, hunger + 28.0)
	_show_message("Singa memakan hasil buruan. (simulasi)")

func _drink() -> void:
	if not _near_water():
		_show_message("Cari sungai atau danau untuk minum.")
		return
	thirst = 100.0
	_show_message("Haus pulih setelah minum.")

func _roar() -> void:
	_show_message("ROARRR! Auman singa menggema di hutan.")

func _toggle_crouch() -> void:
	is_crouching = not is_crouching
	_show_message("Mode mengendap aktif" if is_crouching else "Mode mengendap nonaktif")

func _toggle_scent() -> void:
	_show_message("Indra penciuman aktif: ikuti area sungai untuk menemukan air.")

func _toggle_night_vision() -> void:
	night_vision = not night_vision
	if is_instance_valid(world_environment):
		world_environment.environment.ambient_light_energy = 1.35 if night_vision else 0.7
		world_environment.environment.ambient_light_color = Color(0.72, 0.82, 0.66) if night_vision else Color(0.62, 0.69, 0.72)
	_show_message("Penglihatan malam aktif" if night_vision else "Penglihatan malam nonaktif")

func _near_water() -> bool:
	if not is_instance_valid(player):
		return false
	var flat_player := Vector2(player.global_position.x, player.global_position.z)
	var flat_river := Vector2(RIVER_CENTER.x, RIVER_CENTER.z)
	return flat_player.distance_to(flat_river) < 7.0

func _show_message(value: String) -> void:
	if is_instance_valid(message_label):
		message_label.text = value

func _spawn_wildlife() -> void:
	var WildlifeAnimalScript = preload("res://scripts/wildlife_animal.gd")
	var wildlife_data := [
		["RUSA", Color(0.48, 0.34, 0.20)],
		["RUSA", Color(0.55, 0.40, 0.24)],
		["ZEBRA", Color(0.78, 0.76, 0.68)],
		["RUSA", Color(0.43, 0.29, 0.17)],
		["ZEBRA", Color(0.72, 0.70, 0.64)],
		["RUSA", Color(0.50, 0.36, 0.22)]
	]
	for i in range(wildlife_data.size()):
		var creature = WildlifeAnimalScript.new()
		creature.configure(wildlife_data[i][0], wildlife_data[i][1], player)
		var angle := TAU * float(i) / float(wildlife_data.size())
		var radius := 13.0 + float(i % 3) * 4.0
		creature.position = Vector3(cos(angle) * radius, 0.1, sin(angle) * radius + 8.0)
		add_child(creature)
