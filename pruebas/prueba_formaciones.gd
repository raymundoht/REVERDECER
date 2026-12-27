extends SceneTree
## Prueba automatica completa de formaciones del terreno (tarea 1.10).
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_formaciones.gd

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoRegistro = preload("res://scripts/registro_formacion.gd")
const Verif = preload("res://pruebas/verificador_formaciones.gd")

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	await process_frame
	var t0: int = Time.get_ticks_msec()
	var escena: Node = (load("res://escenas/principal.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	await _esperar(3)
	var arranque_ms: int = Time.get_ticks_msec() - t0
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var nave: Node3D = escena.get_node("Nave") as Node3D
	var mundo: Node3D = escena.get_node("ResiduosMundo") as Node3D
	var formaciones: Node3D = escena.get_node_or_null("FormacionesMundo") as Node3D
	_comprobar("existe FormacionesMundo en principal y en su grupo", formaciones != null and formaciones.is_in_group("formaciones_mundo"))
	_comprobar("arranque total por debajo de 4 s (%d ms)" % arranque_ms, arranque_ms < 4000)
	if formaciones == null:
		_terminar()
		return
	_probar_datos_y_estructura(formaciones, planeta, jugador, nave, mundo)
	await _probar_paso_bajo_arcos(formaciones, planeta, jugador)
	await _probar_choques_y_camara(formaciones, planeta, jugador)
	await _probar_rendimiento_y_zoom(formaciones, planeta, jugador)
	_terminar()


func _probar_datos_y_estructura(formaciones: Node3D, planeta: Node3D, jugador: CharacterBody3D, nave: Node3D, mundo: Node3D) -> void:
	var det: Dictionary = Verif.revisar_determinismo(formaciones, planeta, nave)
	_comprobar("parametros en Resource, determinista y sensible a semilla", (det["resource"] as bool) and (det["determinista"] as bool) and (det["cambia"] as bool) and (det["custom_arcos"] as bool))
	var cant: Dictionary = Verif.revisar_cantidades_y_medidas(formaciones, planeta)
	_comprobar("rocas sueltas (1-2.5 m) y grupos presentes (%d sueltas, %d grupos)" % [cant["sueltas"], cant["grupos"]], (cant["sueltas"] as int) >= 150 and (cant["grupos"] as int) >= 45 and (cant["tam_roca_ok"] as bool))
	_comprobar("riscos (6-15 m) y crestas en cumbres (%d riscos, %d crestas altas)" % [cant["riscos"], cant["crestas_altas"]], (cant["riscos"] as int) >= 70 and (cant["tam_risco_ok"] as bool) and (cant["crestas"] as int) >= 50 and (cant["crestas_altas"] as int) >= 40)
	_comprobar("entre 8 y 12 arcos de 10-20 m con hueco >= 5x5 m (%d arcos)" % cant["arcos"], (cant["arcos"] as int) >= 8 and (cant["arcos"] as int) <= 12 and (cant["arcos_ok"] as bool))
	var hero: Dictionary = Verif.revisar_hero_inicio(formaciones, planeta, jugador)
	_comprobar("formacion inicial reconocible (arco + riscos) visible a 60-120 m (%.1f m)" % (hero["dist"] as float), (hero["existe"] as bool) and (hero["distancia_ok"] as bool) and (hero["riscos_ok"] as bool) and (hero["visible_ok"] as bool))
	var zonas: Dictionary = Verif.revisar_zonas_despejadas(formaciones, planeta, nave)
	_comprobar("zonas despejadas: inicio 25 m, nave, 4 tiendas y paso de canones", (zonas["inicio_ok"] as bool) and (zonas["nave_ok"] as bool) and (zonas["tiendas_ok"] as bool) and (zonas["canon_ok"] as bool))
	var apoyo: Dictionary = Verif.revisar_apoyo_y_mallas(formaciones, planeta)
	_comprobar("mallas validas, bases fundidas sin piezas flotando y variacion de color", (apoyo["mallas_ok"] as bool) and (apoyo["apoyados_ok"] as bool) and (apoyo["colores_ok"] as bool))
	var res: Dictionary = Verif.revisar_residuos_libres(formaciones, mundo)
	_comprobar("6000 residuos y ninguno dentro de rocas o pilares (%d dentro, %d borde)" % [res["dentro"], res["cerca_borde"]], (res["total"] as int) == 6000 and (res["dentro"] as int) == 0 and (res["cerca_borde"] as int) == 0)


func _probar_paso_bajo_arcos(formaciones: Node3D, planeta: Node3D, jugador: CharacterBody3D) -> void:
	var arcos: Array = formaciones.call("obtener_arcos") as Array
	var probados: int = mini(arcos.size(), 3)
	var centro: Vector3 = planeta.global_position
	var todos_ok: bool = probados >= 3
	for i: int in probados:
		var arco: TipoRegistro = arcos[i] as TipoRegistro
		var inicio_a: Vector3 = planeta.call("punto_superficie", arco.posicion + arco.orientacion.z * 11.0 - centro) as Vector3
		var destino_a: Vector3 = planeta.call("punto_superficie", arco.posicion - arco.orientacion.z * 11.0 - centro) as Vector3
		_ubicar_jugador(jugador, inicio_a, destino_a, centro, planeta)
		formaciones.call("actualizar_ahora", jugador.global_position, jugador.global_position, true)
		await _esperar(2)
		await _pulsar(KEY_W, 270)
		var local_fin: Vector3 = arco.a_local(jugador.global_position)
		todos_ok = todos_ok and local_fin.z < -7.5 and absf(local_fin.x) < 2.2
	_comprobar("se cruza caminando limpiamente por debajo de %d arcos" % probados, todos_ok)


func _probar_choques_y_camara(formaciones: Node3D, planeta: Node3D, jugador: CharacterBody3D) -> void:
	var centro: Vector3 = planeta.global_position
	var arco: TipoRegistro = formaciones.call("formacion_inicio") as TipoRegistro
	var roca: TipoRegistro = _buscar_tipo(formaciones, TipoRegistro.TIPO_ROCA_SUELTA)
	var risco: TipoRegistro = _buscar_tipo(formaciones, TipoRegistro.TIPO_RISCO)
	var cat: Dictionary = formaciones.call("catalogo") as Dictionary
	var met_risco: Dictionary = (cat["metricas"] as Array)[risco.variante] as Dictionary
	var rz_risco: float = (met_risco["aabb"] as AABB).size.z * 0.42 * risco.escala.z
	var choque_roca: bool = await _probar_choque_objeto(formaciones, planeta, jugador, roca, roca.posicion, roca.radio_huella + 2.4, roca.radio_huella * 0.65)
	var choque_risco: bool = await _probar_choque_objeto(formaciones, planeta, jugador, risco, risco.posicion, rz_risco + 3.0, rz_risco * 0.82)
	var pilar_pos: Vector3 = arco.posicion + arco.orientacion * Vector3(-7.7 * arco.escala.x, 0.0, 0.0)
	var choque_pilar: bool = await _probar_choque_objeto(formaciones, planeta, jugador, arco, pilar_pos, 7.5 * arco.escala.x, 2.2 * arco.escala.x)
	_comprobar("el jugador choca contra rocas, riscos y pilares de arco sin atravesarlos", choque_roca and choque_risco and choque_pilar)
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	var cam: Camera3D = pivote.get_node("Camara") as Camera3D
	var fuera_risco: Vector3 = planeta.call("punto_superficie", risco.posicion + risco.orientacion.z * (rz_risco + 1.35) - centro) as Vector3
	_ubicar_jugador(jugador, fuera_risco, risco.posicion + risco.orientacion.z * (rz_risco + 6.0), centro, planeta)
	formaciones.call("actualizar_ahora", jugador.global_position, jugador.global_position, true)
	pivote.set("inclinacion_grados", -6.0)
	pivote.call("establecer_zoom_inmediato", 0.08)
	await _esperar(3)
	var dist_cam: float = cam.global_position.distance_to(pivote.global_position)
	var cam_fuera: bool = risco.a_local(cam.global_position).z > rz_risco - 0.15 and dist_cam < 2.5
	_comprobar("la camara choca contra los riscos sin atravesarlos (dist %.2f m)" % dist_cam, cam_fuera)
	var cuerpos: int = formaciones.call("colisionadores_activos") as int
	_comprobar("colision solo cerca del jugador en capa 1 (%d cuerpos activos)" % cuerpos, cuerpos > 0 and cuerpos < 120)


func _probar_choque_objeto(formaciones: Node3D, planeta: Node3D, jugador: CharacterBody3D, reg: TipoRegistro, objetivo: Vector3, dist_ini: float, radio_interior: float) -> bool:
	var centro: Vector3 = planeta.global_position
	var pos_ini: Vector3 = planeta.call("punto_superficie", objetivo + reg.orientacion.z * dist_ini - centro) as Vector3
	_ubicar_jugador(jugador, pos_ini, objetivo, centro, planeta)
	formaciones.call("actualizar_ahora", jugador.global_position, jugador.global_position, true)
	await _esperar(2)
	await _pulsar(KEY_W, 95)
	var pos_choque: Vector3 = jugador.global_position
	var obj_sup: Vector3 = planeta.call("punto_superficie", objetivo - centro) as Vector3
	var detenido_fuera: bool = pos_choque.distance_to(obj_sup) > radio_interior
	await _pulsar(KEY_S, 30)
	return detenido_fuera and jugador.global_position.distance_to(pos_choque) > 1.2


func _probar_rendimiento_y_zoom(formaciones: Node3D, planeta: Node3D, jugador: CharacterBody3D) -> void:
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	var cam: Camera3D = pivote.get_node("Camara") as Camera3D
	var max_tris_normal: int = 0
	for dir: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.DOWN]:
		jugador.call("establecer_en_vertical", dir)
		pivote.call("establecer_zoom_inmediato", 0.08)
		await _esperar(2)
		formaciones.call("actualizar_ahora", cam.global_position, jugador.global_position, true)
		max_tris_normal = maxi(max_tris_normal, formaciones.call("triangulos_visibles") as int)
	_comprobar("menos de 120000 triangulos visibles en juego normal (max %d)" % max_tris_normal, max_tris_normal > 4000 and max_tris_normal < 120000)
	jugador.call("establecer_en_vertical", Vector3.UP)
	pivote.call("establecer_zoom_inmediato", 1.0)
	await _esperar(2)
	formaciones.call("actualizar_ahora", cam.global_position, jugador.global_position, true)
	var peq_lejos: int = formaciones.call("sectores_pequenos_visibles") as int
	var gra_lejos: int = formaciones.call("sectores_grandes_visibles") as int
	_comprobar("al alejar el zoom se ocultan pequenas y quedan siluetas grandes (%d peq, %d gra)" % [peq_lejos, gra_lejos], peq_lejos == 0 and gra_lejos >= 4)


func _buscar_tipo(formaciones: Node3D, tipo: int) -> TipoRegistro:
	for item: Variant in formaciones.call("obtener_registros") as Array:
		var r: TipoRegistro = item as TipoRegistro
		if r.tipo == tipo:
			return r
	return null


func _ubicar_jugador(jugador: CharacterBody3D, posicion: Vector3, objetivo: Vector3, centro: Vector3, planeta: Node3D) -> void:
	var dir: Vector3 = Geometria.vertical(posicion, centro)
	var pos_sup: Vector3 = planeta.call("punto_superficie", dir) as Vector3
	jugador.global_transform = Transform3D(Geometria.crear_marco(dir, objetivo - pos_sup), pos_sup)
	jugador.set("_velocidad_tangencial", Vector3.ZERO)
	jugador.velocity = Vector3.ZERO
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	pivote.set("_giro_horizontal", 0.0)
	pivote.call("_aplicar_orientacion")


func _pulsar(tecla: Key, cuadros: int) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = tecla
	ev.pressed = true
	Input.parse_input_event(ev)
	await _esperar(cuadros)
	var ev2 := InputEventKey.new()
	ev2.physical_keycode = tecla
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _esperar(3)


func _esperar(cuadros: int) -> void:
	for _c: int in cuadros:
		await physics_frame


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto:
		_fallos += 1


func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)
