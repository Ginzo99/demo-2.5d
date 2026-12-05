extends SceneTree
## Genera el baño: muebles voxel en res://assets/models/props/bathroom/ y texturas
## (azulejos de suelo y pared, ventana esmerilada) en res://assets/textures/bathroom/.
## Uso: godot --headless --path . -s res://tools/build_bathroom.gd
## Vóxeles de 1/32 m. Frente de cada mueble hacia +z; muebles de suelo con origen en el suelo,
## los de pared con origen en la pared (z = 0).

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"
const SHADE_MAT: String = "res://assets/materials/voxel/lamp_shade_outlined.tres"
const MODEL_DIR: String = "res://assets/models/props/bathroom/"
const TEX_DIR: String = "res://assets/textures/bathroom/"

const PORCELAIN: Color = Color("f2f1ec")
const PORCELAIN_SHADE: Color = Color("d3d7dd")
const WATER: Color = Color("8fc6e8")
const CHROME: Color = Color("c9ccd6")
const CHROME_DARK: Color = Color("8d93a3")
const WOOD: Color = Color("a8744e")
const WOOD_DARK: Color = Color("7a4c32")
const GLASS: Color = Color("9fc4d6")
const GLASS_LIGHT: Color = Color("d8ecf4")
const CURTAIN: Color = Color("3f8f8a")
const CURTAIN_DARK: Color = Color("2f6d69")
const FISH: Color = Color("f2a7a0")
const DUCK: Color = Color("ffcf3d")
const BEAK: Color = Color("f08a2a")
const TOWEL_BLUE: Color = Color("3f6fc4")
const TOWEL_PINK: Color = Color("e27a9a")
const TOWEL_STRIPE: Color = Color("f4efe2")
const LIGHT: Color = Color("f6e6c4")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(MODEL_DIR)
	DirAccess.make_dir_recursive_absolute(TEX_DIR)
	var voxel: Material = load(VOXEL_MAT)
	var shade: Material = load(SHADE_MAT)

	_save(_toilet().build(voxel), "toilet.res")
	_save(_sink().build(voxel), "sink.res")
	var mirror: ArrayMesh = _mirror().build(voxel)
	_mirror_light().build_into(mirror, shade)
	_save(mirror, "mirror.res")
	_save(_bathtub().build(voxel), "bathtub.res")
	_save(_towel_rail().build(voxel), "towel_rail.res")
	_save(_shelf().build(voxel), "shelf.res")
	_save(_paper_holder().build(voxel), "paper_holder.res")
	_save(_bath_mat().build(voxel), "bath_mat.res")
	_save(_scale().build(voxel), "scale.res")

	_save_png(_floor_tiles(), "floor_tiles.png")
	_save_png(_wall_tiles(), "wall_tiles.png")
	_save_png(_frosted_window(), "frosted_window.png")
	quit()


func _save(mesh: ArrayMesh, file: String) -> void:
	print(file, " -> ", error_string(ResourceSaver.save(mesh, MODEL_DIR + file)))


func _save_png(img: Image, file: String) -> void:
	print(file, " -> ", error_string(img.save_png(TEX_DIR + file)))


# --------------------------------------------------------------- Ayudas voxel

## Elipse rellena en el plano XZ entre y0 e y1 (centro en cx, cz).
func _ellipse(b: VoxelBuilder, cx: float, cz: float, rx: float, rz: float, y0: int, y1: int, color: Color, jitter: float = 0.02) -> void:
	for x: int in range(floori(cx - rx), ceili(cx + rx) + 1):
		for z: int in range(floori(cz - rz), ceili(cz + rz) + 1):
			var dx: float = (float(x) + 0.5 - cx) / rx
			var dz: float = (float(z) + 0.5 - cz) / rz
			if dx * dx + dz * dz <= 1.0:
				b.box(Vector3i(x, y0, z), Vector3i(x + 1, y1, z + 1), color, jitter)


func _erase_ellipse(b: VoxelBuilder, cx: float, cz: float, rx: float, rz: float, y0: int, y1: int) -> void:
	for x: int in range(floori(cx - rx), ceili(cx + rx) + 1):
		for z: int in range(floori(cz - rz), ceili(cz + rz) + 1):
			var dx: float = (float(x) + 0.5 - cx) / rx
			var dz: float = (float(z) + 0.5 - cz) / rz
			if dx * dx + dz * dz <= 1.0:
				b.erase_box(Vector3i(x, y0, z), Vector3i(x + 1, y1, z + 1))


## Cilindro tumbado a lo largo de X (rollos de papel, toallas enrolladas).
func _roll_x(b: VoxelBuilder, x0: int, x1: int, cy: float, cz: float, r: float, color: Color) -> void:
	for y: int in range(floori(cy - r), ceili(cy + r) + 1):
		for z: int in range(floori(cz - r), ceili(cz + r) + 1):
			if Vector2(float(y) + 0.5 - cy, float(z) + 0.5 - cz).length() <= r:
				b.box(Vector3i(x0, y, z), Vector3i(x1, y + 1, z + 1), color, 0.02)


# --------------------------------------------------------------- Váter

## Váter con la tapa levantada. Asiento a 14 vóxeles (0,44 m); centro del asiento en z = 2,5 (0,08 m).
## Huella x [-8, 8), z [-11, 9).
func _toilet() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 101
	_ellipse(b, 0.0, 2.0, 4.0, 4.5, 0, 8, PORCELAIN_SHADE) # Pie.
	_ellipse(b, 0.0, 2.5, 6.0, 6.5, 8, 13, PORCELAIN) # Taza.
	_erase_ellipse(b, 0.0, 2.5, 4.3, 4.8, 10, 13)
	_ellipse(b, 0.0, 2.5, 4.3, 4.8, 10, 11, WATER, 0.04) # Agua.
	b.box(Vector3i(-3, 8, -8), Vector3i(3, 14, -3), PORCELAIN_SHADE, 0.02) # Unión con la cisterna.
	# Asiento (aro) blanco roto.
	_ellipse(b, 0.0, 2.5, 6.3, 6.8, 13, 14, Color("ebe7de"))
	_erase_ellipse(b, 0.0, 2.5, 4.0, 4.5, 13, 14)
	# Tapa levantada contra la cisterna.
	b.box(Vector3i(-5, 14, -6), Vector3i(5, 27, -5), Color("ebe7de"), 0.02)
	b.box(Vector3i(-4, 14, -5), Vector3i(4, 15, -4), CHROME_DARK, 0.0) # Bisagra.
	# Cisterna.
	b.box(Vector3i(-7, 14, -10), Vector3i(7, 30, -6), PORCELAIN, 0.02)
	b.box(Vector3i(-8, 30, -11), Vector3i(8, 32, -5), PORCELAIN_SHADE, 0.02)
	b.box(Vector3i(-2, 32, -9), Vector3i(2, 33, -7), CHROME, 0.0) # Pulsador.
	return b


# --------------------------------------------------------------- Lavabo

## Mueble de lavabo con encimera, seno, grifo, vaso con cepillos y jabón. Huella x [-12, 12), z [-9, 8).
func _sink() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 111
	b.box(Vector3i(-11, 0, -8), Vector3i(11, 2, 6), WOOD_DARK, 0.03) # Zócalo.
	b.wood_box(Vector3i(-11, 2, -8), Vector3i(11, 26, 7), WOOD, 0)
	for dx: int in [-10, 1]:
		b.wood_box(Vector3i(dx, 4, 7), Vector3i(dx + 9, 24, 8), WOOD.lightened(0.1), 0, 0.05)
	b.box(Vector3i(-2, 13, 8), Vector3i(-1, 17, 9), CHROME, 0.0)
	b.box(Vector3i(1, 13, 8), Vector3i(2, 17, 9), CHROME, 0.0)
	# Encimera con seno.
	b.box(Vector3i(-12, 26, -9), Vector3i(12, 28, 8), PORCELAIN, 0.02)
	_erase_ellipse(b, 0.0, 0.0, 7.0, 5.0, 26, 28)
	_ellipse(b, 0.0, 0.0, 7.0, 5.0, 25, 26, PORCELAIN_SHADE)
	b.set_voxel(Vector3i(0, 25, 0), CHROME_DARK, 0.0) # Desagüe.
	# Grifo.
	b.box(Vector3i(-1, 28, -8), Vector3i(1, 34, -6), CHROME, 0.02)
	b.box(Vector3i(-1, 32, -6), Vector3i(1, 34, -2), CHROME, 0.02)
	b.box(Vector3i(-3, 34, -8), Vector3i(3, 35, -6), CHROME_DARK, 0.0)
	# Vaso con cepillos de dientes.
	b.box(Vector3i(7, 28, -6), Vector3i(10, 33, -3), GLASS, 0.04)
	b.box(Vector3i(7, 33, -5), Vector3i(8, 37, -4), Color("e8645a"), 0.0)
	b.box(Vector3i(9, 33, -6), Vector3i(10, 38, -5), Color("4f9a5a"), 0.0)
	b.box(Vector3i(8, 33, -4), Vector3i(9, 36, -3), Color("3f6fc4"), 0.0)
	# Pasta de dientes tumbada y dispensador de jabón.
	b.box(Vector3i(4, 28, 3), Vector3i(10, 29, 5), Color("f4efe2"), 0.02)
	b.box(Vector3i(10, 28, 3), Vector3i(11, 29, 5), Color("e8645a"), 0.0)
	b.box(Vector3i(-10, 28, -6), Vector3i(-7, 33, -3), Color("e27a9a"), 0.04)
	b.box(Vector3i(-9, 33, -5), Vector3i(-8, 35, -4), CHROME, 0.0)
	return b


# --------------------------------------------------------------- Espejo

## Espejo de pared con aplique de luz encima. Origen en la pared, en el borde inferior.
func _mirror() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 121
	b.box(Vector3i(-11, 0, 0), Vector3i(11, 27, 1), PORCELAIN, 0.02) # Marco.
	for x: int in range(-10, 10):
		for y: int in range(1, 26):
			var streak: bool = (x + y) % 11 == 0 or (x + y) % 11 == 1
			var c: Color = GLASS.lerp(GLASS_LIGHT, float(y) / 30.0)
			if streak and y > 6:
				c = GLASS_LIGHT
			b.set_voxel(Vector3i(x, y, 1), c, 0.01)
	b.box(Vector3i(-9, 27, 0), Vector3i(9, 28, 2), CHROME, 0.0) # Soporte del aplique.
	return b


func _mirror_light() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 123
	b.box(Vector3i(-8, 28, 0), Vector3i(8, 30, 3), LIGHT, 0.0)
	return b


# --------------------------------------------------------------- Bañera

## Bañera empotrada a lo largo de X con grifo, patito, botes y cortina medio corrida.
## Huella x [-25, 25), z [-12, 13). El grifo está en -X; la cortina cuelga en el frente (+z).
func _bathtub() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 131
	b.box(Vector3i(-25, 0, -12), Vector3i(25, 18, 12), PORCELAIN, 0.02)
	b.erase_box(Vector3i(-23, 3, -10), Vector3i(23, 18, 10))
	b.box(Vector3i(-23, 3, -10), Vector3i(23, 4, 10), PORCELAIN_SHADE, 0.02)
	b.box(Vector3i(-25, 17, -12), Vector3i(25, 18, 12), Color("e4e2dc"), 0.02)
	b.erase_box(Vector3i(-23, 17, -10), Vector3i(23, 18, 10))
	b.box(Vector3i(-25, 0, 11), Vector3i(25, 1, 12), PORCELAIN_SHADE, 0.0) # Sombra del zócalo.
	b.set_voxel(Vector3i(-20, 4, 0), CHROME_DARK, 0.0) # Desagüe.
	# Grifo y alcachofa.
	b.box(Vector3i(-25, 18, -2), Vector3i(-23, 24, 0), CHROME, 0.02)
	b.box(Vector3i(-23, 22, -2), Vector3i(-19, 24, 0), CHROME, 0.02)
	b.box(Vector3i(-25, 18, -6), Vector3i(-24, 52, -5), CHROME, 0.0) # Barra de la ducha.
	b.box(Vector3i(-25, 48, -7), Vector3i(-22, 52, -3), CHROME_DARK, 0.0)
	# Patito de goma en el borde.
	b.box(Vector3i(14, 18, 9), Vector3i(19, 21, 12), DUCK, 0.03)
	b.box(Vector3i(17, 21, 9), Vector3i(20, 24, 12), DUCK, 0.03)
	b.box(Vector3i(20, 22, 10), Vector3i(22, 23, 11), BEAK, 0.0)
	b.set_voxel(Vector3i(19, 23, 12), Color("2b2d42"), 0.0)
	# Botes de champú en el borde de atrás.
	for i: int in 3:
		var x: int = -18 + i * 4
		var col: Color = [Color("4f9a5a"), Color("e8645a"), Color("6b7fc4")][i]
		b.box(Vector3i(x, 18, -12), Vector3i(x + 3, 24 + i * 2, -10), col, 0.04)
		b.box(Vector3i(x + 1, 24 + i * 2, -11), Vector3i(x + 2, 25 + i * 2, -10), Color("f4efe2"), 0.0)
	# Barra y cortina (medio corrida hacia el grifo), con pliegues y pececitos.
	b.box(Vector3i(-25, 60, 11), Vector3i(25, 61, 12), CHROME, 0.0)
	for x: int in range(-25, -4):
		var fold: int = 0 if (x / 2) % 2 == 0 else 1
		for y: int in range(20, 60):
			var c: Color = CURTAIN if fold == 0 else CURTAIN_DARK
			if (x * 3 + y * 5) % 23 == 0 and y < 56:
				c = FISH
			b.set_voxel(Vector3i(x, y, 12 + fold), c, 0.03)
		if x % 4 == 0:
			b.set_voxel(Vector3i(x, 59, 13), CHROME_DARK, 0.0) # Anillas.
	return b


# --------------------------------------------------------------- Pared

## Toallero con dos toallas. Origen en la pared a la altura de la barra.
func _towel_rail() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 141
	for bx: int in [-12, 11]:
		b.box(Vector3i(bx, -1, 0), Vector3i(bx + 1, 2, 4), CHROME, 0.0)
	b.box(Vector3i(-12, 0, 3), Vector3i(12, 1, 4), CHROME, 0.0)
	_towel(b, -10, -1, TOWEL_BLUE, 20)
	_towel(b, 1, 10, TOWEL_PINK, 15)
	return b


func _towel(b: VoxelBuilder, x0: int, x1: int, color: Color, drop: int) -> void:
	for x: int in range(x0, x1):
		for y: int in range(-drop, 2):
			var stripe: bool = y == -drop + 3 or y == -drop + 4
			var c: Color = TOWEL_STRIPE if stripe else color
			b.set_voxel(Vector3i(x, y, 4), c, 0.05) # Cara de delante.
		for y: int in range(-drop / 2, 2):
			b.set_voxel(Vector3i(x, y, 2), color.darkened(0.15), 0.05) # Cara de atrás.
		b.set_voxel(Vector3i(x, 1, 3), color.lightened(0.1), 0.04) # Doblez sobre la barra.


## Balda de pared con botes, una planta, rollos de papel y una vela. Origen en la pared, bajo la balda.
func _shelf() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 151
	b.wood_box(Vector3i(-14, 0, 0), Vector3i(14, 1, 6), WOOD, 0)
	for bx: int in [-11, 10]:
		b.box(Vector3i(bx, -3, 0), Vector3i(bx + 1, 0, 4), CHROME_DARK, 0.0)
	# Rollos de papel apilados.
	for i: int in 2:
		_roll_x(b, -13, -9, 3.0 + float(i) * 4.5, 3.0, 2.2, Color("f4f1e8"))
	# Botes y crema.
	b.box(Vector3i(-7, 1, 1), Vector3i(-4, 8, 4), Color("8fc1ea"), 0.04)
	b.box(Vector3i(-6, 8, 2), Vector3i(-5, 10, 3), CHROME, 0.0)
	b.box(Vector3i(-3, 1, 1), Vector3i(0, 5, 4), Color("f4efe2"), 0.03)
	b.box(Vector3i(-3, 5, 1), Vector3i(0, 6, 4), Color("e27a9a"), 0.0)
	# Planta en maceta.
	b.box(Vector3i(2, 1, 1), Vector3i(6, 5, 5), Color("c06a48"), 0.04)
	for p: Vector3i in [Vector3i(3, 6, 2), Vector3i(5, 7, 3), Vector3i(4, 8, 2), Vector3i(2, 7, 3), Vector3i(6, 6, 2), Vector3i(4, 9, 3)]:
		b.box(p, p + Vector3i(1, 2, 1), Color("4f9a5a"), 0.08)
	# Vela.
	b.box(Vector3i(9, 1, 2), Vector3i(12, 5, 5), Color("f4e3c8"), 0.02)
	b.set_voxel(Vector3i(10, 5, 3), Color("2b2d42"), 0.0)
	return b


## Portarrollos con su rollo. Origen en la pared.
func _paper_holder() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 161
	b.box(Vector3i(-1, -2, 0), Vector3i(1, 2, 1), CHROME, 0.0)
	b.box(Vector3i(-1, 0, 1), Vector3i(4, 1, 3), CHROME, 0.0)
	_roll_x(b, -2, 3, 0.5, 3.5, 2.6, Color("f4f1e8"))
	b.box(Vector3i(-2, -5, 5), Vector3i(3, -1, 6), Color("f4f1e8"), 0.01) # Tira colgando.
	return b


# --------------------------------------------------------------- Suelo

func _bath_mat() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 171
	for x: int in range(-13, 13):
		for z: int in range(-8, 8):
			var border: bool = x <= -11 or x >= 10 or z <= -7 or z >= 6
			b.set_voxel(Vector3i(x, 0, z), Color("8fc1ea") if border else Color("5d8fc9"), 0.08)
	for z: int in range(-8, 8, 2):
		b.set_voxel(Vector3i(-14, 0, z), Color("d8ecf4"), 0.0)
		b.set_voxel(Vector3i(13, 0, z), Color("d8ecf4"), 0.0)
	return b


func _scale() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 181
	b.box(Vector3i(-5, 0, -6), Vector3i(5, 1, 6), Color("e4e2dc"), 0.02)
	b.box(Vector3i(-2, 1, 2), Vector3i(2, 2, 5), Color("2b2d42"), 0.0)
	b.set_voxel(Vector3i(-1, 1, 3), Color("7fe07f"), 0.0)
	b.set_voxel(Vector3i(0, 1, 3), Color("7fe07f"), 0.0)
	b.box(Vector3i(-4, 1, -5), Vector3i(-1, 2, -1), Color("c9cbd2"), 0.0) # Huellas de los pies.
	b.box(Vector3i(1, 1, -5), Vector3i(4, 2, -1), Color("c9cbd2"), 0.0)
	return b


# --------------------------------------------------------------- Texturas

func _noise(x: int, y: int) -> float:
	var h: int = (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFF) / 255.0


## Suelo: baldosas de 16 px a cuadros crema / azul grisáceo con junta (32 x 32 = 4 baldosas).
func _floor_tiles() -> Image:
	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y: int in 32:
		for x: int in 32:
			var light: bool = (x / 16 + y / 16) % 2 == 0
			var c: Color = Color("efe8d6") if light else Color("7f9bb0")
			if x % 16 == 0 or y % 16 == 0:
				c = Color("9a9488") if light else Color("5d7486")
			elif x % 16 == 1 and y % 16 != 0:
				c = c.lightened(0.06)
			c = c.darkened((_noise(x, y) - 0.5) * 0.06)
			img.set_pixel(x, y, c)
	return img


## Pared: azulejo pequeño verde agua con junta clara y brillo (32 x 32 = 16 azulejos).
func _wall_tiles() -> Image:
	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y: int in 32:
		for x: int in 32:
			var c: Color = Color("cfe6df")
			if x % 8 == 0 or y % 8 == 0:
				c = Color("eef2ee")
			elif x % 8 == 1 and y % 8 == 1:
				c = Color("f2fbf8") # Brillo.
			elif x % 8 == 7 or y % 8 == 7:
				c = Color("b5d1c9")
			img.set_pixel(x, y, c.darkened((_noise(x, y) - 0.5) * 0.04))
	return img


## Ventana esmerilada de noche, con travesaño en cruz (24 x 18).
func _frosted_window() -> Image:
	var img: Image = Image.create_empty(24, 18, false, Image.FORMAT_RGBA8)
	for y: int in 18:
		for x: int in 24:
			var t: float = float(y) / 17.0
			var c: Color = Color("6f8fd0").lerp(Color("324a8a"), t)
			c = c.lightened((_noise(x * 3, y * 5) - 0.5) * 0.18)
			if x == 11 or x == 12 or y == 8:
				c = Color("e4e8ee")
			img.set_pixel(x, y, c)
	# Reflejo de la luna, difuso.
	for p: Vector2i in [Vector2i(17, 3), Vector2i(18, 3), Vector2i(17, 4), Vector2i(18, 4), Vector2i(19, 4), Vector2i(18, 5)]:
		img.set_pixel(p.x, p.y, Color("dfe8ff"))
	return img
