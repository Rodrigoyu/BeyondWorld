shader_type canvas_item;
// Escurece as bordas da tela com o tom da região.
uniform vec4 cor : source_color = vec4(0.05, 0.06, 0.18, 1.0);
void fragment() {
	float d = distance(UV, vec2(0.5)) * 1.35;
	COLOR = vec4(cor.rgb, smoothstep(0.55, 1.05, d) * cor.a);
}
