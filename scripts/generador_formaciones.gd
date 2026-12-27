class_name GeneradorFormaciones
extends RefCounted
## Orquesta la generacion determinista de la formacion inicial, arcos y rocas.

const TipoDatos = preload("res://scripts/datos_formaciones.gd")
const TipoRegistro = preload("res://scripts/registro_formacion.gd")
const TipoReglas = preload("res://scripts/reglas_colocacion_formaciones.gd")
const Mallas = preload("res://scripts/generador_mallas_formaciones.gd")
const RocasRelieve = preload("res://scripts/generador_rocas_relieve.gd")
const ORO: float = 0.61803398875


static func generar(planeta: Node3D, nave: Node3D, datos: TipoDatos, metricas: Array[Dictionary]) -> Array[TipoRegistro]:
	var reglas := TipoReglas.new()
	reglas.configurar(planeta, nave, datos)
	var rng := RandomNumberGenerator.new()
	rng.seed = datos.semilla * 733 + 19
	var lista: Array[TipoRegistro] = []
	var arco_hero: TipoRegistro = _agregar_formacion_inicio(reglas, datos, metricas, rng, lista)
	_agregar_arcos_planeta(reglas, datos, rng, lista, 1 if arco_hero != null else 0)
	RocasRelieve.agregar_crestas(reglas, datos, metricas, rng, lista)
	RocasRelieve.agregar_riscos(reglas, datos, metricas, rng, lista)
	RocasRelieve.agregar_grupos(reglas, datos, metricas, rng, lista)
	RocasRelieve.agregar_rocas_sueltas(reglas, datos, metricas, rng, lista)
	for i: int in lista.size():
		lista[i].id = i
	return lista


static func _agregar_formacion_inicio(
	reglas: TipoReglas, datos: TipoDatos, metricas: Array[Dictionary],
	rng: RandomNumberGenerator, lista: Array[TipoRegistro]
) -> TipoRegistro:
	var mejor: Dictionary = {}
	var mejor_costo: float = INF
	var esc: float = clampf(datos.altura_arco_inicio / Mallas.ALTURA_ARCO_BASE, 0.85, 1.42)
	for da: float in [0.0, -4.0, 4.0, -8.0, 8.0]:
		for dd: float in [0.0, -8.0, 8.0, -14.0, 14.0]:
			var dist: float = clampf(datos.distancia_arco_inicio + dd, 64.0, 114.0)
			var ang: float = deg_to_rad(datos.angulo_arco_inicio_grados + da)
			var dir_t := Vector3(sin(ang), 0.0, -cos(ang)).normalized()
			var cand: Vector3 = reglas.desplazar(Vector3.UP, dir_t, dist)
			var hacia_ini: Vector3 = (Vector3.UP - cand * cand.dot(Vector3.UP)).normalized()
			var marco: Basis = reglas.marco_hacia(cand, hacia_ini) * Basis(Quaternion(Vector3.UP, 0.28))
			var eval_a: Dictionary = _evaluar_arco(reglas, cand, marco, esc, lista, true)
			if eval_a.is_empty():
				continue
			var costo: float = (eval_a["desnivel"] as float) * 2.5 + absf(da) * 0.25 + absf(dd) * 0.06
			if costo < mejor_costo:
				mejor_costo = costo
				mejor = eval_a
	if mejor.is_empty():
		return null
	var arco: TipoRegistro = _crear_registro_arco(mejor, esc, 0, true, reglas.variar_color(datos.color_arenisca, rng))
	lista.append(arco)
	var flancos: Array[Array] = [
		[-14.5 * esc, -2.5, 11.4], [-21.0 * esc, 2.5, 9.2],
		[14.5 * esc, -3.5, 9.8], [-16.0 * esc, -12.0, 10.6],
		[-11.5 * esc, -16.5, 8.8], [18.0 * esc, -11.5, 9.0],
	]
	var colocados_hero: int = 0
	for k: int in flancos.size():
		if colocados_hero >= 3:
			break
		var f: Array = flancos[k] as Array
		var vx: float = f[0] as float
		var vz: float = f[1] as float
		var dir_f: Vector3 = reglas.desplazar(arco.direccion, arco.orientacion.x * vx + arco.orientacion.z * vz, Vector2(vx, vz).length())
		var h_r: float = f[2] as float
		var var_id: int = Mallas.indice_variante(Mallas.CAT_RISCO, k)
		var esc_r := Vector3(h_r * 0.86, h_r, h_r * 0.78)
		var r_h: float = (metricas[var_id]["radio_xz"] as float) * maxf(esc_r.x, esc_r.z)
		if not reglas.punto_despejado(dir_f, r_h):
			continue
		var ap: Dictionary = reglas.muestrear_apoyo(dir_f)
		var mr: Basis = reglas.marco_orientado(dir_f, ap["normal"] as Vector3, 0.20, rng.randf_range(-PI, PI))
		var r_ancla: float = reglas.radio_minimo_borde(dir_f, mr, r_h * 0.70)
		var col: Color = datos.color_arenisca if colocados_hero != 1 else datos.color_roca_terracota
		var reg := RocasRelieve.crear_solido(TipoRegistro.TIPO_RISCO, var_id, true, reglas.centro + dir_f * r_ancla, dir_f, mr, esc_r, r_h, h_r, reglas.variar_color(col, rng))
		reg.es_hero = true
		lista.append(reg)
		colocados_hero += 1
	return arco


static func _agregar_arcos_planeta(reglas: TipoReglas, datos: TipoDatos, rng: RandomNumberGenerator, lista: Array[TipoRegistro], existentes: int) -> void:
	var objetivo: int = clampi(datos.cantidad_arcos, 8, 12)
	var creados: int = existentes
	var anclas: int = maxi(objetivo - existentes, 1)
	for i: int in anclas:
		var y_base: float = 0.72 - 1.44 * (float(i) + 0.5) / float(anclas)
		var ang_base: float = TAU * fmod(float(i) * ORO + 0.21, 1.0)
		var ancla_dir := Vector3(cos(ang_base) * sqrt(maxf(0.0, 1.0 - y_base * y_base)), y_base, sin(ang_base) * sqrt(maxf(0.0, 1.0 - y_base * y_base)))
		for intento: int in 90:
			var d: Vector3 = ancla_dir if intento == 0 else (reglas.desplazar(ancla_dir, reglas.dir_aleatoria(rng), rng.randf_range(35.0, 160.0)) if intento < 35 else reglas.dir_aleatoria(rng))
			var altura: float = rng.randf_range(11.8, 19.2)
			var esc: float = altura / Mallas.ALTURA_ARCO_BASE
			var marco: Basis = reglas.marco_orientado(d, d, 0.0, rng.randf_range(-PI, PI))
			var eval_a: Dictionary = _evaluar_arco(reglas, d, marco, esc, lista, false)
			if eval_a.is_empty():
				continue
			lista.append(_crear_registro_arco(eval_a, esc, creados % Mallas.CANTIDAD_ARCOS, false, reglas.variar_color(datos.color_arenisca, rng)))
			creados += 1
			break


static func _evaluar_arco(reglas: TipoReglas, dir: Vector3, marco: Basis, esc: float, lista: Array[TipoRegistro], es_hero: bool) -> Dictionary:
	var radio_arco: float = 12.8 * esc
	if not reglas.punto_despejado(dir, radio_arco, 3.0):
		return {}
	var d_izq: Vector3 = reglas.desplazar(dir, -marco.x, 8.2 * esc)
	var d_der: Vector3 = reglas.desplazar(dir, marco.x, 8.2 * esc)
	if not reglas.punto_despejado(d_izq, 4.4 * esc, 2.0) or not reglas.punto_despejado(d_der, 4.4 * esc, 2.0):
		return {}
	if not es_hero and not RocasRelieve.separado_de(dir, radio_arco + 14.0, lista, true, reglas, 120.0):
		return {}
	var ap_c: Dictionary = reglas.muestrear_apoyo(dir)
	var ap_i: Dictionary = reglas.muestrear_apoyo(d_izq)
	var ap_d: Dictionary = reglas.muestrear_apoyo(d_der)
	var pend_max: float = maxf(ap_c["pendiente"] as float, maxf(ap_i["pendiente"] as float, ap_d["pendiente"] as float))
	if pend_max > (19.0 if es_hero else 15.0):
		return {}
	var r_i: float = ap_i["radio"] as float
	var r_d: float = ap_d["radio"] as float
	var r_c: float = ap_c["radio"] as float
	var desnivel: float = absf(r_i - r_d)
	if desnivel > 2.1 or r_c - minf(r_i, r_d) > 1.3:
		return {}
	var r_ancla: float = minf(r_i, r_d) - 0.15
	var alto_hueco_real: float = (r_ancla + Mallas.ALTO_HUECO_ARCO_BASE * esc) - r_c
	var ancho_hueco_real: float = Mallas.ANCHO_HUECO_ARCO_BASE * esc
	if alto_hueco_real < 5.5 or ancho_hueco_real < 5.5:
		return {}
	return {
		"dir": dir, "marco": marco, "pos": reglas.centro + dir * r_ancla,
		"desnivel": desnivel, "ancho_hueco": ancho_hueco_real, "alto_hueco": alto_hueco_real,
	}


static func _crear_registro_arco(eval_a: Dictionary, esc: float, sub: int, es_hero: bool, color: Color) -> TipoRegistro:
	var r := TipoRegistro.new()
	r.tipo = TipoRegistro.TIPO_ARCO
	r.variante = Mallas.indice_variante(Mallas.CAT_ARCO, sub)
	r.es_grande = true
	r.es_hero = es_hero
	r.posicion = eval_a["pos"] as Vector3
	r.direccion = eval_a["dir"] as Vector3
	r.orientacion = eval_a["marco"] as Basis
	r.escala = Vector3.ONE * esc
	r.radio_huella = 12.8 * esc
	r.radio_envolvente = 16.5 * esc
	r.altura = Mallas.ALTURA_ARCO_BASE * esc
	r.ancho_hueco = eval_a["ancho_hueco"] as float
	r.alto_hueco = eval_a["alto_hueco"] as float
	r.color = color
	return r
