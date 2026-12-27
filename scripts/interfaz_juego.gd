class_name InterfazJuego
extends CanvasLayer
## Indicador discreto de la mochila, conteos por material y ayuda de teclas.

const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoMochila = preload("res://scripts/mochila.gd")
const COLOR_BARRA_NORMAL := Color(0.45, 0.75, 0.58, 1.0)
const COLOR_BARRA_ALTA := Color(0.91, 0.52, 0.20, 1.0)
const COLOR_BARRA_LLENA := Color(0.87, 0.28, 0.20, 1.0)

@export var ruta_mochila: NodePath = NodePath("../Mochila")
@export_range(0.3, 5.0, 0.1) var duracion_aviso_llena: float = 1.8
@export_range(0.1, 1.5, 0.05) var duracion_desvanecido: float = 0.35

var _mochila: TipoMochila = null
var _tiempo_aviso: float = 0.0
var _estilo_barra: StyleBoxFlat = null

@onready var _contador: Label = $Raiz/PanelMochila/Contenido/Cabecera/Contador
@onready var _barra: ProgressBar = $Raiz/PanelMochila/Contenido/BarraLlenado
@onready var _contador_metal: Label = $Raiz/PanelMochila/Contenido/Materiales/GrupoMetal/ContadorMetal
@onready var _contador_vidrio: Label = $Raiz/PanelMochila/Contenido/Materiales/GrupoVidrio/ContadorVidrio
@onready var _contador_plastico: Label = $Raiz/PanelMochila/Contenido/Materiales/GrupoPlastico/ContadorPlastico
@onready var _aviso_llena: PanelContainer = $Raiz/AvisoLlena


func _ready() -> void:
	var estilo_original: StyleBox = _barra.get_theme_stylebox("fill")
	if estilo_original is StyleBoxFlat:
		_estilo_barra = (estilo_original as StyleBoxFlat).duplicate() as StyleBoxFlat
		_barra.add_theme_stylebox_override("fill", _estilo_barra)
	_aviso_llena.visible = false
	_aviso_llena.modulate.a = 0.0
	var candidata: TipoMochila = _buscar_mochila()
	if candidata != null:
		conectar_mochila(candidata)
	else:
		_actualizar_datos()


func _physics_process(delta: float) -> void:
	if _tiempo_aviso <= 0.0:
		return
	_tiempo_aviso = maxf(0.0, _tiempo_aviso - delta)
	if _tiempo_aviso <= 0.0:
		_aviso_llena.visible = false
		_aviso_llena.modulate.a = 0.0
	elif _tiempo_aviso < duracion_desvanecido:
		_aviso_llena.modulate.a = _tiempo_aviso / maxf(duracion_desvanecido, 0.01)
	else:
		_aviso_llena.modulate.a = 1.0


func conectar_mochila(nueva_mochila: TipoMochila) -> void:
	if _mochila != null:
		if _mochila.cambiada.is_connected(_actualizar_datos):
			_mochila.cambiada.disconnect(_actualizar_datos)
		if _mochila.llena.is_connected(_mostrar_aviso_llena):
			_mochila.llena.disconnect(_mostrar_aviso_llena)
	_mochila = nueva_mochila
	if _mochila != null:
		_mochila.cambiada.connect(_actualizar_datos)
		_mochila.llena.connect(_mostrar_aviso_llena)
	_actualizar_datos()


func texto_contador() -> String:
	return _contador.text


func aviso_llena_visible() -> bool:
	return _aviso_llena.visible


func _actualizar_datos() -> void:
	var cantidad: int = _mochila.cantidad() if _mochila != null else 0
	var capacidad: int = _mochila.capacidad() if _mochila != null else 0
	_contador.text = "%d/%d" % [cantidad, capacidad]
	_barra.max_value = float(maxi(capacidad, 1))
	_barra.value = float(cantidad)
	_actualizar_color_barra(cantidad, capacidad)
	var conteo: Dictionary = _mochila.conteo_por_material() if _mochila != null else {}
	_contador_metal.text = str(conteo.get(TipoDatosResiduo.TipoMaterial.METAL, 0))
	_contador_vidrio.text = str(conteo.get(TipoDatosResiduo.TipoMaterial.VIDRIO, 0))
	_contador_plastico.text = str(conteo.get(TipoDatosResiduo.TipoMaterial.PLASTICO, 0))


func _actualizar_color_barra(cantidad: int, capacidad: int) -> void:
	if _estilo_barra == null:
		return
	var proporcion: float = float(cantidad) / float(maxi(capacidad, 1))
	if capacidad > 0 and cantidad >= capacidad:
		_estilo_barra.bg_color = COLOR_BARRA_LLENA
	elif proporcion >= 0.75:
		_estilo_barra.bg_color = COLOR_BARRA_ALTA
	else:
		_estilo_barra.bg_color = COLOR_BARRA_NORMAL


func _mostrar_aviso_llena() -> void:
	_tiempo_aviso = duracion_aviso_llena
	_aviso_llena.visible = true
	_aviso_llena.modulate.a = 1.0


func _buscar_mochila() -> TipoMochila:
	if not ruta_mochila.is_empty():
		var nodo: Node = get_node_or_null(ruta_mochila)
		if nodo is TipoMochila:
			return nodo as TipoMochila
	var padre: Node = get_parent()
	if padre != null:
		return padre.get_node_or_null("Mochila") as TipoMochila
	return null
