class_name BattleCreature
extends Resource
## Datos de un «Pokémon» hecho de objeto cotidiano. Es lo que PostExamSequence entrega al sistema de
## combate al emitir `start_bully_battle`: el combate solo debe leer estos campos.

## Clave de traducción del nombre (docs/textos.csv).
@export var name_key: String = ""
@export var description_key: String = ""
## Quién lo invoca (nombre propio, sin traducir).
@export var trainer: String = ""
@export_group("Estadísticas")
@export_range(1, 99) var level: int = 5
@export var max_hp: int = 40
@export var attack: int = 10
@export var defense: int = 10
@export var speed: int = 10
@export_group("Combate")
@export var moves: Array[BattleMove] = []
## Imagen para la pantalla de combate (opcional).
@export var sprite: Texture2D
## Sonido al invocarlo (opcional).
@export var summon_sfx: AudioStream


func get_display_name() -> String:
	return tr(name_key)


## Nombre del ataque `index` (vacío si no existe).
func get_move_name(index: int) -> String:
	return moves[index].get_display_name() if index >= 0 and index < moves.size() and moves[index] != null else ""
