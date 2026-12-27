class_name VistaMochilaInventario
extends VBoxContainer
## Pestana Mochila: resumen por material, cuadricula de casillas y panel de detalle.

signal soltar_solicitado(id_residuo: int)
signal guardar_solicitado(id_residuo: int)
signal vender_solicitado(id_residuo: int)

const ConstructorUI = preload("res://scripts/constructor_ventana_inventario.gd")
const Miniaturas = preload("res://scripts/generador_miniaturas_residuos.gd")
const TipoAcciones = preload("res://scripts/acciones_inventario.gd")
const TipoCasilla = preload("res://scripts/casilla_inventario.gd")
const TipoCatalogo = preload("res://scripts/catalogo_materiales.gd")
const TipoDatosMaterial = preload("res://scripts/datos_material.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoInteraccionVenta = preload("res://scripts/interaccion_venta.gd")
const TipoMochila = preload("res://scripts/mochila.gd")
const TipoPanelDetalle = preload("res://scripts/panel_detalle_inventario.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")

var _mochila: TipoMochila = null
var _residuos_mundo: Node3D = null
var _interaccion_venta: TipoInteraccionVenta = null
var _catalogo: TipoCatalogo = null
var _indice_seleccionado: int = -1
var _id_seleccionado: int = -1
var _casillas: Array[TipoCasilla] = []

var _etiqueta_ocupacion: Label = null
var _resumen_materiales: HBoxContainer = null
var _cuadricula: GridContainer = null
var _detalle: TipoPanelDetalle = null


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	var partes: Dictionary = ConstructorUI.construir_cuerpo_mochila(self)
	_etiqueta_ocupacion = partes["ocupacion"] as Label
	_resumen_materiales = partes["resumen"] as HBoxContainer
	_cuadricula = partes["cuadricula"] as GridContainer
	_detalle = partes["detalle"] as TipoPanelDetalle
	_detalle.soltar_solicitado.connect(func(id: int) -> void: soltar_solicitado.emit(id))
	_detalle.guardar_solicitado.connect(func(id: int) -> void: guardar_solicitado.emit(id))
	_detalle.vender_solicitado.connect(func(id: int) -> void: vender_solicitado.emit(id))


func configurar(mochila: TipoMochila, residuos_mundo: Node3D, interaccion: TipoInteraccionVenta, catalogo: TipoCatalogo) -> void:
	_mochila = mochila
	_residuos_mundo = residuos_mundo
	_interaccion_venta = interaccion
	_catalogo = catalogo


func refrescar() -> void:
	var ids: Array[int] = _mochila.obtener_ids() if _mochila != null else []
	var capacidad: int = _mochila.capacidad() if _mochila != null else 0
	_etiqueta_ocupacion.text = "Espacios: %d/%d" % [ids.size(), capacidad]
	var conteo: Dictionary = _mochila.conteo_por_material() if _mochila != null else {}
	ConstructorUI.poblar_resumen_materiales(_resumen_materiales, _catalogo, conteo)
	_ajustar_cantidad_casillas(capacidad)
	_sincronizar_seleccion(ids)
	var registros: Array = _obtener_registros()
	for i: int in _casillas.size():
		if i < ids.size():
			var info: Dictionary = _info_residuo(ids[i], registros)
			_casillas[i].configurar_objeto(i, ids[i], info["nombre"] as String, info["color"] as Color, info["textura"] as Texture2D, i == _indice_seleccionado)
		else:
			_casillas[i].configurar_vacia(i)
	_actualizar_vecinos_foco(ids.size())
	_refrescar_detalle(ids, registros)


func refrescar_miniaturas() -> void:
	var registros: Array = _obtener_registros()
	for casilla: TipoCasilla in _casillas:
		if not casilla.esta_vacia():
			casilla.actualizar_textura(_info_residuo(casilla.id_residuo(), registros)["textura"] as Texture2D)
	if _id_seleccionado >= 0:
		_detalle.actualizar_textura(_info_residuo(_id_seleccionado, registros)["textura"] as Texture2D)


func seleccionar_casilla(indice: int) -> bool:
	if indice < 0 or indice >= _casillas.size() or _casillas[indice].esta_vacia():
		return false
	_al_elegir_casilla(indice)
	return true


func enfocar_principal() -> bool:
	if _indice_seleccionado >= 0 and _indice_seleccionado < _casillas.size() and not _casillas[_indice_seleccionado].esta_vacia():
		_casillas[_indice_seleccionado].grab_focus()
		return true
	return false


func cantidad_casillas() -> int: return _casillas.size()
func casillas() -> Array[TipoCasilla]: return _casillas
func id_seleccionado() -> int: return _id_seleccionado
func detalle_actual() -> Dictionary: return _detalle.datos_actuales()
func puede_reciclar_seleccionado() -> bool: return _detalle.puede_reciclar()


func _ajustar_cantidad_casillas(capacidad: int) -> void:
	while _casillas.size() < capacidad:
		var casilla := TipoCasilla.new()
		casilla.elegida.connect(_al_elegir_casilla)
		_cuadricula.add_child(casilla)
		_casillas.append(casilla)
	while _casillas.size() > capacidad:
		var sobrante: TipoCasilla = _casillas.pop_back() as TipoCasilla
		_cuadricula.remove_child(sobrante)
		sobrante.queue_free()


func _sincronizar_seleccion(ids: Array[int]) -> void:
	if ids.is_empty():
		_indice_seleccionado = -1
		_id_seleccionado = -1
		return
	var pos_id: int = ids.find(_id_seleccionado) if _id_seleccionado >= 0 else -1
	_indice_seleccionado = pos_id if pos_id >= 0 else (clampi(_indice_seleccionado, 0, ids.size() - 1) if _indice_seleccionado >= 0 else 0)
	_id_seleccionado = ids[_indice_seleccionado]


func _al_elegir_casilla(indice: int) -> void:
	if _mochila == null:
		return
	var ids: Array[int] = _mochila.obtener_ids()
	if indice < 0 or indice >= ids.size():
		return
	_indice_seleccionado = indice
	_id_seleccionado = ids[indice]
	for i: int in _casillas.size():
		_casillas[i].establecer_seleccionada(i == _indice_seleccionado)
	_refrescar_detalle(ids, _obtener_registros())


func _refrescar_detalle(ids: Array[int], registros: Array) -> void:
	if _indice_seleccionado < 0 or _indice_seleccionado >= ids.size():
		_detalle.mostrar_vacio(ids.is_empty())
		return
	var id: int = ids[_indice_seleccionado]
	var info: Dictionary = _info_residuo(id, registros)
	var en_recicladora: bool = _interaccion_venta != null and _interaccion_venta.tiene_punto_activo()
	var valor: int = TipoAcciones.precio_objeto(id, _interaccion_venta, _residuos_mundo)
	_detalle.mostrar_objeto(id, info["nombre"] as String, info["material"] as TipoDatosMaterial, valor, info["textura"] as Texture2D, en_recicladora)


func _obtener_registros() -> Array:
	return _residuos_mundo.call("obtener_registros") as Array if _residuos_mundo != null else []


func _actualizar_vecinos_foco(ocupadas: int) -> void:
	var cols: int = maxi(1, _cuadricula.columns)
	for i: int in _casillas.size():
		var c: TipoCasilla = _casillas[i]
		c.focus_neighbor_left = c.get_path_to(_casillas[i - 1]) if i > 0 and i < ocupadas and (i % cols) != 0 else NodePath()
		c.focus_neighbor_right = c.get_path_to(_casillas[i + 1]) if i + 1 < ocupadas and ((i + 1) % cols) != 0 else NodePath()
		c.focus_neighbor_top = c.get_path_to(_casillas[i - cols]) if i >= cols and i < ocupadas else NodePath()
		c.focus_neighbor_bottom = c.get_path_to(_casillas[i + cols]) if i + cols < ocupadas else NodePath()


func _info_residuo(id: int, registros: Array) -> Dictionary:
	var datos: TipoDatosResiduo = null
	var mat_datos: TipoDatosMaterial = null
	if id >= 0 and id < registros.size() and _residuos_mundo != null:
		var reg: TipoRegistro = registros[id] as TipoRegistro
		if reg != null:
			datos = _residuos_mundo.call("datos_tipo", reg.tipo) as TipoDatosResiduo
			mat_datos = _catalogo.obtener_por_tipo_residuo(reg.material) if _catalogo != null else null
	return {
		"nombre": datos.nombre_mostrado() if datos != null else "Objeto",
		"material": mat_datos,
		"color": mat_datos.color if mat_datos != null else Color(0.75, 0.75, 0.75, 1.0),
		"textura": Miniaturas.obtener(datos, _catalogo),
	}
