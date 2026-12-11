class_name SurpriseEffect
extends RefCounted
## Efecto de sorpresa compartido: saltito con aplastamiento, «!» y rayitas alrededor de la cabeza.
## Uso: await SurpriseEffect.play(nodo_visual, posicion_cabeza_global, color, altura_salto, sfx)

const OUTLINE_COLOR: Color = Color(0.16, 0.09, 0.12)
## Grosor del contorno negro del «!» y de las rayitas.
const MARK_OUTLINE: int = 13
const DASH_OUTLINE: int = 9


static func play(visual: Node3D, head: Vector3, color: Color = Color("ffe08a"), jump_height: float = 0.2, sfx: AudioStream = null) -> void:
	if visual == null or not visual.is_inside_tree():
		return
	if sfx != null:
		var audio: Node = visual.get_tree().root.get_node_or_null(^"AudioManager")
		if audio != null:
			audio.call(&"play_sfx", sfx)
	var base_y: float = visual.position.y
	var base_scale: Vector3 = visual.scale
	var tw: Tween = visual.create_tween()
	tw.tween_property(visual, "scale", base_scale * Vector3(1.12, 0.86, 1.0), 0.06)
	tw.tween_property(visual, "position:y", base_y + jump_height, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(visual, "scale", base_scale * Vector3(0.92, 1.1, 1.0), 0.12)
	tw.tween_property(visual, "position:y", base_y, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(visual, "scale", base_scale, 0.14)
	tw.tween_property(visual, "scale", base_scale * Vector3(1.06, 0.95, 1.0), 0.05)
	tw.tween_property(visual, "scale", base_scale, 0.08)
	_marks(visual.get_tree().current_scene, head, color)
	await tw.finished


static func _label(text: String, size: int, outline: int, pixel: float, color: Color) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = text
	label.font_size = size
	label.outline_size = outline
	label.modulate = color
	label.outline_modulate = OUTLINE_COLOR
	label.pixel_size = pixel
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.fixed_size = false
	label.render_priority = 10
	label.outline_render_priority = 9
	return label


static func _marks(parent: Node, head: Vector3, color: Color) -> void:
	if parent == null:
		return
	var mark: Label3D = _label("!", 96, MARK_OUTLINE, 0.006, color)
	parent.add_child(mark)
	mark.global_position = head + Vector3(0.0, 0.2, 0.0)
	mark.scale = Vector3.ZERO
	var tw: Tween = mark.create_tween()
	tw.tween_property(mark, "scale", Vector3.ONE * 1.25, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(mark, "scale", Vector3.ONE, 0.08)
	tw.tween_interval(0.75)
	tw.tween_property(mark, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(mark, "outline_modulate:a", 0.0, 0.25)
	tw.tween_callback(mark.queue_free)
	# Rayitas de sorpresa a los lados de la cabeza: \ ! /  y dos guiones más abajo.
	var marks: Array[Dictionary] = [
		{"text": "\\", "at": Vector2(-0.22, 0.04), "out": Vector2(-0.06, 0.05)},
		{"text": "/", "at": Vector2(0.22, 0.04), "out": Vector2(0.06, 0.05)},
		{"text": "-", "at": Vector2(-0.3, -0.24), "out": Vector2(-0.08, 0.0)},
		{"text": "-", "at": Vector2(0.3, -0.24), "out": Vector2(0.08, 0.0)},
	]
	for i: int in marks.size():
		var data: Dictionary = marks[i]
		var dash: Label3D = _label(data["text"], 64, DASH_OUTLINE, 0.0055, color)
		parent.add_child(dash)
		var at: Vector2 = data["at"]
		var out: Vector2 = data["out"]
		dash.global_position = head + Vector3(at.x, at.y, 0.0)
		dash.scale = Vector3.ZERO
		var dt: Tween = dash.create_tween()
		dt.tween_property(dash, "scale", Vector3.ONE, 0.09).set_delay(0.02 * i)
		dt.parallel().tween_property(dash, "global_position", dash.global_position + Vector3(out.x, out.y, 0.0), 0.18)
		dt.tween_interval(0.55)
		dt.tween_property(dash, "modulate:a", 0.0, 0.2)
		dt.parallel().tween_property(dash, "outline_modulate:a", 0.0, 0.2)
		dt.tween_callback(dash.queue_free)
