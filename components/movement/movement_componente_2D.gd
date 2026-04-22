# ============================================================
# movement_component_2d.gd
# Componente de movimiento horizontal y vertical con modos de velocidad.
#
# RESPONSABILIDAD ÚNICA:
#   Calcular velocidades basándose en parámetros físicos
#   y el modo de velocidad activo (walk/run/sprint).
#
# LO QUE HACE:
#   - Gestiona 3 modos de velocidad (WALK, RUN, SPRINT)
#   - Calcula velocidad horizontal con aceleración/fricción por modo
#   - Aplica gravedad con multiplicador de caída
#   - Calcula velocidad de salto
#   - Trackea estado de suelo
#
# LO QUE NO HACE:
#   - NO lee Input
#   - NO llama move_and_slide()
#   - NO reproduce animaciones
#   - NO conoce al nodo padre
#
# SE IMPLEMENTA EN: FASE 2
# ============================================================
extends Node
class_name MovementComponent2D


# ═══════════════════════════════════════════════════════════════
# SEÑALES
# ═══════════════════════════════════════════════════════════════

## Se emite cuando el personaje aterriza.
signal landed()

## Se emite cuando el personaje deja el suelo.
signal left_ground()

## Se emite cuando se ejecuta un salto.
signal jumped()

## Se emite cuando el modo de velocidad cambia.
signal speed_mode_changed(old_mode: int, new_mode: int)


# ═══════════════════════════════════════════════════════════════
# ENUMERACIÓN DE MODOS
# ═══════════════════════════════════════════════════════════════

## Modos de velocidad disponibles.
enum SpeedMode {
	WALK,       ## Caminar — velocidad baja, control total
	RUN,        ## Correr — velocidad media, buen control
	SPRINT      ## Sprint — velocidad alta, menor control
}


# ═══════════════════════════════════════════════════════════════
# PARÁMETROS — WALK
# ═══════════════════════════════════════════════════════════════

@export_group("Walk")

## Velocidad máxima caminando (pixels/segundo).
@export var walk_speed: float = 150.0

## Aceleración caminando (pixels/segundo²).
@export var walk_acceleration: float = 800.0

## Fricción caminando (pixels/segundo²).
@export var walk_friction: float = 1000.0


# ═══════════════════════════════════════════════════════════════
# PARÁMETROS — RUN
# ═══════════════════════════════════════════════════════════════

@export_group("Run")

## Velocidad máxima corriendo.
@export var run_speed: float = 280.0

## Aceleración corriendo.
@export var run_acceleration: float = 900.0

## Fricción corriendo.
@export var run_friction: float = 800.0


# ═══════════════════════════════════════════════════════════════
# PARÁMETROS — SPRINT
# ═══════════════════════════════════════════════════════════════

@export_group("Sprint")

## Velocidad máxima esprintando.
@export var sprint_speed: float = 400.0

## Aceleración esprintando (menor = tarda más en alcanzar velocidad máx).
@export var sprint_acceleration: float = 600.0

## Fricción esprintando (menor = más deslizamiento al frenar).
@export var sprint_friction: float = 600.0


# ═══════════════════════════════════════════════════════════════
# PARÁMETROS — VERTICALES
# ═══════════════════════════════════════════════════════════════

@export_group("Vertical Movement")

## Fuerza de salto (negativo = arriba).
@export var jump_force: float = -400.0

## Gravedad (pixels/segundo²).
@export var gravity: float = 980.0

## Multiplicador de gravedad al caer (> 1.0 = cae más rápido).
@export var fall_gravity_multiplier: float = 1.0

## Velocidad máxima de caída.
@export var max_fall_speed: float = 800.0


# ═══════════════════════════════════════════════════════════════
# ESTADO INTERNO
# ═══════════════════════════════════════════════════════════════

## Modo de velocidad activo actualmente.
var current_speed_mode: SpeedMode = SpeedMode.WALK

## Si está en el suelo.
var _is_on_ground: bool = false

## Si estaba en el suelo el frame anterior.
var _was_on_ground: bool = false

## Si ya saltó (prevenir doble salto).
var _has_jumped: bool = false


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	pass


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA — MODO DE VELOCIDAD
# ═══════════════════════════════════════════════════════════════

## Cambia el modo de velocidad activo.
## [param mode] SpeedMode.WALK, RUN, o SPRINT.
func set_speed_mode(mode: SpeedMode) -> void:
	if mode == current_speed_mode:
		return
	var old_mode = current_speed_mode
	current_speed_mode = mode
	speed_mode_changed.emit(old_mode, mode)


## Retorna la velocidad máxima del modo activo.
func get_active_speed() -> float:
	match current_speed_mode:
		SpeedMode.WALK:
			return walk_speed
		SpeedMode.RUN:
			return run_speed
		SpeedMode.SPRINT:
			return sprint_speed
		_:
			return walk_speed


## Retorna la aceleración del modo activo.
func get_active_acceleration() -> float:
	match current_speed_mode:
		SpeedMode.WALK:
			return walk_acceleration
		SpeedMode.RUN:
			return run_acceleration
		SpeedMode.SPRINT:
			return sprint_acceleration
		_:
			return walk_acceleration


## Retorna la fricción del modo activo.
func get_active_friction() -> float:
	match current_speed_mode:
		SpeedMode.WALK:
			return walk_friction
		SpeedMode.RUN:
			return run_friction
		SpeedMode.SPRINT:
			return sprint_friction
		_:
			return walk_friction


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA — CÁLCULOS HORIZONTALES
# ═══════════════════════════════════════════════════════════════

## Calcula la nueva velocidad horizontal usando el modo de velocidad activo.
## [param current_velocity_x] Velocidad horizontal actual.
## [param direction] Dirección: -1.0, 0.0, 1.0.
## [param delta] Tiempo del frame.
## [return] Nueva velocidad horizontal.
func calculate_horizontal_velocity(
	current_velocity_x: float,
	direction: float,
	delta: float
) -> float:
	var active_speed = get_active_speed()
	var active_accel = get_active_acceleration()
	var active_fric = get_active_friction()

	if direction != 0.0:
		return move_toward(
			current_velocity_x,
			direction * active_speed,
			active_accel * delta
		)
	else:
		return move_toward(
			current_velocity_x,
			0.0,
			active_fric * delta
		)


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA — CÁLCULOS VERTICALES
# ═══════════════════════════════════════════════════════════════

## Aplica gravedad a la velocidad vertical.
func apply_gravity(current_velocity_y: float, delta: float) -> float:
	var effective_gravity: float

	if current_velocity_y > 0.0:
		effective_gravity = gravity * fall_gravity_multiplier
	else:
		effective_gravity = gravity

	var new_velocity_y = current_velocity_y + effective_gravity * delta
	return minf(new_velocity_y, max_fall_speed)


## Verifica si puede saltar.
func can_jump() -> bool:
	return _is_on_ground and not _has_jumped


## Ejecuta un salto y retorna la velocidad Y.
func get_jump_velocity() -> float:
	_has_jumped = true
	jumped.emit()
	return jump_force


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA — ESTADO DE SUELO
# ═══════════════════════════════════════════════════════════════

## Actualiza el estado de suelo. Llamar CADA FRAME después de move_and_slide().
func update_ground_state(is_on_floor: bool) -> void:
	_was_on_ground = _is_on_ground
	_is_on_ground = is_on_floor

	if _is_on_ground and not _was_on_ground:
		_has_jumped = false
		landed.emit()

	if not _is_on_ground and _was_on_ground:
		left_ground.emit()

	if _is_on_ground:
		_has_jumped = false


## Si está en el suelo.
func is_grounded() -> bool:
	return _is_on_ground


## Si está en el aire.
func is_airborne() -> bool:
	return not _is_on_ground


## Si acaba de aterrizar este frame.
func just_landed() -> bool:
	return _is_on_ground and not _was_on_ground


## Si acaba de despegar este frame.
func just_left_ground() -> bool:
	return not _is_on_ground and _was_on_ground


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA — CONSULTAS
# ═══════════════════════════════════════════════════════════════

## Retorna el modo de velocidad activo.
func get_speed_mode() -> SpeedMode:
	return current_speed_mode


## Retorna el nombre del modo de velocidad activo.
func get_speed_mode_name() -> String:
	match current_speed_mode:
		SpeedMode.WALK: return "walk"
		SpeedMode.RUN: return "run"
		SpeedMode.SPRINT: return "sprint"
		_: return "walk"
