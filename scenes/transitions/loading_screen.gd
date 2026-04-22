# ============================================================
# loading_screen.gd
# Pantalla de carga entre transiciones.
#
# RESPONSABILIDAD ÚNICA:
#   Mostrar pantalla de carga, esperar un tiempo mínimo,
#   y luego transicionar a la escena destino que GameManager
#   tiene pendiente.
#
# FLUJO:
#   1. GameManager.change_scene_with_loading("game_hub")
#   2. GameManager guarda "game_hub" como pendiente
#   3. GameManager carga esta loading_screen
#   4. Esta escena lee la escena pendiente de GameManager
#   5. Muestra barra de progreso
#   6. Al terminar → cambia a la escena pendiente
# ============================================================
extends Control


# ═══════════════════════════════════════════════════════════════
# CONSTANTES
# ═══════════════════════════════════════════════════════════════

## Tiempo mínimo que se muestra la pantalla de carga.
const MIN_DISPLAY_TIME: float = 1.5

## Tips aleatorios.
const TIPS: Array[String] = [
	"tip: press E to interact with characters",
	"tip: gifts increase affection with NPCs",
	"tip: each character has different preferences",
	"tip: hold shift to run",
	"tip: time advances while you explore",
	"tip: your dialogue choices matter",
	"tip: save often to keep your progress",
	"tip: try different conversation options",
]


# ═══════════════════════════════════════════════════════════════
# REFERENCIAS
# ═══════════════════════════════════════════════════════════════

@onready var progress_bar: ProgressBar = $CenterBox/ProgressBar
@onready var tip_label: Label = $TipLabel
@onready var loading_label: Label = $CenterBox/LoadingLabel


# ═══════════════════════════════════════════════════════════════
# ESTADO
# ═══════════════════════════════════════════════════════════════

## Ruta de la escena a cargar (obtenida de GameManager).
var _target_scene: String = ""

## Si la carga está en progreso.
var _is_loading: bool = false

## Tiempo transcurrido.
var _elapsed_time: float = 0.0

## Si ya terminó (evitar llamar _finish dos veces).
var _finished: bool = false


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	# Obtener la escena destino de GameManager
	_target_scene = GameManager.get_pending_scene()

	if _target_scene == "":
		push_warning("[LoadingScreen] No hay escena pendiente, usando game_hub")
		_target_scene = Constants.SCENE_GAME_HUB

	# Configurar visual
	tip_label.text = TIPS[randi() % TIPS.size()]
	progress_bar.value = 0
	_is_loading = true
	_elapsed_time = 0.0
	_finished = false

	print("[LoadingScreen] ✅ Cargando hacia: ", _target_scene)


func _process(delta: float) -> void:
	if not _is_loading or _finished:
		return

	_elapsed_time += delta

	# Actualizar barra de progreso
	var progress = (_elapsed_time / MIN_DISPLAY_TIME) * 100.0
	progress_bar.value = minf(progress, 100.0)

	# Animar puntos suspensivos
	var dots = ".".repeat(int(_elapsed_time * 2) % 4)
	loading_label.text = "loading" + dots

	# Cuando llega al tiempo mínimo
	if _elapsed_time >= MIN_DISPLAY_TIME:
		_finish_loading()


# ═══════════════════════════════════════════════════════════════
# CARGA
# ═══════════════════════════════════════════════════════════════

func _finish_loading() -> void:
	if _finished:
		return

	_finished = true
	_is_loading = false
	progress_bar.value = 100
	loading_label.text = "loading..."

	print("[LoadingScreen] Carga completa, transicionando...")

	# Pequeña pausa visual antes de transicionar
	await get_tree().create_timer(0.3).timeout

	# Ir a la escena destino
	GameManager.change_scene_to_path(_target_scene)
