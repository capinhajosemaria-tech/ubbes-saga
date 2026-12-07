class_name RtsCamera
extends Node3D
## High strategy camera, Frostpunk-like. This node is the point on the ground we look at;
## the Camera3D orbits it. WASD / arrows move, mouse wheel zooms, Q / E or middle-drag turn.
## Close up the view is lower (see the buildings), far away it looks down on the village.

@export var min_distance := 10.0
@export var max_distance := 170.0
@export var bounds := 225.0
## Pan speed as a share of the zoom distance per second, so it feels the same at any zoom.
@export var pan_speed := 0.9
@export var rotate_speed := 1.6
@export var near_pitch_deg := 32.0
@export var far_pitch_deg := 62.0
@export var smoothing := 10.0

var camera: Camera3D
## Ground height under a point (x, z); set by main so the camera follows hills. Optional.
var ground_height: Callable

var _target_pos := Vector3.ZERO
var _yaw := deg_to_rad(35.0)
var _target_yaw := deg_to_rad(35.0)
var _distance := 45.0
var _target_distance := 45.0
var _dragging := false


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 45.0
	camera.far = 2000.0
	add_child(camera)
	camera.current = true
	_target_pos = position
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button:
		match button.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if button.pressed:
					_target_distance = maxf(min_distance, _target_distance * 0.88)
			MOUSE_BUTTON_WHEEL_DOWN:
				if button.pressed:
					_target_distance = minf(max_distance, _target_distance / 0.88)
			MOUSE_BUTTON_MIDDLE:
				_dragging = button.pressed
		return
	var motion := event as InputEventMouseMotion
	if motion and _dragging:
		_target_yaw -= motion.relative.x * 0.006


func _process(delta: float) -> void:
	var move_input := Input.get_vector("cam_left", "cam_right", "cam_forward", "cam_back")
	if move_input != Vector2.ZERO:
		var flat := Basis(Vector3.UP, _target_yaw)
		var move := flat * Vector3(move_input.x, 0.0, move_input.y)
		_target_pos += move * _target_distance * pan_speed * delta
		_target_pos.x = clampf(_target_pos.x, -bounds, bounds)
		_target_pos.z = clampf(_target_pos.z, -bounds, bounds)
	var turn := Input.get_axis("cam_rotate_left", "cam_rotate_right")
	_target_yaw += turn * rotate_speed * delta

	if ground_height.is_valid():
		_target_pos.y = maxf(float(ground_height.call(_target_pos.x, _target_pos.z)), 0.0)
	var t := 1.0 - exp(-delta * smoothing)
	position = position.lerp(_target_pos, t)
	_yaw = lerpf(_yaw, _target_yaw, t)
	_distance = lerpf(_distance, _target_distance, t)
	_apply()


func _apply() -> void:
	rotation = Vector3(0.0, _yaw, 0.0)
	var k := inverse_lerp(min_distance, max_distance, _distance)
	var pitch := deg_to_rad(lerpf(near_pitch_deg, far_pitch_deg, k))
	camera.position = Vector3(0.0, sin(pitch) * _distance, cos(pitch) * _distance)
	camera.rotation = Vector3(-pitch, 0.0, 0.0)
	# Never dip into a hill behind the target.
	if ground_height.is_valid() and is_inside_tree():
		var cp := camera.global_position
		var floor_y := float(ground_height.call(cp.x, cp.z)) + 3.0
		if cp.y < floor_y:
			camera.global_position.y = floor_y


## Distance from the camera to the point it looks at.
func distance() -> float:
	return _distance


## Jump to look at a point (used by the benchmark).
func look_at_point(p: Vector3, dist: float, yaw_deg: float) -> void:
	_target_pos = p
	position = p
	_target_distance = clampf(dist, min_distance, max_distance)
	_distance = _target_distance
	_target_yaw = deg_to_rad(yaw_deg)
	_yaw = _target_yaw
	_apply()
