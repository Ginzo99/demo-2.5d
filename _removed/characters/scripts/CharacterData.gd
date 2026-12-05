class_name CharacterData
extends Resource
## Ficha de un personaje para el menú «Personajes» (res://assets/characters/*.tres).

enum Category { MAIN, SECONDARY }

@export var id: String = ""
@export var display_name: String = ""
## «Protagonista», «Mejor amigo», «Madre»...
@export var role: String = ""
@export var category: Category = Category.MAIN
## Retrato (400×488 recomendado). Se muestra a la izquierda de la ficha.
@export var portrait: Texture2D
@export_multiline var description: String = ""
## Conocido desde el principio (el protagonista).
@export var known_by_default: bool = false
## Orden dentro de su categoría.
@export var order: int = 0
