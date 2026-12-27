class_name InteraccionVenta
extends Node
## Detecta el punto de reciclaje cercano y procesa F (vender) y G (guardar).

signal punto_activo_cambiado(punto: Node3D)
signal venta_realizada(creditos_recibidos: int, cantidad_vendida: int, por_material: Dictionary)
signal venta_sin_objetos
signal guardado_realizado(cantidad_guardada: int, por_material: Dictionary)
signal guardado_sin_objetos

const TipoAlmacenNave = preload("res://scripts/almacen_nave.gd")
const TipoCreditos = preload("res://scripts/creditos.gd")
const TipoMochila = preload("res://scripts/mochila.gd")
const TipoPuntoVenta = preload("res://scripts/punto_venta.gd")
const TipoRegistroReciclaje = preload("res://scripts/registro_reciclaje.gd")
const TipoRegistroResiduo = preload("res://scripts/registro_residuo.gd")

var _punto_activo: TipoPuntoVenta = null
var _mochila: TipoMochila = null
var _creditos: TipoCreditos = null
var _registro_reciclaje: TipoRegistroReciclaje = null
var _almacen_nave: TipoAlmacenNave = null
var _residuos_mundo: Node3D = null

@onready var _jugador: Node3D = get_parent() as Node3D


func _ready() -> void:
	_buscar_dependencias()
	_actualizar_punto_activo()


func _physics_process(_delta: float) -> void:
	_actualizar_punto_activo()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("interactuar"):
		_actualizar_punto_activo()
		if _punto_activo != null:
			intentar_vender()
			get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("guardar_material"):
		_actualizar_punto_activo()
		if _punto_activo != null:
			intentar_guardar()
			get_viewport().set_input_as_handled()


func punto_activo() -> TipoPuntoVenta:
	return _punto_activo


func tiene_punto_activo() -> bool:
	return _punto_activo != null


func almacen_nave() -> TipoAlmacenNave:
	_buscar_dependencias()
	return _almacen_nave


func total_actual() -> int:
	_buscar_dependencias()
	if _punto_activo == null or _mochila == null:
		return 0
	return _punto_activo.calcular_valor_mochila(_mochila)


func precio_residuo(id: int) -> int:
	_buscar_dependencias()
	if _punto_activo != null:
		return _punto_activo.calcular_valor_residuo(id, _residuos_mundo)
	if _residuos_mundo == null or id < 0:
		return 0
	var registros: Array = _residuos_mundo.call("obtener_registros") as Array
	if id >= registros.size():
		return 0
	var reg: TipoRegistroResiduo = registros[id] as TipoRegistroResiduo
	return TipoPuntoVenta.PRECIOS_DEFECTO.precio_material(reg.material) if reg != null else 0


func actualizar_proximidad() -> void:
	_actualizar_punto_activo()


func intentar_vender() -> Dictionary:
	_buscar_dependencias()
	_actualizar_punto_activo()
	if _punto_activo == null or _mochila == null or _creditos == null:
		return {"vendido": false, "cantidad": 0, "creditos": 0, "por_material": {}}
	if _mochila.esta_vacia():
		venta_sin_objetos.emit()
		return {"vendido": false, "cantidad": 0, "creditos": 0, "por_material": {}}
	return _emitir_venta(_punto_activo.vender_mochila(_mochila, _creditos, _registro_reciclaje, _residuos_mundo))


func intentar_vender_objeto(id: int) -> Dictionary:
	_buscar_dependencias()
	_actualizar_punto_activo()
	if _punto_activo == null or _mochila == null or _creditos == null:
		return {"vendido": false, "cantidad": 0, "creditos": 0, "por_material": {}}
	return _emitir_venta(_punto_activo.vender_objeto(id, _mochila, _creditos, _registro_reciclaje, _residuos_mundo), false)


func intentar_guardar() -> Dictionary:
	_buscar_dependencias()
	_actualizar_punto_activo()
	if _punto_activo == null or _mochila == null or _almacen_nave == null:
		return {"guardado": false, "cantidad": 0, "por_material": {}}
	if _mochila.esta_vacia():
		guardado_sin_objetos.emit()
		return {"guardado": false, "cantidad": 0, "por_material": {}}
	return _emitir_guardado(_punto_activo.guardar_mochila(_mochila, _almacen_nave, _registro_reciclaje, _residuos_mundo))


func intentar_guardar_objeto(id: int) -> Dictionary:
	_buscar_dependencias()
	_actualizar_punto_activo()
	if _punto_activo == null or _mochila == null or _almacen_nave == null:
		return {"guardado": false, "cantidad": 0, "por_material": {}}
	return _emitir_guardado(_punto_activo.guardar_objeto(id, _mochila, _almacen_nave, _registro_reciclaje, _residuos_mundo), false)


func _emitir_venta(resultado: Dictionary, avisar_vacio: bool = true) -> Dictionary:
	if resultado.get("vendido", false) as bool:
		venta_realizada.emit(resultado["creditos"] as int, resultado["cantidad"] as int, resultado["por_material"] as Dictionary)
	elif avisar_vacio:
		venta_sin_objetos.emit()
	return resultado


func _emitir_guardado(resultado: Dictionary, avisar_vacio: bool = true) -> Dictionary:
	if resultado.get("guardado", false) as bool:
		guardado_realizado.emit(resultado["cantidad"] as int, resultado["por_material"] as Dictionary)
	elif avisar_vacio:
		guardado_sin_objetos.emit()
	return resultado


func _actualizar_punto_activo() -> void:
	var encontrado: TipoPuntoVenta = _buscar_punto_mas_cercano()
	if encontrado == _punto_activo:
		return
	_punto_activo = encontrado
	punto_activo_cambiado.emit(_punto_activo)


func _buscar_punto_mas_cercano() -> TipoPuntoVenta:
	if _jugador == null or not is_inside_tree():
		return null
	var origen: Vector3 = _jugador.global_position
	var mejor: TipoPuntoVenta = null
	var distancia_menor: float = INF
	for nodo: Node in get_tree().get_nodes_in_group("puntos_venta"):
		var punto: TipoPuntoVenta = nodo as TipoPuntoVenta
		if punto == null or not punto.is_visible_in_tree():
			continue
		var distancia: float = punto.distancia_a(origen)
		if distancia <= punto.radio_interaccion and distancia < distancia_menor:
			distancia_menor = distancia
			mejor = punto
	return mejor


func _buscar_dependencias() -> void:
	if _jugador != null:
		if _mochila == null:
			_mochila = _jugador.get_node_or_null("Mochila") as TipoMochila
		if _creditos == null:
			_creditos = _jugador.get_node_or_null("Creditos") as TipoCreditos
	if is_inside_tree():
		if _registro_reciclaje == null:
			_registro_reciclaje = get_tree().get_first_node_in_group("registro_reciclaje") as TipoRegistroReciclaje
		if _almacen_nave == null:
			_almacen_nave = get_tree().get_first_node_in_group("almacen_nave") as TipoAlmacenNave
		if _residuos_mundo == null:
			_residuos_mundo = get_tree().get_first_node_in_group("residuos_mundo") as Node3D
