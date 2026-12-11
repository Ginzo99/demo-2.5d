class_name ClassroomTeacher
extends AnimatedSprite3D
## Mr. Harris: sprite 2.5D que camina por tramos en cinemáticas. Monta sus SpriteFrames a partir
## de las texturas asignadas (side mira a la derecha; flip_h = izquierda).

signal arrived

@export var idle_down: Texture2D
@export var idle_side: Texture2D
@export var walk_down: Array[Texture2D] = []
@export var walk_side: Array[Texture2D] = []
## Las texturas "side" son de perfil (mirando a la derecha). Desactívalo si solo hay vista frontal.
@export var has_profile: bool = true
@export var walk_speed: float = 1.7
@export var walk_fps: float = 7.0
## Ritmo del paso de perfil (8 fotogramas), ajustado a walk_speed para que los pies no patinen.
@export var side_walk_fps: float = 11.0
@export var step_sfx: AudioStream = preload("res://assets/audio/sfx/footstep_wood_2.ogg")
@export_group("Colisión")
@export var collision_radius: float = 0.3
@export var collision_height: float = 1.8

var _tween: Tween
var _clock: float = 0.0
var _base_y: float = 0.0
var _walking: bool = false
var _body_shape: CollisionShape3D


func _ready() -> void:
	var frames: SpriteFrames = SpriteFrames.new()
	_add_animation(frames, &"idle_down", [idle_down])
	_add_animation(frames, &"idle_side", [idle_side])
	_add_animation(frames, &"walk_down", walk_down)
	_add_animation(frames, &"walk_side", walk_side)
	frames.set_animation_speed(&"walk_side", side_walk_fps)
	sprite_frames = frames
	_base_y = position.y
	_create_body()
	face_front()


func _process(delta: float) -> void:
	_update_body()
	if _walking:
		return
	_clock += delta
	var breath: float = sin(_clock * 1.6) * 0.011
	scale = Vector3(1.0 - breath * 0.35, 1.0 + breath, 1.0)
	position.y = _base_y * (1.0 + breath)


## Cuerpo sólido que sigue al sprite (aparte, para que no le afecte la escala de la respiración).
func _create_body() -> void:
	# StaticBody y no AnimatableBody: al recolocarlo no debe arrastrar al Player encima.
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Body"
	body.top_level = true
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = collision_radius
	capsule.height = collision_height
	_body_shape = CollisionShape3D.new()
	_body_shape.shape = capsule
	body.add_child(_body_shape)
	add_child(body)
	_update_body()


func _update_body() -> void:
	if _body_shape == null:
		return
	var body: Node3D = _body_shape.get_parent() as Node3D
	body.global_position = Vector3(global_position.x, collision_height * 0.5, global_position.z)
	_body_shape.disabled = not visible


func face_front() -> void:
	flip_h = false
	play(&"idle_down")


## En reposo, de perfil hacia un punto que quede claramente a un lado; si no, de frente.
func face_towards(point: Vector3) -> void:
	if _walking:
		return
	var offset: Vector3 = point - global_position
	if not has_profile or absf(offset.x) <= absf(offset.z):
		face_front()
		return
	flip_h = offset.x < 0.0
	play(&"idle_side")


## Camina en línea recta hasta un punto del suelo. Emite `arrived` (también se puede await).
func walk_to(point: Vector3) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var target: Vector3 = Vector3(point.x, _base_y, point.z)
	var offset: Vector3 = target - global_position
	_walking = true
	scale = Vector3.ONE
	if has_profile and absf(offset.x) > absf(offset.z):
		flip_h = offset.x < 0.0
		play(&"walk_side")
	else:
		flip_h = false
		play(&"walk_down")
	_tween = create_tween()
	_tween.tween_property(self, "global_position", target, maxf(offset.length() / walk_speed, 0.05))
	await _tween.finished
	AudioManager.play_sfx(step_sfx)
	_walking = false
	face_front()
	arrived.emit()


func _add_animation(frames: SpriteFrames, animation_name: StringName, textures: Array[Texture2D]) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, walk_fps)
	frames.set_animation_loop(animation_name, true)
	for texture: Texture2D in textures:
		if texture != null:
			frames.add_frame(animation_name, texture)
