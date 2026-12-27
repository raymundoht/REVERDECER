class_name PuntoVenta
extends Node3D
## Punto de reciclaje reutilizable (nave y tiendas) para vender o guardar materiales.

signal venta_realizada(creditos_recibidos: int, cantidad_vendida: int, por_material: Dictionary)
signal materiales_guardados(cantidad_guardada: int, por_material: Dictionary)

const GeneradorMalla = preload("res://scripts/generador_malla_punto_venta.gd")
const TipoAlmacenNave = preload("res://scripts/almacen_nave.gd")
const TipoCreditos = preload("res://scripts/creditos.gd")
const TipoDatosPrecios = preload("res://scripts/datos_precios_venta.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoMochila = preload("res://scripts/mochila.gd")
const TipoRegistroReciclaje = preload("res://scripts/registro_reciclaje.gd")
const TipoRegistroResiduo = preload("res://scripts/registro_residuo.gd")
const PRECIOS_DEFECTO: TipoDatosPrecios = preload("res://recursos/economia/precios_venta.tres")

@export var precios: TipoDatosPrecios = PRECIOS_DEFECTO
@export_range(1.0, 8.0, 0.1) var radio_interaccion: float = 3.0

@onready var _cuerpo_visual: Node3D = $CuerpoVisual


func _ready() -> void:
	add_to_group("puntos_venta")
	_construir_visual()


func distancia_a(posicion: Vector3) -> float:
	return global_position.distance_to(posicion)


func esta_al_alcance(posicion: Vector3) -> bool:
	return distancia_a(posicion) <= radio_interaccion


func direccion_frente() -> Vector3:
	return -global_basis.z.normalized()


func precio_material(material: int) -> int:
	return precios.precio_material(material) if precios != null else 0


func calcular_valor_mochila(mochila: TipoMochila) -> int:
	if mochila == null or precios == null or mochila.esta_vacia():
		return 0
	return precios.calcular_total(mochila.conteo_por_material())


func calcular_valor_residuo(id: int, residuos_mundo: Node3D = null) -> int:
	var mundo: Node3D = _resolver_grupo(residuos_mundo, "residuos_mundo") as Node3D
	if precios == null or mundo == null or id < 0:
		return 0
	var registros: Array = mundo.call("obtener_registros") as Array
	if id >= registros.size():
		return 0
	var reg: TipoRegistroResiduo = registros[id] as TipoRegistroResiduo
	return precio_material(reg.material) if reg != null else 0


func vender_mochila(mochila: TipoMochila, creditos: TipoCreditos, registro: TipoRegistroReciclaje = null, residuos_mundo: Node3D = null) -> Dictionary:
	var mundo: Node3D = _resolver_grupo(residuos_mundo, "residuos_mundo") as Node3D
	if mochila == null or creditos == null or precios == null or mundo == null or mochila.esta_vacia():
		return _vacio_venta()
	return _procesar_venta(mochila.vaciar(), mundo, creditos, registro)


func vender_objeto(id: int, mochila: TipoMochila, creditos: TipoCreditos, registro: TipoRegistroReciclaje = null, residuos_mundo: Node3D = null) -> Dictionary:
	var mundo: Node3D = _resolver_grupo(residuos_mundo, "residuos_mundo") as Node3D
	if creditos == null or precios == null or not _extraer_si_valido(id, mochila, mundo, registro):
		return _vacio_venta()
	return _procesar_venta([id], mundo, creditos, registro)


func guardar_mochila(mochila: TipoMochila, almacen_nave: TipoAlmacenNave, registro: TipoRegistroReciclaje = null, residuos_mundo: Node3D = null) -> Dictionary:
	var mundo: Node3D = _resolver_grupo(residuos_mundo, "residuos_mundo") as Node3D
	var almacen: TipoAlmacenNave = _resolver_grupo(almacen_nave, "almacen_nave") as TipoAlmacenNave
	if mochila == null or almacen == null or mundo == null or mochila.esta_vacia():
		return _vacio_guardado()
	return _procesar_guardado(mochila.vaciar(), mundo, almacen, registro)


func guardar_objeto(id: int, mochila: TipoMochila, almacen_nave: TipoAlmacenNave, registro: TipoRegistroReciclaje = null, residuos_mundo: Node3D = null) -> Dictionary:
	var mundo: Node3D = _resolver_grupo(residuos_mundo, "residuos_mundo") as Node3D
	var almacen: TipoAlmacenNave = _resolver_grupo(almacen_nave, "almacen_nave") as TipoAlmacenNave
	if almacen == null or not _extraer_si_valido(id, mochila, mundo, registro):
		return _vacio_guardado()
	return _procesar_guardado([id], mundo, almacen, registro)


func _procesar_venta(ids: Array[int], mundo: Node3D, creditos: TipoCreditos, registro: TipoRegistroReciclaje) -> Dictionary:
	var registros: Array = mundo.call("obtener_registros") as Array
	var filtro: Dictionary = _filtrar_ids(ids, registros, registro)
	var validos: Array[int] = filtro["ids"] as Array[int]
	if validos.is_empty():
		return _vacio_venta()
	var por_material: Dictionary = filtro["por_material"] as Dictionary
	var total_creditos: int = precios.calcular_total(por_material)
	if registro != null:
		registro.registrar_vendidos(validos, registros, total_creditos)
	if total_creditos > 0:
		creditos.ingresar(total_creditos)
	venta_realizada.emit(total_creditos, validos.size(), por_material.duplicate())
	return {"vendido": true, "cantidad": validos.size(), "creditos": total_creditos, "por_material": por_material}


func _procesar_guardado(ids: Array[int], mundo: Node3D, almacen: TipoAlmacenNave, registro: TipoRegistroReciclaje) -> Dictionary:
	var registros: Array = mundo.call("obtener_registros") as Array
	var filtro: Dictionary = _filtrar_ids(ids, registros, registro)
	var validos: Array[int] = filtro["ids"] as Array[int]
	if validos.is_empty():
		return _vacio_guardado()
	var por_material: Dictionary = filtro["por_material"] as Dictionary
	if registro != null:
		registro.registrar_guardados(validos, registros)
	almacen.agregar_lote(por_material)
	materiales_guardados.emit(validos.size(), por_material.duplicate())
	return {"guardado": true, "cantidad": validos.size(), "por_material": por_material}


func _extraer_si_valido(id: int, mochila: TipoMochila, mundo: Node3D, registro: TipoRegistroReciclaje) -> bool:
	if mochila == null or mundo == null or not mochila.contiene(id):
		return false
	var registros: Array = mundo.call("obtener_registros") as Array
	if not _es_procesable(id, registros, registro):
		return false
	return mochila.sacar_id(id) >= 0


func _filtrar_ids(ids: Array[int], registros: Array, registro: TipoRegistroReciclaje) -> Dictionary:
	var validos: Array[int] = []
	var por_material: Dictionary = _conteo_vacio()
	for id: int in ids:
		if not _es_procesable(id, registros, registro):
			continue
		var reg: TipoRegistroResiduo = registros[id] as TipoRegistroResiduo
		validos.append(id)
		por_material[reg.material] = (por_material.get(reg.material, 0) as int) + 1
	return {"ids": validos, "por_material": por_material}


func _es_procesable(id: int, registros: Array, registro: TipoRegistroReciclaje) -> bool:
	if id < 0 or id >= registros.size():
		return false
	if registro != null and registro.esta_retirado(id):
		return false
	var reg: TipoRegistroResiduo = registros[id] as TipoRegistroResiduo
	return reg != null and not reg.en_suelo


func _construir_visual() -> void:
	var nodos: Dictionary = {
		"crema": _cuerpo_visual.get_node("CuerpoCrema") as MeshInstance3D,
		"petroleo": _cuerpo_visual.get_node("PlacaPetroleo") as MeshInstance3D,
		"simbolo_cian": _cuerpo_visual.get_node("SimboloCian") as MeshInstance3D,
		"luz_ambar": _cuerpo_visual.get_node("LuzAmbar") as MeshInstance3D,
		"interior": _cuerpo_visual.get_node("InteriorBoca") as MeshInstance3D,
		"tubo_cian": _cuerpo_visual.get_node("TuboCian") as MeshInstance3D,
	}
	var materiales: Dictionary = {}
	for clave: String in nodos.keys():
		materiales[clave] = (nodos[clave] as MeshInstance3D).material_override
	var mallas: Dictionary = GeneradorMalla.construir_mallas(materiales)
	for clave: String in nodos.keys():
		var instancia: MeshInstance3D = nodos[clave] as MeshInstance3D
		instancia.mesh = mallas[clave] as ArrayMesh
		instancia.material_override = null


func _resolver_grupo(nodo: Node, grupo: String) -> Node:
	if nodo != null:
		return nodo
	return get_tree().get_first_node_in_group(grupo) if is_inside_tree() else null


func _conteo_vacio() -> Dictionary:
	return {
		TipoDatosResiduo.TipoMaterial.METAL: 0,
		TipoDatosResiduo.TipoMaterial.VIDRIO: 0,
		TipoDatosResiduo.TipoMaterial.PLASTICO: 0,
	}


func _vacio_venta() -> Dictionary:
	return {"vendido": false, "cantidad": 0, "creditos": 0, "por_material": _conteo_vacio()}


func _vacio_guardado() -> Dictionary:
	return {"guardado": false, "cantidad": 0, "por_material": _conteo_vacio()}
