shader_type canvas_item;
// Posprocesado pixel art para el render 3D de baja resolución (PixelArtRenderer).
// Reduce la paleta por canal con tramado Bayer 4x4 alineado a los píxeles de baja resolución.

uniform bool posterize = true;
uniform float color_levels : hint_range(2.0, 256.0) = 28.0;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.35;
uniform float saturation : hint_range(0.0, 2.0) = 1.0;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(vec3(luma), c.rgb, saturation);
	if (posterize) {
		vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE);
		int ix = int(mod(cell.x, 4.0));
		int iy = int(mod(cell.y, 4.0));
		float threshold = (BAYER[iy * 4 + ix] + 0.5) / 16.0 - 0.5;
		float steps = max(color_levels - 1.0, 1.0);
		c.rgb = floor(c.rgb * steps + 0.5 + threshold * dither_strength) / steps;
	}
	COLOR = vec4(clamp(c.rgb, 0.0, 1.0), 1.0);
}
