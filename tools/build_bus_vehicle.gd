extends SceneTree
## Autobús urbano detallado, por piezas (res://assets/models/props/bus/), para BusModel.tscn:
##   bus_shell.res      Suelo, lateral de la acera (-z) con puertas, frontal, trasera, pasos de rueda.
##   bus_near.res       Lateral del conductor (+z) con anuncio. Se desvanece al subir (vista en corte).
##   bus_roof.res       Techo con climatizador y escotillas. También se desvanece.
##   bus_interior.res   Asientos, barras, asideros, cabina, conductor, validadora y carteles.
##   bus_glass_far.res / bus_glass_near.res   Cristales (material transparente aparte).
##   bus_lights.res     Faros, pilotos, letrero LED, tiras de luz interior (material emisivo).
##   bus_door_13.res / bus_door_16.res        Hojas de puerta (marco + cristal en 2 superficies).
##   bus_wheel.res      Rueda centrada en el origen (gira sobre Z).
## Ejes: frente hacia -x (circula hacia -x; la puerta queda a su derecha, en -z). Suelo interior en y = 0.
## 10 m de largo (x [-160, 160) vóxeles), 2,5 m de ancho (z [-40, 40)), 2,9 m de alto. Vóxel = 1/32 m.
## Uso: godot --headless --path . -s res://tools/build_bus_vehicle.gd

const VOXEL_MAT: String = "res://assets/materials/voxel/voxel.tres"
const GLASS_MAT: String = "res://assets/materials/bus/glass.tres"
const LIGHT_MAT: String = "res://assets/materials/bus/lights.tres"
const OUT: String = "res://assets/models/props/bus/"

const X0: int = -160
const X1: int = 160
const ZF: int = -40 # Lateral de la acera (puertas).
const ZN: int = 39 # Lateral del conductor (último vóxel).
const TOP: int = 92
const SKIRT: int = -3
const AXLE_F: int = -104
const AXLE_R: int = 100
const WHEEL_Y: int = 10
const WHEEL_R: float = 14.0

const DOOR_FRONT: Vector2i = Vector2i(-146, -120)
const DOOR_MID: Vector2i = Vector2i(-14, 18)
const DOOR_TOP: int = 80
const WIN_Y: Vector2i = Vector2i(32, 80)
## Travesaño horizontal de las ventanas (como en la referencia).
const MULLION: Vector2i = Vector2i(66, 68)
const WINDOWS_FAR: Array[Vector2i] = [Vector2i(-116, -84), Vector2i(-80, -48), Vector2i(-44, -18), Vector2i(22, 52), Vector2i(56, 86), Vector2i(90, 120), Vector2i(124, 154)]
const WINDOWS_NEAR: Array[Vector2i] = [Vector2i(-116, -84), Vector2i(-80, -48), Vector2i(-44, -14), Vector2i(-10, 18), Vector2i(22, 52), Vector2i(56, 86), Vector2i(90, 120), Vector2i(124, 154)]
const DRIVER_WIN: Vector2i = Vector2i(-154, -122)

const BLUE: Color = Color("2a6cc8")
const BLUE_DARK: Color = Color("1d4f99")
const NAVY: Color = Color("1b2a4a")
const CREAM: Color = Color("f1eee4")
const LIME: Color = Color("9fd34a")
const FRAME: Color = Color("1f2229")
const PANEL: Color = Color("efe6f1")
const PANEL_DARK: Color = Color("dccfe3")
const PANEL_BLUE: Color = Color("ddcde6")
const FLOOR: Color = Color("b8a8d6")
const FLOOR_DARK: Color = Color("a998cb")
const YELLOW: Color = Color("f2a33a") # Barras naranjas.
const SEAT: Color = Color("3f6fd8")
const SEAT_LIGHT: Color = Color("6f98ee")
const PINK: Color = Color("eab0d3")
const PINK_DARK: Color = Color("cf8fbd")
const PINK_LIGHT: Color = Color("f6d3e8")
const SILVER: Color = Color("d3cde0")
const SILVER_DARK: Color = Color("aaa3bd")
const SEAT_DARK: Color = Color("eab0d3")
const SEAT_RED: Color = Color("c9483b")
const METAL: Color = Color("8d93a3")
const METAL_DARK: Color = Color("5d6470")
const TYRE: Color = Color("24262e")
const GLASS_TINT: Color = Color("6f9ad0")
const SKIN: Color = Color("c98a5e")
const INK: Color = Color("2b2d42")
const WHITE: Color = Color("f4f2ea")

const FONT: Dictionary = {
	"G": ["011", "100", "101", "101", "011"],
	"X": ["101", "101", "010", "101", "101"],
	"Y": ["101", "101", "010", "010", "010"],
	"A": ["010", "101", "111", "101", "101"], "C": ["011", "100", "100", "100", "011"],
	"E": ["111", "100", "110", "100", "111"], "H": ["101", "101", "111", "101", "101"],
	"I": ["111", "010", "010", "010", "111"], "L": ["100", "100", "100", "100", "111"],
	"M": ["101", "111", "111", "101", "101"], "O": ["010", "101", "101", "101", "010"],
	"P": ["110", "101", "110", "100", "100"], "R": ["110", "101", "110", "101", "101"],
	"S": ["011", "100", "010", "001", "110"], "U": ["101", "101", "101", "101", "111"],
	"7": ["111", "001", "010", "010", "010"], "!": ["010", "010", "010", "000", "010"],
	"N": ["101", "111", "111", "111", "101"], "T": ["111", "010", "010", "010", "010"],
	"D": ["110", "101", "101", "101", "110"], "B": ["110", "101", "110", "101", "110"], "Z": ["111", "001", "010", "100", "111"],
	" ": ["000", "000", "000", "000", "000"],
}

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var voxel: Material = load(VOXEL_MAT)
	var glass: Material = load(GLASS_MAT)
	var lights: Material = load(LIGHT_MAT)
	_save(_shell().build(voxel), "bus_shell.res")
	_save(_near().build(voxel), "bus_near.res")
	_save(_roof().build(voxel), "bus_roof.res")
	_save(_interior().build(voxel), "bus_interior.res")
	_save(_glass_far().build(glass), "bus_glass_far.res")
	_save(_glass_near().build(glass), "bus_glass_near.res")
	_save(_lights().build(lights), "bus_lights.res")
	_save(_ceiling().build(voxel), "bus_ceiling.res")
	for w: int in [13, 16]:
		var leaf: ArrayMesh = _door_frame(w).build(voxel)
		_door_glass(w).build_into(leaf, glass)
		_save(leaf, "bus_door_%d.res" % w)
	_save(_wheel().build(voxel), "bus_wheel.res")
	quit()


func _save(mesh: ArrayMesh, file: String) -> void:
	print(file, " -> ", error_string(ResourceSaver.save(mesh, OUT + file)))


# ------------------------------------------------------------------ Ayudas

func _in_window(x: int, y: int, list: Array[Vector2i], ywin: Vector2i) -> bool:
	if y < ywin.x or y >= ywin.y or (y >= MULLION.x and y < MULLION.y):
		return false
	for w: Vector2i in list:
		if x >= w.x and x < w.y:
			return true
	return false


func _in_door(x: int, y: int) -> bool:
	if y >= DOOR_TOP:
		return false
	return (x >= DOOR_FRONT.x and x < DOOR_FRONT.y) or (x >= DOOR_MID.x and x < DOOR_MID.y)


func _in_arch(x: int, y: int) -> bool:
	for ax: int in [AXLE_F, AXLE_R]:
		if Vector2(x + 0.5 - ax, y + 0.5 - WHEEL_Y).length() <= WHEEL_R + 3.0 and y < 30:
			return true
	return false


## Color exterior de la carrocería según la altura (librea urbana).
func _livery(y: int) -> Color:
	if y < 4:
		return NAVY
	if y >= 74:
		return CREAM
	if y >= 28 and y < 31:
		return LIME
	return BLUE


func _text(b: VoxelBuilder, text: String, origin: Vector3i, axis_u: Vector3i, axis_v: Vector3i, scale: int, c: Color) -> void:
	var cursor: int = 0
	for ch: String in text:
		var glyph: Array = FONT.get(ch, FONT[" "])
		for gy: int in 5:
			var row: String = glyph[gy]
			for gx: int in 3:
				if row[gx] != "1":
					continue
				for sy: int in scale:
					for sx: int in scale:
						var u: int = cursor + gx * scale + sx
						var v: int = (4 - gy) * scale + sy
						b.set_voxel(origin + axis_u * u + axis_v * v, c, 0.0)
		cursor += 4 * scale


# ------------------------------------------------------------------ Carrocería

## Suelo, lateral de la acera con puertas, frontal y trasera, pasos de rueda.
func _shell() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 801
	# Suelo de goma con estrías; borde amarillo en las puertas.
	for x: int in range(X0 + 2, X1 - 2):
		for z: int in range(ZF + 2, ZN - 1):
			var c: Color = FLOOR_DARK if x % 5 == 0 else FLOOR
			if z <= ZF + 4 and ((x >= DOOR_FRONT.x and x < DOOR_FRONT.y) or (x >= DOOR_MID.x and x < DOOR_MID.y)):
				c = YELLOW # Felpudo naranja de la puerta.
			for y: int in range(-3, 0):
				b.set_voxel(Vector3i(x, y, z), c if y == -1 else FLOOR_DARK, 0.02)
	# Lateral de la acera (-z): exterior en librea, interior en panel.
	for x: int in range(X0 + 2, X1 - 2):
		for y: int in range(SKIRT, TOP):
			if _in_door(x, y) or _in_window(x, y, WINDOWS_FAR, WIN_Y) or _in_arch(x, y):
				continue
			var framed: bool = _near_opening(x, y, WINDOWS_FAR) or _near_door(x, y)
			b.set_voxel(Vector3i(x, y, ZF), FRAME if framed else _livery(y), 0.015)
			var pc: Color = _inner_panel(x, y)
			if y < 14 and _hash2(x * 3, y) > 0.84 - float(14 - y) * 0.02:
				pc = pc.darkened(0.2) # Mugre de los zapatos en el zócalo.
			b.set_voxel(Vector3i(x, y, ZF + 1), pc, 0.02)
	# Frontal (-x): parabrisas enorme, rejilla, parachoques. Esquinas achaflanadas.
	for z: int in range(ZF, ZN + 1):
		for y: int in range(SKIRT, TOP):
			if _chamfer(X0, z, y):
				continue
			var shield: bool = y >= 30 and y < 84 and z > ZF + 3 and z < ZN - 3
			if shield:
				continue
			var c: Color = _livery(y)
			if y >= 84:
				c = FRAME # Marco del letrero.
			elif y < 10:
				c = METAL_DARK if (z % 4 == 0) else NAVY
			elif y >= 12 and y < 22 and absi(z) < 26:
				c = FRAME if (y % 3 == 0) else METAL_DARK # Rejilla.
			b.set_voxel(Vector3i(X0, y, z), c, 0.015)
			b.set_voxel(Vector3i(X0 + 1, y, z), PANEL_DARK, 0.02)
	b.box(Vector3i(X0 - 2, SKIRT, ZF + 2), Vector3i(X0, 6, ZN - 1), METAL_DARK, 0.02) # Parachoques.
	b.box(Vector3i(X0 - 1, 4, -6), Vector3i(X0, 9, 6), WHITE, 0.0) # Matrícula.
	b.box(Vector3i(X0 - 2, 5, -4), Vector3i(X0 - 1, 8, 4), INK, 0.0)
	# Retrovisores (brazo y espejo) a ambos lados.
	for side: int in [-1, 1]:
		var zz: int = ZF - 1 if side < 0 else ZN + 1
		b.box(Vector3i(X0 + 2, 74, zz), Vector3i(X0 + 4, 76, zz + side * 8), FRAME, 0.0)
		b.box(Vector3i(X0 - 2, 58, zz + side * 7), Vector3i(X0 + 4, 76, zz + side * 9), FRAME, 0.0)
		b.box(Vector3i(X0 - 3, 60, zz + side * 7), Vector3i(X0 - 2, 74, zz + side * 9), Color("9cc3e6"), 0.0)
	# Limpiaparabrisas.
	for i: int in 2:
		var z0: int = -20 + i * 26
		for t: int in 18:
			b.set_voxel(Vector3i(X0 - 1, 31 + t / 2, z0 + t), FRAME, 0.0)
	# Trasera (+x): luna, rejilla del motor, parachoques.
	for z: int in range(ZF, ZN + 1):
		for y: int in range(SKIRT, TOP):
			if _chamfer(X1 - 1, z, y):
				continue
			var rear_win: bool = y >= 50 and y < 82 and z > ZF + 6 and z < ZN - 6
			if rear_win:
				continue
			var c: Color = _livery(y)
			if y >= 14 and y < 42 and absi(z) < 28:
				c = FRAME if (y % 2 == 0) else METAL_DARK # Rejilla del motor.
			b.set_voxel(Vector3i(X1 - 1, y, z), c, 0.015)
			b.set_voxel(Vector3i(X1 - 2, y, z), PANEL_DARK, 0.02)
	b.box(Vector3i(X1, SKIRT, ZF + 2), Vector3i(X1 + 2, 6, ZN - 1), METAL_DARK, 0.02)
	b.box(Vector3i(X1, 6, -6), Vector3i(X1 + 1, 11, 6), WHITE, 0.0)
	b.box(Vector3i(X1 + 1, 7, -4), Vector3i(X1 + 2, 10, 4), INK, 0.0)
	b.box(Vector3i(X1 - 4, -6, ZN - 10), Vector3i(X1 + 1, -3, ZN - 7), METAL_DARK, 0.0) # Tubo de escape.
	# Pasos de rueda interiores (bajo los asientos / estantes de equipaje).
	for ax: int in [AXLE_F, AXLE_R]:
		for zr: Vector2i in [Vector2i(ZF + 2, ZF + 14), Vector2i(ZN - 13, ZN - 1)]:
			b.box(Vector3i(ax - 18, 0, zr.x), Vector3i(ax + 18, 26, zr.y), PANEL_BLUE, 0.03)
			b.box(Vector3i(ax - 18, 26, zr.x), Vector3i(ax + 18, 27, zr.y), METAL, 0.0)
	# Bajos oscuros entre ruedas (se ven por debajo del faldón).
	b.box(Vector3i(X0 + 4, -6, ZF + 4), Vector3i(X1 - 4, -3, ZN - 3), Color("2a2c33"), 0.02)
	return b


func _hash2(x: int, y: int) -> float:
	var h: int = (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xFF) / 255.0


## Manchas de suciedad en el suelo: (x, z, radio, intensidad). Más barro junto a las puertas.
const STAINS: Array[Vector4] = [
	Vector4(-133, -30, 10, 0.75), Vector4(-130, -20, 7, 0.55), Vector4(2, -30, 11, 0.75), Vector4(5, -20, 8, 0.55),
	Vector4(-128, 10, 8, 0.45), Vector4(60, -4, 9, 0.5), Vector4(-70, 6, 6, 0.35), Vector4(110, 10, 8, 0.5),
	Vector4(30, 20, 10, 0.4), Vector4(-20, -8, 5, 0.4), Vector4(140, -20, 7, 0.5), Vector4(80, 24, 6, 0.4),
	Vector4(-45, 22, 7, 0.4), Vector4(-100, -6, 6, 0.35), Vector4(14, 8, 6, 0.45),
]


func _floor_dirt(c: Color, x: int, z: int) -> Color:
	var k: float = 0.0
	for s: Vector4 in STAINS:
		var d: float = Vector2(float(x) - s.x, (float(z) - s.y) * 1.4).length()
		if d < s.z:
			k = maxf(k, (1.0 - d / s.z) * s.w * (0.55 + 0.45 * _hash2(x, z)))
	var out: Color = c.lerp(Color("5f5270"), k * 0.8)
	var h: float = _hash2(x + 400, z)
	if h > 0.996:
		out = Color("5a4f6c") # Chicle pegado.
	elif h < 0.02:
		out = out.darkened(0.07) # Rozaduras.
	if z < ZF + 7 or z > ZN - 6:
		out = out.darkened(0.1) # Suciedad acumulada junto a las paredes.
	return out


## Huellas de barro que entran por las puertas.
func _footprints(b: VoxelBuilder) -> void:
	for door: Vector2i in [DOOR_FRONT, DOOR_MID]:
		var cx: int = (door.x + door.y) / 2
		for k: int in 7:
			var side: int = -1 if k % 2 == 0 else 1
			var fx: int = cx + side * 4 + int(_hash2(cx, k) * 4.0) - 2
			var fz: int = ZF + 9 + k * 5
			var mud: Color = Color("6a5c78").lerp(FLOOR, float(k) * 0.09)
			b.box(Vector3i(fx, -1, fz), Vector3i(fx + 3, 0, fz + 5), mud, 0.05)
			b.box(Vector3i(fx, -1, fz + 5), Vector3i(fx + 3, 0, fz + 6), mud.lightened(0.05), 0.05)


func _chamfer(x_end: int, z: int, y: int) -> bool:
	# Esquinas verticales redondeadas y arista superior.
	var dz: int = mini(z - ZF, ZN - z)
	if dz == 0 and y > 80:
		return true
	return y >= TOP - 1 and dz < 2


func _near_opening(x: int, y: int, list: Array[Vector2i]) -> bool:
	for w: Vector2i in list:
		var inside_x: bool = x >= w.x - 2 and x < w.y + 2
		var inside_y: bool = y >= WIN_Y.x - 2 and y < WIN_Y.y + 2
		if inside_x and inside_y:
			return true
	return false


func _near_door(x: int, y: int) -> bool:
	for d: Vector2i in [DOOR_FRONT, DOOR_MID]:
		if x >= d.x - 2 and x < d.y + 2 and y < DOOR_TOP + 2:
			return true
	return false


## Lateral del conductor (+z): mismo diseño, ventanilla del conductor y gran anuncio.
func _near() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 802
	for x: int in range(X0 + 2, X1 - 2):
		for y: int in range(SKIRT, TOP):
			var driver: bool = x >= DRIVER_WIN.x and x < DRIVER_WIN.y and y >= 30 and y < 76
			if driver or _in_window(x, y, WINDOWS_NEAR, WIN_Y) or _in_arch(x, y):
				continue
			var framed: bool = _near_opening(x, y, WINDOWS_NEAR) or (x >= DRIVER_WIN.x - 2 and x < DRIVER_WIN.y + 2 and y >= 28 and y < 78)
			b.set_voxel(Vector3i(x, y, ZN), FRAME if framed else _livery(y), 0.015)
			b.set_voxel(Vector3i(x, y, ZN - 1), _inner_panel(x, y), 0.02)
	# Rotulación lateral: «AUTOBUS» en grande sobre una cinta azul con franja amarilla y rayas de velocidad.
	var ad: Rect2i = Rect2i(-100, 5, 158, 21)
	for x: int in range(ad.position.x, ad.end.x):
		for y: int in range(ad.position.y, ad.end.y):
			if _in_arch(x, y):
				continue
			var edge: bool = x == ad.position.x or x == ad.end.x - 1 or y == ad.position.y or y == ad.end.y - 1
			var t: float = float(y - ad.position.y) / float(ad.size.y)
			var base: Color = Color("1d4f99").lerp(Color("2a6cc8"), t)
			b.set_voxel(Vector3i(x, y, ZN + 1), WHITE if edge else base, 0.02)
	# Franja amarilla inferior y rayas de velocidad en diagonal a la izquierda.
	b.box(Vector3i(-99, 6, ZN + 2), Vector3i(57, 8, ZN + 3), Color("f2a33a"), 0.0)
	for k: int in 4:
		for yy: int in range(9, 25):
			var xx: int = -96 + k * 4 + (yy - 9) / 3
			b.set_voxel(Vector3i(xx, yy, ZN + 2), Color("f2a33a") if k % 2 == 0 else WHITE, 0.0)
	_text(b, "CITY BUS", Vector3i(-62, 9, ZN + 3), Vector3i(1, 0, 0), Vector3i(0, 1, 0), 3, WHITE)
	# Número de línea en un rombo detrás de la ventanilla del conductor.
	b.box(Vector3i(-118, 78, ZN + 1), Vector3i(-104, 88, ZN + 2), FRAME, 0.0)
	_text(b, "7", Vector3i(-114, 80, ZN + 2), Vector3i(1, 0, 0), Vector3i(0, 1, 0), 1, Color("ffb030"))
	# Tapa del motor y rejilla trasera lateral.
	for x: int in range(120, 152):
		for y: int in range(34, 66):
			if x % 3 == 0:
				b.set_voxel(Vector3i(x, y, ZN + 1), FRAME, 0.0)
	return b


func _roof() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 803
	for x: int in range(X0 + 1, X1 - 1):
		for z: int in range(ZF + 1, ZN):
			var edge: bool = z == ZF + 1 or z == ZN - 1 or x == X0 + 1 or x == X1 - 2
			b.set_voxel(Vector3i(x, TOP, z), CREAM if not edge else Color("dedad0"), 0.015)
			if not edge:
				var rib: bool = (x + 160) % 40 < 3
				b.set_voxel(Vector3i(x, TOP - 1, z), Color("dccfe6") if rib else Color("f1e9f4"), 0.02) # Techo interior con costillas.
	# Climatizador, escotillas y antena.
	b.box(Vector3i(-40, TOP + 1, -26), Vector3i(50, TOP + 9, 26), Color("c9c6bd"), 0.02)
	for x: int in range(-36, 46, 6):
		b.box(Vector3i(x, TOP + 9, -22), Vector3i(x + 4, TOP + 10, 22), METAL_DARK, 0.0)
	for hx: int in [-110, 90]:
		b.box(Vector3i(hx, TOP + 1, -12), Vector3i(hx + 22, TOP + 3, 12), Color("8fa0b5"), 0.02)
	b.box(Vector3i(-140, TOP + 1, 0), Vector3i(-138, TOP + 12, 2), FRAME, 0.0)
	return b


# ------------------------------------------------------------------ Interior

func _interior() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 804
	# Asientos individuales contra el lateral de la acera (miran hacia el pasillo / cámara).
	for x0: int in [-86, -65, -44, 20, 41, 62, 118, 139]:
		_seat(b, x0, 0, SEAT if (x0 / 21) % 3 != 0 else SEAT_RED)
	# (Sin asiento elevado sobre la rueda trasera: el pasajero parecía flotar.)
	# (Sin banco trasero: el hueco queda libre.)
	# Barras junto a las puertas.
	for d: Vector2i in [DOOR_FRONT, DOOR_MID]:
		for px: int in [d.x - 4, d.y + 2]:
			b.box(Vector3i(px, 0, ZF + 4), Vector3i(px + 2, DOOR_TOP, ZF + 6), YELLOW, 0.0)
	# Validadora junto a la puerta delantera.
	b.box(Vector3i(-116, 0, ZF + 16), Vector3i(-112, 34, ZF + 20), METAL_DARK, 0.02)
	b.box(Vector3i(-118, 34, ZF + 14), Vector3i(-110, 44, ZF + 22), Color("3a3d48"), 0.02)
	b.box(Vector3i(-119, 38, ZF + 16), Vector3i(-118, 41, ZF + 20), Color("6fe08a"), 0.0)
	# Cabina del conductor (delante, lado +z): mampara, salpicadero, mandos, volante y asiento.
	b.box(Vector3i(-118, 0, 6), Vector3i(-116, 30, ZN - 1), PANEL_DARK, 0.02)
	b.box(Vector3i(-118, 30, 6), Vector3i(-115, 32, ZN - 1), SILVER, 0.0) # Repisa de la ventanilla.
	b.box(Vector3i(-118, 32, 6), Vector3i(-116, 70, 8), SILVER, 0.0) # Montantes del cristal.
	b.box(Vector3i(-118, 32, ZN - 3), Vector3i(-116, 70, ZN - 1), SILVER, 0.0)
	b.box(Vector3i(-118, 68, 6), Vector3i(-116, 70, ZN - 1), SILVER, 0.0)
	b.box(Vector3i(-119, 31, 18), Vector3i(-117, 33, 28), Color("3a3d48"), 0.0) # Bandeja de monedas.
	_cab(b)
	# Pantalla «PRÓXIMA PARADA» colgada del techo, delante de la mampara.
	b.box(Vector3i(-112, 84, -4), Vector3i(-110, TOP - 1, 4), METAL_DARK, 0.0)
	b.box(Vector3i(-113, 76, -18), Vector3i(-109, 84, 18), FRAME, 0.0)
	_interior_extras(b)
	# Papelera junto a la puerta central y máquina de billetes.
	b.box(Vector3i(24, 0, ZF + 3), Vector3i(30, 12, ZF + 8), Color("3f7f5a"), 0.02)
	return b


# ------------------------------------------------------------------ Cristales, luces, puertas

func _glass_far() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 805
	for x: int in range(X0, X1):
		for y: int in range(SKIRT, TOP):
			if _in_window(x, y, WINDOWS_FAR, WIN_Y):
				b.set_voxel(Vector3i(x, y, ZF), GLASS_TINT, 0.0)
	for z: int in range(ZF + 4, ZN - 3): # Parabrisas.
		for y: int in range(30, 84):
			b.set_voxel(Vector3i(X0, y, z), GLASS_TINT, 0.0)
	for z: int in range(ZF + 7, ZN - 6): # Luna trasera.
		for y: int in range(50, 82):
			b.set_voxel(Vector3i(X1 - 1, y, z), GLASS_TINT, 0.0)
	for z: int in range(8, ZN - 3): # Mampara de cristal de la cabina.
		for y: int in range(32, 68):
			b.set_voxel(Vector3i(-117, y, z), GLASS_TINT, 0.0)
	return b


func _glass_near() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 806
	for x: int in range(X0, X1):
		for y: int in range(SKIRT, TOP):
			var driver: bool = x >= DRIVER_WIN.x and x < DRIVER_WIN.y and y >= 30 and y < 76
			if driver or _in_window(x, y, WINDOWS_NEAR, WIN_Y):
				b.set_voxel(Vector3i(x, y, ZN), GLASS_TINT, 0.0)
	return b


func _lights() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 807
	var head: Color = Color("fff1c8")
	var tail: Color = Color("ff3b30")
	var amber: Color = Color("ffb030")
	# Faros dobles y luces de posición delanteras.
	for zc: int in [-30, 24]:
		b.box(Vector3i(X0 - 1, 12, zc), Vector3i(X0, 20, zc + 7), head, 0.0)
		b.box(Vector3i(X0 - 1, 22, zc + 1), Vector3i(X0, 24, zc + 6), amber, 0.0)
	# Letrero LED frontal: «7 HARMONY HIGH».
	_text(b, "7 HARMONY HIGH", Vector3i(X0 - 1, 85, ZN - 7), Vector3i(0, 0, -1), Vector3i(0, 1, 0), 1, amber)
	# Letrero lateral pequeño (lado acera) sobre la puerta delantera.
	_text(b, "7 HIGH", Vector3i(-112, 86, ZF - 1), Vector3i(1, 0, 0), Vector3i(0, 1, 0), 1, amber)
	# Pilotos traseros y luz de freno alta.
	for zc: int in [-34, 26]:
		b.box(Vector3i(X1 - 1, 16, zc), Vector3i(X1, 30, zc + 8), tail, 0.0)
		b.box(Vector3i(X1 - 1, 30, zc + 2), Vector3i(X1, 34, zc + 6), amber, 0.0)
	b.box(Vector3i(X1 - 1, 86, -10), Vector3i(X1, 88, 10), tail, 0.0)
	# Pilotos laterales naranjas.
	for x: int in range(-140, 150, 48):
		b.set_voxel(Vector3i(x, 6, ZN + 1), amber, 0.0)
		b.set_voxel(Vector3i(x, 6, ZF - 1), amber, 0.0)
	# Tiras de luz interior: en lo alto del lateral de la acera y en la pantalla de parada.
	# Chivatos del salpicadero y pantallas de la cabina (los tubos del techo son nodos con parpadeo).
	var green: Color = Color("6fe08a")
	var red: Color = Color("ff4a3a")
	b.box(Vector3i(-158, 31, 18), Vector3i(-157, 32, 20), green, 0.0)
	b.box(Vector3i(-158, 31, 22), Vector3i(-157, 32, 24), Color("ffb030"), 0.0)
	b.box(Vector3i(-158, 31, 26), Vector3i(-157, 32, 28), red, 0.0)
	b.box(Vector3i(-153, 31, 14), Vector3i(-152, 32, 15), green, 0.0)
	b.box(Vector3i(-152, 31, -25), Vector3i(-151, 37, -15), Color("55d0c0"), 0.0) # Pantalla de la expendedora.
	b.box(Vector3i(-151, 32, 34), Vector3i(-150, 33, 35), red, 0.0) # LED de la consola.
	b.box(Vector3i(-153, 33, ZN - 3), Vector3i(-152, 34, ZN - 2), green, 0.0)
	b.box(Vector3i(-154, 32, 34), Vector3i(-153, 34, 36), Color("6fe08a"), 0.0) # Móvil con GPS.
	b.box(Vector3i(-114, 78, -16), Vector3i(-113, 82, 16), Color("2a1a08"), 0.0)
	_text(b, "NEXT STOP", Vector3i(-114, 78, -14), Vector3i(0, 0, 1), Vector3i(0, 1, 0), 1, Color("ff7a30"))
	# Indicadores de puerta (verdes) encima de cada puerta, por dentro y por fuera.
	for d: Vector2i in [DOOR_FRONT, DOOR_MID]:
		b.box(Vector3i(d.x + 6, DOOR_TOP + 2, ZF - 1), Vector3i(d.y - 6, DOOR_TOP + 4, ZF), Color("6fe08a"), 0.0)
		# Pantalla interior encima de la puerta: fondo turquesa con texto rojo (como la referencia).
		b.box(Vector3i(d.x + 2, DOOR_TOP + 3, ZF + 7), Vector3i(d.y - 2, DOOR_TOP + 9, ZF + 8), Color("3fb7c9"), 0.0)
		for row: int in [DOOR_TOP + 7, DOOR_TOP + 5]:
			for x: int in range(d.x + 4, d.y - 4):
				if (x * 7 + row * 3) % 9 < 5:
					b.set_voxel(Vector3i(x, row, ZF + 8), Color("ff4a5a"), 0.0)
	return b


func _wheel() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 830
	var r: float = WHEEL_R
	for x: int in range(-15, 15):
		for y: int in range(-15, 15):
			var d: float = Vector2(x + 0.5, y + 0.5).length()
			if d > r:
				continue
			for z: int in range(-4, 4):
				var c: Color = TYRE
				if d < r * 0.55:
					c = METAL if z <= -3 or z >= 3 else METAL_DARK
					# Tornillos y radios para que se note el giro.
					if (d > r * 0.3 and d < r * 0.45) and (x == 0 or y == 0 or x == y or x == -y):
						c = Color("c9ccd6")
				elif d > r - 1.5 and (int(atan2(y, x) * 8.0) % 2 == 0):
					c = Color("33353d")
				b.set_voxel(Vector3i(x, y, z), c, 0.02)
	b.origin_offset = Vector3(0.0, 0.0, 0.0)
	return b


## Barras del lado cercano, barra del techo con asideros y tira de luz: se oculta con la vista en corte
## (si no, tapa las caras de los pasajeros desde la cámara).
func _ceiling() -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 809
	for px: int in [-118, -60, 0, 60, 116]: # Barras verticales con pulsador rojo.
		b.box(Vector3i(px, 0, 28), Vector3i(px + 2, TOP - 1, 30), YELLOW, 0.0)
		b.box(Vector3i(px - 1, 44, 27), Vector3i(px + 3, 48, 31), Color("d9483b"), 0.0)
	b.box(Vector3i(-118, 78, 28), Vector3i(118, 80, 30), YELLOW, 0.0)
	for sx: int in range(-110, 112, 14):
		b.box(Vector3i(sx, 70, 28), Vector3i(sx + 1, 78, 29), Color("3a3d48"), 0.0) # Correa.
		b.box(Vector3i(sx - 2, 66, 28), Vector3i(sx + 3, 70, 29), Color("3a3d48"), 0.0) # Asa.
		b.voxels.erase(Vector3i(sx, 67, 28))
		b.voxels.erase(Vector3i(sx, 68, 28))
	return b


# ------------------------------------------------------------------ Interior pastel (estilo referencia)

## Panel interior: zócalo morado, panel bajo lila con brillo, repisa plateada bajo las ventanas,
## travesaño plateado y moldura clara bajo el techo.
func _inner_panel(x: int, y: int) -> Color:
	if y < 2:
		return Color("7d6fae")
	if y < 27:
		if (x + 160) % 64 == 0:
			return Color("d9c9e0") # Junta entre paneles.
		if y == 24 or y == 25:
			return Color("f8f0f9") # Brillo del panel curvo.
		return Color("eadcef") if y > 6 else Color("dccbe5")
	if y < 32:
		return SILVER
	if y >= MULLION.x and y < MULLION.y:
		return SILVER
	if y >= 86:
		return Color("e2d6ea")
	if y >= 80:
		return Color("f3ebf5")
	return PANEL


## Asiento de concha rosa con cojín azul acolchado, reposacabezas, reposabrazos y pie plateado
## (mira al pasillo / cámara). 21 vóxeles de ancho contra el lateral de la acera, a la altura `lift`.
## Cada asiento tiene su desgaste: parche de cinta, rajita con relleno o solo mugre.
func _seat(b: VoxelBuilder, x0: int, lift: int, _c: Color) -> void:
	var wear: float = _hash2(x0, 31)
	var blue_dark: Color = Color("2f58bc")
	if lift == 0:
		b.box(Vector3i(x0 + 3, 0, ZF + 4), Vector3i(x0 + 18, 2, ZF + 16), SILVER_DARK, 0.02) # Placa al suelo.
		b.box(Vector3i(x0 + 8, 2, ZF + 7), Vector3i(x0 + 14, 9, ZF + 12), SILVER, 0.02) # Columna.
		b.box(Vector3i(x0 + 8, 2, ZF + 11), Vector3i(x0 + 10, 9, ZF + 12), Color("f2eef8"), 0.0) # Brillo.
		b.box(Vector3i(x0 + 4, 8, ZF + 5), Vector3i(x0 + 17, 10, ZF + 14), SILVER_DARK, 0.02) # Travesaño.
		for sx: int in [x0 + 4, x0 + 15]: # Tornillos.
			b.set_voxel(Vector3i(sx, 2, ZF + 14), METAL_DARK, 0.0)
	# Concha del asiento (con el borde delantero más oscuro) y cojín con costuras.
	b.box(Vector3i(x0 + 1, lift + 10, ZF + 3), Vector3i(x0 + 20, lift + 13, ZF + 18), PINK, 0.02)
	b.box(Vector3i(x0 + 1, lift + 10, ZF + 17), Vector3i(x0 + 20, lift + 12, ZF + 18), PINK_DARK, 0.0)
	b.box(Vector3i(x0 + 1, lift + 12, ZF + 17), Vector3i(x0 + 20, lift + 13, ZF + 18), PINK_LIGHT, 0.0)
	b.box(Vector3i(x0 + 2, lift + 13, ZF + 4), Vector3i(x0 + 19, lift + 15, ZF + 17), SEAT, 0.02)
	b.box(Vector3i(x0 + 2, lift + 15, ZF + 14), Vector3i(x0 + 19, lift + 16, ZF + 17), SEAT, 0.02) # Borde delantero levantado.
	b.box(Vector3i(x0 + 2, lift + 14, ZF + 16), Vector3i(x0 + 19, lift + 15, ZF + 17), SEAT_LIGHT, 0.0)
	for sx: int in [x0 + 8, x0 + 13]: # Costuras del cojín.
		for sz: int in range(ZF + 5, ZF + 16):
			b.set_voxel(Vector3i(sx, lift + 14, sz), blue_dark, 0.0)
	# Hundimiento por el uso en el centro del cojín.
	b.box(Vector3i(x0 + 5, lift + 14, ZF + 8), Vector3i(x0 + 16, lift + 15, ZF + 13), blue_dark.lerp(SEAT, 0.4), 0.03)
	# Respaldo: concha rosa que envuelve el cojín azul acolchado.
	b.box(Vector3i(x0 + 1, lift + 15, ZF + 2), Vector3i(x0 + 20, lift + 34, ZF + 4), PINK, 0.02)
	b.box(Vector3i(x0 + 1, lift + 32, ZF + 2), Vector3i(x0 + 20, lift + 34, ZF + 5), PINK_LIGHT, 0.0)
	for side: int in [x0 + 1, x0 + 18]: # Alas laterales.
		b.box(Vector3i(side, lift + 15, ZF + 4), Vector3i(side + 2, lift + 32, ZF + 7), PINK_DARK if side > x0 + 5 else PINK, 0.02)
	for x: int in range(x0 + 3, x0 + 18):
		for y: int in range(lift + 16, lift + 31):
			var seam_v: bool = (x - x0) % 5 == 3
			var seam_h: bool = y == lift + 23
			var shade: Color = SEAT.lerp(SEAT_LIGHT, float(y - lift - 16) / 40.0)
			var col: Color = shade
			if seam_v or seam_h:
				col = blue_dark
			b.set_voxel(Vector3i(x, y, ZF + 4), col, 0.02)
			if not seam_v and not seam_h and x > x0 + 4 and x < x0 + 17 and y > lift + 17 and y < lift + 30:
				b.set_voxel(Vector3i(x, y, ZF + 5), shade.lightened(0.04), 0.02) # Relieve de los gajos.
	# Reposacabezas: pieza rosa con almohadilla azul y esquinas redondeadas.
	b.box(Vector3i(x0 + 5, lift + 34, ZF + 2), Vector3i(x0 + 16, lift + 40, ZF + 5), PINK, 0.02)
	b.box(Vector3i(x0 + 6, lift + 35, ZF + 5), Vector3i(x0 + 15, lift + 39, ZF + 6), SEAT, 0.02)
	b.box(Vector3i(x0 + 6, lift + 38, ZF + 5), Vector3i(x0 + 15, lift + 39, ZF + 6), SEAT_LIGHT, 0.0)
	for corner: Vector3i in [Vector3i(x0 + 5, lift + 39, ZF + 2), Vector3i(x0 + 15, lift + 39, ZF + 2)]:
		b.voxels.erase(corner)
		b.voxels.erase(corner + Vector3i(0, 0, 1))
		b.voxels.erase(corner + Vector3i(0, 0, 2))
	# Reposabrazos acolchados.
	for ax: int in [x0 + 1, x0 + 18]:
		b.box(Vector3i(ax, lift + 22, ZF + 4), Vector3i(ax + 2, lift + 25, ZF + 13), PINK, 0.02)
		b.box(Vector3i(ax, lift + 25, ZF + 4), Vector3i(ax + 2, lift + 26, ZF + 13), SEAT_LIGHT, 0.0)
		b.box(Vector3i(ax, lift + 22, ZF + 12), Vector3i(ax + 2, lift + 26, ZF + 13), PINK_DARK, 0.0)
	# Desgaste.
	if wear > 0.55:
		# Parche de cinta americana sobre un rasgón.
		b.box(Vector3i(x0 + 9, lift + 24, ZF + 5), Vector3i(x0 + 15, lift + 28, ZF + 6), Color("3a3d4a"), 0.05)
		b.box(Vector3i(x0 + 8, lift + 25, ZF + 5), Vector3i(x0 + 16, lift + 27, ZF + 6), Color("464a58"), 0.05)
	elif wear < 0.3:
		# Rajita con relleno de gomaespuma asomando.
		for t: int in 6:
			b.set_voxel(Vector3i(x0 + 6 + t, lift + 20 + t / 2, ZF + 5), Color("1c3a7a"), 0.0)
		b.box(Vector3i(x0 + 8, lift + 21, ZF + 5), Vector3i(x0 + 11, lift + 22, ZF + 6), Color("e8dcb0"), 0.04)
	else:
		b.box(Vector3i(x0 + 10, lift + 27, ZF + 5), Vector3i(x0 + 12, lift + 29, ZF + 6), Color("1f3c80"), 0.0) # Quemadura.
	for i: int in 9: # Manchas de mugre en el tapizado.
		var px: int = x0 + 3 + int(_hash2(x0 + i, 5) * 14.0)
		var py: int = lift + 16 + int(_hash2(x0, i + 9) * 14.0)
		b.set_voxel(Vector3i(px, py, ZF + 4), blue_dark.darkened(0.2), 0.0)
	b.box(Vector3i(x0 + 6, lift + 14, ZF + 15), Vector3i(x0 + 9, lift + 15, ZF + 17), blue_dark.darkened(0.15), 0.03) # Roce.


## Garabatos con rotulador y pegatinas en los pasos de rueda (sin texto: solo dibujos).
func _graffiti(b: VoxelBuilder) -> void:
	var ink: Color = Color("2b2d42")
	var pink: Color = Color("e0558a")
	var zf: int = ZF + 14
	# Corazón en el paso de rueda delantero.
	var heart: Array[String] = ["01100110", "11111111", "11111111", "01111110", "00111100", "00011000"]
	for gy: int in heart.size():
		for gx: int in 8:
			if heart[gy][gx] == "1":
				b.set_voxel(Vector3i(-112 + gx, 14 + (5 - gy), zf), pink, 0.0)
	# Remolino y rayas de recuento en el trasero.
	for t: int in 40:
		var a: float = float(t) * 0.45
		var rr: float = 1.0 + float(t) * 0.13
		b.set_voxel(Vector3i(94 + int(round(cos(a) * rr)), 14 + int(round(sin(a) * rr)), zf), ink, 0.0)
	for k: int in 5:
		b.box(Vector3i(104 + k * 2, 8, zf), Vector3i(105 + k * 2, 13, zf + 1), ink, 0.0)
	for t: int in 10:
		b.set_voxel(Vector3i(104 + t, 12 - t / 4, zf), ink, 0.0)
	# Pegatinas: una amarilla con cara y otra verde.
	b.box(Vector3i(-100, 17, zf), Vector3i(-95, 22, zf + 1), Color("f2c53a"), 0.0)
	b.set_voxel(Vector3i(-99, 20, zf), ink, 0.0)
	b.set_voxel(Vector3i(-97, 20, zf), ink, 0.0)
	for sx: int in range(-99, -96):
		b.set_voxel(Vector3i(sx, 18, zf), ink, 0.0)
	b.box(Vector3i(106, 17, zf), Vector3i(111, 21, zf + 1), Color("4fb06a"), 0.0)
	b.box(Vector3i(107, 18, zf), Vector3i(110, 20, zf + 1), WHITE, 0.0)


## Basura del suelo: lata, papeles, billetes, cáscara, botella, vaso volcado con su mancha.
func _litter(b: VoxelBuilder) -> void:
	# Lata de refresco tumbada.
	b.box(Vector3i(-58, 0, -6), Vector3i(-52, 2, -3), Color("d9483b"), 0.03)
	b.box(Vector3i(-52, 0, -6), Vector3i(-51, 2, -3), SILVER, 0.0)
	b.box(Vector3i(-57, 1, -6), Vector3i(-55, 2, -5), WHITE, 0.0)
	# Bolas de papel y billetes.
	b.box(Vector3i(-30, 0, 12), Vector3i(-27, 2, 15), WHITE, 0.06)
	b.set_voxel(Vector3i(-29, 2, 13), PANEL, 0.0)
	b.box(Vector3i(46, 0, 14), Vector3i(48, 2, 16), PANEL, 0.06)
	b.box(Vector3i(-8, 0, 20), Vector3i(-4, 1, 22), Color("f2e6b0"), 0.05)
	b.box(Vector3i(70, 0, -2), Vector3i(74, 1, 0), Color("f2e6b0"), 0.05)
	b.box(Vector3i(26, 0, 6), Vector3i(29, 1, 9), Color("f2e6b0"), 0.05)
	# Folleto arrugado.
	b.box(Vector3i(-72, 0, 8), Vector3i(-66, 1, 15), Color("f6e9b8"), 0.04)
	b.box(Vector3i(-71, 0, 9), Vector3i(-67, 1, 11), Color("e0558a"), 0.0)
	# Cáscara de plátano.
	b.box(Vector3i(104, 0, 4), Vector3i(110, 1, 6), Color("e8c93a"), 0.04)
	b.box(Vector3i(106, 0, 6), Vector3i(109, 1, 8), Color("c9a82a"), 0.04)
	b.set_voxel(Vector3i(110, 0, 4), Color("5a4a2a"), 0.0)
	# Botella de plástico y envoltorio de caramelo.
	b.box(Vector3i(-98, 0, 14), Vector3i(-90, 3, 17), Color("bfe3f0"), 0.03)
	b.box(Vector3i(-90, 0, 14), Vector3i(-88, 3, 17), Color("2f6fc4"), 0.0)
	b.box(Vector3i(56, 0, 24), Vector3i(59, 1, 26), Color("3a8fd0"), 0.03)
	b.box(Vector3i(33, 0, -12), Vector3i(36, 1, -10), Color("e27a9a"), 0.03)
	# Vaso de café volcado con su charco.
	b.box(Vector3i(124, 0, 12), Vector3i(129, 3, 16), WHITE, 0.03)
	b.box(Vector3i(124, 1, 13), Vector3i(125, 2, 15), Color("5a3a2a"), 0.0)
	b.box(Vector3i(116, -1, 10), Vector3i(124, 0, 18), Color("6b4a38"), 0.04)
	b.box(Vector3i(118, -1, 8), Vector3i(122, 0, 10), Color("6b4a38"), 0.04)


## Puesto del conductor: salpicadero con cuadro de instrumentos, consola lateral con palanca,
## volante inclinado, pedales, asiento de bus con reposacabezas, expendedora de billetes en el
## salpicadero y detalles (espejo, ambientador, vaso, papeles, móvil en soporte).
## El conductor (sprite) se sienta en z = 22 vóxeles: lo que quede delante (z > 22) lo tapa, así que
## el asiento y el respaldo se quedan por detrás y los mandos laterales bajos por delante de las rodillas.
func _cab(b: VoxelBuilder) -> void:
	var dash: Color = Color("525869")
	var plastic: Color = Color("3d4252")
	var plastic_light: Color = Color("6a7188")
	var amber: Color = Color("f2b13a")
	# Salpicadero: cuerpo, tapa superior, labio claro y base del parabrisas.
	b.box(Vector3i(-160, 0, ZF + 2), Vector3i(-151, 22, ZN - 1), dash, 0.02)
	b.box(Vector3i(-160, 22, ZF + 2), Vector3i(-148, 25, ZN - 1), plastic, 0.01)
	b.box(Vector3i(-148, 22, ZF + 2), Vector3i(-147, 25, ZN - 1), plastic_light, 0.0)
	b.box(Vector3i(-160, 25, ZF + 2), Vector3i(-157, 27, ZN - 1), plastic, 0.0)
	# Rejillas de ventilación en el frente del salpicadero y ranuras de la tapa.
	for vz: Vector2i in [Vector2i(-34, -22), Vector2i(-8, 2)]:
		for k: int in 4:
			b.box(Vector3i(-150, 14 + k * 2, vz.x), Vector3i(-149, 15 + k * 2, vz.y), Color("2a2d38"), 0.0)
	for vz: int in range(-36, 36, 4):
		b.set_voxel(Vector3i(-154, 25, vz), Color("2a2d38"), 0.0)
	# Cuadro de instrumentos: rampa inclinada hacia el conductor con esferas.
	for step: int in 5:
		b.box(Vector3i(-158 + step, 25 + (4 - step), 14), Vector3i(-157 + step, 26 + (4 - step), 31), Color("23252e"), 0.0)
	for dial: int in [18, 22, 26]:
		b.box(Vector3i(-157, 28, dial), Vector3i(-155, 30, dial + 2), Color("c9d6e0"), 0.0)
		b.set_voxel(Vector3i(-156, 29, dial), Color("d9483b"), 0.0)
	b.box(Vector3i(-160, 25, 12), Vector3i(-152, 33, 14), plastic, 0.0) # Visera del cuadro.
	b.box(Vector3i(-160, 25, 31), Vector3i(-152, 33, 33), plastic, 0.0)
	b.box(Vector3i(-160, 32, 12), Vector3i(-152, 33, 33), plastic_light, 0.0)
	# Expendedora de billetes sobre el salpicadero, junto a la puerta delantera.
	b.box(Vector3i(-159, 25, -28), Vector3i(-151, 28, -12), Color("2f3340"), 0.02) # Peana.
	b.box(Vector3i(-158, 28, -27), Vector3i(-152, 40, -13), Color("d8d3e0"), 0.02) # Cuerpo.
	b.box(Vector3i(-152, 30, -26), Vector3i(-151, 38, -14), Color("1c1f29"), 0.0) # Marco de la pantalla.
	b.box(Vector3i(-158, 39, -27), Vector3i(-152, 40, -13), Color("a99fc0"), 0.0)
	b.box(Vector3i(-152, 29, -20), Vector3i(-150, 30, -16), amber, 0.0) # Ranura del billete.
	b.box(Vector3i(-150, 28, -19), Vector3i(-146, 29, -17), Color("f6f2e6"), 0.0) # Billete asomando.
	b.box(Vector3i(-152, 32, -13), Vector3i(-151, 36, -11), Color("c8ccd6"), 0.0) # Lector de tarjetas.
	# Consola lateral baja (lado cámara) con interruptores y palanca de cambios.
	b.box(Vector3i(-152, 8, 31), Vector3i(-140, 14, ZN), Color("3d4252"), 0.02)
	b.box(Vector3i(-152, 14, 31), Vector3i(-140, 15, ZN), plastic_light, 0.0)
	for col: int in 6:
		var sw: Color = amber if col == 0 else (Color("d9483b") if col == 5 else Color("c8ccd6"))
		b.box(Vector3i(-151 + col * 2, 12, ZN - 1), Vector3i(-150 + col * 2, 14, ZN), sw, 0.0)
	b.box(Vector3i(-146, 15, 34), Vector3i(-144, 24, 36), Color("2b2d42"), 0.0) # Palanca.
	b.box(Vector3i(-147, 24, 33), Vector3i(-143, 27, 37), Color("d9483b"), 0.0) # Pomo.
	b.box(Vector3i(-142, 15, 32), Vector3i(-140, 21, 38), Color("c8ccd6"), 0.0) # Freno de mano.
	# Volante: aro fino inclinado hacia el conductor, cubo y columna.
	var centre: Vector3 = Vector3(-149.0, 27.0, 22.0)
	var ang_t: float = deg_to_rad(-21.6)
	var dir: Vector2 = Vector2(cos(ang_t), sin(ang_t))
	for step: int in 72:
		var t: float = TAU * float(step) / 72.0
		var px: int = int(round(centre.x + dir.x * cos(t) * 7.0))
		var py: int = int(round(centre.y + dir.y * cos(t) * 7.0))
		var pz: int = int(round(centre.z + sin(t) * 7.0))
		b.set_voxel(Vector3i(px, py, pz), Color("8d98b0") if sin(t) > 0.4 else Color("566078"), 0.0)
		b.set_voxel(Vector3i(px, py + 1, pz), Color("566078"), 0.0)
	b.box(Vector3i(-151, 25, 20), Vector3i(-148, 28, 24), Color("2b2d42"), 0.0)
	for k: int in 6:
		b.box(Vector3i(-152 - k / 2, 25 - k, 21), Vector3i(-150 - k / 2, 26 - k, 23), INK, 0.0)
	# Pedales: freno y acelerador con goma antideslizante.
	b.box(Vector3i(-149, 0, 14), Vector3i(-145, 5, 18), Color("5d6470"), 0.0)
	b.box(Vector3i(-149, 4, 14), Vector3i(-145, 5, 18), Color("2a2d38"), 0.0)
	b.box(Vector3i(-146, 0, 25), Vector3i(-143, 5, 29), Color("3a3d48"), 0.0)
	b.box(Vector3i(-146, 4, 25), Vector3i(-143, 5, 29), Color("2a2d38"), 0.0)
	# Alfombrilla de goma de la cabina con borde amarillo.
	b.box(Vector3i(-158, 0, 6), Vector3i(-118, 1, 36), Color("30333d"), 0.03)
	b.box(Vector3i(-118, 0, 6), Vector3i(-116, 1, 36), YELLOW, 0.0)
	# Asiento de bus: pedestal con muelle, cojín, respaldo con reposacabezas y reposabrazos.
	var fabric: Color = Color("55607a")
	var fabric_dark: Color = Color("454e66")
	b.box(Vector3i(-134, 0, 15), Vector3i(-124, 2, 21), METAL_DARK, 0.0)
	b.box(Vector3i(-131, 2, 16), Vector3i(-127, 10, 20), METAL, 0.0)
	b.box(Vector3i(-132, 10, 14), Vector3i(-126, 12, 22), METAL_DARK, 0.0)
	b.box(Vector3i(-138, 12, 12), Vector3i(-122, 16, 24), fabric, 0.02)
	b.box(Vector3i(-138, 15, 12), Vector3i(-137, 16, 24), fabric_dark, 0.0)
	b.box(Vector3i(-138, 12, 12), Vector3i(-122, 13, 24), fabric_dark, 0.0)
	b.box(Vector3i(-124, 16, 13), Vector3i(-120, 50, 22), fabric, 0.02)
	b.box(Vector3i(-123, 18, 13), Vector3i(-122, 48, 22), Color("4a4e5c"), 0.02)
	for sy: int in range(22, 46, 8): # Costuras del respaldo.
		b.box(Vector3i(-125, sy, 14), Vector3i(-124, sy + 1, 21), fabric_dark, 0.0)
	b.box(Vector3i(-125, 50, 15), Vector3i(-121, 58, 20), fabric, 0.02) # Reposacabezas.
	b.box(Vector3i(-126, 51, 16), Vector3i(-125, 57, 19), fabric_dark, 0.0)
	b.box(Vector3i(-130, 16, 22), Vector3i(-122, 20, 24), METAL_DARK, 0.0) # Reposabrazos.
	b.box(Vector3i(-130, 20, 22), Vector3i(-122, 21, 24), fabric_dark, 0.0)
	# Espejo interior, ambientador colgado y plush en el retrovisor.
	b.box(Vector3i(-159, 64, 28), Vector3i(-157, 70, 38), Color("22242b"), 0.0)
	b.box(Vector3i(-158, 66, 30), Vector3i(-157, 69, 37), Color("a9d3e6"), 0.0)
	b.box(Vector3i(-158, 58, 33), Vector3i(-157, 64, 34), Color("d8d3e0"), 0.0) # Cordón.
	b.box(Vector3i(-158, 52, 31), Vector3i(-156, 58, 36), Color("4fa05a"), 0.0) # Arbolito.
	b.box(Vector3i(-158, 50, 33), Vector3i(-156, 52, 34), Color("6b4a32"), 0.0)
	b.box(Vector3i(-158, 55, 26), Vector3i(-156, 61, 29), Color("f0c23a"), 0.0) # Muñeco.
	b.set_voxel(Vector3i(-157, 59, 26), INK, 0.0)
	b.box(Vector3i(-158, 61, 27), Vector3i(-157, 64, 28), Color("d8d3e0"), 0.0)
	# Cosas sobre el salpicadero: vaso, papeles con pinza, móvil en soporte y pegatina de línea.
	b.box(Vector3i(-156, 25, 3), Vector3i(-152, 29, 7), WHITE, 0.02)
	b.box(Vector3i(-156, 28, 3), Vector3i(-152, 29, 7), Color("5a3a2a"), 0.0)
	b.box(Vector3i(-156, 25, -9), Vector3i(-150, 26, 0), Color("f6f2e6"), 0.04)
	b.box(Vector3i(-155, 25, -7), Vector3i(-152, 26, -6), Color("2f6fc4"), 0.0)
	b.box(Vector3i(-155, 25, 34), Vector3i(-153, 31, 36), Color("2a2d38"), 0.0)
	b.box(Vector3i(-155, 31, 33), Vector3i(-153, 35, 37), Color("2b2d42"), 0.0)
	b.box(Vector3i(-155, 22, 34), Vector3i(-154, 25, 38), amber, 0.0) # Pegatina.


## Centros (en vóxeles) de los tubos fluorescentes del lateral de la acera. BusVehicle.gd crea los
## tubos emisivos (con parpadeo y algunos fundidos) en las mismas posiciones: TUBE_X.
const TUBE_CENTERS: Array[int] = [-100, -68, -36, 38, 70, 102, 134]


func _interior_extras(b: VoxelBuilder) -> void:
	# Plafones de los tubos fluorescentes: carcasa lila con hueco para el tubo, polvo y una tapa agrietada.
	for cx: int in TUBE_CENTERS:
		b.box(Vector3i(cx - 16, 85, ZF + 2), Vector3i(cx + 16, 91, ZF + 8), Color("cbbfdc"), 0.02)
		b.box(Vector3i(cx - 16, 85, ZF + 7), Vector3i(cx + 16, 86, ZF + 8), SILVER_DARK, 0.0)
		b.box(Vector3i(cx - 16, 90, ZF + 7), Vector3i(cx + 16, 91, ZF + 8), SILVER, 0.0)
		b.erase_box(Vector3i(cx - 14, 86, ZF + 7), Vector3i(cx + 14, 90, ZF + 8))
		b.box(Vector3i(cx - 14, 86, ZF + 6), Vector3i(cx + 14, 90, ZF + 7), Color("f4eef8"), 0.0) # Fondo reflector.
		for t: int in 3:
			b.set_voxel(Vector3i(cx - 12 + int(_hash2(cx, t) * 24.0), 91, ZF + 7), Color("9a90ae"), 0.0) # Mugre.
		b.box(Vector3i(cx - 16, 85, ZF + 2), Vector3i(cx - 14, 91, ZF + 8), SILVER_DARK, 0.0) # Soportes.
		b.box(Vector3i(cx + 14, 85, ZF + 2), Vector3i(cx + 16, 91, ZF + 8), SILVER_DARK, 0.0)
	for d: Vector2i in [DOOR_FRONT, DOOR_MID]:
		for px: Vector2i in [Vector2i(d.x - 7, d.x - 1), Vector2i(d.y + 1, d.y + 7)]:
			b.box(Vector3i(px.x, 0, ZF + 1), Vector3i(px.y, TOP - 1, ZF + 6), Color("efe8f3"), 0.02)
			b.box(Vector3i(px.x, 0, ZF + 5), Vector3i(px.y, TOP - 1, ZF + 6), Color("f8f4fb"), 0.0)
			b.box(Vector3i(px.x, 0, ZF + 1), Vector3i(px.y, 3, ZF + 6), Color("7d6fae"), 0.0)
		# Dintel con la caja de la pantalla.
		b.box(Vector3i(d.x - 7, DOOR_TOP, ZF + 1), Vector3i(d.y + 7, TOP - 1, ZF + 6), Color("efe8f3"), 0.02)
		b.box(Vector3i(d.x + 1, DOOR_TOP + 2, ZF + 6), Vector3i(d.y - 1, DOOR_TOP + 10, ZF + 7), Color("c9b9dd"), 0.0)
	# Repisa bajo las ventanas (no delante de las puertas).
	for x: int in range(X0 + 6, X1 - 6):
		if _near_door(x, 0) or (x >= DOOR_FRONT.x - 8 and x < DOOR_FRONT.y + 8) or (x >= DOOR_MID.x - 8 and x < DOOR_MID.y + 8):
			continue
		b.set_voxel(Vector3i(x, 30, ZF + 2), SILVER, 0.0)
		b.set_voxel(Vector3i(x, 30, ZF + 3), SILVER, 0.0)
		b.set_voxel(Vector3i(x, 29, ZF + 3), SILVER_DARK, 0.0)
	# Barra naranja a lo largo de la pared, a la altura del travesaño, con soportes.
	for seg: Vector2i in [Vector2i(-110, DOOR_MID.x - 8), Vector2i(DOOR_MID.y + 8, X1 - 8)]:
		b.box(Vector3i(seg.x, 82, ZF + 5), Vector3i(seg.y, 84, ZF + 7), YELLOW, 0.0)
		for sx: int in range(seg.x + 4, seg.y, 30):
			b.box(Vector3i(sx, 82, ZF + 1), Vector3i(sx + 2, 84, ZF + 5), SILVER_DARK, 0.0)


## Hoja de puerta: marco plateado, travesaño, cristal en dos paños y asidero naranja en diagonal.
## Las hojas «B» se colocan reflejadas (escala x = -1) para formar la V de la referencia.
func _door_frame(w: int) -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 808 + w
	for x: int in w:
		for y: int in range(0, DOOR_TOP):
			var frame: bool = x < 2 or x >= w - 2 or y < 4 or y >= DOOR_TOP - 3 or (y >= 40 and y < 43)
			if frame:
				b.set_voxel(Vector3i(x, y, 0), Color("c3bdd2"), 0.0)
				b.set_voxel(Vector3i(x, y, 1), Color("e4def0"), 0.0)
	b.box(Vector3i(w - 1, 2, 0), Vector3i(w, DOOR_TOP - 2, 2), Color("8f88a6"), 0.0) # Goma central.
	# Asidero diagonal (por dentro) con sus soportes.
	var steps: int = 34
	for i: int in steps:
		var tx: float = float(i) / float(steps - 1)
		var x: int = int(round(lerpf(2.0, float(w) - 3.0, tx)))
		var y: int = int(round(lerpf(66.0, 26.0, tx)))
		b.set_voxel(Vector3i(x, y, 2), YELLOW, 0.0)
		b.set_voxel(Vector3i(x, y + 1, 2), YELLOW, 0.0)
	b.box(Vector3i(2, 65, 1), Vector3i(3, 68, 3), SILVER_DARK, 0.0)
	b.box(Vector3i(w - 3, 25, 1), Vector3i(w - 2, 28, 3), SILVER_DARK, 0.0)
	return b


func _door_glass(w: int) -> VoxelBuilder:
	var b: VoxelBuilder = VoxelBuilder.new()
	b.seed_value = 820 + w
	for x: int in range(2, w - 2):
		for y: int in range(4, DOOR_TOP - 3):
			if y >= 40 and y < 43:
				continue
			b.set_voxel(Vector3i(x, y, 0), GLASS_TINT, 0.0)
	return b
