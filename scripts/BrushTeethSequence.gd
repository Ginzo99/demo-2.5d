class_name BrushTeethSequence
extends Node
## [E] en el lavabo (con `required_flag`): Evan mira al espejo, se cepilla los dientes (vaivén +
## burbujas de espuma) y pone `done_flag`. El Player no se mueve mientras dura.

signal brushing_started
signal brushing_finished

@export_group("Flags")
@export var required_flag: String = "teeth_task"
@export var done_flag: String = "teeth_brushed"

@export_group("Nodos")
@export var player: PlayerController
@export var camera: Camera25D
## Si se deja vacío se busca el DialogueBox de la escena.
@export var dialogue_box: DialogueBox
## Interacción «Lavarse los dientes».
@export var action: Interactable
## Interactuables que se apagan mientras la acción está disponible (p. ej. «Examinar» lavabo).
@export var blocked: Array[Interactable] = []
## Encuadre de cámara (el espejo).
@export var focus: Node3D

@export_group("Cepillado")
@export var brush_time: float = 3.2
## Amplitud (m) y frecuencia (Hz) del vaivén del cepillo.
@export var brush_amount: float = 0.012
@export var brush_speed: float = 7.0
@export var bubble_count: int = 14
## Altura de la boca sobre los pies del Player.
@export var mouth_height: float = 1.42
@export var brush_sfx: AudioStream

@export_group("Textos")
@export var speaker: String = "Evan"
@export var before_lines: PackedStringArray = PackedStringArray([
	"(Cepillo, pasta... allá vamos.)",
])
@export var after_lines: PackedStringArray = PackedStringArray([
	"(Arriba, abajo, las muelas de atrás... y la lengua, que dice mamá.)",
	"(Aliento a menta. Ahora sí: a la cama.)",
])

var _running: bool = false
var _bubble_tex: Texture2D


func _ready() -> void:
	if action != null:
		action.interacted.connect(_on_action)
	SaveManager.flag_changed.connect(_on_flag_changed)
	SaveManager.game_loaded.connect(_on_game_loaded)
	_refresh()


func _flag(key: String) -> bool:
	return SaveManager.get_flag(key, false) == true


func _refresh() -> void:
	var available: bool = _flag(required_flag) and not _flag(done_flag)
	if action != null:
		action.enabled = available and not _running
	for it: Interactable in blocked:
		if it != null:
			it.enabled = not available


func _on_action(_p: PlayerController) -> void:
	if _running or player == null:
		return
	_running = true
	_refresh()
	_lock()
	player.face(PlayerController.FACING_UP)
	if camera != null and focus != null:
		camera.set_dialogue_framing(true, focus)
	await _say(before_lines)
	_lock()
	player.face(PlayerController.FACING_UP)

	brushing_started.emit()
	if brush_sfx != null:
		AudioManager.play_sfx(brush_sfx)
	var tw: Tween = create_tween()
	tw.tween_method(_brush, 0.0, 1.0, brush_time)
	for i: int in bubble_count:
		get_tree().create_timer(brush_time * (0.1 + 0.85 * float(i) / float(maxi(bubble_count, 1)))).timeout.connect(_spawn_bubble)
	await tw.finished
	player.visual.position = Vector3.ZERO
	brushing_finished.emit()

	await get_tree().create_timer(0.3).timeout
	await _say(after_lines)
	SaveManager.set_flag(done_flag, true)
	if camera != null:
		camera.set_dialogue_framing(false)
	_running = false
	player.set_can_move(true)
	_refresh()


## Vaivén lateral del cepillado (el cuerpo acompaña un poco).
func _brush(t: float) -> void:
	var fade: float = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.9, 1.0, t))
	var wave: float = sin(t * brush_time * TAU * brush_speed)
	player.visual.position = Vector3(wave * brush_amount * fade, absf(wave) * 0.004 * fade, 0.0)


## Burbuja de espuma que sube desde la boca y se deshace.
func _spawn_bubble() -> void:
	if player == null or not is_inside_tree():
		return
	var b: Sprite3D = Sprite3D.new()
	b.texture = _get_bubble_texture()
	b.pixel_size = randf_range(0.0022, 0.0042)
	b.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	b.shaded = false
	b.modulate = Color(1.0, 1.0, 1.0, 0.95)
	player.get_parent().add_child(b)
	var start: Vector3 = player.global_position + Vector3(randf_range(-0.08, 0.08), mouth_height + randf_range(-0.04, 0.03), 0.12)
	b.global_position = start
	var tw: Tween = b.create_tween().set_parallel()
	var life: float = randf_range(0.7, 1.1)
	tw.tween_property(b, "global_position", start + Vector3(randf_range(-0.12, 0.12), randf_range(0.15, 0.3), 0.0), life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector3.ONE * randf_range(1.3, 1.8), life)
	tw.tween_property(b, "modulate:a", 0.0, life * 0.4).set_delay(life * 0.6)
	tw.chain().tween_callback(b.queue_free)


func _get_bubble_texture() -> Texture2D:
	if _bubble_tex == null:
		var g: Gradient = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 0.8, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.75), Color(0.85, 0.95, 1.0, 1.0), Color(1, 1, 1, 0.0)])
		var tex: GradientTexture2D = GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 24
		tex.height = 24
		_bubble_tex = tex
	return _bubble_tex


func _lock() -> void:
	player.set_can_move(false)
	player.velocity = Vector3.ZERO


func _say(lines: PackedStringArray) -> void:
	if dialogue_box == null or not is_instance_valid(dialogue_box):
		dialogue_box = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	if dialogue_box == null or lines.is_empty():
		return
	if dialogue_box.start_dialogue(DialogueBox.build_lines(lines, speaker), focus):
		await dialogue_box.dialogue_finished


func _on_flag_changed(_key: String, _value: Variant) -> void:
	if not _running:
		_refresh()


func _on_game_loaded(_slot: String) -> void:
	_refresh()
