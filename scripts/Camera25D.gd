class_name Camera25D
extends Camera3D
## Cámara 2.5D: sigue suavemente al objetivo con anticipación (look-ahead),
## límites y un acercamiento suave durante diálogos/inspecciones.
## Zonas de encuadre (CameraZone): acercan/alejan, desplazan o inclinan el plano mientras
## el Player está dentro (`zone_*`, interpoladas con Tween por la propia zona).
## Se actualiza en el mismo paso de física que el Player y DESPUÉS de él (prioridad alta):
## así la cámara no va un fotograma por detrás y los Sprite3D no «tiemblan» al caminar.

enum Smoothing { EXPONENTIAL, SMOOTH_DAMP }

@export var target: Node3D
@export var offset: Vector3 = Vector3(0.0, 3.0, 8.0)
## Punto (relativo al objetivo) hacia el que mira la cámara al iniciar.
@export var look_offset: Vector3 = Vector3(0.0, 1.0, 0.0)
@export var look_at_on_ready: bool = true
## Si look_at_on_ready es false: orienta la cámara según `offset` (inclinación hacia abajo,
## sin giro lateral). Evita depender de la rotación escrita en la escena.
@export var align_to_offset_on_ready: bool = false

@export_group("Seguimiento")
@export_range(0.1, 30.0) var follow_speed: float = 4.0
## EXPONENTIAL: lerp clásico (frena al llegar). SMOOTH_DAMP: muelle amortiguado (arranca y frena suave).
@export var smoothing: Smoothing = Smoothing.EXPONENTIAL
## Tiempo aproximado (s) en alcanzar el objetivo con SMOOTH_DAMP.
@export_range(0.05, 2.0) var smooth_time: float = 0.3
## Distancia que la cámara se adelanta en la dirección de movimiento.
@export var look_ahead: float = 0.6
@export_range(0.1, 20.0) var look_ahead_speed: float = 2.5
## Velocidad del objetivo a partir de la cual el look-ahead es completo.
@export var look_ahead_full_speed: float = 3.0

@export_group("Diálogo")
## Si se deja vacío se busca el DialogueBox de la escena.
@export var dialogue_box: DialogueBox
## 1 = sin zoom; 0.7 = la cámara se acerca un 30 %.
@export_range(0.3, 1.0) var dialogue_zoom: float = 0.72
## Cuánto se desplaza el encuadre hacia el NPC/objeto (0 = solo Player).
@export_range(0.0, 1.0) var dialogue_focus_blend: float = 0.45
@export_range(0.1, 20.0) var dialogue_transition_speed: float = 3.0

@export_group("Sacudida (shake)")
## Multiplicador global de las sacudidas (0 = desactivadas, p. ej. por accesibilidad).
@export_range(0.0, 2.0) var shake_scale: float = 1.0
## Frecuencia del temblor (Hz aprox.).
@export var shake_frequency: float = 22.0

@export_group("Límites (posición seguida del objetivo)")
@export var use_limits: bool = true
@export var limit_x: Vector2 = Vector2(-7.0, 7.0)
@export var limit_z: Vector2 = Vector2(-4.0, 4.0)

var _dialogue_weight: float = 0.0
var _dialogue_target_weight: float = 0.0
var _subject: Node3D = null
var _look_ahead_offset: Vector3 = Vector3.ZERO
var _damp_velocity: Vector3 = Vector3.ZERO
var _base_pitch: float = 0.0
## Estado de las zonas de encuadre (CameraZone). 1 = distancia normal; <1 acerca.
var zone_zoom: float = 1.0
## Desplazamiento extra del punto enfocado (m, mundo).
var zone_focus_offset: Vector3 = Vector3.ZERO
## Inclinación extra (grados, + = mira más hacia abajo).
var zone_pitch: float = 0.0:
	set(value):
		zone_pitch = value
		if is_inside_tree():
			rotation.x = _base_pitch - deg_to_rad(zone_pitch)
var _zones: Array[Node] = []
var _shake_strength: float = 0.0
var _shake_time: float = 0.0
var _shake_duration: float = 0.0
var _shake_applied: Vector3 = Vector3.ZERO
var _shake_noise: FastNoiseLite


func _ready() -> void:
	process_physics_priority = 100 # Después del Player (prioridad 0).
	if target == null:
		target = get_tree().get_first_node_in_group(PlayerController.PLAYER_GROUP) as Node3D
	if target == null:
		push_warning("Camera25D: sin objetivo asignado.")
		return
	snap_to_target()
	if look_at_on_ready:
		look_at(target.global_position + look_offset, Vector3.UP)
	elif align_to_offset_on_ready:
		align_to_offset()
	_base_pitch = rotation.x
	SaveManager.game_loaded.connect(_on_game_loaded)
	_connect_dialogue_box.call_deferred()


func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	_dialogue_weight = lerpf(_dialogue_weight, _dialogue_target_weight, 1.0 - exp(-dialogue_transition_speed * delta))
	var ahead: Vector3 = _compute_look_ahead() * (1.0 - _dialogue_weight)
	_look_ahead_offset = _look_ahead_offset.lerp(ahead, 1.0 - exp(-look_ahead_speed * delta))
	global_position -= _shake_applied # El temblor no entra en el suavizado.
	var desired: Vector3 = _desired_position()
	if smoothing == Smoothing.SMOOTH_DAMP:
		global_position = _smooth_damp(global_position, desired, delta)
	else:
		global_position = global_position.lerp(desired, 1.0 - exp(-follow_speed * delta))
	_shake_applied = _shake_offset(delta)
	global_position += _shake_applied


## Micro-sacudida breve y controlada (metros de desplazamiento máximo, segundos).
## Con el pixelado a 240 líneas, ~0.05 m a la distancia habitual equivalen a 1 píxel: 0.05–0.12 es «sutil».
## Se suma a la posición sin tocar h_offset/v_offset (que usan otras escenas, como el bus).
func shake(intensity: float = 0.03, duration: float = 0.2) -> void:
	if intensity * shake_scale <= _shake_strength * _shake_left_ratio():
		return # Ya hay una sacudida más fuerte en curso.
	_shake_strength = intensity * shake_scale
	_shake_duration = maxf(duration, 0.01)
	_shake_time = 0.0


## Sacude la cámara activa si es una Camera25D (para llamarlo desde cualquier script).
static func shake_current(tree: SceneTree, intensity: float = 0.03, duration: float = 0.2) -> void:
	if tree == null or tree.root == null:
		return
	var cam: Camera25D = tree.root.get_viewport().get_camera_3d() as Camera25D
	if cam != null:
		cam.shake(intensity, duration)


func _shake_left_ratio() -> float:
	return clampf(1.0 - _shake_time / maxf(_shake_duration, 0.0001), 0.0, 1.0) if _shake_strength > 0.0 else 0.0


func _shake_offset(delta: float) -> Vector3:
	if _shake_strength <= 0.0:
		return Vector3.ZERO
	_shake_time += delta
	var left: float = _shake_left_ratio()
	if left <= 0.0:
		_shake_strength = 0.0
		return Vector3.ZERO
	if _shake_noise == null:
		_shake_noise = FastNoiseLite.new()
		_shake_noise.seed = randi()
		_shake_noise.frequency = 1.0
	var amp: float = _shake_strength * left * left # Decae rápido: golpe seco, sin mareo.
	var t: float = _shake_time * shake_frequency
	var b: Basis = global_transform.basis
	return (b.x * _shake_noise.get_noise_2d(t, 0.0) + b.y * _shake_noise.get_noise_2d(0.0, t) * 0.7) * amp * 1.6


## Muelle críticamente amortiguado (como SmoothDamp de Unity): sin rebote ni tirones.
func _smooth_damp(current: Vector3, goal: Vector3, delta: float) -> Vector3:
	var omega: float = 2.0 / maxf(smooth_time, 0.0001)
	var x: float = omega * delta
	var decay: float = 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change: Vector3 = current - goal
	var temp: Vector3 = (_damp_velocity + change * omega) * delta
	_damp_velocity = (_damp_velocity - temp * omega) * decay
	return goal + (change + temp) * decay


## Zonas de encuadre: la última en entrar manda; al salir de todas se vuelve al plano normal.
func push_zone(zone: Node) -> void:
	_zones.erase(zone)
	_zones.append(zone)


func pop_zone(zone: Node) -> void:
	_zones.erase(zone)


func top_zone() -> Node:
	return _zones.back() if not _zones.is_empty() else null


## Coloca la cámara al instante (tras cargar partida o teletransportar).
func snap_to_target() -> void:
	if target == null:
		return
	_look_ahead_offset = Vector3.ZERO
	_damp_velocity = Vector3.ZERO
	_shake_applied = Vector3.ZERO
	_shake_strength = 0.0
	_dialogue_weight = _dialogue_target_weight
	global_position = _desired_position()


## Mira desde `offset` hacia `look_offset` (pitch negativo = hacia abajo).
func align_to_offset() -> void:
	var d: Vector3 = offset - look_offset
	var pitch: float = -atan2(d.y, Vector2(d.x, d.z).length())
	var yaw: float = atan2(d.x, d.z)
	global_rotation = Vector3(pitch, yaw, 0.0)


## Encuadre manual (cinemáticas): subject puede ser null para centrar en el Player.
func set_dialogue_framing(active: bool, subject: Node3D = null) -> void:
	_subject = subject
	_dialogue_target_weight = 1.0 if active else 0.0


func _desired_position() -> Vector3:
	var focus: Vector3 = target.global_position + _look_ahead_offset + zone_focus_offset
	if _subject != null and is_instance_valid(_subject):
		var s: Vector3 = _subject.global_position
		s.y = focus.y
		focus = focus.lerp(s, dialogue_focus_blend * _dialogue_weight)
	if use_limits:
		focus.x = clampf(focus.x, limit_x.x, limit_x.y)
		focus.z = clampf(focus.z, limit_z.x, limit_z.y)
	var k: float = lerpf(1.0, dialogue_zoom, _dialogue_weight) * zone_zoom
	# Se mantiene el mismo punto en el centro de la pantalla al acercarse.
	return focus + look_offset * (1.0 - k) + offset * k


func _compute_look_ahead() -> Vector3:
	var body: CharacterBody3D = target as CharacterBody3D
	if body == null or look_ahead <= 0.0:
		return Vector3.ZERO
	var v: Vector3 = Vector3(body.velocity.x, 0.0, body.velocity.z)
	var strength: float = clampf(v.length() / maxf(look_ahead_full_speed, 0.01), 0.0, 1.0)
	return v.normalized() * look_ahead * strength if v.length() > 0.01 else Vector3.ZERO


func _connect_dialogue_box() -> void:
	if dialogue_box == null:
		dialogue_box = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if dialogue_box == null:
		return
	dialogue_box.dialogue_started.connect(_on_dialogue_started)
	dialogue_box.dialogue_finished.connect(_on_dialogue_finished)


func _on_dialogue_started() -> void:
	set_dialogue_framing(true, dialogue_box.get_focus_target())


func _on_dialogue_finished() -> void:
	set_dialogue_framing(false, _subject)


func _on_game_loaded(_slot: String) -> void:
	snap_to_target()
