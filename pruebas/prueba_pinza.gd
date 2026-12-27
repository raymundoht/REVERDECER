extends SceneTree
## Prueba automatica de la pinza. Desde la carpeta del proyecto:
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_pinza.gd

const Geometria = preload("res://scripts/geometria_planetaria.gd")

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena_cargada: PackedScene = load("res://escenas/principal.tscn") as PackedScene
	var escena: Node = escena_cargada.instantiate()
	root.add_child(escena)
	await _esperar(3)

	_comprobar("E activa la pinza con cualquier teclado", _accion_es_tecla_e())
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var radio: float = planeta.get("radio") as float
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var pinza: Node3D = jugador.get_node_or_null("Cuerpo/Pinza") as Node3D
	var objetos: Array[Node] = get_nodes_in_group("objetos_recogibles")
	var lata: Node3D = objetos[0] as Node3D if not objetos.is_empty() else null
	_comprobar("la pinza provisional es visible", pinza != null and pinza.visible)
	_comprobar("hay 36 residuos en la parcela", objetos.size() == 36)
	var todos_sin_fisica: bool = true
	for nodo: Node in objetos:
		todos_sin_fisica = todos_sin_fisica and not (nodo is RigidBody3D)
		todos_sin_fisica = todos_sin_fisica and nodo.find_children(
			"*", "CollisionShape3D", true, false
		).is_empty()
	_comprobar("los residuos no usan fisica individual", lata != null and todos_sin_fisica)
	if pinza == null or lata == null:
		_terminar()
		return
	var datos: Resource = lata.get("datos") as Resource
	_comprobar("cada residuo usa datos propios", datos != null)
	var tiene_altura_apoyo: bool = _tiene_propiedad(lata, &"altura_apoyo")
	_comprobar("la altura de apoyo pertenece al objeto", tiene_altura_apoyo)

	var punto_sujecion: Node3D = pinza.get_node_or_null("PuntoSujecion") as Node3D
	_comprobar("la pinza tiene un punto de sujecion", punto_sujecion != null)
	if punto_sujecion == null:
		_terminar()
		return

	var padre_original: Node = lata.get_parent()
	jugador.call("establecer_en_vertical", Vector3.UP)
	_colocar_relativo(lata, jugador, radio, 4.0, false)
	await _esperar(2)
	await _pulsar(KEY_E)
	_comprobar("no recoge un residuo fuera de alcance", lata.get_parent() == padre_original)

	_colocar_relativo(lata, jugador, radio, 1.0, true)
	await _esperar(2)
	await _pulsar(KEY_E)
	var recogida_desde_atras: bool = lata.get_parent() == punto_sujecion
	_comprobar("no recoge un residuo situado a la espalda", not recogida_desde_atras)
	if recogida_desde_atras:
		await _pulsar(KEY_E)

	_colocar_relativo(lata, jugador, radio, 1.2, false)
	await _esperar(2)
	await _pulsar(KEY_E)
	_comprobar("recoge facilmente un residuo al frente", lata.get_parent() == punto_sujecion)
	_comprobar("el residuo queda sujeto por la pinza", lata.position.is_zero_approx())
	_comprobar(
		"el residuo sujeto no toca el planeta",
		lata.global_position.length() - (radio + (lata.get("altura_apoyo") as float)) > 0.01
	)

	var altura_personalizada: float = lata.get("altura_apoyo") as float
	jugador.call("establecer_en_vertical", Vector3.RIGHT)
	await _esperar(2)
	await _pulsar(KEY_E)
	_comprobar("suelta el residuo en su contenedor", lata.get_parent() == padre_original)
	_comprobar(
		"el residuo se apoya segun la altura de sus datos",
		absf(lata.global_position.length() - (radio + altura_personalizada)) < 0.01
	)
	_comprobar(
		"el residuo se orienta con la superficie",
		absf(lata.global_basis.determinant() - 1.0) < 0.001
	)

	_terminar()


func _colocar_relativo(
	objeto: Node3D,
	jugador: Node3D,
	radio: float,
	distancia: float,
	detras: bool
) -> void:
	var frente: Vector3 = -jugador.global_basis.z * (-1.0 if detras else 1.0)
	var superficie: Vector3 = Geometria.desplazar_sobre_superficie(
		jugador.global_position, frente * distancia, Vector3.ZERO, radio
	)
	var arriba: Vector3 = superficie.normalized()
	objeto.global_position = superficie + arriba * (objeto.get("altura_apoyo") as float)
	objeto.global_basis = Geometria.crear_marco(arriba, frente)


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
	for cuadro: int in cuadros:
		await physics_frame


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto:
		_fallos += 1


func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)
