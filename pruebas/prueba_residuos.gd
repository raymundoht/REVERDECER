extends SceneTree
## Prueba automatica de los residuos planetarios. Desde el proyecto:
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_residuos.gd

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const Verificador = preload("res://pruebas/verificador_residuos.gd")
const Catalogo = preload("res://pruebas/verificador_catalogo_residuos.gd")

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = load("res://escenas/principal.tscn").instantiate()
	root.add_child(escena)
	await _esperar(3)
	var mundo: Node3D = escena.get_node_or_null("ResiduosMundo") as Node3D
	_comprobar("existe el mundo de residuos sin parcela", mundo != null)
	_comprobar("se retiro la parcela visible", escena.get_node_or_null("ParcelaResiduos") == null)
	if mundo == null:
		_terminar()
		return
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var radio: float = planeta.get("radio") as float
	var registros: Array = mundo.call("obtener_registros") as Array
	_comprobar("hay 6000 residuos configurables", registros.size() == 6000)
	_comprobar("la generacion tarda menos de 2 s", (mundo.get("tiempo_generacion_ms") as int) < 2000)
	_revisar_catalogo(mundo, planeta, registros)
	_revisar_reparto_y_cobertura(mundo, registros, radio)
	_revisar_apoyo_y_distancia(mundo, planeta, registros, radio)
	await _revisar_renderizado(escena, mundo)
	await _revisar_semilla(mundo, registros)
	_revisar_consultas(mundo, planeta, registros)
	_revisar_retirar_y_devolver(mundo, planeta, radio)
	_terminar()


func _revisar_catalogo(mundo: Node3D, planeta: Node3D, registros: Array) -> void:
	var datos: Dictionary = Catalogo.revisar_catalogo(mundo)
	_comprobar("estan los nueve nombres y escenas distintas", datos["nombres"] and datos["escenas"])
	_comprobar("ningun residuo usa fisica individual y la conserva es clara", datos["sin_fisica"] and datos["conserva_clara"])
	_comprobar("los nueve residuos miden la escala real por 1.5", Catalogo.revisar_dimensiones(mundo, root))
	_comprobar("las mallas se apoyan sobre la superficie visible", Catalogo.revisar_apoyo_visual(mundo, planeta, root))
	_comprobar("los sectores comparten mallas y hay giros variados", Catalogo.revisar_mallas_compartidas(mundo) and Catalogo.tiene_giros_variados(registros))


func _revisar_reparto_y_cobertura(mundo: Node3D, registros: Array, radio: float) -> void:
	var materiales: Array[int] = [0, 0, 0]
	var octantes: Dictionary = {}
	var agrupados: int = 0
	var sueltos: int = 0
	for registro: RefCounted in registros:
		var material: int = registro.get("material") as int
		materiales[material] += 1
		var posicion: Vector3 = registro.get("posicion") as Vector3
		var clave := Vector3i(1 if posicion.x >= 0.0 else -1, 1 if posicion.y >= 0.0 else -1, 1 if posicion.z >= 0.0 else -1)
		octantes[clave] = octantes.get(clave, 0) + 1
		if (registro.get("grupo") as int) >= 0:
			agrupados += 1
		else:
			sueltos += 1
	_comprobar("hay 2000 residuos de cada material", materiales == [2000, 2000, 2000])
	var cobertura: bool = octantes.size() == 8
	for cantidad: int in octantes.values():
		cobertura = cobertura and cantidad >= 500
	_comprobar("los residuos cubren todos los octantes", cobertura)
	_comprobar("hay montones naturales y residuos sueltos", agrupados > 4200 and sueltos > 600)
	_comprobar("los montones no forman filas regulares", Verificador.montones_sin_filas(registros))
	var inicio: Vector3 = Vector3.UP * (radio + 0.1)
	var centro_monton: Vector3 = Geometria.desplazar_sobre_superficie(Vector3.UP * radio, Vector3.FORWARD * 10.0, Vector3.ZERO, radio, 0.1)
	var cerca: Array = mundo.call("todos_en_radio", centro_monton, 11.0) as Array
	_comprobar("se conserva la densidad cercana al inicio", cerca.size() >= 30 and cerca.size() <= 50)
	_comprobar("el inicio tiene residuos accesibles", mundo.call("mas_cercano", inicio, 20.0) != null)


func _revisar_apoyo_y_distancia(mundo: Node3D, planeta: Node3D, registros: Array, radio: float) -> void:
	var apoyados: bool = true
	var lejos: bool = true
	for registro: RefCounted in registros:
		var datos: Resource = mundo.call("datos_tipo", registro.get("tipo") as int) as Resource
		var posicion: Vector3 = registro.get("posicion") as Vector3
		var muestra: Dictionary = planeta.call("muestrear_superficie", posicion) as Dictionary
		var apoyo: Vector3 = posicion.normalized() * (muestra["radio"] as float)
		var normal: Vector3 = muestra["normal"] as Vector3
		apoyados = apoyados and absf(
			(posicion - apoyo).dot(normal) - (datos.get("altura_apoyo") as float)
		) < 0.003
		var angulo: float = acos(clampf(posicion.normalized().dot(Vector3.UP), -1.0, 1.0))
		lejos = lejos and angulo * radio >= 2.0
		apoyados = apoyados and absf((registro.get("orientacion") as Basis).determinant()) > 0.01
	_comprobar("todos estan apoyados y orientados", apoyados)
	_comprobar("ninguno queda a menos de 2 m del inicio", lejos)


func _revisar_renderizado(escena: Node, mundo: Node3D) -> void:
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	_comprobar("no hay 6000 nodos de residuos", get_nodes_in_group("objetos_recogibles").is_empty())
	_comprobar("el detalle usa un radio de 120 a 150 m", (mundo.get("radio_detalle") as float) >= 120.0 and (mundo.get("radio_detalle") as float) <= 150.0)
	var dc_cerca: int = mundo.call("draw_calls_detalle") as int
	_comprobar("el detalle cerca dibuja instancias bajo 600 draw calls", dc_cerca > 0 and dc_cerca < 600)
	_comprobar("la vista lejana usa como maximo tres draw calls", (mundo.call("draw_calls_lejanos") as int) <= 3)
	pivote.call("establecer_zoom_inmediato", 1.0)
	await _esperar(2)
	_comprobar("en vista lejana se ocultan los sectores cercanos", (mundo.call("draw_calls_detalle") as int) == 0)
	_comprobar("en vista lejana se muestran los tres puntos de color", (mundo.call("draw_calls_lejanos") as int) == 3)
	pivote.call("establecer_zoom_inmediato", 0.08)
	var inicio_cambio: int = Time.get_ticks_usec()
	jugador.call("establecer_en_vertical", Vector3(1.0, 1.0, 1.0).normalized())
	await _esperar(2)
	var dc_diagonal: int = mundo.call("draw_calls_detalle") as int
	var cambio_ms: float = float(Time.get_ticks_usec() - inicio_cambio) / 1000.0
	_comprobar("en otra zona del planeta sigue bajo 600 draw calls", dc_diagonal > 0 and dc_diagonal < 600)
	_comprobar("cambiar de sector no produce tirones", cambio_ms < 50.0)
	jugador.call("establecer_en_vertical", Vector3.UP)
	await _esperar(2)


func _revisar_semilla(mundo: Node3D, registros: Array) -> void:
	var escena_mundo: PackedScene = load("res://escenas/residuos_mundo.tscn") as PackedScene
	var copia: Node3D = escena_mundo.instantiate() as Node3D
	root.add_child(copia)
	await _esperar(2)
	var otros: Array = copia.call("obtener_registros") as Array
	_comprobar("la misma semilla repite la distribucion", Verificador.misma_semilla(registros, otros))
	copia.queue_free()
	var distinta: Node3D = escena_mundo.instantiate() as Node3D
	distinta.set("cantidad_residuos", 300)
	distinta.set("semilla", 9999)
	root.add_child(distinta)
	await _esperar(2)
	var registros_distintos: Array = distinta.call("obtener_registros") as Array
	_comprobar("la cantidad y semilla son configurables", registros_distintos.size() == 300 and not Verificador.misma_semilla(registros.slice(0, 300), registros_distintos))
	distinta.queue_free()
	await _esperar(1)


func _revisar_consultas(mundo: Node3D, planeta: Node3D, registros: Array) -> void:
	for consulta: Array in [[Vector3.UP, 20.0], [Vector3.RIGHT, 45.0], [Vector3.FORWARD, 80.0]]:
		var posicion: Vector3 = planeta.call("punto_superficie", consulta[0] as Vector3, 0.1) as Vector3
		var radio: float = consulta[1] as float
		var indexados: Array = mundo.call("todos_en_radio", posicion, radio) as Array
		var brutos: Array[int] = Verificador.ids_en_radio_fuerza_bruta(registros, posicion, radio)
		_comprobar("la consulta indexada coincide con fuerza bruta", Verificador.ids_consulta(indexados) == brutos)
		var cercano: RefCounted = mundo.call("mas_cercano", posicion, radio) as RefCounted
		var bruto: RefCounted = Verificador.mas_cercano_fuerza_bruta(registros, posicion, radio)
		_comprobar("el mas cercano coincide con fuerza bruta", cercano == bruto)


func _revisar_retirar_y_devolver(mundo: Node3D, planeta: Node3D, radio: float) -> void:
	var inicio: Vector3 = planeta.call("punto_superficie", Vector3.UP, 0.1) as Vector3
	var registro: RefCounted = mundo.call("mas_cercano", inicio, 20.0) as RefCounted
	var id: int = registro.get("id") as int
	var antes_instancias: int = Verificador.instancias_visibles_detalle(mundo)
	var t0: int = Time.get_ticks_usec()
	var retirado: bool = mundo.call("retirar", id) as bool
	var retiro_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	_comprobar("retirar actualiza la fuente unica", retirado and not registro.get("en_suelo"))
	_comprobar("retirar quita la instancia cercana", Verificador.instancias_visibles_detalle(mundo) == antes_instancias - 1)
	_comprobar("retirar oculta el punto lejano", not Verificador.punto_lejano_visible(mundo, registro))
	_comprobar("retirar no produce tiron", retiro_ms < 5.0)
	_comprobar("lo retirado desaparece de consultas", not Verificador.ids_consulta(mundo.call("todos_en_radio", inicio, 20.0) as Array).has(id))
	var dir_dev: Vector3 = Geometria.desplazar_sobre_superficie(
		Vector3.UP * radio, Vector3.RIGHT * 3.0, Vector3.ZERO, radio
	).normalized()
	var datos: Resource = mundo.call("datos_tipo", registro.get("tipo") as int) as Resource
	var posicion: Vector3 = planeta.call("punto_superficie", dir_dev, datos.get("altura_apoyo") as float) as Vector3
	_comprobar("devolver reactiva el residuo", mundo.call("devolver_al_suelo", id, posicion, registro.get("orientacion") as Basis))
	_comprobar("devolver restaura instancia cercana y punto lejano", Verificador.instancias_visibles_detalle(mundo) == antes_instancias and Verificador.punto_lejano_visible(mundo, registro))
	_comprobar("lo devuelto vuelve a las consultas", Verificador.ids_consulta(mundo.call("todos_en_radio", posicion, 0.5) as Array).has(id))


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
