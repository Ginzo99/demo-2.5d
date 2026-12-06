class_name ParkedCar
extends Node3D
## Vehículo aparcado hecho con un sprite de perfil (mira hacia -x). El origen del nodo es el suelo,
## centrado a lo largo del coche. Opcional: humo ligero por el escape y vibración de motor al ralentí.

@export var texture: Texture2D
@export var pixel_size: float = 0.0225
@export_group("Escape")
@export var smoke: bool = false
## Posición del tubo de escape (m) respecto al origen; el coche mira a -x, así que está en +x.
@export var exhaust_offset: Vector3 = Vector3(2.0, 0.2, 0.0)
@export var smoke_amount: int = 9
@export var smoke_lifetime: float = 2.2
@export_group("Motor")
## Temblor (m) de la carrocería con el motor en marcha (0 = apagado).
@export var idle_vibration: float = 0.0
@export_group("Sombra")
@export_range(0.0, 1.0) var shadow_strength: float = 0.5

var _sprite: Sprite3D
var _clock: float = 0.0
var _base_y: float = 0.0


func _ready() -> void:
	_build()
	_clock = randf() * 6.0


func _build() -> void:
	var size_m: Vector2 = Vector2(float(texture.get_width()), float(texture.get_height())) * pixel_size
	add_child(_make_shadow(Vector2(size_m.x * 0.98, size_m.y * 0.55)))
	_sprite = Sprite3D.new()
	_sprite.name = "Sprite"
	_sprite.texture = texture
	_sprite.pixel_size = pixel_size
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_base_y = size_m.y * 0.5
	_sprite.position.y = _base_y
	add_child(_sprite)
	if smoke:
		add_child(_make_smoke())


func _make_shadow(size: Vector2) -> MeshInstance3D:
	var px: Vector2i = Vector2i(48, 16)
	var img: Image = Image.create(px.x, px.y, false, Image.FORMAT_RGBA8)
	for y: int in px.y:
		for x: int in px.x:
			var nx: float = absf((float(x) + 0.5) / float(px.x) * 2.0 - 1.0)
			var ny: float = absf((float(y) + 0.5) / float(px.y) * 2.0 - 1.0)
			var d: float = maxf(pow(nx, 5.0), pow(ny, 2.0))
			img.set_pixel(x, y, Color(0.0, 0.0, 0.0, clampf(1.0 - d, 0.0, 1.0) * shadow_strength))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = ImageTexture.create_from_image(img)
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = size
	var m: MeshInstance3D = MeshInstance3D.new()
	m.name = "Shadow"
	m.mesh = quad
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0.0, 0.01, 0.0)
	return m


## Humo a «píxeles» (bolitas de 8x8 sin filtrar) que sube, crece y se desvanece.
func _make_smoke() -> CPUParticles3D:
	var puff: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y: int in 8:
		for x: int in 8:
			var d: float = Vector2(float(x) - 3.5, float(y) - 3.5).length()
			puff.set_pixel(x, y, Color(0.82, 0.82, 0.88, 1.0) if d < 3.6 else Color(1, 1, 1, 0))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = ImageTexture.create_from_image(puff)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	quad.material = mat
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.0)])
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.5))
	curve.add_point(Vector2(1.0, 1.6))
	var p: CPUParticles3D = CPUParticles3D.new()
	p.name = "Smoke"
	p.position = exhaust_offset
	p.amount = smoke_amount
	p.lifetime = smoke_lifetime
	p.local_coords = false
	p.mesh = quad
	p.direction = Vector3(1.0, 0.7, 0.2)
	p.spread = 18.0
	p.initial_velocity_min = 0.22
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0.0, 0.22, 0.0)
	p.damping_min = 0.25
	p.damping_max = 0.5
	p.color_ramp = grad
	p.scale_amount_curve = curve
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _process(delta: float) -> void:
	if _sprite == null or idle_vibration <= 0.0:
		return
	_clock += delta
	_sprite.position.y = _base_y + (sin(_clock * 41.0) * 0.6 + sin(_clock * 17.0) * 0.4) * idle_vibration
