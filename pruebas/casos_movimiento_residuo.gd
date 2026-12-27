class_name CasosMovimientoResiduo
extends RefCounted

const Verif = preload("res://pruebas/verificador_objetos_ruedan.gd")

var _arbol: SceneTree
var _planeta: Node3D
var _mundo: Node3D
var _gestor: Node3D
var _resultados: Array[Dictionary] = []


func _init(arbol: SceneTree, planeta: Node3D, mundo: Node3D, gestor: Node3D) -> void:
	_arbol = arbol
	_planeta = planeta
	_mundo = mundo
	_gestor = gestor


func probar() -> Array[Dictionary]:
	_probar_datos_por_forma()
	await _probar_llano()
	await _probar_pendiente()
	await _probar_pendiente_fuerte_todos()
	await _probar_cara_inferior()
	return _resultados


func _probar_datos_por_forma() -> void:
	var altos := ["Botella de vidrio", "Frasco de vidrio", "Conserva abierta"]
	var formas_ok: bool = true
	var campos_ok: bool = true
	for tipo: int in 9:
		var datos: Resource = _mundo.call("datos_tipo", tipo) as Resource
		var facilidad: float = datos.get("facilidad_rodar") as float
		var rueda_mas: bool = (datos.get("nombre") as String) in altos
		formas_ok = formas_ok and (facilidad > 0.5 if rueda_mas else facilidad <= 0.3)
		campos_ok = campos_ok and datos.get("rebote") as float >= 0.0 and datos.get("rebote") as float <= 1.0 and datos.get("radio_rodadura") as float > 0.0
	_agregar("las formas redondas ruedan mas y las aplastadas, fragmentos y bidon casi nada", formas_ok)
	_agregar("los nueve recursos definen rebote y radio de rodadura validos", campos_ok)


func _probar_llano() -> void:
	var id: int = Verif.buscar_id(_mundo, 3)
	var inicio: Vector3 = Verif.iniciar(_mundo, _gestor, _planeta, id, Vector3.UP, Vector3.RIGHT)
	await Verif.esperar_cuadros(_arbol, 1)
	var nodo: Node3D = Verif.nodo_movimiento(_gestor, id)
	var unico_visible: bool = nodo != null and _gestor.get_child_count() == 1 and not nodo.find_children("*", "MeshInstance3D", true, false).is_empty()
	var cuadros: int = await Verif.esperar_detener(_arbol, _gestor, id)
	var registro: RefCounted = (_mundo.call("obtener_registros") as Array)[id] as RefCounted
	var distancia: float = inicio.distance_to(registro.get("posicion") as Vector3)
	_agregar("mientras se mueve hay un unico nodo temporal visible", unico_visible and _gestor.get_child_count() == 0)
	_agregar("en llano recorre menos de 1 m y se detiene antes de 4 s", cuadros > 0 and cuadros <= 240 and distancia < 1.0)


func _probar_pendiente() -> void:
	var direccion: Vector3 = Verif.buscar_pendiente(_planeta)
	var normal: Vector3 = _planeta.call("normal_en_direccion", direccion) as Vector3
	var pendiente: float = rad_to_deg(acos(clampf(normal.dot(direccion), -1.0, 1.0)))
	var gravedad := -direccion
	var bajada: Vector3 = (gravedad - normal * gravedad.dot(normal)).normalized()
	var id: int = Verif.buscar_id(_mundo, 3)
	var inicio: Vector3 = Verif.iniciar(_mundo, _gestor, _planeta, id, direccion, bajada)
	var velocidades: Array[float] = []
	var cuadros: int = -1
	for cuadro: int in 245:
		await _arbol.physics_frame
		var nodo: Node3D = Verif.nodo_movimiento(_gestor, id)
		if nodo == null:
			cuadros = cuadro + 1
			break
		velocidades.append((nodo.get("velocidad") as Vector3).length())
	var registro: RefCounted = (_mundo.call("obtener_registros") as Array)[id] as RefCounted
	var distancia: float = inicio.distance_to(registro.get("posicion") as Vector3)
	var freno_suave: bool = velocidades.size() > 20 and velocidades[-1] < 0.16 and velocidades[-1] < velocidades[-20]
	_agregar("la pendiente usada esta cerca de 25 grados", pendiente >= 20.0 and pendiente <= 30.0)
	_agregar("una botella rueda de 2 a 12 m y frena suavemente antes de 4 s", distancia >= 2.0 and distancia <= 12.0 and cuadros > 0 and cuadros <= 240 and freno_suave)


func _probar_pendiente_fuerte_todos() -> void:
	var cfg: Resource = _gestor.get("configuracion") as Resource
	var limite_vel: float = cfg.get("velocidad_maxima_rodar") as float if cfg != null else 0.0
	var direccion: Vector3 = Verif.buscar_pendiente_fuerte(_planeta, 28.0, 38.0)
	var pendiente: float = Verif.pendiente_grados(_planeta, direccion)
	var normal: Vector3 = _planeta.call("normal_en_direccion", direccion) as Vector3
	var bajada: Vector3 = (-direccion - normal * (-direccion).dot(normal)).normalized()
	var altos := ["Botella de vidrio", "Frasco de vidrio", "Conserva abierta"]
	var distancias_ok: bool = limite_vel > 0.0
	var parada_suave_ok: bool = true
	var tope_vel_ok: bool = true
	var min_redondo: float = INF
	var max_plano: float = 0.0
	for tipo: int in 9:
		var datos: Resource = _mundo.call("datos_tipo", tipo) as Resource
		var res: Dictionary = await _simular_rodadura(tipo, direccion, bajada, 0.0)
		var dist: float = res["distancia"] as float
		distancias_ok = distancias_ok and dist <= 12.0 and (res["cuadros"] as int) > 0 and (res["cuadros"] as int) <= 240
		tope_vel_ok = tope_vel_ok and (res["vel_rodando_max"] as float) <= limite_vel + 0.05
		parada_suave_ok = parada_suave_ok and (res["parada_suave"] as bool)
		if (datos.get("nombre") as String) in altos:
			min_redondo = minf(min_redondo, dist)
		else:
			max_plano = maxf(max_plano, dist)
	var caida_botella: Dictionary = await _simular_rodadura(3, direccion, bajada, 0.9)
	distancias_ok = distancias_ok and (caida_botella["distancia"] as float) <= 12.0 and (caida_botella["cuadros"] as int) > 0 and (caida_botella["cuadros"] as int) <= 240
	tope_vel_ok = tope_vel_ok and (caida_botella["vel_rodando_max"] as float) <= limite_vel + 0.05
	parada_suave_ok = parada_suave_ok and (caida_botella["parada_suave"] as bool)
	var diferencias_ok: bool = min_redondo >= 3.0 and max_plano < 2.0 and min_redondo > max_plano * 3.0
	_agregar("la pendiente fuerte usada esta entre 28 y 38 grados", pendiente >= 28.0 and pendiente <= 38.0)
	_agregar("en pendiente de 28 a 38 grados los 9 tipos recorren <= 12 m en <= 4 s y respetan el tope de velocidad", distancias_ok and tope_vel_ok)
	_agregar("en pendiente fuerte se conservan diferencias entre formas y paran sin saltos de velocidad", diferencias_ok and parada_suave_ok)


func _simular_rodadura(tipo: int, direccion: Vector3, impulso: Vector3, altura_extra: float) -> Dictionary:
	var id: int = Verif.buscar_id(_mundo, tipo)
	var inicio: Vector3 = Verif.iniciar(_mundo, _gestor, _planeta, id, direccion, impulso, altura_extra)
	var nodo0: Node3D = Verif.nodo_movimiento(_gestor, id)
	var pos_prev: Vector3 = nodo0.get("posicion") as Vector3 if nodo0 != null else inicio
	var pos_ultimo: Vector3 = pos_prev
	var vels_rodando: Array[float] = []
	var vels_reales: Array[float] = []
	var vel_rodando_max: float = 0.0
	var cuadros: int = -1
	for cuadro: int in 245:
		await _arbol.physics_frame
		var nodo: Node3D = Verif.nodo_movimiento(_gestor, id)
		if nodo == null:
			cuadros = cuadro + 1
			break
		var pos: Vector3 = nodo.get("posicion") as Vector3
		var vel: float = (nodo.get("velocidad") as Vector3).length()
		var vel_real: float = pos.distance_to(pos_prev) * 60.0
		if not (nodo.get("_en_aire") as bool):
			vels_rodando.append(vel)
			vels_reales.append(vel_real)
			vel_rodando_max = maxf(vel_rodando_max, vel)
		pos_prev = pos
		pos_ultimo = pos
	var registro: RefCounted = (_mundo.call("obtener_registros") as Array)[id] as RefCounted
	var pos_fin: Vector3 = registro.get("posicion") as Vector3
	var salto_parada: float = 0.0
	var desde: int = maxi(1, vels_rodando.size() - 20)
	for i: int in range(desde, vels_rodando.size()):
		salto_parada = maxf(salto_parada, absf(vels_rodando[i] - vels_rodando[i - 1]))
	var parada_suave: bool = (
		vels_rodando.size() > 20
		and vels_rodando[-1] < 0.12
		and vels_reales[-1] < 0.16
		and vels_rodando[-1] < vels_rodando[-20]
		and salto_parada < 0.12
		and pos_ultimo.distance_to(pos_fin) < 0.05
	)
	return {
		"distancia": inicio.distance_to(pos_fin),
		"cuadros": cuadros,
		"vel_rodando_max": vel_rodando_max,
		"parada_suave": parada_suave,
	}


func _probar_cara_inferior() -> void:
	var id: int = Verif.buscar_id(_mundo)
	var normal: Vector3 = _planeta.call("normal_en_direccion", Vector3.DOWN) as Vector3
	Verif.iniciar(_mundo, _gestor, _planeta, id, Vector3.DOWN, Vector3.RIGHT, 0.6)
	var cuadros: int = await Verif.esperar_detener(_arbol, _gestor, id)
	var posicion: Vector3 = ((_mundo.call("obtener_registros") as Array)[id] as RefCounted).get("posicion") as Vector3
	_agregar("funciona en la cara inferior y cae hacia el centro", cuadros > 0 and posicion.normalized().dot(Vector3.DOWN) > 0.99 and normal.dot(Vector3.DOWN) > 0.9 and Verif.apoyado_y_alineado(_mundo, _planeta, id))


func _agregar(nombre: String, correcto: bool) -> void:
	_resultados.append({"nombre": nombre, "correcto": correcto})
