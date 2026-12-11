class_name PlayerGameFeel
extends Node3D
## «Game feel» del personaje, sin tocar su control ni su colisión:
## · Squash & stretch del nodo visual (Visual, pivote en los pies) al arrancar, frenar y girar en seco,
##   con un muelle amortiguado (nada de saltos bruscos) y una leve inclinación hacia donde camina.
## · Motas de polvo pixeladas en los pies al arrancar, al girar rápido y en algunos pasos
##   (solo en superficies donde tiene sentido: calle, pasillos de baldosa).
## Solo actúa mientras el jugador puede moverse: en cinemáticas (sentarse, sustos, cepillarse...)
## devuelve el Visual a su escala/rotación de reposo y no lo toca.
## Va como hijo del Player; colócalo a la altura de los pies (y = 0).

@export var player: PlayerController
@export var enabled: bool = true
@export_group("Squash & stretch")
## Estiramiento vertical al arrancar (0.06 = +6 % alto).
@export_range(0.0, 0.3) var start_stretch: float = 0.06
## Aplastamiento al frenar.
@export_range(0.0, 0.3) var stop_squash: float = 0.07
## Aplastamiento al dar media vuelta.
@export_range(0.0, 0.3) var turn_squash: float = 0.05
## Rigidez y amortiguación del muelle (más rigidez = vuelve antes).
@export var spring_stiffness: float = 190.0
@export_range(0.0, 1.0) var spring_damping: float = 0.55
@export_group("Inclinación")
## Grados de inclinación hacia la dirección de la marcha (lateral).
@export_range(0.0, 10.0) var lean_degrees: float = 2.2
## Golpe extra de inclinación al girar en seco.
@export_range(0.0, 15.0) var turn_lean_degrees: float = 5.0
@export var lean_speed: float = 10.0
@export_group("Polvo")
@export var dust: bool = true
## Superficies con polvo (LevelRoot.footstep_surface).
@export var dust_surfaces: PackedStringArray = PackedStringArray(["asphalt", "tile"])
## Un paso de cada N suelta una motita (0 = nunca en pasos, solo al arrancar/girar).
@export_range(0, 8) var dust_every_steps: int = 3
@export var dust_color: Color = Color(0.78, 0.72, 0.62, 0.75)
@export_range(2, 16) var burst_amount: int = 6
@export var dust_size: float = 0.045

const TURN_DOT: float = -0.3

var _visual: Node3D
var _rest_scale: Vector3 = Vector3.ONE
var _rest_rotation_z: float = 0.0
var _squash: float = 0.0
var _squash_vel: float = 0.0
var _lean: float = 0.0
var _lean_kick: float = 0.0
var _last_dir: Vector3 = Vector3.ZERO
var _was_moving: bool = false
var _touching: bool = false
var _steps: int = 0
var _bursts: Array[GPUParticles3D] = []
var _burst_index: int = 0


func _ready() -> void:
	if player == null:
		player = get_parent() as PlayerController
	if player == null:
		set_physics_process(false)
		return
	_visual = player.visual
	if _visual != null:
		_rest_scale = _visual.scale
		_rest_rotation_z = _visual.rotation.z
	process_physics_priority = 10 # Después de mover al Player.
	if dust:
		for i: int in 3:
			_bursts.append(_make_burst())
	var steps: Node = player.get_node_or_null("Footsteps")
	if steps != null and steps.has_signal(&"stepped"):
		steps.connect(&"stepped", _on_stepped)


func _physics_process(delta: float) -> void:
	if not enabled or _visual == null:
		return
	if not player.can_move:
		_release()
		_was_moving = false
		return
	var v: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
	var moving: bool = v.length() > 0.3
	var dir: Vector3 = v.normalized() if moving else Vector3.ZERO
	if moving and not _was_moving:
		_kick(start_stretch)
		_puff(0.8)
	elif not moving and _was_moving:
		_kick(-stop_squash)
	elif moving and _last_dir != Vector3.ZERO and dir.dot(_last_dir) < TURN_DOT:
		_kick(-turn_squash)
		_lean_kick = signf(_screen_x(dir)) * turn_lean_degrees
		_puff(1.0)
	_was_moving = moving
	if moving:
		_last_dir = dir
	# Muelle amortiguado del squash.
	var accel: float = -spring_stiffness * _squash - 2.0 * spring_damping * sqrt(spring_stiffness) * _squash_vel
	_squash_vel += accel * delta
	_squash += _squash_vel * delta
	# Inclinación: hacia donde se camina (en pantalla) + golpe al girar que se disipa.
	var lean_target: float = signf(_screen_x(dir)) * lean_degrees * clampf(v.length() / 3.0, 0.0, 1.0) if moving else 0.0
	_lean = lerpf(_lean, lean_target + _lean_kick, 1.0 - exp(-lean_speed * delta))
	_lean_kick = move_toward(_lean_kick, 0.0, delta * turn_lean_degrees * 4.0)
	_apply()


func _kick(amount: float) -> void:
	_squash_vel += amount * sqrt(spring_stiffness) * 1.6


func _apply() -> void:
	var s: float = clampf(_squash, -0.25, 0.25)
	# Conserva el volumen aparente: si se estira, adelgaza (y al revés).
	_visual.scale = Vector3(_rest_scale.x * (1.0 - s * 0.7), _rest_scale.y * (1.0 + s), _rest_scale.z)
	# Inclinarse «hacia» la marcha: girar en -z cuando va a la derecha de la pantalla.
	_visual.rotation.z = _rest_rotation_z - deg_to_rad(_lean)
	_touching = true


## Devuelve el Visual al reposo una sola vez (para no pelear con cinemáticas que lo animan).
func _release() -> void:
	_squash = 0.0
	_squash_vel = 0.0
	_lean = 0.0
	_lean_kick = 0.0
	if _touching:
		_touching = false
		_visual.scale = _rest_scale
		_visual.rotation.z = _rest_rotation_z


func _screen_x(dir: Vector3) -> float:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or dir == Vector3.ZERO:
		return dir.x
	return dir.dot(cam.global_transform.basis.x)


# ------------------------------------------------------------------ Polvo

func _dust_here() -> bool:
	if not dust or _bursts.is_empty():
		return false
	var level: LevelRoot = get_tree().current_scene as LevelRoot
	return level == null or dust_surfaces.has(level.footstep_surface)


func _on_stepped(_surface: StringName) -> void:
	if dust_every_steps <= 0 or not player.can_move:
		return
	_steps += 1
	if _steps % dust_every_steps == 0:
		_puff(0.45)


func _puff(strength: float) -> void:
	if not _dust_here():
		return
	var p: GPUParticles3D = _bursts[_burst_index]
	_burst_index = (_burst_index + 1) % _bursts.size()
	p.global_position = player.global_position + Vector3(0.0, 0.03, 0.0)
	p.amount_ratio = clampf(strength, 0.1, 1.0)
	p.restart()


func _make_burst() -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.name = "FootDust"
	p.top_level = true # No sigue al jugador tras soltarse: el polvo se queda en el suelo.
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = burst_amount
	p.lifetime = 0.5
	p.fixed_fps = 30
	p.interpolate = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2, 1.2, 2))
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.14, 0.01, 0.06)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 70.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(0, -1.2, 0)
	pm.damping_min = 1.5
	pm.damping_max = 2.5
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.3))
	var shrink_tex: CurveTexture = CurveTexture.new()
	shrink_tex.curve = shrink
	pm.scale_curve = shrink_tex
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var fade_tex: GradientTexture1D = GradientTexture1D.new()
	fade_tex.gradient = fade
	pm.color_ramp = fade_tex
	p.process_material = pm
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(dust_size, dust_size)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = dust_color
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = mat
	p.draw_pass_1 = quad
	add_child(p)
	return p
