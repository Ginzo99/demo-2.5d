extends SceneTree
## Genera los iconos «dibujados a boli» del tema de papel (assets/ui/paper/).
## Uso: godot --headless --path . -s res://tools/build_paper_ui.gd

const OUT: String = "res://assets/ui/paper/"
const INK: Color = Color("2b2d42")
const RED: Color = Color("b8432f")
const RED_LIGHT: Color = Color("d9573f")
const CREAM: Color = Color("fbf5e6")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_grabber(RED), "grabber.png")
	_save(_grabber(RED_LIGHT), "grabber_highlight.png")
	_save(_switch(false), "switch_off.png")
	_save(_switch(true), "switch_on.png")
	quit()


func _save(img: Image, file: String) -> void:
	print(file, " -> ", error_string(img.save_png(OUT + file)))


## Bolita de tinta con contorno y brillo.
func _grabber(fill: Color) -> Image:
	var img: Image = Image.create_empty(28, 28, false, Image.FORMAT_RGBA8)
	var c: Vector2 = Vector2(13.5, 13.5)
	for x: int in 28:
		for y: int in 28:
			var d: float = Vector2(x, y).distance_to(c)
			if d <= 12.0:
				var col: Color = INK if d > 9.5 else fill
				if d <= 9.5 and Vector2(x, y).distance_to(c + Vector2(-3.5, -3.5)) < 3.0:
					col = fill.lightened(0.45)
				img.set_pixel(x, y, col)
	return img


## Interruptor tipo píldora: apagado (crema, bola a la izquierda) / encendido (rojo, bola a la derecha).
func _switch(on: bool) -> Image:
	var w: int = 64
	var h: int = 32
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var r: float = 14.0
	var knob: Vector2 = Vector2(w - 16.0, 16.0) if on else Vector2(16.0, 16.0)
	for x: int in w:
		for y: int in h:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5)
			var cx: float = clampf(p.x, 16.0, w - 16.0)
			var d: float = p.distance_to(Vector2(cx, 16.0))
			if d > r:
				continue
			var col: Color = INK if d > r - 2.5 else (RED if on else CREAM.darkened(0.08))
			var kd: float = p.distance_to(knob)
			if kd <= 10.0:
				col = INK if kd > 8.0 else CREAM
			img.set_pixel(x, y, col)
	return img
