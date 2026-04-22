# ============================================================
# pause_menu.gd
# Menú de pausa de Furder.
# Mismo estilo visual que el main menu.
#
# RESPONSABILIDAD ÚNICA:
#   Gestionar la interfaz de pausa superpuesta al juego.
#
# IMPORTANTE:
#   Process Mode = WHEN PAUSED
# ============================================================
extends Control

const FOCUS_FONT_SIZE_DELTA := 4
const FOCUS_TWEEN_DURATION := 0.06


# ═══════════════════════════════════════════════════════════════
# REFERENCIAS
# ═══════════════════════════════════════════════════════════════

@onready var resume_button: Button = $ContentMargin/ContentVBox/ButtonsBox/ResumeButton
@onready var save_button: Button = $ContentMargin/ContentVBox/ButtonsBox/SaveButton
@onready var settings_button: Button = $ContentMargin/ContentVBox/ButtonsBox/SettingsButton
@onready var main_menu_button: Button = $ContentMargin/ContentVBox/ButtonsBox/MainMenuButton
@onready var quit_button: Button = $ContentMargin/ContentVBox/ButtonsBox/QuitButton

var info_dialog: AcceptDialog
var main_menu_confirm_dialog: ConfirmationDialog
var quit_confirm_dialog: ConfirmationDialog
var _focus_after_info_dialog: Control = null
var _base_button_font_sizes: Dictionary = {}
var _focus_font_tweens: Dictionary = {}


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false

	_setup_dialogs()
	_connect_buttons()
	_update_button_states()
	_connect_signals()


func _setup_dialogs() -> void:
	info_dialog = AcceptDialog.new()
	info_dialog.title = "Feature unavailable"
	info_dialog.dialog_text = "This feature is not available yet."
	add_child(info_dialog)
	info_dialog.get_ok_button().text = "OK"
	info_dialog.confirmed.connect(_on_info_dialog_confirmed)

	main_menu_confirm_dialog = ConfirmationDialog.new()
	main_menu_confirm_dialog.title = "Return to main menu"
	main_menu_confirm_dialog.dialog_text = "Unsaved progress will be lost. Continue?"
	add_child(main_menu_confirm_dialog)
	main_menu_confirm_dialog.get_ok_button().text = "Return"
	main_menu_confirm_dialog.get_cancel_button().text = "Stay"
	main_menu_confirm_dialog.confirmed.connect(_on_main_menu_confirmed)
	main_menu_confirm_dialog.canceled.connect(_on_main_menu_canceled)

	quit_confirm_dialog = ConfirmationDialog.new()
	quit_confirm_dialog.title = "Quit game"
	quit_confirm_dialog.dialog_text = "Are you sure you want to quit?"
	add_child(quit_confirm_dialog)
	quit_confirm_dialog.get_ok_button().text = "Quit"
	quit_confirm_dialog.get_cancel_button().text = "Cancel"
	quit_confirm_dialog.confirmed.connect(_on_quit_confirmed)
	quit_confirm_dialog.canceled.connect(_on_quit_canceled)


# ═══════════════════════════════════════════════════════════════
# CONEXIONES
# ═══════════════════════════════════════════════════════════════

func _connect_buttons() -> void:
	var buttons := _get_menu_buttons()

	resume_button.pressed.connect(_on_resume_pressed)
	save_button.pressed.connect(_on_save_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	# Focus circular
	_setup_focus_chain(buttons)
	_setup_focus_feedback(buttons)


func _get_menu_buttons() -> Array[Button]:
	return [
		resume_button,
		save_button,
		settings_button,
		main_menu_button,
		quit_button
	]


func _setup_focus_chain(buttons: Array[Button]) -> void:
	for i in range(buttons.size()):
		var current = buttons[i]
		var next_btn = buttons[(i + 1) % buttons.size()]
		var prev_btn = buttons[(i - 1 + buttons.size()) % buttons.size()]
		current.focus_neighbor_bottom = current.get_path_to(next_btn)
		current.focus_neighbor_top = current.get_path_to(prev_btn)


func _setup_focus_feedback(buttons: Array[Button]) -> void:
	for button in buttons:
		_base_button_font_sizes[button] = button.get_theme_font_size("font_size")
		button.focus_entered.connect(_on_button_focus_entered.bind(button))
		button.focus_exited.connect(_on_button_focus_exited.bind(button))


func _on_button_focus_entered(button: Button) -> void:
	var base_size := int(_base_button_font_sizes.get(button, button.get_theme_font_size("font_size")))
	_animate_button_font_size(button, base_size + FOCUS_FONT_SIZE_DELTA)


func _on_button_focus_exited(button: Button) -> void:
	var base_size := int(_base_button_font_sizes.get(button, button.get_theme_font_size("font_size")))
	_animate_button_font_size(button, base_size)


func _animate_button_font_size(button: Button, target_size: int) -> void:
	var current_size := int(button.get_theme_font_size("font_size"))
	var previous_tween := _focus_font_tweens.get(button) as Tween
	if previous_tween and is_instance_valid(previous_tween):
		previous_tween.kill()

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_button_font_size.bind(button), float(current_size), float(target_size), FOCUS_TWEEN_DURATION)
	_focus_font_tweens[button] = tween


func _set_button_font_size(size: float, button: Button) -> void:
	button.add_theme_font_size_override("font_size", max(1, int(round(size))))


func _update_button_states() -> void:
	# Save desactivado hasta Fase 9
	save_button.disabled = true
	save_button.tooltip_text = "Coming soon"


func _connect_signals() -> void:
	EventBus.game_paused.connect(_on_game_paused)


# ═══════════════════════════════════════════════════════════════
# VISIBILIDAD
# ═══════════════════════════════════════════════════════════════

func _on_game_paused(is_paused: bool) -> void:
	if is_paused:
		visible = true
		resume_button.grab_focus()
	else:
		visible = false


# ═══════════════════════════════════════════════════════════════
# ACCIONES
# ═══════════════════════════════════════════════════════════════

func _on_resume_pressed() -> void:
	GameManager.unpause_game()


func _on_save_pressed() -> void:
	EventBus.save_requested.emit()
	EventBus.notification_show.emit("Save requested.", "info")


func _on_settings_pressed() -> void:
	_show_info_dialog("Settings will be available in a future update.", settings_button)


func _on_main_menu_pressed() -> void:
	main_menu_confirm_dialog.popup_centered()


func _on_main_menu_confirmed() -> void:
	GameManager.unpause_game()
	GameManager.change_scene("main_menu")


func _on_main_menu_canceled() -> void:
	main_menu_button.grab_focus()


func _on_quit_pressed() -> void:
	quit_confirm_dialog.popup_centered()


func _on_quit_confirmed() -> void:
	get_tree().quit()


func _on_quit_canceled() -> void:
	quit_button.grab_focus()


func _show_info_dialog(message: String, focus_target: Control = null) -> void:
	_focus_after_info_dialog = focus_target
	info_dialog.dialog_text = message
	info_dialog.popup_centered()


func _on_info_dialog_confirmed() -> void:
	if _focus_after_info_dialog and is_instance_valid(_focus_after_info_dialog):
		_focus_after_info_dialog.grab_focus()
	_focus_after_info_dialog = null
