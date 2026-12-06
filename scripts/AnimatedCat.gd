class_name AnimatedCat
extends Node3D
## Gato de sprite con vida propia: respira, parpadea a ratos, mueve la cabeza con calma y,
## si el Player se acerca, se pone alerta (se estira, se inclina hacia él y da un saltito).
## El origen del nodo son las patas. Crea el sprite y la sombra por código.

signal alerted

@export var idle_texture: Texture2D
@export var blink_texture: Texture2D
@export var pixel_size: float = 0.0068
@export_group("Animación")
@export var breath_amount: float = 0.016
@export var breath_speed: float = 1.9
@export var blink_interval: Vector2 = Vector2(2.2, 5.5)
@export var head_tilt_deg: float = 2.2
@export_group("Reacción")
@export var alert_distance: float = 2.6
@export var calm_distance: float = 3.4
@export var lean_deg: float = 4.0
@export var hop_height: float = 0.07
@export_group("Sombra")
@export var shadow_size: Vector2 = Vector2(0.5, 0.2)
@export_range(0.0, 1.0) var shadow_strength: float = 0.4

var _pivot: Node3D
var _sprite: Sprite3D
var _clock: float = 0.0
var _blink_in: float = 2.0
var _blink_left: float = 0.0
var _double_blink: bool = false
var _alert: float = 0.0
var _alert_target: float = 0.0
var _player: Node3D
var _hop_tween: Tween
var _hop: float = 0.0


func _ready() -> void:
	_build()
	_clock = randf() * 10.0
	_blink_in = randf_range(blink_interval.x, blink_interval.y)


func _build() -> void:
	var shadow: MeshInstance3D = _make_shadow()
	add_child(shadow)
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	_sprite = Sprite3D.new()
	_sprite.name = "Sprite"
	_sprite.texture = idle_texture
	_sprite.pixel_size = pixel_size
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_sprite.position.y = float(idle_texture.get_height()) * 0.5 * pixel_size
	_pivot.add_child(_sprite)


func _make_shadow() -> MeshInstance3D:
	var size_px: Vector2i = Vector2i(32, 16)
	var img: Image = Image.create(size_px.x, size_px.y, false, Image.FORMAT_RGBA8)
	for y: int in size_px.y:
		for x: int in size_px.x:
			var nx: float = (float(x) + 0.5) / float(size_px.x) * 2.0 - 1.0
			var ny: float = (float(y) + 0.5) / float(size_px.y) * 2.0 - 1.0
			var d: float = clampf(1.0 - sqrt(nx * nx + ny * ny), 0.0, 1.0)
			img.set_pixel(x, y, Color(0.0, 0.0, 0.0, smoothstep(0.0, 0.6, d) * shadow_strength))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = ImageTexture.create_from_image(img)
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = shadow_size
	var m: MeshInstance3D = MeshInstance3D.new()
	m.name = "Shadow"
	m.mesh = quad
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0.0, 0.008, 0.02)
	return m


func _process(delta: float) -> void:
	if _pivot == null:
		return
	_clock += delta
	_update_alert(delta)

	# Respiración: el torso sube y baja un poco (más rápida en alerta). Escala sobre las patas.
	var breath: float = sin(_clock * breath_speed * (1.0 + _alert * 0.6)) * breath_amount
	var stretch: float = 1.0 + _alert * 0.05
	_pivot.scale = Vector3(1.0 - breath * 0.5, stretch + breath, 1.0)
	# Cabeza «de gato»: balanceo lento; en alerta se inclina hacia el Player.
	var lean: float = _lean_toward_player() * lean_deg * _alert
	_pivot.rotation.z = deg_to_rad(sin(_clock * 0.55) * head_tilt_deg * (1.0 - _alert * 0.6) + lean)
	_pivot.position.y = _hop

	# Parpadeo (a veces doble).
	if _blink_left > 0.0:
		_blink_left -= delta
		if _blink_left <= 0.0:
			_sprite.texture = idle_texture
			if _double_blink:
				_double_blink = false
				_blink_in = 0.16
	else:
		_blink_in -= delta
		if _blink_in <= 0.0:
			_sprite.texture = blink_texture
			_blink_left = 0.11
			if _blink_in > -1.0 and randf() < 0.25:
				_double_blink = true
			if not _double_blink:
				_blink_in = randf_range(blink_interval.x, blink_interval.y) * (1.0 - _alert * 0.4)


func _update_alert(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	var was: float = _alert_target
	if _player != null:
		var dist: float = global_position.distance_to(_player.global_position)
		if dist < alert_distance:
			_alert_target = 1.0
		elif dist > calm_distance:
			_alert_target = 0.0
	if was < 0.5 and _alert_target > 0.5:
		_do_hop()
		alerted.emit()
	_alert = lerpf(_alert, _alert_target, 1.0 - exp(-5.0 * delta))


func _lean_toward_player() -> float:
	if _player == null:
		return 0.0
	# Rotación +z inclina la cabeza hacia -x: negativo si el Player está a la derecha.
	return -signf(_player.global_position.x - global_position.x)


func _do_hop() -> void:
	if _hop_tween != null and _hop_tween.is_valid():
		_hop_tween.kill()
	_hop_tween = create_tween()
	_hop_tween.tween_property(self, "_hop", hop_height, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop_tween.tween_property(self, "_hop", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
