# ============================================================
# dialogue_ui.gd
# Panel visual de diálogos (texto, speaker, elecciones).
# Responsabilidad ÚNICA: Renderizar diálogos en pantalla.
# NO controla flujo de diálogo. Escucha a DialogueManager.
# Se implementa en: FASE 6
# ============================================================
extends Control


const CHOICE_TEXT_COLOR: Color = Color(0.95, 0.98, 1.0, 1.0)
const CHOICE_TEXT_COLOR_HOVER: Color = Color(1.0, 1.0, 1.0, 1.0)
const CHOICE_TEXT_COLOR_DISABLED: Color = Color(0.72, 0.78, 0.83, 0.75)
const CHOICE_BG_NORMAL: Color = Color(0.12, 0.17, 0.24, 0.95)
const CHOICE_BG_HOVER: Color = Color(0.18, 0.27, 0.34, 0.98)
const CHOICE_BG_PRESSED: Color = Color(0.08, 0.56, 0.48, 0.94)
const CHOICE_BORDER_COLOR: Color = Color(0.34, 0.72, 0.63, 0.92)

const SPLASH_TOGGLE_METHOD: StringName = &"should_show_interaction_splashart"
const SPLASH_TEXTURE_METHOD: StringName = &"get_interaction_splashart"
const SPLASH_BOOL_PROPERTY: StringName = &"show_interaction_splashart"
const SPLASH_TEXTURE_PROPERTY: StringName = &"interaction_splashart"
const SPLASH_FALLBACK_BOOL_PROPERTY: StringName = &"show_dialogue_splashart"
const SPLASH_FALLBACK_TEXTURE_PROPERTY: StringName = &"dialogue_splashart"


@onready var dialogue_panel: PanelContainer = $DialoguePanel
@onready var speaker_label: Label = $DialoguePanel/Margin/Body/DialogueColumn/SpeakerFrame/SpeakerLabel
@onready var dialogue_text_label: Label = $DialoguePanel/Margin/Body/DialogueColumn/TextFrame/DialogueTextLabel
@onready var continue_hint_label: Label = $DialoguePanel/Margin/Body/DialogueColumn/ContinueHintLabel
@onready var choices_container: VBoxContainer = $DialoguePanel/Margin/Body/DialogueColumn/ChoicesContainer
@onready var splash_frame: PanelContainer = $DialoguePanel/Margin/Body/SplashFrame
@onready var splash_art: TextureRect = $DialoguePanel/Margin/Body/SplashFrame/SplashContent/SplashArt
@onready var splash_fallback_label: Label = $DialoguePanel/Margin/Body/SplashFrame/SplashContent/FallbackLabel


var _current_choices: Array = []
var _last_interaction_target: Node = null


func _ready() -> void:
	visible = false
	choices_container.visible = false
	_set_splash_visual_state(false, null)
	set_process_unhandled_input(true)

	EventBus.dialogue_started.connect(_on_dialogue_started)
	EventBus.dialogue_line_shown.connect(_on_dialogue_line_shown)
	EventBus.dialogue_choices_available.connect(_on_dialogue_choices_available)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)
	EventBus.player_interacted.connect(_on_player_interacted)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if _current_choices.is_empty():
		if event.is_action_pressed("advance_dialogue"):
			get_viewport().set_input_as_handled()
			DialogueManager.advance_dialogue()
		elif event.is_action_pressed("cancel"):
			get_viewport().set_input_as_handled()
			DialogueManager.end_dialogue()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var shortcut_index := _get_choice_shortcut_index(event)
		if shortcut_index >= 0 and shortcut_index < _current_choices.size():
			_select_choice_at(shortcut_index)
			get_viewport().set_input_as_handled()


func _on_dialogue_started(_sequence_id: String) -> void:
	visible = true
	_refresh_splash_for_dialogue()
	dialogue_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween := create_tween()
	tween.tween_property(dialogue_panel, "modulate:a", 1.0, 0.16)


func _on_dialogue_line_shown(speaker: String, text: String) -> void:
	speaker_label.text = speaker.strip_edges()
	dialogue_text_label.text = text
	continue_hint_label.visible = _current_choices.is_empty()


func _on_dialogue_choices_available(choices: Array) -> void:
	_clear_choices()
	_current_choices = choices.duplicate(true)

	if _current_choices.is_empty():
		choices_container.visible = false
		continue_hint_label.visible = true
		return

	choices_container.visible = true
	choices_container.modulate = Color(1.0, 1.0, 1.0, 0.0)
	continue_hint_label.visible = false

	for i in range(_current_choices.size()):
		var choice: Dictionary = _current_choices[i]
		choices_container.add_child(_build_choice_button(i, choice))

	_setup_choice_focus_chain()
	var first_button := choices_container.get_child(0) as Button
	if first_button:
		first_button.grab_focus()

	var fade_choices := create_tween()
	fade_choices.tween_property(choices_container, "modulate:a", 1.0, 0.14)


func _on_dialogue_ended(_sequence_id: String) -> void:
	_clear_choices()
	speaker_label.text = ""
	dialogue_text_label.text = ""
	_last_interaction_target = null
	_set_splash_visual_state(false, null)
	visible = false


func _on_player_interacted(target: Node) -> void:
	if target == null or not is_instance_valid(target):
		return

	_last_interaction_target = target


func _on_choice_pressed(choice_id: String) -> void:
	if choice_id == "":
		return
	DialogueManager.make_choice(choice_id)


func _select_choice_at(index: int) -> void:
	var choice: Dictionary = _current_choices[index]
	_on_choice_pressed(str(choice.get("id", "")))


func _setup_choice_focus_chain() -> void:
	var buttons: Array[Button] = []
	for child in choices_container.get_children():
		if child is Button:
			buttons.append(child)

	if buttons.is_empty():
		return

	for i in range(buttons.size()):
		var current := buttons[i]
		var next_btn := buttons[(i + 1) % buttons.size()]
		var prev_btn := buttons[(i - 1 + buttons.size()) % buttons.size()]
		current.focus_neighbor_bottom = current.get_path_to(next_btn)
		current.focus_neighbor_top = current.get_path_to(prev_btn)


func _clear_choices() -> void:
	_current_choices.clear()
	for child in choices_container.get_children():
		child.queue_free()


func _build_choice_button(index: int, choice: Dictionary) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 56)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text = "%d. %s" % [index + 1, str(choice.get("text", "..."))]
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", CHOICE_TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", CHOICE_TEXT_COLOR_HOVER)
	button.add_theme_color_override("font_focus_color", CHOICE_TEXT_COLOR_HOVER)
	button.add_theme_color_override("font_pressed_color", CHOICE_TEXT_COLOR_HOVER)
	button.add_theme_color_override("font_disabled_color", CHOICE_TEXT_COLOR_DISABLED)
	button.add_theme_stylebox_override("normal", _build_choice_style(CHOICE_BG_NORMAL, CHOICE_BORDER_COLOR))
	button.add_theme_stylebox_override("hover", _build_choice_style(CHOICE_BG_HOVER, CHOICE_BORDER_COLOR.lightened(0.1)))
	button.add_theme_stylebox_override("focus", _build_choice_style(CHOICE_BG_HOVER, CHOICE_BORDER_COLOR.lightened(0.22)))
	button.add_theme_stylebox_override("pressed", _build_choice_style(CHOICE_BG_PRESSED, CHOICE_BORDER_COLOR.lightened(0.32)))
	button.pressed.connect(_on_choice_pressed.bind(str(choice.get("id", ""))))
	return button


func _build_choice_style(background_color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background_color
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = border_color
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.content_margin_left = 16
	style.content_margin_top = 10
	style.content_margin_right = 16
	style.content_margin_bottom = 10
	return style


func _refresh_splash_for_dialogue() -> void:
	if _last_interaction_target == null or not is_instance_valid(_last_interaction_target):
		_set_splash_visual_state(false, null)
		return

	var should_show := _resolve_splash_visibility(_last_interaction_target)
	var texture := _resolve_splash_texture(_last_interaction_target)
	_set_splash_visual_state(should_show, texture)


func _set_splash_visual_state(should_show: bool, texture: Texture2D) -> void:
	if not should_show:
		splash_frame.visible = false
		splash_art.texture = null
		splash_art.visible = false
		splash_fallback_label.visible = false
		return

	splash_frame.visible = true
	splash_art.texture = texture
	splash_art.visible = texture != null
	splash_fallback_label.visible = texture == null


func _resolve_splash_visibility(target: Node) -> bool:
	if target.has_method(SPLASH_TOGGLE_METHOD):
		return bool(target.call(SPLASH_TOGGLE_METHOD))

	if _has_property(target, SPLASH_BOOL_PROPERTY):
		return bool(target.get(String(SPLASH_BOOL_PROPERTY)))

	if _has_property(target, SPLASH_FALLBACK_BOOL_PROPERTY):
		return bool(target.get(String(SPLASH_FALLBACK_BOOL_PROPERTY)))

	return false


func _resolve_splash_texture(target: Node) -> Texture2D:
	if target.has_method(SPLASH_TEXTURE_METHOD):
		var from_method: Variant = target.call(SPLASH_TEXTURE_METHOD)
		if from_method is Texture2D:
			return from_method as Texture2D

	if _has_property(target, SPLASH_TEXTURE_PROPERTY):
		var from_property: Variant = target.get(String(SPLASH_TEXTURE_PROPERTY))
		if from_property is Texture2D:
			return from_property as Texture2D

	if _has_property(target, SPLASH_FALLBACK_TEXTURE_PROPERTY):
		var from_fallback_property: Variant = target.get(String(SPLASH_FALLBACK_TEXTURE_PROPERTY))
		if from_fallback_property is Texture2D:
			return from_fallback_property as Texture2D

	return null


func _has_property(target: Object, property_name: StringName) -> bool:
	for property_data in target.get_property_list():
		if not (property_data is Dictionary):
			continue

		if StringName(property_data.get("name", "")) == property_name:
			return true

	return false


func _get_choice_shortcut_index(event: InputEventKey) -> int:
	match event.keycode:
		KEY_1, KEY_KP_1:
			return 0
		KEY_2, KEY_KP_2:
			return 1
		KEY_3, KEY_KP_3:
			return 2
		KEY_4, KEY_KP_4:
			return 3
		KEY_5, KEY_KP_5:
			return 4
		KEY_6, KEY_KP_6:
			return 5
		KEY_7, KEY_KP_7:
			return 6
		KEY_8, KEY_KP_8:
			return 7
		KEY_9, KEY_KP_9:
			return 8
		_:
			return -1
