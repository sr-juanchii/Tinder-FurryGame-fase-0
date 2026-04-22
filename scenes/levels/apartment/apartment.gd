extends Node2D

const PLAYER_Z_DEFAULT: int = 2
const PLAYER_Z_BEHIND_FOREGROUND: int = 0
const DOOR_LIGHT_FLICKER_AMOUNT: float = 0.035

@onready var player: CharacterBody2D = $Player
@onready var foreground_overlay: Sprite2D = get_node_or_null("Environment/ForegroundOverlay") as Sprite2D
@onready var apartment_door_left: Area2D = get_node_or_null("Environment/ApartmentDoorLeft") as Area2D
@onready var apartment_door_right: Area2D = get_node_or_null("Environment/ApartmentDoorRight") as Area2D
@onready var door_light_left: PointLight2D = get_node_or_null("LightingRig/PointLight2D") as PointLight2D
@onready var door_light_right: PointLight2D = get_node_or_null("LightingRig/PointLight2D2") as PointLight2D

var _player_in_foreground_trigger: bool = false
var _door_light_base_energy_left: float = 0.0
var _door_light_base_energy_right: float = 0.0
var _door_light_time: float = 0.0


func _ready() -> void:
	if GameManager.is_state(GameManager.GameState.MENU) or \
		GameManager.is_state(GameManager.GameState.LOADING) or \
		GameManager.is_state(GameManager.GameState.NONE):
		GameManager.change_state(GameManager.GameState.PLAYING)

	EventBus.music_stop_requested.emit()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_connect_door_signals()
	_cache_door_light_base_energy()
	_update_overlay_and_player_layer()


func _process(delta: float) -> void:
	_door_light_time += delta
	_update_door_light_flicker()


func _on_foreground_trigger_area_entered(area: Area2D) -> void:
	if not _is_player_interaction_area(area):
		return

	_player_in_foreground_trigger = true
	_update_overlay_and_player_layer()


func _on_foreground_trigger_area_exited(area: Area2D) -> void:
	if not _is_player_interaction_area(area):
		return

	_player_in_foreground_trigger = false
	_update_overlay_and_player_layer()


func _is_player_interaction_area(area: Area2D) -> bool:
	if area == null:
		return false

	var area_owner: Node = area.get_parent()
	if area_owner == null:
		return false

	return area_owner.is_in_group("player")


func _connect_door_signals() -> void:
	for door in [apartment_door_left, apartment_door_right]:
		if door == null:
			continue
		if not door.body_entered.is_connected(_on_door_body_entered):
			door.body_entered.connect(_on_door_body_entered)
		if not door.body_exited.is_connected(_on_door_body_exited):
			door.body_exited.connect(_on_door_body_exited)


func _on_door_body_entered(_body: Node2D) -> void:
	_update_overlay_and_player_layer()


func _on_door_body_exited(_body: Node2D) -> void:
	_update_overlay_and_player_layer()


func _is_any_apartment_door_open() -> bool:
	for door in [apartment_door_left, apartment_door_right]:
		if door == null:
			continue
		if door.get("player_is_in") == true:
			return true

	return false


func _update_overlay_and_player_layer() -> void:
	var should_show_overlay: bool = foreground_overlay != null and _player_in_foreground_trigger and _is_any_apartment_door_open()

	if foreground_overlay != null:
		foreground_overlay.visible = should_show_overlay

	player.z_index = PLAYER_Z_BEHIND_FOREGROUND if should_show_overlay else PLAYER_Z_DEFAULT


func _cache_door_light_base_energy() -> void:
	if door_light_left != null:
		_door_light_base_energy_left = door_light_left.energy

	if door_light_right != null:
		_door_light_base_energy_right = door_light_right.energy


func _update_door_light_flicker() -> void:
	if door_light_left != null:
		var wave_a: float = sin(_door_light_time * 5.7)
		var wave_b: float = sin(_door_light_time * 11.9 + 0.8)
		var flicker_left: float = (wave_a * 0.65) + (wave_b * 0.35)
		door_light_left.energy = maxf(_door_light_base_energy_left + (flicker_left * DOOR_LIGHT_FLICKER_AMOUNT), 0.0)

	if door_light_right != null:
		var wave_c: float = sin(_door_light_time * 6.1 + 1.7)
		var wave_d: float = sin(_door_light_time * 13.3 + 0.4)
		var flicker_right: float = (wave_c * 0.62) + (wave_d * 0.38)
		door_light_right.energy = maxf(_door_light_base_energy_right + (flicker_right * DOOR_LIGHT_FLICKER_AMOUNT), 0.0)
