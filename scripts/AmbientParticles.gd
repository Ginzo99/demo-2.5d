@tool
class_name AmbientParticles
extends GPUParticles3D
## Partículas ambientales ligeras en estilo pixel-art (cuadraditos nítidos, filtro Nearest, sin sombra):
## · DUST: motas de polvo flotando lentas en la luz de una ventana (brillan un poco).
## · STEAM: vapor cálido que sube y se deshace (hornos, tazas).
## · LEAVES: hojas y briznas que cruzan con el aire, cayendo y girando.
## Se configura solo según `preset`; el resto de exports permiten afinarlo desde el Inspector.
## No tiene colisión ni lógica: es solo decoración. `follow_camera` lo mantiene en el encuadre
## (para exteriores largos), siguiendo la cámara solo en horizontal.

enum Preset { DUST, STEAM, LEAVES }

@export var preset: Preset = Preset.DUST:
	set(value):
		preset = value
		_rebuild()
## Caja de emisión (m), centrada en el nodo.
@export var area: Vector3 = Vector3(1.6, 1.4, 1.2):
	set(value):
		area = value
		_rebuild()
@export_range(1, 200) var count: int = 24:
	set(value):
		count = value
		_rebuild()
## Tamaño de cada partícula (m). Pequeño = un píxel o dos en pantalla.
@export var particle_size: float = 0.022:
	set(value):
		particle_size = value
		_rebuild()
@export var tint: Color = Color(1.0, 0.92, 0.74, 0.85):
	set(value):
		tint = value
		_rebuild()
## Brillo emisivo (las motas en la luz del sol destacan un poco).
@export_range(0.0, 4.0) var glow: float = 0.6:
	set(value):
		glow = value
		_rebuild()
## Viento (m/s) para LEAVES y deriva para DUST.
@export var wind: Vector3 = Vector3(0.6, 0.0, 0.1):
	set(value):
		wind = value
		_rebuild()
@export_group("Seguir la cámara")
@export var follow_camera: bool = false
## Desplazamiento desde el punto bajo la cámara (en el suelo, hacia donde mira).
@export var camera_offset: Vector3 = Vector3(0.0, 1.5, -5.0)

var _ready_done: bool = false


func _ready() -> void:
	_ready_done = true
	_rebuild()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or not follow_camera:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var p: Vector3 = cam.global_position + camera_offset
	global_position = Vector3(p.x, camera_offset.y, p.z)


func _rebuild() -> void:
	if not _ready_done:
		return
	amount = count
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	local_coords = false
	fixed_fps = 30
	interpolate = false # Movimiento «a saltitos» de 30 fps: casa con el pixel-art.
	visibility_aabb = AABB(-area * 0.5 - Vector3(2.0, 2.0, 2.0), area + Vector3(4.0, 6.0, 4.0))
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = area * 0.5
	pm.particle_flag_disable_z = false
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	match preset:
		Preset.DUST:
			lifetime = 9.0
			preprocess = 9.0
			pm.direction = Vector3(0, 1, 0)
			pm.spread = 180.0
			pm.initial_velocity_min = 0.01
			pm.initial_velocity_max = 0.05
			pm.gravity = Vector3(wind.x * 0.05, -0.006, wind.z * 0.05)
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 0.6
			pm.turbulence_noise_scale = 2.5
			pm.turbulence_noise_speed = Vector3(0.02, 0.03, 0.02)
			pm.turbulence_influence_min = 0.02
			pm.turbulence_influence_max = 0.06
			pm.scale_min = 0.6
			pm.scale_max = 1.2
			fade.add_point(0.2, Color(1, 1, 1, 1))
			fade.add_point(0.8, Color(1, 1, 1, 1))
		Preset.STEAM:
			lifetime = 3.2
			preprocess = 3.0
			pm.direction = Vector3(0, 1, 0)
			pm.spread = 14.0
			pm.initial_velocity_min = 0.18
			pm.initial_velocity_max = 0.32
			pm.gravity = Vector3(wind.x * 0.1, 0.05, wind.z * 0.1)
			pm.damping_min = 0.05
			pm.damping_max = 0.12
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 0.4
			pm.turbulence_noise_scale = 1.6
			pm.turbulence_influence_min = 0.03
			pm.turbulence_influence_max = 0.08
			pm.scale_min = 1.0
			pm.scale_max = 2.0
			var grow: Curve = Curve.new()
			grow.add_point(Vector2(0.0, 0.5))
			grow.add_point(Vector2(1.0, 1.6))
			var grow_tex: CurveTexture = CurveTexture.new()
			grow_tex.curve = grow
			pm.scale_curve = grow_tex
			fade.add_point(0.15, Color(1, 1, 1, 0.8))
			fade.add_point(0.55, Color(1, 1, 1, 0.45))
		Preset.LEAVES:
			lifetime = 7.0
			preprocess = 7.0
			pm.direction = wind.normalized() if wind.length() > 0.01 else Vector3.RIGHT
			pm.spread = 25.0
			pm.initial_velocity_min = wind.length() * 0.6
			pm.initial_velocity_max = wind.length() * 1.2
			pm.gravity = Vector3(0, -0.18, 0)
			pm.angle_min = -180.0
			pm.angle_max = 180.0
			pm.angular_velocity_min = -160.0
			pm.angular_velocity_max = 160.0
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 1.2
			pm.turbulence_noise_scale = 3.0
			pm.turbulence_influence_min = 0.05
			pm.turbulence_influence_max = 0.15
			pm.scale_min = 0.7
			pm.scale_max = 1.4
			# Mezcla de hojas secas y verdes (el color de cada una sale al azar de la rampa).
			var hues: Gradient = Gradient.new()
			hues.set_color(0, Color(0.85, 0.52, 0.22))
			hues.set_color(1, Color(0.47, 0.6, 0.27))
			hues.add_point(0.5, Color(0.93, 0.74, 0.32))
			var hue_tex: GradientTexture1D = GradientTexture1D.new()
			hue_tex.gradient = hues
			pm.color_initial_ramp = hue_tex
			fade.add_point(0.08, Color(1, 1, 1, 1))
			fade.add_point(0.85, Color(1, 1, 1, 1))
	var fade_tex: GradientTexture1D = GradientTexture1D.new()
	fade_tex.gradient = fade
	pm.color_ramp = fade_tex
	process_material = pm
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(particle_size, particle_size * (0.6 if preset == Preset.LEAVES else 1.0))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = tint
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = Color(tint.r, tint.g, tint.b)
		mat.emission_energy_multiplier = glow
	quad.material = mat
	draw_pass_1 = quad
	restart()
