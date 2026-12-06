shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Árbol de sprite: solo la copa se mece (el tronco queda fijo). Viento suave con ráfagas lentas
// y un leve «temblor» de las hojas en la textura. La fase sale de la posición del nodo, así cada
// árbol se mueve distinto sin parámetros por instancia.

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap;
// Desplazamiento máximo (metros) de lo más alto de la copa.
uniform float sway_amount : hint_range(0.0, 0.3) = 0.07;
uniform float sway_speed : hint_range(0.1, 4.0) = 1.1;
// Fracción de la altura (desde el suelo) donde empieza la copa.
uniform float canopy_start : hint_range(0.0, 1.0) = 0.36;
// Temblor de hojas en UV (≈ medio píxel de textura).
uniform float flutter : hint_range(0.0, 0.02) = 0.0035;

varying float v_weight;
varying float v_phase;

void vertex() {
	vec3 origin = NODE_POSITION_WORLD;
	v_phase = origin.x * 0.73 + origin.z * 1.9;
	float height = 1.0 - UV.y;
	v_weight = smoothstep(canopy_start, 1.0, height);
	float t = TIME * sway_speed + v_phase;
	float gust = 0.65 + 0.35 * sin(TIME * 0.31 + v_phase * 0.5);
	float sway = (sin(t) + 0.45 * sin(t * 2.3 + 1.3)) * gust;
	VERTEX.x += sway * sway_amount * v_weight;
	VERTEX.y -= abs(sway) * sway_amount * 0.18 * v_weight;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * 2.1 + v_phase;
	uv.x += sin(t + UV.y * 22.0) * flutter * v_weight;
	uv.y += cos(t * 0.8 + UV.x * 17.0) * flutter * 0.6 * v_weight;
	vec4 c = texture(albedo_tex, uv);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
	// Las hojas dejan pasar algo de luz por detrás (cull_disabled): no se ve negro con el sol de frente.
	BACKLIGHT = c.rgb * 0.35;
}
