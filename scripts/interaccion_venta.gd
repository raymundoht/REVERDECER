class_name InteraccionVenta
extends Node
## Detecta el punto de venta cercano al jugador y procesa la tecla F (interactuar).

signal punto_activo_cambiado(punto: Node3D)
signal venta_realizada(creditos_recibidos: int, cantidad_vendida: int, por_material: Dictionary)
signal venta_sin_objetos

const TipoCreditos = preload("res://scripts/creditos.gd")
const TipoMochila = preload("res://scripts/mochila.gd")
const TipoPuntoVenta = preload("res://scripts/punto_venta.gd")
const TipoRegistroReciclaje = preload("res://scripts/registro_reciclaje.gd")

var _punto_activo: TipoPuntoVenta = null
var _mochila: TipoMochila = null
var _creditos: TipoCreditos = null
var _registro_reciclaje: TipoRegistroReciclaje = null
var _residuos_mundo: Node3D = null

@onready var _jugador: Node3D = get_parent() as Node3D


func _ready() -> void:
	_buscar_dependencias()
	_actualizar_punto_activo()


func _physics_process(_delta: float) -> void:
	_actualizar_punto_activo()


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("interactuar"):
		return
	_actualizar_punto_activo()
	if _punto_activo == null:
		return
	intentar_vender()
	get_viewport().set_input_as_handled()


func punto_activo() -> TipoPuntoVenta:
	return _punto_activo


func tiene_punto_activo() -> bool:
	return _punto_activo != null


func total_actual() -> int:
	_buscar_dependencias()
	if _punto_activo == null or _mochila == null:
		return 0
	return _punto_activo.calcular_valor_mochila(_mochila)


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
	var resultado: Dictionary = _punto_activo.vender_mochila(
		_mochila, _creditos, _registro_reciclaje, _residuos_mundo
	)
	if resultado.get("vendido", false) as bool:
		venta_realizada.emit(
			resultado["creditos"] as int,
			resultado["cantidad"] as int,
			resultado["por_material"] as Dictionary
		)
	else:
		venta_sin_objetos.emit()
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
			_registro_reciclaje = get_tree().get_first_node_in_group(
				"registro_reciclaje"
			) as TipoRegistroReciclaje
		if _residuos_mundo == null:
			_residuos_mundo = get_tree().get_first_node_in_group("residuos_mundo") as Node3D
