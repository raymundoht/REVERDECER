extends RefCounted
## Comprobaciones de rasgos, zonas llanas, horizonte, residuos y puntos del relieve.

const TipoDatosRelieve = preload("res://scripts/datos_relieve.gd")
const TipoRelieve = preload("res://scripts/relieve_planeta.gd")


static func comprobar_determinismo_y_resource(planeta: Node3D) -> Dictionary:
	var datos: TipoDatosRelieve = planeta.get("datos_relieve") as TipoDatosRelieve
	if datos == null:
		return {"resource": false, "determinista": false, "semilla_cambia": false, "custom": false}
	var r1 := TipoRelieve.new()
	var r2 := TipoRelieve.new()
	r1.configurar(358.0, datos, 64)
	r2.configurar(358.0, datos, 64)
	var datos_dist: TipoDatosRelieve = datos.duplicate(true) as TipoDatosRelieve
	datos_dist.semilla = datos.semilla + 77
	var r3 := TipoRelieve.new()
	r3.configurar(358.0, datos_dist, 64)
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var det_ok: bool = true
	var diff_max: float = 0.0
	for _i: int in 400:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var m1: Dictionary = r1.muestrear(d)
		var m2: Dictionary = r2.muestrear(d)
		det_ok = det_ok and absf((m1["altura"] as float) - (m2["altura"] as float)) < 0.0001 and (m1["normal"] as Vector3).dot(m2["normal"] as Vector3) > 0.999999
		diff_max = maxf(diff_max, absf((m1["altura"] as float) - r3.altura_en_direccion(d)))
	var datos_custom: TipoDatosRelieve = datos.duplicate(true) as TipoDatosRelieve
	datos_custom.altura_maxima = 22.0
	var dir_extra := Vector3(0.45, 0.55, 0.70).normalized()
	datos_custom.registrar_zona_llana("tienda_extra", dir_extra, 20.0, 28.0, 0.0, true)
	var r_custom := TipoRelieve.new()
	r_custom.configurar(358.0, datos_custom, 64)
	return {
		"resource": true, "determinista": det_ok, "semilla_cambia": diff_max > 5.0,
		"custom": r_custom.radio_maximo() - 358.0 <= 22.5 and absf(r_custom.altura_continua(dir_extra)) < 0.0001,
	}


static func muestrear_planeta(planeta: Node3D, cantidad: int = 6000) -> Dictionary:
	var t0: int = Time.get_ticks_usec()
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var pend_max: float = 0.0
	for _i: int in cantidad:
		var y: float = rng.randf_range(-1.0, 1.0)
		var a: float = rng.randf_range(-PI, PI)
		var rxy: float = sqrt(maxf(0.0, 1.0 - y * y))
		var d := Vector3(cos(a) * rxy, y, sin(a) * rxy)
		var m: Dictionary = planeta.call("muestrear_superficie", d) as Dictionary
		pend_max = maxf(pend_max, rad_to_deg(acos(clampf((m["normal"] as Vector3).dot(d), -1.0, 1.0))))
	return {"ms": float(Time.get_ticks_usec() - t0) / 1000.0, "pend_max": pend_max}


static func comprobar_mesetas_y_canones(planeta: Node3D) -> Dictionary:
	var relieve: RefCounted = planeta.call("relieve") as RefCounted
	var mesetas: Array = relieve.call("mesetas") as Array
	var mesetas_ok: bool = mesetas.size() >= 6 and mesetas.size() <= 9
	var con_dos_escalones: int = 0
	for ms: Dictionary in mesetas:
		var c: Vector3 = ms["centro"] as Vector3
		var m: Dictionary = planeta.call("muestrear_superficie", c) as Dictionary
		var h: float = m["altura"] as float
		var pend: float = rad_to_deg(acos(clampf((m["normal"] as Vector3).dot(c), -1.0, 1.0)))
		mesetas_ok = mesetas_ok and h >= 9.5 and h <= 18.5 and pend < 2.5
		if (ms["escalones"] as int) >= 2: con_dos_escalones += 1
	var fondos: Array = planeta.call("fondos_valles") as Array
	var canones_ok: bool = fondos.size() >= 2 and fondos.size() <= 3
	for f: Dictionary in fondos:
		var pts: PackedVector3Array = f["puntos"] as PackedVector3Array
		var mid: Vector3 = pts[pts.size() / 2]
		var m_c: Dictionary = planeta.call("muestrear_superficie", mid) as Dictionary
		var h_c: float = m_c["altura"] as float
		var pend_c: float = rad_to_deg(acos(clampf((m_c["normal"] as Vector3).dot(mid), -1.0, 1.0)))
		var ancho: float = f["ancho_total"] as float
		canones_ok = canones_ok and ancho >= 25.0 and ancho <= 45.0 and h_c <= -7.8 and h_c >= -12.5 and pend_c < 4.5 and (planeta.call("es_fondo_valle", mid) as bool)
	canones_ok = canones_ok and not (planeta.call("es_fondo_valle", Vector3.UP) as bool)
	return {"mesetas_ok": mesetas_ok and con_dos_escalones >= 1, "canones_ok": canones_ok}


static func comprobar_montanas_visibles_inicio(planeta: Node3D, jugador: CharacterBody3D) -> Dictionary:
	jugador.call("establecer_en_vertical", Vector3.UP)
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	var camara: Camera3D = pivote.get_node("Camara") as Camera3D
	pivote.set("inclinacion_grados", -20.0)
	pivote.set("_giro_horizontal", 0.0)
	pivote.call("_aplicar_orientacion")
	pivote.call("establecer_zoom_inmediato", 0.08)
	var radio: float = planeta.get("radio") as float
	var montanas: Array = (planeta.call("relieve") as RefCounted).call("montanas") as Array
	var id_frente: int = _buscar_montana_en_horizonte(planeta, camara, montanas, radio, 110.0, 160.0)
	var otra_al_girar: bool = false
	for giro_deg: float in [95.0, 145.0, -95.0, -140.0]:
		pivote.set("_giro_horizontal", deg_to_rad(giro_deg))
		pivote.call("_aplicar_orientacion")
		pivote.call("_actualizar_camara", 0.0, true)
		var id_g: int = _buscar_montana_en_horizonte(planeta, camara, montanas, radio, 100.0, 180.0)
		if id_g >= 0 and id_g != id_frente:
			otra_al_girar = true
			break
	pivote.set("_giro_horizontal", 0.0)
	pivote.call("_aplicar_orientacion")
	pivote.call("_actualizar_camara", 0.0, true)
	return {"frente": id_frente >= 0, "al_girar": otra_al_girar}


static func _buscar_montana_en_horizonte(planeta: Node3D, camara: Camera3D, montanas: Array, radio: float, d_min: float, d_max: float) -> int:
	for i: int in montanas.size():
		var m: Dictionary = montanas[i] as Dictionary
		var c: Vector3 = m["centro"] as Vector3
		var dist: float = acos(clampf(c.dot(Vector3.UP), -1.0, 1.0)) * radio
		if dist < d_min or dist > d_max or (m["altura"] as float) < 22.0:
			continue
		var cima: Vector3 = planeta.call("punto_superficie", c) as Vector3
		if not camara.is_position_in_frustum(cima):
			continue
		var uv_c: Vector2 = camara.unproject_position(cima)
		var tang: Vector3 = (c - Vector3.UP * c.dot(Vector3.UP)).normalized()
		var dir_h: Vector3 = (Vector3.UP * cos(47.0 / radio) + tang * sin(47.0 / radio)).normalized()
		var uv_h: Vector2 = camara.unproject_position(dir_h * radio)
		if uv_h.y - uv_c.y >= 40.0:
			return i
	return -1


static func residuos_alineados_con_pendiente(mundo: Node3D, planeta: Node3D) -> Dictionary:
	var apoyados_ok: bool = true
	var en_pendiente: int = 0
	var alineados: int = 0
	for reg: RefCounted in mundo.call("obtener_registros") as Array:
		var pos: Vector3 = reg.get("posicion") as Vector3
		var datos: Resource = mundo.call("datos_tipo", reg.get("tipo") as int) as Resource
		var muestra: Dictionary = planeta.call("muestrear_superficie", pos) as Dictionary
		var normal: Vector3 = muestra["normal"] as Vector3
		var apoyo: Vector3 = pos.normalized() * (muestra["radio"] as float)
		apoyados_ok = apoyados_ok and absf((pos - apoyo).dot(normal) - (datos.get("altura_apoyo") as float)) < 0.005
		var pend_deg: float = rad_to_deg(acos(clampf(normal.dot(pos.normalized()), -1.0, 1.0)))
		if pend_deg >= 15.0 and (datos.get("nombre") as String) == "Botella de vidrio":
			en_pendiente += 1
			var eje_y: Vector3 = (reg.get("orientacion") as Basis).y.normalized()
			if eje_y.dot(normal) > 0.98 and eje_y.dot(pos.normalized()) < cos(deg_to_rad(13.0)):
				alineados += 1
	return {"apoyados_ok": apoyados_ok, "pendiente_ok": en_pendiente > 5 and alineados == en_pendiente}


static func puntos_lejanos_sin_enterrar(mundo: Node3D, planeta: Node3D) -> bool:
	var puntos: Node3D = mundo.get_node("PuntosLejanos") as Node3D
	var radio_max: float = planeta.call("radio_maximo") as float
	for hijo: Node in puntos.get_children():
		var inst: MultiMeshInstance3D = hijo as MultiMeshInstance3D
		if inst != null and inst.custom_aabb.size.x < radio_max * 2.0:
			return false
	var revisados: int = 0
	for reg: RefCounted in mundo.call("obtener_registros") as Array:
		if not (reg.get("en_suelo") as bool):
			continue
		var t: Transform3D = puntos.call("transform_de_posicion", reg.get("posicion") as Vector3) as Transform3D
		var centro_orb: Vector3 = t.origin + t.basis.z.normalized() * (3.0 * 0.42)
		for desp: Vector3 in [Vector3.ZERO, t.basis.x * 1.5, -t.basis.x * 1.5, t.basis.y * 1.5, -t.basis.y * 1.5]:
			var p: Vector3 = centro_orb + desp
			if p.length() <= (planeta.call("radio_en_direccion", p) as float) + 0.05:
				return false
		revisados += 1
	return revisados == 6000


static func zona_plana_valida(planeta: Node3D, centro_dir: Vector3, radio_metros: float) -> bool:
	var ref: Vector3 = Vector3.RIGHT if absf(centro_dir.x) < 0.9 else Vector3.FORWARD
	var t1: Vector3 = centro_dir.cross(ref).normalized()
	var t2: Vector3 = centro_dir.cross(t1).normalized()
	var radio: float = planeta.get("radio") as float
	for frac: float in [0.0, 0.5, 0.98]:
		var ang: float = (radio_metros * frac) / radio
		var pasos: int = 1 if frac == 0.0 else 12
		for i: int in pasos:
			var a: float = TAU * float(i) / float(pasos)
			var d: Vector3 = (centro_dir * cos(ang) + (t1 * cos(a) + t2 * sin(a)) * sin(ang)).normalized()
			var h_cont: float = planeta.call("altura_continua_en_direccion", d) as float
			var m: Dictionary = planeta.call("muestrear_superficie", d) as Dictionary
			var pend: float = rad_to_deg(acos(clampf((m["normal"] as Vector3).dot(d), -1.0, 1.0)))
			if absf(h_cont) > 0.001 or absf(m["altura"] as float) > 0.025 or pend > 1.0:
				return false
	return true


static func buscar_direccion(planeta: Node3D, tipo: String) -> Vector3:
	var mejor: Vector3 = Vector3.RIGHT
	var mejor_valor: float = -INF
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for _i: int in 1500:
		var y: float = rng.randf_range(-1.0, 1.0)
		var a: float = rng.randf_range(-PI, PI)
		var rxy: float = sqrt(maxf(0.0, 1.0 - y * y))
		var d := Vector3(cos(a) * rxy, y, sin(a) * rxy)
		var m: Dictionary = planeta.call("muestrear_superficie", d) as Dictionary
		var h: float = m["altura"] as float
		var valor: float = h if tipo == "cumbre" else (-h if tipo == "valle" else 1.0 - (m["normal"] as Vector3).dot(d))
		if valor > mejor_valor:
			mejor_valor = valor
			mejor = d
	return mejor
