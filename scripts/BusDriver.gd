class_name BusDriver
extends Node3D
## Conductor de perfil como sprite (cuerpo + cabeza) con vida propia: respira, se inclina al
## acelerar/frenar, se zarandea con la carretera y de vez en cuando mira por el retrovisor.
## El origen del nodo es la cadera. Va dentro de BusModel/Body, así cabecea con la carrocería.

@export var bus: BusVehicle
@export var body_texture: Texture2D
@export var head_texture: Texture2D
@export var pixel_size: float = 0.0068
## Píxel del lienzo donde está la cadera y el cuello (el origen y el eje de giro de la cabeza).
@export var hip_px: Vector2 = Vector2(96.0, 118.0)
@export var neck_px: Vector2 = Vector2(85.0, 40.0)
## Tinte con el que se ve el conductor (se funde con el ambiente del interior).
@export var cab_tint: Color = Color(0.82, 0.8, 0.92)
@export_group("Animación")
@export var breath_amount: float = 0.011
@export var breath_speed: float = 1.7
## Grados de inclinación por m/s² de aceleración (se inclina hacia delante al frenar).
@export var lean_per_accel: float = 0.55
@export var max_lean: float = 5.0
@export var road_sway: float = 0.5
## Intervalo (s) entre miradas al retrovisor.
@export var mirror_interval: Vector2 = Vector2(4.0, 9.0)

var _lean: Node3D
var _head_pivot: Node3D
var _clock: float = 0.0
var _lean_now: float = 0.0
var _last_speed: float = 0.0
var _accel: float = 0.0
var _mirror_in: float = 5.0
var _mirror_amount: float = 0.0
var _mirror_tween: Tween


func _ready() -> void:
	_build()
	_mirror_in = randf_range(mirror_interval.x, mirror_interval.y)
	_clock = randf() * 10.0


func _build() -> void:
	_lean = Node3D.new()
	_lean.name = "Lean"
	add_child(_lean)
	var body: Sprite3D = _make_sprite("Body", body_texture, hip_px)
	_lean.add_child(body)
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = _px_to_local(neck_px) - _px_to_local(hip_px)
	_head_pivot.position.z = 0.003
	_lean.add_child(_head_pivot)
	_head_pivot.add_child(_make_sprite("Head", head_texture, neck_px))


## Posición (m) de un píxel del lienzo respecto al centro del lienzo.
func _px_to_local(px: Vector2) -> Vector3:
	return Vector3((px.x - float(body_texture.get_width()) * 0.5) * pixel_size, -(px.y - float(body_texture.get_height()) * 0.5) * pixel_size, 0.0)


func _make_sprite(sprite_name: String, tex: Texture2D, pivot_px: Vector2) -> Sprite3D:
	var s: Sprite3D = Sprite3D.new()
	s.name = sprite_name
	s.texture = tex
	s.pixel_size = pixel_size
	# Sin sombreado: la cabina queda a oscuras para las luces del interior y se vería negro.
	s.shaded = false
	s.modulate = cab_tint
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	# El centro del lienzo queda desplazado para que `pivot_px` sea el origen del sprite.
	s.position = -_px_to_local(pivot_px)
	return s


func _process(delta: float) -> void:
	if _lean == null:
		return
	_clock += delta
	var speed: float = bus.get_speed() if bus != null else 0.0
	var raw_accel: float = (speed - _last_speed) / maxf(delta, 0.0001)
	_last_speed = speed
	_accel = lerpf(_accel, raw_accel, 1.0 - exp(-8.0 * delta))
	var moving: float = clampf(absf(speed) / 4.0, 0.0, 1.0)

	# Va hacia -x: frenar (aceleración +x) lo lanza hacia delante (-x) → giro +z.
	var target_lean: float = clampf(_accel * lean_per_accel, -max_lean, max_lean)
	target_lean += sin(_clock * 2.3) * road_sway * moving + sin(_clock * 0.7) * 0.25
	_lean_now = lerpf(_lean_now, target_lean, 1.0 - exp(-5.0 * delta))
	_lean.rotation.z = deg_to_rad(_lean_now)
	_lean.scale.y = 1.0 + sin(_clock * breath_speed) * breath_amount

	# Cabeza: contrarresta algo la inclinación del cuerpo (mira a la carretera) y cabecea suave.
	var nod: float = sin(_clock * 0.9) * 0.9 + sin(_clock * 2.7) * 0.35 * moving
	_head_pivot.rotation.z = deg_to_rad(-_lean_now * 0.45 + nod - _mirror_amount * 4.0)
	_head_pivot.scale.x = 1.0 - _mirror_amount * 0.05

	_mirror_in -= delta
	if _mirror_in <= 0.0:
		_mirror_in = randf_range(mirror_interval.x, mirror_interval.y)
		_check_mirror()


## Saluda a quien sube: gira la cabeza hacia la puerta y cabecea dos veces.
func greet() -> void:
	if _mirror_tween != null and _mirror_tween.is_valid():
		_mirror_tween.kill()
	_mirror_in = 6.0
	_mirror_tween = create_tween()
	_mirror_tween.tween_property(self, "_mirror_amount", 1.0, 0.3).set_trans(Tween.TRANS_SINE)
	for i: int in 2:
		_mirror_tween.tween_property(self, "_mirror_amount", 1.6, 0.14).set_trans(Tween.TRANS_SINE)
		_mirror_tween.tween_property(self, "_mirror_amount", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	_mirror_tween.tween_interval(1.0)
	_mirror_tween.tween_property(self, "_mirror_amount", 0.0, 0.45).set_trans(Tween.TRANS_SINE)


## Mira hacia atrás (retrovisor / pasajeros) un momento y vuelve a la carretera.
func _check_mirror() -> void:
	if _mirror_tween != null and _mirror_tween.is_valid():
		_mirror_tween.kill()
	_mirror_tween = create_tween()
	_mirror_tween.tween_property(self, "_mirror_amount", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	_mirror_tween.tween_interval(randf_range(0.7, 1.3))
	_mirror_tween.tween_property(self, "_mirror_amount", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
