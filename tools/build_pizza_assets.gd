extends SceneTree
## Genera lo necesario para la escena de la pizza:
## - Microondas voxel: res://assets/models/props/livingroom/microwave.res
##   (origen abajo-detrás-centro, frente hacia +z; huella x [-8, 8), z [0, 12) vóxeles de 1/32 m).
## - Icono de inventario (128×128): res://assets/ui/items/icon_pizza.png
## - Primer plano comiendo (816×456): res://assets/ui/items/pov_pizza.png
## Uso: godot --headless --path . -s res://tools/build_pizza_assets.gd

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"
const MODEL_DIR: String = "res://assets/models/props/livingroom/"
const UI_DIR: String = "res://assets/ui/items/"

const BODY: Color = Color("e4e2da")
const BODY_SHADE: Color = Color("c8c6be")
const DARK: Color = Color("24262e")
const GLASS: Color = Color("2f3a40")
const METAL: Color = Color("c9ccd6")
const DISPLAY: Color = Color("6fe08a")

const CRUST: Color = Color("d9a05b")
const CRUST_DARK: Color = Color("b07a3e")
const CHEESE: Color = Color("f4cf5f")
const CHEESE_LIGHT: Color = Color("fbe39a")
const SAUCE: Color = Color("c8452f")
const PEPPERONI: Color = Color("a8322a")
const PEPPERONI_DARK: Color = Color("7d2320")
const BASIL: Color = Color("4f9a5a")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(MODEL_DIR)
	DirAccess.make_dir_recursive_absolute(UI_DIR)
	var voxel: Material = load(VOXEL_MAT)
	var mesh: ArrayMesh = _microwave().build(voxel)
	print("microwave.res -> ", error_string(ResourceSaver.save(mesh, MODEL_DIR + "microwave.res")))
	_save_png(_icon(), "icon_pizza.png")
	_save_png(_pov(), "pov_pizza.png")
	quit()


func _save_png(img: Image, file: String) -> void:
	print(file, " -> ", error_string(img.save_png(UI_DIR + file)))


func _microwave() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 271
	b.box(Vector3i(-8, 0, 0), Vector3i(8, 10, 12), BODY, 0.015)
	b.box(Vector3i(-8, 0, 11), Vector3i(8, 1, 12), BODY_SHADE, 0.0)
	# Puerta: marco, cristal oscuro con rejilla.
	b.box(Vector3i(-8, 1, 12), Vector3i(4, 10, 13), BODY_SHADE, 0.01)
	b.box(Vector3i(-7, 2, 12), Vector3i(3, 9, 14), GLASS, 0.0)
	for x: int in range(-6, 3, 2):
		for y: int in range(3, 9, 2):
			b.set_voxel(Vector3i(x, y, 13), GLASS.lightened(0.08), 0.0)
	b.box(Vector3i(2, 3, 14), Vector3i(3, 8, 15), METAL, 0.0) # Tirador.
	# Panel de control: pantalla verde y botones.
	b.box(Vector3i(4, 1, 12), Vector3i(8, 10, 13), DARK, 0.01)
	b.box(Vector3i(5, 7, 13), Vector3i(7, 9, 14), DISPLAY, 0.0)
	for y: int in [5, 3]:
		b.set_voxel(Vector3i(5, y, 13), METAL, 0.0)
		b.set_voxel(Vector3i(6, y, 13), METAL, 0.0)
	b.box(Vector3i(5, 1, 13), Vector3i(7, 2, 14), Color("e8645a"), 0.0) # Botón de abrir.
	# Patas.
	for x: int in [-7, 6]:
		b.box(Vector3i(x, -1, 1), Vector3i(x + 1, 0, 2), DARK, 0.0)
		b.box(Vector3i(x, -1, 10), Vector3i(x + 1, 0, 11), DARK, 0.0)
	b.origin_offset = Vector3(0.0, VoxelBuilder.VOXEL_SIZE, 0.0)
	return b


## Pizza vista desde arriba en una rejilla `size`×`size`; `bite` quita una porción (ángulo inicial).
func _pizza(img: Image, cx: float, cy: float, r: float, rx_scale: float, bite: bool) -> void:
	var peppers: Array[Vector2] = [Vector2(-0.45, -0.3), Vector2(0.35, -0.42), Vector2(0.05, 0.1),
		Vector2(-0.3, 0.45), Vector2(0.5, 0.25), Vector2(-0.6, 0.12), Vector2(0.15, 0.6)]
	var x0: int = int(cx - r * rx_scale) - 1
	var x1: int = int(cx + r * rx_scale) + 1
	for y: int in range(int(cy - r) - 1, int(cy + r) + 2):
		for x: int in range(x0, x1 + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var u: float = (x + 0.5 - cx) / (r * rx_scale)
			var v: float = (y + 0.5 - cy) / r
			var d: float = sqrt(u * u + v * v)
			if d > 1.0:
				continue
			if bite:
				var ang: float = atan2(v, u)
				if ang > -0.35 and ang < 0.55:
					continue
			var col: Color = CHEESE
			if d > 0.86:
				col = CRUST_DARK if d > 0.95 else CRUST
			elif d > 0.8:
				col = SAUCE
			else:
				var n: float = _noise(x, y)
				if n > 0.8:
					col = CHEESE_LIGHT
				elif n < 0.04:
					col = SAUCE
				for p: Vector2 in peppers:
					var pd: float = Vector2(u, v).distance_to(p)
					if pd < 0.14:
						col = PEPPERONI_DARK if pd > 0.11 else PEPPERONI
				if _noise(x * 3, y * 7) > 0.985:
					col = BASIL
			img.set_pixel(x, y, col)


func _icon() -> Image:
	var s: int = 32
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_pizza(img, 16.0, 16.0, 13.0, 1.0, false)
	# Escarcha: es congelada.
	for p: Vector2i in [Vector2i(9, 10), Vector2i(20, 8), Vector2i(23, 19), Vector2i(12, 22), Vector2i(17, 15)]:
		img.set_pixelv(p, Color("eaf6ff"))
	_outline(img, Color("3a2418"))
	img.resize(128, 128, Image.INTERPOLATE_NEAREST)
	return img


## Primer plano: mesa de la cocina, plato con la pizza blandita y una porción en la mano.
func _pov() -> Image:
	var w: int = 204
	var h: int = 114
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	# Mesa de madera con vetas.
	for y: int in h:
		for x: int in w:
			var grain: float = sin(y * 0.55 + sin(x * 0.03) * 2.0) * 0.5 + 0.5
			var base: Color = Color("8a5a3c").lerp(Color("a8744e"), grain * 0.6)
			if y % 19 == 0:
				base = Color("6b432c")
			img.set_pixel(x, y, base.darkened(_noise(x, y) * 0.06))
	# Plato.
	for y: int in h:
		for x: int in w:
			var u: float = (x + 0.5 - 96.0) / 70.0
			var v: float = (y + 0.5 - 62.0) / 44.0
			var d: float = sqrt(u * u + v * v)
			if d <= 1.0:
				img.set_pixel(x, y, Color("eeece4") if d < 0.9 else Color("d2d4d6"))
			elif d <= 1.04:
				img.set_pixel(x, y, Color("9a9a96"))
	_pizza(img, 96.0, 60.0, 34.0, 1.5, true)
	# Vapor.
	for i: int in 3:
		for t: int in 14:
			var x: int = 80 + i * 16 + int(sin(t * 0.7 + i) * 2.0)
			var y: int = 22 - t
			if y >= 0 and t % 3 != 2:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color.WHITE, 0.45))
	# Mano con la porción (abajo a la derecha).
	var slice: Image = Image.create(60, 48, false, Image.FORMAT_RGBA8)
	slice.fill(Color(0, 0, 0, 0))
	# Triángulo: punta arriba-izquierda (hacia la pizza), corteza en el lado abajo-derecha.
	var tip: Vector2 = Vector2(3, 4)
	var c1: Vector2 = Vector2(58, 22)
	var c2: Vector2 = Vector2(26, 46)
	var crust_n: Vector2 = (c2 - c1).orthogonal().normalized()
	if crust_n.dot(tip - c1) > 0.0:
		crust_n = -crust_n
	for y: int in 48:
		for x: int in 60:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5)
			if not Geometry2D.point_is_inside_triangle(p, tip, c1, c2):
				continue
			var to_crust: float = -crust_n.dot(p - c1) # Distancia al borde de la corteza.
			var col: Color = CHEESE if _noise(x + 300, y) > 0.05 else SAUCE
			if _noise(x + 77, y + 5) > 0.85:
				col = CHEESE_LIGHT
			if to_crust < 5.0:
				col = CRUST_DARK if to_crust < 1.5 else CRUST
			elif p.distance_to(Vector2(34, 27)) < 5.0:
				col = PEPPERONI_DARK if p.distance_to(Vector2(34, 27)) > 4.0 else PEPPERONI
			elif p.distance_to(Vector2(20, 20)) < 3.5:
				col = PEPPERONI
			slice.set_pixel(x, y, col)
	# Queso fundido colgando.
	for i: int in 3:
		for t: int in 6 + i * 3:
			slice.set_pixel(18 + i * 5, mini(20 + t, 47), CHEESE_LIGHT)
	_outline(slice, Color("3a2418"))
	img.blend_rect(slice, Rect2i(0, 0, 60, 48), Vector2i(138, 54))
	# Dedos.
	var skin: Color = Color("e0b48c")
	for f: int in 3:
		for y: int in range(96 + f * 5, 101 + f * 5):
			for x: int in range(172 + f * 2, 204):
				if y < h:
					img.set_pixel(x, y, skin.darkened(0.12) if y == 100 + f * 5 else skin)
	img.resize(816, 456, Image.INTERPOLATE_NEAREST)
	return img


func _outline(img: Image, c: Color) -> void:
	var src: Image = img.duplicate() as Image
	for y: int in img.get_height():
		for x: int in img.get_width():
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and src.get_pixelv(q).a > 0.5:
					img.set_pixel(x, y, c)
					break


func _noise(x: int, y: int) -> float:
	var n: int = x * 374761393 + y * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0
