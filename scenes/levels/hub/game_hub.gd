# ============================================================
# game_hub.gd
# Nivel principal de Furder.
#
# RESPONSABILIDAD ÚNICA:
#   Configurar el nivel: cámara, referencias, estado inicial.
#   No contiene lógica de gameplay.
# ============================================================
extends Node2D


# ═══════════════════════════════════════════════════════════════
# CONFIGURACIÓN
# ═══════════════════════════════════════════════════════════════

@export_group("Level Bounds")
@export var level_left: float = 0.0
@export var level_right: float = 3200.0
@export var level_top: float = 0.0
@export var level_bottom: float = 1080.0


# ═══════════════════════════════════════════════════════════════
# REFERENCIAS
# ═══════════════════════════════════════════════════════════════

@onready var player: CharacterBody2D = $Entities/Player


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	_initialize_game_state()
	_validate_hub_npc_dialogues()
	EventBus.music_stop_requested.emit()
	print("[GameHub] ✅ Nivel cargado")
	print("[GameHub] Player en: ", player.global_position)


# ═══════════════════════════════════════════════════════════════
# ESTADO INICIAL
# ═══════════════════════════════════════════════════════════════

func _initialize_game_state() -> void:
	if GameManager.is_state(GameManager.GameState.MENU) or \
	   GameManager.is_state(GameManager.GameState.LOADING) or \
	   GameManager.is_state(GameManager.GameState.NONE):
		GameManager.change_state(GameManager.GameState.PLAYING)

	EventBus.scene_loaded.emit("game_hub")


func _validate_hub_npc_dialogues() -> void:
	var npcs: Array = get_tree().get_nodes_in_group("npcs")
	if npcs.is_empty():
		push_warning("[GameHub] No se detectaron NPCs en grupo 'npcs'")
		return

	var missing_files: Array[String] = []
	var validated_count: int = 0

	for node in npcs:
		if not (node is Node):
			continue

		var npc: Node = node
		if not npc.has_method("get_character_id"):
			continue

		var npc_id := str(npc.call("get_character_id")).strip_edges()
		if npc_id == "":
			continue

		var series: PackedStringArray = PackedStringArray(["greeting"])
		if npc.has_method("get_dialogue_series"):
			series = npc.call("get_dialogue_series")

		for dialogue_id in series:
			var safe_dialogue_id := str(dialogue_id).strip_edges().to_lower()
			if safe_dialogue_id == "":
				safe_dialogue_id = "greeting"

			var dialogue_path := "%s%s/%s.json" % [Constants.DATA_DIALOGUES_PATH, npc_id, safe_dialogue_id]
			if FileAccess.file_exists(dialogue_path):
				validated_count += 1
			else:
				missing_files.append(dialogue_path)

	if missing_files.is_empty():
		print("[GameHub] ✅ Diálogos validados: %d archivos" % validated_count)
		return

	push_warning("[GameHub] Faltan archivos de diálogo para NPCs del hub:")
	for missing_path in missing_files:
		push_warning("  - " + missing_path)


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA
# ═══════════════════════════════════════════════════════════════

func get_player() -> CharacterBody2D:
	return player


func get_level_bounds() -> Rect2:
	return Rect2(level_left, level_top, level_right - level_left, level_bottom - level_top)
