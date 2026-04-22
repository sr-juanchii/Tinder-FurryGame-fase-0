extends Node2D


func _ready() -> void:
	if GameManager.is_state(GameManager.GameState.MENU) or \
		GameManager.is_state(GameManager.GameState.LOADING) or \
		GameManager.is_state(GameManager.GameState.NONE):
		GameManager.change_state(GameManager.GameState.PLAYING)

	EventBus.music_stop_requested.emit()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
