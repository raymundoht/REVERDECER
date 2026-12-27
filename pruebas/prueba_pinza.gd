extends SceneTree
## Prueba automatica de la pinza conectada al almacen y a la mochila.
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_pinza.gd

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const Verificador = preload("res://pruebas/verificador_residuos.gd")
const VerifMochila = preload("res://pruebas/verificador_mochila.gd")
const VerifRodar = preload("res://pruebas/verificador_objetos_ruedan.gd")

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = (load("res://escenas/principal.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	await _esperar(3)

	_comprobar("E activa la pinza con cualquier teclado", VerifMochila.accion_tecla_valida("usar_pinza", KEY_E))
	_comprobar("Q suelta objetos con cualquier teclado", VerifMochila.accion_tecla_valida("soltar_objeto", KEY_Q))
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var pinza: Node3D = jugador.get_node_or_null("Cuerpo/Pinza") as Node3D
	var mochila: Node = jugador.get_node_or_null("Mochila")
	var mundo: Node3D = escena.get_node_or_null("ResiduosMundo") as Node3D
	_comprobar("la pinza provisional es visible", pinza != null and pinza.visible)
	_comprobar("la pinza encuentra el mundo de residuos", mundo != null)
	if pinza == null or mundo == null or mochila == null:
		_terminar()
		return
	var punto_sujecion: Node3D = pinza.get_node_or_null("PuntoSujecion") as Node3D
	_comprobar("la pinza tiene un punto de sujecion", punto_sujecion != null)
	if punto_sujecion == null:
		_terminar()
		return

	jugador.call("establecer_en_vertical", Vector3.UP)
	await _esperar(2)
	_despejar_zona(mundo, jugador.global_position, 5.0)
	var registro: RefCounted = (mundo.call("obtener_registros") as Array)[0] as RefCounted
	var id: int = registro.get("id") as int
	var datos: Resource = mundo.call("datos_tipo", registro.get("tipo") as int) as Resource
	var altura: float = datos.get("altura_apoyo") as float

	_colocar_registro(mundo, id, jugador, planeta, altura, 4.0, false)
	await _esperar(2)
	await _pulsar(KEY_E)
	_comprobar("no recoge un residuo fuera de alcance", not (pinza.call("esta_sujetando") as bool) and (mochila.call("cantidad") as int) == 0)

	_colocar_registro(mundo, id, jugador, planeta, altura, 1.0, true)
	await _esperar(2)
	await _pulsar(KEY_E)
	var recogido_atras: bool = (pinza.call("esta_sujetando") as bool) or (mochila.call("cantidad") as int) > 0
	_comprobar("no recoge un residuo situado a la espalda", not recogido_atras)
	if recogido_atras:
		await _pulsar(KEY_Q)

	_colocar_registro(mundo, id, jugador, planeta, altura, 1.2, false)
	await _esperar(2)
	var instancias_antes: int = Verificador.instancias_visibles_detalle(mundo)
	await _pulsar(KEY_E)
	var sujeto: Node3D = pinza.call("objeto_sujeto") as Node3D
	_comprobar("recoge un residuo al frente desde el almacen", sujeto != null and sujeto.get_parent() == punto_sujecion)
	_comprobar("solo el objeto sujeto existe como nodo", get_nodes_in_group("objetos_recogibles").size() == 1)
	_comprobar("al recoger desaparece de los datos del suelo", not (registro.get("en_suelo") as bool))
	_comprobar("al recoger desaparece su instancia cercana y punto lejano", Verificador.instancias_visibles_detalle(mundo) == instancias_antes - 1 and not Verificador.punto_lejano_visible(mundo, registro))
	_comprobar("el residuo sujeto usa datos y altura propios", sujeto != null and sujeto.get("datos") == datos and is_equal_approx(sujeto.get("altura_apoyo") as float, altura))
	_comprobar("el residuo sujeto no usa fisica individual", sujeto != null and not (sujeto is RigidBody3D) and sujeto.find_children("*", "CollisionShape3D", true, false).is_empty())
	_comprobar("el residuo queda sujeto en el punto de sujecion", sujeto != null and sujeto.position.is_zero_approx())
	var radio_sujeto: float = planeta.call("radio_en_direccion", sujeto.global_position) as float if sujeto != null else 0.0
	_comprobar("el residuo sujeto no toca el planeta", sujeto != null and sujeto.global_position.length() - (radio_sujeto + altura) > 0.01)

	await _esperar(16)
	_comprobar("tras la animacion corta entra en la mochila", punto_sujecion.get_child_count() == 0 and get_nodes_in_group("objetos_recogibles").is_empty() and not (pinza.call("esta_sujetando") as bool) and (mochila.call("cantidad") as int) == 1 and (mochila.call("contiene", id) as bool))

	jugador.call("establecer_en_vertical", Vector3.RIGHT)
	await _esperar(2)
	var dir_dest: Vector3 = Geometria.vertical(punto_sujecion.global_position, Vector3.ZERO)
	await _pulsar(KEY_Q)
	_comprobar("al soltar deja de existir el nodo sujeto", punto_sujecion.get_child_count() == 0 and get_nodes_in_group("objetos_recogibles").is_empty() and not (pinza.call("esta_sujetando") as bool) and (mochila.call("cantidad") as int) == 0)
	await VerifMochila.esperar_asentado(self, mundo, id)
	_comprobar("al soltar vuelve a los datos del almacen", registro.get("en_suelo") as bool)
	_comprobar("al soltar reaparece en el punto lejano", Verificador.punto_lejano_visible(mundo, registro))
	var esp_soltado: Vector3 = planeta.call("punto_superficie", dir_dest, altura) as Vector3
	var pos_soltado: Vector3 = registro.get("posicion") as Vector3
	var apoyo_soltado: Vector3 = planeta.call("punto_superficie", pos_soltado, altura) as Vector3
	var normal_soltado: Vector3 = planeta.call("normal_en_direccion", pos_soltado) as Vector3
	_comprobar("lo soltado rueda menos de 1 m y se apoya segun la altura de sus datos", pos_soltado.distance_to(esp_soltado) < 1.0 and pos_soltado.distance_to(apoyo_soltado) < 0.01)
	_comprobar("lo soltado queda alineado con la normal al volver a datos", (registro.get("orientacion") as Basis).y.normalized().dot(normal_soltado) > 0.95)

	await _probar_nueve_tipos(mundo, jugador, pinza, mochila, punto_sujecion, planeta)
	_terminar()


func _probar_nueve_tipos(mundo: Node3D, jugador: CharacterBody3D, pinza: Node3D, mochila: Node, punto_sujecion: Node3D, planeta: Node3D) -> void:
	const TUMBADOS: Array[String] = ["Lata azul aplastada", "Botella PET aplastada"]
	var radio: float = planeta.get("radio") as float
	var por_tipo: Dictionary = {}
	for r: RefCounted in mundo.call("obtener_registros") as Array:
		var t: int = r.get("tipo") as int
		if not por_tipo.has(t) and (r.get("en_suelo") as bool):
			por_tipo[t] = r
		if por_tipo.size() == 9:
			break
	jugador.call("establecer_en_vertical", Vector3.UP)
	await _esperar(2)
	_despejar_zona(mundo, jugador.global_position, 5.0)
	var recoge_todos: bool = por_tipo.size() == 9
	var suelta_todos: bool = por_tipo.size() == 9
	var tumbados_ok: bool = true
	for t: int in range(9):
		var reg: RefCounted = por_tipo[t] as RefCounted
		var datos: Resource = mundo.call("datos_tipo", t) as Resource
		var nombre: String = datos.get("nombre") as String
		var altura: float = datos.get("altura_apoyo") as float
		var dir: Vector3 = Geometria.desplazar_sobre_superficie(jugador.global_position, -jugador.global_basis.z * 1.2, Vector3.ZERO, radio).normalized()
		var normal_dest: Vector3 = planeta.call("normal_en_direccion", dir) as Vector3
		var normal_orig: Vector3 = planeta.call("normal_en_direccion", reg.get("posicion") as Vector3) as Vector3
		var orientacion_previa: Basis = reg.get("orientacion") as Basis
		var postura: Basis = Geometria.transportar_marco(orientacion_previa, normal_orig, normal_dest).scaled_local(orientacion_previa.get_scale())
		mundo.call("devolver_al_suelo", reg.get("id") as int, planeta.call("punto_superficie", dir, altura) as Vector3, postura)
		pinza.call("recoger")
		var nodo: Node3D = pinza.call("objeto_sujeto") as Node3D
		recoge_todos = recoge_todos and nodo != null and nodo.get_parent() == punto_sujecion
		if nombre in TUMBADOS and nodo != null:
			tumbados_ok = tumbados_ok and absf(nodo.global_basis.y.normalized().dot(normal_dest)) < 0.2
		await _esperar(18)
		recoge_todos = recoge_todos and (mochila.call("cantidad") as int) == 1
		pinza.call("soltar_ultimo")
		await VerifMochila.esperar_asentado(self, mundo, reg.get("id") as int)
		var pos_fin: Vector3 = reg.get("posicion") as Vector3
		var muestra_fin: Dictionary = planeta.call("muestrear_superficie", pos_fin) as Dictionary
		var apoyo_fin: Vector3 = pos_fin.normalized() * (muestra_fin["radio"] as float)
		var normal_fin: Vector3 = muestra_fin["normal"] as Vector3
		suelta_todos = suelta_todos and punto_sujecion.get_child_count() == 0 and (mochila.call("esta_vacia") as bool) and (reg.get("en_suelo") as bool) and absf((pos_fin - apoyo_fin).dot(normal_fin) - altura) < 0.01 and VerifRodar.apoyado_y_alineado(mundo, planeta, reg.get("id") as int)
		if nombre in TUMBADOS:
			var eje_fin: Vector3 = (reg.get("orientacion") as Basis).y.normalized()
			tumbados_ok = tumbados_ok and absf(eje_fin.dot(normal_fin)) < 0.2
		mundo.call("retirar", reg.get("id") as int)
	_comprobar("la pinza recoge los nueve tipos", recoge_todos)
	_comprobar("la pinza suelta los nueve tipos apoyados", suelta_todos)
	_comprobar("los residuos tumbados conservan su postura de apoyo", tumbados_ok)


func _despejar_zona(mundo: Node3D, centro: Vector3, radio: float) -> void:
	for cercano: RefCounted in mundo.call("todos_en_radio", centro, radio) as Array:
		mundo.call("retirar", cercano.get("id") as int)


func _colocar_registro(mundo: Node3D, id: int, jugador: Node3D, planeta: Node3D, altura: float, distancia: float, detras: bool) -> void:
	var radio: float = planeta.get("radio") as float
	var frente: Vector3 = -jugador.global_basis.z * (-1.0 if detras else 1.0)
	var dir: Vector3 = Geometria.desplazar_sobre_superficie(jugador.global_position, frente * distancia, Vector3.ZERO, radio).normalized()
	var normal: Vector3 = planeta.call("normal_en_direccion", dir) as Vector3
	mundo.call("devolver_al_suelo", id, planeta.call("punto_superficie", dir, altura) as Vector3, Geometria.crear_marco(normal, frente))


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
