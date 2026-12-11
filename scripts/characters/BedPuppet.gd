class_name BedPuppet
extends Node3D
## Marioneta de dos piezas (torso + piernas) articulada en la cadera, para tumbarse,
## incorporarse, sentarse en el borde y levantarse de la cama.
## El origen del nodo ES la cadera: muévelo con `global_position` y gira las piezas con
## `torso_angle` / `legs_angle` (radianes, +90° = tumbado con la cabeza hacia -X).
## Dos vistas: de frente (sentado en el borde, de pie) y de perfil mirando a la derecha
## (`side_view`: tumbado boca arriba e incorporado en la cama, mucho más fino bajo la manta).
## Texturas: tools/build_puppet_sprites.py (mismo lienzo que el sprite del Player).

const TORSO_TEXTURE: String = "res://assets/sprites/player/puppet/torso.png"
const TORSO_SLEEP_TEXTURE: String = "res://assets/sprites/player/puppet/torso_sleep.png"
const LEGS_TEXTURE: String = "res://assets/sprites/player/puppet/legs.png"
const SIDE_TORSO_TEXTURE: String = "res://assets/sprites/player/puppet/side_torso.png"
const SIDE_TORSO_SLEEP_TEXTURE: String = "res://assets/sprites/player/puppet/side_torso_sleep.png"
const SIDE_LEGS_TEXTURE: String = "res://assets/sprites/player/puppet/side_legs.png"
## Fila del lienzo (de 262 px) donde está la cadera.
const HIP_ROW: float = 146.0
const CANVAS_HEIGHT: float = 262.0
## El torso se dibuja un pelín delante de las piernas.
const TORSO_DEPTH: float = 0.004

## Rotación del torso sobre la cadera (0 = erguido, PI/2 = tumbado, cabeza hacia -X).
var torso_angle: float = 0.0:
	set(value):
		torso_angle = value
		_apply()
## Rotación de las piernas (0 = colgando, PI/2 = estiradas hacia +X).
var legs_angle: float = 0.0:
	set(value):
		legs_angle = value
		_apply()
## Longitud aparente de las piernas (<1 = rodillas dobladas / escorzo al sentarse).
## Con la manta puesta las rodillas no deben asomar: las piernas se siguen viendo, pero se recortan
## por encima de `blanket_top_y` (altura mundial de la manta) mientras `legs_covered` es true.
var legs_covered: bool = false:
	set(value):
		legs_covered = value
		_update_leg_clip()
var blanket_top_y: float = 1.0e6:
	set(value):
		blanket_top_y = value
		_update_leg_clip()
## Borde de la manta (X mundial, lado cabecera): con `legs_covered` se descartan los píxeles de las
## piernas que quedan bajo la manta (x mayor que este borde, hacia los pies).
var blanket_edge_x: float = 1.0e6:
	set(value):
		blanket_edge_x = value
		if _clip_material != null:
			_clip_material.set_shader_parameter(&"clip_x", blanket_edge_x)
var legs_length: float = 1.0:
	set(value):
		legs_length = value
		_apply()
## Estirón del torso a lo largo de la columna (bostezo / desperezo).
var torso_stretch: float = 1.0:
	set(value):
		torso_stretch = value
		_apply()
## Respiración: ensancha un poco el torso.
var breath: float = 0.0:
	set(value):
		breath = value
		_apply()
var eyes_closed: bool = false:
	set(value):
		eyes_closed = value
		_apply_textures()
## true: de perfil mirando a la derecha. false: de frente.
var side_view: bool = false:
	set(value):
		side_view = value
		_apply_textures()
## Ancho aparente (0..1): para «girarse» entre vistas aplastándose como una carta.
var turn_scale: float = 1.0:
	set(value):
		turn_scale = value
		_apply()

var pixel_size: float = 0.0068

var _torso_pivot: Node3D
var _legs_pivot: Node3D
var _torso: Sprite3D
var _legs: Sprite3D
var _tex: Dictionary = {}


## Crea la marioneta copiando el aspecto (tamaño de píxel, sombreado, filtro) del sprite del Player.
static func create(template: SpriteBase3D) -> BedPuppet:
	var puppet: BedPuppet = BedPuppet.new()
	puppet.name = "BedPuppet"
	puppet._build(template)
	return puppet


## Altura de la cadera sobre los pies estando de pie.
func get_hip_height() -> float:
	return (CANVAS_HEIGHT - HIP_ROW) * pixel_size


func _build(template: SpriteBase3D) -> void:
	if template != null:
		pixel_size = template.pixel_size
	_tex = {
		&"torso": load(TORSO_TEXTURE), &"torso_sleep": load(TORSO_SLEEP_TEXTURE), &"legs": load(LEGS_TEXTURE),
		&"side_torso": load(SIDE_TORSO_TEXTURE), &"side_torso_sleep": load(SIDE_TORSO_SLEEP_TEXTURE),
		&"side_legs": load(SIDE_LEGS_TEXTURE),
	}
	_legs_pivot = Node3D.new()
	_legs_pivot.name = "LegsPivot"
	add_child(_legs_pivot)
	_legs = _make_sprite("Legs", null, template)
	_legs_pivot.add_child(_legs)
	_setup_leg_clip(template)
	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position.z = TORSO_DEPTH
	add_child(_torso_pivot)
	_torso = _make_sprite("Torso", null, template)
	_torso_pivot.add_child(_torso)
	_apply_textures()
	_apply()


func _make_sprite(sprite_name: String, tex: Texture2D, template: SpriteBase3D) -> Sprite3D:
	var s: Sprite3D = Sprite3D.new()
	s.name = sprite_name
	s.texture = tex
	s.pixel_size = pixel_size
	# El centro del lienzo queda (HIP_ROW - centro) px por encima de la cadera.
	s.position.y = (HIP_ROW - CANVAS_HEIGHT * 0.5) * pixel_size
	if template != null:
		s.shaded = template.shaded
		s.alpha_cut = template.alpha_cut
		s.texture_filter = template.texture_filter
		s.modulate = template.modulate
	else:
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return s


func _apply_textures() -> void:
	if _torso == null:
		return
	var prefix: String = "side_" if side_view else ""
	_torso.texture = _tex[StringName(prefix + ("torso_sleep" if eyes_closed else "torso"))] as Texture2D
	_legs.texture = _tex[StringName(prefix + "legs")] as Texture2D
	_update_leg_clip()


func _apply() -> void:
	if _torso_pivot == null:
		return
	scale = Vector3(maxf(turn_scale, 0.001), 1.0, 1.0)
	_torso_pivot.rotation.z = torso_angle
	_torso_pivot.scale = Vector3(1.0 + breath, torso_stretch, 1.0)
	_legs_pivot.rotation.z = legs_angle
	_legs_pivot.scale = Vector3(1.0, legs_length, 1.0)


const CLIP_SHADER: String = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, %s;
uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform vec4 tint : source_color = vec4(1.0);
uniform float clip_y = 1000000.0;
uniform float clip_x = 1000000.0;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 c = texture(albedo_tex, UV) * tint;
	if (c.a < 0.5 || world_pos.y > clip_y || world_pos.x > clip_x) {
		discard;
	}
	ALBEDO = c.rgb;
}
"""

var _clip_material: ShaderMaterial


## Material que recorta las piernas por altura (solo se aplica mientras están «tapadas»).
func _setup_leg_clip(template: SpriteBase3D) -> void:
	var shader: Shader = Shader.new()
	var lit: bool = template == null or template.shaded
	shader.code = CLIP_SHADER % ("diffuse_lambert, specular_disabled" if lit else "unshaded")
	_clip_material = ShaderMaterial.new()
	_clip_material.shader = shader
	if template != null:
		_clip_material.set_shader_parameter(&"tint", template.modulate)
	_update_leg_clip()


func _update_leg_clip() -> void:
	if _legs == null or _clip_material == null:
		return
	if legs_covered:
		_clip_material.set_shader_parameter(&"albedo_tex", _legs.texture)
		_clip_material.set_shader_parameter(&"clip_y", blanket_top_y)
		_clip_material.set_shader_parameter(&"clip_x", blanket_edge_x)
		_legs.material_override = _clip_material
	else:
		_legs.material_override = null
