shader_type sky;
render_mode use_debanding;

uniform vec3 vertical_local = vec3(0.0, 1.0, 0.0);
uniform float mezcla_espacio : hint_range(0.0, 1.0) = 0.0;

void sky() {
	float altura = dot(EYEDIR, normalize(vertical_local));
	float cielo = smoothstep(-0.12, 0.32, altura);
	vec3 color_suelo = vec3(0.34, 0.19, 0.16);
	vec3 color_horizonte = vec3(0.86, 0.66, 0.70);
	vec3 color_cenit = vec3(0.42, 0.34, 0.60);
	vec3 dia = mix(color_suelo, color_horizonte, smoothstep(-0.38, 0.02, altura));
	dia = mix(dia, color_cenit, cielo);
	float estrellas_suaves = pow(max(0.0, sin(EYEDIR.x * 173.0) * sin(EYEDIR.y * 211.0) * sin(EYEDIR.z * 157.0)), 28.0);
	vec3 espacio = vec3(0.055, 0.025, 0.11) + vec3(0.12, 0.07, 0.20) * max(altura, 0.0);
	espacio += vec3(0.45, 0.38, 0.62) * estrellas_suaves * 0.35;
	COLOR = mix(dia, espacio, mezcla_espacio);
}
