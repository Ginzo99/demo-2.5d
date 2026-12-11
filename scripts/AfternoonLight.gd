class_name AfternoonLight
extends Node
## Luz de tarde (sol bajo y naranja, ambiente cálido, farolas apagadas) mientras `flag` está activa.
## Se aplica al cargar la escena. Para el bus también tiñe los materiales de las ventanas (shader window_scroll).

@export var flag: String = "classroom_tidied"
@export var world_environment: WorldEnvironment
@export var sun: DirectionalLight3D
@export var sky_fill: DirectionalLight3D
## Farolas y luces de noche: se apagan.
@export var night_lights: Array[Light3D] = []
@export var sun_color: Color = Color(1.0, 0.56, 0.28)
@export var sun_energy: float = 1.45
## Si `change_sun_rotation`, el sol se pone más bajo (sombras largas).
@export var change_sun_rotation: bool = true
@export var sun_rotation_degrees: Vector3 = Vector3(-17.0, 62.0, 0.0)
@export var sky_color: Color = Color(0.78, 0.55, 0.62)
@export var sky_energy: float = 0.22
@export var background_color: Color = Color(0.62, 0.38, 0.3)
@export var ambient_color: Color = Color(1.0, 0.72, 0.56)
@export var ambient_energy: float = 0.5
@export var fog_color: Color = Color(0.85, 0.55, 0.38)
@export var fog_albedo: Color = Color(1.0, 0.74, 0.52)
@export_group("Ventanas (bus)")
@export var window_materials: Array[ShaderMaterial] = []
@export var window_tint: Color = Color(1.0, 0.8, 0.62)
@export var window_sky_top: Color = Color(0.56, 0.5, 0.72)
@export var window_sky_low: Color = Color(1.0, 0.62, 0.36)
@export var window_lit_energy: float = 0.2


## Valores originales de los materiales de ventana: son recursos de la escena y se restauran al salir.
var _window_backup: Array[Dictionary] = []


func _ready() -> void:
	if is_active():
		apply()


func _exit_tree() -> void:
	for i: int in _window_backup.size():
		var mat: ShaderMaterial = window_materials[i]
		for key: String in _window_backup[i]:
			mat.set_shader_parameter(key, _window_backup[i][key])
	_window_backup.clear()


func is_active() -> bool:
	return SaveManager.get_flag(flag, false) == true


func apply() -> void:
	if world_environment != null and world_environment.environment != null:
		# Copia: el Environment es un recurso compartido de la escena.
		var env: Environment = world_environment.environment.duplicate() as Environment
		env.background_color = background_color
		env.ambient_light_color = ambient_color
		env.ambient_light_energy = ambient_energy
		env.fog_light_color = fog_color
		env.volumetric_fog_albedo = fog_albedo
		world_environment.environment = env
	if sun != null:
		sun.light_color = sun_color
		sun.light_energy = sun_energy
		if change_sun_rotation:
			sun.rotation_degrees = sun_rotation_degrees
	if sky_fill != null:
		sky_fill.light_color = sky_color
		sky_fill.light_energy = sky_energy
	for light: Light3D in night_lights:
		if light != null:
			light.visible = false
	_window_backup.clear()
	for mat: ShaderMaterial in window_materials:
		var backup: Dictionary = {}
		_window_backup.append(backup)
		if mat == null:
			continue
		for key: String in ["tint", "sky_top", "sky_low", "lit_energy"]:
			backup[key] = mat.get_shader_parameter(key)
		mat.set_shader_parameter("tint", window_tint)
		mat.set_shader_parameter("sky_top", window_sky_top)
		mat.set_shader_parameter("sky_low", window_sky_low)
		mat.set_shader_parameter("lit_energy", window_lit_energy)
