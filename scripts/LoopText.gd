class_name LoopText
extends RefCounted
## Variantes de texto según la vuelta del bucle temporal (SaveManager.loop_count).
## Un grupo de claves «BASE_01, BASE_02...» se sustituye entero por «BASE_LP<n>_01, _02...» si existe
## en textos.csv. Se prueba la vuelta actual y, si no hay, las anteriores hasta la 2ª (LP3 → LP2).
## Si la variante «_01» vale «-», el grupo desaparece en esa vuelta (no se dice nada).
## DialogueBox.build_lines() lo aplica a todos los diálogos que reciben claves.

const SKIP_MARK: String = "-"
const FIRST_LOOP_WITH_VARIANTS: int = 2


## Vuelta actual (1 si no hay SaveManager, p. ej. en el editor).
static func loop_count() -> int:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return 1
	var save: Node = tree.root.get_node_or_null(^"SaveManager")
	if save == null or not save.has_method(&"get_loop_count"):
		return 1
	return int(save.call(&"get_loop_count"))


## Sustituye cada grupo de claves por su variante de la vuelta `loop` (-1 = la actual).
static func resolve(keys: PackedStringArray, loop: int = -1) -> PackedStringArray:
	if loop < 0:
		loop = loop_count()
	if loop < FIRST_LOOP_WITH_VARIANTS or keys.is_empty():
		return keys
	var out: PackedStringArray = PackedStringArray()
	var i: int = 0
	while i < keys.size():
		var base: String = group_base(keys[i])
		var j: int = i + 1
		while j < keys.size() and group_base(keys[j]) == base:
			j += 1
		var variant: Array = _variant(base, loop)
		if bool(variant[0]):
			out.append_array(variant[1] as PackedStringArray)
		else:
			out.append_array(keys.slice(i, j))
		i = j
	return out


## Clave suelta: «CLAVE_LP<n>» si existe (bajando de vuelta), si no la propia clave.
static func key(base_key: String, loop: int = -1) -> String:
	if loop < 0:
		loop = loop_count()
	for n: int in range(loop, FIRST_LOOP_WITH_VARIANTS - 1, -1):
		var candidate: String = "%s_LP%d" % [base_key, n]
		if exists(candidate):
			return candidate
	return base_key


## «T_BUS_LEO_L_03» → «T_BUS_LEO_L». Sin sufijo numérico devuelve la propia clave.
static func group_base(text_key: String) -> String:
	var cut: int = text_key.rfind("_")
	if cut <= 0 or cut == text_key.length() - 1:
		return text_key
	var suffix: String = text_key.substr(cut + 1)
	return text_key.substr(0, cut) if suffix.is_valid_int() else text_key


static func exists(text_key: String) -> bool:
	return TranslationServer.translate(text_key) != text_key


## [encontrada: bool, claves: PackedStringArray]
static func _variant(base: String, loop: int) -> Array:
	for n: int in range(loop, FIRST_LOOP_WITH_VARIANTS - 1, -1):
		var first: String = "%s_LP%d_01" % [base, n]
		if not exists(first):
			continue
		var found: PackedStringArray = PackedStringArray()
		if TranslationServer.translate(first).strip_edges() == SKIP_MARK:
			return [true, found]
		var index: int = 1
		while true:
			var k: String = "%s_LP%d_%02d" % [base, n, index]
			if not exists(k):
				break
			found.append(k)
			index += 1
		return [true, found]
	return [false, PackedStringArray()]
