class_name BattleScreen
extends CanvasLayer
## Pantalla de combate por turnos estilo Pokémon con la estética cálida del instituto: pasillo con
## taquillas, azulejos y luz de ventana; cartel de «VS» al empezar; barras de vida y experiencia;
## ataques con animación propia (raíz cuadrada, números, error, migas, mordisco, salsa); cifras de
## daño flotantes, temblor de pantalla, mochila (café), apoyo de Daniel y huida imposible.
## Se construye entero por código: no necesita escena. Uso: crear, `setup(...)`, add_child y
## esperar `battle_finished(player_won)`.

signal battle_finished(player_won: bool)
signal _choice_made(id: StringName)

const SCREEN: Vector2 = Vector2(1280.0, 720.0)
const CREAM: Color = Color("f6ead0")
const INK: Color = Color("33241b")
const WARM: Color = Color("e8a95c")
const PANEL_TOP: float = 584.0
const STEEL: Color = Color("3b414d")
const SILVER: Color = Color("e9ecef")
const BACKGROUND_ART: Texture2D = preload("res://assets/sprites/battle/fondo_pasillo.png")
const EVAN_BUST: Texture2D = preload("res://assets/sprites/battle/evan_bust.png")
const RIVAL_BUST: Texture2D = preload("res://assets/sprites/battle/rival_bust.png")
const PX: float = 6.0
const CELL: float = 4.0
const SQRT_ROWS: Array = [".....#####", ".....#....", ".....#....", "#....#....", "##...#....", ".#...#....", ".#..#.....", "..#.#.....", "...##.....", "...#......"]
const JAW_UPPER: Array = ["###########", "###########", "#.##.##.##.", "..#..#..#.."]
const JAW_LOWER: Array = ["..#..#..#..", "#.##.##.##.", "###########", "###########"]
const PIXEL_GLYPHS: Dictionary = {
	"0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"], "2": ["###", "..#", "###", "#..", "###"],
	"3": ["###", "..#", "###", "..#", "###"], "4": ["#.#", "#.#", "###", "..#", "..#"], "5": ["###", "#..", "###", "..#", "###"],
	"7": ["###", "..#", ".#.", ".#.", ".#."], "8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "###"],
	"+": ["...", ".#.", "###", ".#.", "..."], "-": ["...", "...", "###", "...", "..."], "x": ["...", "#.#", ".#.", "#.#", "..."],
	"=": ["...", "###", "...", "###", "..."], "/": ["..#", "..#", ".#.", "#..", "#.."],
	"E": ["###", "#..", "##.", "#..", "###"], "R": ["##.", "#.#", "##.", "#.#", "#.#"], "O": ["###", "#.#", "#.#", "#.#", "###"],
	"!": [".#.", ".#.", ".#.", "...", ".#."],
}
const MAX_STAGE: int = 3
const COFFEE_HEAL: int = 22
const COFFEE_COUNT: int = 2
const SUPPORT_COUNT: int = 2
const XP_REWARD: int = 48
const FIGHT_KEY: StringName = &"fight"
const BAG_ACTION: StringName = &"bag"
const MOVE_ACTION: StringName = &"move"
const SUPPORT_ACTION: StringName = &"support"
const RUN_ACTION: StringName = &"run"
const BACK_ACTION: StringName = &"back"
const ENEMY_FOOT: Vector2 = Vector2(810.0, 352.0)
const PLAYER_FOOT: Vector2 = Vector2(440.0, 560.0)
const ENEMY_HEIGHT: float = 250.0
const PLAYER_HEIGHT: float = 292.0
const COMMAND_COLORS: Dictionary = {
	&"fight": Color("e0566a"), &"bag": Color("ee9b2e"), &"support": Color("3dae55"), &"run": Color("3f86d0"), &"back": Color("7b8594"),
}

@export_group("Audio")
@export var hit_sfx: AudioStream = preload("res://assets/audio/sfx/battle_hit.ogg")
@export var faint_sfx: AudioStream = preload("res://assets/audio/sfx/battle_faint.ogg")
@export var summon_sfx: AudioStream = preload("res://assets/audio/sfx/battle_summon.ogg")
@export var menu_sfx: AudioStream = preload("res://assets/audio/sfx/battle_menu.ogg")
## Presentación «VS»: barrido al entrar los dos retratos y golpe cuando estalla el VS.
@export var vs_swoosh_sfx: AudioStream = preload("res://assets/audio/sfx/battle_vs_swoosh.ogg")
@export var vs_impact_sfx: AudioStream = preload("res://assets/audio/sfx/bully_stop.ogg")
var player_trainer_texture: Texture2D
var player_front_texture: Texture2D
var enemy_trainer_texture: Texture2D
var support_portrait: Texture2D
var player_trainer_name: String = "Evan"
## Si es true, el rival se cura entero cuando le queda poca vida: el combate solo puede perderse.
@export var unwinnable: bool = true
## Fracción de PS máximos por debajo de la cual el rival se cura entero.
const UNWINNABLE_HEAL_BELOW: float = 0.25
## Bucle temporal: Evan ya sabe qué hará el rival. Lo anuncia cada turno, esquiva a menudo y el
## truco del bocadillo no funciona (el combate se puede ganar... y aun así perder).
var foresight: bool = false
const FORESIGHT_DODGE_CHANCE: float = 0.6
var enemy_trainer_name: String = "Brock"
var support_name: String = "Daniel"

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _player: _Fighter
var _enemy: _Fighter
var _root: Control
var _content: Control
var _pixel_view: SubViewportContainer
var _backdrop: TextureRect
var _side_strip: ColorRect
var _world: Control
var _stage: _Stage
var _enemy_trainer: TextureRect
var _player_trainer: TextureRect
var _message: Label
var _arrow: Label
var _panel: Control
var _menu_holder: Control
var _flash: ColorRect
var _fx_layer: Control
var _skip: bool = false
var _wants_input: bool = false
var _coffee_left: int = COFFEE_COUNT
var _support_left: int = SUPPORT_COUNT
var _finished: bool = false
var _shake: float = 0.0


## Datos de ambos bandos (se llama antes de añadir el nodo al árbol).
func setup(player_creature: BattleCreature, enemy_creature: BattleCreature, config: Dictionary = {}) -> void:
	player_trainer_texture = config.get("player_texture", null)
	player_front_texture = config.get("player_front_texture", null)
	enemy_trainer_texture = config.get("enemy_texture", null)
	support_portrait = config.get("support_portrait", null)
	player_trainer_name = config.get("player_name", player_trainer_name)
	enemy_trainer_name = config.get("enemy_name", enemy_trainer_name)
	support_name = config.get("support_name", support_name)
	foresight = bool(config.get("foresight", false))
	if foresight:
		unwinnable = false
	_player = _Fighter.new(player_creature)
	_enemy = _Fighter.new(enemy_creature)


func _ready() -> void:
	add_to_group(&"glitch_quiet") # Sin glitches ambientales mientras se ve.
	layer = 105
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	if _player == null or _enemy == null:
		push_error("BattleScreen: llama a setup() antes de añadirlo al árbol.")
		queue_free()
		return
	_build()
	_run.call_deferred()


func _process(delta: float) -> void:
	if _world != null:
		if _shake > 0.0:
			_shake = maxf(_shake - delta * 40.0, 0.0)
			_world.position = Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))
		elif _world.position != Vector2.ZERO:
			_world.position = Vector2.ZERO
	if _arrow != null:
		_arrow.visible = _wants_input and int(Time.get_ticks_msec() / 350) % 2 == 0


func _input(event: InputEvent) -> void:
	if _finished:
		return
	var pressed: bool = event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"interact") \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
	if pressed and _wants_input:
		_skip = true
		get_viewport().set_input_as_handled()
	# La pantalla de combate se queda con todas las teclas: nada llega al mundo de detrás.
	if event is InputEventKey or event is InputEventJoypadButton:
		if not (event.is_action(&"ui_up") or event.is_action(&"ui_down") or event.is_action(&"ui_left") \
				or event.is_action(&"ui_right") or event.is_action(&"ui_accept") or event.is_action(&"ui_cancel")):
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ Construcción

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	# Fondo que rellena toda la ventana (cualquier proporción) y, encima, el contenido 1280×720 escalado y centrado.
	var dark: ColorRect = ColorRect.new()
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.color = Color("1b1f27")
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dark)
	_backdrop = TextureRect.new()
	_backdrop.texture = _pixelate_full(BACKGROUND_ART, Vector2i(480, 270))
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_backdrop.modulate = Color(0.6, 0.6, 0.65)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_backdrop)
	_side_strip = ColorRect.new()
	_side_strip.color = STEEL
	_side_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side_strip.visible = false
	_root.add_child(_side_strip)
	# Toda la interfaz se dibuja a media resolución y se amplía sin suavizar: píxeles gordos como el resto del juego.
	_pixel_view = SubViewportContainer.new()
	_pixel_view.stretch = true
	_pixel_view.stretch_shrink = 2
	_pixel_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_root.add_child(_pixel_view)
	var sub_viewport: SubViewport = SubViewport.new()
	sub_viewport.transparent_bg = true
	sub_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_pixel_view.add_child(sub_viewport)
	_content = Control.new()
	_content.size = SCREEN
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_viewport.add_child(_content)
	get_viewport().size_changed.connect(_layout)

	# Todo lo que tiembla al recibir un golpe va dentro de `_world`; el panel de texto no.
	_world = Control.new()
	_world.size = SCREEN
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_world)
	_stage = _Stage.new()
	_stage.art = _pixelate_full(BACKGROUND_ART, Vector2i(640, 360))
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.shadows = [Vector3(ENEMY_FOOT.x, ENEMY_FOOT.y - 4.0, 150.0), Vector3(PLAYER_FOOT.x, PLAYER_FOOT.y - 4.0, 175.0)]
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_stage)

	# El sprite del rival es pixel art de 159 filas: se dibuja a 2×2 sin reducirlo (nítido).
	_enemy_trainer = _make_sprite(enemy_trainer_texture, ENEMY_FOOT, 318.0, 4.0)
	_player_trainer = _make_sprite(player_trainer_texture, PLAYER_FOOT, 312.0, 5.0)
	_enemy.sprite = _make_sprite(_enemy.creature.sprite, ENEMY_FOOT, ENEMY_HEIGHT)
	_player.sprite = _make_sprite(_player.creature.sprite, PLAYER_FOOT, PLAYER_HEIGHT)
	for node: Control in [_enemy_trainer, _player_trainer, _enemy.sprite, _player.sprite]:
		node.visible = false

	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_fx_layer)

	_enemy.box = _make_info_box(_enemy, Vector2(0.0, 36.0), false)
	_player.box = _make_info_box(_player, Vector2(836.0, 414.0), true)
	_enemy.box.visible = false
	_player.box.visible = false

	_build_panel()
	_layout()
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)


## Escala y centra el contenido 1280×720 en la ventana, sea cual sea su proporción.
func _layout() -> void:
	if _content == null:
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var factor: float = minf(view.x / SCREEN.x, view.y / SCREEN.y)
	var origin: Vector2 = ((view - SCREEN * factor) * 0.5).round()
	_pixel_view.position = origin
	_pixel_view.size = (SCREEN * factor).round()
	_content.scale = Vector2(factor, factor) * 0.5
	var strip_top: float = origin.y + PANEL_TOP * factor
	_side_strip.position = Vector2(0.0, strip_top)
	_side_strip.size = Vector2(view.x, maxf(view.y - strip_top, 0.0))


## Reduce la imagen a una rejilla de píxeles gordos (el efecto pixelado del juego) y recorta al contenido.
func _pixelate(texture: Texture2D, grid_height: int) -> Texture2D:
	var image: Image = texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	var used: Rect2i = image.get_used_rect()
	var region: Image = image.get_region(used)
	var grid_width: int = maxi(1, roundi(float(used.size.x) * float(grid_height) / float(used.size.y)))
	region.resize(grid_width, grid_height, Image.INTERPOLATE_LANCZOS)
	for y: int in grid_height:
		for x: int in grid_width:
			var color: Color = region.get_pixel(x, y)
			color.a = 1.0 if color.a > 0.5 else 0.0
			region.set_pixel(x, y, color)
	return ImageTexture.create_from_image(region)


func _pixelate_full(texture: Texture2D, grid: Vector2i) -> Texture2D:
	var image: Image = texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(grid.x, grid.y, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)


## Sprite con el pie centrado en `foot` y la altura indicada (en píxeles de pantalla). Recorta al contenido.
func _make_sprite(texture: Texture2D, foot: Vector2, height: float, cell: float = CELL) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if texture != null:
		var pixelated: Texture2D = _pixelate(texture, roundi(height / cell))
		rect.texture = pixelated
		rect.size = Vector2(pixelated.get_size()) * cell
	rect.position = foot - Vector2(rect.size.x * 0.5, rect.size.y)
	rect.position = rect.position.round()
	rect.pivot_offset = Vector2(rect.size.x * 0.5, rect.size.y)
	_world.add_child(rect)
	return rect


func _make_info_box(fighter: _Fighter, pos: Vector2, is_player: bool) -> Control:
	var size: Vector2 = Vector2(450.0, 140.0) if is_player else Vector2(440.0, 108.0)
	var box: _Plate = _Plate.new(size, is_player)
	box.position = pos
	var edge: float = 52.0 if is_player else 26.0
	var display_name: String = fighter.creature.get_display_name()
	var name_label: Label = _label(display_name, 42 if display_name.length() <= 12 else (34 if display_name.length() <= 16 else 30))
	name_label.add_theme_color_override(&"font_color", Color("3d424d"))
	name_label.position = Vector2(edge, 4.0 if display_name.length() <= 12 else 9.0)
	name_label.size = Vector2(size.x - edge - 100.0, 40.0)
	name_label.clip_text = true
	box.add_child(name_label)
	var level_label: Label = _label("%s%d" % [tr("BATTLE_UI_LEVEL"), fighter.creature.level], 36)
	level_label.add_theme_color_override(&"font_color", Color("3d424d"))
	level_label.position = Vector2(size.x - (96.0 if is_player else 132.0), 8.0)
	level_label.size = Vector2(76.0, 36.0)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(level_label)

	var row_y: float = 58.0
	var chip: PanelContainer = PanelContainer.new()
	var chip_style: StyleBoxFlat = _style(Color("f0a22e"), Color("5a3b12"), 2, 3)
	chip_style.set_corner_radius_all(0)
	chip.add_theme_stylebox_override(&"panel", chip_style)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.position = Vector2(edge, row_y)
	var chip_label: Label = _label(tr("BATTLE_UI_HP"), 22)
	chip_label.add_theme_color_override(&"font_color", Color("fff3d0"))
	chip_label.add_theme_color_override(&"font_outline_color", Color("5a3b12"))
	chip_label.add_theme_constant_override(&"outline_size", 5)
	chip.add_child(chip_label)
	box.add_child(chip)
	fighter.bar = _Bar.new()
	fighter.bar.size = Vector2(size.x - edge - 92.0, 20.0)
	fighter.bar.position = Vector2(edge + 52.0, row_y + 6.0)
	fighter.bar.value = 1.0
	box.add_child(fighter.bar)

	fighter.status = _label("", 26)
	fighter.status.add_theme_color_override(&"font_color", Color("b0392b"))
	fighter.status.position = Vector2(edge, 84.0 if not is_player else 88.0)
	box.add_child(fighter.status)
	fighter.numbers = _label("", 38)
	fighter.numbers.add_theme_color_override(&"font_color", Color("3d424d"))
	fighter.numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fighter.numbers.size = Vector2(190.0, 36.0)
	fighter.numbers.position = Vector2(size.x - 232.0, 82.0)
	fighter.numbers.visible = is_player
	box.add_child(fighter.numbers)
	if is_player:
		fighter.xp_bar = _Bar.new()
		fighter.xp_bar.size = Vector2(size.x - edge - 44.0, 10.0)
		fighter.xp_bar.position = Vector2(edge + 16.0, size.y - 22.0)
		fighter.xp_bar.fixed_color = Color("3f9be0")
		fighter.xp_bar.value = 0.35
		box.add_child(fighter.xp_bar)
	_content.add_child(box)
	_refresh_numbers(fighter)
	return box


func _build_panel() -> void:
	# Franja inferior de acero: cuadro de texto a la izquierda y botones de colores a la derecha.
	_panel = Control.new()
	_panel.position = Vector2(0.0, PANEL_TOP)
	_panel.size = Vector2(SCREEN.x, SCREEN.y - PANEL_TOP)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_panel)
	var strip: Panel = Panel.new()
	strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip_style: StyleBoxFlat = _style(STEEL, Color("aab2bf"), 0, 0)
	strip_style.border_width_top = 6
	strip_style.set_corner_radius_all(0)
	strip.add_theme_stylebox_override(&"panel", strip_style)
	_panel.add_child(strip)

	var text_frame: Panel = Panel.new()
	text_frame.position = Vector2(14.0, 14.0)
	text_frame.size = Vector2(784.0, SCREEN.y - PANEL_TOP - 24.0)
	text_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style: StyleBoxFlat = _style(Color("fbfbfa"), Color("858c98"), 6, 0)
	frame_style.set_corner_radius_all(0)
	frame_style.shadow_color = Color(0, 0, 0, 0.35)
	frame_style.shadow_size = 4
	frame_style.shadow_offset = Vector2(0.0, 3.0)
	text_frame.add_theme_stylebox_override(&"panel", frame_style)
	_panel.add_child(text_frame)

	_message = _label("", 38)
	_message.add_theme_color_override(&"font_color", Color("33363f"))
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.position = Vector2(24.0, 8.0)
	_message.size = Vector2(text_frame.size.x - 72.0, text_frame.size.y - 16.0)
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_frame.add_child(_message)

	_menu_holder = Control.new()
	_menu_holder.position = Vector2(814.0, 12.0)
	_menu_holder.size = Vector2(454.0, SCREEN.y - PANEL_TOP - 20.0)
	_menu_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_menu_holder.visible = false
	_panel.add_child(_menu_holder)

	_arrow = _label("▼", 34)
	_arrow.add_theme_color_override(&"font_color", Color("e0566a"))
	_arrow.position = Vector2(752.0, SCREEN.y - 66.0)
	_arrow.visible = false
	_content.add_child(_arrow)


func _label(text: String, size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return label


func _style(fill: Color, border: Color, border_width: int, margin: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(margin)
	return style


# ------------------------------------------------------------------ Flujo principal

func _run() -> void:
	await _versus_intro()
	_enemy_trainer.visible = true
	_player_trainer.visible = true
	_panel.position.y = SCREEN.y
	_side_strip.visible = true
	create_tween().tween_property(_panel, "position:y", PANEL_TOP, 0.5).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _stage_reveal()
	await _say(tr("BATTLE_UI_CHALLENGE").format({"trainer": enemy_trainer_name}), 1.0)

	# El matón saca su bocadillo.
	await _say(tr("BATTLE_UI_ENEMY_SENDS").format({"trainer": enemy_trainer_name, "creature": _enemy.creature.get_display_name()}), 0.4)
	await _trainer_exit(_enemy_trainer, 620.0)
	await _summon(_enemy)
	_enemy.box.visible = true
	_slide_box(_enemy.box, Vector2(-620.0, 0.0))
	await _wait(0.5)

	# Evan saca su calculadora.
	await _say(tr("BATTLE_UI_PLAYER_SENDS").format({"trainer": player_trainer_name, "creature": _player.creature.get_display_name()}), 0.4)
	await _trainer_exit(_player_trainer, -700.0)
	await _summon(_player)
	_player.box.visible = true
	_slide_box(_player.box, Vector2(640.0, 0.0))
	await _wait(0.4)

	var player_won: bool = await _battle_loop()
	await _wait(0.3)
	await _transition_out()
	_finished = true
	battle_finished.emit(player_won)
	queue_free()


func _battle_loop() -> bool:
	while true:
		var enemy_move: int = _pick_enemy_move()
		if foresight:
			# Evan ya ha vivido este combate: sabe lo que viene.
			await _say(tr("BATTLE_UI_FORESIGHT").format({"creature": _enemy.creature.get_display_name(), "move": _enemy.creature.moves[enemy_move].get_display_name()}), 0.9)
		var choice: Array = await _ask_action()
		var kind: StringName = choice[0]
		var index: int = choice[1]
		if kind == MOVE_ACTION:
			if _player.creature.speed >= _enemy.creature.speed:
				if await _use_move(_player, _enemy, index):
					return await _end(true)
				if await _use_move(_enemy, _player, enemy_move):
					return await _end(false)
			else:
				if await _use_move(_enemy, _player, enemy_move):
					return await _end(false)
				if await _use_move(_player, _enemy, index):
					return await _end(true)
		else:
			if not await _use_other(kind):
				continue
			if await _use_move(_enemy, _player, enemy_move):
				return await _end(false)
	return false


func _end(player_won: bool) -> bool:
	if player_won:
		await _say(tr("BATTLE_UI_WIN").format({"trainer": enemy_trainer_name}), 0.9)
		await _enemy_defeat_reaction()
		await _gain_xp()
	else:
		await _say(tr("BATTLE_UI_LOSE").format({"creature": _player.creature.get_display_name()}), 1.2)
	return player_won


## Ataque de `attacker` a `defender`. Devuelve true si el defensor cae.
func _use_move(attacker: _Fighter, defender: _Fighter, index: int) -> bool:
	var move: BattleMove = attacker.creature.moves[index]
	attacker.pp[index] = maxi(attacker.pp[index] - 1, 0)
	await _say(tr("BATTLE_UI_USES").format({"creature": attacker.creature.get_display_name(), "move": move.get_display_name()}), 0.35)
	if foresight and attacker == _enemy and _rng.randf() < FORESIGHT_DODGE_CHANCE:
		await _lunge(attacker)
		_popup(tr("BATTLE_UI_DODGE_TAG"), _center(defender) + Vector2(0.0, -60.0), Color("9fe3ff"), 52)
		await _say(tr("BATTLE_UI_FORESIGHT_DODGE").format({"creature": defender.creature.get_display_name()}), 0.8)
		return false
	await _lunge(attacker)
	if _rng.randi_range(1, 100) > move.accuracy:
		_popup(tr("BATTLE_UI_EFFECT_MISS"), _center(defender) + Vector2(0.0, -60.0), Color("f3e6c4"), 52)
		await _say(tr("BATTLE_UI_MISS"), 0.7)
		return false
	await _play_fx(move, attacker, defender)
	if move.power > 0:
		var critical: bool = _rng.randf() < 0.0625
		var damage: int = _damage(attacker, defender, move, critical)
		AudioManager.play_sfx(hit_sfx)
		_popup("-%d" % damage, _center(defender) + Vector2(0.0, -50.0), Color("ffd35a") if critical else Color("ff6a4a"), 84 if critical else 64)
		if critical:
			_popup(tr("BATTLE_UI_CRIT_TAG"), _center(defender) + Vector2(0.0, -130.0), Color("ffd35a"), 44)
			_shake = 16.0
			_flash_screen(Color(1, 0.95, 0.7, 0.8), 0.25)
		else:
			_shake = 9.0
		await _hit(defender)
		await _change_hp(defender, -damage)
		if critical:
			await _say(tr("BATTLE_UI_CRIT"), 0.6)
	if move.effect != BattleMove.Effect.NONE and _rng.randi_range(1, 100) <= move.effect_chance:
		await _apply_effect(attacker, defender, move)
	if unwinnable and defender == _enemy and defender.hp <= int(ceilf(defender.creature.max_hp * UNWINNABLE_HEAL_BELOW)):
		await _bully_refill()
		return false
	if defender.hp <= 0:
		await _faint(defender)
		return true
	return false


## Trampa del matón: cuando está a punto de caer se recupera entero.
func _bully_refill() -> void:
	await _say(tr("BATTLE_UI_BULLY_REFILL").format({"trainer": enemy_trainer_name, "creature": _enemy.creature.get_display_name()}), 0.4)
	await _heal_fx(_enemy)
	var healed: int = _enemy.creature.max_hp - _enemy.hp
	_popup("+%d" % healed, _center(_enemy) + Vector2(0.0, -50.0), Color("7fe08a"), 64)
	await _change_hp(_enemy, healed)
	await _say(tr("BATTLE_UI_BULLY_REFILL_2"), 0.9)


func _damage(attacker: _Fighter, defender: _Fighter, move: BattleMove, critical: bool) -> int:
	var atk: float = attacker.creature.attack * _stage_factor(attacker.attack_stage)
	var def: float = defender.creature.defense * _stage_factor(defender.defense_stage)
	var base: float = (float(2 * attacker.creature.level) / 5.0 + 2.0) * move.power * atk / def / 50.0 + 2.0
	base *= _rng.randf_range(0.85, 1.0) * (1.5 if critical else 1.0)
	return maxi(int(round(base)), 1)


func _stage_factor(stage: int) -> float:
	return (2.0 + stage) / 2.0 if stage >= 0 else 2.0 / (2.0 - stage)


func _apply_effect(attacker: _Fighter, defender: _Fighter, move: BattleMove) -> void:
	var target: _Fighter = defender
	var key: String = ""
	var arrow: String = "▼"
	match move.effect:
		BattleMove.Effect.LOWER_ATTACK:
			if target.attack_stage <= -MAX_STAGE:
				return
			target.attack_stage -= 1
			key = "BATTLE_UI_ATK_DOWN"
		BattleMove.Effect.LOWER_DEFENSE:
			if target.defense_stage <= -MAX_STAGE:
				return
			target.defense_stage -= 1
			key = "BATTLE_UI_DEF_DOWN"
		BattleMove.Effect.RAISE_ATTACK:
			target = attacker
			if target.attack_stage >= MAX_STAGE:
				return
			target.attack_stage += 1
			key = "BATTLE_UI_ATK_UP"
			arrow = "▲"
	_refresh_status(target)
	_stat_arrows(target, arrow)
	await _say(tr(key).format({"creature": target.creature.get_display_name()}), 0.7)


## Mochila, apoyo o huida. Devuelve true si gasta el turno.
func _use_other(kind: StringName) -> bool:
	match kind:
		BAG_ACTION:
			if _coffee_left <= 0:
				await _say(tr("BATTLE_UI_ITEM_EMPTY"), 0.8)
				return false
			if _player.hp >= _player.creature.max_hp:
				await _say(tr("BATTLE_UI_ITEM_FULL").format({"creature": _player.creature.get_display_name()}), 0.8)
				return false
			_coffee_left -= 1
			var healed: int = mini(COFFEE_HEAL, _player.creature.max_hp - _player.hp)
			await _say(tr("BATTLE_UI_ITEM_USE").format({"trainer": player_trainer_name, "creature": _player.creature.get_display_name(), "hp": healed}), 0.3)
			await _heal_fx(_player)
			_popup("+%d" % healed, _center(_player) + Vector2(0.0, -50.0), Color("7fe08a"), 64)
			await _change_hp(_player, healed)
			return true
		SUPPORT_ACTION:
			if _support_left <= 0:
				await _say(tr("BATTLE_UI_SUPPORT_EMPTY").format({"support": support_name}), 0.8)
				return false
			if _player.attack_stage >= MAX_STAGE:
				await _say(tr("BATTLE_UI_SUPPORT_MAX"), 0.8)
				return false
			_support_left -= 1
			await _say(tr("BATTLE_UI_SUPPORT_USE").format({"support": support_name}), 0.3)
			await _support_cameo()
			_player.attack_stage += 1
			_refresh_status(_player)
			_stat_arrows(_player, "▲")
			await _say(tr("BATTLE_UI_ATK_UP").format({"creature": _player.creature.get_display_name()}), 0.7)
			return true
		RUN_ACTION:
			_shake = 7.0
			await _say(tr("BATTLE_UI_RUN_FAIL"), 0.9)
			return false
	return false


func _pick_enemy_move() -> int:
	var usable: Array[int] = []
	for i: int in _enemy.creature.moves.size():
		if _enemy.pp[i] > 0:
			usable.append(i)
	if usable.is_empty():
		return 0
	# Prefiere pegar fuerte, pero no siempre (para que no sea predecible).
	if _rng.randf() < 0.55:
		var best: int = usable[0]
		for i: int in usable:
			if _enemy.creature.moves[i].power > _enemy.creature.moves[best].power:
				best = i
		return best
	return usable[_rng.randi_range(0, usable.size() - 1)]


# ------------------------------------------------------------------ Menús

func _ask_action() -> Array:
	while true:
		_message.add_theme_font_size_override(&"font_size", 38)
		_set_message(tr("BATTLE_UI_ASK").format({"creature": _player.creature.get_display_name()}))
		var main: StringName = await _choose([
			[tr("BATTLE_UI_FIGHT"), FIGHT_KEY], [tr("BATTLE_UI_BAG"), BAG_ACTION],
			[tr("BATTLE_UI_SUPPORT"), SUPPORT_ACTION], [tr("BATTLE_UI_RUN"), RUN_ACTION],
		], 2, false, true)
		if main != FIGHT_KEY:
			return [main, 0]
		var entries: Array = []
		for i: int in _player.creature.moves.size():
			var move: BattleMove = _player.creature.moves[i]
			var tint: Color = move.tag_color if move.tag_color.a > 0.0 else COMMAND_COLORS[FIGHT_KEY]
			entries.append([move.get_display_name(), StringName(str(i)), tint])
		entries.append([tr("BATTLE_UI_BACK"), BACK_ACTION, COMMAND_COLORS[BACK_ACTION]])
		var picked: StringName = await _choose(entries, 2, true)
		if picked == BACK_ACTION:
			continue
		var index: int = int(String(picked))
		if _player.pp[index] <= 0:
			await _say(tr("BATTLE_UI_NO_PP"), 0.7)
			continue
		return [MOVE_ACTION, index]
	return [BACK_ACTION, 0]


## Muestra botones [texto, id, color opcional, pp opcional] en cuadrícula y espera la elección.
## Con `describe`, enseña la descripción del ataque marcado en el cuadro de texto.
func _choose(entries: Array, columns: int, describe: bool = false, colored: bool = false) -> StringName:
	for child: Node in _menu_holder.get_children():
		child.queue_free()
	var grid: GridContainer = GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 8)
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_holder.add_child(grid)
	_menu_holder.visible = true
	_menu_holder.modulate.a = 0.0
	_wants_input = false
	var buttons: Array[Button] = []
	for entry: Array in entries:
		var id: StringName = entry[1]
		var accent: Color = Color("7b8594")
		if entry.size() > 2:
			accent = entry[2]
		elif colored:
			accent = COMMAND_COLORS.get(id, accent)
		var button: Button = _menu_button(entry[0], accent)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_choice.bind(id))
		button.focus_entered.connect(_on_button_focus.bind(button, describe, buttons.size()))
		button.mouse_entered.connect(button.grab_focus)
		grid.add_child(button)
		buttons.append(button)
	buttons[0].grab_focus.call_deferred()
	# Los botones entran con un pequeño rebote escalonado.
	create_tween().tween_property(_menu_holder, "modulate:a", 1.0, 0.12)
	for i: int in buttons.size():
		var button: Button = buttons[i]
		button.scale = Vector2(0.6, 0.6)
		create_tween().tween_property(button, "scale", Vector2.ONE, 0.22).set_delay(0.04 * i) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var result: StringName = await _choice_made
	_menu_holder.visible = false
	return result


func _on_choice(id: StringName) -> void:
	AudioManager.play_sfx(menu_sfx)
	_choice_made.emit(id)


func _on_button_focus(button: Button, describe: bool, index: int) -> void:
	for sibling: Node in button.get_parent().get_children():
		var other: Button = sibling as Button
		if other != null:
			var target: Vector2 = Vector2(1.05, 1.05) if other == button else Vector2.ONE
			create_tween().tween_property(other, "scale", target, 0.1)
			other.z_index = 1 if other == button else 0
	if not describe:
		return
	if index < _player.creature.moves.size():
		var move: BattleMove = _player.creature.moves[index]
		var tag: String = tr(move.tag_key) if not move.tag_key.is_empty() else ""
		_message.visible_characters = -1
		_message.add_theme_font_size_override(&"font_size", 27)
		_message.text = "[%s] %s · PP %d/%d\n%s %d · %s %d%%\n%s" % [tag, move.get_display_name(), _player.pp[index], move.pp, tr("BATTLE_UI_POWER"), move.power,
				tr("BATTLE_UI_ACCURACY"), move.accuracy, tr(move.description_key)]
	else:
		_message.text = ""


## Botón en forma de píldora con brillo, borde oscuro y texto blanco con contorno (como el de referencia).
func _menu_button(text: String, accent: Color) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.clip_text = true
	button.add_theme_font_size_override(&"font_size", (40 if text.length() <= 8 else (34 if text.length() <= 11 else 28)))
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color"]:
		button.add_theme_color_override(color_name, Color("fffaf0"))
	button.add_theme_color_override(&"font_outline_color", accent.darkened(0.6))
	button.add_theme_constant_override(&"outline_size", 7)
	var normal: StyleBoxFlat = _pill_style(accent, accent.darkened(0.5))
	var focus: StyleBoxFlat = _pill_style(accent.lightened(0.12), Color("ffffff"))
	focus.shadow_color = Color(accent, 0.7)
	focus.shadow_size = 8
	button.add_theme_stylebox_override(&"normal", normal)
	button.add_theme_stylebox_override(&"hover", focus)
	button.add_theme_stylebox_override(&"focus", focus)
	button.add_theme_stylebox_override(&"pressed", _pill_style(accent.darkened(0.2), accent.darkened(0.6)))
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.resized.connect(func() -> void: button.pivot_offset = button.size * 0.5)
	var gloss: ColorRect = ColorRect.new()
	gloss.color = Color(1, 1, 1, 0.22)
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gloss.set_anchors_preset(Control.PRESET_TOP_WIDE)
	gloss.anchor_bottom = 0.0
	gloss.offset_left = 14.0
	gloss.offset_right = -14.0
	gloss.offset_top = 5.0
	gloss.offset_bottom = 17.0
	button.add_child(gloss)
	return button


func _pill_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = _style(fill, border, 4, 6)
	style.set_corner_radius_all(0)
	style.border_width_bottom = 8
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0.0, 3.0)
	style.content_margin_bottom = 12.0
	return style


# ------------------------------------------------------------------ Texto

## Escribe el mensaje letra a letra y espera `hold` segundos (o una pulsación).
func _say(text: String, hold: float = 0.9) -> void:
	_menu_holder.visible = false
	_set_message(text)
	var typing: float = clampf(text.length() * 0.016, 0.1, 1.3)
	var tween: Tween = create_tween()
	_message.visible_ratio = 0.0
	tween.tween_property(_message, "visible_ratio", 1.0, typing)
	_skip = false
	_wants_input = true
	while tween.is_running() and not _skip:
		await get_tree().process_frame
	tween.kill()
	_message.visible_ratio = 1.0
	_skip = false
	var left: float = hold
	while left > 0.0 and not _skip:
		await get_tree().process_frame
		left -= get_process_delta_time()
	_wants_input = false


func _set_message(text: String) -> void:
	_message.add_theme_font_size_override(&"font_size", 38)
	_message.visible_characters = -1
	_message.text = text


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


# ------------------------------------------------------------------ Entrada y salida

## Cartel de «VS»: arriba el matón sobre naranja, abajo Evan sobre azul, separados por un tajo diagonal.
func _versus_intro() -> void:
	_stage.visible = false
	_backdrop.visible = false
	var overlay: Control = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.size = SCREEN
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(overlay)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.position = Vector2(-1600.0, -900.0)
	backdrop.size = Vector2(4500.0, 2500.0)
	backdrop.color = Color("1b1420")
	overlay.add_child(backdrop)

	var top_points: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(SCREEN.x, 0), Vector2(SCREEN.x, 330), Vector2(0, 430)])
	var bottom_points: PackedVector2Array = PackedVector2Array([Vector2(0, 430), Vector2(SCREEN.x, 330), Vector2(SCREEN.x, SCREEN.y), Vector2(0, SCREEN.y)])
	var orange: _VsSlab = _VsSlab.new(top_points, Color("d9672a"), Color("b9501f"), Color("f4a050"))
	var blue: _VsSlab = _VsSlab.new(bottom_points, Color("3567a8"), Color("2a5390"), Color("6fa4de"))
	var rival_bust: TextureRect = _bust(RIVAL_BUST)
	var rival_home: Vector2 = Vector2(SCREEN.x - rival_bust.size.x - 100.0, 6.0)
	var evan_bust: TextureRect = _bust(EVAN_BUST)
	var evan_home: Vector2 = Vector2(100.0, 338.0)
	var rival_glow: _VsGlow = _VsGlow.new(Color("ffd9a0"), 620.0)
	rival_glow.position = rival_home + Vector2(rival_bust.size.x * 0.5 - 310.0, 40.0)
	var evan_glow: _VsGlow = _VsGlow.new(Color("bfe0ff"), 620.0)
	evan_glow.position = evan_home + Vector2(evan_bust.size.x * 0.5 - 310.0, 20.0)
	for glow: _VsGlow in [rival_glow, evan_glow]:
		glow.modulate.a = 0.0
	# Nombres gigantes y tenues al fondo de cada franja.
	var rival_mark: Label = _title_label(enemy_trainer_name.to_upper(), 230)
	rival_mark.position = Vector2(30.0, 20.0)
	var evan_mark: Label = _title_label(player_trainer_name.to_upper(), 230)
	evan_mark.position = Vector2(SCREEN.x - 700.0, 470.0)
	for mark: Label in [rival_mark, evan_mark]:
		mark.add_theme_color_override(&"font_color", Color(1, 1, 1, 0.12))
		mark.add_theme_constant_override(&"outline_size", 0)
		mark.modulate.a = 0.0

	overlay.add_child(orange)
	overlay.add_child(blue)
	overlay.add_child(rival_mark)
	overlay.add_child(evan_mark)
	overlay.add_child(rival_glow)
	overlay.add_child(evan_glow)
	overlay.add_child(rival_bust)
	overlay.add_child(evan_bust)
	for bust: TextureRect in [rival_bust, evan_bust]:
		var drop: TextureRect = _bust(bust.texture)
		drop.show_behind_parent = true
		drop.modulate = Color(0.05, 0.02, 0.08, 0.45)
		drop.position = Vector2(-12.0, 10.0)
		bust.add_child(drop)
	orange.position = Vector2(SCREEN.x, 0.0)
	blue.position = Vector2(-SCREEN.x, 0.0)
	rival_bust.position = rival_home + Vector2(SCREEN.x, 0.0)
	evan_bust.position = evan_home + Vector2(-SCREEN.x, 0.0)

	var rival_tag: _VsTag = _VsTag.new(Vector2(500.0, 160.0), enemy_trainer_name.to_upper(), tr("BATTLE_UI_VS_TAG_ENEMY"), Color("d9672a"), false)
	rival_tag.position = Vector2(54.0, 112.0)
	var evan_tag: _VsTag = _VsTag.new(Vector2(500.0, 160.0), player_trainer_name.to_upper(), tr("BATTLE_UI_VS_TAG_PLAYER"), Color("3567a8"), true)
	evan_tag.position = Vector2(SCREEN.x - 54.0 - 500.0, 470.0)
	var burst: _VsMark = _VsMark.new(tr("BATTLE_UI_VS"), 4.0)
	burst.position = SCREEN * 0.5 - burst.size * 0.5
	burst.pivot_offset = burst.size * 0.5
	burst.scale = Vector2(0.01, 0.01)
	overlay.add_child(rival_tag)
	overlay.add_child(evan_tag)
	overlay.add_child(burst)
	rival_tag.position.x -= 700.0
	evan_tag.position.x += 700.0
	var rival_tag_home: float = rival_tag.position.x + 700.0
	var evan_tag_home: float = evan_tag.position.x - 700.0

	# Chispas que suben despacio por toda la pantalla.
	var spark_tween: Tween = overlay.create_tween().set_parallel(true)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 22:
		var spark: ColorRect = ColorRect.new()
		var side: float = 6.0 if i % 3 != 0 else 10.0
		spark.size = Vector2(side, side)
		spark.color = Color("fff1c8")
		spark.modulate.a = 0.0
		spark.position = Vector2(rng.randf_range(20.0, SCREEN.x - 20.0), rng.randf_range(300.0, SCREEN.y))
		overlay.add_child(spark)
		var delay: float = rng.randf_range(0.0, 1.6)
		var rise: float = rng.randf_range(160.0, 320.0)
		var life: float = rng.randf_range(1.4, 2.4)
		spark_tween.tween_property(spark, "modulate:a", 0.8, 0.25).set_delay(delay)
		spark_tween.tween_property(spark, "position:y", spark.position.y - rise, life).set_delay(delay)
		spark_tween.tween_property(spark, "modulate:a", 0.0, 0.4).set_delay(delay + life - 0.4)
	# Bandas de cine arriba y abajo.
	for bar_y: float in [0.0, SCREEN.y - 26.0]:
		var bar: ColorRect = ColorRect.new()
		bar.color = Color("120d17")
		bar.position = Vector2(0.0, bar_y)
		bar.size = Vector2(SCREEN.x, 26.0)
		overlay.add_child(bar)
		var edge: ColorRect = ColorRect.new()
		edge.color = Color("f6ead0")
		edge.size = Vector2(SCREEN.x, 4.0)
		edge.position = Vector2(0.0, 22.0 if bar_y == 0.0 else 0.0)
		bar.add_child(edge)

	var strobe: Tween = create_tween()
	for i: int in 2:
		strobe.tween_property(_flash, "color:a", 0.85, 0.06)
		strobe.tween_property(_flash, "color:a", 0.0, 0.09)
	await strobe.finished
	if vs_swoosh_sfx != null:
		AudioManager.play_sfx(vs_swoosh_sfx, -5.0, 1.0, 0.03)
	var slide: Tween = create_tween().set_parallel(true)
	slide.tween_property(orange, "position:x", 0.0, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_property(blue, "position:x", 0.0, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_property(rival_bust, "position", rival_home, 0.55).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slide.tween_property(evan_bust, "position", evan_home, 0.55).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for node: Control in [rival_glow, evan_glow, rival_mark, evan_mark]:
		slide.tween_property(node, "modulate:a", 1.0, 0.5).set_delay(0.2)
	slide.tween_property(rival_tag, "position:x", rival_tag_home, 0.45).set_delay(0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slide.tween_property(evan_tag, "position:x", evan_tag_home, 0.45).set_delay(0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await slide.finished
	var reveal: Tween = create_tween()
	reveal.tween_property(burst, "scale", Vector2(1.2, 1.2), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal.tween_property(burst, "scale", Vector2.ONE, 0.12)
	await reveal.finished
	if vs_impact_sfx != null:
		AudioManager.play_sfx(vs_impact_sfx, -3.0, 1.25)
	_shake = 12.0
	_flash_screen(Color(1, 1, 1, 0.6), 0.2)
	# Los dos se acercan despacio y el «VS» late mientras dura el cartel.
	var hold: Tween = create_tween().set_parallel(true)
	hold.tween_property(rival_bust, "position:x", rival_home.x - 22.0, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	hold.tween_property(evan_bust, "position:x", evan_home.x + 22.0, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _wait(3.0)
	# Sale: el cartel se va y aparece el pasillo.
	_stage.visible = true
	_backdrop.visible = true
	_flash_screen(Color(1, 1, 1, 0.9), 0.3)
	var out: Tween = create_tween()
	out.tween_property(overlay, "modulate:a", 0.0, 0.3)
	await out.finished
	overlay.queue_free()


func _title_label(text: String, size: int) -> Label:
	var label: Label = _label(text, size)
	label.add_theme_color_override(&"font_color", CREAM)
	label.add_theme_color_override(&"font_outline_color", INK)
	label.add_theme_constant_override(&"outline_size", 14)
	return label


## Retrato grande (ya recortado y en píxeles) para el cartel de VS.
func _bust(texture: Texture2D) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.size = Vector2(texture.get_size())
	return rect


## El pasillo aparece con un zum hacia atrás y los dos rivales entran de lados opuestos.
func _stage_reveal() -> void:
	_world.pivot_offset = SCREEN * 0.5
	_world.scale = Vector2(1.12, 1.12)
	create_tween().tween_property(_world, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var enemy_home: float = _enemy_trainer.position.x
	var player_home: float = _player_trainer.position.x
	_enemy_trainer.position.x += 600.0
	_player_trainer.position.x -= 600.0
	var slide: Tween = create_tween().set_parallel(true)
	slide.tween_property(_enemy_trainer, "position:x", enemy_home, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	slide.tween_property(_player_trainer, "position:x", player_home, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await slide.finished


func _trainer_exit(trainer: Control, distance: float) -> void:
	AudioManager.play_sfx(summon_sfx)
	var tween: Tween = create_tween()
	tween.tween_property(trainer, "position:x", trainer.position.x + distance, 0.5) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tween.finished
	trainer.visible = false


func _transition_out() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_flash, "color", Color(0, 0, 0, 1), 0.5)
	await tween.finished


func _flash_screen(color: Color, time: float) -> void:
	_flash.color = color
	create_tween().tween_property(_flash, "color:a", 0.0, time)


func _slide_box(box: Control, offset: Vector2) -> void:
	var target: Vector2 = box.position
	box.position = target + offset
	create_tween().tween_property(box, "position", target, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Aparece con un «pop»: nace pequeño y rebota hasta su tamaño; luego respira.
func _summon(fighter: _Fighter) -> void:
	fighter.home = fighter.sprite.position
	fighter.sprite.visible = true
	fighter.sprite.scale = Vector2(0.05, 0.05)
	fighter.sprite.modulate = Color(2.4, 2.4, 2.4, 1)
	_burst(_center(fighter), 14, Color("fff1c8"), 150.0)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(fighter.sprite, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(fighter.sprite, "modulate", Color.WHITE, 0.5)
	await tween.finished
	_breathe(fighter)
	await _wait(0.2)


## Reposo con vida: respira rápido, como los personajes quietos pero más deprisa (sin saltar).
func _breathe(fighter: _Fighter) -> void:
	_stop_idle(fighter)
	var sprite: TextureRect = fighter.sprite
	var fast: float = 0.22 if fighter == _enemy else 0.34
	var tween: Tween = create_tween().set_loops()
	fighter.idle = tween
	tween.tween_property(sprite, "scale", Vector2(1.03, 0.96), fast).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", Vector2(0.985, 1.025), fast).set_trans(Tween.TRANS_SINE)


## Para el reposo y devuelve al luchador a su sitio.
func _stop_idle(fighter: _Fighter) -> void:
	if fighter.idle != null:
		fighter.idle.kill()
		fighter.idle = null
	fighter.sprite.position = fighter.home
	fighter.sprite.scale = Vector2.ONE
	fighter.sprite.rotation = 0.0


func _stop_breathing(fighter: _Fighter) -> void:
	_stop_idle(fighter)


func _center(fighter: _Fighter) -> Vector2:
	return fighter.sprite.position + fighter.sprite.size * 0.5


func _lunge(attacker: _Fighter) -> void:
	_stop_idle(attacker)
	var direction: float = 1.0 if attacker == _player else -1.0
	var home: Vector2 = attacker.home
	var tween: Tween = create_tween()
	tween.tween_property(attacker.sprite, "position", home + Vector2(-22.0 * direction, 10.0), 0.12) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(attacker.sprite, "scale", Vector2(0.92, 1.08), 0.12)
	tween.tween_property(attacker.sprite, "position", home + Vector2(70.0 * direction, -30.0), 0.1) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(attacker.sprite, "scale", Vector2(1.12, 0.92), 0.1)
	tween.tween_property(attacker.sprite, "position", home, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(attacker.sprite, "scale", Vector2.ONE, 0.22)
	await tween.finished
	_breathe(attacker)


func _hit(defender: _Fighter) -> void:
	_stop_idle(defender)
	var home: Vector2 = defender.home
	var tween: Tween = create_tween()
	for i: int in 4:
		tween.tween_property(defender.sprite, "modulate", Color(3, 1.2, 1.2, 0.3), 0.045)
		tween.parallel().tween_property(defender.sprite, "position:x", home.x + (12.0 if i % 2 == 0 else -12.0), 0.045)
		tween.tween_property(defender.sprite, "modulate", Color.WHITE, 0.045)
	tween.tween_property(defender.sprite, "position", home, 0.04)
	await tween.finished
	if defender.hp > 0:
		_breathe(defender)


func _faint(fighter: _Fighter) -> void:
	AudioManager.play_sfx(faint_sfx)
	_stop_breathing(fighter)
	_burst(_center(fighter), 22, Color("d8c394"), 220.0)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(fighter.sprite, "position:y", fighter.sprite.position.y + 90.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(fighter.sprite, "scale", Vector2(1.1, 0.1), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(fighter.sprite, "modulate:a", 0.0, 0.7)
	tween.tween_property(fighter.box, "modulate:a", 0.0, 0.5)
	await tween.finished
	fighter.box.visible = false
	var key: String = "BATTLE_UI_FAINT_PLAYER" if fighter == _player else "BATTLE_UI_FAINT_ENEMY"
	await _say(tr(key).format({"creature": fighter.creature.get_display_name()}), 0.9)


## Brock, derrotado, vuelve a entrar al plano abatido.
func _enemy_defeat_reaction() -> void:
	var home: float = ENEMY_FOOT.x - _enemy_trainer.size.x * 0.5
	_enemy_trainer.visible = true
	_enemy_trainer.modulate = Color(1, 1, 1, 0)
	_enemy_trainer.position.x = home + 300.0
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_enemy_trainer, "modulate:a", 1.0, 0.3)
	tween.tween_property(_enemy_trainer, "position:x", home, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tween.finished
	var shake: Tween = create_tween()
	for i: int in 5:
		shake.tween_property(_enemy_trainer, "position:x", home + (8.0 if i % 2 == 0 else -8.0), 0.05)
	await shake.finished
	await _wait(0.3)


func _gain_xp() -> void:
	if _player.xp_bar == null:
		return
	await _say(tr("BATTLE_UI_XP").format({"creature": _player.creature.get_display_name(), "xp": XP_REWARD}), 0.3)
	var tween: Tween = create_tween()
	tween.tween_property(_player.xp_bar, "value", 0.82, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tween.finished
	await _wait(0.5)


func _change_hp(fighter: _Fighter, delta: int) -> void:
	# Red de seguridad del combate imposible: nunca llega a 0 antes de curarse.
	var floor_hp: int = 1 if (unwinnable and fighter == _enemy) else 0
	fighter.hp = clampi(fighter.hp + delta, floor_hp, fighter.creature.max_hp)
	var box_home: Vector2 = fighter.box.position
	if delta < 0:
		var jolt: Tween = create_tween()
		for i: int in 3:
			jolt.tween_property(fighter.box, "position:x", box_home.x + (6.0 if i % 2 == 0 else -6.0), 0.04)
		jolt.tween_property(fighter.box, "position", box_home, 0.04)
	var tween: Tween = create_tween()
	tween.tween_property(fighter.bar, "value", float(fighter.hp) / float(fighter.creature.max_hp), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var start: int = fighter.shown_hp
	tween.parallel().tween_method(func(v: float) -> void:
		fighter.shown_hp = roundi(v)
		_refresh_numbers(fighter), float(start), float(fighter.hp), 0.7)
	await tween.finished
	await _wait(0.2)


func _refresh_numbers(fighter: _Fighter) -> void:
	if fighter.numbers != null:
		fighter.numbers.text = "%d/%d" % [fighter.shown_hp, fighter.creature.max_hp]


func _refresh_status(fighter: _Fighter) -> void:
	var parts: PackedStringArray = PackedStringArray()
	if fighter.attack_stage != 0:
		parts.append("%s %s%d" % [tr("BATTLE_UI_STAT_ATK"), "+" if fighter.attack_stage > 0 else "", fighter.attack_stage])
	if fighter.defense_stage != 0:
		parts.append("%s %s%d" % [tr("BATTLE_UI_STAT_DEF"), "+" if fighter.defense_stage > 0 else "", fighter.defense_stage])
	fighter.status.text = "  ".join(parts)


# ------------------------------------------------------------------ Efectos de ataque

## Texto flotante que sube y se desvanece (daño, curación, fallo...).
func _popup(text: String, pos: Vector2, color: Color, size: int) -> void:
	var label: Label = _label(text, size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", INK)
	label.add_theme_constant_override(&"outline_size", 10)
	label.position = pos - Vector2(size * 0.8, size * 0.5)
	label.pivot_offset = Vector2(size * 0.8, size * 0.5)
	label.scale = Vector2(0.4, 0.4)
	_fx_layer.add_child(label)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:y", label.position.y - 70.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.7)
	tween.chain().tween_callback(label.queue_free)


## Chispas cuadradas (píxeles gordos) que salen disparadas desde un punto.
func _burst(pos: Vector2, count: int, color: Color, spread: float) -> void:
	for i: int in count:
		var spark: ColorRect = ColorRect.new()
		var side: float = PX if i % 3 != 0 else PX * 2.0
		spark.size = Vector2(side, side)
		spark.color = color.lerp(Color.WHITE, 0.35 if i % 2 == 0 else 0.0)
		spark.position = _snap(pos - spark.size * 0.5)
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx_layer.add_child(spark)
		var angle: float = _rng.randf() * TAU
		var distance: float = _rng.randf_range(spread * 0.4, spread)
		var tween: Tween = _fly(spark, pos + Vector2(cos(angle), sin(angle)) * distance, 0.5, Tween.EASE_OUT)
		tween.tween_callback(spark.queue_free)


func _snap(point: Vector2) -> Vector2:
	return (point / PX).round() * PX


## Mueve un nodo a saltos de píxel (sin suavizar), como el resto del juego.
func _fly(node: Control, to: Vector2, time: float, ease_type: Tween.EaseType = Tween.EASE_IN_OUT) -> Tween:
	var from: Vector2 = node.position
	var tween: Tween = create_tween()
	tween.bind_node(node)
	tween.tween_method(func(t: float) -> void:
		node.position = _snap(from.lerp(to, t)), 0.0, 1.0, time).set_trans(Tween.TRANS_QUAD).set_ease(ease_type)
	return tween


## Figura de píxeles a partir de filas de texto («#» = píxel).
func _shape(rows: Array, cell: float, color: Color, outline: bool = true) -> Control:
	var holder: Control = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var width: int = 0
	for row: String in rows:
		width = maxi(width, row.length())
	holder.size = Vector2(width, rows.size()) * cell
	holder.pivot_offset = holder.size * 0.5
	if outline:
		for offset: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			_add_cells(holder, rows, cell, Color("1d2330"), offset * cell)
	_add_cells(holder, rows, cell, color, Vector2.ZERO)
	return holder


func _add_cells(holder: Control, rows: Array, cell: float, color: Color, offset: Vector2) -> void:
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] == "#":
				var block: ColorRect = ColorRect.new()
				block.color = color
				block.size = Vector2(cell, cell)
				block.position = Vector2(x, y) * cell + offset
				block.mouse_filter = Control.MOUSE_FILTER_IGNORE
				holder.add_child(block)


func _pixel_text(text: String, cell: float, color: Color) -> Control:
	var rows: Array = ["", "", "", "", ""]
	for character: String in text:
		var glyph: Array = PIXEL_GLYPHS.get(character, PIXEL_GLYPHS["+"])
		for y: int in 5:
			rows[y] += String(glyph[y]) + "."
	return _shape(rows, cell, color)


## Flechas de cambio de estadística sobre la criatura (flechas de píxeles).
func _stat_arrows(fighter: _Fighter, arrow: String) -> void:
	var up: bool = arrow == "▲"
	var rows: Array = ["...#...", "..###..", ".#####.", "#######", "..###..", "..###.."] if up \
			else ["..###..", "..###..", "#######", ".#####.", "..###..", "...#..."]
	for i: int in 4:
		var node: Control = _shape(rows, PX, Color("7fe08a") if up else Color("ff7a5a"))
		node.position = _snap(_center(fighter) + Vector2(-70.0 + i * 46.0, 30.0 if up else -60.0))
		node.modulate.a = 0.0
		_fx_layer.add_child(node)
		var tween: Tween = create_tween()
		tween.bind_node(node)
		tween.tween_interval(i * 0.08)
		tween.tween_property(node, "modulate:a", 1.0, 0.05)
		tween.tween_callback(func() -> void:
			if is_instance_valid(node):
				_fly(node, node.position + Vector2(0.0, -70.0 if up else 70.0), 0.6, Tween.EASE_OUT))
		tween.tween_interval(0.5)
		tween.tween_property(node, "modulate:a", 0.0, 0.15)
		tween.tween_callback(node.queue_free)


## Animación propia del ataque.
func _play_fx(move: BattleMove, attacker: _Fighter, defender: _Fighter) -> void:
	var from: Vector2 = _center(attacker)
	var to: Vector2 = _center(defender)
	match move.fx:
		BattleMove.Fx.SQRT:
			await _fx_projectile(SQRT_ROWS, from, to, Color("bfe3ff"), 0.55)
		BattleMove.Fx.DIGITS:
			await _fx_digits(to)
		BattleMove.Fx.ERROR:
			await _fx_error(defender)
		BattleMove.Fx.CRUMBS:
			await _fx_crumbs(to)
		BattleMove.Fx.BITE:
			await _fx_bite(to)
		BattleMove.Fx.SAUCE:
			await _fx_sauce(from, to)
		_:
			_burst(to, 14, move.tag_color, 160.0)
			await _wait(0.15)


## Símbolo de píxeles que viaja en arco dejando una estela cuadrada.
func _fx_projectile(rows: Array, from: Vector2, to: Vector2, color: Color, time: float) -> void:
	var node: Control = _shape(rows, PX * 2.0, color)
	node.position = _snap(from - node.size * 0.5)
	_fx_layer.add_child(node)
	var start: Vector2 = node.position
	var end: Vector2 = to - node.size * 0.5
	var trail: Array[int] = [0]
	var tween: Tween = create_tween()
	tween.bind_node(node)
	tween.tween_method(func(t: float) -> void:
		var point: Vector2 = start.lerp(end, t * t) + Vector2(0.0, -sin(t * PI) * 90.0)
		node.position = _snap(point)
		var step: int = int(t * 14.0)
		if step != trail[0]:
			trail[0] = step
			var puff: ColorRect = ColorRect.new()
			puff.color = color
			puff.size = Vector2(PX, PX)
			puff.position = node.position + node.size * 0.5
			puff.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_fx_layer.add_child(puff)
			var fade: Tween = create_tween()
			fade.tween_property(puff, "modulate:a", 0.0, 0.3)
			fade.tween_callback(puff.queue_free), 0.0, 1.0, time)
	await tween.finished
	node.queue_free()
	_impact(to, color)


## Estallido de impacto: cruz de píxeles que se abre y chispas.
func _impact(at: Vector2, color: Color) -> void:
	_burst(at, 16, color, 170.0)
	_flash_screen(Color(color, 0.25), 0.18)
	_shake = maxf(_shake, 5.0)


func _fx_digits(to: Vector2) -> void:
	var symbols: String = "7393+x=/2859-"
	for i: int in 16:
		var node: Control = _pixel_text(symbols[i % symbols.length()], PX if i % 3 != 0 else PX * 1.5, Color("bfe3ff") if i % 2 == 0 else Color("ffe08a"))
		var angle: float = i * 0.62
		node.position = _snap(to + Vector2(cos(angle), sin(angle)) * _rng.randf_range(170.0, 260.0))
		node.modulate.a = 0.0
		_fx_layer.add_child(node)
		var tween: Tween = create_tween()
		tween.bind_node(node)
		tween.tween_interval(i * 0.03)
		tween.tween_property(node, "modulate:a", 1.0, 0.05)
		tween.tween_callback(func() -> void:
			if is_instance_valid(node):
				_fly(node, to - node.size * 0.5, 0.38, Tween.EASE_IN))
		tween.tween_interval(0.4)
		tween.tween_callback(node.queue_free)
	await _wait(0.95)
	_impact(to, Color("ffe08a"))


func _fx_error(defender: _Fighter) -> void:
	var center: Vector2 = _center(defender)
	for i: int in 3:
		var node: Control = _pixel_text("ERROR", PX, Color("ff5a4a"))
		node.position = _snap(center + Vector2(_rng.randf_range(-150.0, 60.0), _rng.randf_range(-130.0, 60.0)))
		node.modulate.a = 0.0
		_fx_layer.add_child(node)
		var tween: Tween = create_tween()
		tween.tween_interval(i * 0.12)
		tween.tween_property(node, "modulate:a", 1.0, 0.03)
		tween.tween_interval(0.3)
		tween.tween_callback(node.queue_free)
	# Fallo de imagen: franjas de color y el rival se desplaza a tirones.
	var bars: Array[ColorRect] = []
	for i: int in 5:
		var bar: ColorRect = ColorRect.new()
		bar.color = Color("ff4a4a", 0.55) if i % 2 == 0 else Color("4af0ff", 0.55)
		bar.size = Vector2(defender.sprite.size.x + 40.0, PX * 2.0)
		bar.position = _snap(Vector2(defender.sprite.position.x - 20.0, defender.sprite.position.y + _rng.randf() * defender.sprite.size.y))
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx_layer.add_child(bar)
		bars.append(bar)
	var home: Vector2 = defender.sprite.position
	_stop_breathing(defender)
	var glitch: Tween = create_tween()
	for i: int in 6:
		glitch.tween_callback(func() -> void:
			defender.sprite.position.x = home.x + PX * float(_rng.randi_range(-4, 4))
			for bar: ColorRect in bars:
				bar.position.y = defender.sprite.position.y + _snap(Vector2(0.0, _rng.randf() * defender.sprite.size.y)).y)
		glitch.tween_property(defender.sprite, "modulate", Color(1.6, 0.4, 0.4, 1) if i % 2 == 0 else Color(0.5, 1.4, 1.5, 1), 0.001)
		glitch.tween_interval(0.06)
	glitch.tween_callback(func() -> void:
		defender.sprite.position = home
		defender.sprite.modulate = Color.WHITE
		for bar: ColorRect in bars:
			bar.queue_free())
	_flash_screen(Color(1, 0.2, 0.2, 0.25), 0.4)
	await glitch.finished
	_breathe(defender)


func _fx_crumbs(to: Vector2) -> void:
	var tones: Array[Color] = [Color("d9a55c"), Color("f0c987"), Color("b27a3c")]
	for i: int in 28:
		var crumb: ColorRect = ColorRect.new()
		var side: float = PX if i % 3 != 0 else PX * 2.0
		crumb.size = Vector2(side, side)
		crumb.color = tones[i % 3]
		crumb.position = _snap(Vector2(to.x + _rng.randf_range(-130.0, 130.0), to.y - 300.0))
		crumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx_layer.add_child(crumb)
		var tween: Tween = create_tween()
		tween.bind_node(crumb)
		tween.tween_interval(i * 0.02)
		tween.tween_callback(func() -> void:
			if is_instance_valid(crumb):
				_fly(crumb, Vector2(crumb.position.x, to.y + _rng.randf_range(-40.0, 80.0)), 0.5, Tween.EASE_IN))
		tween.tween_interval(0.6)
		tween.tween_callback(crumb.queue_free)
	await _wait(0.8)
	_shake = maxf(_shake, 4.0)


func _fx_bite(to: Vector2) -> void:
	var jaws: Array[Control] = []
	for upper: bool in [true, false]:
		var jaw: Control = _shape(JAW_UPPER if upper else JAW_LOWER, PX * 2.0, Color("fff6dc"))
		jaw.position = _snap(to + Vector2(-jaw.size.x * 0.5, -230.0 if upper else 150.0))
		_fx_layer.add_child(jaw)
		jaws.append(jaw)
	var close: Tween = _fly(jaws[0], Vector2(jaws[0].position.x, to.y - 80.0), 0.22, Tween.EASE_IN)
	_fly(jaws[1], Vector2(jaws[1].position.x, to.y - 10.0), 0.22, Tween.EASE_IN)
	await close.finished
	_shake = maxf(_shake, 7.0)
	var chomp: Control = _pixel_text("!!", PX * 1.5, Color("ffd35a"))
	chomp.position = _snap(to + Vector2(-chomp.size.x * 0.5, -150.0))
	_fx_layer.add_child(chomp)
	_popup(tr("BATTLE_UI_CHOMP"), to + Vector2(0.0, -150.0), Color("ffd35a"), 50)
	_burst(to, 14, Color("fff6dc"), 150.0)
	await _wait(0.3)
	chomp.queue_free()
	for jaw: Control in jaws:
		jaw.queue_free()


func _fx_sauce(from: Vector2, to: Vector2) -> void:
	for i: int in 10:
		var blob: ColorRect = ColorRect.new()
		var side: float = PX * 2.0 if i % 2 == 0 else PX * 3.0
		blob.size = Vector2(side, side)
		blob.color = Color("d9432e") if i % 2 == 0 else Color("e8742c")
		blob.position = _snap(from)
		blob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx_layer.add_child(blob)
		var target: Vector2 = to + Vector2(_rng.randf_range(-70.0, 70.0), _rng.randf_range(-60.0, 70.0))
		var origin: Vector2 = blob.position
		var tween: Tween = create_tween()
		tween.bind_node(blob)
		tween.tween_interval(i * 0.04)
		tween.tween_method(func(t: float) -> void:
			if is_instance_valid(blob):
				blob.position = _snap(origin.lerp(target, t) + Vector2(0.0, -sin(t * PI) * 150.0)), 0.0, 1.0, 0.45)
		tween.tween_interval(0.3)
		tween.tween_callback(blob.queue_free)
	await _wait(0.85)
	_shake = maxf(_shake, 3.0)


func _heal_fx(fighter: _Fighter) -> void:
	var center: Vector2 = _center(fighter)
	for i: int in 10:
		var plus: Control = _shape(["..#..", "..#..", "#####", "..#..", "..#.."], PX if i % 2 == 0 else PX * 1.5, Color("8ff0a0"))
		plus.position = _snap(center + Vector2(_rng.randf_range(-120.0, 120.0), _rng.randf_range(0.0, 100.0)))
		plus.modulate.a = 0.0
		_fx_layer.add_child(plus)
		var tween: Tween = create_tween()
		tween.bind_node(plus)
		tween.tween_interval(i * 0.06)
		tween.tween_property(plus, "modulate:a", 1.0, 0.05)
		tween.tween_callback(func() -> void:
			if is_instance_valid(plus):
				_fly(plus, plus.position + Vector2(0.0, -120.0), 0.6, Tween.EASE_OUT))
		tween.tween_interval(0.5)
		tween.tween_property(plus, "modulate:a", 0.0, 0.15)
		tween.tween_callback(plus.queue_free)
	_flash_screen(Color(0.6, 1.0, 0.7, 0.25), 0.5)
	await _wait(0.9)


## Daniel se asoma por un lado animando a Evan.
func _support_cameo() -> void:
	var holder: _Plate = _Plate.new(Vector2(220.0, 250.0), false)
	var column: VBoxContainer = VBoxContainer.new()
	column.position = Vector2(14.0, 10.0)
	column.size = Vector2(170.0, 230.0)
	holder.add_child(column)
	if support_portrait != null:
		var portrait: TextureRect = TextureRect.new()
		portrait.texture = support_portrait
		portrait.custom_minimum_size = Vector2(160.0, 160.0)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		column.add_child(portrait)
	var cheer: Label = _label(tr("BATTLE_UI_SUPPORT_CHEER"), 40)
	cheer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cheer.add_theme_color_override(&"font_color", Color("c23b4a"))
	column.add_child(cheer)
	var home: Vector2 = Vector2(30.0, 200.0)
	holder.position = home + Vector2(-300.0, 0.0)
	_fx_layer.add_child(holder)
	var tween: Tween = create_tween()
	tween.tween_property(holder, "position", home, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i: int in 4:
		tween.tween_property(holder, "position:y", home.y - 12.0, 0.1)
		tween.tween_property(holder, "position:y", home.y, 0.1)
	tween.tween_property(holder, "position", home + Vector2(-300.0, 0.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_burst(_center(_player), 16, Color("ffe08a"), 170.0)
	await tween.finished
	holder.queue_free()


# ------------------------------------------------------------------ Clases internas

class _Fighter:
	var creature: BattleCreature
	var hp: int
	var shown_hp: int
	var pp: Array[int] = []
	var attack_stage: int = 0
	var defense_stage: int = 0
	var sprite: TextureRect
	var box: Control
	var bar: _Bar
	var xp_bar: _Bar
	var numbers: Label
	var status: Label
	var idle: Tween
	var home: Vector2

	func _init(data: BattleCreature) -> void:
		creature = data
		hp = data.max_hp
		shown_hp = data.max_hp
		for move: BattleMove in data.moves:
			pp.append(move.pp if move != null else 0)


## Barra de vida o de experiencia: marco oscuro, relleno con brillo y color que cambia con el valor.
class _Bar extends Control:
	var fixed_color: Color = Color(0, 0, 0, 0)
	var value: float = 1.0:
		set(v):
			value = v
			queue_redraw()

	func _process(_delta: float) -> void:
		if fixed_color.a == 0.0 and value <= 0.2 and value > 0.0:
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("2a2f38"))
		draw_rect(Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0)), Color("8a929e"))
		var color: Color = fixed_color
		if fixed_color.a == 0.0:
			color = Color("4cc35a") if value > 0.5 else (Color("f0c43a") if value > 0.2 else Color("e0483a"))
			if value <= 0.2 and int(Time.get_ticks_msec() / 250) % 2 == 0:
				color = color.lightened(0.25)
		var fill: float = roundf((size.x - 4.0) * clampf(value, 0.0, 1.0) / 6.0) * 6.0
		draw_rect(Rect2(Vector2(2.0, 2.0), Vector2(fill, size.y - 4.0)), color)
		draw_rect(Rect2(Vector2(2.0, 2.0), Vector2(fill, maxf((size.y - 4.0) * 0.4, 2.0))), color.lightened(0.45))


## Losa del cartel de VS: polígono de color liso con marco oscuro, brillo en el borde y rayas de velocidad.
class _VsSlab extends Control:
	var points: PackedVector2Array
	var base: Color
	var dark: Color
	var light: Color

	func _init(polygon: PackedVector2Array, base_color: Color, dark_color: Color, light_color: Color) -> void:
		points = polygon
		base = base_color
		dark = dark_color
		light = light_color
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_colored_polygon(points, base)
		# Rayas diagonales de píxeles gordos.
		var top: float = 0.0
		for i: int in 9:
			var x: float = 40.0 + i * 150.0
			var stripe: PackedVector2Array = PackedVector2Array([Vector2(x, 0), Vector2(x + 54, 0), Vector2(x + 4, 720), Vector2(x - 50, 720)])
			for clipped: PackedVector2Array in Geometry2D.intersect_polygons(stripe, points):
				draw_colored_polygon(clipped, dark)
		# Filo claro y oscuro a lo largo del tajo diagonal.
		draw_polyline(points, light, 8.0)
		draw_polyline(points, dark.darkened(0.4), 3.0)
		# Trama de puntos (media tinta) que da textura al color liso.
		var dot: Color = Color(light, 0.22)
		for row: int in 26:
			for col: int in 46:
				var p: Vector2 = Vector2(col * 28.0 + (14.0 if row % 2 == 1 else 0.0), row * 28.0)
				if Geometry2D.is_point_in_polygon(p, points):
					draw_rect(Rect2(p - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), dot)


## Banda inclinada del cartel de VS (color liso, borde oscuro y rayas de velocidad).
class _Band extends Control:
	var light: Color
	var dark: Color
	var flip: bool

	func _init(light_color: Color, dark_color: Color, width: float, height: float, flipped: bool) -> void:
		light = light_color
		dark = dark_color
		flip = flipped
		size = Vector2(width, height)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var skew: float = -90.0 if flip else 90.0
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x - skew, size.y), Vector2(-skew, size.y)]), dark)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 12), Vector2(size.x, 12), Vector2(size.x - skew, size.y - 12), Vector2(-skew, size.y - 12)]), light)
		for i: int in 14:
			var x: float = i * 110.0 + (30.0 if flip else 0.0)
			draw_line(Vector2(x, 24.0), Vector2(x - skew * 0.8, size.y - 24.0), Color(1, 1, 1, 0.16), 6.0)

## Resplandor circular suave (círculos concéntricos) detrás de un retrato.
class _VsGlow extends Control:
	var tint: Color

	func _init(color: Color, diameter: float) -> void:
		tint = color
		size = Vector2(diameter, diameter)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i: int in 8:
			draw_circle(size * 0.5, size.x * 0.5 * (1.0 - i * 0.1), Color(tint, 0.09))


## «VS» minimalista en píxeles gordos (letras de rejilla 5x7), crema con borde y sombra oscuros.
class _VsMark extends Control:
	const GLYPH_STEP: int = 16
	const GLYPH_ROWS: int = 20
	const GLYPHS: Dictionary = {
		"V": ["11100000000111", "11100000000111", "01110000001110", "01110000001110", "01110000001110", "00111000011100", "00111000011100", "00111000011100", "00011100111000", "00011100111000", "00011100111000", "00001111110000", "00001111110000", "00001111110000", "00000111100000", "00000111100000", "00000111100000", "00000111100000", "00000111100000", "00000111100000"],
		"S": ["01111111111111", "01111111111111", "01111111111111", "11110000000000", "11110000000000", "11110000000000", "11110000000000", "11110000000000", "11111111111110", "01111111111110", "01111111111110", "00000000001111", "00000000001111", "00000000001111", "00000000001111", "00000000001111", "00000000001111", "11111111111110", "11111111111110", "11111111111110"],
	}
	var cell: float
	var cells: Array[Vector2i] = []

	func _init(text: String, cell_size: float) -> void:
		cell = cell_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var col: int = 0
		for letter: String in text.to_upper():
			if not GLYPHS.has(letter):
				continue
			var rows: Array = GLYPHS[letter]
			for y: int in rows.size():
				var row: String = rows[y]
				for x: int in row.length():
					if row[x] == "1":
						cells.append(Vector2i(col + x, y))
			col += GLYPH_STEP
		size = Vector2((col - 2) * cell, GLYPH_ROWS * cell)

	func _draw() -> void:
		# Todo en la misma rejilla: borde de dos celdas y sombra desplazada dos celdas.
		var inside: Dictionary = {}
		for c: Vector2i in cells:
			inside[c] = true
		var outline: Dictionary = {}
		for c: Vector2i in cells:
			for dx: int in range(-2, 3):
				for dy: int in range(-2, 3):
					var n: Vector2i = c + Vector2i(dx, dy)
					if not inside.has(n):
						outline[n] = true
		for c: Vector2i in outline:
			draw_rect(Rect2(Vector2(c + Vector2i(2, 2)) * cell, Vector2(cell, cell)), Color(0, 0, 0, 0.35))
		for c: Vector2i in inside:
			draw_rect(Rect2(Vector2(c + Vector2i(2, 2)) * cell, Vector2(cell, cell)), Color(0, 0, 0, 0.35))
		for c: Vector2i in outline:
			draw_rect(Rect2(Vector2(c) * cell, Vector2(cell, cell)), Color("1b1420"))
		for c: Vector2i in cells:
			draw_rect(Rect2(Vector2(c) * cell, Vector2(cell, cell)), Color("f6ead0"))


## Placa de nombre crema con borde oscuro, tira de color y etiqueta pequeña.
class _VsTag extends Control:
	var accent: Color
	var mirrored: bool

	func _init(tag_size: Vector2, title: String, caption: String, accent_color: Color, is_mirrored: bool) -> void:
		size = tag_size
		accent = accent_color
		mirrored = is_mirrored
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var small: Label = Label.new()
		small.text = caption
		small.add_theme_font_size_override(&"font_size", 28)
		small.add_theme_color_override(&"font_color", accent.darkened(0.15))
		small.position = Vector2(64.0 if not mirrored else 44.0, 10.0)
		small.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(small)
		var big: Label = Label.new()
		big.text = title
		big.add_theme_font_size_override(&"font_size", 92)
		big.add_theme_color_override(&"font_color", Color("33241b"))
		big.position = Vector2(56.0 if not mirrored else 36.0, 34.0)
		big.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(big)

	func _poly(inset: float) -> PackedVector2Array:
		var slant: float = 34.0
		if mirrored:
			return PackedVector2Array([Vector2(inset, inset), Vector2(size.x - slant, inset), Vector2(size.x - inset, size.y - inset), Vector2(inset, size.y - inset)])
		return PackedVector2Array([Vector2(slant, inset), Vector2(size.x - inset, inset), Vector2(size.x - inset, size.y - inset), Vector2(inset, size.y - inset)])

	func _draw() -> void:
		var shadow: PackedVector2Array = _poly(0.0)
		for i: int in shadow.size():
			shadow[i] += Vector2(6.0, 8.0)
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.35))
		draw_colored_polygon(_poly(0.0), Color("1b1420"))
		draw_colored_polygon(_poly(6.0), Color("f6ead0"))
		var strip: float = 14.0
		var inner: PackedVector2Array = _poly(6.0)
		draw_colored_polygon(PackedVector2Array([Vector2(inner[3].x, size.y - 6.0 - strip), Vector2(inner[2].x, size.y - 6.0 - strip), inner[2], inner[3]]), accent)


## Placa de datos plateada con borde oscuro y un lado inclinado (como en la referencia).
class _Plate extends Control:
	var mirrored: bool

	func _init(plate_size: Vector2, is_mirrored: bool) -> void:
		size = plate_size
		mirrored = is_mirrored
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _poly(inset: float) -> PackedVector2Array:
		var slant: float = 34.0
		if mirrored:
			return PackedVector2Array([Vector2(slant - inset * 0.3, inset), Vector2(size.x - inset, inset),
					Vector2(size.x - inset, size.y - inset), Vector2(inset, size.y - inset)])
		return PackedVector2Array([Vector2(inset, inset), Vector2(size.x - slant - inset * 0.3, inset),
				Vector2(size.x - inset, size.y - inset), Vector2(inset, size.y - inset)])

	func _draw() -> void:
		var shadow: PackedVector2Array = _poly(0.0)
		for i: int in shadow.size():
			shadow[i] += Vector2(4.0, 6.0)
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.3))
		draw_colored_polygon(_poly(0.0), Color("565d69"))
		draw_colored_polygon(_poly(4.0), Color("f7f8f9"))
		var lower: PackedVector2Array = _poly(4.0)
		var cut: float = size.y * 0.55
		var band: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in lower:
			if point.y > size.y * 0.5:
				band.append(Vector2(point.x, size.y - 4.0))
			else:
				band.append(Vector2(point.x, cut))
		draw_colored_polygon(PackedVector2Array([Vector2(band[0].x + (30.0 if mirrored else 0.0), cut), Vector2(band[1].x, cut), band[2], band[3]]), Color("dfe3e8"))
		draw_polyline(_poly(4.0) + PackedVector2Array([_poly(4.0)[0]]), Color("aeb5c0"), 2.0)


## Fondo: ilustración del pasillo, estática, con sombras bajo los luchadores y viñeta suave.
class _Stage extends Control:
	var art: Texture2D
	var shadows: Array[Vector3] = []

	func _draw() -> void:
		if art != null:
			draw_texture_rect(art, Rect2(Vector2.ZERO, size), false)
		for shadow: Vector3 in shadows:
			_pixel_shadow(Vector2(shadow.x, shadow.y), shadow.z, Color(0.1, 0.07, 0.1, 0.2))
			_pixel_shadow(Vector2(shadow.x, shadow.y), shadow.z * 0.68, Color(0.1, 0.07, 0.1, 0.22))
		# Viñeta suave en los bordes.
		for i: int in 6:
			var alpha: float = 0.05 * (6 - i)
			draw_rect(Rect2(0, 0, 14.0 * (i + 1) * 0.5, size.y), Color(0.08, 0.04, 0.02, alpha * 0.5))
			draw_rect(Rect2(size.x - 14.0 * (i + 1) * 0.5, 0, 14.0 * (i + 1) * 0.5, size.y), Color(0.08, 0.04, 0.02, alpha * 0.5))

## Elipse hecha de filas de píxeles (sombra de los luchadores).
	func _pixel_shadow(center: Vector2, radius: float, color: Color) -> void:
		var step: float = 6.0
		var rows: int = int(radius * 0.2 / step) + 1
		for row: int in range(-rows, rows + 1):
			var half: float = radius * sqrt(maxf(1.0 - pow(float(row) / float(rows + 1), 2.0), 0.0))
			var left: float = roundf((center.x - half) / step) * step
			draw_rect(Rect2(left, roundf(center.y / step) * step + row * step, roundf(half * 2.0 / step) * step, step), color)
