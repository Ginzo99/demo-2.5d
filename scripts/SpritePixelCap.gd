class_name SpritePixelCap
extends Node
## Limita el detalle de los personajes de sprite: ninguno se ve con píxeles más finos que el
## protagonista. Lo crea PixelArtRenderer; afecta a los Sprite3D/AnimatedSprite3D iluminados y con
## recorte alfa (personajes) que no pertenezcan al Player.

const SHADER: Shader = preload("res://assets/shaders/sprite_pixel_cap.gdshader")

## Viewport de baja resolución donde se dibuja el 3D.
var render_view: SubViewport
var camera: Camera3D

var _sprites: Dictionary[SpriteBase3D, ShaderMaterial] = {}


func _ready() -> void:
	process_priority = 1001 # Después de las animaciones y de copiar la cámara.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	_scan.call_deferred()


func _scan() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	for node: Node in scene.find_children("*", "SpriteBase3D", true, false):
		_register(node as SpriteBase3D)


func _on_node_added(node: Node) -> void:
	if node is SpriteBase3D:
		_register.call_deferred(node)


func _register(sprite: SpriteBase3D) -> void:
	if sprite == null or not is_instance_valid(sprite) or _sprites.has(sprite):
		return
	if not sprite.shaded or sprite.alpha_cut == SpriteBase3D.ALPHA_CUT_DISABLED:
		return
	if sprite.billboard != BaseMaterial3D.BILLBOARD_DISABLED or sprite.material_override != null:
		return
	var parent: Node = sprite.get_parent()
	while parent != null:
		if parent is PlayerController:
			return
		parent = parent.get_parent()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	_sprites[sprite] = material
	# Se da de baja al salir del árbol (si se libera, el diccionario tipado ya no puede borrarlo).
	sprite.tree_exiting.connect(_unregister.bind(sprite), CONNECT_ONE_SHOT)


func _unregister(sprite: SpriteBase3D) -> void:
	_sprites.erase(sprite)


func _process(_delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as Node3D
	if camera == null or render_view == null or player == null or render_view.size.y <= 0:
		return
	var forward: Vector3 = -camera.global_basis.z
	var player_depth: float = (player.global_position + Vector3.UP * 0.9 - camera.global_position).dot(forward)
	var focal: float = float(render_view.size.y) * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)
	# Tamaño en el mundo de un píxel de pantalla a la altura del protagonista.
	var player_pixel: float = maxf(player_depth, 0.1) / focal
	for sprite: Variant in _sprites.keys():
		if not is_instance_valid(sprite):
			continue
		_update(sprite as SpriteBase3D, forward, player_depth, player_pixel)


func _update(sprite: SpriteBase3D, forward: Vector3, player_depth: float, player_pixel: float) -> void:
	if not sprite.is_visible_in_tree():
		return
	var texture: Texture2D = _texture_of(sprite)
	var depth: float = (sprite.global_position - camera.global_position).dot(forward)
	# Solo hace falta si está más cerca de la cámara que el protagonista.
	var cell: float = 1.0
	if depth < player_depth:
		cell = maxf(player_pixel / maxf(sprite.pixel_size * absf(sprite.global_basis.get_scale().y), 0.0001), 1.0)
	if texture == null or cell <= 1.0:
		if sprite.material_override == _sprites[sprite]:
			sprite.material_override = null
		return
	var material: ShaderMaterial = _sprites[sprite]
	material.set_shader_parameter("tex", texture)
	material.set_shader_parameter("cell", cell)
	sprite.material_override = material


func _texture_of(sprite: SpriteBase3D) -> Texture2D:
	var texture: Texture2D = null
	if sprite is Sprite3D:
		texture = (sprite as Sprite3D).texture
	elif sprite is AnimatedSprite3D:
		var animated: AnimatedSprite3D = sprite as AnimatedSprite3D
		if animated.sprite_frames != null:
			texture = animated.sprite_frames.get_frame_texture(animated.animation, animated.frame)
	if texture is AtlasTexture:
		return (texture as AtlasTexture).atlas
	return texture
