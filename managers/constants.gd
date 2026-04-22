# ============================================================
# constants.gd
# Constantes globales del proyecto.
# Responsabilidad ÚNICA: Centralizar valores constantes.
# NO contiene lógica. Solo definiciones.
# Se usa desde cualquier script como: Constants.SCREEN_WIDTH
# ============================================================
extends Node
class_name Constants

# ═══════════════════════════════════════════════════════
# PANTALLA
# ═══════════════════════════════════════════════════════
const SCREEN_WIDTH: int = 1920
const SCREEN_HEIGHT: int = 1080

# ═══════════════════════════════════════════════════════
# RUTAS DE ESCENAS
# ═══════════════════════════════════════════════════════
const SCENE_MAIN_MENU: String = "res://scenes/ui/menus/main_menu.tscn"
const SCENE_GAME_HUB: String = "res://scenes/levels/hub/game_hub.tscn"
const SCENE_APARTMENT: String = "res://scenes/levels/apartment/apartment.tscn"
const SCENE_APARTMENT_INSIDE: String = "res://scenes/levels/apartment/apartment_inside.tscn"
const SCENE_LOADING: String = "res://scenes/transitions/loading_screen.tscn"

# ═══════════════════════════════════════════════════════
# RUTAS DE DATOS
# ═══════════════════════════════════════════════════════
const DATA_DIALOGUES_PATH: String = "res://data/dialogues/"
const DATA_ITEMS_PATH: String = "res://data/items/items_database.json"
const DATA_ACHIEVEMENTS_PATH: String = "res://data/achievements/achievements.json"
const DATA_CHARACTERS_PATH: String = "res://data/characters/characters_database.json"

# ═══════════════════════════════════════════════════════
# RUTAS DE AUDIO
# ═══════════════════════════════════════════════════════
const AUDIO_MUSIC_PATH: String = "res://assets/audio/music/"
const AUDIO_SFX_PATH: String = "res://assets/audio/sfx/"
const AUDIO_VOICE_PATH: String = "res://assets/audio/voice/"

# ═══════════════════════════════════════════════════════
# GUARDADO
# ═══════════════════════════════════════════════════════
const SAVE_DIRECTORY: String = "user://saves/"
const SAVE_EXTENSION: String = ".sav"
const CONFIG_PATH: String = "user://settings.cfg"
const MAX_SAVE_SLOTS: int = 3
const AUTOSAVE_INTERVAL_SECONDS: float = 300.0
const SAVE_VERSION: String = "1.0.0"

# ═══════════════════════════════════════════════════════
# GAMEPLAY - MOVIMIENTO
# ═══════════════════════════════════════════════════════
const DEFAULT_SPEED: float = 200.0
const DEFAULT_ACCELERATION: float = 800.0
const DEFAULT_FRICTION: float = 1000.0
const DEFAULT_JUMP_FORCE: float = -400.0
const DEFAULT_GRAVITY: float = 980.0

# ═══════════════════════════════════════════════════════
# GAMEPLAY - INTERACCIÓN
# ═══════════════════════════════════════════════════════
const INTERACTION_RANGE: float = 50.0

# ═══════════════════════════════════════════════════════
# GAMEPLAY - TIEMPO
# ═══════════════════════════════════════════════════════
const TIME_SCALE: float = 1.0
const MINUTES_PER_HOUR: int = 60
const HOURS_PER_DAY: int = 24
const DAYS_PER_MONTH: int = 30
const MONTHS_PER_YEAR: int = 12
const START_HOUR: int = 8
const START_DAY: int = 1
const START_MONTH: int = 1
const START_YEAR: int = 1

# ═══════════════════════════════════════════════════════
# GAMEPLAY - CITAS
# ═══════════════════════════════════════════════════════
const MIN_MOOD_FOR_SUCCESS: int = 60
const MIN_MOOD_FOR_CLIMAX: int = 80
const MIN_SCORE_FOR_SUCCESS: int = 50
const MAX_SCORE_FOR_FAILURE: int = -50
const BASE_DATE_DURATION_MINUTES: int = 120

# ═══════════════════════════════════════════════════════
# GAMEPLAY - AFECTO
# ═══════════════════════════════════════════════════════
const AFFECTION_STRANGER: int = 0
const AFFECTION_ACQUAINTANCE: int = 20
const AFFECTION_FRIEND: int = 50
const AFFECTION_CLOSE_FRIEND: int = 100
const AFFECTION_INTERESTED: int = 180
const AFFECTION_AFFECTIONATE: int = 300
const AFFECTION_LOVER: int = 500
const AFFECTION_TRUE_LOVE: int = 800
const AFFECTION_BROKEN: int = -100

# ═══════════════════════════════════════════════════════
# UI
# ═══════════════════════════════════════════════════════
const NOTIFICATION_DURATION_DEFAULT: float = 3.0
const NOTIFICATION_DURATION_SHORT: float = 2.0
const NOTIFICATION_DURATION_LONG: float = 5.0
const TYPEWRITER_SPEED: float = 0.03

# ═══════════════════════════════════════════════════════
# AUDIO
# ═══════════════════════════════════════════════════════
const SFX_POOL_SIZE: int = 10
const AUDIO_FADE_DURATION: float = 1.0
const DEFAULT_MUSIC_VOLUME: float = 0.8
const DEFAULT_SFX_VOLUME: float = 1.0
const DEFAULT_VOICE_VOLUME: float = 1.0

# ═══════════════════════════════════════════════════════
# INVENTARIO
# ═══════════════════════════════════════════════════════
const DEFAULT_MAX_INVENTORY_SLOTS: int = 20
const DEFAULT_MAX_STACK: int = 10

# ═══════════════════════════════════════════════════════
# CAPAS DE COLISIÓN (bitmask Godot; los nombres están en Project Settings)
# ═══════════════════════════════════════════════════════
const COLLISION_LAYER_ENVIRONMENT: int = 1
const COLLISION_LAYER_PLAYER: int = 2
const COLLISION_LAYER_NPCS: int = 4
const COLLISION_LAYER_INTERACTION: int = 8
const COLLISION_LAYER_ITEMS: int = 16
const COLLISION_LAYER_TRIGGERS: int = 32
