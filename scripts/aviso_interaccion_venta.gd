class_name AvisoInteraccionVenta
extends PanelContainer
## Muestra los avisos contextuales 'F  Vender' y 'G  Guardar' junto a la recicladora.

const TipoMochila = preload("res://scripts/mochila.gd")
const TipoPuntoVenta = preload("res://scripts/punto_venta.gd")

var _punto_activo: TipoPuntoVenta = null
var _mochila: TipoMochila = null
var _total_mostrado: int = 0
var _hay_objetos: bool = false

@onready var _tecla: PanelContainer = $FilaInteraccion/TeclaF
@onready var _texto: Label = $FilaInteraccion/TextoInteraccion
@onready var _separador_guardar: Label = $FilaInteraccion/SeparadorGuardar
@onready var _tecla_g: PanelContainer = $FilaInteraccion/TeclaG
@onready var _texto_guardar: Label = $FilaInteraccion/TextoGuardar


func _ready() -> void:
	visible = false


func configurar_mochila(nueva_mochila: TipoMochila) -> void:
	_mochila = nueva_mochila
	actualizar()


func establecer_punto_activo(punto: TipoPuntoVenta) -> void:
	_punto_activo = punto
	actualizar()


func actualizar() -> void:
	if _punto_activo == null:
		visible = false
		_total_mostrado = 0
		_hay_objetos = false
		return
	visible = true
	_hay_objetos = _mochila != null and not _mochila.esta_vacia()
	if not _hay_objetos:
		_total_mostrado = 0
		_tecla.modulate.a = 0.45
		_texto.text = "No hay nada que vender ni guardar"
		_separador_guardar.visible = false
		_tecla_g.visible = false
		_texto_guardar.visible = false
		return
	_total_mostrado = _punto_activo.calcular_valor_mochila(_mochila)
	_tecla.modulate.a = 1.0
	var sufijo: String = "crédito" if _total_mostrado == 1 else "créditos"
	_texto.text = "Vender (+%d %s)" % [_total_mostrado, sufijo]
	_separador_guardar.visible = true
	_tecla_g.visible = true
	_texto_guardar.visible = true


func total_mostrado() -> int:
	return _total_mostrado


func texto_actual() -> String:
	if not visible:
		return ""
	if not _hay_objetos:
		return _texto.text
	return "F  %s  ·  G  Guardar" % _texto.text
