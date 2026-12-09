class_name PixelArtRenderer
extends CanvasLayer
## Estilo pixel art 2.5D: el mundo 3D se renderiza a baja resolución en un SubViewport que
## comparte el World3D de la escena y se escala con píxel nítido (Nearest, factor entero).
## La UI (DialogueBox, PauseMenu, FadeOverlay, prompts 2D) sigue a resolución completa.
## Físicas, cámara de juego e input no cambian: solo se sustituye quién dibuja el 3D.

const POST_SHADER: Shader = preload("res://assets/shaders/pixel_post.gdshader")

## Usa el estilo común del juego (ArtStyle) en vez de los valores de abajo.
@export var use_game_style: bool = true
## Exposición de esta escena: es lo único del revelado que cambia entre niveles (<1 = más noche).
@export_range(0.2, 2.0) var mood_exposure: float = 1.0

@export var enabled: bool = true:
	set(value):
		enabled = value
		if is_node_ready():
			_apply_enabled()
## Líneas verticales objetivo del render 3D. 360 → factor 2 a 720p, 3 a 1080p, 4 a 1440p.
## Menos líneas = píxeles más gordos.
@export_range(90, 1080) var target_lines: int = 360:
	set(value):
		target_lines = value
		if is_node_ready():
			_update_scale()
## Cámara de juego a imitar. Vacío = cámara activa de la escena (Camera25D).
@export var source_camera: Camera3D
## Ningún personaje se ve con más detalle (píxeles) que el protagonista, aunque esté más cerca.
@export var cap_character_pixels: bool = true

@export_group("Color")
@export var posterize: bool = true:
	set(value):
		posterize = value
		_update_shader()
@export_range(2, 256) var color_levels: int = 28:
	set(value):
		color_levels = value
		_update_shader()
@export_range(0.0, 1.0) var dither_strength: float = 0.35:
	set(value):
		dither_strength = value
		_update_shader()
@export_range(0.0, 2.0) var saturation: float = 1.05:
	set(value):
		saturation = value
		_update_shader()

var _container: SubViewportContainer
var _sub: SubViewport
var _cam: Camera3D
var _material: ShaderMaterial
var _root_viewport: Viewport
var _pixel_scale: int = 1


func _ready() -> void:
	layer = -1 # Debajo de toda la UI.
	process_mode = Node.PROCESS_MODE_ALWAYS # Sigue copiando la cámara con el juego en pausa.
	process_priority = 1000 # Después de que la cámara de juego se haya movido.
	_root_viewport = get_viewport()
	if use_game_style:
		target_lines = ArtStyle.TARGET_LINES
		color_levels = ArtStyle.COLOR_LEVELS
		dither_strength = ArtStyle.DITHER
		saturation = ArtStyle.SATURATION
		ArtStyle.apply_to(get_parent(), mood_exposure)

	_material = ShaderMaterial.new()
	_material.shader = POST_SHADER
	_container = SubViewportContainer.new()
	_container.name = "PixelView"
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_container.material = _material
	add_child(_container)

	_sub = SubViewport.new()
	_sub.name = "World3DView"
	_sub.world_3d = _root_viewport.world_3d # Mismo mundo: luces, entorno y nodos de la escena.
	_sub.own_world_3d = false
	_sub.handle_input_locally = false
	_sub.gui_disable_input = true
	_sub.msaa_3d = Viewport.MSAA_DISABLED
	_sub.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_sub.audio_listener_enable_3d = true
	_container.add_child(_sub)

	_cam = Camera3D.new()
	_cam.name = "PixelCamera"
	_sub.add_child(_cam)
	_cam.current = true

	_root_viewport.size_changed.connect(_update_scale)
	_update_shader()
	_update_scale()
	_apply_enabled()
	_sync_camera()
	if cap_character_pixels and enabled:
		var cap: SpritePixelCap = SpritePixelCap.new()
		cap.name = "SpritePixelCap"
		cap.render_view = _sub
		cap.camera = _cam
		add_child(cap)


func _exit_tree() -> void:
	# Imprescindible: la siguiente escena (menú, otro nivel) debe volver a dibujar su 3D.
	if _root_viewport != null and is_instance_valid(_root_viewport):
		_root_viewport.disable_3d = false


func _process(_delta: float) -> void:
	if enabled:
		_sync_camera()


## Factor entero de escalado aplicado ahora mismo.
func get_pixel_scale() -> int:
	return _pixel_scale


func _apply_enabled() -> void:
	_container.visible = enabled
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
	_root_viewport.disable_3d = enabled # Evita dibujar el 3D dos veces (física y cámara siguen igual).
	_root_viewport.audio_listener_enable_3d = not enabled


func _update_scale() -> void:
	if _container == null or _sub == null:
		return
	# La UI se escala con la ventana, así que el 3D se calcula con los píxeles reales:
	# cada píxel del render ocupa un número entero de píxeles de pantalla.
	var visible_size: Vector2 = _root_viewport.get_visible_rect().size
	var real_size: Vector2 = visible_size
	var window: Window = _root_viewport as Window
	if window != null:
		real_size = Vector2(window.size)
	_pixel_scale = maxi(1, roundi(real_size.y / float(maxi(target_lines, 1))))
	_sub.size = Vector2i((real_size / float(_pixel_scale)).ceil())
	_container.size = Vector2(_sub.size)
	_container.scale = visible_size / real_size * float(_pixel_scale)


func _update_shader() -> void:
	if _material == null:
		return
	_material.set_shader_parameter("posterize", posterize)
	_material.set_shader_parameter("color_levels", float(color_levels))
	_material.set_shader_parameter("dither_strength", dither_strength)
	_material.set_shader_parameter("saturation", saturation)


func _sync_camera() -> void:
	var src: Camera3D = source_camera
	if src == null or not is_instance_valid(src):
		src = _root_viewport.get_camera_3d()
	if src == null or src == _cam:
		return
	_cam.global_transform = src.global_transform
	_cam.projection = src.projection
	_cam.fov = src.fov
	_cam.size = src.size
	_cam.near = src.near
	_cam.far = src.far
	_cam.keep_aspect = src.keep_aspect
	_cam.cull_mask = src.cull_mask
	_cam.h_offset = src.h_offset
	_cam.v_offset = src.v_offset
	_cam.environment = src.environment
	_cam.attributes = src.attributes
