class_name InterfazJuego
extends CanvasLayer
## Coordina los paneles de mochila, creditos, aviso de nave llena e interaccion.

const TipoAvisoInteraccion = preload("res://scripts/aviso_interaccion_venta.gd")
const TipoAvisoLlena = preload("res://scripts/aviso_mochila_llena.gd")
const TipoCreditos = preload("res://scripts/creditos.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoInteraccionVenta = preload("res://scripts/interaccion_venta.gd")
const TipoMochila = preload("res://scripts/mochila.gd")
const TipoPanelCreditos = preload("res://scripts/panel_creditos.gd")
const TipoPuntoVenta = preload("res://scripts/punto_venta.gd")
const COLOR_BARRA_NORMAL := Color(0.45, 0.75, 0.58, 1.0)
const COLOR_BARRA_ALTA := Color(0.91, 0.52, 0.20, 1.0)
const COLOR_BARRA_LLENA := Color(0.87, 0.28, 0.20, 1.0)

@export var ruta_mochila: NodePath = NodePath("../Mochila")
@export var ruta_creditos: NodePath = NodePath("../Creditos")
@export var ruta_interaccion_venta: NodePath = NodePath("../InteraccionVenta")

var _mochila: TipoMochila = null
var _interaccion_venta: TipoInteraccionVenta = null
var _estilo_barra: StyleBoxFlat = null

@onready var _contador: Label = $Raiz/PanelMochila/Contenido/Cabecera/Contador
@onready var _barra: ProgressBar = $Raiz/PanelMochila/Contenido/BarraLlenado
@onready var _contador_metal: Label = $Raiz/PanelMochila/Contenido/Materiales/GrupoMetal/ContadorMetal
@onready var _contador_vidrio: Label = $Raiz/PanelMochila/Contenido/Materiales/GrupoVidrio/ContadorVidrio
@onready var _contador_plastico: Label = $Raiz/PanelMochila/Contenido/Materiales/GrupoPlastico/ContadorPlastico
@onready var _aviso_llena: TipoAvisoLlena = $Raiz/AvisoLlena as TipoAvisoLlena
@onready var _panel_creditos: TipoPanelCreditos = $Raiz/PanelCreditos as TipoPanelCreditos
@onready var _aviso_interaccion: TipoAvisoInteraccion = $Raiz/AvisoInteraccion as TipoAvisoInteraccion
@onready var _accion_inventario: Control = $Raiz/AyudaControles/FilaAyuda/AccionInventario
@onready var _accion_guardar: Control = $Raiz/AyudaControles/FilaAyuda/AccionGuardar


func _ready() -> void:
	var estilo_original: StyleBox = _barra.get_theme_stylebox("fill")
	if estilo_original is StyleBoxFlat:
		_estilo_barra = (estilo_original as StyleBoxFlat).duplicate() as StyleBoxFlat
		_barra.add_theme_stylebox_override("fill", _estilo_barra)
	_aviso_llena.configurar_jugador(get_parent() as Node3D)
	conectar_mochila(_buscar_nodo(ruta_mochila, "Mochila") as TipoMochila)
	conectar_creditos(_buscar_nodo(ruta_creditos, "Creditos") as TipoCreditos)
	conectar_interaccion_venta(_buscar_nodo(ruta_interaccion_venta, "InteraccionVenta") as TipoInteraccionVenta)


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
	_aviso_interaccion.configurar_mochila(_mochila)
	_actualizar_datos()


func conectar_creditos(nuevos_creditos: TipoCreditos) -> void:
	_panel_creditos.conectar_creditos(nuevos_creditos)


func conectar_interaccion_venta(nueva_interaccion: TipoInteraccionVenta) -> void:
	var enlaces: Array = [
		["punto_activo_cambiado", _al_cambiar_punto],
		["venta_realizada", _al_vender],
		["venta_sin_objetos", _al_vender_vacio],
		["guardado_realizado", _al_guardar],
		["guardado_sin_objetos", _al_guardar_vacio],
	]
	if _interaccion_venta != null:
		for par: Array in enlaces:
			if _interaccion_venta.is_connected(par[0] as String, par[1] as Callable):
				_interaccion_venta.disconnect(par[0] as String, par[1] as Callable)
	_interaccion_venta = nueva_interaccion
	if _interaccion_venta != null:
		for par: Array in enlaces:
			_interaccion_venta.connect(par[0] as String, par[1] as Callable)
		_al_cambiar_punto(_interaccion_venta.punto_activo())
	else:
		_al_cambiar_punto(null)


func texto_contador() -> String: return _contador.text
func aviso_llena_visible() -> bool: return _aviso_llena.visible
func texto_aviso_llena() -> String: return _aviso_llena.texto_aviso()
func indicador_nave_visible() -> bool: return _aviso_llena.indicador_visible()
func texto_indicador_nave() -> String: return _aviso_llena.texto_indicador()
func texto_creditos() -> String: return _panel_creditos.texto_saldo()
func aviso_venta_visible() -> bool: return _panel_creditos.aviso_visible()
func texto_aviso_venta() -> String: return _panel_creditos.texto_aviso()
func aviso_interaccion_visible() -> bool: return _aviso_interaccion.visible
func texto_interaccion() -> String: return _aviso_interaccion.texto_actual()
func total_interaccion_mostrado() -> int: return _aviso_interaccion.total_mostrado()
func ayuda_inventario_visible() -> bool: return _accion_inventario != null and _accion_inventario.visible
func ayuda_guardar_visible() -> bool: return _accion_guardar != null and _accion_guardar.visible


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
	_aviso_llena.establecer_llena(_mochila != null and _mochila.esta_llena())
	_aviso_interaccion.actualizar()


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
	_aviso_llena.mostrar_aviso()


func _al_cambiar_punto(punto: Node3D) -> void:
	_aviso_interaccion.establecer_punto_activo(punto as TipoPuntoVenta)
	if _accion_guardar != null:
		_accion_guardar.visible = punto != null


func _al_vender(creditos_recibidos: int, _cantidad: int, _por_material: Dictionary) -> void:
	_panel_creditos.mostrar_ganancia(creditos_recibidos)


func _al_vender_vacio() -> void:
	_panel_creditos.mostrar_sin_objetos()


func _al_guardar(cantidad_guardada: int, _por_material: Dictionary) -> void:
	_panel_creditos.mostrar_guardado(cantidad_guardada)


func _al_guardar_vacio() -> void:
	_panel_creditos.mostrar_sin_guardar()


func _buscar_nodo(ruta: NodePath, nombre_respaldo: String) -> Node:
	if not ruta.is_empty():
		var nodo: Node = get_node_or_null(ruta)
		if nodo != null:
			return nodo
	var padre: Node = get_parent()
	return padre.get_node_or_null(nombre_respaldo) if padre != null else null
