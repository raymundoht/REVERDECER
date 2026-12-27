shader_type sky;
render_mode use_debanding;

uniform vec3 vertical_local = vec3(0.0, 1.0, 0.0);
uniform float mezcla_espacio = 0.0;
uniform vec3 direccion_sol = vec3(0.0, 0.94, -0.33);

/* Planetas lejanos (maximo 6). Direcciones unitarias en espacio mundo; tamanos en grados de diametro. */
uniform vec3 planeta_dir[6];
uniform float planeta_tamano[6];
uniform vec3 planeta_color[6];
uniform int planeta_con_anillo[6];
uniform float planeta_anillo_ri[6];
uniform float planeta_anillo_re[6];
uniform vec3 planeta_color_anillo[6];
uniform float planeta_inclinacion_anillo[6];
uniform float planeta_apertura_anillo[6];

/* Estrellas */
uniform float estrellas_densidad = 1.0;
uniform vec3 estrellas_calido = vec3(1.0, 0.88, 0.72);
uniform vec3 estrellas_blanco = vec3(0.95, 0.97, 1.0);
uniform vec3 estrellas_azul = vec3(0.62, 0.82, 1.0);

const int MAX_PLANETAS = 6;
const float INV_PI_4 = 1.27323954;

vec3 srgb_a_lineal(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

/* Hash estable sin funciones trigonometricas (sin bandas en GPU movil/M1). */
vec3 hash33(vec3 p3) {
	p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yxz + 33.33);
	return fract((p3.xxy + p3.yxx) * p3.zyx);
}

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

float giroide(vec3 p) {
	return dot(sin(p), cos(p.yzx));
}

vec3 color_estrella(float h, vec3 calido_lin, vec3 blanco_lin, vec3 azul_lin) {
	if (h < 0.30) {
		return mix(blanco_lin, calido_lin, smoothstep(0.0, 0.30, h));
	}
	if (h < 0.68) {
		return blanco_lin;
	}
	return mix(blanco_lin, azul_lin, smoothstep(0.68, 1.0, h));
}

/* Proyeccion equiangular sobre cubo para evitar distorsion en esquinas y costuras. */
void proyectar_cubo(vec3 d, out vec2 st, out float cara) {
	vec3 ad = abs(d);
	vec2 uv;
	if (ad.x >= ad.y && ad.x >= ad.z) {
		cara = d.x > 0.0 ? 0.0 : 1.0;
		uv = vec2(d.z, d.y) / ad.x;
	} else if (ad.y >= ad.z) {
		cara = d.y > 0.0 ? 2.0 : 3.0;
		uv = vec2(d.x, d.z) / ad.y;
	} else {
		cara = d.z > 0.0 ? 4.0 : 5.0;
		uv = vec2(d.x, d.y) / ad.z;
	}
	st = atan(uv) * INV_PI_4;
}

/* Capa de estrellas puntuales (1 a 2.5 px) con filtro anti-parpadeo y posicion aleatoria. */
vec3 capa_estrellas(
	vec3 dir_rot,
	float escala,
	float prob,
	float r_min_px,
	float r_max_px,
	float intensidad,
	float con_halo,
	float ang_px,
	float semilla_capa,
	vec3 calido_lin,
	vec3 blanco_lin,
	vec3 azul_lin
) {
	vec2 st;
	float cara;
	proyectar_cubo(dir_rot, st, cara);
	vec2 p = st * escala;
	vec2 celda = floor(p);
	vec2 local = fract(p);

	vec3 clave = vec3(celda, cara * 13.0 + semilla_capa);
	float h_pres = hash13(clave);
	if (h_pres > clamp(prob, 0.0, 0.85)) {
		return vec3(0.0);
	}

	vec3 h = hash33(clave + vec3(7.13, 19.41, 3.77));
	float h_col = hash13(clave + vec3(41.2, 11.7, 29.3));

	/* Margen amplio dentro de la celda para no cortar el halo y romper cualquier rejilla. */
	vec2 pos = mix(vec2(0.23), vec2(0.77), h.xy);
	float dist = length(local - pos);

	/* Tamano de 1 pixel en unidades de celda (continuo en toda la esfera).
	   Minimo sigma >= 0.68 px para eliminar cualquier parpadeo al girar la camara. */
	float px = ang_px * escala * INV_PI_4;
	float r_px = mix(r_min_px, r_max_px, h.z * h.z);
	float sigma = clamp(r_px * px * 0.56, px * 0.68, 0.15);

	float nucleo = exp(-(dist * dist) / max(sigma * sigma, 1e-6));
	float halo = 0.0;
	if (con_halo > 0.5) {
		float sigma_h = min(sigma * 2.5, 0.20);
		halo = exp(-(dist * dist) / max(sigma_h * sigma_h, 1e-6)) * 0.18 * h.z;
	}

	float lum = mix(0.24, 1.0, pow(h.z, 2.1)) * intensidad;
	vec3 col = color_estrella(h_col, calido_lin, blanco_lin, azul_lin);
	vec3 col_nucleo = mix(col, vec3(1.0), 0.30 * h.z);
	return (col_nucleo * nucleo + col * halo) * lum;
}

vec3 evaluar_espacio(vec3 d, float ang_px) {
	/* Fondo casi negro azulado (#07060F a #120C22 en sRGB -> lineal). */
	vec3 polo_gal = normalize(vec3(0.56, 0.72, 0.41));
	float lat_gal = dot(d, polo_gal);
	float banda = exp(-lat_gal * lat_gal * 14.0);
	float nucleo_gal = exp(-lat_gal * lat_gal * 40.0);

	float n1 = giroide(d * 3.1) * 0.5 + 0.5;
	float n2 = giroide(d * 6.8 + vec3(2.4, 1.7, 3.1) + n1 * 0.9) * 0.5 + 0.5;
	float n3 = giroide(d * 13.5 + vec3(5.1, 3.6, 1.8) + n2 * 0.7) * 0.5 + 0.5;
	float nube = n1 * 0.52 + n2 * 0.33 + n3 * 0.15;

	vec3 vacio = vec3(0.0020, 0.0016, 0.0048);
	vec3 indigo = vec3(0.0058, 0.0036, 0.0148);
	vec3 espacio = mix(vacio, indigo, clamp(banda * 0.65 + n1 * 0.35, 0.0, 1.0));

	/* Via Lactea tenue con grieta oscura sutil. */
	float grieta = exp(-lat_gal * lat_gal * 92.0) * smoothstep(0.36, 0.78, n2);
	vec3 via_lactea = vec3(0.011, 0.010, 0.022) * banda * (0.45 + 0.85 * nube);
	via_lactea += vec3(0.012, 0.007, 0.020) * nucleo_gal * (1.0 - 0.60 * grieta);
	espacio += via_lactea;

	/* Nebulosa violeta muy sutil. */
	float neb = pow(smoothstep(0.45, 0.88, nube), 2.2) * (0.30 + 0.70 * banda);
	espacio += vec3(0.019, 0.005, 0.034) * neb;

	/* Tres capas de estrellas con rotaciones distintas para evitar cualquier rejilla. */
	if (estrellas_densidad > 0.001) {
		vec3 calido_lin = srgb_a_lineal(estrellas_calido);
		vec3 blanco_lin = srgb_a_lineal(estrellas_blanco);
		vec3 azul_lin = srgb_a_lineal(estrellas_azul);
		float dens = max(estrellas_densidad, 0.0);

		const mat3 rot1 = mat3(
			vec3( 0.8660,  0.3536, -0.3536),
			vec3(-0.4330,  0.8839, -0.1768),
			vec3( 0.2500,  0.3062,  0.9186)
		);
		const mat3 rot2 = mat3(
			vec3( 0.3612, -0.8480,  0.3879),
			vec3( 0.8965,  0.4226,  0.1328),
			vec3(-0.2564,  0.3125,  0.9126)
		);
		const mat3 rot3 = mat3(
			vec3(-0.5736,  0.2962,  0.7638),
			vec3( 0.7891,  0.4514,  0.4166),
			vec3(-0.2215,  0.8419, -0.4922)
		);

		float boost_gal = 1.0 + banda * 0.80;
		/* Capa fina densa (estrellas debiles ~1.1-1.4 px). */
		espacio += capa_estrellas(
			rot1 * d, 52.0, 0.16 * dens * boost_gal, 1.15, 1.40, 0.56, 0.0, ang_px, 1.0,
			calido_lin, blanco_lin, azul_lin
		);
		/* Capa media (~1.3-1.9 px). */
		espacio += capa_estrellas(
			rot2 * d, 32.0, 0.14 * dens * (1.0 + banda * 0.35), 1.30, 1.90, 1.02, 0.0, ang_px, 29.0,
			calido_lin, blanco_lin, azul_lin
		);
		/* Capa brillante (~1.5-2.4 px con leve halo). */
		espacio += capa_estrellas(
			rot3 * d, 18.0, 0.11 * dens, 1.50, 2.40, 1.70, 1.0, ang_px, 67.0,
			calido_lin, blanco_lin, azul_lin
		);
	}
	return espacio;
}

void sky() {
	vec3 arriba = normalize(vertical_local);
	float altura = dot(EYEDIR, arriba);

	/* ----- Cielo base desde el suelo (conservado exactamente igual) ----- */
	float cielo_base = smoothstep(-0.12, 0.32, altura);
	vec3 color_suelo = vec3(0.34, 0.19, 0.16);
	vec3 color_horizonte = vec3(0.86, 0.66, 0.70);
	vec3 color_cenit = vec3(0.42, 0.34, 0.60);
	vec3 dia = mix(color_suelo, color_horizonte, smoothstep(-0.38, 0.02, altura));
	dia = mix(dia, color_cenit, cielo_base);

	/* En el pase de cubemap (radiancia) solo devolvemos el cielo base para no
	   alterar la iluminacion ambiente ni repetir estrellas/planetas. */
	if (AT_CUBEMAP_PASS) {
		COLOR = dia;
	} else {
		float trans = clamp(mezcla_espacio, 0.0, 1.0);
		float ang_px = max(0.5 * (length(dFdx(EYEDIR)) + length(dFdy(EYEDIR))), 0.0005);

		/* Evaluamos el espacio solo cuando empieza la transicion para ahorrar GPU a pie. */
		vec3 fondo = dia;
		if (trans > 0.001) {
			vec3 espacio = evaluar_espacio(EYEDIR, ang_px);
			fondo = mix(dia, espacio, trans);
		}

		/* Bruma atmosferica del horizonte (desaparece en el espacio). */
		float bruma_suelo = smoothstep(-0.04, 0.15, altura);
		float vis_horizonte = mix(bruma_suelo, 1.0, trans);

		/* Direccion hacia el sol: parte del sol de la escena, con leve desplazamiento
		   estable para que los planetas muestren fase iluminada en 3D con claridad
		   tanto desde el suelo como desde el espacio. */
		vec3 sol_escena = normalize(direccion_sol);
		vec3 sol_suelo = normalize(sol_escena + vec3(-0.32, -0.20, 0.76));
		vec3 sol_espacio = normalize(vec3(0.54, 0.46, 0.70));
		vec3 sol_dir = normalize(mix(sol_suelo, sol_espacio, trans));

		vec3 resultado = fondo;

		/* ----- Planetas y lunas lejanas ----- */
		for (int i = 0; i < MAX_PLANETAS; i++) {
			float diam_grados = planeta_tamano[i];
			if (diam_grados <= 0.01) {
				continue;
			}
			vec3 cdir = normalize(planeta_dir[i]);
			float b = dot(EYEDIR, cdir);
			if (b <= 0.0) {
				continue;
			}

			float ang_r = radians(diam_grados * 0.5);
			float r_esfera = sin(ang_r);
			bool tiene_anillo = planeta_con_anillo[i] == 1;
			float re_mult = tiene_anillo ? max(planeta_anillo_re[i], 1.5) : 1.0;
			float ang_limite = ang_r * (re_mult + 0.15) + ang_px * 3.0;
			if (b < cos(min(ang_limite, 1.50))) {
				continue;
			}

			/* Base ortonormal local del planeta (derecha/arriba en el cielo). */
			vec3 ref_up = abs(cdir.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
			vec3 eje_x = normalize(cross(cdir, ref_up));
			vec3 eje_y = cross(eje_x, cdir);

			/* Orientacion del anillo (y eje de rotacion del planeta). */
			float giro = planeta_inclinacion_anillo[i];
			float apertura = clamp(planeta_apertura_anillo[i], 0.12, 1.15);
			vec3 eje_p;
			vec3 ring_n = vec3(0.0, 1.0, 0.0);
			if (tiene_anillo) {
				vec3 v_roll = -eje_x * sin(giro) + eje_y * cos(giro);
				ring_n = normalize(v_roll * cos(apertura) + cdir * sin(apertura));
				eje_p = ring_n;
			} else {
				float tilt = 0.25 + float(i) * 0.55;
				eje_p = normalize(eje_y * cos(tilt) + eje_x * sin(tilt) + cdir * 0.15);
			}

			/* Interseccion exacta rayo-esfera (sin cancelacion numerica). */
			float d_sin = length(EYEDIR - cdir * b);
			float aa_esfera = max(ang_px * 1.2, 0.0007);
			float alfa_disco = 1.0 - smoothstep(r_esfera - aa_esfera, r_esfera + aa_esfera, d_sin);
			float t_planeta = 10.0;
			if (d_sin < r_esfera + aa_esfera) {
				float h_esf = sqrt(max(0.0, r_esfera * r_esfera - min(d_sin, r_esfera) * min(d_sin, r_esfera)));
				t_planeta = b - h_esf;
			}

			/* Interseccion exacta rayo-plano para el anillo 3D en perspectiva. */
			float alfa_anillo = 0.0;
			float t_anillo = 20.0;
			vec3 col_anillo = vec3(0.0);
			if (tiene_anillo) {
				float denom = dot(EYEDIR, ring_n);
				if (abs(denom) > 0.001) {
					float ta = dot(cdir, ring_n) / denom;
					if (ta > 0.0) {
						vec3 p_anillo = EYEDIR * ta - cdir;
						float r_rel = length(p_anillo) / r_esfera;
						float ri = max(planeta_anillo_ri[i], 1.15);
						float re = max(planeta_anillo_re[i], ri + 0.2);
						float aa_r = clamp(ang_px / max(r_esfera * abs(denom), 0.0015), 0.012, 0.09);
						float masc_anillo = smoothstep(ri - aa_r, ri + aa_r, r_rel)
							* (1.0 - smoothstep(re - aa_r, re + aa_r, r_rel));
						if (masc_anillo > 0.001) {
							t_anillo = ta;
							float u_r = clamp((r_rel - ri) / max(re - ri, 0.01), 0.0, 1.0);
							float surcos = 0.60
								+ 0.22 * sin(u_r * 24.0)
								+ 0.12 * sin(u_r * 52.0 + 1.2)
								+ 0.07 * cos(u_r * 82.0);
							float brecha = 1.0 - 0.68 * exp(-pow((u_r - 0.62) / 0.040, 2.0));
							float perfil = smoothstep(0.0, 0.12, u_r) * (1.0 - smoothstep(0.84, 1.0, u_r));
							/* Sombra del planeta proyectada sobre la parte trasera del anillo. */
							float proj_sol = dot(p_anillo, sol_dir);
							float sombra_p = 1.0;
							if (proj_sol < 0.0) {
								float dist_eje = length(p_anillo - sol_dir * proj_sol);
								sombra_p = mix(0.24, 1.0, smoothstep(r_esfera * 0.92, r_esfera * 1.08, dist_eje));
							}
							vec3 base_anillo = srgb_a_lineal(planeta_color_anillo[i]);
							vec3 crema_clara = mix(base_anillo, vec3(0.98, 0.84, 0.66), 0.32);
							vec3 tono_anillo = mix(base_anillo * 0.88, crema_clara * 1.10, u_r);
							float luz_anillo = (0.78 + 0.36 * max(abs(dot(ring_n, sol_dir)), 0.30)) * sombra_p;
							col_anillo = tono_anillo * luz_anillo;
							float opacidad_anillo = mix(0.70, 0.88, trans);
							alfa_anillo = masc_anillo * clamp(surcos * brecha * perfil, 0.0, 1.0)
								* opacidad_anillo * vis_horizonte;
						}
					}
				}
			}

			if (alfa_disco <= 0.001 && alfa_anillo <= 0.001) {
				continue;
			}

			/* 1) Parte del anillo que queda DETRAS del planeta. */
			if (alfa_anillo > 0.001 && t_anillo >= t_planeta) {
				resultado = mix(resultado, col_anillo, alfa_anillo);
			}

			/* 2) Esfera del planeta sombreada con bandas/manchas y brillo atmosferico. */
			if (alfa_disco > 0.001) {
				vec3 p_esf = EYEDIR * t_planeta - cdir;
				vec3 normal = normalize(p_esf);

				/* Coordenadas locales en la esfera para bandas suaves y manchas. */
				vec3 eje_t1 = normalize(cross(eje_p, cdir));
				vec3 eje_t2 = cross(eje_p, eje_t1);
				float lat = dot(normal, eje_p);
				float lon1 = dot(normal, eje_t1);
				float lon2 = dot(normal, eje_t2);

				float ond = 0.09 * sin(lon1 * 5.0 + float(i) * 2.3) * cos(lon2 * 5.0 - float(i) * 1.1);
				float lat_p = lat + ond;
				float b1 = sin(lat_p * 11.5 + float(i) * 1.7) * 0.5 + 0.5;
				float b2 = sin(lat_p * 24.0 - float(i) * 2.9 + ond * 4.0) * 0.5 + 0.5;
				float manchas = (sin(lon1 * 6.5 + lat * 4.5 + float(i) * 3.7)
					* cos(lon2 * 6.5 - lat * 5.2 + float(i))) * 0.5 + 0.5;

				float peso_bandas = tiene_anillo ? 0.90 : smoothstep(4.2, 9.2, diam_grados);
				float patron = mix(manchas, b1 * 0.62 + b2 * 0.38, peso_bandas);
				float fuerza_patron = tiene_anillo ? 1.0 : mix(0.42, 0.92, smoothstep(2.5, 8.0, diam_grados));
				patron = mix(0.55, patron, fuerza_patron);

				/* Paleta pastel suave (evita saturacion excesiva en lineal) con bandas claras y oscuras. */
				vec3 col_base = srgb_a_lineal(planeta_color[i]);
				vec3 col_pastel = mix(col_base, vec3(dot(col_base, vec3(0.30, 0.59, 0.11))), 0.14);
				vec3 col_claro = mix(col_pastel * 1.15, vec3(0.95, 0.80, 0.72), tiene_anillo ? 0.30 : 0.15);
				vec3 col_oscuro = col_pastel * vec3(0.68, 0.64, 0.80);
				vec3 albedo = mix(col_oscuro, col_claro, patron);

				/* Sombra sutil del anillo sobre el planeta. */
				float sombra_anillo = 1.0;
				if (tiene_anillo) {
					float d_s = dot(sol_dir, ring_n);
					if (abs(d_s) > 0.01) {
						float t_rs = -dot(p_esf, ring_n) / d_s;
						if (t_rs > 0.0) {
							float r_s = length(p_esf + sol_dir * t_rs) / r_esfera;
							float en_anillo = smoothstep(planeta_anillo_ri[i] - 0.04, planeta_anillo_ri[i] + 0.04, r_s)
								* (1.0 - smoothstep(planeta_anillo_re[i] - 0.04, planeta_anillo_re[i] + 0.04, r_s));
							sombra_anillo = 1.0 - en_anillo * 0.32;
						}
					}
				}

				/* Iluminacion solar suave + terminador con contraste mayor en el espacio. */
				float ndotl = dot(normal, sol_dir);
				float luz_dia = smoothstep(-0.34, 0.78, ndotl);
				float luz_espacio = smoothstep(-0.14, 0.82, ndotl);
				float luz = mix(luz_dia, luz_espacio, trans) * sombra_anillo;

				/* Brillo atmosferico leve en el borde iluminado (Fresnel). */
				float ndotv = max(0.0, dot(normal, -EYEDIR));
				float fresnel = pow(1.0 - ndotv, 2.7);
				float borde_luz = smoothstep(-0.22, 0.60, ndotl);
				vec3 brillo_borde = mix(col_claro, vec3(1.0, 0.92, 0.90), 0.50) * fresnel * borde_luz * 0.40;

				/* Desde el suelo: lado en sombra se funde con el cielo y se atenua hacia el horizonte.
				   En el espacio: disco opaco con lado nocturno oscuro y mayor contraste. */
				vec3 planeta_dia = mix(albedo * 0.78, albedo * 1.08 + vec3(0.06, 0.04, 0.03), luz) + brillo_borde;
				float opacidad_dia = clamp(0.10 + 0.80 * luz + fresnel * borde_luz * 0.22, 0.0, 0.90) * bruma_suelo;

				vec3 planeta_esp = albedo * (0.045 + 1.10 * luz) + brillo_borde * 1.10;

				vec3 col_planeta = mix(planeta_dia, planeta_esp, trans);
				float opacidad_planeta = mix(opacidad_dia, 1.0, trans) * alfa_disco;

				resultado = mix(resultado, col_planeta, opacidad_planeta);
			}

			/* 3) Parte del anillo que pasa POR DELANTE del planeta. */
			if (alfa_anillo > 0.001 && t_anillo < t_planeta) {
				resultado = mix(resultado, col_anillo, alfa_anillo);
			}
		}

		COLOR = resultado;
	}
}
