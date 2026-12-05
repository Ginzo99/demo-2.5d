class_name ItemDatabase
extends Resource
## Catálogo de todos los objetos del juego (res://assets/items/item_database.tres).

@export var items: Array[ItemData] = []
## Coleccionables que existen en el juego completo (huecos del álbum).
@export_range(1, 99) var total_collectibles: int = 30


func get_item(item_id: String) -> ItemData:
	for item: ItemData in items:
		if item != null and item.id == item_id:
			return item
	return null


## Coleccionable con ese número, o null si aún no existe en el catálogo.
func get_collectible_by_number(number: int) -> ItemData:
	for item: ItemData in items:
		if item != null and item.is_collectible() and item.number == number:
			return item
	return null
