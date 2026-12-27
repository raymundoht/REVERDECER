shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 color_punto : source_color = vec3(1.0, 0.8, 0.2);
uniform float distancia_inicio = 110.0;
uniform float distancia_fin = 145.0;
uniform float escala_minima = 0.7;
uniform float escala_maxima = 3.8;
uniform float factor_distancia = 0.0042;

void vertex() {
	if (length(MODEL_MATRIX[0].xyz) < 0.001) {
		VERTEX = vec3(0.0);
	} else {
		vec3 centro_instancia = MODEL_MATRIX[3].xyz;
		float distancia = distance(CAMERA_POSITION_WORLD, centro_instancia);
		float aparicion = smoothstep(distancia_inicio, distancia_fin, distancia);
		float escala = clamp(
			distancia * factor_distancia,
			escala_minima,
			escala_maxima
		) * aparicion;
		VERTEX *= escala;
		VERTEX.z += escala * 0.42;
	}
}

void fragment() {
	vec2 centrado = UV * 2.0 - 1.0;
	if (dot(centrado, centrado) > 1.0) {
		discard;
	}
	ALBEDO = color_punto;
}
