shader_type spatial;
render_mode cull_back, specular_disabled;
// Pantalla voxel encendida: color de vértice (sRGB) emisivo, con parpadeo sutil opcional.

uniform vec3 tint : source_color = vec3(1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 2.0;
uniform float flicker_amount : hint_range(0.0, 0.5) = 0.0;
uniform float flicker_speed : hint_range(0.0, 30.0) = 7.0;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void fragment() {
	vec3 base = srgb_to_linear(COLOR.rgb) * tint;
	float f = 1.0 - flicker_amount * (0.5 + 0.5 * sin(TIME * flicker_speed) * sin(TIME * flicker_speed * 0.37 + 1.3));
	ALBEDO = base * 0.25;
	ROUGHNESS = 1.0;
	EMISSION = base * emission_energy * f;
}
