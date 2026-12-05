extends Node
## Personajes conocidos (autoload «CharacterBook»). Las fichas son los .tres de `CHARACTERS_DIR`.
## meet(id) lo añade al menú «Personajes» del inventario y muestra un aviso la primera vez.
## SaveManager persiste get_state()/set_state(); clear() al empezar partida.

signal character_met(character: CharacterData)
signal changed

const CHARACTERS_DIR: String = "res://assets/characters/"

var _all: Array[CharacterData] = []
var _known: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_load_all()
	clear()


func _load_all() -> void:
	for file: String in ResourceLoader.list_directory(CHARACTERS_DIR):
		if not file.ends_with(".tres"):
			continue
		var data: CharacterData = load(CHARACTERS_DIR + file) as CharacterData
		if data != null and not data.id.is_empty():
			_all.append(data)
	_all.sort_custom(func(a: CharacterData, b: CharacterData) -> bool:
		if a.category != b.category:
			return a.category < b.category
		return a.order < b.order)


func get_character(character_id: String) -> CharacterData:
	for c: CharacterData in _all:
		if c.id == character_id:
			return c
	return null


## Todos (principales primero), conocidos o no.
func get_all() -> Array[CharacterData]:
	return _all


func is_known(character_id: String) -> bool:
	return _known.has(character_id)


func get_known_count() -> int:
	return _known.size()


## Marca un personaje como conocido. Devuelve true si es la primera vez.
func meet(character_id: String, notify: bool = true) -> bool:
	var data: CharacterData = get_character(character_id)
	if data == null:
		if not character_id.is_empty():
			push_warning("CharacterBook: no existe el personaje '%s'." % character_id)
		return false
	if _known.has(character_id):
		return false
	_known.append(character_id)
	character_met.emit(data)
	changed.emit()
	if notify:
		InventoryUI.notify_character(data)
	return true


func clear() -> void:
	_known.clear()
	for c: CharacterData in _all:
		if c.known_by_default:
			_known.append(c.id)
	changed.emit()


func get_state() -> Array:
	return Array(_known)


func set_state(state: Variant) -> void:
	clear()
	if state is Array:
		for value: Variant in state as Array:
			var character_id: String = str(value)
			if get_character(character_id) != null and not _known.has(character_id):
				_known.append(character_id)
	changed.emit()
