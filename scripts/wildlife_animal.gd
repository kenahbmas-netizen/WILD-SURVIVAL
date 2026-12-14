extends CharacterBody3D
class_name WildlifeAnimal

# Lightweight wildlife behaviour for mobile: graze, wander and flee from the player.
@export var species_name := "RUSA"
@export var move_speed := 2.0
@export var flee_radius := 13.0

var player_target: Node3D
var wander_target := Vector3.ZERO
var state_time := 0.0
var body_color := Color(0.48, 0.34, 0.20)
var move_direction := Vector3.ZERO
var rng := RandomNumberGenerator.new()

func configure(label: String, color: Color, target: Node3D) -> void:
	species_name = label
	body_color = color
	player_target = target

func _ready() -> void:
	rng.randomize()
	_build_visual()
	_pick_wander_target()
	state_time = rng.randf_range(1.0, 3.0)

func _physics_process(delta: float) -> void:
	state_time -= delta
	var desired := Vector3.ZERO
	if is_instance_valid(player_target):
		var away := global_position - player_target.global_position
		away.y = 0.0
		if away.length() < flee_radius:
			desired = away.normalized()
			state_time = 0.5
	if desired == Vector3.ZERO:
		if state_time <= 0.0:
			_pick_wander_target()
		var to_target := wander_target - global_position
		to_target.y = 0.0
		if to_target.length() > 1.2:
			desired = to_target.normalized()
	velocity.x = desired.x * move_speed * (1.7 if is_instance_valid(player_target) and global_position.distance_to(player_target.global_position) < flee_radius else 1.0)
	velocity.z = desired.z * move_speed * (1.7 if is_instance_valid(player_target) and global_position.distance_to(player_target.global_position) < flee_radius else 1.0)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = -0.1
	move_and_slide()
	if desired.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-desired.x, -desired.z), delta * 5.0)

func _pick_wander_target() -> void:
	wander_target = global_position + Vector3(rng.randf_range(-9.0, 9.0), 0.0, rng.randf_range(-9.0, 9.0))
	state_time = rng.randf_range(2.0, 5.0)

func _build_visual() -> void:
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.52
	body_mesh.height = 1.1
	body.mesh = body_mesh
	body.position = Vector3(0, 0.9, 0)
	var material := StandardMaterial3D.new()
	material.albedo_color = body_color
	material.roughness = 0.95
	body.material_override = material
	add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.27
	head_mesh.height = 0.55
	head.mesh = head_mesh
	head.position = Vector3(0, 1.05, -0.58)
	head.material_override = material
	add_child(head)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.25
	collision.shape = shape
	collision.position.y = 0.65
	add_child(collision)
