class_name ItemViewer
extends CanvasLayer
## Primer plano de un objeto en primera persona (ItemData.pov_image) con el diálogo debajo.
## Se crea solo: `ItemViewer.present(host, item, lines, is_new)` y `await viewer.finished`.
## Va justo por debajo del DialogueBox (capa 100) para que el texto quede encima.

signal finished

const LAYER: int = 99
const IMAGE_SIZE: Vector2 = Vector2(816.0, 456.0)
const FRAME: float = 8.0
const IMAGE_TOP: float = 52.0
const BANNER_TOP: float = 8.0
const GOLD: Color = Color("f2c14e")
const PAPER: Color = Color(0.976, 0.953, 0.894)
const INK: Color = Color("2b2d42")
## Primera vez que sale la imagen (al recogerlo): disparo de cámara con flash.
const SHUTTER_SFX: AudioStream = preload("res://assets/audio/sfx/camera_shutter.ogg")
## Al volver a verlo desde el inventario.
const REVIEW_SFX: AudioStream = preload("res://assets/audio/sfx/pickup.ogg")

var item: ItemData
var lines: PackedStringArray = PackedStringArray()
var is_new: bool = false
var focus_node: Node3D

var _dim: ColorRect
var _frame: Control
var _banner: Label
var _flash: ColorRect


## Muestra el objeto, lanza el diálogo y se libera al terminar (emite `finished`).
static func present(host: Node, show_item: ItemData, show_lines: PackedStringArray,
		new_find: bool, focus: Node3D = null) -> ItemViewer:
	var viewer: ItemViewer = ItemViewer.new()
	viewer.item = show_item
	viewer.lines = show_lines
	viewer.is_new = new_find
	viewer.focus_node = focus
	host.add_child(viewer)
	viewer._run.call_deferred()
	return viewer


func _ready() -> void:
	add_to_group(&"glitch_quiet") # Sin glitches ambientales mientras se ve.
	layer = LAYER
	_build()


func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.012, 0.01, 0.86)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	var frame_size: Vector2 = IMAGE_SIZE + Vector2(FRAME, FRAME) * 2.0
	_frame = Control.new()
	_frame.size = frame_size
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
	var image: TextureRect = TextureRect.new()
	image.texture = item.pov_image if item != null else null
	image.position = Vector2(FRAME, FRAME)
	image.size = IMAGE_SIZE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_frame.add_child(image)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.97, 0.85, 0.0)
	_flash.position = image.position
	_flash.size = IMAGE_SIZE
	_frame.add_child(_flash)

	# Etiqueta tipo celo sobre el marco: «¡Nuevo coleccionable! · Nº 01 · 1/30».
	_banner = Label.new()
	_banner.text = _banner_text()
	_banner.add_theme_font_size_override(&"font_size", 34)
	_banner.add_theme_color_override(&"font_color", GOLD if is_new else PAPER)
	_banner.add_theme_color_override(&"font_outline_color", Color(0.08, 0.04, 0.02))
	_banner.add_theme_constant_override(&"outline_size", 8)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_banner)
	_layout()
	get_viewport().size_changed.connect(_layout)


## Centra el marco y el rótulo en la pantalla, sea cual sea su proporción.
func _layout() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var top: float = maxf((view.y - 720.0) * 0.5, 0.0)
	_frame.position = Vector2((view.x - _frame.size.x) * 0.5, top + IMAGE_TOP).round()
	_banner.position = Vector2(0.0, top + BANNER_TOP)
	_banner.size = Vector2(view.x, 40.0)


func _banner_text() -> String:
	if item == null:
		return ""
	if not item.is_collectible():
		return tr(item.display_name)
	var total: int = Inventory.get_total_collectibles()
	var number: String = tr("ITEM_NUMBER") % item.number
	if is_new:
		return tr("ITEM_NEW_COLLECTIBLE") % [number, Inventory.get_collectible_count(), total]
	return "%s   ·   %s" % [number, tr(item.display_name)]


func _run() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
	if player != null:
		player.set_can_move(false)
	await _animate_in()
	var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	var speaker: String = item.speaker if item != null else ""
	if box != null and box.start_dialogue(DialogueBox.build_lines(lines, speaker), focus_node):
		await box.dialogue_finished
	else:
		if player != null:
			player.set_can_move(true)
		await get_tree().create_timer(1.5).timeout
	await _animate_out()
	finished.emit()
	queue_free()


func _animate_in() -> Signal:
	_dim.modulate.a = 0.0
	_banner.modulate.a = 0.0
	var banner_y: float = _banner.position.y
	_banner.position.y = banner_y - 38.0
	_frame.modulate.a = 0.0
	_frame.scale = Vector2(0.86, 0.86)
	_frame.rotation_degrees = -4.0
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.25)
	tw.tween_property(_frame, "modulate:a", 1.0, 0.18)
	tw.tween_property(_frame, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_frame, "rotation_degrees", -0.8, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_banner, "modulate:a", 1.0, 0.25).set_delay(0.2)
	tw.tween_property(_banner, "position:y", banner_y, 0.35).set_delay(0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_new:
		# «Foto» del hallazgo: suena el obturador y salta el flash justo cuando aparece la imagen.
		tw.tween_callback(AudioManager.play_sfx.bind(SHUTTER_SFX, -3.0)).set_delay(0.06)
		tw.tween_property(_flash, "color:a", 0.9, 0.05).set_delay(0.12)
		tw.chain().tween_property(_flash, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		AudioManager.play_sfx(REVIEW_SFX, -2.0)
	return tw.finished


func _animate_out() -> Signal:
	var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_dim, "modulate:a", 0.0, 0.25)
	tw.tween_property(_frame, "modulate:a", 0.0, 0.2)
	tw.tween_property(_frame, "position:y", _frame.position.y + 40.0, 0.25)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.15)
	return tw.finished
