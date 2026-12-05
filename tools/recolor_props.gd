extends SceneTree
## Recolorea los muebles voxel: sustituye el naranja plano por maderas con veta,
## suaviza saturaciones extremas y añade variación por vóxel (aspecto de textura).
## Lee los originales de res://tools/_orig/ y escribe en res://assets/models/props/.
## Uso: godot --headless --path . -s res://tools/recolor_props.gd

const SRC_DIR: String = "res://tools/_orig/"
const DST_DIR: String = "res://assets/models/props/"
const VS: float = 1.0 / 32.0

## Madera base por mueble (sRGB).
const WOODS: Dictionary[String, Color] = {
	"desk": Color("a2714a"),
	"chair": Color("8c5f3f"),
	"bookshelf": Color("80573a"),
	"tvstand": Color("6f4c34"),
	"ball": Color("8c5f3f"),
	"floorlamp": Color("8c5f3f"),
}
## Grano de la madera a lo largo de x (0) o z (2) por mueble.
const GRAIN_AXIS: Dictionary[String, int] = {"desk": 0, "chair": 0, "bookshelf": 0, "tvstand": 0, "ball": 0, "floorlamp": 0}


func _initialize() -> void:
	for prop_name: String in WOODS:
		var src: ArrayMesh = load(SRC_DIR + prop_name + ".res")
		var out: ArrayMesh = ArrayMesh.new()
		for s: int in src.get_surface_count():
			var arrays: Array = src.surface_get_arrays(s)
			var mat: Material = src.surface_get_material(s)
			if mat != null and mat.resource_name == "voxel":
				arrays[Mesh.ARRAY_COLOR] = _recolor(arrays, prop_name)
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(s, mat)
		var err: Error = ResourceSaver.save(out, DST_DIR + prop_name + ".res")
		print(prop_name, " -> ", error_string(err))
	quit()


func _recolor(arrays: Array, prop_name: String) -> PackedColorArray:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var wood: Color = WOODS[prop_name]
	var axis: int = GRAIN_AXIS[prop_name]
	var out: PackedColorArray = PackedColorArray()
	out.resize(cols.size())
	for i: int in cols.size():
		var c: Color = cols[i]
		var vox: Vector3i = Vector3i(floori((verts[i].x - normals[i].x * VS * 0.5) / VS), floori((verts[i].y - normals[i].y * VS * 0.5) / VS), floori((verts[i].z - normals[i].z * VS * 0.5) / VS))
		var n: float = _hash01(vox) - 0.5
		var is_wood: bool = c.h > 0.035 and c.h < 0.13 and c.s > 0.55 and c.v > 0.3
		var r: Color
		if is_wood:
			var lum: float = c.v / 0.74
			var across: Vector3i = Vector3i(0, vox.y, vox.z) if axis == 0 else Vector3i(vox.x, vox.y, 0)
			var streak: float = (_hash01(across + Vector3i(11, 3, 7)) - 0.5) * 0.18
			var k: float = clampf(lum, 0.6, 1.25) * (1.0 + streak + n * 0.05)
			r = Color(wood.r * k, wood.g * k, wood.b * k)
		else:
			r = c
			var sat: float = r.s
			if sat > 0.7:
				r.s = lerpf(sat, 0.7, 0.45)
			if r.v < 0.12:
				r = Color(r.r + 0.035, r.g + 0.035, r.b + 0.05) # Negros con algo de detalle.
			var k2: float = 1.0 + n * 0.06
			r = Color(r.r * k2, r.g * k2, r.b * k2)
		out[i] = Color(clampf(r.r, 0.0, 1.0), clampf(r.g, 0.0, 1.0), clampf(r.b, 0.0, 1.0), 1.0)
	return out


func _hash01(p: Vector3i) -> float:
	var h: int = (p.x * 73856093) ^ (p.y * 19349663) ^ (p.z * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0
