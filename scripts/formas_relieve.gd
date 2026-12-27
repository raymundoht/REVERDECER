class_name FormasRelieve
extends RefCounted
## Evalua la altura exacta de montanas con aristas, mesetas escalonadas y canones.


static func evaluar_montana(d: Vector3, m: Dictionary, radio_planeta: float) -> float:
	var centro: Vector3 = m["centro"] as Vector3
	var coseno: float = d.dot(centro)
	if coseno <= (m["cos_alcance"] as float):
		return 0.0
	var tang: Vector3 = d - centro * coseno
	var t_len: float = tang.length()
	if t_len < 0.00001:
		return m["altura"] as float
	var escala: float = acos(clampf(coseno, -1.0, 1.0)) * radio_planeta / t_len
	var lx: float = tang.dot(m["eje_u"] as Vector3) * escala / (m["elongacion"] as float)
	var ly: float = tang.dot(m["eje_v"] as Vector3) * escala
	var theta: float = atan2(ly, lx)
	var k: float = float(m["aristas"] as int)
	var a1: float = absf(sin(0.5 * k * theta + (m["fase"] as float)))
	var a2: float = absf(sin(0.5 * maxf(k - 1.0, 2.0) * theta + (m["fase2"] as float)))
	var amp: float = m["amp_arista"] as float
	var radio_ang: float = (m["radio_base"] as float) * (0.90 + amp * (1.0 - a1) + 0.02 * (1.0 - a2))
	var t: float = sqrt(lx * lx + ly * ly) / radio_ang
	if t >= 1.0:
		return 0.0
	var s: float = (sqrt(t * t + 0.0020) - 0.044721) / 0.956278
	var perfil: float = (0.91 - s) / 0.91 if s <= 0.82 else (0.09 / 0.91) * pow((1.0 - s) / 0.18, 2.0)
	return (m["altura"] as float) * maxf(perfil, 0.0)


static func evaluar_meseta(d: Vector3, ms: Dictionary, radio_planeta: float) -> float:
	var centro: Vector3 = ms["centro"] as Vector3
	var coseno: float = d.dot(centro)
	if coseno <= (ms["cos_alcance"] as float):
		return 0.0
	var tang: Vector3 = d - centro * coseno
	var t_len: float = tang.length()
	if t_len < 0.00001:
		return ms["altura"] as float
	var escala: float = acos(clampf(coseno, -1.0, 1.0)) * radio_planeta / t_len
	var lx: float = tang.dot(ms["eje_u"] as Vector3) * escala / (ms["elongacion"] as float)
	var ly: float = tang.dot(ms["eje_v"] as Vector3) * escala
	var theta: float = atan2(ly, lx)
	var fase: float = ms["fase"] as float
	var r_mod: float = 1.0 + 0.045 * cos(5.0 * theta + fase) + 0.025 * sin(3.0 * theta - fase)
	var re: float = sqrt(lx * lx + ly * ly) / r_mod
	var dif_ang: float = absf(wrapf(theta - (ms["angulo_subida"] as float), -PI, PI))
	var m_pared: float = lerpf(0.52, 0.30, suave(0.80, 0.22, dif_ang))
	var altura: float = ms["altura"] as float
	var r_cima: float = ms["radio_cima"] as float
	if (ms["escalones"] as int) <= 1:
		return altura * rampa_c1((re - r_cima) * m_pared / altura)
	var h_baja: float = altura * 0.54
	var h_alta: float = altura - h_baja
	var r_bajo: float = r_cima + h_alta / m_pared + 9.5
	return h_alta * rampa_c1((re - r_cima) * m_pared / h_alta) + h_baja * rampa_c1((re - r_bajo) * m_pared / h_baja)


static func evaluar_canon(d: Vector3, c: Dictionary, radio_planeta: float) -> float:
	if d.dot(c["centro"] as Vector3) <= (c["cos_alcance"] as float):
		return 0.0
	var proj: Vector2 = distancia_eje_canon(d, c["puntos"] as PackedVector3Array, radio_planeta)
	var ancho_f: float = c["ancho_fondo"] as float
	var ancho_t: float = c["ancho_talud"] as float
	if proj.x >= ancho_f + ancho_t:
		return 0.0
	var extremos: float = suave(0.0, 0.18, proj.y) * suave(0.0, 0.18, 1.0 - proj.y)
	var perfil: float = 1.0 if proj.x <= ancho_f else rampa_c1((proj.x - ancho_f) / ancho_t)
	return -(c["profundidad"] as float) * extremos * perfil


static func distancia_eje_canon(d: Vector3, puntos: PackedVector3Array, radio_planeta: float) -> Vector2:
	var dist_min: float = INF
	var u_mejor: float = 0.0
	var segs: int = puntos.size() - 1
	for i: int in segs:
		var a: Vector3 = puntos[i]
		var ab: Vector3 = puntos[i + 1] - a
		var t: float = clampf((d - a).dot(ab) / maxf(ab.length_squared(), 0.00001), 0.0, 1.0)
		var cercano: Vector3 = (a + ab * t).normalized()
		var dist: float = acos(clampf(d.dot(cercano), -1.0, 1.0)) * radio_planeta
		if dist < dist_min:
			dist_min = dist
			u_mejor = (float(i) + t) / float(segs)
	return Vector2(dist_min, u_mejor)


static func suave(a: float, b: float, x: float) -> float:
	var t: float = clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func rampa_c1(s: float) -> float:
	if s <= 0.0:
		return 1.0
	if s >= 1.0:
		return 0.0
	const W: float = 0.10
	const M: float = 1.0 / (1.0 - W)
	if s < W:
		return 1.0 - 0.5 * (M / W) * s * s
	if s > 1.0 - W:
		var u: float = 1.0 - s
		return 0.5 * (M / W) * u * u
	return 1.0 - M * (s - 0.5 * W)


static func max_suave(a: float, b: float, k: float) -> float:
	var h: float = maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25
