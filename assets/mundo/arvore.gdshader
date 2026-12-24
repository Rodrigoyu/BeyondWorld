shader_type canvas_item;
// Balanço leve das copas: a base fica parada.
void vertex() {
	vec2 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float alto = max(0.0, -VERTEX.y - 24.0) / 100.0;
	VERTEX.x += sin(TIME * 1.1 + w.x * 0.013 + w.y * 0.02) * alto * 1.7;
}
