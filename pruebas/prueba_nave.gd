extends SceneTree
## Prueba automatica de la nave espacial como base. Desde el proyecto:
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_nave.gd

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const Verificador = preload("res://pruebas/verificador_nave.gd")

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = (load("res://escenas/principal.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	await _esperar(4)
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var mundo: Node3D = escena.get_node("ResiduosMundo") as Node3D
	var nave: Node3D = escena.get_node_or_null("Nave") as Node3D
	_comprobar("la nave existe en principal y en grupo nave_base", nave != null and nave.is_in_group("nave_base"))
	if nave == null:
		_terminar()
		return
	var centro: Vector3 = planeta.global_position
	var radio: float = planeta.get("radio") as float
	_revisar_malla_y_colocacion(nave, jugador, centro, radio, planeta)
	_revisar_marcadores_y_consultas(nave, centro, radio, planeta)
	await _revisar_residuos_y_soltado(nave, jugador, mundo, centro, radio, planeta)
	await _revisar_colision_varios_lados(nave, jugador, centro, planeta)
	await _revisar_camara_e_indicador(nave, jugador, centro, planeta)
	_terminar()


func _revisar_malla_y_colocacion(nave: Node3D, jugador: CharacterBody3D, centro: Vector3, radio: float, planeta: Node3D) -> void:
	var tris: int = Verificador.contar_triangulos(nave)
	var draw_calls: int = Verificador.contar_draw_calls(nave)
	var materiales: int = Verificador.contar_materiales_distintos(nave)
	var largo: float = Verificador.largo_local(nave)
	_comprobar("la nave mide unos 20 m de largo", largo >= 18.5 and largo <= 21.5)
	_comprobar("presupuesto de triangulos bajo 8000 (%d)" % tris, tris > 500 and tris < 8000)
	_comprobar("draw calls bajo 40 (%d)" % draw_calls, draw_calls > 0 and draw_calls < 40)
	_comprobar("comparte pocos materiales (%d)" % materiales, materiales >= 5 and materiales <= 7)
	_comprobar("caras orientadas hacia fuera en sentido horario", Verificador.caras_horarias_hacia_fuera(nave))
	var inicio: Vector3 = centro + Vector3.UP * radio
	var base: Vector3 = nave.call("posicion_base") as Vector3
	var arco: float = acos(clampf((base - centro).normalized().dot(Vector3.UP), -1.0, 1.0)) * radio
	_comprobar("distancia al inicio entre 15 y 20 m (%.1f m)" % arco, arco >= 15.0 and arco <= 20.0)
	_comprobar("colocada a la derecha y adelante del inicio", base.x > 6.0 and base.z < -8.0)
	var arriba_nave: Vector3 = (nave.global_position - centro).normalized()
	_comprobar("vertical de la nave alineada con el planeta", nave.global_basis.y.dot(arriba_nave) > 0.999)
	_comprobar("apoyada y algo hundida sin flotar", nave.global_position.distance_to(centro) < (planeta.call("radio_en_direccion", nave.global_position - centro) as float) and Verificador.apoyo_sin_flotar(nave, centro, planeta))
	var hacia_inicio: Vector3 = inicio - base
	hacia_inicio -= arriba_nave * hacia_inicio.dot(arriba_nave)
	_comprobar("la rampa mira hacia el jugador", (nave.call("direccion_rampa") as Vector3).dot(hacia_inicio.normalized()) > 0.95)
	var centro_visual: Vector3 = Geometria.desplazar_sobre_superficie(inicio, Vector3.FORWARD * 10.0, centro, radio, 0.2)
	var vis: Dictionary = Verificador.visible_sin_tapar_residuos(nave, jugador, centro_visual)
	_comprobar("visible desde la camara inicial a la derecha sin tapar residuos", (vis["visible"] as bool) and (vis["libre"] as bool))


func _revisar_marcadores_y_consultas(nave: Node3D, centro: Vector3, radio: float, planeta: Node3D) -> void:
	var res: Dictionary = Verificador.marcadores_validos(nave, centro, planeta)
	_comprobar("existen PuntoVenta, 3 EstacionMejora y 6 MuelleRobot", res["cantidad"] as bool)
	_comprobar("todos los marcadores estan sobre el suelo, frente a la nave y separados", (res["sobre_suelo"] as bool) and (res["frente_nave"] as bool) and (res["separados"] as bool))
	var base: Vector3 = nave.call("posicion_base") as Vector3
	_comprobar("consultas de zona de base responden bien", (nave.call("esta_en_zona_base", base) as bool) and not (nave.call("esta_en_zona_base", centro + Vector3.UP * radio) as bool))


func _revisar_residuos_y_soltado(nave: Node3D, jugador: CharacterBody3D, mundo: Node3D, centro: Vector3, radio: float, planeta: Node3D) -> void:
	var registros: Array = mundo.call("obtener_registros") as Array
	var resumen: Dictionary = Verificador.resumen_residuos_base(nave, registros)
	_comprobar("ningun residuo dentro de huella o zona de servicio", (resumen["en_base"] as int) == 0)
	_comprobar("se mantienen 6000 residuos y reparto igual", (resumen["total"] as int) == 6000 and (resumen["materiales"] as Array) == [2000, 2000, 2000])
	var pinza: Node3D = jugador.get_node("Cuerpo/Pinza") as Node3D
	var reg_prueba: RefCounted = registros[0] as RefCounted
	var id_prueba: int = reg_prueba.get("id") as int
	var altura: float = (mundo.call("datos_tipo", reg_prueba.get("tipo") as int) as Resource).get("altura_apoyo") as float
	var soltados_fuera: bool = true
	var intentos: Array = [[Vector3(0.0, 0.5, -5.85), Vector3(0.0, 0.5, -2.0)], [Vector3(4.5, 0.5, -3.65), Vector3(4.5, 0.5, 0.0)], [Vector3(0.0, 0.5, 3.65), Vector3(0.0, 0.5, 0.0)]]
	for intento: Array in intentos:
		var pos_jug: Vector3 = planeta.call("punto_superficie", nave.to_global(intento[0] as Vector3) - centro) as Vector3
		_ubicar_jugador(jugador, pos_jug, nave.to_global(intento[1] as Vector3), centro, planeta)
		await _esperar(2)
		var frente: Vector3 = -jugador.global_basis.z
		var dir_rec: Vector3 = (Geometria.desplazar_sobre_superficie(jugador.global_position, frente * 0.45, centro, radio) - centro).normalized()
		mundo.call("devolver_al_suelo", id_prueba, planeta.call("punto_superficie", dir_rec, altura) as Vector3, Geometria.crear_marco(planeta.call("normal_en_direccion", dir_rec) as Vector3, frente))
		pinza.call("interactuar")
		if not (pinza.call("esta_sujetando") as bool):
			soltados_fuera = false
			continue
		pinza.call("interactuar")
		var pos_fin: Vector3 = reg_prueba.get("posicion") as Vector3
		var esp_fin: Vector3 = planeta.call("punto_superficie", pos_fin - centro, altura) as Vector3
		soltados_fuera = soltados_fuera and not (nave.call("esta_en_huella", pos_fin, 0.0) as bool) and pos_fin.distance_to(esp_fin) < 0.02
	_comprobar("al soltar un residuo contra la nave nunca queda dentro", soltados_fuera)


func _revisar_colision_varios_lados(nave: Node3D, jugador: CharacterBody3D, centro: Vector3, planeta: Node3D) -> void:
	var bloqueo_ok: bool = true
	var desatasco_ok: bool = true
	var lados: Array = [
		[Vector3(0.0, 0.0, -7.2), Vector3(0.0, 0.0, 0.0)], [Vector3(4.5, 0.0, -5.2), Vector3(4.5, 0.0, 0.0)],
		[Vector3(0.0, 0.0, 5.2), Vector3(0.0, 0.0, 0.0)], [Vector3(12.2, 0.0, 0.0), Vector3(0.0, 0.0, 0.0)],
		[Vector3(-12.2, 0.0, 0.0), Vector3(0.0, 0.0, 0.0)],
	]
	for lado: Array in lados:
		var pos_ini: Vector3 = planeta.call("punto_superficie", nave.to_global(lado[0] as Vector3) - centro) as Vector3
		_ubicar_jugador(jugador, pos_ini, nave.to_global(lado[1] as Vector3), centro, planeta)
		await _esperar(2)
		await _pulsar([KEY_W], 90)
		var choque: Vector3 = jugador.global_position
		var r_choque: float = planeta.call("radio_en_direccion", choque - centro) as float
		bloqueo_ok = bloqueo_ok and not Verificador.punto_dentro_nave(nave, choque + jugador.global_basis.y * 0.9) and absf(choque.distance_to(centro) - r_choque) < 0.01
		await _pulsar([KEY_S], 35)
		desatasco_ok = desatasco_ok and jugador.global_position.distance_to(choque) > 1.5
	var pos_diag: Vector3 = planeta.call("punto_superficie", nave.to_global(Vector3(3.0, 0.0, -4.6)) - centro) as Vector3
	_ubicar_jugador(jugador, pos_diag, nave.to_global(Vector3(3.0, 0.0, 0.0)), centro, planeta)
	await _esperar(2)
	var antes_diag: Vector3 = jugador.global_position
	await _pulsar([KEY_W, KEY_A], 60)
	desatasco_ok = desatasco_ok and jugador.global_position.distance_to(antes_diag) > 2.0 and not Verificador.punto_dentro_nave(nave, jugador.global_position + jugador.global_basis.y * 0.9)
	_comprobar("el jugador no atraviesa la nave ni entra por la rampa", bloqueo_ok)
	_comprobar("el jugador desliza y no se queda atascado contra ningun lado", desatasco_ok)


func _revisar_camara_e_indicador(nave: Node3D, jugador: CharacterBody3D, centro: Vector3, planeta: Node3D) -> void:
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	var camara: Camera3D = pivote.get_node("Camara") as Camera3D
	var pos_cerca: Vector3 = planeta.call("punto_superficie", nave.to_global(Vector3(4.0, 0.0, -3.7)) - centro) as Vector3
	_ubicar_jugador(jugador, pos_cerca, nave.to_global(Vector3(4.0, 0.0, -8.0)), centro, planeta)
	pivote.set("inclinacion_grados", -5.0)
	pivote.call("establecer_zoom_inmediato", 0.08)
	await _esperar(3)
	var siempre_fuera: bool = true
	var se_acerco: bool = false
	var recupera_suave: bool = false
	var dist_prev: float = camara.global_position.distance_to(pivote.global_position)
	for _paso: int in 24:
		pivote.call("girar", Vector2(100.0, 0.0))
		await _esperar(2)
		var dist: float = camara.global_position.distance_to(pivote.global_position)
		siempre_fuera = siempre_fuera and not Verificador.punto_dentro_nave(nave, camara.global_position)
		se_acerco = se_acerco or dist < 2.8
		recupera_suave = recupera_suave or (dist_prev < 2.5 and dist > dist_prev + 0.1 and dist < 4.2)
		dist_prev = dist
	_comprobar("en vista cercana la camara se acerca si la nave tapa y nunca entra", siempre_fuera and se_acerco)
	_comprobar("la camara recupera distancia con suavidad al despejarse", recupera_suave)
	var maxima: float = pivote.call("distancia_maxima") as float
	pivote.call("establecer_zoom_inmediato", 0.5)
	await _esperar(2)
	var lejos_ok: bool = absf(camara.global_position.distance_to(pivote.global_position) - sqrt(3.0 * maxima)) < 0.5
	pivote.call("establecer_zoom_inmediato", 1.0)
	await _esperar(2)
	lejos_ok = lejos_ok and absf(camara.global_position.distance_to(centro) - maxima) < 1.0
	_comprobar("el zoom lejano no se ve afectado por la colision de camara", lejos_ok)
	var visible_lejos: bool = (nave.get_node("MarcadorNave") as MeshInstance3D).visible
	pivote.call("establecer_zoom_inmediato", 0.08)
	await _esperar(2)
	_comprobar("indicador lejano de la nave visible lejos, oculto cerca y distinto", visible_lejos and not (nave.get_node("MarcadorNave") as MeshInstance3D).visible and Verificador.indicador_lejano_distinto(nave, jugador))


func _ubicar_jugador(jugador: CharacterBody3D, posicion: Vector3, objetivo: Vector3, centro: Vector3, planeta: Node3D) -> void:
	var dir: Vector3 = Geometria.vertical(posicion, centro)
	var pos_sup: Vector3 = planeta.call("punto_superficie", dir) as Vector3
	jugador.global_transform = Transform3D(Geometria.crear_marco(dir, objetivo - pos_sup), pos_sup)
	jugador.set("_velocidad_tangencial", Vector3.ZERO)
	jugador.velocity = Vector3.ZERO
	jugador.set("_angulo_cuerpo", 0.0)
	(jugador.get_node("Cuerpo") as Node3D).basis = Basis.IDENTITY
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	pivote.set("_giro_horizontal", 0.0)
	pivote.call("_aplicar_orientacion")


func _pulsar(teclas: Array[Key], cuadros: int) -> void:
	for estado: bool in [true, false]:
		for tecla: Key in teclas:
			var ev := InputEventKey.new()
			ev.physical_keycode = tecla
			ev.pressed = estado
			Input.parse_input_event(ev)
		await _esperar(cuadros if estado else 5)


func _esperar(cuadros: int) -> void:
	for _c: int in cuadros: await physics_frame


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto: _fallos += 1


func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)
