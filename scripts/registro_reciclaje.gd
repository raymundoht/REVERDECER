class_name RegistroReciclaje
extends Node
## Registra residuos vendidos y guardados de forma permanente para limpieza.

signal venta_registrada(cantidad: int, por_material: Dictionary, creditos: int)
signal guardado_registrado(cantidad: int, por_material: Dictionary)

const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")

var _ids_vendidos: Dictionary = {}
var _ids_guardados: Dictionary = {}
var _por_material: Dictionary = {
	TipoDatosResiduo.TipoMaterial.METAL: 0,
	TipoDatosResiduo.TipoMaterial.VIDRIO: 0,
	TipoDatosResiduo.TipoMaterial.PLASTICO: 0,
}
var _guardados_por_material: Dictionary = {
	TipoDatosResiduo.TipoMaterial.METAL: 0,
	TipoDatosResiduo.TipoMaterial.VIDRIO: 0,
	TipoDatosResiduo.TipoMaterial.PLASTICO: 0,
}


func _ready() -> void:
	add_to_group("registro_reciclaje")


func total_vendidos() -> int:
	return _ids_vendidos.size()


func total_guardados() -> int:
	return _ids_guardados.size()


func total_retirados() -> int:
	return _ids_vendidos.size() + _ids_guardados.size()


func esta_vendido(id: int) -> bool:
	return _ids_vendidos.has(id)


func esta_guardado(id: int) -> bool:
	return _ids_guardados.has(id)


func esta_retirado(id: int) -> bool:
	return _ids_vendidos.has(id) or _ids_guardados.has(id)


func vendidos_por_material() -> Dictionary:
	return _por_material.duplicate()


func guardados_por_material() -> Dictionary:
	return _guardados_por_material.duplicate()


func cantidad_material(material: int) -> int:
	return _por_material.get(material, 0) as int


func obtener_ids_vendidos() -> Array[int]:
	return _claves_como_ids(_ids_vendidos)


func obtener_ids_guardados() -> Array[int]:
	return _claves_como_ids(_ids_guardados)


func obtener_ids_retirados() -> Array[int]:
	var lista: Array[int] = _claves_como_ids(_ids_vendidos)
	lista.append_array(_claves_como_ids(_ids_guardados))
	return lista


func porcentaje_limpieza(total_planeta: int) -> float:
	if total_planeta <= 0:
		return 0.0
	return clampf(float(total_retirados()) / float(total_planeta) * 100.0, 0.0, 100.0)


func registrar_vendidos(
	ids: Array[int],
	registros: Array,
	creditos: int = 0
) -> Dictionary:
	var res: Dictionary = _registrar_en(_ids_vendidos, _por_material, ids, registros)
	if (res["nuevos"] as int) > 0:
		venta_registrada.emit(res["nuevos"] as int, (res["lote"] as Dictionary).duplicate(), creditos)
	return res["lote"] as Dictionary


func registrar_guardados(ids: Array[int], registros: Array) -> Dictionary:
	var res: Dictionary = _registrar_en(_ids_guardados, _guardados_por_material, ids, registros)
	if (res["nuevos"] as int) > 0:
		guardado_registrado.emit(res["nuevos"] as int, (res["lote"] as Dictionary).duplicate())
	return res["lote"] as Dictionary


func _registrar_en(
	destino_ids: Dictionary,
	destino_material: Dictionary,
	ids: Array[int],
	registros: Array
) -> Dictionary:
	var lote: Dictionary = {
		TipoDatosResiduo.TipoMaterial.METAL: 0,
		TipoDatosResiduo.TipoMaterial.VIDRIO: 0,
		TipoDatosResiduo.TipoMaterial.PLASTICO: 0,
	}
	var nuevos: int = 0
	for id: int in ids:
		if id < 0 or id >= registros.size() or esta_retirado(id):
			continue
		var registro: TipoRegistro = registros[id] as TipoRegistro
		if registro == null or registro.en_suelo:
			continue
		destino_ids[id] = true
		nuevos += 1
		var mat: int = registro.material
		destino_material[mat] = (destino_material.get(mat, 0) as int) + 1
		lote[mat] = (lote.get(mat, 0) as int) + 1
	return {"nuevos": nuevos, "lote": lote}


func _claves_como_ids(diccionario: Dictionary) -> Array[int]:
	var lista: Array[int] = []
	for id: Variant in diccionario.keys():
		lista.append(id as int)
	return lista
