class_name VoxelBuilder
extends RefCounted
## Construye mallas voxel (caras ocultas eliminadas) con color por vértice en sRGB.
## Solo se usa desde los scripts de herramientas de res://tools/ (no en tiempo de juego).

const VOXEL_SIZE: float = 1.0 / 32.0

const _FACES: Array[Dictionary] = [
	{"n": Vector3i(1, 0, 0), "v": [Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(1, 0, 1)]},
	{"n": Vector3i(-1, 0, 0), "v": [Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0), Vector3(0, 0, 0)]},
	{"n": Vector3i(0, 1, 0), "v": [Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)]},
	{"n": Vector3i(0, -1, 0), "v": [Vector3(0, 0, 1), Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1)]},
	{"n": Vector3i(0, 0, 1), "v": [Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1), Vector3(0, 0, 1)]},
	{"n": Vector3i(0, 0, -1), "v": [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0)]},
]

var voxels: Dictionary[Vector3i, Color] = {}
## Desplazamiento (en metros) aplicado a todos los vértices al construir.
var origin_offset: Vector3 = Vector3.ZERO
var seed_value: int = 1


## Rellena [from, to) con `color` y una variación aleatoria de brillo por vóxel.
func box(from: Vector3i, to: Vector3i, color: Color, jitter: float = 0.035) -> void:
	for x: int in range(from.x, to.x):
		for y: int in range(from.y, to.y):
			for z: int in range(from.z, to.z):
				set_voxel(Vector3i(x, y, z), color, jitter)


func set_voxel(p: Vector3i, color: Color, jitter: float = 0.035) -> void:
	var k: float = 1.0 + (hash01(p) - 0.5) * 2.0 * jitter
	voxels[p] = Color(clampf(color.r * k, 0.0, 1.0), clampf(color.g * k, 0.0, 1.0), clampf(color.b * k, 0.0, 1.0))


func erase_box(from: Vector3i, to: Vector3i) -> void:
	for x: int in range(from.x, to.x):
		for y: int in range(from.y, to.y):
			for z: int in range(from.z, to.z):
				voxels.erase(Vector3i(x, y, z))


func has_voxel(p: Vector3i) -> bool:
	return voxels.has(p)


## Madera: vetas horizontales a lo largo de `grain_axis` (0 = x, 2 = z) + ruido por vóxel.
func wood_box(from: Vector3i, to: Vector3i, base: Color, grain_axis: int = 0, strength: float = 0.09) -> void:
	for x: int in range(from.x, to.x):
		for y: int in range(from.y, to.y):
			for z: int in range(from.z, to.z):
				var p: Vector3i = Vector3i(x, y, z)
				var across: Vector3i = Vector3i(0, y, z) if grain_axis == 0 else Vector3i(x, y, 0)
				var along: int = x if grain_axis == 0 else z
				var streak: float = (hash01(across) - 0.5) * 2.0 * strength
				var knot: float = 0.0
				if hash01(across + Vector3i(97, 13, 5)) > 0.93:
					knot = -0.12 * maxf(0.0, 1.0 - absf(float(along % 9) - 4.0) / 3.0)
				var k: float = 1.0 + streak + knot
				var c: Color = Color(base.r * k, base.g * k, base.b * k)
				set_voxel(p, c, 0.025)


func hash01(p: Vector3i) -> float:
	var h: int = (p.x * 73856093) ^ (p.y * 19349663) ^ (p.z * 83492791) ^ (seed_value * 2654435761)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0


func build(material: Material) -> ArrayMesh:
	return build_into(null, material)


## Añade una superficie a `mesh` (o crea una malla nueva si es null).
func build_into(mesh: ArrayMesh, material: Material) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3i in voxels:
		var c: Color = voxels[p]
		for f: Dictionary in _FACES:
			var n: Vector3i = f["n"]
			if voxels.has(p + n):
				continue
			var corners: Array = f["v"]
			var quad: PackedVector3Array = PackedVector3Array()
			for corner: Vector3 in corners:
				quad.append((Vector3(p) + corner) * VOXEL_SIZE + origin_offset)
			var nf: Vector3 = Vector3(n)
			for idx: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(c)
				st.set_normal(nf)
				st.add_vertex(quad[idx])
	st.set_material(material)
	return st.commit(mesh) if mesh != null else st.commit()
