class_name CreditsScreen
extends Control
## Pantalla de créditos con botón Volver (y Esc). Estilo hoja de cuaderno (PaperSheet).

signal closed

const CANCEL_ACTION: StringName = &"ui_cancel"
## Color de los encabezados del texto (sustituye al dorado del tema antiguo).
## Pares [rol, nombres] (claves de textos.csv; los nombres se separan con «|»).
const ROWS: Array[PackedStringArray] = [
	["CREDITS_ROLE_DESIGN", "CREDITS_NAME_DESIGN"],
	["CREDITS_ROLE_ART", "CREDITS_NAME_ART"],
	["CREDITS_ROLE_SOUND", "CREDITS_NAME_SOUND"],
	["CREDITS_ROLE_ENGINE", "CREDITS_NAME_ENGINE"],
]

@export var header_color: Color = PaperSheet.RED_INK

@onready var _back_button: Button = %BackButton
@onready var _dim: ColorRect = $Dim
@onready var _center: Control = $Center
@onready var _panel: PanelContainer = $Center/Panel
@onready var _title: Label = $Center/Panel/VBox/Title
@onready var _credits_text: RichTextLabel = $Center/Panel/VBox/CreditsText

var _anim: Tween
var _closing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	PaperSheet.apply(self, _panel, _dim, _title)
	_credits_text.autowrap_mode = TextServer.AUTOWRAP_OFF # Sin ajuste: la altura no se dispara al medir.
	_credits_text.fit_content = true
	_credits_text.text = _build_text()
	_back_button.pressed.connect(close)
	visibility_changed.connect(_on_visibility_changed)


func open() -> void:
	_closing = false
	_kill_anim()
	show()
	_anim = PaperSheet.animate_in(_center, _dim)
	_back_button.grab_focus()


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	_kill_anim()
	_anim = PaperSheet.animate_out(_center, _dim)
	_anim.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	_closing = false
	hide()
	closed.emit()


func _on_visibility_changed() -> void:
	if not visible and _closing:
		_closing = false
		_kill_anim()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if event.is_action_pressed(CANCEL_ACTION):
		get_viewport().set_input_as_handled()
		close()
		return
	UIFocus.ensure_focus(event, get_viewport(), _back_button)


func _kill_anim() -> void:
	if _anim != null and _anim.is_valid():
		_anim.kill()


func _build_text() -> String:
	var hex: String = "#" + header_color.to_html(false)
	var parts: PackedStringArray = PackedStringArray()
	for pair: PackedStringArray in ROWS:
		parts.append("[color=%s]%s[/color]\n%s" % [hex, tr(pair[0]), tr(pair[1]).replace("|", "\n")])
	parts.append(tr("CREDITS_THANKS"))
	return "[center]%s[/center]" % "\n\n".join(parts)
