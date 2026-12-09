class_name ArtStyle
extends RefCounted
## Estilo gráfico único del juego (referencia: el pasillo del instituto). Lo aplica
## PixelArtRenderer en cada nivel: mismo pixelado, paleta, tono, brillo y contraste.
## Cada escena solo decide su ambiente (luces, color ambiental, niebla) y su exposición.

const TARGET_LINES: int = 240
const COLOR_LEVELS: int = 18
const DITHER: float = 0.5
const SATURATION: float = 1.05

const TONEMAP_WHITE: float = 4.5
const GLOW_INTENSITY: float = 0.5
const GLOW_BLOOM: float = 0.05
const GLOW_THRESHOLD: float = 0.9
const CONTRAST: float = 1.06
const ENV_SATURATION: float = 1.1


static func grade(environment: Environment, exposure: float) -> void:
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = TONEMAP_WHITE
	environment.tonemap_exposure = exposure
	environment.glow_enabled = true
	environment.glow_intensity = GLOW_INTENSITY
	environment.glow_bloom = GLOW_BLOOM
	environment.glow_hdr_threshold = GLOW_THRESHOLD
	environment.volumetric_fog_enabled = false
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = CONTRAST
	environment.adjustment_saturation = ENV_SATURATION


## Revela el WorldEnvironment de la escena (sobre una copia: no toca el recurso guardado).
static func apply_to(scene: Node, exposure: float) -> void:
	for node: Node in scene.find_children("*", "WorldEnvironment", true, false):
		var world: WorldEnvironment = node as WorldEnvironment
		if world.environment == null:
			continue
		var copy: Environment = world.environment.duplicate() as Environment
		grade(copy, exposure)
		world.environment = copy
