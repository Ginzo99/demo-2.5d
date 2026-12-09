class_name BattleMove
extends Resource
## Ataque de un objeto-criatura del combate por turnos (parodia de Pokémon).

enum Effect { NONE, LOWER_ATTACK, LOWER_DEFENSE, RAISE_ATTACK }
## Animación del ataque en la pantalla de combate.
enum Fx { GENERIC, SQRT, DIGITS, ERROR, CRUMBS, BITE, SAUCE }

## Clave de traducción del nombre (docs/textos.csv).
@export var name_key: String = ""
@export_range(0, 150) var power: int = 40
@export_range(1, 100) var accuracy: int = 100
## Usos máximos del ataque en un combate.
@export_range(1, 40) var pp: int = 20
## Clave de traducción de lo que hace (para el menú de combate).
@export var description_key: String = ""
@export_group("Presentación")
@export var fx: Fx = Fx.GENERIC
## Clave de traducción de la etiqueta (MATES, COMIDA...) y su color.
@export var tag_key: String = ""
@export var tag_color: Color = Color("6c8fb8")
@export_group("Efecto secundario")
@export var effect: Effect = Effect.NONE
@export_range(0, 100) var effect_chance: int = 100


func get_display_name() -> String:
	return tr(name_key)
