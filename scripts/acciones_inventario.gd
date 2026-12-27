class_name AccionesInventario
extends RefCounted
## Operaciones de soltado puntual, venta y guardado desde la ventana de inventario.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoInteraccionVenta = preload("res://scripts/interaccion_venta.gd")
const TipoMochila = preload("res://scripts/mochila.gd")
const TipoPuntoVenta = preload("res://scripts/punto_venta.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")


static func soltar_objeto(
	id: int,
	jugador: Node3D,
	mochila: TipoMochila,
	planeta: Node3D,
	residuos_mundo: Node3D
) -> bool:
	if id < 0 or jugador == null or mochila == null or planeta == null or residuos_mundo == null:
		return false
	var indice: int = mochila.indice_de(id)
	if indice < 0:
		return false
	var registros: Array = residuos_mundo.call("obtener_registros") as Array
	if id >= registros.size():
		return false
	var registro: TipoRegistro = registros[id] as TipoRegistro
	if registro == null or registro.en_suelo:
		return false
	var datos: TipoDatosResiduo = residuos_mundo.call("datos_tipo", registro.tipo) as TipoDatosResiduo
	if datos == null:
		return false
	if mochila.sacar_id(id) < 0:
		return false
	var centro: Vector3 = planeta.global_position
	var origen_soltado: Vector3 = _punto_soltado(jugador)
	var dir_destino: Vector3 = Geometria.vertical(origen_soltado, centro)
	var posicion_suelo: Vector3 = planeta.call("punto_superficie", dir_destino, datos.altura_apoyo) as Vector3
	var arriba_destino: Vector3 = planeta.call("normal_en_direccion", dir_destino) as Vector3
	var dir_origen: Vector3 = Geometria.vertical(registro.posicion, centro)
	var normal_origen: Vector3 = planeta.call("normal_en_direccion", dir_origen) as Vector3
	var orientacion: Basis = Geometria.transportar_marco(
		registro.orientacion,
		normal_origen,
		arriba_destino
	).scaled_local(registro.orientacion.get_scale())
	var arbol: SceneTree = residuos_mundo.get_tree() if residuos_mundo != null else null
	var gestor: Node3D = arbol.get_first_node_in_group("gestor_residuos_sueltos") as Node3D if arbol != null else null
	if gestor != null and (gestor.call("soltar_en_movimiento", id, origen_soltado, orientacion, Vector3.ZERO) as bool):
		return true
	if not (residuos_mundo.call("devolver_al_suelo", id, posicion_suelo, orientacion) as bool):
		mochila.insertar_en(indice, id)
		return false
	return true


static func vender_objeto(id: int, interaccion: TipoInteraccionVenta) -> Dictionary:
	if id < 0 or interaccion == null or not interaccion.tiene_punto_activo():
		return {"vendido": false, "cantidad": 0, "creditos": 0, "por_material": {}}
	return interaccion.intentar_vender_objeto(id)


static func guardar_objeto(id: int, interaccion: TipoInteraccionVenta) -> Dictionary:
	if id < 0 or interaccion == null or not interaccion.tiene_punto_activo():
		return {"guardado": false, "cantidad": 0, "por_material": {}}
	return interaccion.intentar_guardar_objeto(id)


static func precio_objeto(
	id: int,
	interaccion: TipoInteraccionVenta,
	residuos_mundo: Node3D
) -> int:
	if interaccion != null:
		return interaccion.precio_residuo(id)
	if residuos_mundo == null or id < 0:
		return 0
	var registros: Array = residuos_mundo.call("obtener_registros") as Array
	if id >= registros.size():
		return 0
	var registro: TipoRegistro = registros[id] as TipoRegistro
	return TipoPuntoVenta.PRECIOS_DEFECTO.precio_material(registro.material) if registro != null else 0


static func _punto_soltado(jugador: Node3D) -> Vector3:
	var punto_sujecion: Node3D = jugador.get_node_or_null("Cuerpo/Pinza/PuntoSujecion") as Node3D
	if punto_sujecion != null:
		return punto_sujecion.global_position
	var cuerpo: Node3D = jugador.get_node_or_null("Cuerpo") as Node3D
	if cuerpo != null:
		return cuerpo.global_position - cuerpo.global_basis.z * 0.9
	return jugador.global_position - jugador.global_basis.z * 0.9


static func resolver_dependencias(anfitrion: Node, jugador: Node3D) -> Dictionary:
	var arbol: SceneTree = anfitrion.get_tree() if anfitrion.is_inside_tree() else null
	return {
		"mochila": jugador.get_node_or_null("Mochila") if jugador != null else null,
		"interaccion": jugador.get_node_or_null("InteraccionVenta") if jugador != null else null,
		"almacen": arbol.get_first_node_in_group("almacen_nave") if arbol != null else null,
		"mundo": arbol.get_first_node_in_group("residuos_mundo") if arbol != null else null,
		"planeta": arbol.get_first_node_in_group("planeta") if arbol != null else null,
	}


static func lista_datos_residuos(residuos_mundo: Node3D, cantidad: int = 9) -> Array:
	var lista: Array = []
	if residuos_mundo == null:
		return lista
	for tipo: int in cantidad:
		lista.append(residuos_mundo.call("datos_tipo", tipo))
	return lista
