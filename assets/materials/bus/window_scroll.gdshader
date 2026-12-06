shader_type spatial;
render_mode unshaded, cull_disabled;
// Paisaje que pasa por las ventanas del autobús. BusRide acumula `offset` según la velocidad.
// `tint` oscurece/azulea para el amanecer y `lit` (máscara emisiva) enciende ventanas y farolas.

uniform sampler2D strip : source_color, filter_nearest, repeat_enable;
uniform sampler2D lit : source_color, filter_nearest, repeat_enable, hint_default_black;
uniform float offset = 0.0;
uniform vec2 tiling = vec2(2.0, 1.0);
uniform vec3 tint : source_color = vec3(1.0);
uniform float lit_energy = 1.4;
// Degradado de cielo de amanecer por arriba (0 = sin cielo).
uniform vec3 sky_top : source_color = vec3(0.16, 0.18, 0.36);
uniform vec3 sky_low : source_color = vec3(0.98, 0.58, 0.42);
uniform float sky_mix = 0.0;
// Amplía el paisaje desde el suelo (edificios más altos que la ventana, sin ver el cielo ni «volar»).
uniform float zoom = 1.0;

void fragment() {
	vec2 uv = UV * tiling;
	uv.x += offset;
	uv = vec2(uv.x / zoom, 1.0 - (1.0 - uv.y) / zoom);
	vec4 s = texture(strip, uv);
	vec3 sky = mix(sky_low, sky_top, smoothstep(0.55, 0.0, UV.y));
	vec3 base = mix(s.rgb, sky, (1.0 - s.a) * sky_mix);
	ALBEDO = base * tint + texture(lit, uv).rgb * lit_energy;
}
