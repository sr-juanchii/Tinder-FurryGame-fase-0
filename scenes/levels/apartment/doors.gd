extends Area2D

var player_is_in: bool = false

const DOOR_OPEN_ANIMATION: StringName = &"openeddoor"
const DOOR_CLOSED_ANIMATION: StringName = &"closeddoor"

@export var ThisDoorGoTo: String = "apartment"
@export var Door_Animation: AnimatedSprite2D
@export var prompt_text: String = "[E] Enter"


func _ready() -> void:
	add_to_group("interactable")
	_set_closed_visual()

	if Door_Animation and not Door_Animation.animation_finished.is_connected(_on_door_animation_finished):
		Door_Animation.animation_finished.connect(_on_door_animation_finished)

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _is_player_body(body: Node) -> bool:
	return body.is_in_group("player")


func _on_body_entered(body: Node2D) -> void:
	if _is_player_body(body):
		player_is_in = true
		if Door_Animation:
			Door_Animation.play(DOOR_OPEN_ANIMATION)


func _on_body_exited(body: Node2D) -> void:
	if _is_player_body(body):
		player_is_in = false
		if Door_Animation:
			Door_Animation.play(DOOR_CLOSED_ANIMATION)


func _on_door_animation_finished() -> void:
	if Door_Animation == null:
		return

	if Door_Animation.animation == DOOR_CLOSED_ANIMATION:
		_set_closed_visual()


func _set_closed_visual() -> void:
	if Door_Animation == null:
		return
	if Door_Animation.sprite_frames == null:
		return
	if not Door_Animation.sprite_frames.has_animation(DOOR_CLOSED_ANIMATION):
		return

	var final_frame: int = Door_Animation.sprite_frames.get_frame_count(DOOR_CLOSED_ANIMATION) - 1
	Door_Animation.play(DOOR_CLOSED_ANIMATION)
	Door_Animation.frame = max(final_frame, 0)
	Door_Animation.pause()


func can_interact(_player: Node = null) -> bool:
	return player_is_in and GameManager.can_player_interact()


func get_interaction_prompt(_player: Node = null) -> String:
	return prompt_text


func get_interaction_priority(_player: Node = null) -> int:
	return 10


func interact_with_player(_player: Node) -> void:
	interact()


func interact() -> void:
	if not can_interact():
		return

	GameManager.change_scene_with_loading(ThisDoorGoTo)
