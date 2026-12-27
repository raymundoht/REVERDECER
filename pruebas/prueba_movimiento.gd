extends SceneTree
## Prueba automática del movimiento y la cámara. Desde la carpeta del proyecto:
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_movimiento.gd

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	var jugador: CharacterBody3D = escena.get_node("Jugador")
	var pivote: Node3D = jugador.get_node("PivoteCamara")
	await _esperar(30)
	_comprobar("se apoya en el suelo", jugador.is_on_floor() and absf(jugador.position.y) < 0.05)

	await _pulsar(KEY_W, 60)
	_comprobar("W avanza unos 5 m en un segundo", jugador.position.z < -4.0 and jugador.position.z > -6.0)
	await _esperar(30)
	_comprobar("se detiene al soltar", jugador.velocity.length() < 0.01)

	var antes := jugador.position
	await _pulsar(KEY_D, 60)
	_comprobar("D va a la derecha", jugador.position.x > antes.x + 4.0)
	var frente: Vector3 = -jugador.get_node("Cuerpo").global_basis.z
	_comprobar("el cuerpo mira hacia donde camina", frente.x > 0.95)

	# Con 600 px a 0.15 grados, la cámara gira 90 grados a la derecha.
	pivote.girar(Vector2(600, 0))
	antes = jugador.position
	await _pulsar(KEY_W, 60)
	_comprobar("W sigue la dirección de la cámara", jugador.position.x > antes.x + 4.0)

	pivote.girar(Vector2(0, 5000))
	_comprobar("la cámara no baja del límite", is_equal_approx(pivote.rotation_degrees.x, -65.0))
	pivote.girar(Vector2(0, -5000))
	_comprobar("la cámara no sube del límite", is_equal_approx(pivote.rotation_degrees.x, 10.0))

	await _pulsar(KEY_W, 420)
	_comprobar("no se cae por el borde", jugador.position.x < 20.0 and jugador.position.x > 19.0 and jugador.is_on_floor())

	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)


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
	for i in cuadros:
		await physics_frame


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto:
		_fallos += 1
