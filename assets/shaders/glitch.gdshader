shader_type canvas_item;
// Glitch de pantalla del bucle temporal: franjas desplazadas a la rejilla de píxel, separación RGB,
// bloques corruptos, líneas de barrido, ruido y cortes a negro. intensity = 0 → imagen intacta.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
// Bandas negras extra (final del día: la imagen «se apaga» a trozos).
uniform float blackout : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
// Rejilla de píxel del juego (los desplazamientos encajan con el pixel art).
uniform vec2 pixel_grid = vec2(426.0, 240.0);
// Pasos por segundo del ruido (entrecortado, no fluido).
uniform float step_rate = 16.0;
uniform vec3 tint = vec3(0.62, 0.95, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float k = intensity;
	vec2 uv = SCREEN_UV;
	float t = floor(TIME * step_rate) + seed * 17.0;

	// Franjas horizontales que se desplazan.
	float rows = mix(10.0, 46.0, hash(vec2(t, 1.3)));
	float row = floor(uv.y * rows);
	float active = step(1.0 - k * 0.6, hash(vec2(row * 1.7, t + 3.0)));
	float shift = (hash(vec2(row, t)) - 0.5) * 0.11 * k * active;

	// Bloques grandes que se rompen.
	vec2 blk = floor(uv * vec2(9.0, 7.0) + vec2(0.0, hash(vec2(t, 5.0)) * 3.0));
	float tear = step(1.0 - k * 0.24, hash(blk + vec2(t * 0.37, t * 0.11)));
	shift += tear * (hash(blk + 9.0 + t) - 0.5) * 0.2 * k;

	uv.x += shift;
	uv = (floor(uv * pixel_grid) + 0.5) / pixel_grid;

	// Separación RGB.
	float split = k * (0.003 + 0.014 * hash(vec2(t, 7.0)));
	vec3 col;
	col.r = texture(screen_tex, uv + vec2(split, 0.0)).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - vec2(split, 0.0)).b;

	// Corrupción de bloque: negativo, posterizado teñido o canales cruzados.
	if (tear > 0.5) {
		float m = hash(blk + t * 1.3);
		if (m < 0.3) {
			col = 1.0 - col;
		} else if (m < 0.7) {
			col = floor(col * 3.0 + 0.5) / 3.0 * tint;
		} else {
			col = col.gbr;
		}
	}

	// Líneas de barrido y ruido de píxel.
	vec2 cell = floor(SCREEN_UV * pixel_grid);
	float scan = mod(cell.y, 2.0);
	col *= 1.0 - k * 0.16 * scan;
	float n = hash(cell + t);
	col = mix(col, vec3(n), k * 0.22 * step(0.86, n));

	// Cortes a negro por franjas.
	float drop = step(1.0 - blackout, hash(vec2(row * 3.1, t + 11.0)));
	col *= 1.0 - drop;
	col *= 1.0 - blackout * 0.35;

	COLOR = vec4(col, 1.0);
}
