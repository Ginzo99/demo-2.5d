extends Node
## Inventario global (autoload «Inventory»). Guarda ids de ItemData del catálogo.
## - Objetos normales: con cantidad; se pueden tirar.
## - Coleccionables: un álbum de `total_collectibles` huecos; nunca se pueden eliminar.
## SaveManager persiste get_state()/set_state(); reset_state() lo vacía al empezar partida.

signal item_added(item: ItemData)
signal item_removed(item: ItemData)
signal changed

const DATABASE_PATH: String = "res://assets/items/item_database.tres"

var database: ItemDatabase

## id → cantidad (solo objetos normales).
var _items: Dictionary = {}
## ids de coleccionables conseguidos, en orden de obtención.
var _collectibles: PackedStringArray = PackedStringArray()


func _ready() -> void:
	database = load(DATABASE_PATH) as ItemDatabase
	if database == null:
		push_error("Inventory: no se pudo cargar el catálogo '%s'." % DATABASE_PATH)
		database = ItemDatabase.new()


func get_item_data(item_id: String) -> ItemData:
	return database.get_item(item_id)


## Añade un objeto. Devuelve false si no existe o si el coleccionable ya estaba.
func add_item(item_id: String, amount: int = 1) -> bool:
	var item: ItemData = get_item_data(item_id)
	if item == null:
		push_warning("Inventory: el objeto '%s' no está en el catálogo." % item_id)
		return false
	if item.is_collectible():
		if _collectibles.has(item_id):
			return false
		_collectibles.append(item_id)
	else:
		_items[item_id] = int(_items.get(item_id, 0)) + maxi(amount, 1)
	item_added.emit(item)
	changed.emit()
	return true


## Quita un objeto normal. Los coleccionables no se pueden quitar (devuelve false).
func remove_item(item_id: String, amount: int = 1) -> bool:
	var item: ItemData = get_item_data(item_id)
	if item == null or item.is_collectible() or not _items.has(item_id):
		return false
	var left: int = int(_items[item_id]) - maxi(amount, 1)
	if left > 0:
		_items[item_id] = left
	else:
		_items.erase(item_id)
	item_removed.emit(item)
	changed.emit()
	return true


func can_remove(item_id: String) -> bool:
	var item: ItemData = get_item_data(item_id)
	return item != null and item.is_droppable() and _items.has(item_id)


func has_item(item_id: String) -> bool:
	return _items.has(item_id) or _collectibles.has(item_id)


func get_amount(item_id: String) -> int:
	if _collectibles.has(item_id):
		return 1
	return int(_items.get(item_id, 0))


## Objetos normales que se llevan encima (orden de obtención).
func get_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for item_id: String in _items.keys():
		var item: ItemData = get_item_data(item_id)
		if item != null:
			out.append(item)
	return out


func has_collectible_number(number: int) -> bool:
	var item: ItemData = database.get_collectible_by_number(number)
	return item != null and _collectibles.has(item.id)


func get_collectible_count() -> int:
	return _collectibles.size()


func get_total_collectibles() -> int:
	return database.total_collectibles


func clear() -> void:
	_items.clear()
	_collectibles.clear()
	changed.emit()


# ------------------------------------------------------------------ Guardado

func get_state() -> Dictionary:
	return {"items": _items.duplicate(), "collectibles": Array(_collectibles)}


func set_state(state: Dictionary) -> void:
	_items.clear()
	_collectibles.clear()
	var items: Variant = state.get("items", {})
	if items is Dictionary:
		for key: Variant in (items as Dictionary).keys():
			var amount: Variant = (items as Dictionary)[key]
			if get_item_data(str(key)) != null and (amount is int or amount is float) and int(amount) > 0:
				_items[str(key)] = int(amount)
	var collected: Variant = state.get("collectibles", [])
	if collected is Array:
		for value: Variant in collected as Array:
			var item_id: String = str(value)
			var item: ItemData = get_item_data(item_id)
			if item != null and item.is_collectible() and not _collectibles.has(item_id):
				_collectibles.append(item_id)
	changed.emit()
