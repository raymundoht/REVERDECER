class_name PanelDetalleInventario
extends PanelContainer
## Muestra el detalle del objeto elegido en la mochila y sus acciones.

signal soltar_solicitado(id_residuo: int)
signal guardar_solicitado(id_residuo: int)
signal vender_solicitado(id_residuo: int)

const Estilos = preload("res://scripts/estilos_inventario.gd")
const TipoDatosMaterial = preload("res://scripts/datos_material.gd")

var _id_actual: int = -1
var _datos_actuales: Dictionary = {}
var _estado_vacio: Label = null
var _bloque_detalle: VBoxContainer = null
var _imagen: TextureRect = null
var _nombre: Label = null
var _punto_material: Panel = null
var _material: Label = null
var _valor: Label = null
var _procesado: Label = null
var _uso: Label = null
var _aviso_recicladora: Label = null
var _boton_soltar: Button = null
var _boton_guardar: Button = null
var _boton_vender: Button = null


func _init() -> void:
	custom_minimum_size = Vector2(304, 0)
	add_theme_stylebox_override("panel", Estilos.panel_interior())
	_construir()
	mostrar_vacio(true)


func mostrar_vacio(mochila_vacia: bool) -> void:
	_id_actual = -1
	_datos_actuales = {}
	_bloque_detalle.visible = false
	_estado_vacio.visible = true
	_estado_vacio.text = (
		"La mochila está vacía.\nRecoge residuos con E para verlos aquí."
		if mochila_vacia
		else "Selecciona un objeto para ver su detalle."
	)


func mostrar_objeto(
	id_residuo: int,
	nombre: String,
	material_datos: TipoDatosMaterial,
	valor_venta: int,
	textura: Texture2D,
	en_recicladora: bool
) -> void:
	_id_actual = id_residuo
	var nombre_mat: String = material_datos.nombre if material_datos != null else "Material"
	var color_mat: Color = material_datos.color if material_datos != null else Color.WHITE
	var procesado_txt: String = material_datos.procesado_en if material_datos != null else ""
	var uso_txt: String = material_datos.descripcion if material_datos != null else ""
	var sufijo: String = "crédito" if valor_venta == 1 else "créditos"
	_estado_vacio.visible = false
	_bloque_detalle.visible = true
	_imagen.texture = textura
	_nombre.text = nombre
	_punto_material.add_theme_stylebox_override("panel", Estilos.barra_color(color_mat, 5))
	_material.text = nombre_mat
	_valor.text = "Valor de venta: %d %s" % [valor_venta, sufijo]
	_procesado.visible = not procesado_txt.is_empty()
	_procesado.text = "Se procesa en: %s" % procesado_txt
	_uso.text = "Para qué sirve: %s" % uso_txt
	_aviso_recicladora.visible = not en_recicladora
	_boton_soltar.disabled = false
	_boton_guardar.disabled = not en_recicladora
	_boton_vender.disabled = not en_recicladora
	_boton_vender.text = "Vender (+%d cr.)" % valor_venta
	_datos_actuales = {
		"id": id_residuo, "nombre": nombre, "material": nombre_mat, "color": color_mat,
		"valor_venta": valor_venta, "procesado_en": procesado_txt, "descripcion": uso_txt,
		"en_recicladora": en_recicladora,
	}


func actualizar_textura(textura: Texture2D) -> void:
	if _id_actual >= 0 and _imagen != null:
		_imagen.texture = textura


func id_actual() -> int: return _id_actual
func datos_actuales() -> Dictionary: return _datos_actuales.duplicate()
func puede_reciclar() -> bool:
	return _id_actual >= 0 and not _boton_guardar.disabled and not _boton_vender.disabled


func _construir() -> void:
	var raiz := VBoxContainer.new()
	raiz.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(raiz)

	_estado_vacio = _etiqueta("", 14, Estilos.COLOR_TEXTO_TENUE, true)
	_estado_vacio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_estado_vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estado_vacio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	raiz.add_child(_estado_vacio)

	_bloque_detalle = VBoxContainer.new()
	_bloque_detalle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bloque_detalle.add_theme_constant_override("separation", 8)
	raiz.add_child(_bloque_detalle)

	_imagen = TextureRect.new()
	_imagen.custom_minimum_size = Vector2(90, 90)
	_imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bloque_detalle.add_child(_imagen)

	_nombre = _etiqueta("", 17, Estilos.COLOR_TEXTO, true)
	_bloque_detalle.add_child(_nombre)

	var fila_mat := HBoxContainer.new()
	fila_mat.add_theme_constant_override("separation", 7)
	_punto_material = Panel.new()
	_punto_material.custom_minimum_size = Vector2(11, 11)
	_punto_material.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_material = _etiqueta("", 13, Estilos.COLOR_TEXTO_SUAVE, false)
	fila_mat.add_child(_punto_material)
	fila_mat.add_child(_material)
	_bloque_detalle.add_child(fila_mat)

	_valor = _etiqueta("", 13, Estilos.COLOR_AMBAR, false)
	_procesado = _etiqueta("", 12, Estilos.COLOR_TEXTO_SUAVE, true)
	_uso = _etiqueta("", 12, Estilos.COLOR_TEXTO, true)
	_aviso_recicladora = _etiqueta("Acércate a la recicladora para guardar o vender", 11, Estilos.COLOR_TEXTO_TENUE, true)
	for nodo: Control in [_valor, _procesado, _uso]:
		_bloque_detalle.add_child(nodo)

	var separador := Control.new()
	separador.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bloque_detalle.add_child(separador)
	_bloque_detalle.add_child(_aviso_recicladora)

	_boton_soltar = _crear_boton("Soltar al suelo", Estilos.COLOR_NARANJA, func() -> void:
		if _id_actual >= 0: soltar_solicitado.emit(_id_actual)
	)
	_bloque_detalle.add_child(_boton_soltar)

	var fila_rec := HBoxContainer.new()
	fila_rec.add_theme_constant_override("separation", 8)
	_boton_guardar = _crear_boton("Guardar", Estilos.COLOR_CIAN, func() -> void:
		if _id_actual >= 0: guardar_solicitado.emit(_id_actual)
	)
	_boton_vender = _crear_boton("Vender", Estilos.COLOR_AMBAR, func() -> void:
		if _id_actual >= 0: vender_solicitado.emit(_id_actual)
	)
	fila_rec.add_child(_boton_guardar)
	fila_rec.add_child(_boton_vender)
	_bloque_detalle.add_child(fila_rec)


func _etiqueta(texto: String, tamano: int, color: Color, envolver: bool) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_color", color)
	if envolver:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _crear_boton(texto: String, acento: Color, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 13)
	Estilos.aplicar_estilo_boton(b, acento, false)
	b.pressed.connect(accion)
	return b
