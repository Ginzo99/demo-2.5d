class_name EnvironmentTuning
extends Node
## Retoque sutil y no destructivo del WorldEnvironment de un nivel, encima del estilo común (ArtStyle):
## SSAO ligero (profundidad en esquinas y bajo muebles), niebla a distancia y calidez del ambiente.
## Trabaja sobre el Environment que esté activo (copia en tiempo de ejecución): el .tscn no cambia.
## Si otro script cambia el Environment (p. ej. AfternoonLight), se vuelve a aplicar solo.

@export var world_environment: WorldEnvironment
@export_group("SSAO")
@export var ssao: bool = true
@export_range(0.1, 4.0) var ssao_radius: float = 0.9
@export_range(0.0, 4.0) var ssao_intensity: float = 1.1
@export_range(0.1, 4.0) var ssao_power: float = 1.4
## Cuánto oscurece el SSAO las zonas iluminadas directamente (bajo = solo sombras).
@export_range(0.0, 1.0) var ssao_light_affect: float = 0.0
@export_group("Niebla a distancia")
## Activa la niebla de profundidad (además de la que ya tenga la escena).
@export var distance_fog: bool = false
@export var fog_color: Color = Color(0.55, 0.58, 0.75)
## Cuánto se acerca el color de la niebla que ya tenía la escena a `fog_color` (0 = conserva el suyo).
@export_range(0.0, 1.0) var fog_color_mix: float = 0.35
## Distancia a la que empieza (la zona del jugador queda limpia).
@export var fog_depth_begin: float = 14.0
@export var fog_depth_end: float = 60.0
@export_range(0.0, 1.0) var fog_sky_affect: float = 0.3
@export_group("Calidez")
## Mezcla del color ambiental hacia `warm_color` (0 = sin cambio).
@export_range(0.0, 1.0) var warm_amount: float = 0.0
@export var warm_color: Color = Color(1.0, 0.82, 0.62)
## Ligero empuje de saturación (1 = igual).
@export_range(0.8, 1.3) var saturation_scale: float = 1.0

var _applied_to: Environment


func _ready() -> void:
	if world_environment == null:
		world_environment = _find_world()
	# Después de ArtStyle (PixelArtRenderer) y de los scripts de luz que duplican el Environment.
	_apply.call_deferred()


func _process(_delta: float) -> void:
	if world_environment != null and world_environment.environment != _applied_to:
		_apply()


func _apply() -> void:
	if world_environment == null or world_environment.environment == null:
		return
	var env: Environment = world_environment.environment
	if not env.resource_local_to_scene and env.resource_path != "":
		# Recurso compartido del disco: trabajar sobre una copia.
		env = env.duplicate() as Environment
		world_environment.environment = env
	if ssao:
		env.ssao_enabled = true
		env.ssao_radius = ssao_radius
		env.ssao_intensity = ssao_intensity
		env.ssao_power = ssao_power
		env.ssao_detail = 0.4
		env.ssao_horizon = 0.06
		env.ssao_sharpness = 0.98
		env.ssao_light_affect = ssao_light_affect
		env.ssao_ao_channel_affect = 0.0
	if distance_fog:
		var base_color: Color = env.fog_light_color if env.fog_enabled else fog_color
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = base_color.lerp(fog_color, fog_color_mix)
		env.fog_depth_begin = fog_depth_begin
		env.fog_depth_end = fog_depth_end
		env.fog_depth_curve = 1.6
		env.fog_sky_affect = fog_sky_affect
	if warm_amount > 0.0:
		env.ambient_light_color = env.ambient_light_color.lerp(warm_color, warm_amount)
	if not is_equal_approx(saturation_scale, 1.0):
		env.adjustment_enabled = true
		env.adjustment_saturation *= saturation_scale
	_applied_to = env


func _find_world() -> WorldEnvironment:
	var level: Node = get_parent()
	while level != null and not level is LevelRoot and level.get_parent() != get_tree().root:
		level = level.get_parent()
	if level == null:
		return null
	var found: Array[Node] = level.find_children("*", "WorldEnvironment", true, false)
	return found[0] as WorldEnvironment if not found.is_empty() else null
