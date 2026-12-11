class_name Curtains
extends Node3D
## Cortinas plisadas a ambos lados de una ventana. Se abren/cierran con un Interactable
## (texto del prompt cambia según el estado), atenúan las luces de la ventana y guardan su estado.
## Las tiras (pliegues) se generan en _ready(); el nodo se coloca en el centro de la ventana.
## Con `left_mesh`/`right_mesh` usa mallas modeladas (pivote en su esquina superior exterior, con el
## blend shape `closed_shape` = cerrada) en lugar de las tiras.

signal toggled(closed: bool)

@export var closed: bool = false
@export var save_flag: String = "curtains_closed"
## Interactable que alterna las cortinas (opcional).
@export var switch: Interactable
@export var open_prompt: String = "PROMPT_OPEN_CURTAINS"
@export var close_prompt: String = "PROMPT_CLOSE_CURTAINS"

@export_group("Forma")
@export var material: Material
## Ancho total de la ventana que cubren al cerrarse (m).
@export var cover_width: float = 1.9
## Ancho que ocupa cada cortina recogida (m).
@export var gathered_width: float = 0.32
## Distancia desde el centro hasta el borde exterior de cada cortina recogida.
@export var outer_edge: float = 1.18
@export var height: float = 1.75
## Altura (relativa al nodo) del borde superior de la cortina.
@export var top_y: float = 0.95
@export_range(3, 16) var strips_per_side: int = 7
@export var thickness: float = 0.035
## Profundidad de los pliegues recogida / extendida.
@export var fold_depth_open: float = 0.07
@export var fold_depth_closed: float = 0.03
@export var rod_material: Material
@export var rod_extra: float = 0.12

@export_group("Mallas modeladas")
## Cortina izquierda / derecha. Se colocan en (∓outer_edge, top_y) y se extienden hacia el centro.
@export var left_mesh: Mesh
@export var right_mesh: Mesh
## Barra con remates y soportes (origen en top_y, centro de la ventana).
@export var rod_mesh: Mesh
## Blend shape de las mallas con la cortina corrida hasta el centro.
@export var closed_shape: StringName = &"Cerrada"

@export_group("Animación")
@export var duration: float = 1.1
@export var sway_amount: float = 0.015

@export_group("Luz")
## Luces de la ventana: su energía se multiplica por `closed_light_factor` al cerrar.
@export var window_lights: Array[Light3D] = []
@export_range(0.0, 1.0) var closed_light_factor: float = 0.12
## Brillo azulado de la tela a contraluz cuando están cerradas.
@export var backlight_color: Color = Color(0.25, 0.38, 0.85)
@export var backlight_energy: float = 0.35

var _strips: Array[MeshInstance3D] = []
var _panels: Array[MeshInstance3D] = []
var _sides: Array[int] = []
var _indices: Array[int] = []
var _blend: float = 0.0
var _base_energy: Dictionary[Light3D, float] = {}
var _mat: StandardMaterial3D
var _tween: Tween
var _t: float = 0.0


func _ready() -> void:
	var saved: Variant = SaveManager.get_flag(save_flag, null) if not save_flag.is_empty() else null
	if saved != null:
		closed = saved == true
	for l: Light3D in window_lights:
		if l != null:
			_base_energy[l] = l.light_energy
	_prepare_material()
	_build()
	_apply(1.0 if closed else 0.0)
	if switch != null:
		switch.interacted.connect(_on_switch)
		switch.set_prompt_text(open_prompt if closed else close_prompt)
	SaveManager.game_loaded.connect(_on_game_loaded)


func _process(delta: float) -> void:
	_t += delta
	# Leve balanceo de la tela (la ventana deja pasar algo de aire).
	for k: int in _panels.size():
		var side: float = -1.0 if k == 0 else 1.0
		_panels[k].rotation.z = sin(_t * 0.9 + float(k) * 1.7) * sway_amount * 0.35 * side * (0.4 + 0.6 * _blend)
	for i: int in _strips.size():
		var s: MeshInstance3D = _strips[i]
		s.rotation.z = sin(_t * 0.9 + float(i) * 0.7) * sway_amount * (0.3 + 0.7 * float(_indices[i]) / float(strips_per_side))


func toggle() -> void:
	set_closed(not closed)


func set_closed(value: bool, animate: bool = true) -> void:
	closed = value
	if not save_flag.is_empty():
		SaveManager.set_flag(save_flag, closed)
	if switch != null:
		switch.set_prompt_text(open_prompt if closed else close_prompt)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var target: float = 1.0 if closed else 0.0
	if animate:
		_tween = create_tween()
		_tween.tween_method(_apply, _blend, target, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_apply(target)
	toggled.emit(closed)


func _prepare_material() -> void:
	var base: StandardMaterial3D = material as StandardMaterial3D
	_mat = base.duplicate() as StandardMaterial3D if base != null else StandardMaterial3D.new()
	_mat.emission_enabled = true
	_mat.emission = backlight_color
	_mat.emission_energy_multiplier = 0.0


func _build() -> void:
	if left_mesh != null and right_mesh != null:
		_build_meshes()
		return
	var strip_w: float = maxf(outer_edge, cover_width * 0.5) / float(strips_per_side) * 1.25
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(strip_w, height, thickness)
	mesh.material = _mat
	for side: int in [-1, 1]:
		for i: int in strips_per_side:
			var mi: MeshInstance3D = MeshInstance3D.new()
			mi.name = "Strip_%s_%d" % ["L" if side < 0 else "R", i]
			mi.mesh = mesh
			add_child(mi)
			_strips.append(mi)
			_sides.append(side)
			_indices.append(i)
	if rod_material != null:
		var rod: MeshInstance3D = MeshInstance3D.new()
		rod.name = "Rod"
		var rm: BoxMesh = BoxMesh.new()
		rm.size = Vector3((outer_edge + rod_extra) * 2.0, 0.045, 0.045)
		rm.material = rod_material
		rod.mesh = rm
		rod.position = Vector3(0.0, top_y + 0.04, 0.0)
		add_child(rod)
		for side: int in [-1, 1]:
			var cap: MeshInstance3D = MeshInstance3D.new()
			var cm: BoxMesh = BoxMesh.new()
			cm.size = Vector3(0.07, 0.07, 0.07)
			cm.material = rod_material
			cap.mesh = cm
			cap.position = Vector3(float(side) * (outer_edge + rod_extra), top_y + 0.04, 0.0)
			add_child(cap)


func _build_meshes() -> void:
	for side: int in [-1, 1]:
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.name = "Panel_L" if side < 0 else "Panel_R"
		mi.mesh = left_mesh if side < 0 else right_mesh
		mi.material_override = _mat
		mi.position = Vector3(float(side) * outer_edge, top_y, 0.0)
		add_child(mi)
		_panels.append(mi)
	var rod: MeshInstance3D = MeshInstance3D.new()
	rod.name = "Rod"
	if rod_mesh != null:
		rod.mesh = rod_mesh
		rod.position = Vector3(0.0, top_y, 0.0)
	else:
		var rm: BoxMesh = BoxMesh.new()
		rm.size = Vector3((outer_edge + rod_extra) * 2.0, 0.045, 0.045)
		rm.material = rod_material
		rod.mesh = rm
		rod.position = Vector3(0.0, top_y + 0.04, 0.0)
	add_child(rod)


## 0 = recogidas a los lados, 1 = cerradas en el centro.
func _apply(blend: float) -> void:
	_blend = blend
	for mi: MeshInstance3D in _panels:
		var idx: int = mi.find_blend_shape_by_name(closed_shape)
		if idx >= 0:
			mi.set_blend_shape_value(idx, blend)
	for k: int in _strips.size():
		var side: float = float(_sides[k])
		var i: int = _indices[k]
		# i = 0 es la tira exterior; la última llega al centro al cerrar.
		var t: float = (float(i) + 0.5) / float(strips_per_side)
		var open_x: float = outer_edge - gathered_width * t
		var closed_x: float = outer_edge - (outer_edge) * t
		var x: float = lerpf(open_x, closed_x, blend)
		var depth: float = lerpf(fold_depth_open, fold_depth_closed, blend)
		var z: float = depth if i % 2 == 0 else -depth * 0.3
		var yaw: float = lerpf(0.95, 0.35, blend) * (1.0 if i % 2 == 0 else -1.0)
		var s: MeshInstance3D = _strips[k]
		s.position = Vector3(x * side, top_y - height * 0.5, z)
		s.rotation.y = yaw
	_mat.emission_energy_multiplier = backlight_energy * blend
	var factor: float = lerpf(1.0, closed_light_factor, blend)
	for l: Light3D in _base_energy:
		if is_instance_valid(l):
			var dyn: DynamicLight = l.get_node_or_null("DynamicLight") as DynamicLight
			if dyn != null:
				dyn.set_base_energy(_base_energy[l] * factor)
			else:
				l.light_energy = _base_energy[l] * factor


func _on_switch(_player: PlayerController) -> void:
	toggle()


func _on_game_loaded(_slot: String) -> void:
	var saved: Variant = SaveManager.get_flag(save_flag, null)
	if saved != null and (saved == true) != closed:
		set_closed(saved == true, false)
