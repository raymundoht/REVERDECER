class_name AvisoInteraccionVenta
extends PanelContainer
## Muestra el aviso contextual 'F  Vender' con el total al acercarse a un punto de venta.

const TipoMochila = preload("res://scripts/mochila.gd")
const TipoPuntoVenta = preload("res://scripts/punto_venta.gd")

var _punto_activo: TipoPuntoVenta = null
var _mochila: TipoMochila = null
var _total_mostrado: int = 0
var _hay_objetos: bool = false

@onready var _tecla: PanelContainer = $FilaInteraccion/TeclaF
@onready var _texto: Label = $FilaInteraccion/TextoInteraccion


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
		_texto.text = "No hay nada que vender"
		return
	_total_mostrado = _punto_activo.calcular_valor_mochila(_mochila)
	_tecla.modulate.a = 1.0
	var sufijo: String = "crédito" if _total_mostrado == 1 else "créditos"
	_texto.text = "Vender (+%d %s)" % [_total_mostrado, sufijo]


func total_mostrado() -> int:
	return _total_mostrado


func texto_actual() -> String:
	if not visible:
		return ""
	return "F  " + _texto.text if _hay_objetos else _texto.text
