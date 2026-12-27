extends SceneTree
## Prueba automatica del astronauta, mochila, pinza y animacion procedural.
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_astronauta.gd

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const Verif = preload("res://pruebas/verificador_astronauta.gd")

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = (load("res://escenas/principal.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	await _esperar(4)

	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var centro: Vector3 = planeta.global_position
	var radio: float = planeta.get("radio") as float
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var cuerpo: Node3D = jugador.get_node("Cuerpo") as Node3D
	var mundo: Node3D = escena.get_node("ResiduosMundo") as Node3D

	_revisar_geometria_y_presupuesto(jugador, cuerpo)
	_revisar_rutas_y_sujecion(cuerpo)
	await _revisar_reposo_y_pies(cuerpo, planeta, centro, radio)
	await _revisar_caminar_y_correr(jugador, cuerpo, planeta, centro, radio)
	await _revisar_gesto_pinza(jugador, cuerpo, mundo, radio)
	await _revisar_cara_inferior(jugador, cuerpo, mundo, planeta, centro, radio)

	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)


func _revisar_geometria_y_presupuesto(jugador: CharacterBody3D, cuerpo: Node3D) -> void:
	var lim_sin: Vector2 = Verif.limites_y_locales(cuerpo, true)
	var lim_con: Vector2 = Verif.limites_y_locales(cuerpo, false)
	var altura_sin: float = lim_sin.y - lim_sin.x
	var aabb_casco: AABB = (cuerpo.get_node("Cadera/Columna/Pecho/Cuello/Cabeza/MallaCasco") as MeshInstance3D).mesh.get_aabb()
	var cabezas: float = altura_sin / maxf(aabb_casco.size.y, 0.01)
	var tris: int = Verif.contar_triangulos(cuerpo)
	var dc: int = Verif.contar_draw_calls(cuerpo)
	var mats: int = Verif.contar_materiales(cuerpo)
	_comprobar("altura sin antena cercana a 1.80 m (%.2f m)" % altura_sin, altura_sin >= 1.76 and altura_sin <= 1.84)
	_comprobar("antena sobresale por encima del casco (%.2f m)" % lim_con.y, lim_con.y > lim_sin.y + 0.15)
	_comprobar("proporciones de juguete (~2.8 cabezas: %.2f)" % cabezas, cabezas >= 2.5 and cabezas <= 3.1)
	_comprobar("presupuesto bajo 9000 triangulos (%d)" % tris, tris > 1500 and tris < 9000)
	_comprobar("draw calls bajo 25 (%d)" % dc, dc > 0 and dc < 25)
	_comprobar("materiales compartidos pocos (%d)" % mats, mats >= 3 and mats <= 5)
	_comprobar("formas suaves sin BoxMesh y caras horarias hacia fuera", Verif.sin_cajas_con_aristas(cuerpo) and Verif.caras_horarias_y_normales(cuerpo))
	_comprobar("jerarquia completa de articulaciones con pivotes validos", Verif.jerarquia_articulaciones_valida(cuerpo))
	_comprobar("la colision del jugador no cambia y el cuerpo no anade colisiones", Verif.colision_jugador_intacta(jugador))


func _revisar_rutas_y_sujecion(cuerpo: Node3D) -> void:
	var pinza: Node3D = cuerpo.get_node_or_null("Pinza") as Node3D
	var punto_suj: Node3D = cuerpo.get_node_or_null("Pinza/PuntoSujecion") as Node3D
	var mochila_vis: Node3D = cuerpo.get_node_or_null("MochilaVisual") as Node3D
	var punto_ent: Node3D = cuerpo.get_node_or_null("MochilaVisual/PuntoEntrada") as Node3D
	var mano_der: Node3D = cuerpo.get_node("Cadera/Columna/Pecho/HombroDerecho/BrazoDerecho/CodoDerecho/ManoDerecha") as Node3D
	var cerca_mano: bool = pinza != null and pinza.global_position.distance_to(mano_der.global_position) < 0.12
	var alcance_ok: bool = pinza != null and is_equal_approx(pinza.get("alcance") as float, 2.0)
	var mordazas_ok: bool = cuerpo.get_node_or_null("Pinza/MordazaSuperior") != null and cuerpo.get_node_or_null("Pinza/MordazaInferior") != null
	_comprobar("rutas de Pinza, PuntoSujecion, MochilaVisual y PuntoEntrada conservadas", pinza != null and punto_suj != null and mochila_vis != null and punto_ent != null)
	_comprobar("pinza en la mano derecha con mordazas articuladas y alcance 2 m", cerca_mano and alcance_ok and mordazas_ok)


func _revisar_reposo_y_pies(cuerpo: Node3D, planeta: Node3D, centro: Vector3, radio: float) -> void:
	var columna: Node3D = cuerpo.get_node("Cadera/Columna") as Node3D
	var antena: Node3D = cuerpo.get_node("Cadera/Columna/Pecho/Cuello/Cabeza/Antena") as Node3D
	var brote: Node3D = cuerpo.get_node("MochilaVisual/Brote") as Node3D
	var rangos: Array[Vector2] = [Vector2(INF, -INF), Vector2(INF, -INF), Vector2(INF, -INF)]
	var pies_ok: bool = true
	for _c: int in 90:
		await physics_frame
		var h: Vector2 = Verif.altura_pies_sobre_suelo(cuerpo, centro, planeta)
		pies_ok = pies_ok and absf(h.x) < 0.015 and absf(h.y) < 0.015
		var vals: Array[float] = [columna.position.y, antena.rotation.x, brote.rotation.z]
		for k: int in 3:
			rangos[k] = Vector2(minf(rangos[k].x, vals[k]), maxf(rangos[k].y, vals[k]))
	_comprobar("en reposo ambos pies tocan el suelo sin hundirse ni flotar", pies_ok)
	_comprobar("en reposo hay respiracion leve y vaiven de antena y brote", (rangos[0].y - rangos[0].x) > 0.008 and (rangos[1].y - rangos[1].x) > 0.02 and (rangos[2].y - rangos[2].x) > 0.03)


func _revisar_caminar_y_correr(jugador: CharacterBody3D, cuerpo: Node3D, planeta: Node3D, centro: Vector3, radio: float) -> void:
	var muslo_izq: Node3D = cuerpo.get_node("Cadera/MusloIzquierdo") as Node3D
	var brazo_izq: Node3D = cuerpo.get_node("Cadera/Columna/Pecho/HombroIzquierdo/BrazoIzquierdo") as Node3D
	var caminar: Dictionary = await _medir_marcha(jugador, cuerpo, muslo_izq, brazo_izq, planeta, centro, radio, 5.0)
	var correr: Dictionary = await _medir_marcha(jugador, cuerpo, muslo_izq, brazo_izq, planeta, centro, radio, 8.0)
	jugador.set("velocidad", 5.0)
	await _esperar(45)
	_comprobar("al caminar piernas y brazos oscilan y el pie de apoyo toca el suelo", (caminar["amp_m"] as float) > 0.7 and (caminar["amp_b"] as float) > 0.6 and (caminar["apoyo"] as bool))
	_comprobar("preparado para 8 m/s con mayor cadencia y zancada sin patinar", (correr["amp_m"] as float) > (caminar["amp_m"] as float) + 0.25 and (correr["cruces"] as int) >= (caminar["cruces"] as int) and (correr["apoyo"] as bool))
	_comprobar("al soltar regresa suavemente al reposo con piernas neutras", absf(muslo_izq.rotation.x) < 0.05)


func _medir_marcha(
	jugador: CharacterBody3D, cuerpo: Node3D, muslo: Node3D, brazo: Node3D,
	planeta: Node3D, centro: Vector3, radio: float, vel_obj: float
) -> Dictionary:
	jugador.set("velocidad", vel_obj)
	_tecla(KEY_W, true)
	await _esperar(18)
	var r_m := Vector2(INF, -INF)
	var r_b := Vector2(INF, -INF)
	var cruces: int = 0
	var signo_prev: float = signf(muslo.rotation.x)
	var apoyo_ok: bool = true
	for _i: int in 90:
		await physics_frame
		var am: float = muslo.rotation.x
		r_m = Vector2(minf(r_m.x, am), maxf(r_m.y, am))
		r_b = Vector2(minf(r_b.x, brazo.rotation.x), maxf(r_b.y, brazo.rotation.x))
		if signf(am) != 0.0 and signf(am) != signo_prev:
			cruces += 1
			signo_prev = signf(am)
		var h: Vector2 = Verif.altura_pies_sobre_suelo(cuerpo, centro, planeta)
		var apoyo: float = minf(h.x, h.y)
		apoyo_ok = apoyo_ok and apoyo > -0.02 and apoyo < 0.02
	_tecla(KEY_W, false)
	return {"amp_m": r_m.y - r_m.x, "amp_b": r_b.y - r_b.x, "cruces": cruces, "apoyo": apoyo_ok}


func _revisar_gesto_pinza(jugador: CharacterBody3D, cuerpo: Node3D, mundo: Node3D, radio: float) -> void:
	jugador.call("establecer_en_vertical", Vector3.UP)
	await _esperar(3)
	_preparar_residuo_frente(jugador, cuerpo, mundo, Vector3.ZERO, radio, 0)
	var mord_sup: Node3D = cuerpo.get_node("Pinza/MordazaSuperior") as Node3D
	var mord_inf: Node3D = cuerpo.get_node("Pinza/MordazaInferior") as Node3D
	var gatillo: Node3D = cuerpo.get_node("Pinza/Gatillo") as Node3D
	var pinza: Node3D = cuerpo.get_node("Pinza") as Node3D
	var recogido: bool = pinza.call("recoger") as bool
	var max_abre: float = -INF
	var min_cierra: float = INF
	var max_gatillo: float = 0.0
	var simetricas: bool = true
	for _i: int in 36:
		await physics_frame
		max_abre = maxf(max_abre, mord_sup.rotation.x)
		min_cierra = minf(min_cierra, mord_sup.rotation.x)
		max_gatillo = maxf(max_gatillo, gatillo.rotation.x)
		simetricas = simetricas and absf(mord_sup.rotation.x + mord_inf.rotation.x) < 0.005
	await _esperar(10)
	_comprobar("gesto de la pinza abre, cierra en sentidos opuestos, mueve gatillo y vuelve", recogido and max_abre > 0.15 and min_cierra < -0.15 and max_gatillo > 0.15 and simetricas and absf(mord_sup.rotation.x) < 0.05)
	pinza.call("soltar_ultimo")


func _revisar_cara_inferior(jugador: CharacterBody3D, cuerpo: Node3D, mundo: Node3D, planeta: Node3D, centro: Vector3, radio: float) -> void:
	jugador.call("establecer_en_vertical", Vector3.DOWN)
	await _esperar(4)
	var h_reposo: Vector2 = Verif.altura_pies_sobre_suelo(cuerpo, centro, planeta)
	var h_soporte: float = jugador.global_position.length() - (planeta.call("radio_en_direccion", jugador.global_position) as float)
	var vertical_ok: bool = cuerpo.global_basis.y.dot(Vector3.DOWN) > 0.999
	_tecla(KEY_W, true)
	var apoyo_caminar: bool = true
	for _i: int in 45:
		await physics_frame
		var h: Vector2 = Verif.altura_pies_sobre_suelo(cuerpo, centro, planeta)
		var apoyo: float = minf(h.x, h.y)
		apoyo_caminar = apoyo_caminar and apoyo > -0.02 and apoyo < 0.02
	_tecla(KEY_W, false)
	await _esperar(20)
	_preparar_residuo_frente(jugador, cuerpo, mundo, centro, radio, 1)
	var pinza: Node3D = cuerpo.get_node("Pinza") as Node3D
	var recoge_abajo: bool = pinza.call("recoger") as bool
	await _esperar(18)
	var suelta_abajo: bool = pinza.call("soltar_ultimo") as bool
	_comprobar("en la cara inferior se orienta, apoya los pies contra el relieve y recoge correctamente", vertical_ok and absf(h_reposo.x) < 0.015 and absf(h_reposo.y) < 0.015 and apoyo_caminar and recoge_abajo and suelta_abajo)
	print("altura punto apoyo jugador sobre relieve (cara inferior): %.4f m" % h_soporte)


func _preparar_residuo_frente(jugador: CharacterBody3D, cuerpo: Node3D, mundo: Node3D, centro: Vector3, radio: float, indice: int) -> void:
	for cercano: RefCounted in mundo.call("todos_en_radio", jugador.global_position, 5.0) as Array:
		mundo.call("retirar", cercano.get("id") as int)
	var reg: RefCounted = (mundo.call("obtener_registros") as Array)[indice] as RefCounted
	var altura: float = (mundo.call("datos_tipo", reg.get("tipo") as int) as Resource).get("altura_apoyo") as float
	var frente: Vector3 = -cuerpo.global_basis.z
	var sup: Vector3 = Geometria.desplazar_sobre_superficie(jugador.global_position, frente * 1.15, centro, radio)
	mundo.call("devolver_al_suelo", reg.get("id") as int, sup + sup.normalized() * altura, Geometria.crear_marco(sup.normalized(), frente))


func _tecla(tecla: Key, pulsada: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = tecla
	ev.pressed = pulsada
	Input.parse_input_event(ev)


func _esperar(cuadros: int) -> void:
	for _c: int in cuadros:
		await physics_frame


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto:
		_fallos += 1
