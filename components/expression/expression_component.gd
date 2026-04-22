# ============================================================
# expression_component.gd
# Cambia entre sprites de expresión facial.
#
# RESPONSABILIDAD ÚNICA:
#   Mostrar/ocultar sprites hijos según la expresión activa.
#   No decide qué expresión mostrar. Solo la aplica.
#
# USO:
#   Los sprites hijos se nombran: Neutral, Happy, Sad, Surprised
#   set_expression("happy") → oculta todos, muestra Happy
#
# SE IMPLEMENTA EN: FASE 4
# ============================================================
extends Node2D
class_name ExpressionComponent


# ═══════════════════════════════════════════════════════════════
# SEÑALES
# ═══════════════════════════════════════════════════════════════

signal expression_changed(new_expression: String)


# ═══════════════════════════════════════════════════════════════
# ESTADO
# ═══════════════════════════════════════════════════════════════

var current_expression: String = ""
var _sprites: Dictionary = {}


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	_discover_sprites()
	set_expression("neutral")


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA
# ═══════════════════════════════════════════════════════════════

func set_expression(expression_name: String) -> void:
	var key = expression_name.to_lower()
	if not _sprites.has(key):
		push_warning("[ExpressionComponent] Expresión no encontrada: " + key)
		return

	if key == current_expression:
		return

	for sprite in _sprites.values():
		if sprite is CanvasItem:
			sprite.visible = false
		if sprite is AnimatedSprite2D:
			sprite.stop()

	var selected = _sprites[key]
	if selected is CanvasItem:
		selected.visible = true
	if selected is AnimatedSprite2D:
		_play_default_animation(selected)

	current_expression = key
	expression_changed.emit(key)


func get_expression() -> String:
	return current_expression


func has_expression(expression_name: String) -> bool:
	return _sprites.has(expression_name.to_lower())


func get_available_expressions() -> Array[String]:
	var result: Array[String] = []
	for key in _sprites.keys():
		result.append(key)
	return result


# ═══════════════════════════════════════════════════════════════
# PRIVADO
# ═══════════════════════════════════════════════════════════════

func _discover_sprites() -> void:
	_sprites.clear()
	for child in get_children():
		if child is Sprite2D or child is TextureRect or child is AnimatedSprite2D:
			_sprites[child.name.to_lower()] = child
			child.visible = false

	if _sprites.is_empty():
		push_warning("[ExpressionComponent] No se encontraron sprites hijos")


func _play_default_animation(animated_sprite: AnimatedSprite2D) -> void:
	if animated_sprite.sprite_frames == null:
		return

	if animated_sprite.sprite_frames.has_animation("idle"):
		animated_sprite.play("idle")
		return

	var animations: PackedStringArray = animated_sprite.sprite_frames.get_animation_names()
	if not animations.is_empty():
		animated_sprite.play(animations[0])
