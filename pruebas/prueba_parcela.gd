extends SceneTree
## Prueba automatica de la parcela y sus nueve tipos de residuos. Desde el proyecto:
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_parcela.gd

const VerificadorParcela = preload("res://pruebas/verificador_parcela.gd")
const Geometria = preload("res://scripts/geometria_planetaria.gd")
const NOMBRES_ESPERADOS: Array[String] = [
	"Lata roja aplastada",
	"Lata azul aplastada",
	"Conserva abierta",
	"Botella de vidrio",
	"Frasco de vidrio",
	"Fragmentos de vidrio",
	"Botella PET aplastada",
	"Bidon con asa",
	"Vaso aplastado",
]
const NOMBRES_TUMBADOS: Array[String] = [
	"Lata azul aplastada",
	"Botella PET aplastada",
]

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena_cargada: PackedScene = load("res://escenas/principal.tscn") as PackedScene
	var escena: Node = escena_cargada.instantiate()
	root.add_child(escena)
	await _esperar(3)

	var parcela: Node3D = escena.get_node_or_null("ParcelaResiduos") as Node3D
	_comprobar("la parcela existe frente al jugador", parcela != null)
	if parcela == null:
		_terminar()
		return

	var residuos: Array[Node] = get_nodes_in_group("objetos_recogibles")
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var jugador: Node3D = escena.get_node("Jugador") as Node3D
	var hacia_parcela: Vector3 = parcela.global_position - jugador.global_position
	_comprobar(
		"la parcela sigue frente al inicio",
		hacia_parcela.dot(-jugador.global_basis.z) > 0.0
	)
	_comprobar("la parcela contiene 36 residuos", residuos.size() == 36)
	if residuos.is_empty():
		_terminar()
		return

	var datos: Dictionary = VerificadorParcela.revisar_datos(residuos, NOMBRES_ESPERADOS)
	_comprobar("hay 12 residuos de metal", datos["metal"])
	_comprobar("hay 12 residuos de vidrio", datos["vidrio"])
	_comprobar("hay 12 residuos de plastico", datos["plastico"])
	_comprobar("estan los nueve nombres de residuos", datos["nombres"])
	_comprobar("cada tipo enlaza una escena distinta", datos["escenas"])
	_comprobar("ningun residuo usa cuerpo rigido ni colision propia", datos["sin_fisica"])
	_comprobar("la conserva se ve gris clara", VerificadorParcela.conserva_es_clara(residuos))

	var distribucion: Dictionary = VerificadorParcela.revisar_distribucion(
		residuos, parcela, planeta
	)
	_comprobar("los residuos no se solapan", distribucion["separados"])
	_comprobar("todos los residuos se apoyan en el suelo", distribucion["apoyados"])
	_comprobar("todos quedan dentro de la parcela de 16 por 16 m", distribucion["limites"])
	_comprobar("ninguno queda a menos de 2 m del inicio", distribucion["lejos"])
	_comprobar("la distribucion incluye giros verticales variados", distribucion["giros"])
	_comprobar(
		"las mallas se apoyan sobre la superficie visible",
		VerificadorParcela.revisar_apoyo_visual(planeta, residuos)
	)
	_comprobar(
		"los nueve residuos miden la escala real por 1.5",
		VerificadorParcela.revisar_dimensiones(residuos, root)
	)
	_comprobar(
		"las copias comparten mallas y materiales",
		VerificadorParcela.revisar_recursos_compartidos(residuos)
	)
	await _probar_misma_semilla()
	await _probar_recoger_y_soltar_tipos(escena, residuos)
	_terminar()


func _probar_misma_semilla() -> void:
	var parcela_cargada: PackedScene = load("res://escenas/parcela_residuos.tscn") as PackedScene
	_comprobar("la parcela tiene una escena reutilizable", parcela_cargada != null)
	if parcela_cargada == null:
		return
	var parcela_a: Node3D = parcela_cargada.instantiate() as Node3D
	var parcela_b: Node3D = parcela_cargada.instantiate() as Node3D
	root.add_child(parcela_a)
	root.add_child(parcela_b)
	await _esperar(2)
	var residuos_a: Array[Node] = parcela_a.get_node("Residuos").get_children()
	var residuos_b: Array[Node] = parcela_b.get_node("Residuos").get_children()
	var iguales: bool = residuos_a.size() == 36 and residuos_b.size() == 36
	for indice: int in mini(residuos_a.size(), residuos_b.size()):
		var objeto_a: Node3D = residuos_a[indice] as Node3D
		var objeto_b: Node3D = residuos_b[indice] as Node3D
		iguales = iguales and objeto_a.transform.is_equal_approx(objeto_b.transform)
	_comprobar("la misma semilla produce la misma distribucion", iguales)
	parcela_a.queue_free()
	parcela_b.queue_free()
	await _esperar(1)


func _probar_recoger_y_soltar_tipos(escena: Node, residuos: Array[Node]) -> void:
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var radio: float = planeta.get("radio") as float
	var pinza: Node3D = jugador.get_node("Cuerpo/Pinza") as Node3D
	var punto_sujecion: Node3D = pinza.get_node("PuntoSujecion") as Node3D
	var por_nombre: Dictionary = {}
	for nodo: Node in residuos:
		var datos: Resource = nodo.get("datos") as Resource
		if datos != null:
			por_nombre[datos.get("nombre") as String] = nodo
		_colocar_para_pinza(nodo as Node3D, jugador, radio, 20.0)

	var recoge_todos: bool = true
	var suelta_todos: bool = true
	var tumbados_conservan_postura: bool = true
	for nombre: String in NOMBRES_ESPERADOS:
		var objeto: Node3D = por_nombre.get(nombre) as Node3D
		if objeto == null:
			recoge_todos = false
			suelta_todos = false
			continue
		var datos: Resource = objeto.get("datos") as Resource
		var altura: float = datos.get("altura_apoyo") as float
		_colocar_para_pinza(objeto, jugador, radio, 1.2)
		var arriba_antes: Vector3 = objeto.global_position.normalized()
		var eje_largo_antes: Vector3 = objeto.global_basis.y.normalized()
		pinza.call("interactuar")
		recoge_todos = recoge_todos and objeto.get_parent() == punto_sujecion
		if nombre in NOMBRES_TUMBADOS:
			tumbados_conservan_postura = tumbados_conservan_postura and absf(
				objeto.global_basis.y.normalized().dot(arriba_antes)
			) < 0.2
		pinza.call("interactuar")
		suelta_todos = suelta_todos and objeto.get_parent() != punto_sujecion
		suelta_todos = suelta_todos and absf(
			objeto.global_position.length() - (radio + altura)
		) < 0.01
		if nombre in NOMBRES_TUMBADOS:
			var arriba_despues: Vector3 = objeto.global_position.normalized()
			var eje_largo_despues: Vector3 = objeto.global_basis.y.normalized()
			tumbados_conservan_postura = tumbados_conservan_postura and absf(
				eje_largo_despues.dot(arriba_despues)
			) < 0.2
			tumbados_conservan_postura = tumbados_conservan_postura and (
				eje_largo_antes.dot(eje_largo_despues)
			) > 0.95
		_colocar_para_pinza(objeto, jugador, radio, 20.0)

	_comprobar("la pinza recoge los nueve tipos", recoge_todos)
	_comprobar("la pinza suelta los nueve tipos apoyados", suelta_todos)
	_comprobar("los residuos tumbados conservan postura y giro", tumbados_conservan_postura)


func _colocar_para_pinza(
	objeto: Node3D,
	jugador: Node3D,
	radio: float,
	distancia: float
) -> void:
	var vertical_anterior: Vector3 = objeto.global_position.normalized()
	var superficie: Vector3 = Geometria.desplazar_sobre_superficie(
		jugador.global_position, -jugador.global_basis.z * distancia, Vector3.ZERO, radio
	)
	var vertical_nueva: Vector3 = superficie.normalized()
	objeto.global_basis = Geometria.transportar_marco(
		objeto.global_basis, vertical_anterior, vertical_nueva
	)
	objeto.global_position = superficie + vertical_nueva * (objeto.get("altura_apoyo") as float)


func _esperar(cuadros: int) -> void:
	for i: int in cuadros:
		await physics_frame


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto:
		_fallos += 1


func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)
