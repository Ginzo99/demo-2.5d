@tool
class_name PropArt
extends Node3D
## Prop 2.5D: bloques provisionales ("Placeholder") + arte final: Sprite3D ("ArtSprite") o modelo 3D ("Model").
## Asigna `art_texture` (sprite nítido de cara a cámara) o `art_model` (p. ej. un MeshInstance3D voxel):
## los bloques se ocultan. Colisiones e InspectableItem no se tocan. Funciona también en el editor.

enum Anchor {
	BOTTOM, ## La base del dibujo apoya en el ArtSprite (muebles y objetos de suelo).
	CENTER, ## El dibujo se centra en el ArtSprite (ventanas, cuadros, objetos de pared).
}

## Misma densidad de píxel que el Player (m por texel): todo el arte comparte escala.
const DEFAULT_PIXEL_SIZE: float = 0.0068

@export var art_texture: Texture2D:
	set(value):
		art_texture = value
		_refresh_if_ready()
@export var anchor: Anchor = Anchor.BOTTOM:
	set(value):
		anchor = value
		_refresh_if_ready()
@export var pixel_size: float = DEFAULT_PIXEL_SIZE:
	set(value):
		pixel_size = maxf(value, 0.0001)
		_refresh_if_ready()
## Recibe la luz de la escena (igual que el Player). Desactívalo para colores planos del dibujo.
@export var shaded: bool = true:
	set(value):
		shaded = value
		_refresh_if_ready()
@export var cast_shadow: bool = true:
	set(value):
		cast_shadow = value
		_refresh_if_ready()
## Orienta el sprite hacia la cámara (yaw) aunque el prop esté girado.
@export var face_camera: bool = true:
	set(value):
		face_camera = value
		_refresh_if_ready()
@export var hide_placeholder_with_art: bool = true:
	set(value):
		hide_placeholder_with_art = value
		_refresh_if_ready()

@export_group("Nodos")
@export var art_sprite: Sprite3D
## Modelo 3D final (opcional). Si está visible cuenta como arte y oculta el Placeholder.
@export var art_model: Node3D
@export var placeholder: Node3D


func _ready() -> void:
	_resolve_nodes()
	# Si alguien asignó la textura directamente al Sprite3D, se adopta como art_texture.
	if art_texture == null and art_sprite != null and art_sprite.texture != null:
		art_texture = art_sprite.texture
	refresh()


func has_art() -> bool:
	return art_texture != null or has_model()


func has_model() -> bool:
	return art_model != null and art_model.visible


## Aplica textura, escala, filtro y visibilidad. Llámalo si cambias el arte en tiempo de ejecución.
func refresh() -> void:
	_resolve_nodes()
	if art_sprite != null:
		art_sprite.texture = art_texture
		art_sprite.visible = art_texture != null
		art_sprite.pixel_size = pixel_size
		art_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS # Nítido; sin parpadeo si se ve más pequeño.
		art_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD # Orden de profundidad correcto + sombras.
		art_sprite.shaded = shaded
		art_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		art_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		art_sprite.centered = true
		art_sprite.offset = Vector2(0.0, _frame_height() * 0.5) if anchor == Anchor.BOTTOM else Vector2.ZERO
		if face_camera and art_sprite.is_inside_tree():
			art_sprite.global_rotation = Vector3(0.0, _camera_yaw(), 0.0)
	if placeholder != null:
		placeholder.visible = not (has_art() and hide_placeholder_with_art)


func _refresh_if_ready() -> void:
	if is_node_ready():
		refresh()


func _resolve_nodes() -> void:
	if art_sprite == null:
		art_sprite = get_node_or_null("ArtSprite") as Sprite3D
	if placeholder == null:
		placeholder = get_node_or_null("Placeholder") as Node3D
	if art_model == null:
		art_model = get_node_or_null("Model") as Node3D


## Alto en píxeles del frame visible (respeta region y hframes/vframes del Sprite3D).
func _frame_height() -> float:
	if art_sprite == null or art_sprite.texture == null:
		return 0.0
	if art_sprite.region_enabled:
		return art_sprite.region_rect.size.y
	return float(art_sprite.texture.get_height()) / float(maxi(art_sprite.vframes, 1))


func _camera_yaw() -> float:
	if Engine.is_editor_hint():
		return 0.0 # En el editor se asume la cámara del juego (sin giro lateral).
	var cam: Camera3D = get_viewport().get_camera_3d()
	return cam.global_rotation.y if cam != null else 0.0
