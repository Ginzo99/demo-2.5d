class_name StudioSplash
extends CanvasLayer
## Pantalla en negro con el logo del estudio al arrancar el juego. Se salta con cualquier
## tecla, botón o clic. Mientras dura, el árbol está en pausa para que el menú espere detrás.

signal finished

const LAYER: int = 150

@export var logo: Texture2D
@export var jingle: AudioStream = preload("res://assets/audio/sfx/studio_jingle.ogg")
@export var start_delay: float = 0.15
@export var fade_in: float = 0.45
## Tiempo con el logo ya visible.
@export var hold: float = 3.0
## Fundido del logo a negro.
@export var fade_out: float = 2.0
## Aparición del menú desde el negro.
@export var reveal: float = 1.0
## Fundido a negro cuando el jugador salta el logo.
@export var skip_fade: float = 0.3

var _background: ColorRect
var _logo_rect: TextureRect
var _tween: Tween
var _leaving: bool = false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true

	_background = ColorRect.new()
	_background.color = Color.BLACK
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)

	_logo_rect = TextureRect.new()
	_logo_rect.texture = logo
	_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Caja centrada de 720x400: cualquier logo de reemplazo se ajusta dentro.
	_logo_rect.set_anchors_preset(Control.PRESET_CENTER)
	_logo_rect.offset_left = -360.0
	_logo_rect.offset_top = -200.0
	_logo_rect.offset_right = 360.0
	_logo_rect.offset_bottom = 200.0
	_logo_rect.modulate.a = 0.0
	_background.add_child(_logo_rect)

	_start_when_stable()


## Los primeros fotogramas del arranque son muy largos (carga de escena y shaders): si el
## logo y el jingle se programan ahí, el audio llega tarde. Se espera a que el juego vaya fluido.
func _start_when_stable() -> void:
	var stable: int = 0
	var waited: float = 0.0
	while stable < 4 and waited < 2.5:
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		waited += dt
		stable = stable + 1 if dt < 0.05 else 0
	if _leaving:
		return
	_tween = create_tween()
	_tween.tween_interval(start_delay)
	# Jingle y logo arrancan en el mismo fotograma.
	_tween.tween_callback(_play_jingle)
	_tween.tween_property(_logo_rect, "modulate:a", 1.0, fade_in).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(hold)
	_tween.tween_callback(_leave.bind(fade_out))


func _input(event: InputEvent) -> void:
	var pressed: bool = event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	if pressed and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_leave(skip_fade)


func _play_jingle() -> void:
	if jingle != null:
		AudioManager.play_sfx(jingle)


## Funde el logo a negro y, ya en negro, hace aparecer el menú.
func _leave(duration: float) -> void:
	if _leaving:
		return
	_leaving = true
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_logo_rect, "modulate:a", 0.0, duration)
	_tween.tween_callback(func() -> void: get_tree().paused = false)
	_tween.tween_property(_background, "modulate:a", 0.0, reveal)
	_tween.tween_callback(_finish)


func _finish() -> void:
	finished.emit()
	queue_free()
