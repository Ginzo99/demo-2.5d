shader_type canvas_item;
// Viñeta, grano y parpadeo de película para el montaje del bucle (se dibuja encima de la imagen).

uniform float stress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 grain_grid = vec2(426.0, 240.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	d.x *= 1.25;
	float vig = smoothstep(0.32, 0.86 - stress * 0.18, length(d));
	float t = floor(TIME * 24.0);
	float g = hash(floor(uv * grain_grid) + t) - 0.5;
	float flicker = (hash(vec2(t, 3.0)) - 0.5) * (0.05 + stress * 0.08);
	float dark = clamp(vig * (0.75 + stress * 0.2) + flicker, 0.0, 1.0);
	// Grano: claro u oscuro según el signo, mezclado como alfa sobre negro/blanco.
	vec3 col = g > 0.0 ? vec3(1.0, 0.95, 0.85) : vec3(0.0);
	float grain_a = abs(g) * (0.16 + stress * 0.12);
	float a = max(dark, grain_a);
	col = mix(col, vec3(0.0), dark / max(a, 0.0001));
	COLOR = vec4(col, a);
}
