# ============================================================
# player.gd
# Script COORDINADOR del jugador.
#
# RESPONSABILIDAD ÚNICA:
#   Leer input del jugador y coordinar los components.
#   Lee input → delega cálculos → aplica resultado → notifica.
#
# COMPOSICIÓN:
#   Player TIENE: MovementComponent2D, StateMachine, AnimatedSprite2D
#   Player NO ES: ninguno de ellos
#
# ESTADOS SOPORTADOS:
#   IDLE, WALK, RUN, SPRINT, JUMP, FALL, INTERACT
#
# CONTROLES:
#   A/← = Mover izquierda       D/→ = Mover derecha
#   Space = Saltar               Shift = Correr
#   Ctrl = Sprint                E = Interactuar
#
# SE IMPLEMENTA EN: FASE 2
# ============================================================
extends CharacterBody2D


const INTERACTION_INPUT_COOLDOWN: float = 0.18
const DEFAULT_INTERACTION_PRIORITY: int = 10
const NPC_INTERACTION_PRIORITY: int = 30
const DEFAULT_INTERACTION_PROMPT: String = "[E] Interact"


@export_group("Composition References")
@export var movement_component_path: NodePath = ^"Components/MovementComponent2D"
@export var state_machine_path: NodePath = ^"Components/StateMachine"
@export var animated_sprite_path: NodePath = ^"Visual/Render/AnimatedSprite2D"
@export var interaction_area_path: NodePath = ^"Interaction/InteractionArea"


# ═══════════════════════════════════════════════════════════════
# REFERENCIAS A COMPONENTES (composición)
# ═══════════════════════════════════════════════════════════════

## Componente de movimiento (calcula velocidades).
var movement: MovementComponent2D

## Máquina de estados (determina estado actual).
var state_machine: StateMachine

## Sprite animado del personaje.
var animated_sprite: AnimatedSprite2D

## Área de detección de interacción (Fase 4).
var interaction_area: Area2D


# ═══════════════════════════════════════════════════════════════
# ESTADO DEL PLAYER
# ═══════════════════════════════════════════════════════════════

## Si el jugador puede moverse.
var can_move: bool = true

## Si el jugador puede interactuar.
var can_interact: bool = true

## Dirección a la que mira (true = derecha).
var facing_right: bool = true

## NPC más cercano (Fase 4).
var nearby_npc: Node = null

## Interactuable más cercano (NPCs, puertas, triggers, etc.).
var nearby_interactable: Node = null

## Registro de candidatos cercanos detectados por el InteractionArea.
## key: area_instance_id, value: interactuable resuelto.
var _nearby_candidates: Dictionary = {}

## Controla anti-spam del botón de interacción.
var _interaction_cooldown_remaining: float = 0.0

## Último texto de prompt visible para evitar emits redundantes.
var _last_prompt_text: String = ""

## Input de dirección actual.
var _input_direction: float = 0.0

## Si el botón de correr está presionado.
var _is_run_pressed: bool = false

## Si el botón de sprint está presionado.
var _is_sprint_pressed: bool = false


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	if not is_in_group("player"):
		add_to_group("player")

	_resolve_composition_nodes()
	if not _has_required_components():
		push_warning("[Player] Faltan componentes requeridos (MovementComponent2D, StateMachine o AnimatedSprite2D)")
		set_process_unhandled_input(false)
		set_physics_process(false)
		return

	_connect_signals()
	_play_animation("idle")

	print("[Player] ✅ Inicializado en posición: ", global_position)


func _physics_process(delta: float) -> void:
	_tick_interaction_cooldown(delta)

	if not can_move:
		_apply_gravity_only(delta)
		_update_interaction_target_and_prompt()
		return

	# 1. LEER INPUT
	_read_input()

	# 2. DETERMINAR MODO DE VELOCIDAD
	_update_speed_mode()

	# 3. CALCULAR MOVIMIENTO
	_calculate_movement(delta)

	# 4. APLICAR MOVIMIENTO
	move_and_slide()

	# 5. ACTUALIZAR ESTADO DE SUELO
	if movement != null:
		movement.update_ground_state(is_on_floor())

	# 6. ACTUALIZAR ESTADO (StateMachine)
	_update_state()

	# 7. ACTUALIZAR VISUAL
	_update_visual()

	# 8. NOTIFICAR POSICIÓN
	EventBus.player_moved.emit(global_position)
	_update_interaction_target_and_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if event is InputEventKey and (event as InputEventKey).echo:
			return
		get_viewport().set_input_as_handled()
		_try_interact()


# ═══════════════════════════════════════════════════════════════
# INPUT
# ═══════════════════════════════════════════════════════════════

## Lee todas las entradas del jugador.
func _read_input() -> void:
	_input_direction = Input.get_axis("move_left", "move_right")
	_is_run_pressed = Input.is_action_pressed("run")
	_is_sprint_pressed = Input.is_action_pressed("sprint")


# ═══════════════════════════════════════════════════════════════
# MODO DE VELOCIDAD
# ═══════════════════════════════════════════════════════════════

## Determina qué modo de velocidad usar según el input.
func _update_speed_mode() -> void:
	if movement == null:
		return

	if _input_direction == 0.0:
		# Sin movimiento: no importa el modo, pero reseteamos a WALK
		movement.set_speed_mode(MovementComponent2D.SpeedMode.WALK)
		return

	if _is_sprint_pressed:
		movement.set_speed_mode(MovementComponent2D.SpeedMode.SPRINT)
	elif _is_run_pressed:
		movement.set_speed_mode(MovementComponent2D.SpeedMode.RUN)
	else:
		movement.set_speed_mode(MovementComponent2D.SpeedMode.WALK)


# ═══════════════════════════════════════════════════════════════
# MOVIMIENTO
# ═══════════════════════════════════════════════════════════════

## Calcula la velocidad delegando a MovementComponent2D.
func _calculate_movement(delta: float) -> void:
	if movement == null:
		return

	velocity.x = movement.calculate_horizontal_velocity(
		velocity.x,
		_input_direction,
		delta
	)

	velocity.y = movement.apply_gravity(velocity.y, delta)

	if Input.is_action_just_pressed("jump") and movement.can_jump():
		velocity.y = movement.get_jump_velocity()


## Aplica solo gravedad cuando el movimiento está bloqueado.
func _apply_gravity_only(delta: float) -> void:
	if movement == null:
		move_and_slide()
		return

	velocity.y = movement.apply_gravity(velocity.y, delta)
	move_and_slide()
	movement.update_ground_state(is_on_floor())


# ═══════════════════════════════════════════════════════════════
# ESTADO
# ═══════════════════════════════════════════════════════════════

## Informa condiciones a la StateMachine.
func _update_state() -> void:
	if state_machine == null:
		return

	var is_moving: bool = abs(_input_direction) > 0.0

	state_machine.determine_state(
		is_on_floor(),
		is_moving,
		velocity.y,
		_is_run_pressed,
		_is_sprint_pressed
	)


# ═══════════════════════════════════════════════════════════════
# VISUAL
# ═══════════════════════════════════════════════════════════════

## Actualiza la dirección visual del sprite.
func _update_visual() -> void:
	if _input_direction > 0.0:
		facing_right = true
		animated_sprite.flip_h = false
	elif _input_direction < 0.0:
		facing_right = false
		animated_sprite.flip_h = true


## Reproduce una animación en el AnimatedSprite2D.
func _play_animation(anim_name: String) -> void:
	if animated_sprite == null:
		return

	# Verificar que la animación existe en el SpriteFrames
	if animated_sprite.sprite_frames == null:
		return

	if animated_sprite.sprite_frames.has_animation(anim_name):
		if animated_sprite.animation != anim_name:
			animated_sprite.play(anim_name)
	else:
		# Fallback: si la animación no existe, intentar "idle"
		if anim_name != "idle" and animated_sprite.sprite_frames.has_animation("idle"):
			animated_sprite.play("idle")
		# Si ni idle existe, no hacer nada (evitar crash)


# ═══════════════════════════════════════════════════════════════
# INTERACCIÓN (base para Fase 4)
# ═══════════════════════════════════════════════════════════════

## Intenta interactuar con el interactuable más cercano.
func _try_interact() -> void:
	if _interaction_cooldown_remaining > 0.0:
		return
	if not can_interact:
		return
	if not GameManager.can_player_interact():
		return

	var target: Node = _get_best_interaction_target()
	if target == null:
		return
	if not _target_can_interact(target):
		return

	_interaction_cooldown_remaining = INTERACTION_INPUT_COOLDOWN
	nearby_interactable = target
	nearby_npc = target if target.is_in_group("npcs") else null

	EventBus.player_interacted.emit(target)

	if target.has_method("interact_with_player"):
		target.call("interact_with_player", self)
		return

	if target.has_method("interact"):
		target.call("interact")


func _tick_interaction_cooldown(delta: float) -> void:
	if _interaction_cooldown_remaining <= 0.0:
		return

	_interaction_cooldown_remaining = max(_interaction_cooldown_remaining - delta, 0.0)


func _update_interaction_target_and_prompt(force_refresh: bool = false) -> void:
	if not can_interact or not GameManager.can_player_interact():
		_set_current_interaction_target(null, force_refresh)
		return

	_set_current_interaction_target(_get_best_interaction_target(), force_refresh)


func _set_current_interaction_target(target: Node, force_refresh: bool = false) -> void:
	var previous_target: Node = nearby_interactable

	nearby_interactable = target
	nearby_npc = target if target != null and target.is_in_group("npcs") else null

	if target == null:
		if _last_prompt_text != "" or force_refresh:
			_last_prompt_text = ""
			EventBus.interaction_prompt_hide.emit()
		return

	var prompt_text := _get_target_prompt(target)
	if prompt_text == "":
		prompt_text = DEFAULT_INTERACTION_PROMPT

	if force_refresh or target != previous_target or prompt_text != _last_prompt_text:
		_last_prompt_text = prompt_text
		EventBus.interaction_prompt_show.emit(prompt_text)


func _get_best_interaction_target() -> Node:
	var best_target: Node = null
	var best_priority: int = -999999
	var best_distance_sq: float = INF
	var stale_ids: Array[int] = []

	for area_id in _nearby_candidates.keys():
		var target: Node = _nearby_candidates[area_id]
		if not is_instance_valid(target):
			stale_ids.append(area_id)
			continue

		if not _target_can_interact(target):
			continue

		var priority: int = _get_target_interaction_priority(target)
		var distance_sq: float = _get_target_distance_sq(target)

		if best_target == null or priority > best_priority or (priority == best_priority and distance_sq < best_distance_sq):
			best_target = target
			best_priority = priority
			best_distance_sq = distance_sq

	for stale_id in stale_ids:
		_nearby_candidates.erase(stale_id)

	return best_target


func _target_can_interact(target: Node) -> bool:
	if target == null or not is_instance_valid(target):
		return false

	if target.has_method("can_interact"):
		var can_interact_result: Variant = target.call("can_interact", self)
		if typeof(can_interact_result) == TYPE_BOOL:
			if not can_interact_result:
				return false
		else:
			return false

	return target.has_method("interact") or target.has_method("interact_with_player")


func _get_target_interaction_priority(target: Node) -> int:
	if target != null and target.has_method("get_interaction_priority"):
		return int(target.call("get_interaction_priority", self))

	if target != null and target.is_in_group("npcs"):
		return NPC_INTERACTION_PRIORITY

	return DEFAULT_INTERACTION_PRIORITY


func _get_target_prompt(target: Node) -> String:
	if target != null and target.has_method("get_interaction_prompt"):
		return str(target.call("get_interaction_prompt", self)).strip_edges()

	if target != null and target.is_in_group("npcs"):
		if target.has_method("get_display_name"):
			var npc_name := str(target.call("get_display_name")).strip_edges()
			if npc_name != "":
				return "[E] Talk to %s" % npc_name

	return DEFAULT_INTERACTION_PROMPT


func _get_target_distance_sq(target: Node) -> float:
	if target is Node2D:
		return global_position.distance_squared_to((target as Node2D).global_position)

	return INF


func _extract_interactable_target(area: Area2D) -> Node:
	var candidate: Node = area
	if not candidate.is_in_group("interactable") and not candidate.has_method("interact") and not candidate.has_method("interact_with_player"):
		candidate = area.get_parent()

	if candidate == null:
		return null

	if candidate.is_in_group("interactable") or candidate.has_method("interact") or candidate.has_method("interact_with_player"):
		return candidate

	return null


# ═══════════════════════════════════════════════════════════════
# CONEXIÓN DE SEÑALES
# ═══════════════════════════════════════════════════════════════

## Conecta todas las señales necesarias.
func _connect_signals() -> void:
	# StateMachine
	if state_machine != null:
		state_machine.state_changed.connect(_on_state_changed)
		state_machine.state_entered.connect(_on_state_entered)

	# MovementComponent2D
	if movement != null:
		movement.landed.connect(_on_landed)
		movement.jumped.connect(_on_jumped)
		movement.speed_mode_changed.connect(_on_speed_mode_changed)

	# GameManager vía EventBus
	EventBus.game_state_changed.connect(_on_game_state_changed)
	
	# ─── NUEVO: Detección de NPCs ───
	if interaction_area != null:
		interaction_area.area_entered.connect(_on_interaction_area_entered)
		interaction_area.area_exited.connect(_on_interaction_area_exited)


func _resolve_composition_nodes() -> void:
	movement = _resolve_movement_component(movement_component_path)
	state_machine = _resolve_state_machine(state_machine_path)
	animated_sprite = _resolve_animated_sprite(animated_sprite_path)
	interaction_area = _resolve_interaction_area(interaction_area_path)


func _has_required_components() -> bool:
	return movement != null and state_machine != null and animated_sprite != null


func _resolve_movement_component(path: NodePath) -> MovementComponent2D:
	var node := get_node_or_null(path)
	if node is MovementComponent2D:
		return node as MovementComponent2D
	if node != null:
		push_warning("[Player] El nodo en movement_component_path no es MovementComponent2D: %s" % path)
	return null


func _resolve_state_machine(path: NodePath) -> StateMachine:
	var node := get_node_or_null(path)
	if node is StateMachine:
		return node as StateMachine
	if node != null:
		push_warning("[Player] El nodo en state_machine_path no es StateMachine: %s" % path)
	return null


func _resolve_animated_sprite(path: NodePath) -> AnimatedSprite2D:
	var node := get_node_or_null(path)
	if node is AnimatedSprite2D:
		return node as AnimatedSprite2D
	if node != null:
		push_warning("[Player] El nodo en animated_sprite_path no es AnimatedSprite2D: %s" % path)
	return null


func _resolve_interaction_area(path: NodePath) -> Area2D:
	var node := get_node_or_null(path)
	if node is Area2D:
		return node as Area2D
	if node != null:
		push_warning("[Player] El nodo en interaction_area_path no es Area2D: %s" % path)
	return null


## Cuando el estado del personaje cambia.
func _on_state_changed(_old_state: String, new_state: String) -> void:
	_play_animation(new_state)
	EventBus.player_state_changed.emit(new_state)


## Cuando se entra a un estado nuevo.
func _on_state_entered(state: String) -> void:
	pass


## Cuando el personaje aterriza.
func _on_landed() -> void:
	# Reproducir efecto de aterrizaje si se desea
	# EventBus.sfx_play_requested.emit("land.ogg")
	pass


## Cuando el personaje salta.
func _on_jumped() -> void:
	# Reproducir efecto de salto si se desea
	# EventBus.sfx_play_requested.emit("jump.ogg")
	pass


## Cuando el modo de velocidad cambia.
func _on_speed_mode_changed(_old_mode: int, _new_mode: int) -> void:
	pass


## Cuando el estado global del juego cambia.
func _on_game_state_changed(_old_state: int, _new_state: int) -> void:
	can_move = GameManager.can_player_move()
	can_interact = GameManager.can_player_interact()

	if not can_move:
		velocity.x = 0.0
		if state_machine != null and state_machine.is_grounded_state():
			state_machine.force_state(StateMachine.State.IDLE)

	if not can_interact:
		_set_current_interaction_target(null, true)
	else:
		_update_interaction_target_and_prompt(true)

# ═══════════════════════════════════════════════════════════════
# DETECCIÓN DE NPCs (Fase 4)
# ═══════════════════════════════════════════════════════════════

func _on_interaction_area_entered(area: Area2D) -> void:
	var target := _extract_interactable_target(area)
	if target == null:
		return

	_nearby_candidates[area.get_instance_id()] = target
	_update_interaction_target_and_prompt()


func _on_interaction_area_exited(area: Area2D) -> void:
	_nearby_candidates.erase(area.get_instance_id())
	_update_interaction_target_and_prompt()

# ═══════════════════════════════════════════════════════════════
# API PÚBLICA
# ═══════════════════════════════════════════════════════════════

## Retorna la dirección a la que mira (1.0 derecha, -1.0 izquierda).
func get_facing_direction() -> float:
	return 1.0 if facing_right else -1.0


## Retorna si está en el suelo.
func is_grounded() -> bool:
	if movement == null:
		return is_on_floor()

	return movement.is_grounded()


## Retorna el nombre del estado actual.
func get_current_state() -> String:
	if state_machine == null:
		return "unknown"

	return state_machine.get_state_name()


## Retorna el modo de velocidad actual como string.
func get_speed_mode() -> String:
	if movement == null:
		return "unknown"

	return movement.get_speed_mode_name()


## Bloquea el movimiento externamente.
func lock_movement() -> void:
	can_move = false
	velocity.x = 0.0
	if state_machine != null and state_machine.is_grounded_state():
		state_machine.force_state(StateMachine.State.IDLE)


## Desbloquea el movimiento externamente.
func unlock_movement() -> void:
	can_move = true
