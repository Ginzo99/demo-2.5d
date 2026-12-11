class_name LightMix
extends RefCounted
## Intensidad de una luz como producto de factores independientes (luz de mañana, cortinas...).
## Así el resultado no depende del orden en que se apliquen ni de si la escena se acaba de cargar
## (antes cada script guardaba su propia «energía base» y se pisaban). Si la luz tiene un hijo
## `DynamicLight` (respiración/parpadeo) se le pasa a él la energía base en vez de fijarla.

const META_BASE: StringName = &"light_mix_base"
const META_FACTORS: StringName = &"light_mix_factors"


## Fija el factor `key` (1.0 = sin efecto) y recalcula la energía.
static func set_factor(light: Light3D, key: StringName, factor: float) -> void:
	if light == null or not is_instance_valid(light):
		return
	var base: float = base_energy(light)
	var factors: Dictionary = light.get_meta(META_FACTORS, {}) as Dictionary
	factors[key] = factor
	light.set_meta(META_FACTORS, factors)
	var energy: float = base
	for value: Variant in factors.values():
		energy *= float(value)
	var dyn: DynamicLight = light.get_node_or_null(^"DynamicLight") as DynamicLight
	if dyn != null:
		dyn.set_base_energy(energy)
	else:
		light.light_energy = energy


## Energía original de la luz (la de la escena), sin ningún factor.
static func base_energy(light: Light3D) -> float:
	if not light.has_meta(META_BASE):
		var dyn: DynamicLight = light.get_node_or_null(^"DynamicLight") as DynamicLight
		light.set_meta(META_BASE, dyn.base_energy if dyn != null and dyn.is_node_ready() else light.light_energy)
	return float(light.get_meta(META_BASE))
