class_name Mochila
extends Node
## Inventario del jugador que guarda identificadores de residuos del almacen.

signal cambiada
signal llena

const TipoDatosMochila = preload("res://scripts/datos_mochila.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")
const DATOS_INICIALES: TipoDatosMochila = preload(
	"res://recursos/mochila/mochila_inicial.tres"
)

@export var datos: TipoDatosMochila = DATOS_INICIALES:
	set(valor):
		datos = valor
		if is_node_ready():
			cambiada.emit()

var _ids: Array[int] = []
var _residuos_mundo: Node3D = null


func _ready() -> void:
	_buscar_mundo()


func cantidad() -> int:
	return _ids.size()


func capacidad() -> int:
	return maxi(0, datos.capacidad) if datos != null else 0


func espacio_libre() -> int:
	return maxi(0, capacidad() - _ids.size())


func esta_llena() -> bool:
	return _ids.size() >= capacidad()


func esta_vacia() -> bool:
	return _ids.is_empty()


func contiene(id: int) -> bool:
	return _ids.has(id)


func obtener_ids() -> Array[int]:
	return _ids.duplicate()


func id_en(indice: int) -> int:
	if indice < 0 or indice >= _ids.size():
		return -1
	return _ids[indice]


func indice_de(id: int) -> int:
	return _ids.find(id)


func conteo_por_material() -> Dictionary:
	var conteo: Dictionary = {
		TipoDatosResiduo.TipoMaterial.METAL: 0,
		TipoDatosResiduo.TipoMaterial.VIDRIO: 0,
		TipoDatosResiduo.TipoMaterial.PLASTICO: 0,
	}
	if _ids.is_empty():
		return conteo
	_buscar_mundo()
	if _residuos_mundo == null:
		return conteo
	var registros: Array = _residuos_mundo.call("obtener_registros") as Array
	for id: int in _ids:
		if id < 0 or id >= registros.size():
			continue
		var registro: TipoRegistro = registros[id] as TipoRegistro
		if registro != null and conteo.has(registro.material):
			conteo[registro.material] = (conteo[registro.material] as int) + 1
	return conteo


func cantidad_material(material: int) -> int:
	var conteo: Dictionary = conteo_por_material()
	return conteo.get(material, 0) as int


func agregar(id: int) -> bool:
	if id < 0 or _ids.has(id):
		return false
	if esta_llena():
		llena.emit()
		return false
	_ids.append(id)
	cambiada.emit()
	if esta_llena():
		llena.emit()
	return true


func sacar_ultimo() -> int:
	if _ids.is_empty():
		return -1
	var id: int = _ids.pop_back() as int
	cambiada.emit()
	return id


func sacar_id(id: int) -> int:
	var indice: int = _ids.find(id)
	if indice < 0:
		return -1
	_ids.remove_at(indice)
	cambiada.emit()
	return id


func sacar_en(indice: int) -> int:
	if indice < 0 or indice >= _ids.size():
		return -1
	var id: int = _ids[indice]
	_ids.remove_at(indice)
	cambiada.emit()
	return id


func insertar_en(indice: int, id: int) -> bool:
	if id < 0 or _ids.has(id) or esta_llena():
		return false
	var pos: int = clampi(indice, 0, _ids.size())
	_ids.insert(pos, id)
	cambiada.emit()
	if esta_llena():
		llena.emit()
	return true


func vaciar() -> Array[int]:
	if _ids.is_empty():
		return []
	var retirados: Array[int] = _ids.duplicate()
	_ids.clear()
	cambiada.emit()
	return retirados


func notificar_llena() -> void:
	if esta_llena():
		llena.emit()


func _buscar_mundo() -> void:
	if _residuos_mundo == null and is_inside_tree():
		_residuos_mundo = get_tree().get_first_node_in_group("residuos_mundo") as Node3D
