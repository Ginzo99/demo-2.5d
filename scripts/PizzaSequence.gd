class_name PizzaSequence
extends Node
## Escena de la cena: mamá manda a por una pizza (flag `task_flag`) → [E] en la nevera la coge →
## [E] en el microondas: Evan la mete, se calienta, «ding», la saca → minijuego «[E] Dar un bocado»
## (PizzaEatMinigame) → mamá se acerca y le manda a lavarse los dientes y a dormir (`teeth_flag`).
## Mientras ocurre, el Player no se puede mover (solo mirar). Las flechas guía (GuideArrow) se
## encienden/apagan solas con las flags; aquí solo se habilitan las interacciones.

signal pizza_taken
signal heating_started
signal heating_finished
signal pizza_eaten
signal mom_talk_finished

@export_group("Flags")
## La pone mamá al terminar de hablar (InspectableItem.set_flag_on_finish).
@export var task_flag: String = "pizza_task"
@export var taken_flag: String = "pizza_taken"
## Mientras está en el microondas (apaga la flecha del microondas).
@export var heating_flag: String = "pizza_in_microwave"
@export var done_flag: String = "pizza_eaten"
## La pone mamá al mandarle a lavarse los dientes (enciende la flecha del baño).
@export var teeth_flag: String = "teeth_task"
@export var item_id: String = "frozen_pizza"

@export_group("Nodos")
@export var player: PlayerController
@export var camera: Camera25D
## Si se deja vacío se busca el DialogueBox de la escena.
@export var dialogue_box: DialogueBox
## Interacción «Coger pizza» en la nevera.
@export var fridge_action: Interactable
## Interacción «Calentar pizza» en el microondas.
@export var microwave_action: Interactable
## Interactuables que se desactivan mientras su acción está disponible (p. ej. «Examinar» nevera).
@export var fridge_blocked: Array[Interactable] = []
@export var microwave_blocked: Array[Interactable] = []
## Encuadre de cámara mientras se calienta.
@export var microwave_focus: Node3D
## Luz del interior (se enciende al calentar).
@export var microwave_light: Light3D
## Brillo del cristal (se muestra al calentar).
@export var microwave_glow: Node3D
## Mamá: se acerca al terminar de comer (opcional).
@export var mom: NPCWalker

@export_group("Tiempos")
@export var heat_time: float = 4.0
@export var pause_time: float = 0.6
## Distancia a la que se para mamá y tiempo máximo esperándola.
@export var mom_stop_distance: float = 1.1
@export var mom_timeout: float = 8.0

@export_group("Textos")
@export var speaker: String = "Evan"
@export var fridge_lines: PackedStringArray = PackedStringArray([
	"(A ver, el congelador... guisantes, hielo, más guisantes...)",
	"(¡Aquí está! Pizza de pepperoni.)",
])
@export var microwave_lines: PackedStringArray = PackedStringArray([
	"(Al microondas.)",
	"(Ya sé que mucha gente dice que así sabe fatal, que se queda blanda...)",
	"(...pero a mí me gusta más así. Y punto.)",
])
@export var ding_lines: PackedStringArray = PackedStringArray([
	"(¡Lista!)",
	"(Cuidado, cuidado... que quema.)",
])
@export var eat_lines: PackedStringArray = PackedStringArray([
	"(Blandita, calentita... perfecta.)",
	"(Que digan lo que quieran. Esto es alta cocina.)",
])
## Imágenes del minijuego de comer, de pizza entera a plato vacío.
@export var eat_frames: Array[Texture2D] = []
## Formato «Hablante::Texto».
@export var mom_lines: PackedStringArray = PackedStringArray([
	"Mamá::¿Ya está? Madre mía, si no has dejado ni las migas.",
	"Evan::Estaba buenísima.",
	"Mamá::Pues ahora, a lavarte los dientes y a la cama.",
	"Evan::Pero si no tengo sueño... He dormido todo el día.",
	"Mamá::Ya, ya. Precisamente por eso. Mañana hay clase y no quiero que te acuestes tarde.",
	"Mamá::Venga: dientes y a dormir. Buenas noches, cariño.",
	"Evan::...Buenas noches, mamá.",
])

@export_group("Audio")
@export var fridge_sfx: AudioStream
@export var microwave_start_sfx: AudioStream
## Zumbido mientras calienta (opcional, se reproduce y para aquí).
@export var hum_player: Node
@export var ding_sfx: AudioStream
@export var bite_sfx: AudioStream

var _running: bool = false


func _ready() -> void:
	_recover_interrupted()
	if fridge_action != null:
		fridge_action.interacted.connect(_on_fridge_interacted)
	if microwave_action != null:
		microwave_action.interacted.connect(_on_microwave_interacted)
	SaveManager.flag_changed.connect(_on_flag_changed)
	SaveManager.game_loaded.connect(_on_game_loaded)
	_set_microwave_on(false)
	_refresh()


func _flag(key: String) -> bool:
	return SaveManager.get_flag(key, false) == true


## Habilita cada acción solo en su paso de la historia.
func _refresh() -> void:
	var fridge_step: bool = _flag(task_flag) and not _flag(taken_flag)
	var micro_step: bool = _flag(taken_flag) and not _flag(heating_flag) and not _flag(done_flag)
	if fridge_action != null:
		fridge_action.enabled = fridge_step and not _running
	if microwave_action != null:
		microwave_action.enabled = micro_step and not _running
	for it: Interactable in fridge_blocked:
		if it != null:
			it.enabled = not fridge_step
	for it: Interactable in microwave_blocked:
		if it != null:
			it.enabled = not micro_step


## Si se guardó a mitad del microondas, se vuelve al paso anterior (pizza en la mano).
func _recover_interrupted() -> void:
	if _flag(heating_flag) and not _flag(done_flag):
		SaveManager.set_flag(heating_flag, false)
		if not Inventory.has_item(item_id):
			Inventory.add_item(item_id)


func _on_fridge_interacted(_p: PlayerController) -> void:
	if _running:
		return
	_running = true
	_refresh()
	_lock(&"up")
	_sfx(fridge_sfx)
	await _say(fridge_lines, fridge_action)
	if Inventory.add_item(item_id):
		var item: ItemData = Inventory.get_item_data(item_id)
		if item != null:
			InventoryUI.notify_item(item)
	SaveManager.set_flag(taken_flag, true)
	pizza_taken.emit()
	_finish()


func _on_microwave_interacted(_p: PlayerController) -> void:
	if _running:
		return
	_running = true
	_refresh()
	_lock(&"up")
	SaveManager.set_flag(heating_flag, true) # Apaga la flecha.
	await _say(microwave_lines, microwave_focus)
	Inventory.remove_item(item_id)
	# Se calienta: Evan solo mira.
	_lock(&"up")
	if camera != null:
		camera.set_dialogue_framing(true, microwave_focus)
	_sfx(microwave_start_sfx)
	_set_microwave_on(true)
	heating_started.emit()
	await get_tree().create_timer(heat_time).timeout
	_set_microwave_on(false)
	_sfx(ding_sfx)
	heating_finished.emit()
	await get_tree().create_timer(pause_time).timeout
	await _say(ding_lines, microwave_focus)
	_lock(&"down")
	await get_tree().create_timer(pause_time).timeout
	# Minijuego: [E] para cada bocado.
	if not eat_frames.is_empty():
		var game: PizzaEatMinigame = PizzaEatMinigame.present(self, eat_frames, eat_lines, speaker, bite_sfx)
		await game.finished
	else:
		await _say(eat_lines, null)
	_lock(&"down")
	if camera != null:
		camera.set_dialogue_framing(false)
	pizza_eaten.emit()
	await _mom_scene()
	SaveManager.set_flag(teeth_flag, true)
	SaveManager.set_flag(done_flag, true)
	_finish()


## Mamá deja su ruta, se acerca a Evan y le manda a la cama.
func _mom_scene() -> void:
	if mom == null or mom_lines.is_empty():
		return
	await get_tree().create_timer(pause_time).timeout
	mom.set_active(false)
	mom.approach(player, mom_stop_distance)
	var timeout: SceneTreeTimer = get_tree().create_timer(mom_timeout)
	while mom.is_walking_to_goal() and timeout.time_left > 0.0:
		_face_mom()
		await get_tree().process_frame
	mom.cancel_walk()
	mom.face_towards(player.global_position)
	_face_mom()
	await get_tree().create_timer(0.3).timeout
	var focus: Node3D = mom.talk_area if mom.talk_area != null else mom
	await _say(mom_lines, focus)
	mom.set_active(true)
	mom_talk_finished.emit()


## Evan se gira hacia mamá mientras se acerca.
func _face_mom() -> void:
	if player == null or mom == null:
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	var d: Vector3 = mom.global_position - player.global_position
	if cam != null:
		d = d.rotated(Vector3.UP, -cam.global_rotation.y)
	if absf(d.x) >= absf(d.z):
		if player.facing != PlayerController.FACING_SIDE or player.sprite.flip_h != (d.x < 0.0):
			player.face(PlayerController.FACING_SIDE, d.x < 0.0)
	else:
		var f: StringName = PlayerController.FACING_DOWN if d.z > 0.0 else PlayerController.FACING_UP
		if player.facing != f:
			player.face(f)


## El DialogueBox puede estar más abajo en el árbol (aún sin grupo en _ready): se busca al usarlo.
func _get_box() -> DialogueBox:
	if dialogue_box == null or not is_instance_valid(dialogue_box):
		dialogue_box = get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	return dialogue_box


func _say(lines: PackedStringArray, focus: Node3D) -> void:
	if lines.is_empty() or _get_box() == null:
		push_warning("PizzaSequence: no hay DialogueBox o no hay líneas; se omite el texto.")
		return
	if not dialogue_box.start_dialogue(DialogueBox.build_lines(lines, speaker), focus):
		return
	await dialogue_box.dialogue_finished
	# El DialogueBox devuelve el control al cerrar: se mantiene bloqueado hasta el final.
	_lock(&"")


func _lock(facing: StringName) -> void:
	if player == null:
		return
	player.set_can_move(false)
	player.velocity = Vector3.ZERO
	if facing != &"":
		player.face(facing)


func _finish() -> void:
	_running = false
	if player != null:
		player.set_can_move(true)
	_refresh()


func _set_microwave_on(on: bool) -> void:
	if microwave_light != null:
		microwave_light.visible = on
	if microwave_glow != null:
		microwave_glow.visible = on
	if hum_player != null:
		if on and hum_player.has_method("play"):
			hum_player.call("play")
		elif not on and hum_player.has_method("stop"):
			hum_player.call("stop")


func _sfx(stream: AudioStream) -> void:
	if stream != null:
		AudioManager.play_sfx(stream)


func _on_flag_changed(_key: String, _value: Variant) -> void:
	if not _running:
		_refresh()


func _on_game_loaded(_slot: String) -> void:
	_refresh()
