extends CanvasLayer
## Fundido a negro global para transiciones (nueva partida, cargar, volver al menú).

signal fade_finished(alpha: float)

@export var default_duration: float = 0.45
@export var boot_fade_in: float = 0.6
@export var fade_color: Color = Color.BLACK

var _rect: ColorRect
var _tween: Tween
var _busy: bool = false
## Mientras es true, fade_in() se ignora (cinemáticas que arrancan en negro).
var _held: bool = false
var _holder: Node = null


func _ready() -> void:
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.name = "Fade"
	_rect.color = fade_color
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_rect.modulate.a = 1.0
	add_child(_rect)
	fade_in(boot_fade_in)


## true mientras la pantalla está total o parcialmente cubierta.
func is_covering() -> bool:
	return _rect.modulate.a > 0.01


## true durante change_scene().
func is_busy() -> bool:
	return _busy


func fade_out(duration: float = -1.0) -> Signal:
	_held = false # Una transición nueva cancela cualquier bloqueo anterior.
	_disconnect_holder()
	return _fade_to(1.0, duration)


func fade_in(duration: float = -1.0) -> Signal:
	return _fade_to(0.0, duration)


## Pantalla en negro al instante; ignora fade_in() hasta release_hold().
## Úsalo en _ready() de una escena para que change_scene()/load_game() no la destapen.
## `holder`: si sale del árbol sin liberar el bloqueo, se libera solo (nunca queda negro fijo).
func hold_black(holder: Node = null) -> void:
	_held = true
	_disconnect_holder()
	if holder != null:
		_holder = holder
		holder.tree_exiting.connect(_on_holder_exiting, CONNECT_ONE_SHOT)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_rect.modulate.a = 1.0
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP


## Libera hold_black() con un fundido de entrada de la duración indicada.
func release_hold(duration: float = -1.0) -> Signal:
	_held = false
	_disconnect_holder()
	return fade_in(duration)


## Destapa la pantalla si nada la está cubriendo a propósito (bloqueo o cambio de escena).
func ensure_visible(duration: float = 0.3) -> void:
	if _busy:
		return
	_held = false
	_disconnect_holder()
	if is_covering() or (_tween != null and _tween.is_valid() and _tween.is_running()):
		fade_in(duration)
	else:
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_held() -> bool:
	return _held


## Fundido a negro → cambio de escena → fundido de entrada. Despausa el árbol.
func change_scene(path: String) -> bool:
	if _busy:
		return false
	if path.is_empty() or not ResourceLoader.exists(path):
		push_error("FadeOverlay: escena no válida '%s'." % path)
		return false
	_busy = true
	await fade_out()
	get_tree().paused = false
	var err: Error = get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("FadeOverlay: no se pudo cambiar a '%s' (%s)." % [path, error_string(err)])
		_busy = false
		fade_in()
		return false
	await get_tree().scene_changed
	_busy = false
	fade_in()
	return true


func _fade_to(alpha: float, duration: float) -> Signal:
	if _held and alpha < 1.0:
		return get_tree().process_frame
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var d: float = default_duration if duration < 0.0 else duration
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP # Bloquea clics durante el fundido.
	_tween = create_tween()
	_tween.tween_property(_rect, "modulate:a", alpha, maxf(d, 0.01)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_on_fade_done.bind(alpha))
	return _tween.finished


func _on_holder_exiting() -> void:
	_holder = null
	if _held:
		_held = false
		fade_in()


func _disconnect_holder() -> void:
	if _holder != null and is_instance_valid(_holder) and _holder.tree_exiting.is_connected(_on_holder_exiting):
		_holder.tree_exiting.disconnect(_on_holder_exiting)
	_holder = null


func _on_fade_done(alpha: float) -> void:
	if alpha <= 0.0:
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_finished.emit(alpha)
