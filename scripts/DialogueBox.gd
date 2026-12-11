class_name DialogueBox
extends CanvasLayer
## Cuadro de diálogo inferior (pixel art retro) con efecto máquina de escribir, animación y cooldowns.
## Opcional: placa con el nombre del hablante y una imagen de inspección (primer plano de un objeto).
## Cada línea: { "speaker": String, "text": String }.
## Formato de texto para build_lines(): "Texto" o "Hablante::Texto".
## Controles: Espacio / Enter / clic completa la línea o avanza. Mantener Espacio acelera el texto.
## (E queda solo para interactuar.)

signal dialogue_started
signal line_started(index: int, speaker: String)
signal dialogue_finished

const PLAYER_GROUP: StringName = &"player"
const GROUP: StringName = &"dialogue_box"
const SPEAKER_SEPARATOR: String = "::"
const LONG_PAUSE_CHARS: String = ".!?…"
const SHORT_PAUSE_CHARS: String = ",;:"

## Momento (ms) del último cierre, compartido por todas las instancias.
static var _closed_at_msec: int = -100000
static var _reopen_cooldown_msec: int = 400

@export var lock_player: bool = true
## Nombres en mayúsculas (estilo placa retro).
@export var uppercase_speaker: bool = true
## Multiplica el tamaño de subtítulos de Ajustes (las fuentes pixel tienen ojo pequeño).
@export var font_size_scale: float = 1.15
## Con letra grande el cuadro crece para que quepan al menos estas líneas (sin pasar de max_box_ratio de la pantalla).
@export var min_visible_lines: int = 3
@export var max_box_ratio: float = 0.42

@export_group("Ritmo del texto")
@export var chars_per_second: float = 45.0
## Mantener E/Enter multiplica la velocidad del texto.
@export var fast_forward_multiplier: float = 4.0
## Pausa tras . ! ? (la mitad tras , ; :).
@export var punctuation_pause: float = 0.18

@export_group("Cooldowns")
## Tras abrir, se ignoran pulsaciones durante este tiempo (evita saltar la 1ª línea).
@export var open_input_delay: float = 0.25
## Tras completar una línea, espera antes de aceptar «avanzar» (evita cerrar por accidente).
@export var advance_input_delay: float = 0.15
## Tras cerrar, ningún Interactable puede reabrir un diálogo durante este tiempo.
@export var reopen_cooldown: float = 0.4

@export_group("Animación")
@export var anim_duration: float = 0.18
@export var slide_distance: float = 24.0
## Redondea el deslizamiento a píxeles lógicos (3 = pixel art x3 a 720p). 0 = suave.
@export var pixel_snap: float = 3.0

@export_group("Nodos")
@export var panel: Control
## Placa del nombre (se oculta si la línea no tiene hablante). Puede ser null.
@export var speaker_plate: Control
@export var speaker_label: Label
@export var text_label: RichTextLabel
@export var continue_indicator: Control
## Vista de primer plano (InspectableItem.inspect_image). Puede ser null.
@export var image_view: Control
@export var image_rect: TextureRect

@export_group("Audio")
@export var typing_sfx: AudioStream
@export var typing_sfx_every: int = 3
## Volumen del «blip» al escribir (suave: se oye muchas veces seguidas).
@export var typing_db: float = -15.0
## Suena al pasar a la siguiente línea (o cerrar el cuadro).
@export var advance_sfx: AudioStream

var _lines: Array[Dictionary] = []
var _index: int = -1
var _is_active: bool = false
var _is_typing: bool = false
var _visible_f: float = 0.0
var _total_chars: int = 0
var _parsed_text: String = ""
var _pause_left: float = 0.0
var _input_locked_until_msec: int = 0
var _focus_target: Node3D = null
var _anim_tween: Tween
var _base_offset_top: float = 0.0
var _base_offset_bottom: float = 0.0
var _min_box_height: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	Interactable.ensure_interact_action()
	_reopen_cooldown_msec = int(reopen_cooldown * 1000.0)
	if panel == null:
		panel = get_node_or_null("Panel") as Control
	if speaker_label == null:
		speaker_label = get_node_or_null("Panel/VBox/SpeakerLabel") as Label
	if text_label == null:
		text_label = get_node_or_null("Panel/VBox/TextLabel") as RichTextLabel
	if continue_indicator == null:
		continue_indicator = get_node_or_null("Panel/VBox/ContinueIndicator") as Control
	if panel == null or speaker_label == null or text_label == null or continue_indicator == null:
		push_error("DialogueBox: faltan nodos (Panel / SpeakerLabel / TextLabel / ContinueIndicator).")
		return
	_base_offset_top = panel.offset_top
	_base_offset_bottom = panel.offset_bottom
	_min_box_height = _base_offset_bottom - _base_offset_top
	if image_view != null:
		image_view.hide()
	hide()
	_apply_font_size(SettingsManager.subtitle_font_size)
	SettingsManager.setting_changed.connect(_on_setting_changed)
	_start_indicator_pulse()


func is_active() -> bool:
	return _is_active


## Nodo 3D que habla o se examina (la cámara lo usa para encuadrar). Puede ser null.
func get_focus_target() -> Node3D:
	return _focus_target if is_instance_valid(_focus_target) else null


## true durante el cooldown posterior a cerrar un diálogo.
static func is_in_cooldown() -> bool:
	return Time.get_ticks_msec() - _closed_at_msec < _reopen_cooldown_msec


## Devuelve false si ya hay un diálogo en curso o no hay líneas.
func start_dialogue(lines: Array[Dictionary], focus_target: Node3D = null) -> bool:
	if _is_active:
		return false
	if lines.is_empty():
		push_warning("DialogueBox: start_dialogue() recibió una lista vacía.")
		return false
	_lines = lines.duplicate(true)
	_focus_target = focus_target
	_is_active = true
	_lock_input(open_input_delay)
	if lock_player:
		_set_player_can_move(false)
	_show_line(0)
	_animate_open()
	dialogue_started.emit()
	return true


func end_dialogue() -> void:
	if not _is_active:
		return
	_is_active = false
	_is_typing = false
	_lines.clear()
	_index = -1
	_closed_at_msec = Time.get_ticks_msec()
	_animate_close()
	if lock_player:
		_set_player_can_move(true)
	dialogue_finished.emit()
	_focus_target = null
	hide_image()


## Muestra un primer plano pixel art sobre el diálogo hasta que este se cierre.
const IMAGE_MAX_SIZE: Vector2 = Vector2(620.0, 410.0)


func show_image(texture: Texture2D) -> void:
	if image_view == null or image_rect == null or texture == null:
		return
	image_rect.texture = texture
	# La caja se adapta a la proporción de la imagen (apaisada o vertical) sin pasar de este tamaño.
	var fit: float = minf(IMAGE_MAX_SIZE.x / float(texture.get_width()), IMAGE_MAX_SIZE.y / float(texture.get_height()))
	var shown: Vector2 = Vector2(texture.get_width(), texture.get_height()) * fit
	image_rect.offset_left = -shown.x * 0.5
	image_rect.offset_right = shown.x * 0.5
	image_rect.offset_bottom = image_rect.offset_top + shown.y
	image_view.show()
	image_view.modulate.a = 0.0
	image_rect.pivot_offset = image_rect.size * 0.5
	image_rect.scale = Vector2(0.9, 0.9)
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(image_view, "modulate:a", 1.0, anim_duration)
	tw.tween_property(image_rect, "scale", Vector2.ONE, anim_duration * 1.4)


func hide_image() -> void:
	if image_view == null or not image_view.visible:
		return
	var tw: Tween = create_tween()
	tw.tween_property(image_view, "modulate:a", 0.0, anim_duration * 0.8)
	tw.tween_callback(image_view.hide)


func _process(delta: float) -> void:
	if _is_typing:
		_advance_typing(delta)


func _input(event: InputEvent) -> void:
	if not _is_active or not _is_advance_event(event):
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() < _input_locked_until_msec:
		return
	if _is_typing:
		_finish_typing()
		_lock_input(advance_input_delay)
	else:
		if advance_sfx != null:
			AudioManager.play_sfx(advance_sfx, -4.0, 0.8, 0.04)
		_next_line()


func _is_advance_event(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	return event.is_action_pressed(Interactable.ADVANCE_ACTION) and not event.is_echo()


func _is_fast_forward() -> bool:
	return Time.get_ticks_msec() >= _input_locked_until_msec and Input.is_action_pressed(Interactable.ADVANCE_ACTION)


func _advance_typing(delta: float) -> void:
	var fast: bool = _is_fast_forward()
	if _pause_left > 0.0 and not fast:
		_pause_left -= delta
		return
	_visible_f += chars_per_second * (fast_forward_multiplier if fast else 1.0) * delta
	var shown: int = mini(int(_visible_f), _total_chars)
	if shown > text_label.visible_characters:
		text_label.visible_characters = shown
		var ch: String = _parsed_text.substr(shown - 1, 1)
		_play_typing_sfx(shown, ch)
		if not fast and shown < _total_chars:
			if LONG_PAUSE_CHARS.contains(ch):
				_pause_left = punctuation_pause
				_visible_f = float(shown)
			elif SHORT_PAUSE_CHARS.contains(ch):
				_pause_left = punctuation_pause * 0.5
				_visible_f = float(shown)
	if shown >= _total_chars:
		_finish_typing()


func _show_line(index: int) -> void:
	_index = index
	var line: Dictionary = _lines[index]
	var speaker: String = str(line.get("speaker", ""))
	speaker_label.text = speaker.to_upper() if uppercase_speaker else speaker
	speaker_label.visible = not speaker.is_empty()
	if speaker_plate != null:
		speaker_plate.visible = not speaker.is_empty()
	text_label.text = str(line.get("text", ""))
	_paginate(index)
	_parsed_text = text_label.get_parsed_text()
	_total_chars = _parsed_text.length()
	text_label.visible_characters = 0
	_visible_f = 0.0
	_pause_left = 0.0
	_is_typing = true
	continue_indicator.visible = false
	line_started.emit(index, speaker)


## Si el texto no cabe en el cuadro (subtítulos grandes), lo parte en varios cuadros seguidos del mismo
## hablante, cortando por frases cuando se puede y si no por palabras.
func _paginate(index: int) -> void:
	var full: String = text_label.text
	# Con el cuadro oculto el contenedor aún no ha colocado la etiqueta: se le da ya su tamaño final.
	var frame: Control = text_label.get_parent() as Control
	if frame is PanelContainer:
		var style: StyleBox = frame.get_theme_stylebox("panel")
		text_label.size = frame.size - (style.get_minimum_size() if style != null else Vector2.ZERO)
	if _fits(full):
		return
	var words: PackedStringArray = full.split(" ", false)
	if words.size() < 2:
		return
	# Máximo de palabras que caben (búsqueda binaria; siempre al menos una).
	var low: int = 1
	var high: int = words.size() - 1
	while low < high:
		var mid: int = (low + high + 1) / 2
		if _fits(" ".join(words.slice(0, mid))):
			low = mid
		else:
			high = mid - 1
	var cut: int = low
	# Mejor cortar tras un final de frase (o coma) si no deja el cuadro casi vacío.
	for marks: String in [".!?…)", ",;:"]:
		var found: bool = false
		for i: int in range(cut, maxi(cut / 2, 1) - 1, -1):
			if marks.contains(words[i - 1].right(1)):
				cut = i
				found = true
				break
		if found:
			break
	var first: String = _page_text(words, cut, true)
	while cut > 1 and not _fits(first):
		cut -= 1
		first = _page_text(words, cut, true)
	var rest: String = _page_text(words, cut, false)
	var extra: Dictionary = (_lines[index] as Dictionary).duplicate()
	extra["text"] = rest
	_lines[index]["text"] = first
	_lines.insert(index + 1, extra)
	text_label.text = first


## Trozo de las palabras: las primeras `cut` (head) o el resto. Un pensamiento entre «( )» partido mantiene
## los paréntesis en cada cuadro.
func _page_text(words: PackedStringArray, cut: int, head: bool) -> String:
	var thought: bool = words[0].begins_with("(") and words[words.size() - 1].ends_with(")")
	# Si se corta al final de una frase no hacen falta puntos suspensivos.
	var clean_cut: bool = LONG_PAUSE_CHARS.contains(words[cut - 1].right(1))
	if head:
		var first: String = " ".join(words.slice(0, cut))
		if thought and not first.ends_with(")"):
			first += ")" if clean_cut else "…)"
		return first
	var rest: String = " ".join(words.slice(cut))
	if thought and not rest.begins_with("("):
		rest = ("(" if clean_cut else "(…") + rest
	return rest


func _fits(candidate: String) -> bool:
	text_label.text = candidate
	return text_label.get_content_height() <= text_label.size.y + 0.5


func _finish_typing() -> void:
	_is_typing = false
	text_label.visible_characters = -1
	continue_indicator.visible = true


func _next_line() -> void:
	if _index + 1 < _lines.size():
		_show_line(_index + 1)
	else:
		end_dialogue()


func _lock_input(seconds: float) -> void:
	_input_locked_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)


func _animate_open() -> void:
	_kill_anim()
	show()
	panel.modulate.a = 0.0
	_set_panel_slide(slide_distance)
	_anim_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_property(panel, "modulate:a", 1.0, anim_duration)
	_anim_tween.tween_method(_set_panel_slide, slide_distance, 0.0, anim_duration)


func _animate_close() -> void:
	_kill_anim()
	_anim_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_anim_tween.tween_property(panel, "modulate:a", 0.0, anim_duration * 0.8)
	_anim_tween.tween_method(_set_panel_slide, 0.0, slide_distance, anim_duration * 0.8)
	_anim_tween.chain().tween_callback(hide)


func _set_panel_slide(amount: float) -> void:
	var snapped_amount: float = snappedf(amount, pixel_snap) if pixel_snap > 0.0 else amount
	panel.offset_top = _base_offset_top + snapped_amount
	panel.offset_bottom = _base_offset_bottom + snapped_amount


func _kill_anim() -> void:
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()


func _start_indicator_pulse() -> void:
	# Parpadeo seco (encendido/apagado), sin fundidos: más retro.
	var blink: Tween = create_tween().set_loops()
	blink.tween_callback(func() -> void: continue_indicator.modulate.a = 1.0)
	blink.tween_interval(0.5)
	blink.tween_callback(func() -> void: continue_indicator.modulate.a = 0.0)
	blink.tween_interval(0.28)


func _set_player_can_move(value: bool) -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(PLAYER_GROUP) as PlayerController
	if player != null:
		player.set_can_move(value)


func _play_typing_sfx(shown: int, ch: String) -> void:
	if typing_sfx == null or typing_sfx_every <= 0 or shown % typing_sfx_every != 0:
		return
	if ch.strip_edges().is_empty():
		return
	AudioManager.play_sfx(typing_sfx, typing_db, 1.0, 0.025)


func _apply_font_size(font_size: int) -> void:
	var scaled: int = roundi(float(font_size) * font_size_scale)
	text_label.add_theme_font_size_override("normal_font_size", scaled)
	text_label.add_theme_font_size_override("bold_font_size", scaled)
	text_label.add_theme_font_size_override("italics_font_size", scaled)
	_fit_box_height(scaled)


## Alto del cuadro según el tamaño de letra (lo que no quepa igualmente se pasa a otro cuadro, ver _paginate).
func _fit_box_height(font_px: int) -> void:
	if panel == null or _min_box_height <= 0.0:
		return
	var font: Font = text_label.get_theme_font("normal_font")
	var line_h: float = font.get_height(font_px) + float(text_label.get_theme_constant("line_separation"))
	var frame: Control = text_label.get_parent() as Control
	var margins: float = 0.0
	if frame is PanelContainer and frame.get_theme_stylebox("panel") != null:
		margins = frame.get_theme_stylebox("panel").get_minimum_size().y
	var wanted: float = ceilf(line_h * float(min_visible_lines) + margins + 4.0)
	var limit: float = panel.get_viewport_rect().size.y * max_box_ratio
	var height: float = clampf(wanted, _min_box_height, maxf(limit, _min_box_height))
	_base_offset_top = _base_offset_bottom - height
	if _anim_tween == null or not _anim_tween.is_running():
		panel.offset_top = _base_offset_top
		panel.offset_bottom = _base_offset_bottom


func _on_setting_changed(section: String, key: String, value: Variant) -> void:
	if section == "subtitles" and key == "font_size":
		_apply_font_size(int(value))
		# El cuadro abierto se vuelve a partir con el nuevo tamaño.
		if _is_active and _index >= 0:
			_show_line(_index)


## Convierte ["Texto", "Hablante::Texto"] en líneas para start_dialogue().
static func build_lines(source: PackedStringArray, default_speaker: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	# A partir de la 2ª vuelta del bucle, cada grupo de claves usa su variante (_LP2, _LP3...) si existe.
	for key: String in LoopText.resolve(source):
		if key.strip_edges().is_empty():
			continue
		var raw: String = TranslationServer.translate(key)
		var speaker: String = TranslationServer.translate(default_speaker) # Admite claves (SPK_...).
		var text: String = raw
		var sep: int = raw.find(SPEAKER_SEPARATOR)
		if sep != -1:
			speaker = raw.substr(0, sep).strip_edges()
			text = raw.substr(sep + SPEAKER_SEPARATOR.length()).strip_edges()
		result.append({"speaker": speaker, "text": text})
	return result
