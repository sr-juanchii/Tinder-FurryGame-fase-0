extends Area2D


@export var prompt_text: String = "[E] Enter Apartment"
@export var target_scene_key: String = "apartment"

var _player_nearby: bool = false


func _ready() -> void:
	add_to_group("interactable")
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _is_player_body(body: Node) -> bool:
	return body.is_in_group("player")


func _on_body_entered(body: Node) -> void:
	if _is_player_body(body):
		_player_nearby = true


func _on_body_exited(body: Node) -> void:
	if _is_player_body(body):
		_player_nearby = false


func can_interact(_player: Node = null) -> bool:
	return _player_nearby and GameManager.can_player_interact()


func get_interaction_prompt(_player: Node = null) -> String:
	return prompt_text


func get_interaction_priority(_player: Node = null) -> int:
	return 10


func interact_with_player(_player: Node) -> void:
	interact()


func interact() -> void:
	if not can_interact():
		return

	GameManager.change_scene_with_loading(target_scene_key)
