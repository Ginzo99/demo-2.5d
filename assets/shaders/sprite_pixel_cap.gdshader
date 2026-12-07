// Sprite3D con detalle limitado: agrupa texeles en celdas de `cell` para que un personaje cercano
// a la cámara no muestre más píxeles que el protagonista. Iluminación y recorte como Sprite3D.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_nearest;
uniform float cell = 1.0;

void fragment() {
	vec2 size = vec2(textureSize(tex, 0));
	vec2 uv = (floor(UV * size / cell) + 0.5) * cell / size;
	vec4 color = textureLod(tex, uv, 0.0) * COLOR;
	if (color.a < 0.5) {
		discard;
	}
	ALBEDO = color.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.5;
}
