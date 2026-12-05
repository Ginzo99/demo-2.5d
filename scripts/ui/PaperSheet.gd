class_name PaperSheet
extends RefCounted
## Estilo «hoja de cuaderno arrancada» para paneles de menú (Ajustes, Créditos, Pausa).
## apply(): tema de papel + hoja dibujada a mano (asimétrica y estable por panel): ligera
## inclinación, esquinas irregulares, borde izquierdo arrancado de la espiral, esquina doblada,
## renglones, margen rojo, agujeros, celo torcido, mancha de café y subrayado del título.
## animate_in()/animate_out(): la hoja entra/sale como si la dejaran sobre la mesa.

const THEME_PATH: String = "res://assets/ui/paper_theme.tres"
const INK: Color = Color("2b2d42")
const RED_INK: Color = Color("b8432f")
const DIM_COLOR: Color = Color(0.06, 0.035, 0.02, 0.62)

const PAPER: Color = Color(0.976, 0.953, 0.894)
const PAPER_EDGE: Color = Color(0.86, 0.82, 0.73)
const FOLD_COLOR: Color = Color(0.9, 0.86, 0.77)
const SHADOW_COLOR: Color = Color(0.03, 0.015, 0.0, 0.42)
const RULE_COLOR: Color = Color(0.45, 0.62, 0.85, 0.32)
const RULE_START: float = 108.0
const RULE_STEP: float = 38.0
const MARGIN_X: float = 76.0
const MARGIN_COLOR: Color = Color(0.85, 0.3, 0.3, 0.5)
const HOLE_X: float = 38.0
const HOLE_STEP: float = 66.0
const HOLE_COLOR: Color = Color(0.1, 0.065, 0.045, 1.0)
const TAPE_COLOR: Color = Color(0.93, 0.88, 0.7, 0.72)
const COFFEE_COLOR: Color = Color(0.55, 0.36, 0.2, 0.16)

## Inclinación máxima de la hoja (grados) e irregularidad de las esquinas (px).
const MAX_TILT: float = 1.6
const CORNER_JITTER: float = 9.0
const FOLD_SIZE: float = 34.0


## Aplica el tema de papel a `root` y decora `panel`. `header` recibe un subrayado a boli rojo.
static func apply(root: Control, panel: PanelContainer, dim: ColorRect = null, header: Label = null) -> void:
	var paper_theme: Theme = load(THEME_PATH) as Theme
	if paper_theme != null:
		root.theme = paper_theme
	if dim != null:
		dim.color = DIM_COLOR
	if panel != null:
		# Semilla estable por menú: cada hoja tiene su forma, pero no cambia al reabrir.
		var seed_value: int = hash(String(root.name) + String(panel.name))
		panel.draw.connect(_draw_sheet.bind(panel, header, seed_value))
		if header != null:
			# El subrayado depende de la posición del título: redibujar cuando se recoloca.
			header.item_rect_changed.connect(panel.queue_redraw)


## Entrada: sube desde abajo girando y se asienta. `target` no debe estar dentro de un Container.
static func animate_in(target: Control, dim: CanvasItem = null) -> Tween:
	target.pivot_offset = target.size * 0.5
	target.position = Vector2(0.0, target.size.y * 0.55)
	target.rotation_degrees = 7.0
	target.modulate.a = 0.0
	var tween: Tween = target.create_tween().set_parallel(true)
	tween.tween_property(target, "position", Vector2.ZERO, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "rotation_degrees", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "modulate:a", 1.0, 0.2)
	if dim != null:
		dim.modulate.a = 0.0
		tween.tween_property(dim, "modulate:a", 1.0, 0.3)
	return tween


## Salida: se desliza hacia abajo y se desvanece.
static func animate_out(target: Control, dim: CanvasItem = null) -> Tween:
	target.pivot_offset = target.size * 0.5
	var tween: Tween = target.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(target, "position", Vector2(0.0, target.size.y * 0.5), 0.22)
	tween.tween_property(target, "rotation_degrees", -5.0, 0.22)
	tween.tween_property(target, "modulate:a", 0.0, 0.2).set_delay(0.04)
	if dim != null:
		tween.tween_property(dim, "modulate:a", 0.0, 0.22)
	return tween


# ------------------------------------------------------------------ Dibujo

static func _draw_sheet(panel: PanelContainer, header: Label, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var size: Vector2 = panel.size
	if size.x < 160.0 or size.y < 120.0:
		return # Aún sin layout.
	var half: Vector2 = size * 0.5
	var tilt: float = deg_to_rad(rng.randf_range(0.5, MAX_TILT) * (1.0 if rng.randf() < 0.5 else -1.0))
	var fold_right: bool = rng.randf() < 0.5

	# Todo en coordenadas centradas e inclinadas (el contenido del panel sigue recto).
	var outline: PackedVector2Array = _sheet_outline(rng, size, fold_right)
	panel.draw_set_transform(half + Vector2(10.0, 14.0), tilt + 0.012)
	panel.draw_colored_polygon(_offset(outline, -half), Color(SHADOW_COLOR, 0.18))
	panel.draw_set_transform(half + Vector2(6.0, 9.0), tilt)
	panel.draw_colored_polygon(_offset(outline, -half), SHADOW_COLOR)
	panel.draw_set_transform(half, tilt)
	var local: PackedVector2Array = _offset(outline, -half)
	panel.draw_colored_polygon(local, PAPER)
	var closed: PackedVector2Array = local.duplicate()
	closed.append(local[0])
	panel.draw_polyline(closed, PAPER_EDGE, 1.5)

	# Renglones (dejan libre la zona rota de la izquierda y la esquina doblada).
	var y: float = RULE_START
	while y < size.y - 18.0:
		var x1: float = size.x - 10.0
		if y < FOLD_SIZE + 6.0:
			x1 -= FOLD_SIZE
		panel.draw_line(Vector2(18.0, y) - half, Vector2(x1, y) - half, RULE_COLOR, 2.0)
		y += RULE_STEP
	# Margen rojo, un pelín torcido.
	var mx: float = MARGIN_X + rng.randf_range(-3.0, 3.0)
	panel.draw_line(Vector2(mx, 6.0) - half, Vector2(mx + rng.randf_range(-3.0, 3.0), size.y - 6.0) - half, MARGIN_COLOR, 2.0)
	# Agujeros de anilla, cada uno ligeramente distinto.
	var hy: float = 44.0 + rng.randf_range(-4.0, 4.0)
	while hy < size.y - 24.0:
		var hp: Vector2 = Vector2(HOLE_X + rng.randf_range(-2.0, 2.0), hy) - half
		var r: float = rng.randf_range(8.0, 10.0)
		panel.draw_circle(hp + Vector2(1.0, 2.0), r + 1.0, Color(0.55, 0.5, 0.42, 0.45))
		panel.draw_circle(hp, r, HOLE_COLOR)
		hy += HOLE_STEP + rng.randf_range(-3.0, 3.0)
	# Mancha de café (anillo) en una esquina inferior.
	var ring_c: Vector2 = Vector2(size.x * rng.randf_range(0.72, 0.9), size.y * rng.randf_range(0.7, 0.88)) - half
	var ring_r: float = rng.randf_range(34.0, 46.0)
	panel.draw_arc(ring_c, ring_r, 0.0, TAU, 48, COFFEE_COLOR, 5.0)
	panel.draw_arc(ring_c + Vector2(3.0, 2.0), ring_r - 4.0, rng.randf_range(0.0, PI), rng.randf_range(PI, TAU), 32, Color(COFFEE_COLOR, 0.1), 3.0)
	# Esquina superior doblada.
	_draw_fold(panel, size, half, fold_right)
	panel.draw_set_transform(Vector2.ZERO)

	# Celo: uno arriba (descentrado) y otro en una esquina, con ángulos distintos.
	_draw_tape(panel, Vector2(size.x * rng.randf_range(0.3, 0.62), 2.0), rng.randf_range(-8.0, 6.0), Vector2(rng.randf_range(110.0, 150.0), 32.0))
	var tape_left: bool = fold_right
	var corner: Vector2 = Vector2(22.0 if tape_left else size.x - 18.0, size.y - 14.0)
	_draw_tape(panel, corner, (38.0 if tape_left else -38.0) + rng.randf_range(-8.0, 8.0), Vector2(rng.randf_range(80.0, 100.0), 28.0))

	if header != null and header.is_visible_in_tree():
		_draw_underline(panel, header, rng)


## Contorno: esquinas irregulares, borde izquierdo arrancado y esquina doblada recortada.
static func _sheet_outline(rng: RandomNumberGenerator, size: Vector2, fold_right: bool) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var j: float = CORNER_JITTER
	var tl: Vector2 = Vector2(rng.randf_range(0.0, j), rng.randf_range(-j, j) * 0.5)
	var tr: Vector2 = Vector2(size.x + rng.randf_range(-j, j), rng.randf_range(-j, j) * 0.5)
	var br: Vector2 = Vector2(size.x + rng.randf_range(-j, j), size.y + rng.randf_range(-j, j))
	var bl: Vector2 = Vector2(rng.randf_range(0.0, j), size.y + rng.randf_range(-j, j))
	# Borde superior (con la esquina doblada recortada).
	if fold_right:
		pts.append(tl)
		pts.append(tr + Vector2(-FOLD_SIZE, 0.0))
		pts.append(tr + Vector2(0.0, FOLD_SIZE))
	else:
		pts.append(tl + Vector2(0.0, FOLD_SIZE))
		pts.append(tl + Vector2(FOLD_SIZE, 0.0))
		pts.append(tr)
	# Borde derecho con leve ondulación.
	_wavy(pts, tr + Vector2(0.0, FOLD_SIZE if fold_right else 0.0), br, rng, 1.5, 4)
	pts.append(br)
	# Borde inferior ondulado.
	_wavy(pts, br, bl, rng, 2.5, 6)
	pts.append(bl)
	# Borde izquierdo arrancado: dientes irregulares.
	var top_y: float = tl.y + (FOLD_SIZE if not fold_right else 0.0)
	var yy: float = bl.y
	while yy > top_y + 8.0:
		yy -= rng.randf_range(6.0, 13.0)
		var t: float = inverse_lerp(bl.y, top_y, yy)
		var base_x: float = lerpf(bl.x, tl.x, t)
		pts.append(Vector2(base_x + rng.randf_range(0.0, 7.0), maxf(yy, top_y + 3.0)))
	return pts


static func _wavy(pts: PackedVector2Array, from: Vector2, to: Vector2, rng: RandomNumberGenerator, amp: float, segments: int) -> void:
	var normal: Vector2 = (to - from).orthogonal().normalized()
	for i: int in range(1, segments): # Solo puntos interiores: los extremos los añade quien llama.
		var k: float = float(i) / float(segments)
		pts.append(from.lerp(to, k) + normal * rng.randf_range(-amp, amp))


static func _draw_fold(panel: CanvasItem, size: Vector2, half: Vector2, fold_right: bool) -> void:
	var tri: PackedVector2Array
	if fold_right:
		var c: Vector2 = Vector2(size.x, 0.0) - half
		tri = PackedVector2Array([c + Vector2(-FOLD_SIZE, 0.0), c + Vector2(-FOLD_SIZE, FOLD_SIZE), c + Vector2(0.0, FOLD_SIZE)])
	else:
		var c: Vector2 = -half
		tri = PackedVector2Array([c + Vector2(FOLD_SIZE, 0.0), c + Vector2(FOLD_SIZE, FOLD_SIZE), c + Vector2(0.0, FOLD_SIZE)])
	panel.draw_colored_polygon(_offset(tri, Vector2(2.0, 3.0)), Color(0.0, 0.0, 0.0, 0.18))
	panel.draw_colored_polygon(tri, FOLD_COLOR)
	var edge: PackedVector2Array = tri.duplicate()
	edge.append(tri[0])
	panel.draw_polyline(edge, PAPER_EDGE, 1.5)


static func _draw_underline(panel: PanelContainer, header: Label, rng: RandomNumberGenerator) -> void:
	var font: Font = header.get_theme_font(&"font")
	var fs: int = header.get_theme_font_size(&"font_size")
	var w: float = font.get_string_size(header.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var local: Vector2 = panel.get_global_transform().affine_inverse() * header.get_global_transform() * Vector2.ZERO
	var x0: float = local.x
	match header.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			x0 += (header.size.x - w) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			x0 += header.size.x - w
	var base_y: float = local.y + header.size.y - 4.0
	var slant: float = rng.randf_range(-2.0, 5.0)
	var waves: float = rng.randf_range(1.8, 3.2)
	var pts: PackedVector2Array = PackedVector2Array()
	var steps: int = 24
	for i: int in steps + 1:
		var k: float = float(i) / float(steps)
		pts.append(Vector2(x0 - 8.0 + (w + 22.0) * k, base_y + sin(k * TAU * waves) * 2.0 + k * slant))
	panel.draw_polyline(pts, RED_INK, 3.0)
	# Rabito final del trazo.
	var last: Vector2 = pts[pts.size() - 1]
	panel.draw_line(last, last + Vector2(-14.0, 7.0), RED_INK, 3.0)


static func _draw_tape(panel: CanvasItem, center: Vector2, degrees: float, tape_size: Vector2) -> void:
	panel.draw_set_transform(center, deg_to_rad(degrees))
	var r: Rect2 = Rect2(-tape_size * 0.5, tape_size)
	# Extremos dentados del celo.
	var pts: PackedVector2Array = PackedVector2Array()
	var teeth: int = 5
	for i: int in teeth + 1:
		pts.append(Vector2(r.position.x + (3.0 if i % 2 == 0 else 0.0), r.position.y + r.size.y * float(i) / float(teeth)))
	for i: int in teeth + 1:
		pts.append(Vector2(r.end.x - (3.0 if i % 2 == 0 else 0.0), r.end.y - r.size.y * float(i) / float(teeth)))
	panel.draw_colored_polygon(pts, TAPE_COLOR)
	panel.draw_rect(Rect2(r.position + Vector2(3.0, 0.0), Vector2(r.size.x - 6.0, 3.0)), Color(1, 1, 1, 0.25))
	panel.draw_set_transform(Vector2.ZERO)


static func _offset(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		out.append(p + by)
	return out
