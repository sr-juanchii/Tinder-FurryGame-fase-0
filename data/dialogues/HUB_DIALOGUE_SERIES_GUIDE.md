# Hub Dialogue Series Guide

Guía práctica para definir y escalar series de diálogos de NPC en el hub.

## 1) Estructura mínima por NPC

Cada NPC debe tener su carpeta:

- `res://data/dialogues/<npc_id>/greeting.json`
- `res://data/dialogues/<npc_id>/daily_smalltalk.json`

Ejemplo real:

- `res://data/dialogues/gwendoline/greeting.json`
- `res://data/dialogues/gwendoline/daily_smalltalk.json`

## 2) Registrar la serie en el NPC del Hub

En `game_hub.tscn`, cada instancia de NPC debe definir:

- `dialogue_series = PackedStringArray("greeting", "daily_smalltalk")`

El orden importa: el NPC avanza de izquierda a derecha.

## 3) Convención de archivos

Si un NPC tiene en su serie `"trust_build_01"`, el archivo esperado es:

- `res://data/dialogues/<npc_id>/trust_build_01.json`

Regla general:

- `dialogue_id` -> `<dialogue_id>.json`

## 4) Convención de `sequence_id`

Usar:

- `<dialogue_id>_<npc_id>`

Ejemplo:

- `daily_smalltalk_gwendoline`

## 5) Esqueleto JSON recomendado

```json
{
	"sequence_id": "daily_smalltalk_gwendoline",
	"character_id": "gwendoline",
	"lines": [
		{
			"speaker": "Gwendoline",
			"text": "Linea inicial."
		},
		{
			"speaker": "you",
			"text": "Respuesta del jugador.",
			"choices": [
				{
					"id": "opt_a",
					"text": "Opcion A",
					"next_line": 2,
					"consequences": [
						{"type": "notification", "level": "success", "message": "Feedback A"}
					]
				},
				{
					"id": "opt_b",
					"text": "Opcion B",
					"next_line": 3,
					"consequences": [
						{"type": "notification", "level": "info", "message": "Feedback B"}
					]
				}
			]
		},
		{
			"speaker": "Gwendoline",
			"text": "Cierre A",
			"next_line": "end"
		},
		{
			"speaker": "Gwendoline",
			"text": "Cierre B",
			"next_line": "end"
		}
	]
}
```

## 6) Serie base recomendada (MVP)

Para cada NPC del hub:

1. `greeting`
2. `daily_smalltalk`
3. `bond_01`
4. `bond_02`
5. `pre_date_invite`
6. `date_invite`
7. `post_date_success`
8. `post_date_neutral`
9. `post_date_failure`

## 7) Criterio de desbloqueo (sugerido)

- `greeting`: primera charla.
- `daily_smalltalk`: estado diario por defecto.
- `bond_01`/`bond_02`: al alcanzar umbrales de afecto.
- `pre_date_invite`: cuando el mood/afecto lo permita.
- `date_invite`: decisión explícita del jugador.
- `post_date_*`: resultado de cita.

## 8) Checklist por NPC

- [ ] Carpeta del NPC creada.
- [ ] Archivos de cada `dialogue_id` creados.
- [ ] `sequence_id` consistente con `<dialogue_id>_<npc_id>`.
- [ ] `dialogue_series` actualizado en `game_hub.tscn`.
- [ ] Prueba en juego: interactuar varias veces y verificar avance de serie.

## 9) Notas de runtime actuales

- Si falta un archivo, `DialogueManager` cae en fallback seguro.
- `GameHub` valida en `_ready` que existan los archivos de la serie y muestra warnings si falta alguno.
- `npc_base.gd` avanza automáticamente al siguiente `dialogue_id` cuando termina una conversación.
