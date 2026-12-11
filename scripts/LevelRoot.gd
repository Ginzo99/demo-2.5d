class_name LevelRoot
extends Node3D
## Raíz de un nivel jugable. AudioManager reproduce `scene_music` al entrar en la escena.

@export var level_id: String = "level"
@export var scene_music: AudioStream
## Suelo para los pasos del Player (Footsteps): «wood», «tile» o «asphalt».
@export_enum("wood", "tile", "asphalt") var footstep_surface: String = "wood"
## Sombras de contacto pixeladas bajo personajes y objetos de pie (ver ContactShadows).
@export var contact_shadows: bool = true


func _ready() -> void:
	if contact_shadows:
		var shadows: ContactShadows = ContactShadows.new()
		shadows.name = "ContactShadows"
		add_child(shadows)
