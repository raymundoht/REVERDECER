extends SceneTree
## Prueba automatica completa del relieve del planeta (tarea 1.7). Desde el proyecto:
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_relieve.gd

const TipoDatosRelieve = preload("res://scripts/datos_relieve.gd")
const VerifPlaneta = preload("res://pruebas/verificador_planeta.gd")
const VerifMalla = preload("res://pruebas/verificador_malla_relieve.gd")
const Verif = preload("res://pruebas/verificador_relieve.gd")
const VerifMochila = preload("res://pruebas/verificador_mochila.gd")

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	await process_frame
	var t_inicio: int = Time.get_ticks_msec()
	var escena: Node = (load("res://escenas/principal.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	await _esperar(2)
	var arranque_ms: int = Time.get_ticks_msec() - t_inicio
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var nave: Node3D = escena.get_node("Nave") as Node3D
	var mundo: Node3D = escena.get_node("ResiduosMundo") as Node3D
	_comprobar("arranque completo en menos de 3 s (%d ms)" % arranque_ms, arranque_ms < 3000)
	var tris: int = VerifPlaneta.contar_triangulos_escena(escena)
	_comprobar("total de triangulos bajo 300000 (%d)" % tris, tris < 300000)
	_probar_determinismo_y_malla(planeta, jugador)
	_probar_zonas_llanas_y_tiendas(planeta, nave, mundo)
	await _probar_residuos_y_puntos(planeta, jugador, mundo)
	await _probar_recorridos_jugador(planeta, jugador)
	await _probar_camara_sobre_relieve(planeta, jugador)
	_terminar()


func _probar_determinismo_y_malla(planeta: Node3D, jugador: CharacterBody3D) -> void:
	var det: Dictionary = Verif.comprobar_determinismo_y_resource(planeta)
	_comprobar("los parametros del relieve viven en un Resource", det["resource"] as bool)
	_comprobar("el relieve es determinista para la misma semilla", det["determinista"] as bool)
	_comprobar("cambiar la semilla cambia el relieve", det["semilla_cambia"] as bool)
	_comprobar("el Resource controla altura maxima y admite nuevas zonas llanas", det["custom"] as bool)
	var m: Dictionary = Verif.muestrear_planeta(planeta, 6000)
	var est: Dictionary = VerifMalla.estadisticas_malla(planeta)
	var cumbres: int = VerifMalla.contar_cumbres_separadas(planeta)
	var rasgos: Dictionary = Verif.comprobar_mesetas_y_canones(planeta)
	var horiz: Dictionary = Verif.comprobar_montanas_visibles_inicio(planeta, jugador)
	_comprobar("6000 consultas rapidas sin coste pesado (%.1f ms)" % m["ms"], (m["ms"] as float) < 80.0)
	_comprobar("limites de altura (canones %.1f m, cumbres %.1f m)" % [est["h_min"], est["h_max"]], (est["h_min"] as float) >= -12.5 and (est["h_min"] as float) <= -8.0 and (est["h_max"] as float) >= 30.0 and (est["h_max"] as float) <= 42.5)
	_comprobar("cumbres separadas reconocibles entre 16 y 24 (%d)" % cumbres, cumbres >= 16 and cumbres <= 24)
	_comprobar("porcentaje de llanura >= 45%% (%.1f%%)" % ((est["fraccion_llanura"] as float) * 100.0), (est["fraccion_llanura"] as float) >= 0.45)
	_comprobar("mesetas de cima plana (6-9) con escalones y canones (2-3) consultables", (rasgos["mesetas_ok"] as bool) and (rasgos["canones_ok"] as bool))
	_comprobar("montana alta visible sobre el horizonte al inicio y otra al girar", (horiz["frente"] as bool) and (horiz["al_girar"] as bool))
	_comprobar("pendiente maxima <= 38 grados en miles de muestras y toda la malla (%.1f°)" % est["pend_max"], (m["pend_max"] as float) <= 38.0 and (est["pend_max"] as float) <= 38.0 and (est["pend_max"] as float) >= 28.0)
	_comprobar("triangulos ~4 m, normales validas y caras horarias hacia fuera", (est["arista_media"] as float) >= 2.5 and (est["arista_media"] as float) <= 5.5 and (est["horaria_ok"] as bool) and (est["normales_ok"] as bool))
	_comprobar("paleta nitida por forma, altura y pendiente", est["paleta_ok"] as bool)
	_comprobar("sin grietas ni saltos de normal entre trozos y caras", VerifMalla.sin_grietas_ni_costuras(planeta))
	var err_malla: float = VerifMalla.error_maximo_contra_malla_real(planeta, 240)
	_comprobar("altura coincide con la malla visible (< 5 cm, max %.4f m)" % err_malla, err_malla < 0.05)


func _probar_zonas_llanas_y_tiendas(planeta: Node3D, nave: Node3D, mundo: Node3D) -> void:
	var base_ok: bool = Verif.zona_plana_valida(planeta, Vector3.UP, 30.0) and Verif.zona_plana_valida(planeta, (nave.call("posicion_base") as Vector3).normalized(), 30.0)
	_comprobar("llano a altura 0 al menos 30 m alrededor del inicio y la nave", base_ok)
	var tiendas: Array = (planeta.get("datos_relieve") as TipoDatosRelieve).zonas_sin_residuos()
	var tiendas_ok: bool = tiendas.size() == 4
	var sitios: Array[Vector3] = [(nave.call("posicion_base") as Vector3).normalized()]
	for z: Resource in tiendas:
		var dir_z: Vector3 = z.call("direccion_normalizada") as Vector3
		var r_z: float = z.get("radio_llano") as float
		tiendas_ok = tiendas_ok and not (z.get("nombre") as String).is_empty() and r_z >= 15.0 and Verif.zona_plana_valida(planeta, dir_z, r_z)
		sitios.append(dir_z)
	var radio: float = planeta.get("radio") as float
	var separadas_ok: bool = sitios.size() == 5
	for i: int in sitios.size():
		for j: int in range(i + 1, sitios.size()):
			separadas_ok = separadas_ok and acos(clampf(sitios[i].dot(sitios[j]), -1.0, 1.0)) * radio >= 400.0
	var en_tiendas: int = 0
	for reg: RefCounted in mundo.call("obtener_registros") as Array:
		if planeta.call("esta_en_zona_sin_residuos", reg.get("posicion") as Vector3, 0.0) as bool:
			en_tiendas += 1
	_comprobar("4 zonas de tiendas reservadas con nombre, llanas y lejos entre si y la nave", tiendas_ok and separadas_ok)
	_comprobar("ningun residuo dentro de las 4 zonas de tiendas", en_tiendas == 0)


func _probar_residuos_y_puntos(planeta: Node3D, jugador: CharacterBody3D, mundo: Node3D) -> void:
	var res_al: Dictionary = Verif.residuos_alineados_con_pendiente(mundo, planeta)
	_comprobar("todos los residuos apoyados sobre el relieve", res_al["apoyados_ok"] as bool)
	_comprobar("residuos en laderas alineados con la pendiente", res_al["pendiente_ok"] as bool)
	_comprobar("puntos lejanos sobre el relieve sin quedar enterrados", Verif.puntos_lejanos_sin_enterrar(mundo, planeta))
	var pinza: Node3D = jugador.get_node("Cuerpo/Pinza") as Node3D
	var mochila: Node = jugador.get_node("Mochila")
	var botella: RefCounted = null
	for reg: RefCounted in mundo.call("obtener_registros") as Array:
		if (mundo.call("datos_tipo", reg.get("tipo") as int).get("nombre") as String) == "Botella de vidrio":
			botella = reg
			break
	mundo.call("retirar", botella.get("id") as int)
	mochila.call("agregar", botella.get("id") as int)
	jugador.call("establecer_en_vertical", Verif.buscar_direccion(planeta, "ladera"))
	await _esperar(2)
	pinza.call("soltar_ultimo")
	await VerifMochila.esperar_asentado(self, mundo, botella.get("id") as int)
	var pos_s: Vector3 = botella.get("posicion") as Vector3
	var m_s: Dictionary = planeta.call("muestrear_superficie", pos_s) as Dictionary
	var norm_s: Vector3 = m_s["normal"] as Vector3
	var alt_s: float = (mundo.call("datos_tipo", botella.get("tipo") as int) as Resource).get("altura_apoyo") as float
	var soltado_ladera: bool = absf((pos_s - pos_s.normalized() * (m_s["radio"] as float)).dot(norm_s) - alt_s) < 0.01 and (botella.get("orientacion") as Basis).y.normalized().dot(norm_s) > 0.98
	_comprobar("soltar un residuo en ladera lo apoya y alinea con la pendiente", soltado_ladera)
	jugador.call("establecer_en_vertical", Verif.buscar_direccion(planeta, "cumbre"))
	jugador.get_node("PivoteCamara").call("establecer_zoom_inmediato", 0.08)
	await _esperar(2)
	_comprobar("caminando en cumbres altas los puntos lejanos siguen ocultos", (mundo.call("draw_calls_lejanos") as int) == 0)


func _probar_recorridos_jugador(planeta: Node3D, jugador: CharacterBody3D) -> void:
	var r_mont: Dictionary = await _simular_recorrido(planeta, jugador, Vector3.UP, 2400)
	_comprobar("recorrido largo por montanas pegado al suelo, vertical y a 5 m/s (desnivel %.1f m)" % r_mont["desnivel"], r_mont["ok"] and (r_mont["desnivel"] as float) >= 15.0)
	_comprobar("caminar por montanas sin tirones ni saltos de camara (%.2f ms/cuadro)" % r_mont["ms_cuadro"], (r_mont["cam_suave"] as bool) and (r_mont["ms_cuadro"] as float) < 4.0)
	var r_abajo: Dictionary = await _simular_recorrido(planeta, jugador, Vector3.DOWN, 1800)
	_comprobar("recorrido en la cara inferior pegado al suelo, vertical y a 5 m/s (desnivel %.1f m)" % r_abajo["desnivel"], r_abajo["ok"] and (r_abajo["desnivel"] as float) >= 5.0)


func _simular_recorrido(planeta: Node3D, jugador: CharacterBody3D, dir_inicio: Vector3, cuadros: int) -> Dictionary:
	jugador.call("establecer_en_vertical", dir_inicio)
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	var camara: Camera3D = pivote.get_node("Camara") as Camera3D
	pivote.set("_giro_horizontal", 0.0)
	pivote.call("_aplicar_orientacion")
	pivote.call("establecer_zoom_inmediato", 0.08)
	await _esperar(2)
	var ok: bool = true
	var cam_suave: bool = true
	var h_min: float = INF
	var h_max: float = -INF
	var pos_prev: Vector3 = jugador.global_position
	var cam_prev: Vector3 = camara.global_position
	var t0: int = Time.get_ticks_usec()
	_tecla(KEY_W, true)
	for cuadro: int in cuadros:
		await physics_frame
		var pos: Vector3 = jugador.global_position
		var r_jug: float = pos.length()
		var r_suelo: float = planeta.call("radio_en_direccion", pos) as float
		h_min = minf(h_min, r_suelo - (planeta.get("radio") as float))
		h_max = maxf(h_max, r_suelo - (planeta.get("radio") as float))
		ok = ok and absf(r_jug - r_suelo) < 0.01 and jugador.global_basis.y.dot(pos.normalized()) > 0.9999 and absf(r_jug - pos_prev.length()) < 0.12
		if cuadro > 40:
			var paso: Vector3 = pos - pos_prev
			var vel_h: float = (paso - pos.normalized() * paso.dot(pos.normalized())).length() * 60.0
			ok = ok and vel_h >= 4.7 and vel_h <= 5.3
			cam_suave = cam_suave and camara.global_position.distance_to(cam_prev) < 0.6
		pos_prev = pos
		cam_prev = camara.global_position
	_tecla(KEY_W, false)
	var ms_cuadro: float = float(Time.get_ticks_usec() - t0) / (1000.0 * float(cuadros))
	await _esperar(2)
	return {"ok": ok, "cam_suave": cam_suave, "desnivel": h_max - h_min, "ms_cuadro": ms_cuadro}


func _probar_camara_sobre_relieve(planeta: Node3D, jugador: CharacterBody3D) -> void:
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	var camara: Camera3D = pivote.get_node("Camara") as Camera3D
	var sobre_suelo: bool = true
	for dir: Vector3 in [Verif.buscar_direccion(planeta, "valle"), Verif.buscar_direccion(planeta, "ladera"), Verif.buscar_direccion(planeta, "cumbre"), Vector3.DOWN]:
		jugador.call("establecer_en_vertical", dir)
		pivote.call("establecer_zoom_inmediato", 0.08)
		for incl: float in [-50.0, -20.0, 10.0]:
			pivote.set("inclinacion_grados", incl)
			for _g: int in 12:
				pivote.call("girar", Vector2(200.0, 0.0))
				sobre_suelo = sobre_suelo and camara.global_position.length() >= (planeta.call("radio_en_direccion", camara.global_position) as float) + 0.30
		for paso: int in 11:
			pivote.call("establecer_zoom_inmediato", float(paso) / 10.0)
			sobre_suelo = sobre_suelo and camara.global_position.length() >= (planeta.call("radio_en_direccion", camara.global_position) as float) + 0.30
	_comprobar("la camara nunca atraviesa el terreno en valles, laderas, cumbres ni abajo", sobre_suelo)
	pivote.call("establecer_zoom_inmediato", 1.0)
	await _esperar(2)
	_comprobar("el zoom maximo encuadra el planeta entero con sus montanas", asin((planeta.call("radio_maximo") as float) / camara.global_position.length()) < deg_to_rad(camara.fov * 0.5))


func _esperar(cuadros: int) -> void:
	for _c: int in cuadros: await physics_frame


func _tecla(tecla: Key, pulsada: bool) -> void:
	var evento := InputEventKey.new()
	evento.physical_keycode = tecla
	evento.pressed = pulsada
	Input.parse_input_event(evento)


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto: _fallos += 1


func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)
