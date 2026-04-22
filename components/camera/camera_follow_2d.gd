extends Camera2D
class_name CameraFollow2D


@export_group("Target")
@export var target_path: NodePath
@export var target_group: StringName = &"player"

@export_group("Level Bounds")
@export var apply_bounds: bool = true
@export var level_left: float = 0.0
@export var level_right: float = 1920.0
@export var level_top: float = 0.0
@export var level_bottom: float = 1080.0

@export_group("Horizontal Follow")
@export_range(0.0, 512.0, 1.0) var deadzone_half_width: float = 64.0
@export_range(0.0, 512.0, 1.0) var look_ahead_distance: float = 96.0
@export_range(0.1, 30.0, 0.1) var look_ahead_smooth_speed: float = 8.0
@export_range(0.1, 30.0, 0.1) var follow_smooth_speed: float = 10.0

@export_group("Vertical")
@export var use_fixed_center_y: bool = true
@export var fixed_y_override_enabled: bool = false
@export var fixed_y_override: float = 0.0

var _target: Node2D = null
var _fixed_y: float = 0.0
var _look_ahead_target_x: float = 0.0
var _look_ahead_current_x: float = 0.0
var _last_target_x: float = 0.0


func _ready() -> void:
	position_smoothing_enabled = false
	_resolve_target()
	_apply_limits()
	_refresh_fixed_y()

	if _target == null:
		push_warning("[CameraFollow2D] No se encontro target para la camara")
		return

	_last_target_x = _target.global_position.x
	_snap_to_target()


func _process(delta: float) -> void:
	if _target == null:
		_resolve_target()
		if _target == null:
			return
		_last_target_x = _target.global_position.x
		_refresh_fixed_y()
		_snap_to_target()

	if not _can_follow():
		return

	_update_look_ahead(delta)
	_update_follow(delta)


func _resolve_target() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node2D

	if _target != null:
		return

	var group_target: Node = get_tree().get_first_node_in_group(target_group)
	if group_target is Node2D:
		_target = group_target as Node2D


func _apply_limits() -> void:
	if not apply_bounds:
		return

	limit_left = int(level_left)
	limit_top = int(level_top)
	limit_right = int(level_right)
	limit_bottom = int(level_bottom)


func _refresh_fixed_y() -> void:
	if fixed_y_override_enabled:
		_fixed_y = fixed_y_override
		return

	if use_fixed_center_y:
		_fixed_y = (level_top + level_bottom) * 0.5
		return

	if _target != null:
		_fixed_y = _target.global_position.y


func _can_follow() -> bool:
	if not is_instance_valid(GameManager):
		return true

	return GameManager.is_state(GameManager.GameState.PLAYING)


func _update_look_ahead(delta: float) -> void:
	var current_target_x: float = _target.global_position.x
	var movement_x: float = current_target_x - _last_target_x
	_last_target_x = current_target_x

	if absf(movement_x) > 0.01:
		_look_ahead_target_x = sign(movement_x) * look_ahead_distance
	else:
		_look_ahead_target_x = 0.0

	var look_weight: float = _exp_weight(look_ahead_smooth_speed, delta)
	_look_ahead_current_x = lerpf(_look_ahead_current_x, _look_ahead_target_x, look_weight)


func _update_follow(delta: float) -> void:
	var desired_x: float = _target.global_position.x + _look_ahead_current_x
	var current_x: float = global_position.x
	var distance_x: float = desired_x - current_x
	var deadzone_target_x: float = current_x

	if absf(distance_x) > deadzone_half_width:
		deadzone_target_x = desired_x - (sign(distance_x) * deadzone_half_width)

	var follow_weight: float = _exp_weight(follow_smooth_speed, delta)
	var next_x: float = lerpf(current_x, deadzone_target_x, follow_weight)
	global_position = Vector2(next_x, _fixed_y)


func _snap_to_target() -> void:
	global_position = Vector2(_target.global_position.x, _fixed_y)


func _exp_weight(speed: float, delta: float) -> float:
	if speed <= 0.0:
		return 1.0
	return 1.0 - exp(-speed * delta)