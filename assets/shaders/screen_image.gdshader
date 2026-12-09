shader_type spatial;
render_mode cull_back, specular_disabled;
// Pantalla encendida con una imagen: mismos parámetros que voxel_screen (DynamicLight usa `tint`).

uniform sampler2D image : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 1.0;
uniform float flicker_amount : hint_range(0.0, 0.5) = 0.0;
uniform float flicker_speed : hint_range(0.0, 30.0) = 7.0;

void fragment() {
	vec3 base = texture(image, UV).rgb * tint;
	float f = 1.0 - flicker_amount * (0.5 + 0.5 * sin(TIME * flicker_speed) * sin(TIME * flicker_speed * 0.37 + 1.3));
	ALBEDO = base * 0.12;
	ROUGHNESS = 1.0;
	EMISSION = base * emission_energy * f;
}
