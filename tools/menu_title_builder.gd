class_name MenuTitleBuilder
extends RefCounted
## Sustituye en MainMenu los dos textos del título («Demo Narrativa» + subtítulo) por el logo
## animado SAMEDAY (TitleLogo). Idempotente.

func build(root: Node) -> void:
	var box: Control = root.get_node("Menu/HBox/TitleBox") as Control
	var old: Node = box.get_node_or_null("Title")
	if old != null and not (old is TitleLogo):
		box.remove_child(old)
		old.free()
	var subtitle: Node = box.get_node_or_null("Subtitle")
	if subtitle != null:
		box.remove_child(subtitle)
		subtitle.free()
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var logo: TitleLogo = box.get_node_or_null("Title") as TitleLogo
	if logo == null:
		logo = TitleLogo.new()
		logo.name = "Title"
		box.add_child(logo)
		box.move_child(logo, 0)
		logo.owner = root
		logo.unique_name_in_owner = true
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	logo.pixel_scale = 4
	logo.modulate = Color(1.0, 0.95, 0.86)
