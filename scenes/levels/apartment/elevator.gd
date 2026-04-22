extends Area2D

var player_is_in: bool = false

const ELEVATOR_OPEN_ANIMATION: StringName = &"openelevator"
const ELEVATOR_CLOSED_ANIMATION: StringName = &"closedelevator"

@export var ThisDoorGoTo: String = "game_hub"
@export var Elevator_Animation: AnimatedSprite2D
@export var prompt_text: String = "[E] Return to Hub"


func _ready() -> void:
	add_to_group("interactable")
	_set_closed_visual()

	if Elevator_Animation and not Elevator_Animation.animation_finished.is_connected(_on_elevator_animation_finished):
		Elevator_Animation.animation_finished.connect(_on_elevator_animation_finished)

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _is_player_body(body: Node) -> bool:
	return body.is_in_group("player")

func _on_body_entered(body: Node2D) -> void:
	if _is_player_body(body):
		player_is_in = true
		if Elevator_Animation:
			Elevator_Animation.play(ELEVATOR_OPEN_ANIMATION)


func _on_body_exited(body: Node2D) -> void:
	if _is_player_body(body):
		player_is_in = false
		if Elevator_Animation:
			Elevator_Animation.play(ELEVATOR_CLOSED_ANIMATION)


func _on_elevator_animation_finished() -> void:
	if Elevator_Animation == null:
		return

	if Elevator_Animation.animation == ELEVATOR_CLOSED_ANIMATION:
		_set_closed_visual()


func _set_closed_visual() -> void:
	if Elevator_Animation == null:
		return
	if Elevator_Animation.sprite_frames == null:
		return
	if not Elevator_Animation.sprite_frames.has_animation(ELEVATOR_CLOSED_ANIMATION):
		return

	var final_frame: int = Elevator_Animation.sprite_frames.get_frame_count(ELEVATOR_CLOSED_ANIMATION) - 1
	Elevator_Animation.play(ELEVATOR_CLOSED_ANIMATION)
	Elevator_Animation.frame = max(final_frame, 0)
	Elevator_Animation.pause()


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
