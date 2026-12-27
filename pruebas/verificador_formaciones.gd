extends RefCounted
## Comprobaciones geometricas, zonas despejadas, apoyo, residuos y determinismo.

const TipoDatos = preload("res://scripts/datos_formaciones.gd")
const TipoRegistro = preload("res://scripts/registro_formacion.gd")
const Generador = preload("res://scripts/generador_formaciones.gd")
const Formas = preload("res://scripts/formas_relieve.gd")


static func revisar_cantidades_y_medidas(formaciones: Node3D, planeta: Node3D) -> Dictionary:
	var regs: Array = formaciones.call("obtener_registros") as Array
	var sueltas: int = 0; var grupos_ids: Dictionary = {}; var riscos: int = 0
	var crestas: int = 0; var arcos: int = 0
	var tam_roca_ok: bool = true; var tam_risco_ok: bool = true; var arcos_ok: bool = true
	var crestas_altas: int = 0
	var centro: Vector3 = planeta.global_position
	var radio: float = planeta.get("radio") as float
	for item: Variant in regs:
		var r: TipoRegistro = item as TipoRegistro
		match r.tipo:
			TipoRegistro.TIPO_ROCA_SUELTA:
				sueltas += 1
				tam_roca_ok = tam_roca_ok and r.altura >= 1.0 and r.altura <= 2.55
			TipoRegistro.TIPO_GRUPO_ROCA:
				grupos_ids[r.grupo_id] = (grupos_ids.get(r.grupo_id, 0) as int) + 1
				tam_roca_ok = tam_roca_ok and r.altura >= 1.0 and r.altura <= 2.55
			TipoRegistro.TIPO_RISCO:
				riscos += 1
				tam_risco_ok = tam_risco_ok and r.altura >= 6.0 and r.altura <= 15.2
			TipoRegistro.TIPO_CRESTA:
				crestas += 1
				var h_terr: float = (planeta.call("punto_superficie", r.direccion) as Vector3).distance_to(centro) - radio
				if h_terr >= 12.0:
					crestas_altas += 1
			TipoRegistro.TIPO_ARCO:
				arcos += 1
				arcos_ok = arcos_ok and r.altura >= 10.0 and r.altura <= 20.5 and r.ancho_hueco >= 5.0 and r.alto_hueco >= 5.0
	return {
		"sueltas": sueltas, "grupos": grupos_ids.size(), "riscos": riscos,
		"crestas": crestas, "crestas_altas": crestas_altas, "arcos": arcos,
		"tam_roca_ok": tam_roca_ok, "tam_risco_ok": tam_risco_ok, "arcos_ok": arcos_ok,
	}


static func revisar_zonas_despejadas(formaciones: Node3D, planeta: Node3D, nave: Node3D) -> Dictionary:
	var regs: Array = formaciones.call("obtener_registros") as Array
	var centro: Vector3 = planeta.global_position
	var radio: float = planeta.get("radio") as float
	var tiendas: Array = (planeta.get("datos_relieve") as Resource).call("zonas_sin_residuos") as Array
	var valles: Array = planeta.call("fondos_valles") as Array
	var inicio_ok: bool = true; var nave_ok: bool = true
	var tiendas_ok: bool = true; var canon_ok: bool = true
	for item: Variant in regs:
		var r: TipoRegistro = item as TipoRegistro
		var d: Vector3 = r.direccion
		var dist_ini: float = acos(clampf(d.dot(Vector3.UP), -1.0, 1.0)) * radio
		if dist_ini - r.radio_huella < 25.0:
			inicio_ok = false
		if nave.call("esta_en_zona_base", r.posicion, 0.0) as bool:
			nave_ok = false
		for z: Resource in tiendas:
			var dz: Vector3 = z.call("direccion_normalizada") as Vector3
			var rz: float = z.get("radio_llano") as float
			if acos(clampf(d.dot(dz), -1.0, 1.0)) * radio - r.radio_huella < rz:
				tiendas_ok = false
		for v: Dictionary in valles:
			var proj: Vector2 = Formas.distancia_eje_canon(d, v["puntos"] as PackedVector3Array, radio)
			if proj.y >= 0.12 and proj.y <= 0.88 and proj.x - r.radio_huella < (v["ancho_fondo"] as float) * 0.5:
				canon_ok = false
	return {"inicio_ok": inicio_ok, "nave_ok": nave_ok, "tiendas_ok": tiendas_ok, "canon_ok": canon_ok}


static func revisar_apoyo_y_mallas(formaciones: Node3D, planeta: Node3D) -> Dictionary:
	var cat: Dictionary = formaciones.call("catalogo") as Dictionary
	var mallas: Array = cat["mallas"] as Array
	var metricas: Array = cat["metricas"] as Array
	var mallas_ok: bool = mallas.size() >= 13
	for m_item: Variant in mallas:
		var arr: Array = (m_item as ArrayMesh).surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] as PackedVector3Array
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] as PackedColorArray
		mallas_ok = mallas_ok and verts.size() >= 24 and norms.size() == verts.size() and cols.size() == verts.size()
		for n: Vector3 in norms:
			mallas_ok = mallas_ok and absf(n.length() - 1.0) < 0.02
	for met: Dictionary in metricas:
		mallas_ok = mallas_ok and (met["y_min"] as float) < -0.10
	var centro: Vector3 = planeta.global_position
	var radio: float = planeta.get("radio") as float
	var apoyados: bool = true
	var lum_min: float = INF; var lum_max: float = -INF
	for item: Variant in formaciones.call("obtener_registros") as Array:
		var r: TipoRegistro = item as TipoRegistro
		lum_min = minf(lum_min, r.color.get_luminance())
		lum_max = maxf(lum_max, r.color.get_luminance())
		var met: Dictionary = metricas[r.variante] as Dictionary
		var y_min_m: float = (met["y_min"] as float) * r.escala.y
		if r.tipo == TipoRegistro.TIPO_ARCO:
			var esc: float = r.escala.x
			for sx: float in [-7.6, 7.6]:
				var pie_mundo: Vector3 = r.posicion + r.orientacion * Vector3(sx * esc, y_min_m, 0.0)
				var r_suelo: float = (planeta.call("punto_superficie", pie_mundo - centro) as Vector3).distance_to(centro)
				apoyados = apoyados and pie_mundo.distance_to(centro) <= r_suelo + 0.05
			var r_centro: float = (planeta.call("punto_superficie", r.direccion) as Vector3).distance_to(centro)
			var soffit_r: float = (r.posicion + r.orientacion.y * (8.4 * esc)).distance_to(centro)
			apoyados = apoyados and (soffit_r - r_centro) >= 5.0
		else:
			var r_ancla: float = r.posicion.distance_to(centro)
			var r_suelo_c: float = (planeta.call("punto_superficie", r.direccion) as Vector3).distance_to(centro)
			apoyados = apoyados and (r_ancla + y_min_m) <= r_suelo_c + 0.05
			apoyados = apoyados and r_ancla <= r_suelo_c + 0.35 and r_ancla >= r_suelo_c - r.altura * 0.45
			var tang_r: float = r.radio_huella * 0.65
			for eje: Vector3 in [r.orientacion.x, -r.orientacion.x, r.orientacion.z, -r.orientacion.z]:
				var borde: Vector3 = r.posicion + eje * tang_r + r.orientacion.y * y_min_m
				var r_b: float = (planeta.call("punto_superficie", borde - centro) as Vector3).distance_to(centro)
				apoyados = apoyados and borde.distance_to(centro) <= r_b + 0.25
	var colores_ok: bool = (lum_max - lum_min) > 0.08
	return {"mallas_ok": mallas_ok, "apoyados_ok": apoyados, "colores_ok": colores_ok}


static func revisar_hero_inicio(formaciones: Node3D, planeta: Node3D, jugador: CharacterBody3D) -> Dictionary:
	var hero: TipoRegistro = formaciones.call("formacion_inicio") as TipoRegistro
	if hero == null:
		return {"existe": false, "distancia_ok": false, "riscos_ok": false, "visible_ok": false, "dist": 0.0}
	var radio: float = planeta.get("radio") as float
	var dist: float = acos(clampf(hero.direccion.dot(Vector3.UP), -1.0, 1.0)) * radio
	var riscos_hero: int = 0
	for item: Variant in formaciones.call("obtener_registros") as Array:
		var r: TipoRegistro = item as TipoRegistro
		if r.es_hero and r.tipo == TipoRegistro.TIPO_RISCO:
			riscos_hero += 1
	jugador.call("establecer_en_vertical", Vector3.UP)
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	var cam: Camera3D = pivote.get_node("Camara") as Camera3D
	pivote.set("_giro_horizontal", 0.0)
	pivote.set("inclinacion_grados", -20.0)
	pivote.call("_aplicar_orientacion")
	pivote.call("establecer_zoom_inmediato", 0.08)
	var cima: Vector3 = hero.posicion + hero.orientacion.y * (hero.altura * 0.85)
	var vis: bool = cam.is_position_in_frustum(cima)
	return {"existe": true, "distancia_ok": dist >= 60.0 and dist <= 120.0, "riscos_ok": riscos_hero >= 2, "visible_ok": vis, "dist": dist}


static func revisar_residuos_libres(formaciones: Node3D, mundo: Node3D) -> Dictionary:
	var registros: Array = mundo.call("obtener_registros") as Array
	var dentro: int = 0
	var cerca_borde: int = 0
	for reg: RefCounted in registros:
		var pos: Vector3 = reg.get("posicion") as Vector3
		if formaciones.call("esta_en_formacion", pos, 0.0) as bool:
			dentro += 1
		if formaciones.call("esta_en_formacion", pos, 0.25) as bool:
			cerca_borde += 1
	return {"total": registros.size(), "dentro": dentro, "cerca_borde": cerca_borde}


static func revisar_determinismo(formaciones: Node3D, planeta: Node3D, nave: Node3D) -> Dictionary:
	var datos: TipoDatos = formaciones.get("datos") as TipoDatos
	var cat: Dictionary = formaciones.call("catalogo") as Dictionary
	var metricas: Array[Dictionary] = []
	for m: Dictionary in cat["metricas"] as Array:
		metricas.append(m)
	var a: Array[TipoRegistro] = Generador.generar(planeta, nave, datos, metricas)
	var b: Array[TipoRegistro] = Generador.generar(planeta, nave, datos, metricas)
	var det_ok: bool = a.size() == b.size() and a.size() > 100
	if det_ok:
		for i: int in a.size():
			det_ok = det_ok and a[i].posicion.distance_to(b[i].posicion) < 0.0001 and a[i].tipo == b[i].tipo and a[i].color.is_equal_approx(b[i].color)
	var datos_dist: TipoDatos = datos.duplicate(true) as TipoDatos
	datos_dist.semilla = datos.semilla + 99
	datos_dist.cantidad_arcos = 8
	var c: Array[TipoRegistro] = Generador.generar(planeta, nave, datos_dist, metricas)
	var cambia: bool = c.size() != a.size() or (c.size() > 0 and a[0].posicion.distance_to(c[0].posicion) > 0.5)
	var arcos_c: int = 0
	for r: TipoRegistro in c:
		if r.tipo == TipoRegistro.TIPO_ARCO:
			arcos_c += 1
	return {"resource": datos is TipoDatos, "determinista": det_ok, "cambia": cambia, "custom_arcos": arcos_c == 8}
