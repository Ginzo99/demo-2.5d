class_name HoldInteractable
extends Interactable
## Interactuable que hay que MANTENER con E (`hold_time` s). Mientras se mantiene el Player queda quieto y se ve una
## barra de progreso; si se suelta antes, se cancela. Emite `progress_changed` (0-1), `hold_cancelled` y `completed`.

signal progress_changed(ratio: float)
signal hold_cancelled
signal completed(player: PlayerController)

@export var hold_time: float = 3.0
@export var bar_size: Vector2 = Vector2(150.0, 12.0)
@export var bar_color: Color = Color("f4efe6")
@export var hold_sfx: AudioStream

var progress: float = 0.0
var _holding: bool = false
var _bar: Control


func _ready() -> void:
	super._ready()
	_build_bar()


func _unhandled_input(event: InputEvent) -> void:
	if _holding or not event.is_action_pressed(INTERACT_ACTION) or event.is_echo():
		return
	if can_interact():
		get_viewport().set_input_as_handled()
		_start_hold()


## Durante el mantenido el aviso sigue visible aunque el Player esté quieto.
func can_interact() -> bool:
	return _holding or super.can_interact()


func _start_hold() -> void:
	_holding = true
	progress = 0.0
	_player.set_can_move(false)
	if hold_sfx != null:
		AudioManager.play_sfx(hold_sfx)


func _process(delta: float) -> void:
	super._process(delta)
	if _holding:
		if not Input.is_action_pressed(INTERACT_ACTION) or _player == null or not is_instance_valid(_player):
			_cancel()
		else:
			progress = minf(progress + delta / maxf(hold_time, 0.01), 1.0)
			progress_changed.emit(progress)
			if progress >= 1.0:
				_complete()
	_update_bar()


func _cancel() -> void:
	_holding = false
	progress = 0.0
	progress_changed.emit(0.0)
	if _player != null and is_instance_valid(_player):
		_player.set_can_move(true)
	hold_cancelled.emit()


func _complete() -> void:
	_holding = false
	var who: PlayerController = _player
	enabled = false
	if who != null and is_instance_valid(who):
		who.set_can_move(true)
	completed.emit(who)
	progress = 0.0


func _build_bar() -> void:
	var layer: Node = get_node_or_null("PromptLayer")
	if layer == null:
		return
	_bar = Control.new()
	_bar.size = bar_size
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.visible = false
	_bar.draw.connect(_draw_bar)
	layer.add_child(_bar)


## Barra pixel-art como el texto del aviso: relleno blanco con contorno oscuro.
func _draw_bar() -> void:
	var outline: Color = Color(0.06, 0.04, 0.1)
	var w: float = bar_size.x
	var h: float = bar_size.y
	_bar.draw_rect(Rect2(0, 0, w, h), outline)
	_bar.draw_rect(Rect2(2, 2, w - 4, h - 4), Color(0.06, 0.04, 0.1, 0.55))
	var fill_w: float = floorf((w - 4.0) * progress)
	if fill_w > 0.0:
		_bar.draw_rect(Rect2(2, 2, fill_w, h - 4), bar_color)
		_bar.draw_rect(Rect2(2, 2, fill_w, 2), Color.WHITE)


## La barra va justo debajo del texto del aviso.
func _update_bar() -> void:
	if _bar == null or _prompt_label == null:
		return
	_bar.visible = _holding and _prompt_label.visible
	if not _bar.visible:
		return
	_bar.position = (_prompt_label.position + Vector2((_prompt_label.size.x - _bar.size.x) * 0.5, _prompt_label.size.y + 4.0)).round()
	_bar.queue_redraw()
