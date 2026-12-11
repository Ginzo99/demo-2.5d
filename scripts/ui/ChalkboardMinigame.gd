class_name ChalkboardMinigame
extends CanvasLayer
## Primer plano de la pizarra llena de tiza y dibujos. El ratón es un borrador: con el clic izquierdo
## pulsado y moviéndolo por encima limpia la tiza y suelta polvo. Al llegar a `auto_finish_ratio` se
## termina de limpiar sola. Emite `finished` al cerrarse.
## Uso: `var game := ChalkboardMinigame.present(self)` y `await game.finished`.

signal finished
signal progress_changed(ratio: float)

const LAYER: int = 99
const CLEAN_TEXTURE: Texture2D = preload("res://assets/textures/classroom/blackboard_clean.png")
const CHALK_TEXTURE: Texture2D = preload("res://assets/textures/classroom/blackboard_chalk.png")
const MAIN_THEME: Theme = preload("res://assets/ui/main_theme.tres")
## Píxeles de pantalla por píxel de la pizarra (entero: la tiza se ve en píxeles nítidos).
const SCALE: float = 2.0
const SCREEN: Vector2 = Vector2(1280.0, 720.0)
const ERASER_TEXTURE: Texture2D = preload("res://assets/ui/chalk/eraser.png")
const FRAME_WOOD: Color = Color("9a5f33")
const FRAME_LIGHT: Color = Color("c98d54")
const FRAME_SHADE: Color = Color("6d3f20")
const FRAME_DARK: Color = Color("2e1a0d")
const INK: Color = Color("fff3d6")
const GOLD: Color = Color("f2c14e")
## Medidas del borrador (en píxeles de la pizarra) y cuánto le quita a la tiza cada pasada.
const ERASER_SIZE: Vector2i = Vector2i(38, 28)
const ERASE_STRENGTH: float = 0.55
const DUST_COLORS: Array[Color] = [Color("f3f1e6"), Color("d9d6c6"), Color("bdbaa8"), Color("ffffff")]

## Porcentaje (0-1) de tiza borrada a partir del cual la pizarra se termina de limpiar sola.
@export_range(0.5, 1.0) var auto_finish_ratio: float = 0.93
@export var erase_sfx: AudioStream = preload("res://assets/audio/sfx/chalk_erase.ogg")
@export var done_sfx: AudioStream = preload("res://assets/audio/sfx/task_done.ogg")
var _image: Image
var _texture: ImageTexture
var _total: int = 0
var _remaining: int = 0
var _done: bool = false
var _closing: bool = false
var _holding: bool = false
## Segundos hasta el siguiente «frotado» audible (no suena en cada fotograma).
var _rub_cooldown: float = 0.0
var _last_pos: Vector2 = Vector2(-1.0, -1.0)
var _dust: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _root: Control
var _dim: ColorRect
var _holder: Control
var _chalk_rect: TextureRect
var _fx: Control
var _eraser: Control
var _title: Label
var _hint: Label
var _bar_fill: ColorRect
var _percent: Label
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


static func present(host: Node) -> ChalkboardMinigame:
	var game: ChalkboardMinigame = ChalkboardMinigame.new()
	host.add_child(game)
	return game


func _ready() -> void:
	add_to_group(&"glitch_quiet") # Sin glitches ambientales mientras se ve.
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_image = CHALK_TEXTURE.get_image()
	_image.convert(Image.FORMAT_RGBA8)
	_texture = ImageTexture.create_from_image(_image)
	_count_chalk()
	_build()
	_prev_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_eraser.position = SCREEN * 0.5
	_animate_in()


func _exit_tree() -> void:
	Input.mouse_mode = _prev_mouse_mode


func _count_chalk() -> void:
	_total = 0
	for y: int in _image.get_height():
		for x: int in _image.get_width():
			if _image.get_pixel(x, y).a > 0.0:
				_total += 1
	_remaining = _total


# ------------------------------------------------------------- Construcción

func _build() -> void:
	_root = Control.new()
	_root.theme = MAIN_THEME
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.03, 0.02, 0.78)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_dim)

	var board_size: Vector2 = Vector2(CLEAN_TEXTURE.get_size()) * SCALE
	var frame_pad: float = 20.0
	var frame_size: Vector2 = board_size + Vector2.ONE * frame_pad * 2.0
	var frame_pos: Vector2 = Vector2((SCREEN.x - frame_size.x) * 0.5, 96.0)
	_holder = Control.new()
	_holder.position = frame_pos
	_holder.size = frame_size
	_holder.pivot_offset = frame_size * 0.5
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_holder)
	_build_frame(frame_size, frame_pad)
	var board: TextureRect = _texture_rect(CLEAN_TEXTURE, board_size)
	board.position = Vector2.ONE * frame_pad
	_holder.add_child(board)
	_chalk_rect = _texture_rect(_texture, board_size)
	_chalk_rect.position = Vector2.ONE * frame_pad
	_holder.add_child(_chalk_rect)
	_fx = _DustLayer.new(self)
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fx)

	_title = _label(tr("CHALK_TITLE"), 44, GOLD)
	_title.position = Vector2(0.0, 26.0)
	_title.size = Vector2(SCREEN.x, 56.0)
	_root.add_child(_title)
	_hint = _label(tr("CHALK_HINT"), 26, INK)
	_hint.position = Vector2(0.0, 632.0)
	_hint.size = Vector2(SCREEN.x, 36.0)
	_root.add_child(_hint)
	# Barra de progreso (tiza que se va quitando).
	var bar_size: Vector2 = Vector2(420.0, 16.0)
	var bar_pos: Vector2 = Vector2((SCREEN.x - bar_size.x) * 0.5, 676.0)
	_rect(_root, bar_pos - Vector2(3, 3), bar_size + Vector2(6, 6), FRAME_DARK)
	_rect(_root, bar_pos, bar_size, Color("2c1a0c"))
	_bar_fill = _rect(_root, bar_pos, Vector2(0.0, bar_size.y), GOLD)
	_percent = _label("0 %", 22, INK)
	_percent.position = Vector2(bar_pos.x + bar_size.x + 14.0, bar_pos.y - 8.0)
	_percent.size = Vector2(120.0, 30.0)
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_root.add_child(_percent)
	_eraser = _build_eraser()
	_root.add_child(_eraser)


func _rect(parent: Control, pos: Vector2, rect_size: Vector2, color: Color) -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.position = pos
	r.size = rect_size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _texture_rect(texture: Texture2D, rect_size: Vector2) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = texture
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = rect_size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _label(text: String, font_size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", FRAME_DARK)
	l.add_theme_constant_override(&"outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Marco de madera en pixel art minimalista (píxeles de 4 px): contorno oscuro, luz arriba/izquierda,
## sombra abajo/derecha, cuatro vetas, clavos en las esquinas y una repisa con tizas.
func _build_frame(frame_size: Vector2, pad: float) -> void:
	var px: float = 4.0
	_rect(_holder, Vector2.ZERO, frame_size, FRAME_DARK)
	_rect(_holder, Vector2(px, px), frame_size - Vector2(px, px) * 2.0, FRAME_WOOD)
	_rect(_holder, Vector2(px, px), Vector2(frame_size.x - px * 2.0, px), FRAME_LIGHT)
	_rect(_holder, Vector2(px, px), Vector2(px, frame_size.y - px * 2.0), FRAME_LIGHT)
	_rect(_holder, Vector2(px, frame_size.y - px * 2.0), Vector2(frame_size.x - px * 2.0, px), FRAME_SHADE)
	_rect(_holder, Vector2(frame_size.x - px * 2.0, px), Vector2(px, frame_size.y - px * 2.0), FRAME_SHADE)
	# Línea oscura alrededor de la pizarra (el hueco del marco).
	_rect(_holder, Vector2(pad - px, pad - px), frame_size - Vector2(pad - px, pad - px) * 2.0, FRAME_DARK)
	# Vetas: trazos cortos y claros en la madera.
	var grain: Array[Vector4] = [Vector4(120, 6, 36, 4), Vector4(520, 10, 28, 4), Vector4(900, 6, 44, 4), Vector4(300, frame_size.y - 14.0, 40, 4),
			Vector4(760, frame_size.y - 14.0, 28, 4), Vector4(6, 120, 4, 30), Vector4(10, 300, 4, 24), Vector4(frame_size.x - 14.0, 200, 4, 34),
			Vector4(frame_size.x - 10.0, 340, 4, 22)]
	for g: Vector4 in grain:
		_rect(_holder, Vector2(g.x, g.y), Vector2(g.z, g.w), FRAME_LIGHT.darkened(0.12))
	# Clavos en las cuatro esquinas.
	for corner: Vector2 in [Vector2(8, 8), Vector2(frame_size.x - 16.0, 8), Vector2(8, frame_size.y - 16.0), Vector2(frame_size.x - 16.0, frame_size.y - 16.0)]:
		_rect(_holder, corner, Vector2(8, 8), FRAME_DARK)
		_rect(_holder, corner + Vector2(0, 0), Vector2(4, 4), FRAME_SHADE)
	# Repisa de las tizas bajo el marco.
	var tray: Vector2 = Vector2(frame_size.x * 0.62, 16.0)
	var tray_pos: Vector2 = Vector2((frame_size.x - tray.x) * 0.5, frame_size.y)
	_rect(_holder, tray_pos, tray, FRAME_DARK)
	_rect(_holder, tray_pos + Vector2(px, 0), tray - Vector2(px * 2.0, px), FRAME_WOOD)
	_rect(_holder, tray_pos + Vector2(px, 0), Vector2(tray.x - px * 2.0, px), FRAME_LIGHT)
	for i: int in 3:
		var chalk: Color = [Color("f3f1e6"), Color("f5d66e"), Color("f0a8be")][i]
		_rect(_holder, tray_pos + Vector2(tray.x * 0.2 + float(i) * 40.0, -4.0), Vector2(24, 8), FRAME_DARK)
		_rect(_holder, tray_pos + Vector2(tray.x * 0.2 + float(i) * 40.0 + 4.0, -4.0), Vector2(16, 4), chalk)


## Borrador: el sprite del juego (madera arriba, fieltro abajo). Su centro es el puntero.
func _build_eraser() -> Control:
	var holder: Control = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size_px: Vector2 = Vector2(ERASER_TEXTURE.get_size()) * SCALE
	holder.size = size_px
	holder.pivot_offset = size_px * 0.5
	var shadow: TextureRect = _texture_rect(ERASER_TEXTURE, size_px)
	shadow.modulate = Color(0, 0, 0, 0.3)
	shadow.position = Vector2(8, 12)
	holder.add_child(shadow)
	holder.add_child(_texture_rect(ERASER_TEXTURE, size_px))
	return holder


# ------------------------------------------------------------- Entrada / salida

func _animate_in() -> void:
	_dim.modulate.a = 0.0
	_holder.modulate.a = 0.0
	_holder.scale = Vector2(0.9, 0.9)
	_holder.position.y += 40.0
	_title.modulate.a = 0.0
	_hint.modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_dim, "modulate:a", 1.0, 0.3)
	tween.tween_property(_holder, "modulate:a", 1.0, 0.25)
	tween.tween_property(_holder, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_holder, "position:y", _holder.position.y - 40.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_title, "modulate:a", 1.0, 0.3).set_delay(0.2)
	tween.tween_property(_hint, "modulate:a", 1.0, 0.3).set_delay(0.35)


func _close() -> void:
	if _closing:
		return
	_closing = true
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_root, "modulate:a", 0.0, 0.35)
	tween.tween_property(_holder, "scale", Vector2(1.04, 1.04), 0.35)
	await tween.finished
	finished.emit()
	queue_free()


# ------------------------------------------------------------- Entrada del ratón

func _input(event: InputEvent) -> void:
	if _closing:
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_holding = button.pressed and not _done
		_last_pos = Vector2(-1.0, -1.0)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(Interactable.INTERACT_ACTION):
		get_viewport().set_input_as_handled() # La E no debe llegar al Interactable de debajo.


func _process(delta: float) -> void:
	var mouse: Vector2 = _root.get_local_mouse_position()
	_eraser.position = _eraser.position.lerp(mouse - _eraser.size * 0.5, 1.0 - exp(-40.0 * delta))
	var pressed: bool = _holding and not _done
	_eraser.scale = _eraser.scale.lerp(Vector2(0.94, 0.94) if pressed else Vector2.ONE, 1.0 - exp(-18.0 * delta))
	_rub_cooldown -= delta
	if pressed:
		_erase_towards(mouse)
	_update_dust(delta)
	_fx.queue_redraw()


## Borra por todos los puntos del trazo entre el último punto y el actual (sin dejar huecos).
func _erase_towards(mouse: Vector2) -> void:
	var local: Vector2 = (mouse - _chalk_rect.global_position) / SCALE
	var from: Vector2 = local if _last_pos.x < 0.0 else _last_pos
	var distance: float = from.distance_to(local)
	var steps: int = maxi(1, int(distance / 6.0))
	var erased_any: bool = false
	for i: int in range(1, steps + 1):
		if _stamp(from.lerp(local, float(i) / float(steps))):
			erased_any = true
	_last_pos = local
	if erased_any:
		_texture.update(_image)
		_spawn_dust(mouse, mini(4, 1 + steps))
		if erase_sfx != null and _rub_cooldown <= 0.0:
			_rub_cooldown = 0.13
			AudioManager.play_sfx(erase_sfx, -12.0, 1.0, 0.12)
		progress_changed.emit(get_progress())
		_update_bar()
		if get_progress() >= auto_finish_ratio:
			_finish()


## Pasada del borrador en `center` (px de la pizarra). Devuelve true si quitó algo de tiza.
func _stamp(center: Vector2) -> bool:
	var x0: int = maxi(0, int(center.x) - ERASER_SIZE.x / 2)
	var y0: int = maxi(0, int(center.y) - ERASER_SIZE.y / 2)
	var x1: int = mini(_image.get_width(), int(center.x) + ERASER_SIZE.x / 2)
	var y1: int = mini(_image.get_height(), int(center.y) + ERASER_SIZE.y / 2)
	var changed: bool = false
	for y: int in range(y0, y1):
		for x: int in range(x0, x1):
			var c: Color = _image.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			c.a *= (1.0 - ERASE_STRENGTH)
			if c.a < 0.2:
				c.a = 0.0
				_remaining -= 1
			_image.set_pixel(x, y, c)
			changed = true
	return changed


func get_progress() -> float:
	return 1.0 - float(_remaining) / float(maxi(_total, 1))


func _update_bar() -> void:
	var ratio: float = clampf(get_progress() / auto_finish_ratio, 0.0, 1.0)
	_bar_fill.size.x = 420.0 * ratio
	_percent.text = "%d %%" % int(ratio * 100.0)


# ------------------------------------------------------------- Final

func _finish() -> void:
	if _done:
		return
	_done = true
	_holding = false
	if done_sfx != null:
		AudioManager.play_sfx(done_sfx)
	_bar_fill.size.x = 420.0
	_percent.text = "100 %"
	_hint.modulate.a = 0.0
	# El resto de la tiza se desvanece solo con una nube de polvo.
	for i: int in 3:
		_spawn_dust(_chalk_rect.global_position + Vector2(_rng.randf_range(0.2, 0.8), _rng.randf_range(0.2, 0.8)) * _chalk_rect.size, 14)
	var tween: Tween = create_tween()
	tween.tween_property(_chalk_rect, "modulate:a", 0.0, 0.5)
	tween.parallel().tween_property(_eraser, "modulate:a", 0.0, 0.4)
	_title.text = tr("CHALK_DONE")
	var pop: Tween = create_tween()
	pop.tween_property(_title, "scale", Vector2(1.15, 1.15), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(_title, "scale", Vector2.ONE, 0.25)
	_title.pivot_offset = _title.size * 0.5
	await tween.finished
	await get_tree().create_timer(0.9).timeout
	_close()


# ------------------------------------------------------------- Polvo

func _spawn_dust(at: Vector2, count: int) -> void:
	for i: int in count:
		if _dust.size() > 260:
			return
		_dust.append({
			"pos": at + Vector2(_rng.randf_range(-ERASER_SIZE.x, ERASER_SIZE.x) * 0.9, _rng.randf_range(-6.0, ERASER_SIZE.y)),
			"vel": Vector2(_rng.randf_range(-40.0, 40.0), _rng.randf_range(-30.0, 25.0)),
			"life": _rng.randf_range(0.5, 1.1),
			"age": 0.0,
			"size": float(_rng.randi_range(1, 3)) * 3.0,
			"color": DUST_COLORS[_rng.randi() % DUST_COLORS.size()],
		})


func _update_dust(delta: float) -> void:
	for i: int in range(_dust.size() - 1, -1, -1):
		var d: Dictionary = _dust[i]
		d["age"] = float(d["age"]) + delta
		if float(d["age"]) >= float(d["life"]):
			_dust.remove_at(i)
			continue
		var vel: Vector2 = d["vel"]
		vel.y += 140.0 * delta
		vel.x *= 1.0 - 1.5 * delta
		d["vel"] = vel
		d["pos"] = (d["pos"] as Vector2) + vel * delta


## Capa donde se dibuja el polvo (cuadraditos del tamaño de un píxel de la pizarra, que se desvanecen).
class _DustLayer extends Control:
	var game: ChalkboardMinigame

	func _init(owner_game: ChalkboardMinigame) -> void:
		game = owner_game

	func _draw() -> void:
		for d: Dictionary in game._dust:
			var fade: float = 1.0 - float(d["age"]) / float(d["life"])
			var color: Color = d["color"]
			color.a = fade * 0.8
			var s: float = float(d["size"])
			var p: Vector2 = ((d["pos"] as Vector2) / 3.0).floor() * 3.0
			draw_rect(Rect2(p, Vector2(s, s)), color)
