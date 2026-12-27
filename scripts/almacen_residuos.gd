class_name AlmacenResiduos
extends RefCounted
## Fuente unica de residuos con indice espacial por sectores.

const Generador = preload("res://scripts/generador_residuos_mundo.gd")
const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")
const MARGEN_SOLTADO: float = 0.35

var registros: Array[TipoRegistro] = []
var datos_tipos: Array[Resource] = []
var centro := Vector3.ZERO
var radio_planeta: float = 0.0
var tamano_sector: float = 40.0
var _sectores: Dictionary = {}
var _nave_base: Node3D = null
var _planeta: Node3D = null


func configurar(
	nuevos_datos: Array[Resource],
	nuevo_centro: Vector3,
	nuevo_radio: float,
	cantidad: int,
	semilla: int,
	nuevo_tamano_sector: float,
	nueva_nave: Node3D = null,
	nuevo_planeta: Node3D = null
) -> void:
	datos_tipos = nuevos_datos
	centro = nuevo_centro
	radio_planeta = nuevo_radio
	tamano_sector = nuevo_tamano_sector
	_nave_base = nueva_nave
	_planeta = nuevo_planeta
	registros = Generador.generar(
		datos_tipos, centro, radio_planeta, cantidad, semilla, _nave_base, _planeta
	)
	_reindexar()


func todos_en_radio(posicion: Vector3, radio: float) -> Array[TipoRegistro]:
	var resultado: Array[TipoRegistro] = []
	var radio_cuadrado: float = radio * radio
	for clave: Vector3i in _claves_cubo(posicion, radio):
		if not _sectores.has(clave):
			continue
		for id: int in _sectores[clave]:
			var registro: TipoRegistro = registros[id]
			if registro.en_suelo and registro.posicion.distance_squared_to(
				posicion
			) <= radio_cuadrado:
				resultado.append(registro)
	return resultado


func mas_cercano(posicion: Vector3, radio: float) -> TipoRegistro:
	var mejor: TipoRegistro = null
	var distancia_mejor: float = radio * radio
	for registro: TipoRegistro in todos_en_radio(posicion, radio):
		var distancia: float = registro.posicion.distance_squared_to(posicion)
		if distancia <= distancia_mejor:
			distancia_mejor = distancia
			mejor = registro
	return mejor


func retirar(id: int) -> bool:
	if id < 0 or id >= registros.size() or not registros[id].en_suelo:
		return false
	registros[id].en_suelo = false
	return true


func devolver_al_suelo(id: int, posicion: Vector3, orientacion: Basis) -> bool:
	if id < 0 or id >= registros.size():
		return false
	var pos_final: Vector3 = posicion
	var ori_final: Basis = orientacion
	if _nave_base != null and (_nave_base.call("esta_en_huella", posicion, MARGEN_SOLTADO) as bool):
		pos_final = _nave_base.call("expulsar_de_huella", posicion, MARGEN_SOLTADO) as Vector3
		var escala: Vector3 = orientacion.get_scale()
		ori_final = Geometria.transportar_marco(
			orientacion, _normal_suelo(posicion), _normal_suelo(pos_final)
		).scaled_local(escala)
	var registro: TipoRegistro = registros[id]
	_quitar_de_sector(registro.sector, id)
	registro.posicion = pos_final
	registro.orientacion = ori_final
	registro.en_suelo = true
	registro.sector = _clave_sector(pos_final)
	_agregar_a_sector(registro.sector, id)
	return true


func claves_en_radio(posicion: Vector3, radio: float) -> Array[Vector3i]:
	var resultado: Array[Vector3i] = []
	for clave: Vector3i in _claves_cubo(posicion, radio):
		if _sectores.has(clave):
			resultado.append(clave)
	return resultado


func registros_sector(clave: Vector3i) -> Array[TipoRegistro]:
	var resultado: Array[TipoRegistro] = []
	if not _sectores.has(clave):
		return resultado
	for id: int in _sectores[clave]:
		if registros[id].en_suelo:
			resultado.append(registros[id])
	return resultado


func _normal_suelo(posicion: Vector3) -> Vector3:
	if _planeta != null and _planeta.has_method("normal_en_direccion"):
		return _planeta.call("normal_en_direccion", posicion - centro) as Vector3
	return Geometria.vertical(posicion, centro)


func _reindexar() -> void:
	_sectores.clear()
	for registro: TipoRegistro in registros:
		registro.sector = _clave_sector(registro.posicion)
		_agregar_a_sector(registro.sector, registro.id)


func _clave_sector(posicion: Vector3) -> Vector3i:
	return Vector3i(
		floori((posicion.x - centro.x) / tamano_sector),
		floori((posicion.y - centro.y) / tamano_sector),
		floori((posicion.z - centro.z) / tamano_sector)
	)


func _claves_cubo(posicion: Vector3, radio: float) -> Array[Vector3i]:
	var minima: Vector3i = _clave_sector(posicion - Vector3.ONE * radio)
	var maxima: Vector3i = _clave_sector(posicion + Vector3.ONE * radio)
	var resultado: Array[Vector3i] = []
	for x: int in range(minima.x, maxima.x + 1):
		for y: int in range(minima.y, maxima.y + 1):
			for z: int in range(minima.z, maxima.z + 1):
				resultado.append(Vector3i(x, y, z))
	return resultado


func _agregar_a_sector(clave: Vector3i, id: int) -> void:
	var indices: Array = _sectores.get(clave, [])
	indices.append(id)
	_sectores[clave] = indices


func _quitar_de_sector(clave: Vector3i, id: int) -> void:
	if not _sectores.has(clave):
		return
	var indices: Array = _sectores[clave] as Array
	indices.erase(id)
	if indices.is_empty():
		_sectores.erase(clave)
