# ============================================================
# interaction_component.gd
# Detecta cuando un cuerpo (jugador) entra en zona de interacción.
# Responsabilidad ÚNICA: Informar disponibilidad de interacción.
# NO ejecuta la interacción. Solo detecta proximidad.
# Se implementa en: FASE 4
# ============================================================
extends Area2D
class_name InteractionComponent

signal interaction_available(interactable: Node)
signal interaction_lost()

@export var player_group: StringName = &"player"
@export var require_interactable_capability: bool = true
@export var auto_add_interactable_group_to_owner: bool = false

var _tracked_player_ids: Dictionary = {}
var _current_interactable: Node = null

func _ready() -> void:
	if auto_add_interactable_group_to_owner and owner != null and not owner.is_in_group("interactable"):
		owner.add_to_group("interactable")

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if not _is_player(body):
		return

	_tracked_player_ids[body.get_instance_id()] = true
	_update_interaction_state()


func _on_body_exited(body: Node) -> void:
	if not _is_player(body):
		return

	_tracked_player_ids.erase(body.get_instance_id())
	_update_interaction_state()


func _update_interaction_state() -> void:
	if _tracked_player_ids.is_empty():
		if _current_interactable != null:
			_current_interactable = null
			interaction_lost.emit()
		return

	var candidate := _resolve_interactable_candidate()
	if candidate == null:
		if _current_interactable != null:
			_current_interactable = null
			interaction_lost.emit()
		return

	if _current_interactable != candidate:
		_current_interactable = candidate
		interaction_available.emit(candidate)


func _resolve_interactable_candidate() -> Node:
	var candidate: Node = owner if owner != null else self

	if not require_interactable_capability:
		return candidate

	if candidate.is_in_group("interactable"):
		return candidate
	if candidate.has_method("interact") or candidate.has_method("interact_with_player"):
		return candidate

	return null


func _is_player(body: Node) -> bool:
	if body == null:
		return false
	return body.is_in_group(player_group)
