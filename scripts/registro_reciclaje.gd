class_name RegistroReciclaje
extends Node
## Registra residuos vendidos de forma permanente para progreso y limpieza.

signal venta_registrada(cantidad: int, por_material: Dictionary, creditos: int)

const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")

var _ids_vendidos: Dictionary = {}
var _por_material: Dictionary = {
	TipoDatosResiduo.TipoMaterial.METAL: 0,
	TipoDatosResiduo.TipoMaterial.VIDRIO: 0,
	TipoDatosResiduo.TipoMaterial.PLASTICO: 0,
}


func _ready() -> void:
	add_to_group("registro_reciclaje")


func total_vendidos() -> int:
	return _ids_vendidos.size()


func esta_vendido(id: int) -> bool:
	return _ids_vendidos.has(id)


func vendidos_por_material() -> Dictionary:
	return _por_material.duplicate()


func cantidad_material(material: int) -> int:
	return _por_material.get(material, 0) as int


func obtener_ids_vendidos() -> Array[int]:
	var lista: Array[int] = []
	for id: Variant in _ids_vendidos.keys():
		lista.append(id as int)
	return lista


func porcentaje_limpieza(total_planeta: int) -> float:
	if total_planeta <= 0:
		return 0.0
	return clampf(float(_ids_vendidos.size()) / float(total_planeta) * 100.0, 0.0, 100.0)


func registrar_vendidos(
	ids: Array[int],
	registros: Array,
	creditos: int = 0
) -> Dictionary:
	var lote: Dictionary = {
		TipoDatosResiduo.TipoMaterial.METAL: 0,
		TipoDatosResiduo.TipoMaterial.VIDRIO: 0,
		TipoDatosResiduo.TipoMaterial.PLASTICO: 0,
	}
	var nuevos: int = 0
	for id: int in ids:
		if id < 0 or id >= registros.size() or _ids_vendidos.has(id):
			continue
		var registro: TipoRegistro = registros[id] as TipoRegistro
		if registro == null or registro.en_suelo:
			continue
		_ids_vendidos[id] = true
		nuevos += 1
		if _por_material.has(registro.material):
			_por_material[registro.material] = (_por_material[registro.material] as int) + 1
			lote[registro.material] = (lote[registro.material] as int) + 1
	if nuevos > 0:
		venta_registrada.emit(nuevos, lote.duplicate(), creditos)
	return lote
