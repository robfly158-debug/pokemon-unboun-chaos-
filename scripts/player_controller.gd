extends CharacterBody3D
## Basic third-person overworld movement. Placeholder capsule mesh — swap
## the MeshInstance3D's mesh (or the whole child) for a real rigged model
## once one exists; nothing else here depends on what the mesh looks like.

const BASE_SPEED := 4.5
const GRAVITY := 18.0

## Multiplied into movement speed. Exposed so the debug cheat menu
## (pause_menu.gd) can boost it for faster map traversal while testing.
var speed_multiplier := 1.0

@onready var camera_pivot: Node3D = $CameraPivot

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# Move relative to the camera's facing so "forward" always means
	# "away from camera," not a fixed world axis.
	var cam_basis := camera_pivot.global_transform.basis
	var forward := -cam_basis.z
	var right := cam_basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()

	var speed := BASE_SPEED * speed_multiplier
	var move_dir := (forward * -input_dir.y + right * input_dir.x)
	if move_dir.length_squared() > 0.0:
		move_dir = move_dir.normalized()
		velocity.x = move_dir.x * speed
		velocity.z = move_dir.z * speed
		look_at(global_position + move_dir, Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * 0.003)

func _ready() -> void:
	# Click-to-capture mouse for camera look. Escape is handled by
	# pause_menu.gd (opens the pause menu and releases the mouse);
	# this script doesn't need its own Escape handling anymore.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
