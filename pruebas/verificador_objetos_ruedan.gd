class_name VerificadorObjetosRuedan
extends RefCounted

const Geometria = preload("res://scripts/geometria_planetaria.gd")


static func buscar_id(mundo: Node3D, tipo: int = -1, excluidos: Array[int] = []) -> int:
	for registro: RefCounted in mundo.call("obtener_registros") as Array:
		var id: int = registro.get("id") as int
		var coincide_tipo: bool = tipo < 0 or (registro.get("tipo") as int) == tipo
		if (registro.get("en_suelo") as bool) and coincide_tipo and not excluidos.has(id):
			return id
	return -1


static func iniciar(
	mundo: Node3D, gestor: Node3D, planeta: Node3D, id: int,
	direccion: Vector3, impulso: Vector3, altura_extra: float = 0.0
) -> Vector3:
	var registro: RefCounted = (mundo.call("obtener_registros") as Array)[id] as RefCounted
	var datos: Resource = mundo.call("datos_tipo", registro.get("tipo") as int) as Resource
	var altura: float = datos.get("altura_apoyo") as float
	var normal: Vector3 = planeta.call("normal_en_direccion", direccion) as Vector3
	var suelo: Vector3 = planeta.call("punto_superficie", direccion, altura) as Vector3
	var posicion: Vector3 = suelo + normal * altura_extra
	var orientacion: Basis = Geometria.crear_marco(normal, impulso if not impulso.is_zero_approx() else Vector3.FORWARD)
	mundo.call("retirar", id)
	gestor.call("soltar_en_movimiento", id, posicion, orientacion, impulso)
	return suelo


static func esperar_detener(arbol: SceneTree, gestor: Node3D, id: int, max_cuadros: int = 245) -> int:
	for cuadro: int in max_cuadros:
		await arbol.physics_frame
		if not (gestor.call("esta_en_movimiento", id) as bool):
			return cuadro + 1
	return -1


static func esperar_cuadros(arbol: SceneTree, cantidad: int) -> void:
	for _i: int in cantidad:
		await arbol.physics_frame


static func nodo_movimiento(gestor: Node3D, id: int) -> Node3D:
	for hijo: Node in gestor.get_children():
		if hijo is Node3D and not hijo.is_queued_for_deletion() and (hijo.get("id") as int) == id:
			return hijo as Node3D
	return null


static func apoyado_y_alineado(mundo: Node3D, planeta: Node3D, id: int) -> bool:
	var registro: RefCounted = (mundo.call("obtener_registros") as Array)[id] as RefCounted
	if not (registro.get("en_suelo") as bool):
		return false
	var datos: Resource = mundo.call("datos_tipo", registro.get("tipo") as int) as Resource
	var altura: float = datos.get("altura_apoyo") as float
	var posicion: Vector3 = registro.get("posicion") as Vector3
	var direccion: Vector3 = posicion - planeta.global_position
	var apoyo: Vector3 = planeta.call("punto_superficie", direccion, altura) as Vector3
	var normal: Vector3 = planeta.call("normal_en_direccion", direccion) as Vector3
	var modelo: Node3D = (datos.get("escena") as PackedScene).instantiate() as Node3D
	var postura: Basis = modelo.basis
	modelo.free()
	var marco_apoyo: Basis = ((registro.get("orientacion") as Basis) * postura.inverse()).orthonormalized()
	return posicion.distance_to(apoyo) < 0.05 and marco_apoyo.y.normalized().dot(normal) > 0.95


static func total_basico(mundo: Node3D, gestor: Node3D, mochila: Node = null, pinza: Node3D = null) -> int:
	var total: int = gestor.call("contar_en_movimiento") as int
	for registro: RefCounted in mundo.call("obtener_registros") as Array:
		if registro.get("en_suelo") as bool:
			total += 1
	if mochila != null:
		total += mochila.call("cantidad") as int
	if pinza != null and pinza.call("esta_sujetando") as bool:
		total += 1
	return total


static func buscar_pendiente(planeta: Node3D, objetivo: float = 25.0) -> Vector3:
	var aleatorio := RandomNumberGenerator.new()
	aleatorio.seed = 42
	var mejor := Vector3.ZERO
	var diferencia: float = INF
	for _i: int in 400:
		var y: float = aleatorio.randf_range(-1.0, 1.0)
		var angulo: float = aleatorio.randf_range(-PI, PI)
		var radio: float = sqrt(maxf(0.0, 1.0 - y * y))
		var direccion := Vector3(cos(angulo) * radio, y, sin(angulo) * radio)
		var normal: Vector3 = planeta.call("normal_en_direccion", direccion) as Vector3
		var grados: float = rad_to_deg(acos(clampf(normal.dot(direccion), -1.0, 1.0)))
		if absf(grados - objetivo) < diferencia:
			diferencia = absf(grados - objetivo)
			mejor = direccion
	return mejor


static func buscar_pendiente_fuerte(planeta: Node3D, minimo: float = 28.0, maximo: float = 38.0) -> Vector3:
	var aleatorio := RandomNumberGenerator.new()
	aleatorio.seed = 2026
	var mejor := Vector3.ZERO
	var mejor_media: float = -1.0
	for _i: int in 4000:
		var y: float = aleatorio.randf_range(-1.0, 1.0)
		var angulo: float = aleatorio.randf_range(-PI, PI)
		var radio: float = sqrt(maxf(0.0, 1.0 - y * y))
		var direccion := Vector3(cos(angulo) * radio, y, sin(angulo) * radio)
		var punto: Vector3 = planeta.call("punto_superficie", direccion) as Vector3
		if planeta.call("esta_en_zona_sin_residuos", punto, 14.0) as bool:
			continue
		var normal: Vector3 = planeta.call("normal_en_direccion", direccion) as Vector3
		var grados: float = rad_to_deg(acos(clampf(normal.dot(direccion), -1.0, 1.0)))
		if grados < minimo or grados > maximo:
			continue
		var bajada: Vector3 = (-direccion - normal * (-direccion).dot(normal)).normalized()
		var dir_abajo: Vector3 = (punto + bajada * 10.0 - planeta.global_position).normalized()
		var normal_abajo: Vector3 = planeta.call("normal_en_direccion", dir_abajo) as Vector3
		var grados_abajo: float = rad_to_deg(acos(clampf(normal_abajo.dot(dir_abajo), -1.0, 1.0)))
		var media: float = (grados + grados_abajo) * 0.5
		if media > mejor_media:
			mejor_media = media
			mejor = direccion
	return mejor


static func pendiente_grados(planeta: Node3D, direccion: Vector3) -> float:
	var d: Vector3 = direccion.normalized()
	var normal: Vector3 = planeta.call("normal_en_direccion", d) as Vector3
	return rad_to_deg(acos(clampf(normal.dot(d), -1.0, 1.0)))
