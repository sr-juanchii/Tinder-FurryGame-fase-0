# ============================================================
# npc_base.gd
# Script COORDINADOR base para NPCs.
#
# RESPONSABILIDAD ÚNICA:
#   Orquestar los components del NPC.
#   Detectar proximidad del player.
#   Manejar interacción base (expandido en Fase 6 con diálogos).
#
# COMPOSICIÓN:
#   NPC TIENE: ExpressionComponent, StatsComponent, InteractionZone
# ============================================================
extends CharacterBody2D


const PLAYER_FRAMES_PATH: String = "res://assets/sprites/characters/player/player_frames.tres"
const PLAYER_IDLE_ANIMATION: StringName = &"idle"
const PLAYER_BASE_FRAME: int = 0
const NPC_INTERACTION_PRIORITY: int = 30
const DEFAULT_TALK_PROMPT_TEMPLATE: String = "[E] Talk to %s"
const DEFAULT_DIALOGUE_ID: String = "greeting"


# ═══════════════════════════════════════════════════════════════
# IDENTIDAD (se configuran por instancia)
# ═══════════════════════════════════════════════════════════════

@export var character_id: String = ""
@export var display_name: String = ""

@export_group("Personality")
@export_range(0, 100) var base_mood: float = 70.0
@export_range(0, 100) var base_patience: float = 100.0
@export_range(0, 100) var base_energy: float = 100.0

@export_group("Visual")
@export var palette_color: Color = Color(0.6, 0.6, 0.6, 1.0)

@export_group("Dialogue")
@export var dialogue_series: PackedStringArray = PackedStringArray([DEFAULT_DIALOGUE_ID])
@export var advance_dialogue_series_on_dialogue_end: bool = true
@export var loop_dialogue_series: bool = false

@export_group("Dialogue Splash Art")
@export var show_interaction_splashart: bool = false
@export var interaction_splashart: Texture2D

@export_group("Composition References")
@export var expression_component_path: NodePath = ^"Visual/Render/ExpressionComponent"
@export var stats_component_path: NodePath = ^"Components/StatsComponent"
@export var interaction_zone_path: NodePath = ^"InteractionZone"
@export var name_label_path: NodePath = ^"Visual/UI/NameLabel"
@export var body_sprite_path: NodePath = ^"Visual/Render/Body"


# ═══════════════════════════════════════════════════════════════
# REFERENCIAS A COMPONENTES
# ═══════════════════════════════════════════════════════════════

var expression: ExpressionComponent
var stats: StatsComponent
var interaction_zone: Area2D
var name_label: Label
var body: AnimatedSprite2D


# ═══════════════════════════════════════════════════════════════
# ESTADO
# ═══════════════════════════════════════════════════════════════

var is_player_nearby: bool = false
var _placeholder_created: bool = false
var _dialogue_series_index: int = 0
var _active_dialogue_id: String = ""


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	add_to_group("npcs")
	add_to_group("interactable")
	_resolve_composition_nodes()

	if character_id.strip_edges() == "":
		character_id = name.to_lower().replace(" ", "_")
	if display_name.strip_edges() == "":
		display_name = character_id.replace("_", " ").capitalize()

	if name_label != null:
		name_label.text = display_name
		_apply_name_style()

	# Configurar stats iniciales desde exports
	if stats != null:
		stats.initial_mood = base_mood
		stats.initial_patience = base_patience
		stats.initial_energy = base_energy

	_setup_placeholder_sprites()
	_sanitize_dialogue_series()
	_connect_signals()

	if stats != null:
		_update_expression_from_mood(stats.get_stat("mood"))
	else:
		_update_expression_from_mood(base_mood)

	print("[NPC:%s] ✅ Inicializado en: %s" % [character_id, global_position])


# ═══════════════════════════════════════════════════════════════
# DETECCIÓN DE PLAYER
# ═══════════════════════════════════════════════════════════════

func _on_body_entered(body: Node) -> void:
	if _is_player_body(body):
		is_player_nearby = true


func _on_body_exited(body: Node) -> void:
	if _is_player_body(body):
		is_player_nearby = false


func _is_player_body(body: Node) -> bool:
	return body.is_in_group("player")


# ═══════════════════════════════════════════════════════════════
# INTERACCIÓN
# ═══════════════════════════════════════════════════════════════

func can_interact(_player: Node = null) -> bool:
	return is_player_nearby and GameManager.can_player_interact()


func get_interaction_priority(_player: Node = null) -> int:
	return NPC_INTERACTION_PRIORITY


func get_interaction_prompt(_player: Node = null) -> String:
	return DEFAULT_TALK_PROMPT_TEMPLATE % display_name


func interact_with_player(player: Node) -> void:
	interact(player)


func interact(_player: Node = null) -> void:
	if not can_interact(_player):
		return

	var dialogue_id := _get_current_dialogue_id()
	DialogueManager.start_dialogue_for_npc(character_id, display_name, dialogue_id)
	if not DialogueManager.is_dialogue_active():
		return

	_active_dialogue_id = dialogue_id
	EventBus.interaction_prompt_hide.emit()
	EventBus.npc_interaction_started.emit(character_id)

	print("[NPC:%s] Interacción iniciada (%s)" % [character_id, dialogue_id])


func end_interaction() -> void:
	EventBus.npc_interaction_ended.emit(character_id)
	print("[NPC:%s] Interacción terminada" % character_id)


# ═══════════════════════════════════════════════════════════════
# REACCIÓN A STATS
# ═══════════════════════════════════════════════════════════════

func _on_stat_changed(stat_name: String, _old: float, new_value: float) -> void:
	if stat_name == "mood":
		_update_expression_from_mood(new_value)

	EventBus.npc_stat_changed.emit(character_id, stat_name, new_value)


func _update_expression_from_mood(mood: float) -> void:
	if expression == null:
		return

	if mood >= 80.0:
		expression.set_expression("happy")
	elif mood >= 60.0:
		expression.set_expression("surprised")
	elif mood > 30.0:
		expression.set_expression("neutral")
	else:
		expression.set_expression("sad")

	EventBus.npc_expression_changed.emit(character_id, expression.get_expression())


# ═══════════════════════════════════════════════════════════════
# CONEXIÓN DE SEÑALES
# ═══════════════════════════════════════════════════════════════

func _connect_signals() -> void:
	if interaction_zone != null:
		if not interaction_zone.body_entered.is_connected(_on_body_entered):
			interaction_zone.body_entered.connect(_on_body_entered)
		if not interaction_zone.body_exited.is_connected(_on_body_exited):
			interaction_zone.body_exited.connect(_on_body_exited)

	if stats != null and not stats.stat_changed.is_connected(_on_stat_changed):
		stats.stat_changed.connect(_on_stat_changed)

	if expression != null and not expression.expression_changed.is_connected(_on_expression_changed):
		expression.expression_changed.connect(_on_expression_changed)

	if not EventBus.dialogue_ended.is_connected(_on_dialogue_ended):
		EventBus.dialogue_ended.connect(_on_dialogue_ended)


func _on_expression_changed(new_expr: String) -> void:
	pass # Hook para subclases si necesitan reaccionar


func _on_dialogue_ended(sequence_id: String) -> void:
	if _active_dialogue_id == "":
		return

	if sequence_id != _build_sequence_id(_active_dialogue_id):
		return

	if advance_dialogue_series_on_dialogue_end:
		_advance_dialogue_series_index()

	_active_dialogue_id = ""


# ═══════════════════════════════════════════════════════════════
# PLACEHOLDER SPRITES
# ═══════════════════════════════════════════════════════════════

func _setup_placeholder_sprites() -> void:
	if expression == null:
		return

	# Usa las mismas animaciones del player para los visuales del NPC.
	var has_real_assets: bool = false

	var base_frames: SpriteFrames = _get_player_frames()
	var base_texture: Texture2D = _get_player_base_texture()
	var colors: Dictionary = _get_expression_palette_colors()

	for expr_name in colors:
		var visual_node: Node = expression.get_node_or_null(expr_name.capitalize())
		if visual_node is AnimatedSprite2D:
			_setup_expression_animated_sprite(
				visual_node as AnimatedSprite2D,
				base_frames,
				colors[expr_name],
				has_real_assets
			)
		elif visual_node is Sprite2D:
			var sprite := visual_node as Sprite2D
			if base_texture != null and not has_real_assets:
				sprite.texture = base_texture
			elif sprite.texture == null:
				sprite.texture = _create_fallback_texture(colors[expr_name])

			sprite.modulate = colors[expr_name]

	# Setup Body placeholder and base frames
	if body != null and body is AnimatedSprite2D:
		var body_anim := body as AnimatedSprite2D
		if base_frames != null:
			body_anim.sprite_frames = base_frames
		_play_body_animation(body_anim)

	_placeholder_created = true


func _get_expression_palette_colors() -> Dictionary:
	return {
		"neutral": palette_color,
		"happy": palette_color.lightened(0.22),
		"sad": palette_color.darkened(0.25),
		"surprised": palette_color.lerp(Color(1.0, 0.86, 0.34, 1.0), 0.35)
	}


func _apply_name_style() -> void:
	if name_label == null:
		return

	name_label.add_theme_color_override("font_color", palette_color.lightened(0.28))


func _resolve_composition_nodes() -> void:
	expression = _resolve_expression_component(expression_component_path)
	stats = _resolve_stats_component(stats_component_path)
	interaction_zone = _resolve_interaction_zone(interaction_zone_path)
	name_label = _resolve_name_label(name_label_path)
	body = _resolve_body_sprite(body_sprite_path)


func _resolve_expression_component(path: NodePath) -> ExpressionComponent:
	var node := get_node_or_null(path)
	if node is ExpressionComponent:
		return node as ExpressionComponent
	if node != null:
		push_warning("[NPC:%s] El nodo en expression_component_path no es ExpressionComponent: %s" % [character_id, path])
	return null


func _resolve_stats_component(path: NodePath) -> StatsComponent:
	var node := get_node_or_null(path)
	if node is StatsComponent:
		return node as StatsComponent
	if node != null:
		push_warning("[NPC:%s] El nodo en stats_component_path no es StatsComponent: %s" % [character_id, path])
	return null


func _resolve_interaction_zone(path: NodePath) -> Area2D:
	var node := get_node_or_null(path)
	if node is Area2D:
		return node as Area2D
	if node != null:
		push_warning("[NPC:%s] El nodo en interaction_zone_path no es Area2D: %s" % [character_id, path])
	return null


func _resolve_name_label(path: NodePath) -> Label:
	var node := get_node_or_null(path)
	if node is Label:
		return node as Label
	if node != null:
		push_warning("[NPC:%s] El nodo en name_label_path no es Label: %s" % [character_id, path])
	return null


func _resolve_body_sprite(path: NodePath) -> AnimatedSprite2D:
	var node := get_node_or_null(path)
	if node is AnimatedSprite2D:
		return node as AnimatedSprite2D
	if node != null:
		push_warning("[NPC:%s] El nodo en body_sprite_path no es AnimatedSprite2D: %s" % [character_id, path])
	return null


func _setup_expression_animated_sprite(
	animated_sprite: AnimatedSprite2D,
	base_frames: SpriteFrames,
	color: Color,
	has_real_assets: bool
) -> void:
	if animated_sprite == null:
		return

	if base_frames != null and (animated_sprite.sprite_frames == null or not has_real_assets):
		animated_sprite.sprite_frames = base_frames

	_play_expression_animation(animated_sprite)
	animated_sprite.modulate = color


func _play_expression_animation(animated_sprite: AnimatedSprite2D) -> void:
	if animated_sprite == null:
		return
	if animated_sprite.sprite_frames == null:
		return

	if animated_sprite.sprite_frames.has_animation(PLAYER_IDLE_ANIMATION):
		animated_sprite.play(PLAYER_IDLE_ANIMATION)
		return

	var animations: PackedStringArray = animated_sprite.sprite_frames.get_animation_names()
	if not animations.is_empty():
		animated_sprite.play(animations[0])

func _play_body_animation(animated_sprite: AnimatedSprite2D) -> void:
	_play_expression_animation(animated_sprite)


func _get_player_frames() -> SpriteFrames:
	var frames_resource = load(PLAYER_FRAMES_PATH)
	if frames_resource is SpriteFrames:
		return frames_resource
	return null


func _get_player_base_texture() -> Texture2D:
	var frames_resource = load(PLAYER_FRAMES_PATH)
	if not frames_resource is SpriteFrames:
		return null

	var frames: SpriteFrames = frames_resource
	if not frames.has_animation(PLAYER_IDLE_ANIMATION):
		return null
	if frames.get_frame_count(PLAYER_IDLE_ANIMATION) <= PLAYER_BASE_FRAME:
		return null

	return frames.get_frame_texture(PLAYER_IDLE_ANIMATION, PLAYER_BASE_FRAME)


func _create_fallback_texture(color: Color) -> Texture2D:
	var img = Image.create(32, 64, false, Image.FORMAT_RGBA8)
	img.fill(color)
	# Cabeza más clara para mantener un placeholder legible
	for x in range(8, 24):
		for y in range(4, 20):
			img.set_pixel(x, y, color.lightened(0.3))

	return ImageTexture.create_from_image(img)


func _sanitize_dialogue_series() -> void:
	if dialogue_series.is_empty():
		dialogue_series = PackedStringArray([DEFAULT_DIALOGUE_ID])
		_dialogue_series_index = 0
		return

	for i in range(dialogue_series.size()):
		var clean_id := str(dialogue_series[i]).strip_edges().to_lower()
		dialogue_series[i] = clean_id if clean_id != "" else DEFAULT_DIALOGUE_ID

	_dialogue_series_index = clamp(_dialogue_series_index, 0, dialogue_series.size() - 1)


func _get_current_dialogue_id() -> String:
	_sanitize_dialogue_series()
	return dialogue_series[_dialogue_series_index]


func _advance_dialogue_series_index() -> void:
	if dialogue_series.is_empty():
		return

	if _dialogue_series_index < dialogue_series.size() - 1:
		_dialogue_series_index += 1
	elif loop_dialogue_series:
		_dialogue_series_index = 0


func _build_sequence_id(dialogue_id: String) -> String:
	return "%s_%s" % [dialogue_id, character_id]


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA
# ═══════════════════════════════════════════════════════════════

func get_character_id() -> String:
	return character_id


func get_display_name() -> String:
	return display_name


func should_show_interaction_splashart() -> bool:
	return show_interaction_splashart and interaction_splashart != null


func get_interaction_splashart() -> Texture2D:
	return interaction_splashart


func get_mood() -> float:
	if stats == null:
		return base_mood

	return stats.get_stat("mood")


func set_mood(value: float) -> void:
	if stats == null:
		base_mood = clampf(value, 0.0, 100.0)
		return

	stats.set_stat("mood", value)


func get_current_dialogue_id() -> String:
	return _get_current_dialogue_id()


func get_dialogue_series() -> PackedStringArray:
	return dialogue_series.duplicate()
