extends Node
## 5 slots manuales + 1 autoguardado en user://saves/ (JSON).
## El Player debe estar en el grupo "player" (Node3D).

signal game_saved(slot: String)
signal game_loaded(slot: String)
signal save_failed(slot: String, message: String)
signal load_failed(slot: String, message: String)
signal slot_deleted(slot: String)
## Una flag de historia ha cambiado (flechas guía, puertas, NPC... reaccionan sin sondear).
signal flag_changed(key: String, value: Variant)

const SAVE_DIR: String = "user://saves/"
const SAVE_VERSION: int = 1
const AUTOSAVE_SLOT: String = "autosave"
const MANUAL_SLOTS: PackedStringArray = ["slot_1", "slot_2", "slot_3", "slot_4", "slot_5"]
## Nombre legible de cada escena guardada (para los menús de guardar/cargar).
const SCENE_NAMES: Dictionary = {
	"bedroom": "SCENE_BEDROOM",
	"bathroom": "SCENE_BATHROOM",
	"hallway": "SCENE_HALLWAY",
	"livingroom": "SCENE_LIVINGROOM",
	"street": "SCENE_STREET",
	"bus": "SCENE_BUS",
	"school_street": "SCENE_SCHOOL_STREET",
	"school": "SCENE_SCHOOL",
	"classroom": "SCENE_CLASSROOM",
	"bakery": "SCENE_BAKERY",
	"chapter1_end": "SCENE_CHAPTER1_END",
}
const PLAYER_GROUP: StringName = &"player"
## Partida guardada tras el final del capítulo (se muestra como «Fin del capítulo 1»).
const CHAPTER_END_FLAG: String = "chapter1_complete"
const CHAPTER_END_SCENE_ID: String = "chapter1_end"
## Flag con el número de vuelta del bucle (por defecto 1).
const LOOP_FLAG: String = "loop_count"

## Estado de historia (flags libres: "puerta_abierta": true, "capitulo": 1...).
var story_flags: Dictionary = {}
## Estado de diálogos por NPC/ID: { "npc_vecino": { "node": "saludo_2", "seen": true } }.
var dialogue_state: Dictionary = {}

var _is_busy: bool = false


func _ready() -> void:
	var err: Error = DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	if err != OK and err != ERR_ALREADY_EXISTS:
		push_error("SaveManager: no se pudo crear '%s' (%s)." % [SAVE_DIR, error_string(err)])


# ------------------------------------------------------------- Historia

func set_flag(key: String, value: Variant) -> void:
	var old: Variant = story_flags.get(key)
	if typeof(old) == typeof(value) and old == value:
		return
	story_flags[key] = value
	flag_changed.emit(key, value)


func get_flag(key: String, fallback: Variant = null) -> Variant:
	return story_flags.get(key, fallback)


## Vuelta del bucle temporal en la que está Evan (1 = el día original, 2 = primera repetición...).
func get_loop_count() -> int:
	return maxi(int(get_flag(LOOP_FLAG, 1)), 1)


func set_loop_count(value: int) -> void:
	set_flag(LOOP_FLAG, maxi(value, 1))


func set_dialogue_state(dialogue_id: String, state: Dictionary) -> void:
	dialogue_state[dialogue_id] = state.duplicate(true)


func get_dialogue_state(dialogue_id: String) -> Dictionary:
	var state: Variant = dialogue_state.get(dialogue_id, {})
	return state if state is Dictionary else {}


## true mientras se guarda o se carga partida (no escribir estado desde la escena saliente).
func is_busy() -> bool:
	return _is_busy


func reset_state() -> void:
	story_flags.clear()
	dialogue_state.clear()
	Inventory.clear()


# ------------------------------------------------------------- Guardar

func autosave() -> bool:
	return save_game(AUTOSAVE_SLOT)


func save_game(slot: String) -> bool:
	if not is_valid_slot(slot):
		return _fail_save(slot, tr("SAVE_ERR_SLOT"))
	if _is_busy:
		return _fail_save(slot, tr("SAVE_ERR_BUSY"))

	var scene: Node = get_tree().current_scene
	if scene == null or scene.scene_file_path.is_empty():
		return _fail_save(slot, tr("SAVE_ERR_NO_SCENE"))

	var player: Node3D = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if player == null:
		return _fail_save(slot, tr("SAVE_ERR_NO_PLAYER") % PLAYER_GROUP)

	var pos: Vector3 = player.global_position
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"scene": scene.scene_file_path,
		"player_position": [pos.x, pos.y, pos.z],
		"player_rotation_y": player.global_rotation.y,
		"story_flags": story_flags.duplicate(true),
		"dialogue_state": dialogue_state.duplicate(true),
		"inventory": Inventory.get_state(),
		"date": Time.get_datetime_string_from_system(false, true),
		"timestamp": Time.get_unix_time_from_system(),
	}

	var final_path: String = _slot_path(slot)
	var tmp_path: String = final_path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return _fail_save(slot, tr("SAVE_ERR_OPEN") % error_string(FileAccess.get_open_error()))
	var written: bool = file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if not written:
		DirAccess.remove_absolute(tmp_path)
		return _fail_save(slot, tr("SAVE_ERR_WRITE"))

	# Escritura atómica: si falla a mitad no se corrompe el guardado anterior.
	var err: Error = DirAccess.rename_absolute(tmp_path, final_path)
	if err != OK:
		DirAccess.remove_absolute(tmp_path)
		return _fail_save(slot, tr("SAVE_ERR_FINISH") % error_string(err))

	game_saved.emit(slot)
	return true


# ------------------------------------------------------------- Cargar

func load_game(slot: String) -> bool:
	if _is_busy:
		return _fail_load(slot, tr("SAVE_ERR_BUSY"))
	var data: Dictionary = read_save_data(slot)
	if data.is_empty():
		return false # read_save_data ya emitió load_failed.

	_is_busy = true
	story_flags = (data["story_flags"] as Dictionary).duplicate(true)
	dialogue_state = (data["dialogue_state"] as Dictionary).duplicate(true)
	var inventory_state: Variant = data.get("inventory", {}) # Opcional: guardados antiguos no lo tienen.
	Inventory.set_state(inventory_state as Dictionary if inventory_state is Dictionary else {})

	await FadeOverlay.fade_out()
	get_tree().paused = false
	var err: Error = get_tree().change_scene_to_file(data["scene"] as String)
	if err != OK:
		_is_busy = false
		FadeOverlay.fade_in()
		return _fail_load(slot, tr("SAVE_ERR_SCENE_CHANGE") % error_string(err))

	await get_tree().scene_changed

	var player: Node3D = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if player != null:
		var p: Array = data["player_position"]
		player.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		player.global_rotation.y = float(data.get("player_rotation_y", 0.0))
	else:
		push_warning("SaveManager: escena cargada sin jugador en el grupo '%s'." % PLAYER_GROUP)

	_is_busy = false
	game_loaded.emit(slot)
	FadeOverlay.fade_in()
	return true


## Lee y valida un guardado. Devuelve {} si falla.
func read_save_data(slot: String) -> Dictionary:
	if not is_valid_slot(slot):
		_fail_load(slot, tr("SAVE_ERR_SLOT"))
		return {}
	var path: String = _slot_path(slot)
	if not FileAccess.file_exists(path):
		_fail_load(slot, tr("SAVE_ERR_EMPTY"))
		return {}

	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		_fail_load(slot, tr("SAVE_ERR_UNREADABLE") % error_string(FileAccess.get_open_error()))
		return {}

	var json: JSON = JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		_fail_load(slot, tr("SAVE_ERR_JSON") % [json.get_error_line(), json.get_error_message()])
		return {}
	if not json.data is Dictionary:
		_fail_load(slot, tr("SAVE_ERR_FORMAT"))
		return {}

	var data: Dictionary = json.data
	var problem: String = _validate(data)
	if not problem.is_empty():
		_fail_load(slot, problem)
		return {}
	return data


# ------------------------------------------------------------- Utilidades UI

func has_save(slot: String) -> bool:
	return is_valid_slot(slot) and FileAccess.file_exists(_slot_path(slot))


## Info resumida para menús: { exists, date, scene, timestamp }.
func get_slot_info(slot: String) -> Dictionary:
	var info: Dictionary = {"exists": false, "date": "", "scene": "", "timestamp": 0.0}
	var data: Dictionary = _read_quiet(slot)
	if data.is_empty():
		return info
	info["exists"] = true
	info["date"] = data["date"]
	info["scene"] = (data["scene"] as String).get_file().get_basename()
	# Partida guardada tras el final del capítulo: se muestra como tal en los menús.
	var flags: Variant = data.get("story_flags", {})
	if flags is Dictionary and (flags as Dictionary).get(CHAPTER_END_FLAG, false) == true:
		info["scene"] = CHAPTER_END_SCENE_ID
	var ts: Variant = data.get("timestamp", 0.0)
	info["timestamp"] = float(ts) if (ts is float or ts is int) else 0.0
	return info


## Slots manuales + autoguardado.
func get_all_slots() -> PackedStringArray:
	var slots: PackedStringArray = MANUAL_SLOTS.duplicate()
	slots.append(AUTOSAVE_SLOT)
	return slots


## Slot válido más reciente, o "" si no hay ninguno.
func get_latest_slot() -> String:
	var best_slot: String = ""
	var best_time: float = -1.0
	for slot: String in get_all_slots():
		var info: Dictionary = get_slot_info(slot)
		if info["exists"] and float(info["timestamp"]) > best_time:
			best_time = float(info["timestamp"])
			best_slot = slot
	return best_slot


## Slots con partida válida, del más reciente al más antiguo.
func get_saved_slots() -> PackedStringArray:
	var found: Array[Dictionary] = []
	for slot: String in get_all_slots():
		var info: Dictionary = get_slot_info(slot)
		if info["exists"]:
			found.append({"slot": slot, "t": float(info["timestamp"])})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) > float(b["t"]))
	var out: PackedStringArray = PackedStringArray()
	for entry: Dictionary in found:
		out.append(entry["slot"] as String)
	return out


## «Ranura 3» / «Autoguardado».
func get_slot_title(slot: String) -> String:
	if slot == AUTOSAVE_SLOT:
		return tr("SAVE_SLOT_AUTO")
	return tr("SAVE_SLOT_N") % (MANUAL_SLOTS.find(slot) + 1)


## Nombre legible de la escena de un guardado («Habitación»...).
func get_scene_display_name(scene_id: String) -> String:
	return tr(SCENE_NAMES.get(scene_id, scene_id.capitalize()) as String)


func has_any_save() -> bool:
	return not get_latest_slot().is_empty()


func delete_save(slot: String) -> bool:
	if not has_save(slot):
		return false
	var err: Error = DirAccess.remove_absolute(_slot_path(slot))
	if err != OK:
		push_error("SaveManager: no se pudo borrar '%s' (%s)." % [slot, error_string(err)])
		return false
	slot_deleted.emit(slot)
	return true


func is_valid_slot(slot: String) -> bool:
	return slot == AUTOSAVE_SLOT or MANUAL_SLOTS.has(slot)


# ------------------------------------------------------------- Internos

func _slot_path(slot: String) -> String:
	return SAVE_DIR + slot + ".json"


## Lee y valida sin emitir señales ni avisos. Devuelve {} si no es válido.
func _read_quiet(slot: String) -> Dictionary:
	if not has_save(slot):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(_slot_path(slot))) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	return data if _validate(data).is_empty() else {}


func _validate(data: Dictionary) -> String:
	for key: String in ["version", "scene", "player_position", "story_flags", "dialogue_state", "date"]:
		if not data.has(key):
			return tr("SAVE_ERR_FIELD") % key
	if not (data["version"] is float or data["version"] is int):
		return tr("SAVE_ERR_VERSION")
	if int(data["version"]) > SAVE_VERSION:
		return tr("SAVE_ERR_NEWER")
	if not data["scene"] is String or not ResourceLoader.exists(data["scene"] as String):
		return tr("SAVE_ERR_SCENE_MISSING")
	var p: Variant = data["player_position"]
	if not p is Array or (p as Array).size() != 3:
		return tr("SAVE_ERR_POSITION")
	for c: Variant in p as Array:
		if not (c is float or c is int):
			return tr("SAVE_ERR_POSITION")
	if not data["story_flags"] is Dictionary or not data["dialogue_state"] is Dictionary:
		return tr("SAVE_ERR_STORY")
	if not data["date"] is String:
		return tr("SAVE_ERR_DATE")
	return ""


func _fail_save(slot: String, message: String) -> bool:
	push_warning("SaveManager [%s]: %s" % [slot, message])
	save_failed.emit(slot, message)
	return false


func _fail_load(slot: String, message: String) -> bool:
	push_warning("SaveManager [%s]: %s" % [slot, message])
	load_failed.emit(slot, message)
	return false
