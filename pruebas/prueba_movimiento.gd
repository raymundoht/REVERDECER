extends SceneTree
## Prueba automatica del movimiento y la camara. Desde la carpeta del proyecto:
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_movimiento.gd

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var radio: float = planeta.get("radio") as float
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	await _esperar(30)
	_comprobar("se apoya en el planeta", absf(jugador.position.length() - (planeta.call("radio_en_direccion", jugador.position) as float)) < 0.01)
	_comprobar("su vertical apunta fuera del planeta", jugador.global_basis.y.dot(jugador.position.normalized()) > 0.9999)

	var antes: Vector3 = jugador.position
	await _pulsar(KEY_W, 60)
	var avance: float = _distancia_superficie(antes, jugador.position, radio)
	_comprobar("W avanza unos 5 m en un segundo", avance > 4.0 and avance < 6.0)
	await _esperar(30)
	_comprobar("se detiene al soltar", jugador.velocity.length() < 0.01)

	antes = jugador.position
	var derecha_antes: Vector3 = jugador.global_basis.x
	await _pulsar(KEY_D, 60)
	var desplazamiento: Vector3 = jugador.position - antes
	_comprobar("D va a la derecha local", desplazamiento.dot(derecha_antes) > 4.0)
	var frente: Vector3 = -jugador.get_node("Cuerpo").global_basis.z
	_comprobar("el cuerpo mira hacia donde camina", frente.dot(derecha_antes) > 0.95)

	# Con 600 px a 0.15 grados, la camara gira 90 grados a la derecha.
	pivote.call("girar", Vector2(600, 0))
	antes = jugador.position
	var frente_camara: Vector3 = -pivote.global_basis.z
	frente_camara -= jugador.global_basis.y * frente_camara.dot(jugador.global_basis.y)
	frente_camara = frente_camara.normalized()
	await _pulsar(KEY_W, 60)
	desplazamiento = jugador.position - antes
	_comprobar("W sigue la direccion de la camara", desplazamiento.dot(frente_camara) > 4.0)

	pivote.call("girar", Vector2(0, 5000))
	_comprobar("la camara no baja del limite", is_equal_approx(pivote.get("inclinacion_grados") as float, -65.0))
	pivote.call("girar", Vector2(0, -5000))
	_comprobar("la camara no sube del limite", is_equal_approx(pivote.get("inclinacion_grados") as float, 10.0))

	await _pulsar(KEY_W, 420)
	_comprobar("puede seguir caminando sin bordes", absf(jugador.position.length() - (planeta.call("radio_en_direccion", jugador.position) as float)) < 0.01)
	_comprobar("el marco sigue alineado tras caminar", jugador.global_basis.y.dot(jugador.position.normalized()) > 0.9999)

	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)


func _distancia_superficie(a: Vector3, b: Vector3, radio: float) -> float:
	return acos(clampf(a.normalized().dot(b.normalized()), -1.0, 1.0)) * radio


func _pulsar(tecla: Key, cuadros: int) -> void:
	_tecla(tecla, true)
	await _esperar(cuadros)
	_tecla(tecla, false)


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
