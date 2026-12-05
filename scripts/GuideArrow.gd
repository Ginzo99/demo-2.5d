@tool
class_name GuideArrow
extends Node3D
## Flecha roja flotante que señala a dónde ir. Reutilizable: se coloca encima del objetivo y se
## muestra/oculta sola según flags de historia (SaveManager.flag_changed), o a mano con set_shown().
## Siempre visible (atraviesa muebles) y mirando a cámara.

@export_group("Condiciones")
## Visible solo si esta flag es true (vacío = sin condición).
@export var show_when_flag: String = ""
## Oculta si esta flag es true (vacío = sin condición).
@export var hide_when_flag: String = ""
## Ignora las flags y usa set_shown().
@export var manual: bool = false

@export_group("Aspecto")
## Vacío = flecha generada (roja con contorno).
@export var texture: Texture2D:
	set(value):
		texture = value
		_apply_texture()
@export var color: Color = Color(0.93, 0.16, 0.14):
	set(value):
		color = value
		_apply_texture()
@export var pixel_size: float = 0.02:
	set(value):
		pixel_size = value
		if _sprite != null:
			_sprite.pixel_size = value
@export var bob_height: float = 0.12
@export var bob_speed: float = 3.0
## Visible en el editor para colocarla (en juego mandan las condiciones).
@export var preview_in_editor: bool = true

var _sprite: Sprite3D
var _time: float = 0.0
var _shown_manual: bool = false
var _suppressed: bool = false


func _ready() -> void:
	_sprite = Sprite3D.new()
	_sprite.name = "_Arrow"
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.no_depth_test = true
	_sprite.shaded = false
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.render_priority = 10
	_sprite.pixel_size = pixel_size
	_sprite.offset = Vector2(0.0, 10.0) # Punta abajo, en el origen del nodo.
	add_child(_sprite) # Sin owner: no se guarda en la escena.
	_apply_texture()
	if Engine.is_editor_hint():
		_sprite.visible = preview_in_editor
		return
	SaveManager.flag_changed.connect(_on_flag_changed)
	SaveManager.game_loaded.connect(_on_game_loaded)
	_refresh()


func _process(delta: float) -> void:
	if _sprite == null or not _sprite.visible:
		return
	_time += delta
	_sprite.position.y = (sin(_time * bob_speed) * 0.5 + 0.5) * bob_height


## Control manual (con `manual = true`).
func set_shown(value: bool) -> void:
	_shown_manual = value
	_refresh()


## Oculta la flecha aunque sus flags digan que se vea (p. ej. mientras dura una cinemática).
func suppress(value: bool) -> void:
	_suppressed = value
	_refresh()


func is_shown() -> bool:
	return _sprite != null and _sprite.visible


func _refresh() -> void:
	if _sprite == null or Engine.is_editor_hint():
		return
	var shown: bool = _shown_manual
	if not manual:
		shown = true
		if not show_when_flag.is_empty() and SaveManager.get_flag(show_when_flag, false) != true:
			shown = false
		if not hide_when_flag.is_empty() and SaveManager.get_flag(hide_when_flag, false) == true:
			shown = false
	shown = shown and not _suppressed
	if shown and not _sprite.visible:
		_time = 0.0
	_sprite.visible = shown


func _on_flag_changed(key: String, _value: Variant) -> void:
	if key == show_when_flag or key == hide_when_flag:
		_refresh()


func _on_game_loaded(_slot: String) -> void:
	_refresh()


func _apply_texture() -> void:
	if _sprite == null:
		return
	_sprite.texture = texture if texture != null else _make_arrow(color)


## Flecha pixel art 15×20 apuntando hacia abajo: contorno oscuro, cuerpo `c`, brillo arriba.
static func _make_arrow(c: Color) -> ImageTexture:
	var w: int = 15
	var h: int = 20
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var body: Array[Vector2i] = []
	# Astil: columnas 5..9, filas 1..11. Punta: triángulo filas 11..18 (fila 0 y 19 = contorno).
	for y: int in range(1, 12):
		for x: int in range(5, 10):
			body.append(Vector2i(x, y))
	for y: int in range(11, 19):
		var half: int = 6 - (y - 12) if y > 11 else 6
		for x: int in range(7 - half, 7 + half + 1):
			body.append(Vector2i(x, y))
	var outline: Color = Color(0.25, 0.03, 0.04)
	for p: Vector2i in body:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + d
			if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h:
				img.set_pixelv(q, outline)
	for p: Vector2i in body:
		var col: Color = c
		if p.x <= 6 and p.y < 12:
			col = c.lightened(0.3) # Brillo a la izquierda del astil.
		elif p.y >= 14:
			col = c.darkened(0.2)
		img.set_pixelv(p, col)
	return ImageTexture.create_from_image(img)
