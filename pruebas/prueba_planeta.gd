extends SceneTree
## Prueba automatica del planeta, la gravedad local y el zoom. Desde el proyecto:
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_planeta.gd

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const VerificadorPlaneta = preload("res://pruebas/verificador_planeta.gd")
const VerifMochila = preload("res://pruebas/verificador_mochila.gd")
const RADIO_ESPERADO: float = 358.0
const VELOCIDAD: float = 5.0
var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena_cargada: PackedScene = load("res://escenas/principal.tscn") as PackedScene
	var escena: Node = escena_cargada.instantiate()
	root.add_child(escena)
	await _esperar(3)
	var planeta: Node3D = escena.get_node_or_null("Planeta") as Node3D
	_comprobar("el planeta sustituye al suelo plano", planeta != null)
	_comprobar("ya no hay suelo plano ni paredes invisibles", escena.get_node_or_null("Suelo") == null and escena.get_node_or_null("Limites") == null)
	_comprobar("ya no queda la capa de limites", String(ProjectSettings.get_setting("layer_names/3d_physics/layer_2", "")).is_empty())
	if planeta == null:
		_terminar()
		return
	var radio: float = planeta.get("radio") as float
	_comprobar("el radio configurable vale 358 m", is_equal_approx(radio, RADIO_ESPERADO))
	var esfera: SphereShape3D = (planeta.get_node("Cuerpo/Colision") as CollisionShape3D).shape as SphereShape3D
	_comprobar("la colision es coherente bajo el valle mas profundo", esfera != null and esfera.radius > 0.0 and esfera.radius <= (planeta.call("radio_minimo") as float))
	_comprobar("la malla usa varios trozos", planeta.get_node("Trozos").get_child_count() >= 24)
	_comprobar("la malla tiene menos de 250000 triangulos", VerificadorPlaneta.contar_triangulos(planeta) < 250000)
	var triangulos_escena: int = VerificadorPlaneta.contar_triangulos_escena(escena)
	_comprobar("la escena completa queda bajo 300000 triangulos", triangulos_escena < 300000)
	_comprobar("el error visual maximo es menor de 2 cm", planeta.call("error_visual_estimado") < 0.02)
	_comprobar("los triangulos miran hacia fuera en sentido horario", VerificadorPlaneta.orientacion_exterior_horaria(planeta))
	_comprobar("el ocre tiene variacion suave", VerificadorPlaneta.tiene_variacion(planeta))
	var color_promedio: Color = VerificadorPlaneta.color_promedio(planeta)
	_comprobar("el ocre se convierte de sRGB a lineal", color_promedio.r > 0.35 and color_promedio.r < 0.52 and color_promedio.g > 0.08 and color_promedio.g < 0.2 and color_promedio.b > 0.03 and color_promedio.b < 0.1)

	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	for vertical: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.DOWN]:
		jugador.call("establecer_en_vertical", vertical)
		await _esperar(2)
		var radio_local: float = planeta.call("radio_en_direccion", vertical) as float
		_comprobar("se apoya en %s" % vertical, absf(jugador.global_position.length() - radio_local) < 0.01)
		_comprobar("la vertical se alinea en %s" % vertical, jugador.global_basis.y.dot(vertical) > 0.9999)

	await _probar_vuelta_completa(planeta, jugador)
	await _probar_zoom(planeta, jugador)
	await _probar_pinza_inferior(escena, planeta, jugador)
	_terminar()


func _probar_vuelta_completa(planeta: Node3D, jugador: CharacterBody3D) -> void:
	var geometria: Script = load("res://scripts/geometria_planetaria.gd") as Script
	_comprobar("existe la utilidad planetaria comun", geometria != null)
	if geometria == null:
		return
	jugador.call("establecer_en_vertical", Vector3.UP)
	var posicion_inicial: Vector3 = jugador.global_position
	var dir_previa: Vector3 = posicion_inicial.normalized()
	var angulo_total: float = 0.0
	var cuadros: int = 0
	var max_cuadros: int = 500 * 60
	_tecla(KEY_W, true)
	while angulo_total < TAU and cuadros < max_cuadros:
		await physics_frame
		cuadros += 1
		var dir_actual: Vector3 = jugador.global_position.normalized()
		angulo_total += atan2(dir_previa.cross(dir_actual).length(), dir_previa.dot(dir_actual))
		dir_previa = dir_actual
	_tecla(KEY_W, false)
	var segundos: float = float(cuadros) / 60.0
	_comprobar("la vuelta simulada tarda entre 7 y 8 minutos", segundos >= 420.0 and segundos <= 480.0)
	_comprobar("la vuelta por un circulo maximo regresa al inicio", jugador.global_position.distance_to(posicion_inicial) < 1.0)
	_comprobar("la vertical queda alineada tras la vuelta", jugador.global_basis.y.dot(jugador.global_position.normalized()) > 0.9999)


func _probar_zoom(planeta: Node3D, jugador: CharacterBody3D) -> void:
	jugador.call("establecer_en_vertical", Vector3.UP)
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	var camara: Camera3D = pivote.get_node("Camara") as Camera3D
	var marcador: GeometryInstance3D = jugador.get_node("MarcadorJugador") as GeometryInstance3D
	_comprobar("la camara ajusta near y far", camara.near <= 0.1 and camara.far >= 1500.0)
	_comprobar("el marcador lejano no proyecta sombra", marcador.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	pivote.call("establecer_zoom_inmediato", 0.0)
	await _esperar(2)
	_comprobar("el zoom minimo queda cerca de 3 m", absf(camara.global_position.distance_to(pivote.global_position) - 3.0) < 0.2)
	_comprobar("la camara cercana queda fuera del planeta", camara.global_position.length() > (planeta.call("radio_en_direccion", camara.global_position) as float))
	var maxima: float = pivote.call("distancia_maxima") as float
	pivote.call("establecer_zoom_inmediato", 0.5)
	await _esperar(2)
	_comprobar("la distancia de zoom crece exponencialmente", absf(camara.global_position.distance_to(pivote.global_position) - sqrt(3.0 * maxima)) < 0.5)
	var rueda := InputEventMouseButton.new()
	rueda.button_index = MOUSE_BUTTON_WHEEL_DOWN
	rueda.pressed = true
	var zoom_antes: float = pivote.get("nivel_zoom_objetivo") as float
	pivote.call("_unhandled_input", rueda)
	_comprobar("la rueda usa media muesca anterior", is_equal_approx(pivote.get("nivel_zoom_objetivo") as float, zoom_antes + 0.04))
	var gesto := InputEventPanGesture.new()
	gesto.delta = Vector2(0.0, 1.0)
	zoom_antes = pivote.get("nivel_zoom_objetivo") as float
	pivote.call("_unhandled_input", gesto)
	_comprobar("el trackpad usa un factor pequeno", is_equal_approx(pivote.get("nivel_zoom_objetivo") as float, zoom_antes + 0.008))
	var camara_segura: bool = true
	for paso: int in 11:
		pivote.call("establecer_zoom_inmediato", float(paso) / 10.0)
		camara_segura = camara_segura and camara.global_position.length() > (planeta.call("radio_en_direccion", camara.global_position) as float)
	_comprobar("la camara nunca atraviesa el planeta", camara_segura)
	pivote.call("establecer_zoom_inmediato", 1.0)
	await _esperar(2)
	var radio_max: float = planeta.call("radio_maximo") as float
	var distancia_centro: float = camara.global_position.length()
	var angulo_planeta: float = asin(radio_max / distancia_centro)
	_comprobar("el zoom maximo centra el planeta", (-camara.global_basis.z).dot(-camara.global_position.normalized()) > 0.999)
	_comprobar("el planeta entero cabe en el encuadre", angulo_planeta < deg_to_rad(camara.fov * 0.5))
	_comprobar("el zoom lejano muestra el marcador", jugador.get_node("MarcadorJugador").visible)
	var ambiente: WorldEnvironment = jugador.get_parent().get_node("Ambiente") as WorldEnvironment
	var cielo: ShaderMaterial = ambiente.environment.sky.sky_material as ShaderMaterial
	_comprobar("el fondo lejano cambia a espacio violeta", (cielo.get_shader_parameter("mezcla_espacio") as float) > 0.9)
	var sol: DirectionalLight3D = jugador.get_parent().get_node("Sol") as DirectionalLight3D
	_comprobar("la luz lejana ilumina hacia la camara", (-sol.global_basis.z).dot(-camara.global_position.normalized()) > 0.98)
	pivote.call("girar", Vector2(90.0 / (pivote.get("sensibilidad") as float), 0.0))
	await _esperar(2)
	_comprobar("la luz lejana sigue valida al orbitar 90 grados", (-sol.global_basis.z).dot(-camara.global_position.normalized()) > 0.98 and is_equal_approx(sol.global_basis.determinant(), 1.0))
	_comprobar("el lado en sombra conserva luz ambiental suave", ambiente.environment.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR and ambiente.environment.ambient_light_energy >= 0.3 and ambiente.environment.ambient_light_energy <= 0.5)


func _probar_pinza_inferior(escena: Node, planeta: Node3D, jugador: CharacterBody3D) -> void:
	jugador.get_node("PivoteCamara").call("establecer_zoom_inmediato", 0.0)
	jugador.call("establecer_en_vertical", Vector3.DOWN)
	await _esperar(2)
	var sol: DirectionalLight3D = escena.get_node("Sol") as DirectionalLight3D
	_comprobar("la luz sigue dando de dia abajo", (-sol.global_basis.z).dot(Vector3.UP) > 0.9)
	_comprobar("las sombras cercanas siguen activas", sol.shadow_enabled and sol.directional_shadow_max_distance <= 100.0)
	var ambiente: WorldEnvironment = escena.get_node("Ambiente") as WorldEnvironment
	var cielo: ShaderMaterial = ambiente.environment.sky.sky_material as ShaderMaterial
	var vertical_cielo: Vector3 = cielo.get_shader_parameter("vertical_local") as Vector3
	_comprobar("el horizonte sigue la vertical local", vertical_cielo.dot(Vector3.DOWN) > 0.999)
	var pinza: Node3D = jugador.get_node("Cuerpo/Pinza") as Node3D
	var punto: Node3D = pinza.get_node("PuntoSujecion") as Node3D
	var mundo: Node3D = escena.get_node("ResiduosMundo") as Node3D
	for cercano: RefCounted in mundo.call("todos_en_radio", jugador.global_position, 4.0) as Array:
		mundo.call("retirar", cercano.get("id") as int)
	var registro: RefCounted = (mundo.call("obtener_registros") as Array)[0] as RefCounted
	var id: int = registro.get("id") as int
	var datos: Resource = mundo.call("datos_tipo", registro.get("tipo") as int) as Resource
	var radio: float = planeta.get("radio") as float
	var altura: float = datos.get("altura_apoyo") as float
	var frente: Vector3 = -jugador.global_basis.z
	var dir_obj: Vector3 = Geometria.desplazar_sobre_superficie(
		jugador.global_position, frente * 1.2, Vector3.ZERO, radio
	).normalized()
	var norm_obj: Vector3 = planeta.call("normal_en_direccion", dir_obj) as Vector3
	var pos_obj: Vector3 = planeta.call("punto_superficie", dir_obj, altura) as Vector3
	mundo.call("devolver_al_suelo", id, pos_obj, Geometria.crear_marco(norm_obj, frente))
	pinza.call("interactuar")
	_comprobar("recoge en la cara inferior", punto.get_child_count() == 1 and not (registro.get("en_suelo") as bool))
	pinza.call("soltar_ultimo")
	await VerifMochila.esperar_asentado(self, mundo, id)
	_comprobar("suelta en la cara inferior", punto.get_child_count() == 0 and (registro.get("en_suelo") as bool))
	var pos_fin: Vector3 = registro.get("posicion") as Vector3
	var m_fin: Dictionary = planeta.call("muestrear_superficie", pos_fin) as Dictionary
	var apoyo_fin: Vector3 = pos_fin.normalized() * (m_fin["radio"] as float)
	_comprobar("lo soltado queda apoyado abajo", absf((pos_fin - apoyo_fin).dot(m_fin["normal"] as Vector3) - altura) < 0.01)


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
