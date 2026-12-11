class_name AmbientLoop
extends AudioStreamPlayer
## Ambiente en bucle de una escena (gente en el pasillo, tráfico, zumbido...).
## Entra con fundido, se agacha un poco durante los diálogos y mucho en minijuegos/combate
## (cualquier nodo visible del grupo `glitch_quiet`), y se apaga según flags de SaveManager.
## Se pausa solo con el árbol (menú de pausa).

## Grupo que usan los minijuegos y el combate para pedir silencio de ambiente.
const QUIET_GROUP: StringName = &"glitch_quiet"
const CHECK_INTERVAL: float = 0.2

@export_group("Condición")
## Solo suena si este flag está activo (vacío = siempre).
@export var required_flag: String = ""
## Se calla si este flag está activo (vacío = nunca).
@export var blocked_by_flag: String = ""
@export_group("Mezcla")
@export var base_volume_db: float = -16.0
@export var fade_in_time: float = 2.5
@export var fade_out_time: float = 1.5
## Cuánto baja mientras hay un cuadro de diálogo abierto.
@export var dialogue_duck_db: float = -5.0
## Cuánto baja durante minijuegos y combates.
@export var quiet_duck_db: float = -14.0
## Velocidad (dB/s) a la que sube o baja al agacharse.
@export var duck_speed: float = 12.0
## Empieza en un punto al azar del bucle para que no suene igual cada vez que entras.
@export var random_start: bool = true

var _target_db: float = -80.0
var _check_timer: float = 0.0
var _active: bool = false


func _ready() -> void:
	if bus == &"Master":
		bus = &"SFX"
	volume_db = -80.0
	if not SaveManager.flag_changed.is_connected(_on_flag_changed):
		SaveManager.flag_changed.connect(_on_flag_changed)
	_refresh(true)


func _process(delta: float) -> void:
	if not _active and not playing:
		return
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = CHECK_INTERVAL
		_target_db = _compute_target()
	var speed: float = duck_speed
	if volume_db < -40.0 and _target_db > volume_db:
		speed = 80.0 / maxf(fade_in_time, 0.05) # Fundido de entrada desde el silencio.
	elif not _active:
		speed = 80.0 / maxf(fade_out_time, 0.05)
	volume_db = move_toward(volume_db, _target_db, speed * delta)
	if not _active and volume_db <= -79.0:
		stop()


func _compute_target() -> float:
	if not _active:
		return -80.0
	var db: float = base_volume_db
	for node: Node in get_tree().get_nodes_in_group(QUIET_GROUP):
		var item: CanvasItem = node as CanvasItem
		if item == null or item.is_visible_in_tree():
			return db + quiet_duck_db
	if DialogueBox.is_in_cooldown() or _dialogue_open():
		db += dialogue_duck_db
	return db


func _dialogue_open() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"dialogue_box"):
		if node.has_method(&"is_active") and bool(node.call(&"is_active")):
			return true
	return false


func _should_play() -> bool:
	if stream == null:
		return false
	if not required_flag.is_empty() and not bool(SaveManager.get_flag(required_flag, false)):
		return false
	if not blocked_by_flag.is_empty() and bool(SaveManager.get_flag(blocked_by_flag, false)):
		return false
	return true


func _refresh(first: bool = false) -> void:
	var want: bool = _should_play()
	if want == _active and not first:
		return
	_active = want
	_target_db = _compute_target()
	if _active and not playing:
		var from: float = 0.0
		if random_start and stream != null:
			from = randf() * maxf(stream.get_length() - 1.0, 0.0)
		play(from)


func _on_flag_changed(key: String, _value: Variant) -> void:
	if key == required_flag or key == blocked_by_flag:
		_refresh()
