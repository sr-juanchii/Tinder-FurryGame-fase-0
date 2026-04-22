# ============================================================
# stats_component.gd
# Gestiona estadísticas numéricas (energy, patience, mood).
#
# RESPONSABILIDAD ÚNICA:
#   Almacenar y modificar valores 0-100.
#   No decide qué hacer con los valores.
#
# SE IMPLEMENTA EN: FASE 4
# ============================================================
extends Node
class_name StatsComponent


# ═══════════════════════════════════════════════════════════════
# SEÑALES
# ═══════════════════════════════════════════════════════════════

signal stat_changed(stat_name: String, old_value: float, new_value: float)
signal stat_depleted(stat_name: String)
signal stat_maxed(stat_name: String)


# ═══════════════════════════════════════════════════════════════
# CONFIGURACIÓN
# ═══════════════════════════════════════════════════════════════

@export_group("Initial Values")
@export_range(0, 100) var initial_energy: float = 100.0
@export_range(0, 100) var initial_patience: float = 100.0
@export_range(0, 100) var initial_mood: float = 70.0

@export_group("Limits")
@export var min_value: float = 0.0
@export var max_value: float = 100.0


# ═══════════════════════════════════════════════════════════════
# ESTADO
# ═══════════════════════════════════════════════════════════════

var _stats: Dictionary = {}


# ═══════════════════════════════════════════════════════════════
# CICLO DE VIDA
# ═══════════════════════════════════════════════════════════════

func _ready() -> void:
	_stats = {
		"energy": initial_energy,
		"patience": initial_patience,
		"mood": initial_mood
	}


# ═══════════════════════════════════════════════════════════════
# API PÚBLICA
# ═══════════════════════════════════════════════════════════════

func get_stat(stat_name: String) -> float:
	return _stats.get(stat_name, 0.0)


func set_stat(stat_name: String, value: float) -> void:
	if not _stats.has(stat_name):
		push_warning("[StatsComponent] Stat desconocido: " + stat_name)
		return

	var old_value = _stats[stat_name]
	_stats[stat_name] = clampf(value, min_value, max_value)

	if old_value != _stats[stat_name]:
		stat_changed.emit(stat_name, old_value, _stats[stat_name])

		if _stats[stat_name] <= min_value:
			stat_depleted.emit(stat_name)
		elif _stats[stat_name] >= max_value:
			stat_maxed.emit(stat_name)


func modify_stat(stat_name: String, amount: float) -> void:
	if not _stats.has(stat_name):
		push_warning("[StatsComponent] Stat desconocido: " + stat_name)
		return
	set_stat(stat_name, _stats[stat_name] + amount)


func get_stat_percentage(stat_name: String) -> float:
	var value = get_stat(stat_name)
	return value / max_value


func get_all_stats() -> Dictionary:
	return _stats.duplicate()


func reset_all() -> void:
	set_stat("energy", initial_energy)
	set_stat("patience", initial_patience)
	set_stat("mood", initial_mood)


# ═══════════════════════════════════════════════════════════════
# SERIALIZACIÓN
# ═══════════════════════════════════════════════════════════════

func get_save_data() -> Dictionary:
	return _stats.duplicate()


func load_save_data(data: Dictionary) -> void:
	for key in data:
		if _stats.has(key):
			_stats[key] = clampf(data[key], min_value, max_value)
