class_name PanelCreditos
extends PanelContainer
## Muestra el saldo de creditos del jugador y un aviso breve tras cada venta.

const TipoCreditos = preload("res://scripts/creditos.gd")

@export_range(0.4, 5.0, 0.1) var duracion_aviso: float = 1.8
@export_range(0.1, 1.5, 0.05) var duracion_desvanecido: float = 0.35
@export var ruta_aviso_venta: NodePath = NodePath("../AvisoVenta")

var _creditos: TipoCreditos = null
var _tiempo_aviso: float = 0.0
var _aviso_venta: PanelContainer = null
var _texto_aviso: Label = null

@onready var _valor: Label = $Contenido/FilaValor/ValorCreditos


func _ready() -> void:
	_aviso_venta = get_node_or_null(ruta_aviso_venta) as PanelContainer
	if _aviso_venta != null:
		_texto_aviso = _aviso_venta.get_node_or_null("TextoAvisoVenta") as Label
		_aviso_venta.visible = false
		_aviso_venta.modulate.a = 0.0
	_actualizar_saldo(0)


func _physics_process(delta: float) -> void:
	if _tiempo_aviso <= 0.0 or _aviso_venta == null:
		return
	_tiempo_aviso = maxf(0.0, _tiempo_aviso - delta)
	if _tiempo_aviso <= 0.0:
		_aviso_venta.visible = false
		_aviso_venta.modulate.a = 0.0
	elif _tiempo_aviso < duracion_desvanecido:
		_aviso_venta.modulate.a = _tiempo_aviso / maxf(duracion_desvanecido, 0.01)
	else:
		_aviso_venta.modulate.a = 1.0


func conectar_creditos(nuevos_creditos: TipoCreditos) -> void:
	if _creditos != null and _creditos.cambiado.is_connected(_al_cambiar_saldo):
		_creditos.cambiado.disconnect(_al_cambiar_saldo)
	_creditos = nuevos_creditos
	if _creditos != null:
		_creditos.cambiado.connect(_al_cambiar_saldo)
		_actualizar_saldo(_creditos.saldo())
	else:
		_actualizar_saldo(0)


func mostrar_ganancia(cantidad: int) -> void:
	if cantidad <= 0:
		return
	var sufijo: String = "crédito" if cantidad == 1 else "créditos"
	_mostrar_mensaje("+%d %s" % [cantidad, sufijo])


func mostrar_sin_objetos() -> void:
	_mostrar_mensaje("No hay nada que vender")


func mostrar_guardado(cantidad: int) -> void:
	if cantidad <= 0:
		return
	var sufijo: String = "guardado" if cantidad == 1 else "guardados"
	_mostrar_mensaje("+%d %s en la nave" % [cantidad, sufijo])


func mostrar_sin_guardar() -> void:
	_mostrar_mensaje("No hay nada que guardar")


func texto_saldo() -> String:
	return _valor.text


func aviso_visible() -> bool:
	return _aviso_venta != null and _aviso_venta.visible


func texto_aviso() -> String:
	return _texto_aviso.text if _texto_aviso != null else ""


func _al_cambiar_saldo(nuevo_saldo: int, _cambio: int) -> void:
	_actualizar_saldo(nuevo_saldo)


func _actualizar_saldo(saldo_actual: int) -> void:
	if _valor != null:
		_valor.text = str(saldo_actual)


func _mostrar_mensaje(texto: String) -> void:
	if _aviso_venta == null or _texto_aviso == null:
		return
	_texto_aviso.text = texto
	_tiempo_aviso = duracion_aviso
	_aviso_venta.visible = true
	_aviso_venta.modulate.a = 1.0
