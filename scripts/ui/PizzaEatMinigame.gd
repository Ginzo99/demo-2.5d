class_name PizzaEatMinigame
extends CanvasLayer
## Primer plano de la pizza: «[E] Dar un bocado» y en cada pulsación la imagen pasa a la
## siguiente (`frames`: de entera a plato vacío) con mordisco, migas y destello.
## Al acabar puede decir unas líneas (DialogueBox, encima) y se cierra. Emite `finished`.
## Uso: `var game := PizzaEatMinigame.present(self, frames, lines, "Evan")` y `await game.finished`.

signal bite_taken(index: int)
signal finished

const LAYER: int = 99
const IMAGE_SIZE: Vector2 = Vector2(816.0, 456.0)
const FRAME: float = 8.0
const IMAGE_TOP: float = 46.0
const SCREEN_W: float = 1280.0
const GOLD: Color = Color("f2c14e")
const PAPER: Color = Color(0.976, 0.953, 0.894)
const INK: Color = Color("2b2d42")
const CRUMB_COLORS: Array[Color] = [Color("e0a24a"), Color("c9772f"), Color("f4d27a"), Color("b8452c")]
const BITE_WORDS: PackedStringArray = ["PIZZA_BITE_1", "PIZZA_BITE_2", "PIZZA_BITE_3", "PIZZA_BITE_4", "PIZZA_BITE_5", "PIZZA_BITE_1"]

var frames: Array[Texture2D] = []
var lines_after: PackedStringArray = PackedStringArray()
var speaker: String = ""
var bite_sfx: AudioStream

var _index: int = 0
var _busy: bool = true
var _done: bool = false
var _dim: ColorRect
var _frame: Control
var _image: TextureRect
var _next_image: TextureRect
var _flash: ColorRect
var _title: Label
var _prompt: Control
var _pips: HBoxContainer
var _fx: Control
var _prompt_tween: Tween


static func present(host: Node, textures: Array[Texture2D], after: PackedStringArray = PackedStringArray(),
		who: String = "", sfx: AudioStream = null) -> PizzaEatMinigame:
	var game: PizzaEatMinigame = PizzaEatMinigame.new()
	game.frames = textures
	game.lines_after = after
	game.speaker = who
	game.bite_sfx = sfx
	host.add_child(game)
	game._run.call_deferred()
	return game


func _ready() -> void:
	add_to_group(&"glitch_quiet") # Sin glitches ambientales mientras se ve.
	layer = LAYER
	Interactable.ensure_interact_action()
	_build()


func _input(event: InputEvent) -> void:
	if _done or not event.is_action_pressed(Interactable.INTERACT_ACTION) or event.is_echo():
		return
	# Se consume aquí para que ningún Interactable cercano reaccione a la E.
	get_viewport().set_input_as_handled()
	if not _busy:
		_bite()


func _run() -> void:
	if frames.is_empty():
		_close()
		return
	await _animate_in()
	_busy = false
	_show_prompt(true)


# ------------------------------------------------------------- Mordiscos

func _bite() -> void:
	_busy = true
	_index += 1
	bite_taken.emit(_index)
	if bite_sfx != null:
		AudioManager.play_sfx(bite_sfx)
	var last: bool = _index >= frames.size() - 1
	_update_pips()
	_spawn_crumbs()
	_spawn_word(BITE_WORDS[(_index - 1) % BITE_WORDS.size()])

	# Mordisco: el marco se encoge de golpe, tiembla y rebota; la imagen nueva entra con un destello.
	_next_image.texture = frames[mini(_index, frames.size() - 1)]
	_next_image.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(_frame, "scale", Vector2(0.955, 0.955), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_frame, "rotation_degrees", -0.8 + (1.6 if _index % 2 == 0 else -1.6), 0.06)
	tw.parallel().tween_property(_flash, "color:a", 0.45, 0.06)
	tw.parallel().tween_property(_next_image, "modulate:a", 1.0, 0.16).set_delay(0.03)
	tw.tween_property(_frame, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_frame, "rotation_degrees", -0.8, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_flash, "color:a", 0.0, 0.3)
	tw.tween_callback(_commit_image)
	await tw.finished
	if last:
		_finish_eating()
	else:
		_busy = false


func _commit_image() -> void:
	_image.texture = _next_image.texture
	_next_image.modulate.a = 0.0


func _finish_eating() -> void:
	_done = true
	_show_prompt(false)
	_title.text = tr("PIZZA_CLEAN_PLATE")
	var tw: Tween = create_tween()
	tw.tween_property(_title, "scale", Vector2(1.15, 1.15), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_title, "scale", Vector2.ONE, 0.25)
	await get_tree().create_timer(0.8).timeout
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if box != null and not lines_after.is_empty() \
			and box.start_dialogue(DialogueBox.build_lines(lines_after, speaker), null):
		await box.dialogue_finished
		# El DialogueBox devuelve el control al cerrar: quien lanzó el minijuego decide cuándo.
		var player: PlayerController = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as PlayerController
		if player != null:
			player.set_can_move(false)
	else:
		await get_tree().create_timer(0.8).timeout
	_close()


func _close() -> void:
	_done = true
	await _animate_out()
	finished.emit()
	queue_free()


# ------------------------------------------------------------- Efectos

## Migas que saltan desde la zona del mordisco y caen con «gravedad».
func _spawn_crumbs() -> void:
	var origin: Vector2 = _frame.position + Vector2(FRAME + IMAGE_SIZE.x * 0.5, FRAME + IMAGE_SIZE.y * 0.62)
	for i: int in 12:
		var crumb: ColorRect = ColorRect.new()
		var s: float = randf_range(5.0, 11.0)
		crumb.size = Vector2(s, s * randf_range(0.6, 1.0))
		crumb.color = CRUMB_COLORS[randi() % CRUMB_COLORS.size()]
		crumb.position = origin + Vector2(randf_range(-60.0, 60.0), randf_range(-30.0, 20.0))
		crumb.pivot_offset = crumb.size * 0.5
		crumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx.add_child(crumb)
		var dir: Vector2 = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, -0.3)).normalized()
		var peak: Vector2 = crumb.position + dir * randf_range(60.0, 150.0)
		var land: Vector2 = peak + Vector2(dir.x * 40.0, randf_range(160.0, 260.0))
		var life: float = randf_range(0.55, 0.85)
		var tw: Tween = create_tween().set_parallel()
		tw.tween_property(crumb, "position", peak, life * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(crumb, "position", land, life * 0.65).set_delay(life * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(crumb, "rotation", randf_range(-6.0, 6.0), life)
		tw.tween_property(crumb, "modulate:a", 0.0, life * 0.4).set_delay(life * 0.6)
		tw.chain().tween_callback(crumb.queue_free)


## Onomatopeya que sube y se desvanece.
func _spawn_word(text: String) -> void:
	var word: Label = Label.new()
	word.text = tr(text)
	word.add_theme_font_size_override(&"font_size", 44)
	word.add_theme_color_override(&"font_color", GOLD)
	word.add_theme_color_override(&"font_outline_color", Color(0.1, 0.05, 0.02))
	word.add_theme_constant_override(&"outline_size", 10)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side: float = -1.0 if _index % 2 == 0 else 1.0
	word.position = _frame.position + Vector2(FRAME + IMAGE_SIZE.x * 0.5 + side * randf_range(170.0, 260.0) - 70.0, IMAGE_SIZE.y * 0.45)
	word.rotation_degrees = side * randf_range(4.0, 10.0)
	word.scale = Vector2(0.4, 0.4)
	word.pivot_offset = Vector2(70.0, 25.0)
	_fx.add_child(word)
	var tw: Tween = create_tween().set_parallel()
	tw.tween_property(word, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(word, "position:y", word.position.y - 90.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(word, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.chain().tween_callback(word.queue_free)


func _show_prompt(on: bool) -> void:
	if _prompt_tween != null and _prompt_tween.is_valid():
		_prompt_tween.kill()
	if not on:
		_prompt_tween = create_tween()
		_prompt_tween.tween_property(_prompt, "modulate:a", 0.0, 0.2)
		return
	_prompt_tween = create_tween()
	_prompt_tween.tween_property(_prompt, "modulate:a", 1.0, 0.25)
	_prompt_tween.tween_callback(_pulse_prompt)


func _pulse_prompt() -> void:
	_prompt_tween = create_tween().set_loops()
	_prompt_tween.tween_property(_prompt, "scale", Vector2(1.06, 1.06), 0.45).set_trans(Tween.TRANS_SINE)
	_prompt_tween.tween_property(_prompt, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)


func _update_pips() -> void:
	for i: int in _pips.get_child_count():
		var pip: ColorRect = _pips.get_child(i) as ColorRect
		var eaten: bool = i < _index
		pip.color = Color(1.0, 1.0, 1.0, 0.25) if eaten else GOLD
		if i == _index - 1:
			var tw: Tween = create_tween()
			pip.pivot_offset = pip.size * 0.5
			tw.tween_property(pip, "scale", Vector2(1.6, 1.6), 0.08)
			tw.tween_property(pip, "scale", Vector2.ONE, 0.2)


# ------------------------------------------------------------- Construcción y entrada/salida

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.012, 0.01, 0.86)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	var frame_size: Vector2 = IMAGE_SIZE + Vector2(FRAME, FRAME) * 2.0
	_frame = Control.new()
	_frame.size = frame_size
	_frame.position = Vector2((SCREEN_W - frame_size.x) * 0.5, IMAGE_TOP)
	_frame.pivot_offset = frame_size * 0.5
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)

	var shadow: ColorRect = ColorRect.new()
	shadow.color = Color(0.0, 0.0, 0.0, 0.5)
	shadow.position = Vector2(6.0, 8.0)
	shadow.size = frame_size
	_frame.add_child(shadow)
	var paper: ColorRect = ColorRect.new()
	paper.color = PAPER
	paper.size = frame_size
	_frame.add_child(paper)
	_image = _make_image(frames[0] if not frames.is_empty() else null)
	_frame.add_child(_image)
	_next_image = _make_image(null)
	_next_image.modulate.a = 0.0
	_frame.add_child(_next_image)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.97, 0.85, 0.0)
	_flash.position = Vector2(FRAME, FRAME)
	_flash.size = IMAGE_SIZE
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_flash)

	_title = Label.new()
	_title.text = tr("PIZZA_TITLE")
	_title.add_theme_font_size_override(&"font_size", 30)
	_title.add_theme_color_override(&"font_color", PAPER)
	_title.add_theme_color_override(&"font_outline_color", Color(0.08, 0.04, 0.02))
	_title.add_theme_constant_override(&"outline_size", 8)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size = Vector2(SCREEN_W, 40.0)
	_title.position = Vector2(0.0, 4.0)
	_title.pivot_offset = _title.size * 0.5
	add_child(_title)

	# «[E] Dar un bocado» + una pastilla por bocado.
	var bottom: float = IMAGE_TOP + frame_size.y + 22.0
	_prompt = HBoxContainer.new()
	(_prompt as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt.add_theme_constant_override(&"separation", 14)
	_prompt.size = Vector2(SCREEN_W, 64.0)
	_prompt.position = Vector2(0.0, bottom)
	_prompt.pivot_offset = _prompt.size * 0.5
	_prompt.modulate.a = 0.0
	add_child(_prompt)
	var key: PanelContainer = PanelContainer.new()
	var key_style: StyleBoxFlat = StyleBoxFlat.new()
	key_style.bg_color = PAPER
	key_style.border_color = INK
	key_style.set_border_width_all(3)
	key_style.border_width_bottom = 7
	key_style.set_corner_radius_all(6)
	key_style.content_margin_left = 16.0
	key_style.content_margin_right = 16.0
	key_style.content_margin_top = 2.0
	key_style.content_margin_bottom = 2.0
	key.add_theme_stylebox_override(&"panel", key_style)
	_prompt.add_child(key)
	var key_label: Label = Label.new()
	key_label.text = "E"
	key_label.add_theme_font_size_override(&"font_size", 34)
	key_label.add_theme_color_override(&"font_color", INK)
	key.add_child(key_label)
	var action: Label = Label.new()
	action.text = tr("PIZZA_BITE_ACTION")
	action.add_theme_font_size_override(&"font_size", 34)
	action.add_theme_color_override(&"font_color", PAPER)
	action.add_theme_color_override(&"font_outline_color", Color(0.08, 0.04, 0.02))
	action.add_theme_constant_override(&"outline_size", 8)
	_prompt.add_child(action)

	_pips = HBoxContainer.new()
	_pips.alignment = BoxContainer.ALIGNMENT_CENTER
	_pips.add_theme_constant_override(&"separation", 10)
	_pips.size = Vector2(SCREEN_W, 14.0)
	_pips.position = Vector2(0.0, bottom + 74.0)
	add_child(_pips)
	for i: int in maxi(frames.size() - 1, 0):
		var pip: ColorRect = ColorRect.new()
		pip.custom_minimum_size = Vector2(26.0, 10.0)
		pip.color = GOLD
		_pips.add_child(pip)

	_fx = Control.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)


func _make_image(tex: Texture2D) -> TextureRect:
	var image: TextureRect = TextureRect.new()
	image.texture = tex
	image.position = Vector2(FRAME, FRAME)
	image.size = IMAGE_SIZE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image


func _animate_in() -> Signal:
	_dim.modulate.a = 0.0
	_title.modulate.a = 0.0
	_pips.modulate.a = 0.0
	_frame.modulate.a = 0.0
	_frame.scale = Vector2(0.86, 0.86)
	_frame.rotation_degrees = -4.0
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.25)
	tw.tween_property(_frame, "modulate:a", 1.0, 0.18)
	tw.tween_property(_frame, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_frame, "rotation_degrees", -0.8, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_title, "modulate:a", 1.0, 0.25).set_delay(0.2)
	tw.tween_property(_pips, "modulate:a", 1.0, 0.25).set_delay(0.3)
	return tw.finished


func _animate_out() -> Signal:
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_dim, "modulate:a", 0.0, 0.25)
	tw.tween_property(_frame, "modulate:a", 0.0, 0.2)
	tw.tween_property(_frame, "position:y", _frame.position.y + 40.0, 0.25)
	tw.tween_property(_title, "modulate:a", 0.0, 0.15)
	tw.tween_property(_prompt, "modulate:a", 0.0, 0.15)
	tw.tween_property(_pips, "modulate:a", 0.0, 0.15)
	return tw.finished
