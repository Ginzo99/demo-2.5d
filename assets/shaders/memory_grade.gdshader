shader_type canvas_item;
// Etalonaje del montaje del bucle: recuerdo desvaído (sombras frías, luces ámbar), aberración
// cromática y, cuanto más «stress», menos color y más rojo y contraste.

uniform float stress : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float ca = 0.0012 + stress * 0.0065;
	vec3 c;
	c.r = texture(TEXTURE, UV + vec2(ca, 0.0)).r;
	c.g = texture(TEXTURE, UV).g;
	c.b = texture(TEXTURE, UV - vec2(ca, 0.0)).b;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	// Color lavado.
	c = mix(vec3(l), c, mix(0.5, 0.12, stress));
	// Virado: sombras azul petróleo, luces ámbar.
	c = mix(c, c * vec3(0.72, 0.93, 1.12) + vec3(0.0, 0.015, 0.03), (1.0 - l) * 0.75);
	c = mix(c, c * vec3(1.16, 1.0, 0.78), l * 0.65);
	// Contraste y rojo de alarma.
	c = (c - 0.5) * (1.05 + stress * 0.35) + 0.5;
	c.r += stress * 0.07 * l;
	c = mix(c, vec3(1.0, 0.97, 0.9), flash);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
