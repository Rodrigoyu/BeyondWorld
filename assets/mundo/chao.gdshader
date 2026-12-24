shader_type canvas_item;
// Chão do mundo: quatro regiões, trilha, água viva e pisos de pedra, tudo no mesmo tamanho de pixel.
uniform sampler2D mapa : filter_linear, repeat_disable; // R trilha, G água, B piso
uniform sampler2D grama : filter_nearest, repeat_enable;
uniform sampler2D laje : filter_nearest, repeat_enable;
uniform sampler2D osso : filter_nearest, repeat_enable;
uniform sampler2D caverna : filter_nearest, repeat_enable;
uniform vec2 tam = vec2(8900.0, 1800.0);
uniform vec3 limites = vec3(2900.0, 4440.0, 6750.0);
varying vec2 pos;

void vertex() { pos = VERTEX; }

float sorte(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorte(i), sorte(i + vec2(1, 0)), f.x), mix(sorte(i + vec2(0, 1)), sorte(i + vec2(1, 1)), f.x), f.y);
}
vec2 espelho(vec2 p) { return abs(mod(p, 2.0) - 1.0); }
float luz(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }

void fragment() {
	vec2 p = floor(pos / 2.0) * 2.0;
	float n = ruido(p / 90.0) * 0.65 + ruido(p / 23.0) * 0.35;
	float fino = ruido(p / 9.0);
	vec3 c = texture(mapa, (p + vec2(n - 0.5, fino - 0.5) * vec2(34.0, 26.0)) / tam).rgb;
	float x = p.x + (n - 0.5) * 90.0 + (fino - 0.5) * 30.0;
	float curva = sin(p.y / 210.0) * 75.0; // a cor muda na margem do rio, não no meio dele
	vec3 lim = vec3(limites.x + curva + 150.0, limites.y, limites.z + curva - 105.0);

	vec3 escuro, medio, claro, trilha, funda, rasa, espuma;
	float g = luz(texture(grama, p / 2.0 / vec2(textureSize(grama, 0))).rgb);
	float d;
	if (x < lim.x) {
		escuro = vec3(0.07, 0.26, 0.31); medio = vec3(0.10, 0.36, 0.38); claro = vec3(0.17, 0.47, 0.44);
		trilha = vec3(0.60, 0.52, 0.66); funda = vec3(0.10, 0.13, 0.42); rasa = vec3(0.16, 0.36, 0.72); espuma = vec3(0.55, 0.95, 1.0);
		d = (g - 0.33) * 3.2;
	} else if (x < lim.y) {
		escuro = vec3(0.44, 0.24, 0.13); medio = vec3(0.60, 0.36, 0.15); claro = vec3(0.75, 0.50, 0.21);
		trilha = vec3(0.50, 0.28, 0.27); funda = vec3(0.52, 0.09, 0.04); rasa = vec3(0.92, 0.33, 0.06); espuma = vec3(1.0, 0.87, 0.35);
		d = (g - 0.33) * 3.2;
	} else if (x < lim.z) {
		escuro = vec3(0.17, 0.14, 0.29); medio = vec3(0.24, 0.20, 0.38); claro = vec3(0.32, 0.28, 0.48);
		trilha = vec3(0.47, 0.42, 0.62); funda = vec3(0.15, 0.07, 0.34); rasa = vec3(0.36, 0.18, 0.68); espuma = vec3(0.90, 0.68, 1.0);
		d = (luz(texture(caverna, espelho(p / 240.0)).rgb) - 0.32) * 1.9;
	} else {
		escuro = vec3(0.05, 0.08, 0.10); medio = vec3(0.08, 0.13, 0.15); claro = vec3(0.13, 0.20, 0.21);
		trilha = vec3(0.27, 0.32, 0.31); funda = vec3(0.01, 0.17, 0.17); rasa = vec3(0.03, 0.46, 0.40); espuma = vec3(0.62, 1.0, 0.82);
		d = (luz(texture(caverna, espelho(p / 240.0)).rgb) - 0.32) * 1.9;
	}
	// manchas em degraus, como pintura de pixel
	float m = floor((n * 0.75 + ruido(p / 260.0 + 7.0) * 0.5) * 7.0) / 7.0;
	vec3 cor = m < 0.5 ? mix(escuro, medio, clamp((m - 0.2) / 0.3, 0.0, 1.0)) : mix(medio, claro, clamp((m - 0.5) / 0.4, 0.0, 1.0));
	cor *= 1.0 + clamp(d, x < lim.y ? -0.1 : -0.35, 0.4);
	if (x > lim.z && ruido(p / 150.0 + 31.0) > 0.62) cor = mix(cor, texture(osso, espelho(p / 240.0)).rgb * vec3(0.42, 0.56, 0.54), 0.75);

	// trilha
	if (c.r > 0.5) {
		float t = luz(texture(caverna, espelho(p / 240.0 + 0.3)).rgb) - 0.36;
		cor = trilha * (0.92 + t * 1.1 + (fino - 0.5) * 0.16);
		if (c.r < 0.57) cor *= 0.72;
	} else if (c.r > 0.44) cor *= 0.8;

	// pisos de laje (vila, arenas e ruínas)
	if (c.b > 0.5 && (n > 0.27 || c.b > 0.75)) {
		vec3 l = texture(laje, p / 244.0).rgb;
		cor = l * (x < lim.x ? vec3(1.5, 1.75, 2.1) : (x < lim.z ? vec3(1.65, 1.45, 2.35) : vec3(0.95, 1.4, 1.4)));
		if (c.b < 0.56) cor *= 0.6;
	}

	// água, brasa e almas
	if (c.g > 0.42) {
		if (c.g < 0.5) cor = mix(cor, medio, 0.5) * (c.g < 0.455 ? 1.3 : 0.55);
		else {
			float lava = (x > lim.x && x < lim.y) ? 0.35 : 1.0;
			vec2 q = p / 46.0;
			float w = ruido(q + vec2(TIME * 0.22, TIME * 0.13) * lava) * 0.6 + ruido(q * 1.9 - vec2(TIME * 0.17, TIME * 0.21) * lava) * 0.4;
			float veio = abs(w - 0.5);
			cor = mix(rasa, funda, clamp((c.g - 0.5) * 3.2, 0.0, 1.0));
			cor = mix(cor, rasa * 1.12, step(veio, 0.075) * 0.75);
			cor = mix(cor, espuma, step(veio, 0.022) * 0.85);
			float norte = texture(mapa, (p + vec2(n - 0.5, fino - 0.5) * vec2(34.0, 26.0) - vec2(0.0, 18.0)) / tam).g;
			if (norte < 0.5) cor = escuro * 0.55; // barranco
			else if (c.g < 0.53 + 0.012 * sin(TIME * 1.6 + n * 20.0)) cor = espuma;
		}
	}
	COLOR = vec4(cor, 1.0);
}
