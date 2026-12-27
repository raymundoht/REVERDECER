class_name ConsultaFormaciones
extends RefCounted
## Indice espacial y consultas de contencion y expulsion respecto a formaciones.

const TipoRegistro = preload("res://scripts/registro_formacion.gd")
const Geometria = preload("res://scripts/geometria_planetaria.gd")

var _centro := Vector3.ZERO
var _radio_planeta: float = 358.0
var _tamano_celda: float = 48.0
var _registros: Array[TipoRegistro] = []
var _celdas: Dictionary = {}
var _radio_max_pieza: float = 18.0


func configurar(registros: Array[TipoRegistro], centro: Vector3, radio_planeta: float, tamano_celda: float = 48.0) -> void:
	_registros = registros
	_centro = centro
	_radio_planeta = radio_planeta
	_tamano_celda = maxf(tamano_celda, 16.0)
	_celdas.clear()
	_radio_max_pieza = 4.0
	for reg: TipoRegistro in _registros:
		_radio_max_pieza = maxf(_radio_max_pieza, reg.radio_envolvente)
		var c: Vector3i = _clave(reg.posicion)
		var lista: Array = _celdas.get(c, [])
		lista.append(reg.id)
		_celdas[c] = lista


func cercanas_a(posicion: Vector3, radio: float) -> Array[TipoRegistro]:
	var resultado: Array[TipoRegistro] = []
	var alcance: float = radio + _radio_max_pieza
	var c_min: Vector3i = _clave(posicion - Vector3.ONE * alcance)
	var c_max: Vector3i = _clave(posicion + Vector3.ONE * alcance)
	for x: int in range(c_min.x, c_max.x + 1):
		for y: int in range(c_min.y, c_max.y + 1):
			for z: int in range(c_min.z, c_max.z + 1):
				var clave := Vector3i(x, y, z)
				if not _celdas.has(clave):
					continue
				for id: int in _celdas[clave] as Array:
					var reg: TipoRegistro = _registros[id]
					var lim: float = radio + reg.radio_envolvente
					if reg.posicion.distance_squared_to(posicion) <= lim * lim:
						resultado.append(reg)
	return resultado


func esta_en_formacion(punto: Vector3, margen: float = 0.0) -> bool:
	var dir: Vector3 = Geometria.vertical(punto, _centro)
	var punto_ref: Vector3 = _centro + dir * _radio_planeta
	for reg: TipoRegistro in cercanas_a(punto_ref, 36.0 + margen):
		if _contiene_registro(reg, dir, margen):
			return true
	return false


func expulsar(punto: Vector3, margen: float = 0.5) -> Vector3:
	var dir: Vector3 = Geometria.vertical(punto, _centro)
	for _iter: int in 12:
		var punto_ref: Vector3 = _centro + dir * _radio_planeta
		var bloqueo: TipoRegistro = null
		for reg: TipoRegistro in cercanas_a(punto_ref, 36.0 + margen):
			if _contiene_registro(reg, dir, margen):
				bloqueo = reg
				break
		if bloqueo == null:
			break
		dir = _empujar_fuera(bloqueo, dir, margen + 0.55)
	return _centro + dir * _radio_planeta


func _contiene_registro(reg: TipoRegistro, dir: Vector3, margen: float) -> bool:
	var punto_sup: Vector3 = _centro + dir * reg.posicion.distance_to(_centro)
	var local: Vector3 = reg.a_local(punto_sup)
	if reg.tipo == TipoRegistro.TIPO_ARCO:
		var esc: float = reg.escala.x
		var mx: float = 4.5 * esc + margen
		var mz: float = 4.3 * esc + margen
		var en_izq: bool = absf(local.x + 8.4 * esc) <= mx and absf(local.z) <= mz
		var en_der: bool = absf(local.x - 8.3 * esc) <= mx and absf(local.z) <= mz
		return en_izq or en_der
	var rx: float = reg.radio_huella + margen
	return (local.x * local.x + local.z * local.z) <= rx * rx


func _empujar_fuera(reg: TipoRegistro, dir: Vector3, margen: float) -> Vector3:
	var punto_sup: Vector3 = _centro + dir * reg.posicion.distance_to(_centro)
	var local: Vector3 = reg.a_local(punto_sup)
	var centro_local := Vector3.ZERO
	var radio_salir: float = reg.radio_huella + margen
	if reg.tipo == TipoRegistro.TIPO_ARCO:
		var esc: float = reg.escala.x
		var cx: float = -8.4 * esc if local.x < 0.0 else 8.3 * esc
		centro_local = Vector3(cx, 0.0, 0.0)
		radio_salir = 5.0 * esc + margen
	var delta := Vector2(local.x - centro_local.x, local.z - centro_local.z)
	if delta.length_squared() < 0.0001:
		delta = Vector2(0.0, 1.0)
	var salida_xz: Vector2 = delta.normalized() * (radio_salir + 0.15)
	var destino_local := Vector3(centro_local.x + salida_xz.x, 0.0, centro_local.z + salida_xz.y)
	var destino_mundo: Vector3 = reg.posicion + reg.orientacion * destino_local
	return Geometria.vertical(destino_mundo, _centro)


func _clave(posicion: Vector3) -> Vector3i:
	return Vector3i(
		floori((posicion.x - _centro.x) / _tamano_celda),
		floori((posicion.y - _centro.y) / _tamano_celda),
		floori((posicion.z - _centro.z) / _tamano_celda)
	)
