# ============================================================
# inventory_component.gd
# Almacena y gestiona items del jugador.
# Responsabilidad ÚNICA: CRUD de items (añadir, quitar, consultar).
# NO decide cuándo usar items. Solo los almacena.
# Se implementa en: FASE 10
# ============================================================
extends Node
class_name InventoryComponent

signal item_added(item_id: String, quantity: int)
signal item_removed(item_id: String, quantity: int)
signal inventory_full()

func _ready() -> void:
	pass # Fase 10
	
