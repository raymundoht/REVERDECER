class_name CasosGestorResiduosSueltos
extends RefCounted

const Acciones = preload("res://scripts/acciones_inventario.gd")
const Geometria = preload("res://scripts/geometria_planetaria.gd")
const Verif = preload("res://pruebas/verificador_objetos_ruedan.gd")

var _arbol: SceneTree
var _planeta: Node3D
var _mundo: Node3D
var _gestor: Node3D
var _jugador: CharacterBody3D
var _resultados: Array[Dictionary] = []


func _init(arbol: SceneTree, planeta: Node3D, mundo: Node3D, gestor: Node3D, jugador: CharacterBody3D) -> void:
	_arbol = arbol; _planeta = planeta; _mundo = mundo; _gestor = gestor; _jugador = jugador


func probar() -> Array[Dictionary]:
	await _probar_inventario_y_total()
	await _probar_recogida_en_movimiento()
	await _probar_limite()
	await _probar_zonas_y_colision()
	await _probar_salida_escena()
	return _resultados


func _probar_inventario_y_total() -> void:
	var mochila: Node = _jugador.get_node("Mochila")
	var pinza: Node3D = _jugador.get_node("Cuerpo/Pinza") as Node3D
	var id: int = Verif.buscar_id(_mundo)
	_mundo.call("retirar", id); mochila.call("agregar", id)
	var solto: bool = Acciones.soltar_objeto(id, _jugador, mochila, _planeta, _mundo)
	await Verif.esperar_cuadros(_arbol, 1)
	var temporal: bool = _gestor.call("esta_en_movimiento", id) as bool
	var total_mov: int = Verif.total_basico(_mundo, _gestor, mochila, pinza)
	var cuadros: int = await Verif.esperar_detener(_arbol, _gestor, id)
	_agregar("Soltar del inventario crea un nodo temporal y conserva los 6000", solto and temporal and total_mov == 6000)
	_agregar("al detenerse vuelve a su sector apoyado, alineado y sin salto", cuadros > 0 and Verif.apoyado_y_alineado(_mundo, _planeta, id) and Verif.total_basico(_mundo, _gestor, mochila, pinza) == 6000)


func _probar_recogida_en_movimiento() -> void:
	var pinza: Node3D = _jugador.get_node("Cuerpo/Pinza") as Node3D
	var mochila: Node = _jugador.get_node("Mochila")
	var punto: Node3D = pinza.get_node("PuntoSujecion") as Node3D
	var id: int = Verif.buscar_id(_mundo)
	var registro: RefCounted = (_mundo.call("obtener_registros") as Array)[id] as RefCounted
	var datos: Resource = _mundo.call("datos_tipo", registro.get("tipo") as int) as Resource
	var direccion: Vector3 = punto.global_position - _planeta.global_position
	var normal: Vector3 = _planeta.call("normal_en_direccion", direccion) as Vector3
	var posicion: Vector3 = _planeta.call("punto_superficie", direccion, datos.get("altura_apoyo") as float) as Vector3
	_mundo.call("retirar", id)
	_gestor.call("soltar_en_movimiento", id, posicion, Geometria.crear_marco(normal, -_jugador.global_basis.z), -_jugador.global_basis.z)
	await Verif.esperar_cuadros(_arbol, 1)
	var recogio: bool = pinza.call("recoger") as bool
	var correcto: bool = recogio and pinza.call("id_sujeto") as int == id and not (_gestor.call("esta_en_movimiento", id) as bool) and _temporales_visibles() == 0
	_agregar("E vuelve a recoger el mismo residuo mientras rueda", correcto and Verif.total_basico(_mundo, _gestor, mochila, pinza) == 6000)
	await Verif.esperar_cuadros(_arbol, 18)
	pinza.call("soltar_ultimo")
	await Verif.esperar_detener(_arbol, _gestor, id)


func _probar_limite() -> void:
	var ids: Array[int] = []
	for indice: int in 13:
		var id: int = Verif.buscar_id(_mundo, -1, ids)
		ids.append(id)
		var angulo: float = float(indice) * 0.01
		Verif.iniciar(_mundo, _gestor, _planeta, id, Vector3(sin(angulo), cos(angulo), 0.0), Vector3.ZERO)
	var primero_asentado: bool = ((_mundo.call("obtener_registros") as Array)[ids[0]] as RefCounted).get("en_suelo") as bool
	_agregar("como maximo hay 12 y el decimotercero asienta al mas antiguo", _gestor.call("contar_en_movimiento") as int == 12 and _temporales_visibles() == 12 and primero_asentado)
	for id: int in ids:
		_gestor.call("asentar", id)


func _probar_zonas_y_colision() -> void:
	var nave: Node3D = _arbol.get_first_node_in_group("nave_base") as Node3D
	var id_nave: int = Verif.buscar_id(_mundo)
	var dir_nave: Vector3 = nave.global_position - _planeta.global_position
	Verif.iniciar(_mundo, _gestor, _planeta, id_nave, dir_nave, Vector3.ZERO)
	await Verif.esperar_detener(_arbol, _gestor, id_nave)
	var pos_nave: Vector3 = ((_mundo.call("obtener_registros") as Array)[id_nave] as RefCounted).get("posicion") as Vector3
	var fuera_nave: bool = not (nave.call("esta_en_huella", pos_nave, 0.0) as bool)
	var id_zona: int = Verif.buscar_id(_mundo)
	var zona: Resource = (_planeta.call("zonas_llanas") as Array)[2] as Resource
	Verif.iniciar(_mundo, _gestor, _planeta, id_zona, zona.get("direccion") as Vector3, Vector3.ZERO)
	await Verif.esperar_detener(_arbol, _gestor, id_zona)
	var pos_zona: Vector3 = ((_mundo.call("obtener_registros") as Array)[id_zona] as RefCounted).get("posicion") as Vector3
	var fuera_zona: bool = not (_planeta.call("esta_en_zona_sin_residuos", pos_zona, 0.0) as bool)
	var colision_ok: bool = await _probar_colision_capa_uno()
	_agregar("se detiene fuera de la nave y de las zonas sin residuos", fuera_nave and fuera_zona)
	_agregar("no atraviesa obstaculos de la capa 1", colision_ok)


func _probar_colision_capa_uno() -> bool:
	var id: int = Verif.buscar_id(_mundo, 3)
	var datos: Resource = _mundo.call("datos_tipo", 3) as Resource
	var inicio: Vector3 = _planeta.call("punto_superficie", Vector3.UP, datos.get("altura_apoyo") as float) as Vector3
	var cuerpo := StaticBody3D.new(); cuerpo.collision_layer = 1; cuerpo.collision_mask = 0
	var forma := CollisionShape3D.new(); var caja := BoxShape3D.new(); caja.size = Vector3(0.12, 0.7, 0.7); forma.shape = caja
	cuerpo.add_child(forma); _mundo.add_child(cuerpo); cuerpo.global_position = inicio + Vector3.RIGHT * 0.35
	await Verif.esperar_cuadros(_arbol, 2)
	Verif.iniciar(_mundo, _gestor, _planeta, id, Vector3.UP, Vector3.RIGHT)
	await Verif.esperar_detener(_arbol, _gestor, id)
	var fin: Vector3 = ((_mundo.call("obtener_registros") as Array)[id] as RefCounted).get("posicion") as Vector3
	cuerpo.queue_free()
	return (fin - inicio).dot(Vector3.RIGHT) < 0.30


func _probar_salida_escena() -> void:
	var id: int = Verif.buscar_id(_mundo)
	Verif.iniciar(_mundo, _gestor, _planeta, id, Vector3.UP, Vector3.RIGHT)
	_mundo.remove_child(_gestor)
	var asentado: bool = ((_mundo.call("obtener_registros") as Array)[id] as RefCounted).get("en_suelo") as bool
	_agregar("al salir de la escena asienta todos donde estan", asentado)
	_gestor.free()


func _agregar(nombre: String, correcto: bool) -> void:
	_resultados.append({"nombre": nombre, "correcto": correcto})


func _temporales_visibles() -> int:
	var cantidad: int = 0
	for hijo: Node in _gestor.get_children():
		if hijo is Node3D and (hijo as Node3D).visible:
			cantidad += 1
	return cantidad
