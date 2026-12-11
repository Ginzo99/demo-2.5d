class_name PickupItem
extends Interactable
## Objeto que se puede coger (ItemData). Si es coleccionable muestra su primer plano en POV
## con el diálogo debajo (ItemViewer) y pasa al álbum del inventario.
## Se construye solo: si no tiene hijos visuales/colisión crea un Sprite3D con el icono,
## un destello y un área esférica. Si ya se cogió en esta partida, desaparece al cargar.

signal picked_up(item: ItemData)

const FLAG_PREFIX: String = "picked_"

@export var item: ItemData
## true: tumbado sobre la superficie. false: de pie mirando a cámara.
@export var lying_flat: bool = true
## Ancho del objeto en el mundo (m).
@export var world_width: float = 0.32
## Radio del área de interacción (m).
@export var interact_radius: float = 0.85
## Sin sombreado: se lee bien aunque esté en una zona oscura.
@export var unshaded: bool = true
@export var sparkle: bool = true
@export var sparkle_color: Color = Color(1.0, 0.93, 0.6)
@export var pickup_sfx: AudioStream = preload("res://assets/audio/sfx/pickup.ogg")
## true: el objeto no se ve en el mapa; se encuentra al examinar el mueble/zona (taquilla...).
@export var hidden_in_world: bool = false
## Líneas previas al hallazgo (lo que dice Evan al examinar), antes de coger el objeto.
@export var pre_lines: PackedStringArray = PackedStringArray()
## true: si el objeto ya tiene su propio sprite/modelo hijo, se le añade el destello y desaparece
## con la misma animación al cogerlo (p. ej. una barra en el cesto de la panadería).
@export var animate_own_visual: bool = false
## true: al cogerlo, el objeto va en arco hasta las manos de Evan antes de desaparecer.
@export var fly_to_player: bool = false

var _visual: Node3D


func _init() -> void:
	prompt_text = "PROMPT_TAKE"
	use_default_sfx = false # Suena pickup_sfx (o interact.ogg si no hay) al recogerlo.
	prompt_offset = Vector3(0.0, 0.9, 0.0)


func _ready() -> void:
	if item == null:
		push_error("PickupItem '%s': falta asignar `item`." % name)
		queue_free()
		return
	if SaveManager.get_flag(FLAG_PREFIX + item.id, false) == true or \
			(item.is_collectible() and Inventory.has_item(item.id)):
		queue_free()
		return
	_build_visual() # Antes de super._ready(): el prompt no cuenta como visual propio.
	_ensure_collision()
	super._ready()
	interacted.connect(_on_interacted)


func _on_interacted(player: PlayerController) -> void:
	enabled = false
	if not pre_lines.is_empty():
		var intro: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
		if intro != null and intro.start_dialogue(DialogueBox.build_lines(pre_lines, item.speaker), self):
			await intro.dialogue_finished
	SaveManager.set_flag(FLAG_PREFIX + item.id, true)
	Inventory.add_item(item.id)
	if item.pov_image != null:
		pass # Con primer plano: suena el obturador de la «foto» en ItemViewer.
	elif pickup_sfx != null:
		AudioManager.play_sfx(pickup_sfx)
	elif ResourceLoader.exists(DEFAULT_SFX_PATH):
		AudioManager.play_sfx(load(DEFAULT_SFX_PATH) as AudioStream, interact_volume_db, 1.15)
	if _visual != null and fly_to_player and player != null:
		await _fly_to(player)
	elif _visual != null:
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(_visual, "position:y", _visual.position.y + 0.25, 0.25)
		tw.tween_property(_visual, "scale", Vector3.ZERO, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	var host: Node = get_tree().current_scene
	if item.pov_image != null:
		var viewer: ItemViewer = ItemViewer.present(host, item, item.pickup_lines, true, self)
		await viewer.finished
	else:
		var box: DialogueBox = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
		if box != null and box.start_dialogue(DialogueBox.build_lines(item.pickup_lines, item.speaker), self):
			await box.dialogue_finished
	picked_up.emit(item)
	InventoryUI.notify_item(item)
	queue_free()


## Evan mira el objeto y este sube en arco hasta sus manos, donde se encoge (lo guarda).
func _fly_to(player: PlayerController) -> void:
	var dx: float = global_position.x - player.global_position.x
	if absf(dx) > 0.05:
		player.face(PlayerController.FACING_SIDE, dx < 0.0)
	for child: Node in _visual.get_children():
		if child.name == "Sparkle":
			child.queue_free()
	var from: Vector3 = _visual.global_position
	var to: Vector3 = player.global_position + Vector3(0.0, 0.95, 0.12)
	var peak: Vector3 = (from + to) * 0.5 + Vector3(0.0, 0.35, 0.0)
	var base_scale: Vector3 = _visual.scale
	var tw: Tween = create_tween()
	tw.tween_property(_visual, "scale", base_scale * 1.15, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_visual, "global_position", peak, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_visual, "global_position", to, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_visual, "scale", Vector3.ZERO, 0.12)
	await tw.finished


func _build_visual() -> void:
	if hidden_in_world:
		return
	for child: Node in get_children():
		if child is VisualInstance3D:
			# Ya tiene su propio modelo/sprite en la escena.
			if animate_own_visual:
				_visual = child as Node3D
				if sparkle:
					_add_sparkle()
			return
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	if item.icon != null:
		var sprite: Sprite3D = Sprite3D.new()
		sprite.name = "Icon"
		sprite.texture = item.icon
		sprite.pixel_size = world_width / float(item.icon.get_width())
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		sprite.shaded = not unshaded
		sprite.modulate = Color(0.9, 0.88, 0.85) if unshaded else Color.WHITE
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		if lying_flat:
			sprite.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			sprite.position.y = 0.006
		else:
			sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			sprite.position.y = world_width * 0.5
		_visual.add_child(sprite)
	if sparkle:
		_add_sparkle()


## Destello intermitente (estrellita de 4 puntas) para que se vea que se puede coger.
func _add_sparkle() -> void:
	var s: Sprite3D = Sprite3D.new()
	s.name = "Sparkle"
	s.texture = _make_star_texture()
	s.pixel_size = 0.012
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.modulate = sparkle_color
	s.position = Vector3(world_width * 0.3, 0.12, 0.0)
	s.scale = Vector3.ZERO
	_visual.add_child(s)
	var tw: Tween = create_tween().set_loops()
	tw.tween_interval(0.9)
	tw.tween_property(s, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "scale", Vector3.ZERO, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(1.4)


func _make_star_texture() -> ImageTexture:
	var img: Image = Image.create(9, 9, false, Image.FORMAT_RGBA8)
	for i: int in 9:
		var a: float = 1.0 - absf(float(i) - 4.0) / 5.0
		img.set_pixel(4, i, Color(1.0, 1.0, 1.0, a))
		img.set_pixel(i, 4, Color(1.0, 1.0, 1.0, a))
	img.set_pixel(3, 3, Color(1.0, 1.0, 1.0, 0.5))
	img.set_pixel(5, 5, Color(1.0, 1.0, 1.0, 0.5))
	img.set_pixel(3, 5, Color(1.0, 1.0, 1.0, 0.5))
	img.set_pixel(5, 3, Color(1.0, 1.0, 1.0, 0.5))
	return ImageTexture.create_from_image(img)


func _ensure_collision() -> void:
	for child: Node in get_children():
		if child is CollisionShape3D:
			return
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = interact_radius
	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = shape
	add_child(col)
