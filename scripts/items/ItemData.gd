class_name ItemData
extends Resource
## Definición de un objeto del inventario (un .tres por objeto en res://assets/items/).
## ITEM: objeto normal (se puede tirar). COLLECTIBLE: coleccionable numerado (nunca se pierde).

enum Category { ITEM, COLLECTIBLE }

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var category: Category = Category.ITEM
## Nº del coleccionable (1..total). Solo para COLLECTIBLE.
@export_range(0, 99) var number: int = 0
## Icono del inventario (128×128, fondo transparente).
@export var icon: Texture2D
## Imagen en primera persona sosteniendo el objeto (816×456).
@export var pov_image: Texture2D
## false: no se puede tirar desde el inventario (objetos de historia). Los coleccionables nunca.
@export var can_drop: bool = true

@export_group("Diálogo")
## Hablante por defecto de las líneas ("Hablante::Texto" lo cambia).
@export var speaker: String = "Evan"
## Al cogerlo por primera vez.
@export var pickup_lines: PackedStringArray = PackedStringArray()
## Al volver a verlo desde el inventario (vacío = pickup_lines).
@export var view_lines: PackedStringArray = PackedStringArray()


func is_collectible() -> bool:
	return category == Category.COLLECTIBLE


func is_droppable() -> bool:
	return can_drop and not is_collectible()


func get_view_lines() -> PackedStringArray:
	return view_lines if not view_lines.is_empty() else pickup_lines
