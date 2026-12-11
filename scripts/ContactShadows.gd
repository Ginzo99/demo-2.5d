class_name ContactShadows
extends Node
## Sombras de contacto pixeladas bajo los sprites 2D (personajes, NPCs, macetas, objetos de pie)
## para que «pisen» el suelo 3D en vez de flotar. Las crea LevelRoot al cargar el nivel.
## · Solo sprites verticales cuyo borde inferior está a menos de `max_gap` de una superficie
##   (rayo hacia abajo): los pósters de pared y los papeles tumbados se ignoran.
## · La sombra cuelga del nodo que se mueve (el personaje), sigue su visibilidad y no salta
##   con el sprite (los saltitos de sorpresa dejan la sombra en el suelo, como debe ser).
## · Textura diminuta con filtro Nearest y anillos de alfa escalonados: encaja con el pixel-art.
## Para excluir un sprite: meta `no_contact_shadow` = true. Para forzarlo: grupo `contact_shadow`.

const FORCE_GROUP: StringName = &"contact_shadow"
const SKIP_META: StringName = &"no_contact_shadow"
const TEX_SIZE: Vector2i = Vector2i(16, 8)

@export var enabled: bool = true
@export_range(0.0, 1.0) var opacity: float = 0.62
@export var color: Color = Color(0.09, 0.06, 0.07)
## Ancho de la sombra respecto al ancho visible del sprite.
@export_range(0.2, 1.5) var width_scale: float = 0.78
## Profundidad (z) respecto al ancho.
@export_range(0.1, 1.0) var depth_ratio: float = 0.55
## Desplaza la sombra hacia la cámara (fracción de su profundidad) para que asome delante de los pies.
@export_range(0.0, 0.5) var toward_camera: float = 0.3
@export var min_width: float = 0.28
@export var max_width: float = 1.4
## Distancia máxima entre el pie del sprite y la superficie para considerarlo «apoyado».
@export var max_gap: float = 0.22
## Altura mínima del sprite (m) para tener sombra (descarta pegatinas, iconos...).
@export var min_height: float = 0.25
## Separación sobre el suelo para evitar parpadeos de profundidad.
@export var lift: float = 0.02

static var _texture: ImageTexture

var _material: StandardMaterial3D
## sprite -> sombra
var _shadows: Dictionary = {}
var _pending: Array = []


func _ready() -> void:
	if not enabled:
		return
	_material = _make_material()
	var level: Node = get_parent()
	get_tree().node_added.connect(_on_node_added)
	# Esperar a que el nivel haya colocado a todo el mundo (y a que exista la física).
	await get_tree().physics_frame
	await get_tree().physics_frame
	for node: Node in level.find_children("*", "SpriteBase3D", true, false):
		_consider(node as SpriteBase3D)


func _on_node_added(node: Node) -> void:
	if node is SpriteBase3D and get_parent().is_ancestor_of(node):
		_pending.append(node as SpriteBase3D)


func _process(_delta: float) -> void:
	if not _pending.is_empty():
		var batch: Array = _pending.duplicate()
		_pending.clear()
		for entry: Variant in batch:
			if is_instance_valid(entry):
				_consider(entry as SpriteBase3D)
	# Ojo: sprite o sombra pueden haberse liberado (p. ej. un objeto recogido): comprobar ANTES de usarlos
	# o convertirlos (convertir un objeto liberado es un error de script).
	for key: Variant in _shadows.keys():
		var value: Variant = _shadows[key]
		if not is_instance_valid(key) or not is_instance_valid(value):
			_shadows.erase(key)
			if is_instance_valid(value):
				(value as Node).queue_free()
			continue
		(value as Node3D).visible = (key as SpriteBase3D).is_visible_in_tree()


func _consider(sprite: SpriteBase3D) -> void:
	if _shadows.has(sprite) or not sprite.is_inside_tree():
		return
	if sprite.has_meta(SKIP_META) and bool(sprite.get_meta(SKIP_META)):
		return
	var forced: bool = sprite.is_in_group(FORCE_GROUP)
	var basis: Basis = sprite.global_transform.basis
	# Solo sprites de pie (ni tumbados ni en billboard libre).
	if not forced and (absf(basis.y.normalized().y) < 0.9 or sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED):
		return
	var box: AABB = _visible_box(sprite)
	if box.size.y * basis.get_scale().y < min_height and not forced:
		return
	var foot_local: Vector3 = Vector3(box.position.x + box.size.x * 0.5, box.position.y, 0.0)
	var foot: Vector3 = sprite.to_global(foot_local)
	var floor_y: float = _floor_below(foot)
	if is_nan(floor_y):
		return
	if not forced and foot.y - floor_y > max_gap:
		return
	var width: float = clampf(box.size.x * basis.get_scale().x * width_scale, min_width, max_width)
	var anchor: Node3D = _anchor_for(sprite)
	var shadow: MeshInstance3D = MeshInstance3D.new()
	shadow.name = "ContactShadow"
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(width, width * depth_ratio)
	shadow.mesh = quad
	shadow.material_override = _material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	anchor.add_child(shadow)
	# El suelo visible suele estar algo por encima de su colisión: usar el pie del sprite si queda más alto.
	var ground_y: float = maxf(floor_y, minf(foot.y, floor_y + max_gap))
	var forward: Vector3 = Vector3.ZERO
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		var to_cam: Vector3 = cam.global_position - foot
		to_cam.y = 0.0
		if to_cam.length() > 0.01:
			forward = to_cam.normalized() * width * depth_ratio * toward_camera
	shadow.global_transform = Transform3D(Basis.IDENTITY, Vector3(foot.x, ground_y + lift, foot.z) + forward)
	print_verbose("ContactShadow %s foot=%.3f floor=%.3f" % [sprite.get_path(), foot.y, floor_y])
	shadow.visible = sprite.is_visible_in_tree()
	_shadows[sprite] = shadow


## Caja de los píxeles visibles (sin el margen transparente de la textura), en espacio local.
func _visible_box(sprite: SpriteBase3D) -> AABB:
	var box: AABB = sprite.get_aabb()
	var tex: Texture2D = _current_texture(sprite)
	if tex == null:
		return box
	var img: Image = tex.get_image()
	if img == null:
		return box
	if img.is_compressed():
		img = img.duplicate() as Image
		if img.decompress() != OK:
			return box
	var used: Rect2i = img.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return box
	var full: Vector2 = Vector2(img.get_size())
	# get_aabb cubre toda la textura: recortar por la parte usada (y invertida: 0 arriba en la imagen).
	var x0: float = box.position.x + box.size.x * float(used.position.x) / full.x
	var x1: float = box.position.x + box.size.x * float(used.end.x) / full.x
	var y_top: float = box.end.y - box.size.y * float(used.position.y) / full.y
	var y_bot: float = box.end.y - box.size.y * float(used.end.y) / full.y
	return AABB(Vector3(x0, y_bot, box.position.z), Vector3(x1 - x0, y_top - y_bot, box.size.z))


func _current_texture(sprite: SpriteBase3D) -> Texture2D:
	if sprite is Sprite3D:
		var s: Sprite3D = sprite as Sprite3D
		if s.hframes > 1 or s.vframes > 1 or s.region_enabled:
			return null # Hojas de sprites: vale con la caja completa.
		return s.texture
	if sprite is AnimatedSprite3D:
		var a: AnimatedSprite3D = sprite as AnimatedSprite3D
		if a.sprite_frames != null and a.sprite_frames.has_animation(a.animation):
			return a.sprite_frames.get_frame_texture(a.animation, a.frame)
	return null


func _floor_below(point: Vector3) -> float:
	var space: PhysicsDirectSpaceState3D = get_viewport().find_world_3d().direct_space_state
	if space == null:
		return NAN
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			point + Vector3.UP * 0.3, point + Vector3.DOWN * 1.0)
	query.collide_with_areas = false
	# No chocar con el propio personaje (cápsula del Player o de los NPC).
	var exclude: Array[RID] = []
	var hit: Dictionary = space.intersect_ray(query)
	# Si el rayo topa con un cuerpo «de personaje», reintentar ignorándolo.
	var tries: int = 0
	while not hit.is_empty() and hit.collider is CharacterBody3D and tries < 3:
		exclude.append((hit.collider as CollisionObject3D).get_rid())
		query.exclude = exclude
		hit = space.intersect_ray(query)
		tries += 1
	return NAN if hit.is_empty() else (hit.position as Vector3).y


## Nodo que se mueve con el personaje: si el sprite cuelga de un «Visual» (que salta o se aplasta),
## la sombra va en el padre de ese Visual para quedarse en el suelo.
func _anchor_for(sprite: SpriteBase3D) -> Node3D:
	var parent: Node3D = sprite.get_parent() as Node3D
	if parent == null:
		return sprite
	if parent.name == &"Visual" and parent.get_parent() is Node3D:
		return parent.get_parent() as Node3D
	return parent


func _make_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _shadow_texture()
	mat.albedo_color = Color(color.r, color.g, color.b, opacity)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.disable_receive_shadows = true
	mat.render_priority = -1
	return mat


## Óvalo de 16×8 px con tres escalones de opacidad (sin degradado suave: estilo pixel-art).
static func _shadow_texture() -> ImageTexture:
	if _texture != null:
		return _texture
	var img: Image = Image.create(TEX_SIZE.x, TEX_SIZE.y, false, Image.FORMAT_RGBA8)
	for y: int in TEX_SIZE.y:
		for x: int in TEX_SIZE.x:
			var nx: float = (float(x) + 0.5) / float(TEX_SIZE.x) * 2.0 - 1.0
			var ny: float = (float(y) + 0.5) / float(TEX_SIZE.y) * 2.0 - 1.0
			var d: float = sqrt(nx * nx + ny * ny)
			var a: float = 0.0
			if d < 0.55:
				a = 1.0
			elif d < 0.8:
				a = 0.62
			elif d < 1.0:
				a = 0.28
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_texture = ImageTexture.create_from_image(img)
	return _texture
