# ============================================================
# state_machine.gd
# Máquina de estados finita genérica para personajes.
#
# RESPONSABILIDAD ÚNICA:
#   Determinar el estado actual basándose en condiciones
#   externas y notificar cambios de estado.
#
# LO QUE HACE:
#   - Recibe condiciones y determina el estado correspondiente
#   - Maneja 7 estados: IDLE, WALK, RUN, SPRINT, JUMP, FALL, INTERACT
#   - Detecta transiciones entre estados
#   - Emite señales cuando el estado cambia
#   - Permite forzar estados desde fuera (con opción de bloqueo)
#   - Trackea tiempo en estado actual
#
# LO QUE NO HACE:
#   - NO lee Input
#   - NO reproduce animaciones
#   - NO mueve al personaje
#   - NO calcula velocidades
#
# ESTADOS Y PRIORIDAD DE EVALUACIÓN:
#   1. ¿En el aire? → JUMP (vel_y < 0) o FALL (vel_y >= 0)
#   2. ¿Sin moverse? → IDLE
#   3. ¿Sprint activo? → SPRINT
#   4. ¿Run activo? → RUN
#   5. Moviéndose sin modificador → WALK
#
# SE IMPLEMENTA EN: FASE 2
# ============================================================
extends Node
class_name StateMachine


# ═══════════════════════════════════════════════════════════════
# SEÑALES
# ═══════════════════════════════════════════════════════════════

## Se emite cuando el estado cambia. Incluye nombre anterior y nuevo.
signal state_changed(old_state: String, new_state: String)

## Se emite al entrar a un nuevo estado.
signal state_entered(state: String)

## Se emite al salir de un estado.
signal state_exited(state: String)


# ═══════════════════════════════════════════════════════════════
# ENUMERACIONES
# ═══════════════════════════════════════════════════════════════

## Estados posibles del personaje.
enum State {
	IDLE,       ## Quieto en el suelo, sin input de movimiento
	WALK,       ## Caminando (velocidad baja)
	RUN,        ## Corriendo (velocidad media, shift)
	SPRINT,     ## Esprintando (velocidad alta, ctrl)
	JUMP,       ## En el aire, subiendo (velocity_y < 0)
	FALL,       ## En el aire, cayendo (velocity_y >= 0)
	INTERACT    ## Interactuando con algo (movimiento bloqueado)
}

## Tipos de movimiento terrestre (para comunicar al exterior qué tier usar).
enum MovementType {
	NONE,       ## Sin movimiento
	WALK,       ## Caminando
	RUN,        ## Corriendo
	SPRINT      ## Esprintando
}


# ═══════════════════════════════════════════════════════════════
# MAPEO DE NOMBRES
# ═══════════════════════════════════════════════════════════════

## Estado enum → nombre string (para animaciones y debug).
const STATE_NAMES: Dictionary = {
	State.IDLE: "idle",
	State.WALK: "walk",
	State.RUN: "run",
	State.SPRINT: "sprint",
	State.JUMP: "jump",
	State.FALL: "fall",
	State.INTERACT: "interact"
}

## Nombre string → estado enum (para forzar estados por nombre).
const STATE_FROM_NAME: Dictionary = {
	"idle": State.IDLE,
	"walk": State.WALK,
	"run": State.RUN,
	"sprint": State.SPRINT,
	"jump": State.JUMP,
	"fall": State.FALL,
	"interact": State.INTERACT
}

## Estado → tipo de movimiento correspondiente.
const STATE_TO_MOVEMENT_TYPE: Dictionary = {
	State.IDLE: MovementType.NONE,
	State.WALK: MovementType.WALK,
	State.RUN: MovementType.RUN,
	State.SPRINT: MovementType.SPRINT,
	State.JUMP: MovementType.NONE,
	State.FALL: MovementType.NONE,
	State.INTERACT: MovementType.NONE
}


# ═══════════════════════════════════════════════════════════════
# ESTADO INTERNO
# ═══════════════════════════════════════════════════════════════

## Estado actual del personaje.
var current_state: State = State.IDLE

## Estado anterior del personaje.
var previous_state: State = State.IDLE

## Si la máquina está bloqueada (no acepta determine_state).
var is_locked: bool = false

## Tiempo acumulado en el estado actual (segundos).
var time_in_current_state: float = 0.0


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	pass


func _process(delta: float) -> void:
	time_in_current_state += delta


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA — DETERMINACIÓN DE ESTADO
# ═══════════════════════════════════════════════════════════════

## Determina el estado basándose en condiciones de movimiento.
## Debe llamarse cada frame desde _physics_process del padre.
## Si la máquina está bloqueada, no hace nada.
##
## [param is_on_floor] Si el personaje está en el suelo.
## [param is_moving] Si hay input de movimiento horizontal (direction != 0).
## [param velocity_y] Velocidad vertical actual.
## [param is_running] Si el botón de correr está presionado.
## [param is_sprinting] Si el botón de sprint está presionado.
func determine_state(
	is_on_floor: bool,
	is_moving: bool,
	velocity_y: float,
	is_running: bool = false,
	is_sprinting: bool = false
) -> void:
	if is_locked:
		return

	var new_state: State = _evaluate_conditions(
		is_on_floor, is_moving, velocity_y, is_running, is_sprinting
	)

	if new_state != current_state:
		_execute_transition(new_state)


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA — CONTROL MANUAL
# ═══════════════════════════════════════════════════════════════

## Fuerza un cambio de estado ignorando condiciones.
## [param state] Estado destino (enum).
## [param lock] Si true, bloquea la máquina hasta unlock().
func force_state(state: State, lock: bool = false) -> void:
	is_locked = lock
	if state != current_state:
		_execute_transition(state)


## Fuerza un cambio de estado usando nombre string.
## [param state_name] "idle", "walk", "run", "sprint", etc.
## [param lock] Si true, bloquea la máquina.
func force_state_by_name(state_name: String, lock: bool = false) -> void:
	if STATE_FROM_NAME.has(state_name):
		force_state(STATE_FROM_NAME[state_name], lock)
	else:
		push_warning("[StateMachine] Estado desconocido: " + state_name)


## Desbloquea la máquina de estados.
func unlock() -> void:
	is_locked = false


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA — CONSULTAS DE ESTADO
# ═══════════════════════════════════════════════════════════════

## Retorna el nombre string del estado actual.
func get_state_name() -> String:
	return STATE_NAMES.get(current_state, "idle")


## Retorna el nombre string del estado anterior.
func get_previous_state_name() -> String:
	return STATE_NAMES.get(previous_state, "idle")


## Retorna el tipo de movimiento del estado actual.
func get_movement_type() -> MovementType:
	return STATE_TO_MOVEMENT_TYPE.get(current_state, MovementType.NONE)


## Verifica si el estado actual es el indicado (por enum).
func is_current_state(state: State) -> bool:
	return current_state == state


## Verifica si el estado actual es el indicado (por nombre).
func is_current_state_name(state_name: String) -> bool:
	return get_state_name() == state_name


## Verifica si el personaje está en un estado de suelo.
func is_grounded_state() -> bool:
	return current_state in [State.IDLE, State.WALK, State.RUN, State.SPRINT]


## Verifica si el personaje está en un estado aéreo.
func is_airborne_state() -> bool:
	return current_state == State.JUMP or current_state == State.FALL


## Verifica si el personaje está en un estado de movimiento terrestre.
func is_moving_state() -> bool:
	return current_state in [State.WALK, State.RUN, State.SPRINT]


## Retorna cuánto tiempo lleva en el estado actual.
func get_time_in_state() -> float:
	return time_in_current_state


# ═══════════════════════════════════════════════════════════════
# PRIVADO — EVALUACIÓN DE CONDICIONES
# ═══════════════════════════════════════════════════════════════

## Evalúa las condiciones y retorna el estado correspondiente.
func _evaluate_conditions(
	is_on_floor: bool,
	is_moving: bool,
	velocity_y: float,
	is_running: bool,
	is_sprinting: bool
) -> State:
	# PRIORIDAD 1: Estado aéreo (siempre tiene prioridad)
	if not is_on_floor:
		if velocity_y < 0.0:
			return State.JUMP
		else:
			return State.FALL

	# PRIORIDAD 2: Sin movimiento en suelo
	if not is_moving:
		return State.IDLE

	# PRIORIDAD 3: Sprint (más alto que run)
	if is_sprinting:
		return State.SPRINT

	# PRIORIDAD 4: Run
	if is_running:
		return State.RUN

	# PRIORIDAD 5: Walk (default con movimiento)
	return State.WALK


# ═══════════════════════════════════════════════════════════════
# PRIVADO — TRANSICIÓN
# ═══════════════════════════════════════════════════════════════

## Ejecuta la transición de estado y emite todas las señales.
func _execute_transition(new_state: State) -> void:
	var old_state_name = STATE_NAMES[current_state]
	var new_state_name = STATE_NAMES[new_state]

	previous_state = current_state
	current_state = new_state
	time_in_current_state = 0.0

	state_exited.emit(old_state_name)
	state_changed.emit(old_state_name, new_state_name)
	state_entered.emit(new_state_name)
