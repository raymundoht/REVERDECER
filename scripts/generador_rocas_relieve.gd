class_name GeneradorRocasRelieve
extends RefCounted
## Coloca crestas de cumbres, riscos en laderas/bordes, grupos y rocas sueltas.

const TipoDatos = preload("res://scripts/datos_formaciones.gd")
const TipoRegistro = preload("res://scripts/registro_formacion.gd")
const TipoReglas = preload("res://scripts/reglas_colocacion_formaciones.gd")
const Mallas = preload("res://scripts/generador_mallas_formaciones.gd")
const ORO: float = 0.61803398875


static func agregar_crestas(reglas: TipoReglas, datos: TipoDatos, metricas: Array[Dictionary], rng: RandomNumberGenerator, lista: Array[TipoRegistro]) -> void:
	var montanas: Array = (reglas.planeta.call("relieve") as RefCounted).call("montanas") as Array
	var meta: int = datos.cantidad_crestas
	var creadas: int = 0
	for m: Dictionary in montanas:
		var c: Vector3 = m["centro"] as Vector3
		var eu: Vector3 = m["eje_u"] as Vector3
		var ev: Vector3 = m["eje_v"] as Vector3
		var por_m: int = 6 if creadas < meta - 18 else 5
		var aristas: float = float(m.get("aristas", 4) as int)
		var fase: float = m.get("fase", 0.0) as float
		for k: int in por_m:
			if creadas >= meta:
				return
			var dist: float = rng.randf_range(1.0, 4.5) if k == 0 else (rng.randf_range(14.0, 24.0) if k <= 3 else rng.randf_range(24.0, 34.0))
			var ang: float = (TAU * float(k - 1) / maxf(aristas, 3.0) - fase) + rng.randf_range(-0.25, 0.25) if k > 0 else rng.randf_range(-PI, PI)
			var dir_c: Vector3 = reglas.desplazar(c, eu * cos(ang) + ev * sin(ang), dist)
			var h: float = rng.randf_range(10.5, 14.8) if k == 0 else rng.randf_range(7.2, 11.6)
			var var_id: int = Mallas.indice_variante(Mallas.CAT_CRESTA, creadas)
			var esc := Vector3(h * (1.12 if k == 0 else 0.94), h, h * (0.94 if k == 0 else 0.80))
			var r_h: float = _radio_huella(metricas[var_id], esc)
			if not reglas.punto_despejado(dir_c, r_h) or not separado_de(dir_c, r_h * 0.25, lista, false, reglas):
				continue
			var ap: Dictionary = reglas.muestrear_apoyo(dir_c)
			var marco: Basis = reglas.marco_orientado(dir_c, ap["normal"] as Vector3, 0.16, rng.randf_range(-PI, PI))
			var r_suelo: float = ap["radio"] as float
			var r_ancla: float = maxf(reglas.radio_minimo_borde(dir_c, marco, r_h * 0.65), r_suelo - h * 0.38)
			var col: Color = datos.color_roca_morada.lerp(datos.color_cresta_clara, 0.58) if k == 0 else (datos.color_roca_morada if rng.randf() < 0.48 else datos.color_arenisca)
			lista.append(crear_solido(TipoRegistro.TIPO_CRESTA, var_id, true, reglas.centro + dir_c * r_ancla, dir_c, marco, esc, r_h, h, reglas.variar_color(col, rng)))
			creadas += 1


static func agregar_riscos(reglas: TipoReglas, datos: TipoDatos, metricas: Array[Dictionary], rng: RandomNumberGenerator, lista: Array[TipoRegistro]) -> void:
	var relieve: RefCounted = reglas.planeta.call("relieve") as RefCounted
	var mesetas: Array = relieve.call("mesetas") as Array
	var montanas: Array = relieve.call("montanas") as Array
	var creados: int = 0
	for ms: Dictionary in mesetas:
		var c: Vector3 = ms["centro"] as Vector3
		var eu: Vector3 = ms["eje_u"] as Vector3
		var ev: Vector3 = ms["eje_v"] as Vector3
		var r_borde: float = (ms["radio_cima"] as float) + 5.5
		for k: int in 5:
			var a: float = TAU * float(k) / 5.0 + rng.randf_range(-0.22, 0.22)
			var d: Vector3 = reglas.desplazar(c, eu * cos(a) * (ms["elongacion"] as float) + ev * sin(a), r_borde)
			if not reglas.en_rampa_meseta(d, ms) and intentar_risco(reglas, datos, metricas, rng, lista, d, rng.randf_range(7.0, 13.5), creados):
				creados += 1
	for v: Dictionary in reglas.valles:
		var pts: PackedVector3Array = v["puntos"] as PackedVector3Array
		var medio_f: float = (v["ancho_fondo"] as float) * 0.5
		for i: int in range(1, pts.size() - 1):
			var seg: Vector3 = (pts[i + 1] - pts[i - 1]).normalized()
			var lat: Vector3 = pts[i].cross(seg).normalized()
			for signo: float in [-1.0, 1.0]:
				var d: Vector3 = reglas.desplazar(pts[i], lat * signo, medio_f + rng.randf_range(13.5, 19.5))
				if intentar_risco(reglas, datos, metricas, rng, lista, d, rng.randf_range(6.5, 13.8), creados):
					creados += 1
	var intentos: int = 0
	while creados < datos.cantidad_riscos and intentos < 1400:
		intentos += 1
		var m: Dictionary = montanas[intentos % montanas.size()] as Dictionary
		var d: Vector3 = reglas.desplazar(m["centro"] as Vector3, reglas.dir_aleatoria(rng), rng.randf_range(24.0, 56.0))
		if (reglas.muestrear_apoyo(d)["pendiente"] as float) >= 11.0 and intentar_risco(reglas, datos, metricas, rng, lista, d, rng.randf_range(6.5, 14.8), creados):
			creados += 1


static func intentar_risco(reglas: TipoReglas, datos: TipoDatos, metricas: Array[Dictionary], rng: RandomNumberGenerator, lista: Array[TipoRegistro], dir: Vector3, h: float, idx: int) -> bool:
	var var_id: int = Mallas.indice_variante(Mallas.CAT_RISCO, idx)
	var esc := Vector3(h * 0.86, h, h * 0.78)
	var r_h: float = _radio_huella(metricas[var_id], esc)
	if not reglas.punto_despejado(dir, r_h) or not separado_de(dir, r_h + 3.2, lista, false, reglas):
		return false
	var ap: Dictionary = reglas.muestrear_apoyo(dir)
	var marco: Basis = reglas.marco_orientado(dir, ap["normal"] as Vector3, 0.22, rng.randf_range(-PI, PI))
	var r_suelo: float = ap["radio"] as float
	var r_ancla: float = maxf(reglas.radio_minimo_borde(dir, marco, r_h * 0.70), r_suelo - h * 0.38)
	var sel: float = rng.randf()
	var col: Color = datos.color_roca_terracota if sel < 0.40 else (datos.color_roca_morada if sel < 0.68 else datos.color_arenisca)
	lista.append(crear_solido(TipoRegistro.TIPO_RISCO, var_id, true, reglas.centro + dir * r_ancla, dir, marco, esc, r_h, h, reglas.variar_color(col, rng)))
	return true


static func agregar_grupos(reglas: TipoReglas, datos: TipoDatos, metricas: Array[Dictionary], rng: RandomNumberGenerator, lista: Array[TipoRegistro]) -> void:
	var grupos: int = 0
	var intentos: int = 0
	var vistas: Array[Vector2] = [Vector2(-40.0, 38.0), Vector2(-24.0, 44.0), Vector2(36.0, 50.0), Vector2(-52.0, 54.0)]
	while grupos < datos.cantidad_grupos_rocas and intentos < 900:
		intentos += 1
		var d: Vector3 = _dir_grupo(grupos, intentos, datos.cantidad_grupos_rocas, vistas, reglas, rng)
		if not reglas.punto_despejado(d, 3.6) or not separado_de(d, 6.2, lista, false, reglas):
			continue
		var piezas: int = rng.randi_range(3, 5)
		var paleta: Array[Color] = [datos.color_roca_naranja, datos.color_roca_morada, datos.color_arenisca, datos.color_roca_terracota]
		var mg: Basis = reglas.marco_orientado(d, d, 0.0, rng.randf_range(-PI, PI))
		for p: int in piezas:
			var tam: float = rng.randf_range(1.9, 2.45) if p == 0 else rng.randf_range(1.05, 1.85)
			var var_id: int = Mallas.indice_variante(Mallas.CAT_ROCA, grupos + p)
			var r_h: float = _radio_huella(metricas[var_id], Vector3.ONE * tam)
			var off: Vector2 = Vector2.ZERO if p == 0 else Vector2.from_angle(TAU * float(p - 1) / float(piezas - 1) + rng.randf_range(-0.3, 0.3)) * rng.randf_range(1.25, 2.15)
			var dp: Vector3 = reglas.desplazar(d, mg.x * off.x + mg.z * off.y, off.length())
			if not reglas.punto_despejado(dp, r_h):
				continue
			var ap: Dictionary = reglas.muestrear_apoyo(dp)
			var mp: Basis = reglas.marco_orientado(dp, ap["normal"] as Vector3, 0.78, rng.randf_range(-PI, PI))
			var reg := crear_solido(TipoRegistro.TIPO_GRUPO_ROCA, var_id, false, ap["pos"] as Vector3, dp, mp, Vector3.ONE * tam, r_h, tam, reglas.variar_color(paleta[p % paleta.size()], rng))
			reg.grupo_id = grupos
			lista.append(reg)
		grupos += 1


static func agregar_rocas_sueltas(reglas: TipoReglas, datos: TipoDatos, metricas: Array[Dictionary], rng: RandomNumberGenerator, lista: Array[TipoRegistro]) -> void:
	var creadas: int = 0
	var intentos: int = 0
	var n: int = datos.cantidad_rocas_sueltas
	while creadas < n and intentos < n * 6:
		intentos += 1
		var y: float = 1.0 - 2.0 * (float(creadas) + 0.5) / float(maxi(1, n))
		var ang: float = TAU * fmod(float(creadas) * ORO + 0.63, 1.0)
		var base_d := Vector3(cos(ang) * sqrt(maxf(0.0, 1.0 - y * y)), y, sin(ang) * sqrt(maxf(0.0, 1.0 - y * y)))
		var d: Vector3 = reglas.desplazar(base_d, reglas.dir_aleatoria(rng), rng.randf_range(0.0, 42.0))
		var tam: float = rng.randf_range(1.0, 2.48)
		var var_id: int = Mallas.indice_variante(Mallas.CAT_ROCA, creadas)
		var r_h: float = _radio_huella(metricas[var_id], Vector3.ONE * tam)
		if not reglas.punto_despejado(d, r_h) or not separado_de(d, r_h + 2.4, lista, false, reglas):
			continue
		var ap: Dictionary = reglas.muestrear_apoyo(d)
		var marco: Basis = reglas.marco_orientado(d, ap["normal"] as Vector3, 0.80, rng.randf_range(-PI, PI))
		var col: Color = datos.color_roca_morada if rng.randf() < 0.34 else (datos.color_roca_naranja if rng.randf() < 0.7 else datos.color_arenisca)
		lista.append(crear_solido(TipoRegistro.TIPO_ROCA_SUELTA, var_id, false, ap["pos"] as Vector3, d, marco, Vector3.ONE * tam, r_h, tam, reglas.variar_color(col, rng)))
		creadas += 1


static func crear_solido(tipo: int, var_id: int, es_grande: bool, pos: Vector3, dir: Vector3, marco: Basis, escala: Vector3, r_h: float, altura: float, color: Color) -> TipoRegistro:
	var r := TipoRegistro.new()
	r.tipo = tipo; r.variante = var_id; r.es_grande = es_grande
	r.posicion = pos; r.direccion = dir; r.orientacion = marco; r.escala = escala
	r.radio_huella = r_h; r.radio_envolvente = maxf(r_h * 1.35, altura); r.altura = altura; r.color = color
	return r


static func separado_de(dir: Vector3, margen: float, lista: Array[TipoRegistro], solo_arcos: bool, reglas: TipoReglas, dist_arcos: float = 0.0) -> bool:
	for r: TipoRegistro in lista:
		if solo_arcos and r.tipo != TipoRegistro.TIPO_ARCO:
			continue
		var min_d: float = dist_arcos if (solo_arcos and dist_arcos > 0.0) else (r.radio_huella + margen)
		if reglas.arco(dir, r.direccion) < min_d:
			return false
	return true


static func _radio_huella(met: Dictionary, escala: Vector3) -> float:
	return (met["radio_xz"] as float) * maxf(escala.x, escala.z)


static func _dir_grupo(grupos: int, intentos: int, total: int, vistas: Array[Vector2], reglas: TipoReglas, rng: RandomNumberGenerator) -> Vector3:
	if grupos < vistas.size() and intentos <= vistas.size():
		var sv: Vector2 = vistas[grupos]
		var a: float = deg_to_rad(sv.x)
		return reglas.desplazar(Vector3.UP, Vector3(sin(a), 0.0, -cos(a)).normalized(), sv.y)
	var y: float = 1.0 - 2.0 * (float(grupos) + 0.5) / float(maxi(1, total))
	var ang: float = TAU * fmod(float(grupos) * ORO + 0.37, 1.0)
	return reglas.desplazar(Vector3(cos(ang) * sqrt(maxf(0.0, 1.0 - y * y)), y, sin(ang) * sqrt(maxf(0.0, 1.0 - y * y))), reglas.dir_aleatoria(rng), rng.randf_range(0.0, 48.0))
