# ============================================================
# dialogue_manager.gd
# Controla flujo de diálogos ramificados desde JSON.
# Responsabilidad ÚNICA: Cargar, avanzar y gestionar diálogos.
# NO renderiza UI. Solo controla el flujo de datos.
# Se implementa en: FASE 6
# ============================================================
extends Node

const DEFAULT_DIALOGUE_ID: String = "greeting"
const DIALOGUE_FILE_TEMPLATE: String = "%s.json"


var _active_dialogue: Dictionary = {}
var _active_npc_id: String = ""
var _active_npc_name: String = ""
var _active_dialogue_id: String = DEFAULT_DIALOGUE_ID
var _line_index: int = -1
var _pending_choices: Array = []
var _is_waiting_for_choice: bool = false

var _character_names: Dictionary = {}
var _dialogue_cache: Dictionary = {}


func _ready() -> void:
	_load_character_names()

	EventBus.npc_interaction_started.connect(_on_npc_interaction_started)

	print("[DialogueManager] ✅ Manager inicializado")


func _on_npc_interaction_started(npc_id: String) -> void:
	start_dialogue_for_npc(npc_id, "", DEFAULT_DIALOGUE_ID)


func start_dialogue_for_npc(
	npc_id: String,
	display_name: String = "",
	dialogue_id: String = DEFAULT_DIALOGUE_ID
) -> void:
	if npc_id.strip_edges() == "":
		push_warning("[DialogueManager] npc_id vacío, no se puede iniciar diálogo")
		return

	if is_dialogue_active() or not GameManager.is_state(GameManager.GameState.PLAYING):
		return

	var safe_dialogue_id := dialogue_id.strip_edges().to_lower()
	if safe_dialogue_id == "":
		safe_dialogue_id = DEFAULT_DIALOGUE_ID

	var dialogue_data := _load_dialogue_data(npc_id, display_name, safe_dialogue_id)
	if dialogue_data.is_empty():
		push_warning("[DialogueManager] No hay diálogo disponible para: " + npc_id)
		return

	_active_dialogue = dialogue_data
	_active_npc_id = npc_id
	_active_npc_name = display_name if display_name != "" else _resolve_npc_name(npc_id)
	_active_dialogue_id = safe_dialogue_id
	_line_index = 0
	_pending_choices.clear()
	_is_waiting_for_choice = false

	if not GameManager.change_state(GameManager.GameState.DIALOGUE):
		_clear_dialogue_state()
		return

	EventBus.dialogue_started.emit(_get_sequence_id())
	_show_current_line()


func is_dialogue_active() -> bool:
	return not _active_dialogue.is_empty()


func advance_dialogue() -> void:
	if not is_dialogue_active() or _is_waiting_for_choice:
		return

	var lines: Array = _get_lines()
	if _line_index < 0 or _line_index >= lines.size():
		end_dialogue()
		return

	var current_line: Dictionary = lines[_line_index]
	var next_line_value = current_line.get("next_line", _line_index + 1)

	if typeof(next_line_value) == TYPE_STRING and str(next_line_value).to_lower() == "end":
		end_dialogue()
		return

	var next_line_index: int = int(next_line_value)
	if next_line_index < 0 or next_line_index >= lines.size():
		end_dialogue()
		return

	_line_index = next_line_index
	_show_current_line()


func make_choice(choice_id: String) -> void:
	if not is_dialogue_active() or not _is_waiting_for_choice:
		return

	var selected_choice: Dictionary = {}
	for choice in _pending_choices:
		if str(choice.get("id", "")) == choice_id:
			selected_choice = choice
			break

	if selected_choice.is_empty():
		push_warning("[DialogueManager] Choice no encontrada: " + choice_id)
		return

	var consequences: Array = selected_choice.get("consequences", [])
	_apply_consequences(consequences)
	EventBus.dialogue_choice_made.emit(choice_id, consequences)

	_pending_choices.clear()
	_is_waiting_for_choice = false
	EventBus.dialogue_choices_available.emit([])

	if bool(selected_choice.get("end_dialogue", false)):
		end_dialogue()
		return

	var next_line_value = selected_choice.get("next_line", _line_index + 1)
	if typeof(next_line_value) == TYPE_STRING and str(next_line_value).to_lower() == "end":
		end_dialogue()
		return

	var next_line_index: int = int(next_line_value)
	var lines: Array = _get_lines()
	if next_line_index < 0 or next_line_index >= lines.size():
		end_dialogue()
		return

	_line_index = next_line_index
	_show_current_line()


func end_dialogue() -> void:
	if not is_dialogue_active():
		return

	var sequence_id := _get_sequence_id()
	var npc_id := _active_npc_id

	_clear_dialogue_state()

	if GameManager.is_state(GameManager.GameState.DIALOGUE):
		GameManager.change_state(GameManager.GameState.PLAYING)

	EventBus.dialogue_choices_available.emit([])
	EventBus.dialogue_ended.emit(sequence_id)

	if npc_id != "":
		EventBus.npc_interaction_ended.emit(npc_id)


func _show_current_line() -> void:
	var lines: Array = _get_lines()
	if _line_index < 0 or _line_index >= lines.size():
		end_dialogue()
		return

	var line: Dictionary = lines[_line_index]
	var speaker := str(line.get("speaker", _active_npc_name)).strip_edges()
	var text := str(line.get("text", "...")).strip_edges()

	if speaker == "":
		speaker = _active_npc_name
	if text == "":
		text = "..."

	EventBus.dialogue_line_shown.emit(speaker, text)

	var raw_choices = line.get("choices", [])
	if raw_choices is Array and not raw_choices.is_empty():
		_pending_choices = _normalize_choices(raw_choices)
		_is_waiting_for_choice = not _pending_choices.is_empty()
		EventBus.dialogue_choices_available.emit(_pending_choices)
	else:
		_pending_choices.clear()
		_is_waiting_for_choice = false
		EventBus.dialogue_choices_available.emit([])


func _normalize_choices(raw_choices: Array) -> Array:
	var normalized: Array = []

	for i in range(raw_choices.size()):
		var raw_choice = raw_choices[i]
		if raw_choice is Dictionary:
			var choice: Dictionary = raw_choice.duplicate(true)
			if not choice.has("id"):
				choice["id"] = "choice_%d" % i
			if not choice.has("text"):
				choice["text"] = "..."
			if not choice.has("next_line"):
				choice["next_line"] = _line_index + 1
			if not choice.has("consequences"):
				choice["consequences"] = []
			normalized.append(choice)

	return normalized


func _apply_consequences(consequences: Array) -> void:
	for consequence in consequences:
		if not (consequence is Dictionary):
			continue

		var kind := str(consequence.get("type", "")).to_lower()
		match kind:
			"notification", "notify":
				var message := str(consequence.get("message", "")).strip_edges()
				if message != "":
					var level := str(consequence.get("level", "info")).to_lower()
					EventBus.notification_show.emit(message, level)
			_:
				pass


func _load_dialogue_data(npc_id: String, display_name: String, dialogue_id: String) -> Dictionary:
	var dialogue_path := _build_dialogue_path(npc_id, dialogue_id)
	var cached_dialogue := _get_dialogue_from_cache(dialogue_path)

	if cached_dialogue.is_empty():
		return _build_fallback_dialogue(npc_id, display_name, dialogue_id)

	var dialogue: Dictionary = cached_dialogue.duplicate(true)
	dialogue["sequence_id"] = str(dialogue.get("sequence_id", "%s_%s" % [dialogue_id, npc_id]))
	dialogue["character_id"] = str(dialogue.get("character_id", npc_id))

	var lines = dialogue.get("lines", [])
	if lines is Array and not lines.is_empty():
		return dialogue

	var fallback := _build_fallback_dialogue(npc_id, display_name, dialogue_id)
	fallback["sequence_id"] = dialogue["sequence_id"]
	fallback["character_id"] = dialogue["character_id"]
	return fallback


func _build_fallback_dialogue(npc_id: String, display_name: String, dialogue_id: String) -> Dictionary:
	var npc_name := display_name if display_name != "" else _resolve_npc_name(npc_id)

	return {
		"sequence_id": "%s_%s" % [dialogue_id, npc_id],
		"character_id": npc_id,
		"lines": [
			{
				"speaker": npc_name,
				"text": "Hey, nice to see you around."
			},
			{
				"speaker": "you",
				"text": "How is your day going?",
				"choices": [
					{
						"id": "kind",
						"text": "You look great today.",
						"next_line": 2,
						"consequences": [
							{"type": "notification", "level": "success", "message": "%s liked that." % npc_name}
						]
					},
					{
						"id": "neutral",
						"text": "Just checking in.",
						"next_line": 3,
						"consequences": [
							{"type": "notification", "level": "info", "message": "%s nods politely." % npc_name}
						]
					}
				]
			},
			{
				"speaker": npc_name,
				"text": "Thanks. You just made my day.",
				"next_line": "end"
			},
			{
				"speaker": npc_name,
				"text": "Good to hear. See you around.",
				"next_line": "end"
			}
		]
	}


func _build_dialogue_path(npc_id: String, dialogue_id: String) -> String:
	var safe_id := dialogue_id.strip_edges().to_lower()
	if safe_id == "":
		safe_id = DEFAULT_DIALOGUE_ID

	var file_name := DIALOGUE_FILE_TEMPLATE % safe_id
	return "%s%s/%s" % [Constants.DATA_DIALOGUES_PATH, npc_id, file_name]


func _get_dialogue_from_cache(dialogue_path: String) -> Dictionary:
	if dialogue_path == "":
		return {}

	if _dialogue_cache.has(dialogue_path):
		var cached: Variant = _dialogue_cache[dialogue_path]
		if cached is Dictionary:
			return (cached as Dictionary).duplicate(true)

	if not FileAccess.file_exists(dialogue_path):
		return {}

	var file := FileAccess.open(dialogue_path, FileAccess.READ)
	if file == null:
		push_warning("[DialogueManager] No se pudo abrir: " + dialogue_path)
		return {}

	var parsed = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_warning("[DialogueManager] JSON inválido en: " + dialogue_path)
		return {}

	var loaded: Dictionary = (parsed as Dictionary).duplicate(true)
	_dialogue_cache[dialogue_path] = loaded
	return loaded.duplicate(true)


func _load_character_names() -> void:
	_character_names.clear()

	if not FileAccess.file_exists(Constants.DATA_CHARACTERS_PATH):
		return

	var file := FileAccess.open(Constants.DATA_CHARACTERS_PATH, FileAccess.READ)
	if file == null:
		return

	var parsed = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return

	var characters = parsed.get("characters", [])
	if not (characters is Array):
		return

	for entry in characters:
		if not (entry is Dictionary):
			continue

		var char_id := str(entry.get("id", "")).strip_edges()
		var char_name := str(entry.get("name", "")).strip_edges()
		if char_id != "" and char_name != "":
			_character_names[char_id] = char_name


func _resolve_npc_name(npc_id: String) -> String:
	if _character_names.has(npc_id):
		return str(_character_names[npc_id])
	return npc_id.replace("_", " ").capitalize()


func _get_lines() -> Array:
	return _active_dialogue.get("lines", [])


func _get_sequence_id() -> String:
	return str(_active_dialogue.get("sequence_id", ""))


func _clear_dialogue_state() -> void:
	_active_dialogue.clear()
	_active_npc_id = ""
	_active_npc_name = ""
	_active_dialogue_id = DEFAULT_DIALOGUE_ID
	_line_index = -1
	_pending_choices.clear()
	_is_waiting_for_choice = false
