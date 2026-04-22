# ============================================================
# game_manager.gd
# Controlador central del estado del juego.
#
# RESPONSABILIDAD ÚNICA:
#   Gestionar el estado global del juego y transiciones
#   de escena. Es el "semáforo" que indica a todos los
#   sistemas qué modo está activo.
#
# LO QUE HACE:
#   - Define los estados posibles del juego (enum GameState)
#   - Cambia entre estados con validación
#   - Emite señales de cambio vía EventBus
#   - Gestiona transiciones entre escenas
#   - Gestiona la pausa del juego
#
# LO QUE NO HACE:
#   - NO gestiona gameplay (movimiento, diálogos, citas)
#   - NO conoce el contenido de las escenas
#   - NO gestiona guardado/carga (eso es SaveManager)
#   - NO gestiona audio (eso es AudioManager)
#
# ORDEN DE AUTOLOAD: 2 (después de EventBus)
# ============================================================
extends Node


# ═══════════════════════════════════════════════════════════════
# ENUMERACIONES
# ═══════════════════════════════════════════════════════════════

## Estados posibles del juego.
## Cada estado determina qué sistemas están activos.
enum GameState {
	NONE,       ## Estado inicial, antes de que cualquier cosa cargue
	MENU,       ## En menú principal o submenús
	LOADING,    ## Cargando una escena nueva
	PLAYING,    ## Gameplay activo (movimiento, exploración)
	DIALOGUE,   ## En un diálogo con NPC (movimiento bloqueado)
	DATE,       ## En una cita (sistema de citas activo)
	PAUSED,     ## Juego pausado (menú de pausa)
	CUTSCENE    ## Cinemática reproduciéndose
}

## Nombres legibles de cada estado (para debug y UI).
const STATE_NAMES: Dictionary = {
	GameState.NONE: "NONE",
	GameState.MENU: "MENU",
	GameState.LOADING: "LOADING",
	GameState.PLAYING: "PLAYING",
	GameState.DIALOGUE: "DIALOGUE",
	GameState.DATE: "DATE",
	GameState.PAUSED: "PAUSED",
	GameState.CUTSCENE: "CUTSCENE"
}


# ═══════════════════════════════════════════════════════════════
# VARIABLES DE ESTADO
# ═══════════════════════════════════════════════════════════════

## Estado actual del juego.
var current_state: GameState = GameState.NONE

## Estado anterior (para volver después de pausa, por ejemplo).
var previous_state: GameState = GameState.NONE

## Si una transición de escena está en curso.
var is_transitioning: bool = false

## Referencia al nodo raíz de la escena actual (se actualiza en cada transición).
var current_scene_root: Node = null


# ═══════════════════════════════════════════════════════════════
# TRANSICIONES VÁLIDAS
# ═══════════════════════════════════════════════════════════════

## Define qué transiciones de estado son válidas.
## Clave: estado actual → Valor: array de estados destino permitidos.
var _valid_transitions: Dictionary = {
	GameState.NONE: [
		GameState.MENU,
		GameState.LOADING
	],
	GameState.MENU: [
		GameState.LOADING,
		GameState.PLAYING
	],
	GameState.LOADING: [
		GameState.PLAYING,
		GameState.MENU
	],
	GameState.PLAYING: [
		GameState.DIALOGUE,
		GameState.DATE,
		GameState.PAUSED,
		GameState.CUTSCENE,
		GameState.MENU,
		GameState.LOADING
	],
	GameState.DIALOGUE: [
		GameState.PLAYING,
		GameState.DATE,
		GameState.PAUSED
	],
	GameState.DATE: [
		GameState.PLAYING,
		GameState.DIALOGUE,
		GameState.PAUSED
	],
	GameState.PAUSED: [
		GameState.PLAYING,
		GameState.DIALOGUE,
		GameState.DATE,
		GameState.MENU
	],
	GameState.CUTSCENE: [
		GameState.PLAYING,
		GameState.DIALOGUE,
		GameState.MENU
	]
}


# ═══════════════════════════════════════════════════════════════
# RUTAS DE ESCENAS
# ═══════════════════════════════════════════════════════════════

## Mapa de nombres amigables a rutas de escenas.
var scene_paths: Dictionary = {
	"main_menu": Constants.SCENE_MAIN_MENU,
	"game_hub": Constants.SCENE_GAME_HUB,
	"apartment": Constants.SCENE_APARTMENT,
	"apartment_inside": Constants.SCENE_APARTMENT_INSIDE,
	"loading": Constants.SCENE_LOADING
}

const RUNTIME_UI_LAYER_NAME: String = "RuntimeUILayer"
const RUNTIME_UI_LAYER_ORDER: int = 100
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud/hud.tscn")
const PAUSE_MENU_SCENE: PackedScene = preload("res://scenes/ui/menus/pause_menu.tscn")


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	# Configurar proceso
	process_mode = Node.PROCESS_MODE_ALWAYS  # Funciona incluso en pausa

	# Obtener referencia a la escena actual
	var root = get_tree().root
	current_scene_root = root.get_child(root.get_child_count() - 1)
	_ensure_pause_menu_available()

	print("[GameManager] ✅ Manager inicializado")
	print("[GameManager] Estado inicial: ", get_state_name())


func _input(event: InputEvent) -> void:
	# Manejar pausa global
	if event.is_action_pressed("pause"):
		_handle_pause_input()


# ═══════════════════════════════════════════════════════════════
# GESTIÓN DE ESTADOS
# ═══════════════════════════════════════════════════════════════

## Cambia el estado del juego si la transición es válida.
## Retorna true si el cambio fue exitoso, false si no.
func change_state(new_state: GameState) -> bool:
	# No cambiar al mismo estado
	if new_state == current_state:
		return false

	# Validar transición
	if not _is_valid_transition(new_state):
		push_warning(
			"[GameManager] Transición inválida: %s → %s" %
			[get_state_name(), STATE_NAMES[new_state]]
		)
		return false

	# Ejecutar cambio
	var old_state = current_state
	previous_state = current_state
	current_state = new_state

	# Aplicar efectos del nuevo estado
	_apply_state_effects(old_state, new_state)

	# Notificar a todos vía EventBus
	EventBus.game_state_changed.emit(old_state, new_state)

	print("[GameManager] Estado: %s → %s" % [STATE_NAMES[old_state], STATE_NAMES[new_state]])
	return true


## Verifica si el juego está en un estado específico.
func is_state(state: GameState) -> bool:
	return current_state == state


## Retorna el nombre legible del estado actual.
func get_state_name() -> String:
	return STATE_NAMES.get(current_state, "UNKNOWN")


## Retorna el nombre legible de cualquier estado.
func get_state_name_for(state: GameState) -> String:
	return STATE_NAMES.get(state, "UNKNOWN")


## Vuelve al estado anterior (útil después de pausa).
func restore_previous_state() -> bool:
	if previous_state == GameState.NONE:
		push_warning("[GameManager] No hay estado anterior para restaurar")
		return false
	return change_state(previous_state)


## Verifica si el jugador puede moverse en el estado actual.
func can_player_move() -> bool:
	return current_state == GameState.PLAYING


## Verifica si el jugador puede interactuar en el estado actual.
func can_player_interact() -> bool:
	return current_state == GameState.PLAYING


## Verifica si el tiempo debe avanzar en el estado actual.
func should_time_advance() -> bool:
	return current_state == GameState.PLAYING


# ═══════════════════════════════════════════════════════════════
# TRANSICIONES DE ESCENA
# ═══════════════════════════════════════════════════════════════

## Cambia a una escena usando un nombre amigable.
## Ejemplo: change_scene("game_hub")
func change_scene(scene_key: String) -> void:
	if not scene_paths.has(scene_key):
		push_error("[GameManager] Escena no registrada: " + scene_key)
		return

	var path = scene_paths[scene_key]
	change_scene_to_path(path)


## Cambia a una escena usando la ruta completa del archivo.
## Ejemplo: change_scene_to_path("res://scenes/levels/hub/game_hub.tscn")
func change_scene_to_path(scene_path: String) -> void:
	if is_transitioning:
		push_warning("[GameManager] Transición ya en curso, ignorando")
		return

	if not ResourceLoader.exists(scene_path):
		push_error("[GameManager] Escena no encontrada: " + scene_path)
		return

	is_transitioning = true
	EventBus.scene_changing.emit(scene_path)

	# Ejecutar transición en el siguiente frame para evitar problemas
	call_deferred("_execute_scene_change", scene_path)


## Registra una nueva ruta de escena con un nombre amigable.
func register_scene(scene_key: String, scene_path: String) -> void:
	scene_paths[scene_key] = scene_path
	
	
# ═══════════════════════════════════════════════════════════════
# TRANSICIONES CON LOADING SCREEN
# ═══════════════════════════════════════════════════════════════

## Ruta de la escena que se cargará después del loading screen.
var _pending_scene_after_loading: String = ""


## Cambia a una escena mostrando loading screen primero.
## Ejemplo: change_scene_with_loading("game_hub")
func change_scene_with_loading(scene_key: String) -> void:
	if not scene_paths.has(scene_key):
		push_error("[GameManager] Escena no registrada: " + scene_key)
		return

	var target_path = scene_paths[scene_key]
	change_scene_to_path_with_loading(target_path)


## Cambia a una escena con ruta completa mostrando loading screen.
func change_scene_to_path_with_loading(target_scene_path: String) -> void:
	if is_transitioning:
		push_warning("[GameManager] Transición ya en curso, ignorando")
		return

	if not ResourceLoader.exists(target_scene_path):
		push_error("[GameManager] Escena destino no encontrada: " + target_scene_path)
		return

	# Guardar la escena destino
	_pending_scene_after_loading = target_scene_path

	# Cambiar estado a LOADING
	change_state(GameState.LOADING)

	# Ir a la loading screen
	var loading_path = scene_paths.get("loading", Constants.SCENE_LOADING)
	change_scene_to_path(loading_path)


## Retorna la escena pendiente después del loading y la limpia.
## La Loading Screen llama esto para saber a dónde ir.
func get_pending_scene() -> String:
	var path = _pending_scene_after_loading
	_pending_scene_after_loading = ""
	return path


## Verifica si hay una escena pendiente después del loading.
func has_pending_scene() -> bool:
	return _pending_scene_after_loading != ""

# ═══════════════════════════════════════════════════════════════
# PAUSA
# ═══════════════════════════════════════════════════════════════

## Pausa el juego.
func pause_game() -> void:
	if current_state == GameState.PAUSED:
		return

	if change_state(GameState.PAUSED):
		get_tree().paused = true
		EventBus.game_paused.emit(true)
		print("[GameManager] Juego PAUSADO")


## Despausa el juego, volviendo al estado anterior.
func unpause_game() -> void:
	if current_state != GameState.PAUSED:
		return

	get_tree().paused = false
	restore_previous_state()
	EventBus.game_paused.emit(false)
	print("[GameManager] Juego DESPAUSADO")


## Alterna entre pausa y despausa.
func toggle_pause() -> void:
	if current_state == GameState.PAUSED:
		unpause_game()
	else:
		pause_game()


# ═══════════════════════════════════════════════════════════════
# FUNCIONES PRIVADAS
# ═══════════════════════════════════════════════════════════════

## Verifica si una transición de estado es válida.
func _is_valid_transition(target_state: GameState) -> bool:
	if not _valid_transitions.has(current_state):
		return false
	return target_state in _valid_transitions[current_state]


## Aplica efectos secundarios de un cambio de estado.
func _apply_state_effects(old_state: GameState, new_state: GameState) -> void:
	match new_state:
		GameState.PLAYING:
			# Asegurar que no esté pausado
			get_tree().paused = false
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

		GameState.DIALOGUE:
			# Diálogos muestran opciones seleccionables en UI.
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

		GameState.DATE:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

		GameState.PAUSED:
			# El árbol se pausa en pause_game()
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

		GameState.MENU:
			# Asegurar que no esté pausado
			get_tree().paused = false
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

		GameState.LOADING:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

		GameState.CUTSCENE:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


## Ejecuta el cambio de escena (llamado con call_deferred).
func _execute_scene_change(scene_path: String) -> void:
	# Liberar escena actual
	if current_scene_root != null:
		current_scene_root.queue_free()
		current_scene_root = null
		await get_tree().process_frame

	# Cargar nueva escena
	var new_scene = load(scene_path)
	if new_scene == null:
		push_error("[GameManager] Error cargando escena: " + scene_path)
		is_transitioning = false
		return

	# Instanciar y añadir al árbol
	current_scene_root = new_scene.instantiate()
	get_tree().root.add_child(current_scene_root)
	get_tree().current_scene = current_scene_root
	_ensure_pause_menu_available()
	_sync_state_after_scene_load(scene_path)

	is_transitioning = false
	EventBus.scene_loaded.emit(scene_path)
	print("[GameManager] Escena cargada: " + scene_path)


## Asegura que la escena actual tenga un PauseMenu.
func _ensure_pause_menu_available() -> void:
	if current_scene_root == null:
		return

	var current_scene := get_tree().current_scene
	if current_scene == null:
		return

	if not _is_gameplay_scene_path(current_scene.scene_file_path):
		return

	var ui_parent := _get_or_create_ui_layer()
	if ui_parent == null:
		push_warning("[GameManager] No se pudo crear UILayer para PauseMenu")
		return

	if not ui_parent.visible:
		ui_parent.visible = true

	if not _scene_has_hud(current_scene_root):
		var hud := HUD_SCENE.instantiate()
		hud.name = "HUD"
		ui_parent.add_child(hud)
		print("[GameManager] HUD agregado dinámicamente")

	if _scene_has_pause_menu(current_scene_root):
		return

	var pause_menu := PAUSE_MENU_SCENE.instantiate()
	pause_menu.name = "PauseMenu"
	ui_parent.add_child(pause_menu)
	print("[GameManager] PauseMenu agregado dinámicamente")


## Verifica si la escena ya tiene PauseMenu.
func _scene_has_pause_menu(scene_root: Node) -> bool:
	return scene_root.find_child("PauseMenu", true, false) != null


## Verifica si la escena ya tiene HUD.
func _scene_has_hud(scene_root: Node) -> bool:
	return scene_root.find_child("HUD", true, false) != null


## Verifica si una ruta de escena es jugable (requiere HUD/pause).
func _is_gameplay_scene_path(scene_path: String) -> bool:
	return scene_path == scene_paths.get("game_hub", Constants.SCENE_GAME_HUB) or \
		scene_path == scene_paths.get("apartment", Constants.SCENE_APARTMENT) or \
		scene_path == scene_paths.get("apartment_inside", Constants.SCENE_APARTMENT_INSIDE)


## Obtiene UILayer existente o crea uno en runtime.
func _get_or_create_ui_layer() -> CanvasLayer:
	var existing_layer := current_scene_root.get_node_or_null("UILayer")
	if existing_layer is CanvasLayer:
		return existing_layer as CanvasLayer

	var runtime_layer := current_scene_root.get_node_or_null(RUNTIME_UI_LAYER_NAME)
	if runtime_layer is CanvasLayer:
		return runtime_layer as CanvasLayer

	var created_layer := CanvasLayer.new()
	created_layer.name = RUNTIME_UI_LAYER_NAME
	created_layer.layer = RUNTIME_UI_LAYER_ORDER
	current_scene_root.add_child(created_layer)
	return created_layer


## Asegura un estado coherente al salir de LOADING.
func _sync_state_after_scene_load(scene_path: String) -> void:
	if current_state != GameState.LOADING:
		return

	var loading_path: String = scene_paths.get("loading", Constants.SCENE_LOADING)
	if scene_path == loading_path:
		return

	var main_menu_path: String = scene_paths.get("main_menu", Constants.SCENE_MAIN_MENU)
	if scene_path == main_menu_path:
		change_state(GameState.MENU)
	else:
		change_state(GameState.PLAYING)


## Maneja el input de pausa.
func _handle_pause_input() -> void:
	match current_state:
		GameState.PLAYING:
			pause_game()
		GameState.PAUSED:
			unpause_game()
		_:
			pass  # No pausar durante diálogos, citas, etc.
