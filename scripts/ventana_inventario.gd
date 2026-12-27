class_name VentanaInventario
extends CanvasLayer
## Ventana modal de inventario (Mochila y Nave) controlada con I y Esc.

signal abierta_cambiada(abierta: bool)

const Acciones = preload("res://scripts/acciones_inventario.gd")
const ConstructorUI = preload("res://scripts/constructor_ventana_inventario.gd")
const Estilos = preload("res://scripts/estilos_inventario.gd")
const Miniaturas = preload("res://scripts/generador_miniaturas_residuos.gd")
const TipoAlmacenNave = preload("res://scripts/almacen_nave.gd")
const TipoBloqueador = preload("res://scripts/bloqueador_controles.gd")
const TipoCatalogo = preload("res://scripts/catalogo_materiales.gd")
const TipoInteraccionVenta = preload("res://scripts/interaccion_venta.gd")
const TipoMochila = preload("res://scripts/mochila.gd")
const TipoVistaMochila = preload("res://scripts/vista_mochila_inventario.gd")
const TipoVistaNave = preload("res://scripts/vista_almacen_nave.gd")
const CATALOGO_DEFECTO: TipoCatalogo = preload("res://recursos/materiales/catalogo_materiales.tres")

var _abierta: bool = false
var _pestana: StringName = &"mochila"
var _tiempo_aviso: float = 0.0
var _deps: Dictionary = {}
var _ui: Dictionary = {}
var _jugador: Node3D = null

@onready var _bloqueador: TipoBloqueador = $BloqueadorControles as TipoBloqueador


func _ready() -> void:
	layer = 10
	_jugador = get_parent() as Node3D
	_bloqueador.configurar(_jugador)
	_ui = ConstructorUI.construir_ventana(self)
	(_ui["boton_mochila"] as Button).pressed.connect(seleccionar_pestana.bind(&"mochila"))
	(_ui["boton_nave"] as Button).pressed.connect(seleccionar_pestana.bind(&"nave"))
	(_ui["boton_cerrar"] as Button).pressed.connect(cerrar)
	vista_mochila().soltar_solicitado.connect(_soltar_objeto)
	vista_mochila().guardar_solicitado.connect(_guardar_objeto)
	vista_mochila().vender_solicitado.connect(_vender_objeto)
	_buscar_dependencias()
	_actualizar_estilos_pestanas()


func _physics_process(delta: float) -> void:
	if _tiempo_aviso > 0.0:
		_tiempo_aviso = maxf(0.0, _tiempo_aviso - delta)
		if _tiempo_aviso <= 0.0:
			(_ui["aviso_estado"] as PanelContainer).visible = false


func _input(evento: InputEvent) -> void:
	if evento.is_echo():
		return
	if evento.is_action_pressed("inventario"):
		alternar()
		get_viewport().set_input_as_handled()
	elif _abierta and _es_escape(evento):
		cerrar()
		get_viewport().set_input_as_handled()


func esta_abierta() -> bool: return _abierta
func pestana_activa() -> StringName: return _pestana
func bloqueador() -> TipoBloqueador: return _bloqueador
func vista_mochila() -> TipoVistaMochila: return _ui["vista_mochila"] as TipoVistaMochila
func vista_nave() -> TipoVistaNave: return _ui["vista_nave"] as TipoVistaNave
func panel_ventana() -> PanelContainer: return _ui["ventana"] as PanelContainer
func alternar() -> void: cerrar() if _abierta else abrir()
func soltar_seleccionado() -> bool: return _soltar_objeto(vista_mochila().id_seleccionado())
func guardar_seleccionado() -> Dictionary: return _guardar_objeto(vista_mochila().id_seleccionado())
func vender_seleccionado() -> Dictionary: return _vender_objeto(vista_mochila().id_seleccionado())


func texto_estado() -> String:
	var aviso: PanelContainer = _ui.get("aviso_estado") as PanelContainer
	return (_ui["texto_estado"] as Label).text if aviso != null and aviso.visible else ""


func abrir() -> void:
	if _abierta:
		return
	_buscar_dependencias()
	var inter: TipoInteraccionVenta = _deps.get("interaccion") as TipoInteraccionVenta
	if inter != null:
		inter.actualizar_proximidad()
	_abierta = true
	(_ui["raiz"] as ColorRect).visible = true
	_bloqueador.bloquear()
	_refrescar_todo()
	_enfocar_vista_activa()
	abierta_cambiada.emit(true)
	_iniciar_miniaturas()


func cerrar() -> void:
	if not _abierta:
		return
	_abierta = false
	(_ui["raiz"] as ColorRect).visible = false
	_bloqueador.desbloquear()
	abierta_cambiada.emit(false)


func seleccionar_pestana(pestana: StringName) -> void:
	_pestana = &"nave" if pestana == &"nave" else &"mochila"
	vista_mochila().visible = _pestana == &"mochila"
	vista_nave().visible = _pestana == &"nave"
	_actualizar_estilos_pestanas()
	if _abierta:
		_refrescar_todo()
		_enfocar_vista_activa()


func _soltar_objeto(id: int) -> bool:
	_buscar_dependencias()
	if not Acciones.soltar_objeto(id, _jugador, _deps.get("mochila") as TipoMochila, _deps.get("planeta") as Node3D, _deps.get("mundo") as Node3D):
		return false
	_mostrar_estado("Objeto soltado al suelo", Estilos.COLOR_NARANJA)
	return true

func _guardar_objeto(id: int) -> Dictionary:
	_buscar_dependencias()
	var res: Dictionary = Acciones.guardar_objeto(id, _deps.get("interaccion") as TipoInteraccionVenta)
	if res.get("guardado", false) as bool:
		_mostrar_estado("+1 guardado en la nave", Estilos.COLOR_CIAN)
	return res

func _vender_objeto(id: int) -> Dictionary:
	_buscar_dependencias()
	var res: Dictionary = Acciones.vender_objeto(id, _deps.get("interaccion") as TipoInteraccionVenta)
	if res.get("vendido", false) as bool:
		var cr: int = res.get("creditos", 0) as int
		_mostrar_estado("+%d %s" % [cr, "crédito" if cr == 1 else "créditos"], Estilos.COLOR_AMBAR)
	return res


func _refrescar_todo() -> void:
	var mochila: TipoMochila = _deps.get("mochila") as TipoMochila
	var almacen: TipoAlmacenNave = _deps.get("almacen") as TipoAlmacenNave
	vista_mochila().configurar(mochila, _deps.get("mundo") as Node3D, _deps.get("interaccion") as TipoInteraccionVenta, _catalogo_actual())
	vista_nave().configurar(almacen)
	vista_mochila().refrescar()
	vista_nave().refrescar()
	if mochila != null:
		(_ui["boton_mochila"] as Button).text = "Mochila (%d/%d)" % [mochila.cantidad(), mochila.capacidad()]
	if almacen != null:
		(_ui["boton_nave"] as Button).text = "Nave (%d)" % almacen.total()


func _iniciar_miniaturas() -> void:
	await Miniaturas.asegurar_miniaturas(self, Acciones.lista_datos_residuos(_deps.get("mundo") as Node3D), _catalogo_actual())
	if is_instance_valid(vista_mochila()):
		vista_mochila().refrescar_miniaturas()


func _actualizar_estilos_pestanas() -> void:
	Estilos.aplicar_estilo_boton(_ui["boton_mochila"] as Button, Estilos.COLOR_CIAN, _pestana == &"mochila")
	Estilos.aplicar_estilo_boton(_ui["boton_nave"] as Button, Estilos.COLOR_CIAN, _pestana == &"nave")


func _enfocar_vista_activa() -> void:
	if _pestana == &"mochila" and not vista_mochila().enfocar_principal():
		(_ui["boton_mochila"] as Button).grab_focus()
	elif _pestana == &"nave" and not vista_nave().enfocar_principal():
		(_ui["boton_nave"] as Button).grab_focus()


func _mostrar_estado(texto: String, acento: Color) -> void:
	var aviso: PanelContainer = _ui["aviso_estado"] as PanelContainer
	aviso.add_theme_stylebox_override("panel", Estilos.aviso_inline(acento))
	(_ui["texto_estado"] as Label).text = texto
	aviso.visible = true
	_tiempo_aviso = 1.8
	_refrescar_todo()
	_enfocar_vista_activa()


func _catalogo_actual() -> TipoCatalogo:
	var almacen: TipoAlmacenNave = _deps.get("almacen") as TipoAlmacenNave
	return almacen.catalogo if almacen != null and almacen.catalogo != null else CATALOGO_DEFECTO
func _es_escape(evento: InputEvent) -> bool:
	return evento.is_action_pressed("liberar_raton") or evento.is_action_pressed("ui_cancel") or (evento is InputEventKey and (evento as InputEventKey).pressed and (evento as InputEventKey).physical_keycode == KEY_ESCAPE)
func _al_cambiar_datos(_a: Variant = null) -> void:
	if _abierta:
		_refrescar_todo()


func _buscar_dependencias() -> void:
	var nuevas: Dictionary = Acciones.resolver_dependencias(self, _jugador)
	for clave: String in nuevas.keys():
		if _deps.get(clave) != null or nuevas[clave] == null:
			continue
		_deps[clave] = nuevas[clave]
		var senal: String = {"mochila": "cambiada", "interaccion": "punto_activo_cambiado", "almacen": "cambiado"}.get(clave, "") as String
		if not senal.is_empty():
			(nuevas[clave] as Node).connect(senal, _al_cambiar_datos)
