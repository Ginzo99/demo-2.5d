class_name UIFocus
extends RefCounted
## Utilidades de navegación con teclado/mando para menús.

const NAV_ACTIONS: Array[StringName] = [
	&"ui_up", &"ui_down", &"ui_left", &"ui_right",
	&"ui_focus_next", &"ui_focus_prev", &"ui_accept",
]


## Encadena los controles visibles arriba/abajo (con vuelta al principio) y
## hace que el ratón enfoque el control al pasar por encima.
static func link_vertical(controls: Array[Control], wrap: bool = true) -> void:
	var items: Array[Control] = []
	for c: Control in controls:
		if c != null and c.visible and c.focus_mode != Control.FOCUS_NONE:
			items.append(c)
	var count: int = items.size()
	for i: int in count:
		var c: Control = items[i]
		var prev: Control = items[i - 1] if (i > 0 or wrap) else c
		var next: Control = items[(i + 1) % count] if (i < count - 1 or wrap) else c
		c.focus_neighbor_top = c.get_path_to(prev)
		c.focus_neighbor_bottom = c.get_path_to(next)
		c.focus_previous = c.get_path_to(prev)
		c.focus_next = c.get_path_to(next)
		if not c.mouse_entered.is_connected(c.grab_focus):
			c.mouse_entered.connect(c.grab_focus)


## Si no hay ningún control enfocado y se pulsa una tecla de navegación,
## enfoca `fallback` y consume el evento. Devuelve true si lo hizo.
static func ensure_focus(event: InputEvent, viewport: Viewport, fallback: Control) -> bool:
	if fallback == null or not fallback.is_visible_in_tree():
		return false
	var current: Control = viewport.gui_get_focus_owner()
	if current != null and current.is_visible_in_tree():
		return false
	for action: StringName in NAV_ACTIONS:
		if event.is_action_pressed(action):
			fallback.grab_focus()
			viewport.set_input_as_handled()
			return true
	return false
