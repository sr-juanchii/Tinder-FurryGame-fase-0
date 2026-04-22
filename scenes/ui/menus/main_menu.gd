# ============================================================
# main_menu.gd
# Menú principal de Furder.
#
# RESPONSABILIDAD ÚNICA:
#   Gestionar la navegación del menú principal.
#   Botones de texto plano estilo minimalista.
#
# LAYOUT:
#   Título arriba-izquierda, botones abajo-izquierda.
#   Réplica del diseño visual de referencia.
# ============================================================
extends Control

const FOCUS_FONT_SIZE_DELTA := 4
const FOCUS_TWEEN_DURATION := 0.06


# ═══════════════════════════════════════════════════════════════
# REFERENCIAS
# ═══════════════════════════════════════════════════════════════

@onready var new_game_button: Button = $ContentMargin/ContentVBox/ButtonsBox/NewGameButton
@onready var load_button: Button = $ContentMargin/ContentVBox/ButtonsBox/LoadButton
@onready var gallery_button: Button = $ContentMargin/ContentVBox/ButtonsBox/GalleryButton
@onready var settings_button: Button = $ContentMargin/ContentVBox/ButtonsBox/SettingsButton
@onready var quit_button: Button = $ContentMargin/ContentVBox/ButtonsBox/QuitButton

var quit_confirm_dialog: ConfirmationDialog
var info_dialog: AcceptDialog
var _focus_after_info_dialog: Control = null
var _base_button_font_sizes: Dictionary = {}
var _focus_font_tweens: Dictionary = {}


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	# Estado del juego
	if GameManager.current_state != GameManager.GameState.MENU:
		GameManager.change_state(GameManager.GameState.MENU)

	# Menús siempre con cursor visible para navegación con mouse.
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	EventBus.music_play_requested.emit("menu_theme.wav")

	_setup_quit_confirm_dialog()
	_setup_info_dialog()
	_connect_buttons()
	_update_button_states()

	# Focus inicial
	new_game_button.grab_focus()

	print("[MainMenu] ✅ Menú principal cargado")


func _setup_quit_confirm_dialog() -> void:
	quit_confirm_dialog = ConfirmationDialog.new()
	quit_confirm_dialog.title = "Quit game"
	quit_confirm_dialog.dialog_text = "Are you sure you want to quit?"
	add_child(quit_confirm_dialog)

	quit_confirm_dialog.get_ok_button().text = "Quit"
	quit_confirm_dialog.get_cancel_button().text = "Cancel"
	quit_confirm_dialog.confirmed.connect(_on_quit_confirmed)
	quit_confirm_dialog.canceled.connect(_on_quit_canceled)


func _setup_info_dialog() -> void:
	info_dialog = AcceptDialog.new()
	info_dialog.title = "Feature unavailable"
	info_dialog.dialog_text = "This feature is not available yet."
	add_child(info_dialog)

	info_dialog.get_ok_button().text = "OK"
	info_dialog.confirmed.connect(_on_info_dialog_confirmed)


# ═══════════════════════════════════════════════════════════════
# CONEXIONES
# ═══════════════════════════════════════════════════════════════

func _connect_buttons() -> void:
	var buttons := _get_menu_buttons()

	new_game_button.pressed.connect(_on_new_game_pressed)
	load_button.pressed.connect(_on_load_pressed)
	gallery_button.pressed.connect(_on_gallery_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	# Focus circular para navegación con teclado
	_setup_focus_chain(buttons)
	_setup_focus_feedback(buttons)


func _get_menu_buttons() -> Array[Button]:
	return [
		new_game_button,
		load_button,
		gallery_button,
		settings_button,
		quit_button
	]


func _setup_focus_chain(buttons: Array) -> void:
	for i in range(buttons.size()):
		var current = buttons[i]
		var next = buttons[(i + 1) % buttons.size()]
		var prev = buttons[(i - 1 + buttons.size()) % buttons.size()]

		current.focus_neighbor_bottom = current.get_path_to(next)
		current.focus_neighbor_top = current.get_path_to(prev)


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


func _set_button_font_size(font_size_value: float, button: Button) -> void:
	button.add_theme_font_size_override("font_size", max(1, int(round(font_size_value))))


func _update_button_states() -> void:
	# Cargar desactivado hasta Fase 9
	load_button.disabled = true
	load_button.tooltip_text = "Coming soon"

	# Galería desactivada por ahora
	gallery_button.disabled = true
	gallery_button.tooltip_text = "Coming soon"


# ═══════════════════════════════════════════════════════════════
# ACCIONES
# ═══════════════════════════════════════════════════════════════

func _on_new_game_pressed() -> void:
	print("[MainMenu] → New Game")
	_disable_all_buttons()
	EventBus.new_game_started.emit()
	EventBus.music_stop_requested.emit()

	# Usar loading screen en vez de ir directo
	GameManager.change_scene_with_loading("game_hub")


func _on_load_pressed() -> void:
	_show_info_dialog("Load game will be available in a future update.", load_button)


func _on_gallery_pressed() -> void:
	_show_info_dialog("Gallery will be available in a future update.", gallery_button)


func _on_settings_pressed() -> void:
	_show_info_dialog("Settings will be available in a future update.", settings_button)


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


func _disable_all_buttons() -> void:
	new_game_button.disabled = true
	load_button.disabled = true
	gallery_button.disabled = true
	settings_button.disabled = true
	quit_button.disabled = true
