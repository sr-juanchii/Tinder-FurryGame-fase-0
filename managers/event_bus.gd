# ============================================================
# event_bus.gd
# Bus central de eventos del juego (patrón Observer global).
#
# RESPONSABILIDAD ÚNICA:
#   Definir señales globales que cualquier sistema puede
#   emitir o escuchar sin conocer al otro sistema.
#
# LO QUE HACE:
#   - Define todas las señales del juego organizadas por categoría
#   - Provee funciones helper para debug (opcional)
#
# LO QUE NO HACE:
#   - NO contiene lógica de negocio
#   - NO almacena estado
#   - NO procesa datos
#   - NO escucha sus propias señales
#
# USO:
#   Emitir:   EventBus.nombre_senal.emit(parametros)
#   Escuchar: EventBus.nombre_senal.connect(mi_funcion)
#
# ORDEN DE AUTOLOAD: 1 (PRIMERO siempre)
# ============================================================
extends Node


# ═══════════════════════════════════════════════════════════════
# 1. SEÑALES DE ESTADO DEL JUEGO (GameManager)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: GameManager
# Escuchadas por: Player, NPCs, TimeManager, HUD, todos
# ───────────────────────────────────────────────────────────────

## Se emite cuando el estado global del juego cambia.
## old_state y new_state son valores del enum GameManager.GameState
signal game_state_changed(old_state: int, new_state: int)

## Se emite cuando el juego se pausa o despausa.
signal game_paused(is_paused: bool)

## Se emite cuando se inicia una transición de escena.
## scene_path es la ruta de la escena destino.
signal scene_changing(scene_path: String)

## Se emite cuando la nueva escena terminó de cargar.
signal scene_loaded(scene_path: String)


# ═══════════════════════════════════════════════════════════════
# 2. SEÑALES DEL JUGADOR (Player)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: Player.gd
# Escuchadas por: GameHub (cámara), HUD, NPCs cercanos
# ───────────────────────────────────────────────────────────────

## Se emite cada frame que el jugador se mueve.
## position es la posición global actual.
signal player_moved(position: Vector2)

## Se emite cuando el jugador presiona interactuar cerca de algo.
## target es el nodo con el que interactúa (puede ser NPC, item, etc.)
signal player_interacted(target: Node)

## Se emite cuando el estado del jugador cambia (idle, walk, jump, fall).
signal player_state_changed(new_state: String)


# ═══════════════════════════════════════════════════════════════
# 3. SEÑALES DE NPCs (NPC Base)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: npc_base.gd y componentes del NPC
# Escuchadas por: GameManager, DialogueManager, DatingManager
# ───────────────────────────────────────────────────────────────

## Se emite cuando el jugador inicia interacción con un NPC.
## npc_id es el character_id del NPC (ej: "alex").
signal npc_interaction_started(npc_id: String)

## Se emite cuando la interacción con un NPC termina.
signal npc_interaction_ended(npc_id: String)

## Se emite cuando la expresión facial de un NPC cambia.
## expression es el nombre (ej: "happy", "sad", "neutral").
signal npc_expression_changed(npc_id: String, expression: String)

## Se emite cuando un stat de un NPC cambia.
signal npc_stat_changed(npc_id: String, stat_name: String, new_value: float)


# ═══════════════════════════════════════════════════════════════
# 4. SEÑALES DE DIÁLOGO (DialogueManager)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: DialogueManager
# Escuchadas por: DialogueUI, Player (bloquear movimiento),
#                 AffectionManager (consecuencias), AudioManager
# ───────────────────────────────────────────────────────────────

## Se emite cuando un diálogo comienza.
## sequence_id es el identificador del diálogo (ej: "greeting_alex").
signal dialogue_started(sequence_id: String)

## Se emite cuando se muestra una nueva línea de diálogo.
## speaker es quién habla, text es el contenido.
signal dialogue_line_shown(speaker: String, text: String)

## Se emite cuando hay elecciones disponibles para el jugador.
## choices es un Array de Dictionaries con las opciones.
signal dialogue_choices_available(choices: Array)

## Se emite cuando el jugador selecciona una elección.
## choice_id identifica la elección, consequences son los efectos.
signal dialogue_choice_made(choice_id: String, consequences: Array)

## Se emite cuando un diálogo termina completamente.
signal dialogue_ended(sequence_id: String)


# ═══════════════════════════════════════════════════════════════
# 5. SEÑALES DE AFECTO Y RELACIONES (AffectionManager)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: AffectionManager
# Escuchadas por: HUD (notificaciones), AchievementManager,
#                 NPCs (cambiar expresión), DatingManager
# ───────────────────────────────────────────────────────────────

## Se emite cuando el afecto con un personaje cambia.
## change es la cantidad (+/-), reason explica por qué.
signal affection_changed(character_id: String, new_value: int, change: int, reason: String)

## Se emite cuando el nivel de relación cambia (ej: FRIEND → CLOSE_FRIEND).
signal relationship_level_changed(character_id: String, old_level: String, new_level: String)


# ═══════════════════════════════════════════════════════════════
# 6. SEÑALES DE CITAS (DatingManager)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: DatingManager
# Escuchadas por: HUD, Player, DialogueManager, TimeManager,
#                 AudioManager, AchievementManager
# ───────────────────────────────────────────────────────────────

## Se emite cuando una cita comienza.
signal date_started(character_id: String)

## Se emite cuando la cita avanza a una nueva fase.
## phase es: "starting", "activity", "conversation", "climax", "ending", "complete"
signal date_phase_changed(phase: String)

## Se emite cuando el mood de la cita cambia.
signal date_mood_changed(new_mood: int)

## Se emite cuando el score de la cita cambia.
signal date_score_changed(new_score: int)

## Se emite cuando la cita termina.
## result es: "SUCCESS", "NEUTRAL", "FAILURE", "BREAKUP"
signal date_ended(character_id: String, result: String)


# ═══════════════════════════════════════════════════════════════
# 7. SEÑALES DE TIEMPO (TimeManager)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: TimeManager
# Escuchadas por: HUD (actualizar reloj), NPCs (comportamiento),
#                 DatingManager, AchievementManager
# ───────────────────────────────────────────────────────────────

## Se emite cuando cambia la hora del juego.
signal time_hour_changed(hour: int)

## Se emite cuando cambia el día del juego.
signal time_day_changed(day: int)

## Se emite cuando cambia el mes del juego.
signal time_month_changed(month: int)

## Se emite cuando cambia el período del día.
## period es: "morning", "afternoon", "evening", "night"
signal time_period_changed(period: String)

## Se emite cuando un evento programado se activa.
signal time_event_triggered(event_data: Dictionary)

## Se emite cada minuto del juego (para UI de reloj).
signal time_tick(hour: int, minute: int)


# ═══════════════════════════════════════════════════════════════
# 8. SEÑALES DE INVENTARIO (InventoryComponent)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: InventoryComponent (del Player)
# Escuchadas por: HUD, AchievementManager
# ───────────────────────────────────────────────────────────────

## Se emite cuando el jugador obtiene un item.
signal item_collected(item_id: String, quantity: int)

## Se emite cuando se usa un item (ej: regalar a NPC).
## target es el character_id del NPC que recibe el regalo.
signal item_used(item_id: String, target: String)

## Se emite cuando se pierde un item del inventario.
signal item_removed(item_id: String, quantity: int)

## Se emite cuando el inventario está lleno y no cabe más.
signal inventory_full_warning()


# ═══════════════════════════════════════════════════════════════
# 9. SEÑALES DE UI (HUD, Menús)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: Cualquier sistema que necesite mostrar info
# Escuchadas por: HUD, DialogueUI
# ───────────────────────────────────────────────────────────────

## Se emite para mostrar una notificación al jugador.
## type es: "success", "warning", "error", "info"
signal notification_show(message: String, type: String)

## Se emite para solicitar actualización general del HUD.
signal hud_update_requested()

## Se emite para mostrar el prompt de interacción ("[E] Hablar con Alex").
signal interaction_prompt_show(text: String)

## Se emite para ocultar el prompt de interacción.
signal interaction_prompt_hide()

## Se emite para mostrar/ocultar el inventario.
signal inventory_ui_toggle()


# ═══════════════════════════════════════════════════════════════
# 10. SEÑALES DE LOGROS (AchievementManager)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: AchievementManager
# Escuchadas por: HUD (mostrar notificación), AudioManager (sonido)
# ───────────────────────────────────────────────────────────────

## Se emite cuando un logro se desbloquea.
## achievement_data contiene nombre, descripción, icono, etc.
signal achievement_unlocked(achievement_id: String, achievement_data: Dictionary)

## Se emite cuando hay progreso hacia un logro.
signal achievement_progress(achievement_id: String, current: int, target: int)


# ═══════════════════════════════════════════════════════════════
# 11. SEÑALES DE AUDIO (AudioManager)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: Cualquier sistema que quiera reproducir sonido
# Escuchadas por: AudioManager
# ───────────────────────────────────────────────────────────────

## Solicita reproducir una pista de música.
## track_id es el nombre del archivo (ej: "main_theme.ogg").
signal music_play_requested(track_id: String)

## Solicita detener la música actual.
signal music_stop_requested()

## Solicita reproducir un efecto de sonido.
## sfx_id es el nombre del archivo (ej: "click.ogg").
signal sfx_play_requested(sfx_id: String)

## Solicita reproducir una voz/voice line.
signal voice_play_requested(voice_id: String)


# ═══════════════════════════════════════════════════════════════
# 12. SEÑALES DE GUARDADO/CARGA (SaveManager)
# ═══════════════════════════════════════════════════════════════
# Emitidas por: SaveManager, MainMenu
# Escuchadas por: Todos los managers (para serializar/deserializar)
# ───────────────────────────────────────────────────────────────

## Se emite cuando el juego se guarda exitosamente.
## slot es el número de slot (0, 1, 2).
signal game_saved(slot: int)

## Se emite cuando el juego se carga exitosamente.
signal game_loaded(slot: int)

## Se emite para solicitar un guardado (ej: desde menú de pausa).
signal save_requested()

## Se emite para solicitar carga de un slot.
signal load_requested(slot: int)

## Se emite cuando una nueva partida se inicia.
signal new_game_started()


# ═══════════════════════════════════════════════════════════════
# FUNCIÓN READY
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	print("[EventBus] ✅ Sistema de eventos inicializado")
	print("[EventBus] Total de señales definidas: ", _count_signals())


# ═══════════════════════════════════════════════════════════════
# UTILIDADES DE DEBUG
# ═══════════════════════════════════════════════════════════════

## Cuenta el número total de señales definidas (para debug).
func _count_signals() -> int:
	var count: int = 0
	for signal_info in get_signal_list():
		# Filtrar señales propias (no las heredadas de Node)
		if not signal_info.name.begins_with("tree_") and \
		   not signal_info.name.begins_with("child_") and \
		   not signal_info.name.begins_with("ready") and \
		   not signal_info.name.begins_with("renamed") and \
		   not signal_info.name.begins_with("script_"):
			count += 1
	return count
