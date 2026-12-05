shader_type canvas_item;
// Fondo del menú: pupitre de noche iluminado por un flexo.
// Luz cálida con parpadeo, ambiente frío nocturno, luz de faros que barre la mesa,
// iluminación cuantizada en una rejilla de píxeles (encaja con el pixel art), viñeta y grano.

uniform vec2 pan = vec2(0.0);           // Desplazamiento UV (paralaje del ratón).
uniform float zoom = 1.05;
uniform float lamp_on : hint_range(0.0, 1.0) = 1.0;

uniform vec2 light_pos = vec2(0.66, 0.42);
uniform vec3 light_color : source_color = vec3(1.0, 0.8, 0.52);
uniform float light_radius = 0.8;
uniform float light_strength = 1.35;
uniform float flicker = 0.035;

uniform vec3 ambient_color : source_color = vec3(0.32, 0.36, 0.62);
uniform float ambient_strength = 0.6;

uniform vec3 sweep_color : source_color = vec3(0.75, 0.85, 1.0);
uniform float sweep_strength = 0.28;
uniform float sweep_period = 15.0;

uniform float vignette = 0.85;
uniform float grain = 0.025;
uniform float light_steps = 16.0;
uniform float aspect = 1.7778;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = (UV - 0.5) / zoom + 0.5 + pan;
	// Muestreo «pixel-perfect»: píxeles nítidos a cualquier zoom, sin parpadeo (textura con filtro lineal).
	vec2 tex_size = vec2(textureSize(TEXTURE, 0));
	vec2 p = uv * tex_size;
	vec2 seam = floor(p + 0.5);
	p = seam + clamp((p - seam) / max(fwidth(p), vec2(1e-4)), -0.5, 0.5);
	vec3 base = texture(TEXTURE, p / tex_size).rgb;

	// La luz se calcula por «píxel gordo» para que no rompa la estética pixel art.
	vec2 cell = (floor(uv * tex_size) + 0.5) / tex_size;
	vec2 d = (cell - light_pos) * vec2(aspect, 1.0);
	float dist = length(d);
	float pool = clamp(1.0 - dist / light_radius, 0.0, 1.0);
	pool = pool * pool * (3.0 - 2.0 * pool);
	pool = floor(pool * light_steps + 0.5) / light_steps;

	float t = TIME;
	float fl = 1.0 + flicker * (sin(t * 7.3) * 0.6 + sin(t * 17.9 + 1.3) * 0.4);
	fl *= 1.0 - 0.25 * step(0.985, hash(vec2(floor(t * 12.0), 3.1))); // Algún micro-parpadeo.

	vec3 light = ambient_color * ambient_strength;
	light += light_color * pool * light_strength * fl * lamp_on;

	// Faros de un coche que pasan por la ventana: franja diagonal que barre la mesa.
	float phase = fract(t / sweep_period);
	float pos = mix(-0.6, 1.8, smoothstep(0.0, 0.35, phase));
	float along = dot(cell, normalize(vec2(1.0, 0.45)));
	float band = exp(-pow((along - pos) / 0.16, 2.0)) * step(phase, 0.35);
	light += sweep_color * band * sweep_strength;

	vec3 col = base * light;
	col += light_color * pow(pool, 3.0) * 0.07 * lamp_on; // Halo suave.

	vec2 v = (UV - 0.5) * vec2(1.0, 0.9);
	col *= 1.0 - vignette * pow(length(v) * 1.25, 2.6);
	col += (hash(floor(uv * tex_size) + floor(t * 10.0)) - 0.5) * grain;
	COLOR = vec4(col, 1.0);
}
