extends SceneTree
## Genera el mueble de la tele (tvstand.res): mueble bajo con consola, mando y maceta,
## tele plana con pie y pantalla (superficie aparte con voxel_screen_tv, la tiñe DynamicLight).
## Uso: godot --headless --path . -s res://tools/build_tv.gd
## Vóxeles de 1/32 m. Huella: x [-15, 15), z [-8, 8) (igual que la colisión del mueble).

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"
const SCREEN_MAT: String = "res://assets/materials/voxel/screen_tv.tres"

const WOOD: Color = Color("7a5038")
const WOOD_DARK: Color = Color("4e3222")
const WOOD_LIGHT: Color = Color("94664a")
const BRASS: Color = Color("d9b25c")
const PLASTIC: Color = Color("1c1c22")
const PLASTIC_EDGE: Color = Color("33333d")
const CONSOLE: Color = Color("d8d8de")
const CONSOLE_DARK: Color = Color("9a9aa6")
const LED: Color = Color("ff8a2a")
const POT: Color = Color("c06a48")
const PLANT: Color = Color("4f9a5a")
const PLANT_DARK: Color = Color("3a7444")

## Pantalla: 26 x 15 píxeles (x -13..13, y 18..33).
const SCREEN_X0: int = -13
const SCREEN_X1: int = 13
const SCREEN_Y0: int = 18
const SCREEN_Y1: int = 33


func _initialize() -> void:
	var body: VoxelBuilder = _build_body()
	var screen: VoxelBuilder = _build_screen()
	var mesh: ArrayMesh = body.build(load(VOXEL_MAT))
	screen.build_into(mesh, load(SCREEN_MAT))
	var err: Error = ResourceSaver.save(mesh, "res://assets/models/props/tvstand.res")
	print("tvstand.res -> ", error_string(err))
	quit()


func _build_body() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 31
	# --- Mueble bajo.
	for px: int in [-15, 13]:
		for pz: int in [-8, 6]:
			b.box(Vector3i(px, 0, pz), Vector3i(px + 2, 2, pz + 2), WOOD_DARK, 0.03)
	b.wood_box(Vector3i(-15, 2, -8), Vector3i(15, 12, 8), WOOD, 0)
	b.wood_box(Vector3i(-16, 12, -9), Vector3i(16, 13, 9), WOOD_LIGHT, 0, 0.06) # Tapa con vuelo.
	# Hueco abierto a la izquierda (consola dentro).
	b.erase_box(Vector3i(-13, 4, -6), Vector3i(-1, 10, 8))
	b.wood_box(Vector3i(-13, 3, -6), Vector3i(-1, 4, 8), WOOD_DARK, 0)
	b.box(Vector3i(-11, 4, -3), Vector3i(-3, 6, 5), CONSOLE, 0.02)
	b.box(Vector3i(-11, 6, -3), Vector3i(-3, 7, 5), CONSOLE_DARK, 0.02)
	b.set_voxel(Vector3i(-10, 5, 5), LED, 0.0)
	b.box(Vector3i(-7, 5, 5), Vector3i(-4, 6, 6), CONSOLE_DARK, 0.0) # Ranura del disco.
	# Puerta derecha con marco y tirador.
	for x: int in range(1, 14):
		for y: int in range(3, 11):
			var edge: bool = x == 1 or x == 13 or y == 3 or y == 10
			if edge:
				b.set_voxel(Vector3i(x, y, 8), WOOD_DARK, 0.03)
	b.box(Vector3i(3, 6, 8), Vector3i(4, 8, 9), BRASS, 0.0)
	# Cajón inferior a lo ancho.
	for x: int in range(-14, 15):
		b.set_voxel(Vector3i(x, 2, 8), WOOD_DARK, 0.03)
	# --- Tele: pie, cuello, panel y trasera.
	b.box(Vector3i(-5, 13, -4), Vector3i(5, 14, 2), PLASTIC_EDGE, 0.02)
	b.box(Vector3i(-1, 14, -3), Vector3i(1, 18, -1), PLASTIC, 0.02)
	b.box(Vector3i(-14, 17, -2), Vector3i(14, 34, 0), PLASTIC, 0.02)
	b.box(Vector3i(-10, 20, -4), Vector3i(10, 31, -2), PLASTIC_EDGE, 0.02)
	# Marco frontal (bisel) alrededor de la pantalla.
	for x: int in range(-14, 14):
		for y: int in range(17, 34):
			var inside: bool = x >= SCREEN_X0 and x < SCREEN_X1 and y >= SCREEN_Y0 and y < SCREEN_Y1
			if not inside:
				b.set_voxel(Vector3i(x, y, 0), PLASTIC, 0.02)
	b.set_voxel(Vector3i(0, 17, 1), Color("8a8a96"), 0.0) # Logo.
	b.set_voxel(Vector3i(11, 17, 1), Color("ff3b3b"), 0.0) # Piloto de encendido.
	# --- Mando sobre el mueble.
	b.box(Vector3i(5, 13, 3), Vector3i(11, 14, 6), PLASTIC_EDGE, 0.02)
	b.box(Vector3i(5, 13, 2), Vector3i(6, 14, 3), PLASTIC_EDGE, 0.02)
	b.box(Vector3i(10, 13, 2), Vector3i(11, 14, 3), PLASTIC_EDGE, 0.02)
	b.set_voxel(Vector3i(6, 14, 4), Color("e8645a"), 0.0)
	b.set_voxel(Vector3i(9, 14, 4), Color("3f8fd8"), 0.0)
	b.set_voxel(Vector3i(8, 14, 3), Color("6cc070"), 0.0)
	# --- Maceta con cactus.
	b.box(Vector3i(-15, 13, 2), Vector3i(-11, 16, 6), POT, 0.04)
	b.box(Vector3i(-15, 16, 2), Vector3i(-11, 17, 6), POT.darkened(0.2), 0.03)
	b.box(Vector3i(-14, 17, 3), Vector3i(-12, 23, 5), PLANT, 0.06)
	b.box(Vector3i(-15, 19, 3), Vector3i(-14, 21, 4), PLANT_DARK, 0.05)
	b.box(Vector3i(-12, 20, 3), Vector3i(-11, 22, 4), PLANT_DARK, 0.05)
	b.set_voxel(Vector3i(-13, 23, 4), Color("ff9ac0"), 0.0) # Flor.
	return b


## Pantalla: menú de un videojuego (cielo, título, opciones y personaje).
func _build_screen() -> VoxelBuilder:
	var s: VoxelBuilder = VoxelBuilder.new()
	s.seed_value = 5
	var h: int = SCREEN_Y1 - SCREEN_Y0
	for x: int in range(SCREEN_X0, SCREEN_X1):
		for y: int in range(SCREEN_Y0, SCREEN_Y1):
			var u: int = x - SCREEN_X0 # 0..25 (izquierda → derecha)
			var v: int = SCREEN_Y1 - 1 - y # 0..14 (arriba → abajo)
			var t: float = float(v) / float(h - 1)
			var col: Color = Color("1a2366").lerp(Color("6b3f9e"), t)
			if (u * 7 + v * 13) % 23 == 0 and v < 9:
				col = Color("cfd8ff") # Estrellas.
			if v >= 12:
				col = Color("2e7d4f") if v == 12 else Color("1f5a3a") # Suelo.
			# Título.
			if v == 2 and u >= 3 and u <= 14:
				col = Color("ffd166")
			if v == 3 and u >= 4 and u <= 13:
				col = Color("ef8a3c")
			# Opciones del menú (la segunda resaltada con cursor).
			if v == 6 and u >= 5 and u <= 11:
				col = Color("ffffff")
			if v == 8 and u >= 5 and u <= 12:
				col = Color("ffd166")
			if v == 8 and u == 3:
				col = Color("ffd166")
			if v == 10 and u >= 5 and u <= 10:
				col = Color("ffffff")
			# Personaje a la derecha.
			if u >= 18 and u <= 20 and v >= 7 and v <= 11:
				col = Color("e8645a") if v <= 8 else Color("3f8fd8")
			if u == 19 and v == 6:
				col = Color("ffcc99")
			s.set_voxel(Vector3i(x, y, 0), col, 0.0)
	return s
