extends SceneTree
## Prueba automática de la pinza. Desde la carpeta del proyecto:
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_pinza.gd

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena_cargada: PackedScene = load("res://escenas/principal.tscn") as PackedScene
	var escena: Node = escena_cargada.instantiate()
	root.add_child(escena)
	await _esperar(3)

	_comprobar("E activa la pinza con cualquier teclado", _accion_es_tecla_e())
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var pinza: Node3D = jugador.get_node_or_null("Cuerpo/Pinza") as Node3D
	var lata: Node3D = escena.get_node_or_null("Lata") as Node3D
	_comprobar("la pinza provisional es visible", pinza != null and pinza.visible)
	_comprobar("hay una sola lata de prueba", get_nodes_in_group("objetos_recogibles").size() == 1)
	_comprobar("la lata no usa fisica individual", lata != null and not (lata is RigidBody3D))
	if pinza == null or lata == null:
		_terminar()
		return
	var cuerpo_lata: MeshInstance3D = lata.get_node("Cuerpo") as MeshInstance3D
	var tapa_lata: MeshInstance3D = lata.get_node("TapaSuperior") as MeshInstance3D
	var tamano_cuerpo: Vector3 = cuerpo_lata.mesh.get_aabb().size
	var tamano_tapa: Vector3 = tapa_lata.mesh.get_aabb().size
	_comprobar(
		"la lata mide unos 0.3 m por 0.2 m",
		tamano_cuerpo.y <= 0.3 and tamano_tapa.x <= 0.21 and tamano_tapa.z <= 0.21
	)
	var tiene_altura_apoyo: bool = _tiene_propiedad(lata, &"altura_apoyo")
	_comprobar("la altura de apoyo pertenece al objeto", tiene_altura_apoyo)

	var punto_sujecion: Node3D = pinza.get_node_or_null("PuntoSujecion") as Node3D
	_comprobar("la pinza tiene un punto de sujecion", punto_sujecion != null)
	if punto_sujecion == null:
		_terminar()
		return

	jugador.global_position = Vector3(0.0, 0.0, 4.0)
	await _esperar(2)
	await _pulsar(KEY_E)
	_comprobar("no recoge una lata fuera de alcance", lata.get_parent() == escena)

	jugador.global_position = Vector3.ZERO
	lata.global_position = Vector3(0.0, 0.15, 1.0)
	await _esperar(2)
	await _pulsar(KEY_E)
	var recogida_desde_atras: bool = lata.get_parent() == punto_sujecion
	_comprobar("no recoge una lata situada a la espalda", not recogida_desde_atras)
	if recogida_desde_atras:
		await _pulsar(KEY_E)

	lata.global_position = Vector3(0.0, 0.15, -1.2)
	await _esperar(2)
	await _pulsar(KEY_E)
	_comprobar("recoge facilmente la lata pequena al frente", lata.get_parent() == punto_sujecion)
	_comprobar("la lata queda sujeta por la pinza", lata.position.is_zero_approx())
	_comprobar("la lata sujeta no toca el suelo", lata.global_position.y - 0.15 > 0.01)

	var altura_personalizada := 0.18
	if tiene_altura_apoyo:
		lata.set(&"altura_apoyo", altura_personalizada)
	jugador.global_position = Vector3(19.8, 0.0, -19.8)
	await _esperar(2)
	await _pulsar(KEY_E)
	_comprobar("suelta la lata en la escena", lata.get_parent() == escena)
	_comprobar(
		"la lata se apoya segun la altura del propio objeto",
		is_equal_approx(lata.global_position.y, altura_personalizada)
	)
	_comprobar(
		"la lata queda dentro de los limites",
		absf(lata.global_position.x) <= 19.5 and absf(lata.global_position.z) <= 19.5
	)

	_terminar()


func _tiene_propiedad(objeto: Object, nombre: StringName) -> bool:
	for propiedad: Dictionary in objeto.get_property_list():
		if propiedad["name"] == nombre:
			return true
	return false


func _accion_es_tecla_e() -> bool:
	if not InputMap.has_action("usar_pinza"):
		return false
	for evento: InputEvent in InputMap.action_get_events("usar_pinza"):
		if evento is InputEventKey:
			var tecla: InputEventKey = evento as InputEventKey
			if tecla.physical_keycode == KEY_E and tecla.device == -1:
				return true
	return false


func _pulsar(tecla: Key) -> void:
	_tecla(tecla, true)
	await _esperar(2)
	_tecla(tecla, false)
	await _esperar(2)


func _tecla(tecla: Key, pulsada: bool) -> void:
	var evento := InputEventKey.new()
	evento.physical_keycode = tecla
	evento.pressed = pulsada
	Input.parse_input_event(evento)


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await physics_frame


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto:
		_fallos += 1


func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)
