# ============================================================
# hud.gd
# HUD principal de Furder.
#
# RESPONSABILIDAD ÚNICA:
#   Mostrar información al jugador. Solo MUESTRA datos,
#   no los genera. Escucha señales del EventBus.
# ============================================================
extends Control


# ═══════════════════════════════════════════════════════════════
# CONSTANTES
# ═══════════════════════════════════════════════════════════════

const NOTIFICATION_COLORS: Dictionary = {
	"success": Color(0.4, 1.0, 0.7, 1.0),
	"warning": Color(1.0, 0.8, 0.2, 1.0),
	"error": Color(1.0, 0.4, 0.4, 1.0),
	"info": Color(1.0, 1.0, 1.0, 0.9)
}

const NOTIFICATION_DURATIONS: Dictionary = {
	"success": 2.5,
	"warning": 3.5,
	"error": 3.5,
	"info": 3.0
}

const MAX_VISIBLE_NOTIFICATIONS: int = 5
const SHOW_DEBUG: bool = false


# ═══════════════════════════════════════════════════════════════
# REFERENCIAS
# ═══════════════════════════════════════════════════════════════

@onready var time_label: Label = $TopBar/TimeLabel
@onready var day_label: Label = $TopBar/DayLabel
@onready var interaction_prompt: PanelContainer = $InteractionPrompt
@onready var prompt_label: Label = $InteractionPrompt/PromptLabel
@onready var notification_container: VBoxContainer = $NotificationContainer
@onready var state_debug_label: Label = $StateDebugLabel


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	interaction_prompt.visible = false
	state_debug_label.visible = SHOW_DEBUG
	_connect_signals()
	print("[HUD] ✅ HUD inicializado")


func _process(_delta: float) -> void:
	if SHOW_DEBUG:
		_update_debug_info()


# ═══════════════════════════════════════════════════════════════
# CONEXIÓN DE SEÑALES
# ═══════════════════════════════════════════════════════════════

func _connect_signals() -> void:
	EventBus.interaction_prompt_show.connect(_on_show_prompt)
	EventBus.interaction_prompt_hide.connect(_on_hide_prompt)
	EventBus.notification_show.connect(_on_show_notification)
	EventBus.game_state_changed.connect(_on_game_state_changed)
	EventBus.hud_update_requested.connect(_on_hud_update_requested)


# ═══════════════════════════════════════════════════════════════
# TIEMPO (placeholder hasta Fase 5)
# ═══════════════════════════════════════════════════════════════

func update_time_display(hour: int, minute: int) -> void:
	time_label.text = "%02d:%02d" % [hour, minute]


func update_day_display(day: int) -> void:
	day_label.text = "Day %d" % day


# ═══════════════════════════════════════════════════════════════
# PROMPTS
# ═══════════════════════════════════════════════════════════════

func _on_show_prompt(text: String) -> void:
	prompt_label.text = text
	interaction_prompt.visible = true
	interaction_prompt.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(interaction_prompt, "modulate:a", 1.0, 0.2)


func _on_hide_prompt() -> void:
	var tween = create_tween()
	tween.tween_property(interaction_prompt, "modulate:a", 0.0, 0.15)
	tween.tween_callback(func(): interaction_prompt.visible = false)


# ═══════════════════════════════════════════════════════════════
# NOTIFICACIONES
# ═══════════════════════════════════════════════════════════════

func _on_show_notification(message: String, type: String) -> void:
	while notification_container.get_child_count() >= MAX_VISIBLE_NOTIFICATIONS:
		var oldest = notification_container.get_child(0)
		oldest.queue_free()

	var notification = _create_notification_node(message, type)
	notification_container.add_child(notification)

	var duration = NOTIFICATION_DURATIONS.get(type, 3.0)

	notification.modulate.a = 0.0
	notification.position.x = 50.0

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(notification, "modulate:a", 1.0, 0.3)
	tween.tween_property(notification, "position:x", 0.0, 0.3) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.set_parallel(false)
	tween.tween_interval(duration)
	tween.tween_property(notification, "modulate:a", 0.0, 0.5)
	tween.tween_callback(notification.queue_free)


func _create_notification_node(message: String, type: String) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.08, 0.9)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10

	var color = NOTIFICATION_COLORS.get(type, Color.WHITE)
	style.border_width_left = 3
	style.border_color = color
	panel.add_theme_stylebox_override("panel", style)

	var label = Label.new()
	label.text = message
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(300, 0)
	panel.add_child(label)

	return panel


# ═══════════════════════════════════════════════════════════════
# ESTADO
# ═══════════════════════════════════════════════════════════════

func _on_game_state_changed(_old_state: int, _new_state: int) -> void:
	if not GameManager.is_state(GameManager.GameState.PLAYING):
		interaction_prompt.visible = false


func _on_hud_update_requested() -> void:
	pass


func _update_debug_info() -> void:
	if not state_debug_label:
		return
	state_debug_label.text = "GameState: %s" % GameManager.get_state_name()
