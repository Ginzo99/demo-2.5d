shader_type spatial;
render_mode unshaded, cull_back;

// Letrero LED pixelado: alterna fotogramas apilados en vertical (frames > 1) o hace desfilar en
// horizontal una tira más ancha que la pantalla (scroll_speed > 0), siempre en pasos de 1 píxel.
uniform sampler2D led : source_color, filter_nearest, repeat_enable;
uniform int frames = 1;
uniform float frame_time = 2.5;
uniform float window_px = 46.0;
uniform float scroll_speed = 0.0;
uniform float energy = 1.0;

void fragment() {
	vec2 size = vec2(textureSize(led, 0));
	vec2 uv = UV;
	if (scroll_speed > 0.0) {
		float shift = floor(TIME * scroll_speed);
		uv.x = fract((UV.x * window_px + shift) / size.x);
	}
	if (frames > 1) {
		float f = mod(floor(TIME / frame_time), float(frames));
		uv.y = (UV.y + f) / float(frames);
	}
	ALBEDO = texture(led, uv).rgb * energy;
}
