class_name CasillaInventario
extends Button
## Casilla individual de la cuadricula de mochila (ocupada o vacia).

signal elegida(indice: int)

const Estilos = preload("res://scripts/estilos_inventario.gd")

var _indice: int = -1
var _id_residuo: int = -1
var _nombre: String = ""
var _color_material: Color = Color(0.7, 0.7, 0.7, 1.0)
var _seleccionada: bool = false

var _franja_color: Panel = null
var _imagen: TextureRect = null
var _etiqueta: Label = null


func _init() -> void:
	custom_minimum_size = Vector2(126, 118)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	_construir_contenido()
	pressed.connect(_al_pulsar)
	focus_entered.connect(_al_enfocar)


func configurar_vacia(indice: int) -> void:
	_indice = indice
	_id_residuo = -1
	_nombre = ""
	_seleccionada = false
	disabled = true
	focus_mode = Control.FOCUS_NONE
	_franja_color.visible = false
	_imagen.texture = null
	_imagen.visible = false
	_etiqueta.text = "Vacío"
	_etiqueta.add_theme_color_override("font_color", Estilos.COLOR_TEXTO_TENUE)
	_etiqueta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var estilo: StyleBoxFlat = Estilos.casilla_vacia()
	add_theme_stylebox_override("normal", estilo)
	add_theme_stylebox_override("disabled", estilo)
	add_theme_stylebox_override("hover", estilo)
	add_theme_stylebox_override("pressed", estilo)
	add_theme_stylebox_override("focus", estilo)


func configurar_objeto(
	indice: int,
	id_residuo: int,
	nombre: String,
	color_mat: Color,
	textura: Texture2D,
	seleccionada: bool
) -> void:
	_indice = indice
	_id_residuo = id_residuo
	_nombre = nombre
	_color_material = color_mat
	_seleccionada = seleccionada
	disabled = false
	focus_mode = Control.FOCUS_ALL
	_franja_color.visible = true
	_franja_color.add_theme_stylebox_override("panel", Estilos.barra_color(color_mat, 3))
	_imagen.visible = true
	_imagen.texture = textura
	_etiqueta.text = nombre
	_etiqueta.add_theme_color_override("font_color", Estilos.COLOR_TEXTO)
	_etiqueta.size_flags_vertical = Control.SIZE_SHRINK_END
	_etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_aplicar_estilos_ocupada()


func establecer_seleccionada(seleccionada: bool) -> void:
	if esta_vacia() or _seleccionada == seleccionada:
		return
	_seleccionada = seleccionada
	_aplicar_estilos_ocupada()


func actualizar_textura(textura: Texture2D) -> void:
	if not esta_vacia() and _imagen != null:
		_imagen.texture = textura


func indice_casilla() -> int:
	return _indice


func id_residuo() -> int:
	return _id_residuo


func esta_vacia() -> bool:
	return _id_residuo < 0


func nombre_mostrado() -> String:
	return _nombre


func color_material() -> Color:
	return _color_material


func textura_mostrada() -> Texture2D:
	return _imagen.texture if _imagen != null else null


func esta_seleccionada() -> bool:
	return _seleccionada


func _construir_contenido() -> void:
	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margen.add_theme_constant_override("margin_left", 6)
	margen.add_theme_constant_override("margin_right", 6)
	margen.add_theme_constant_override("margin_top", 5)
	margen.add_theme_constant_override("margin_bottom", 5)
	add_child(margen)

	var caja := VBoxContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_constant_override("separation", 4)
	margen.add_child(caja)

	_franja_color = Panel.new()
	_franja_color.custom_minimum_size = Vector2(0, 5)
	_franja_color.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(_franja_color)

	_imagen = TextureRect.new()
	_imagen.custom_minimum_size = Vector2(56, 56)
	_imagen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(_imagen)

	_etiqueta = Label.new()
	_etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etiqueta.max_lines_visible = 2
	_etiqueta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_etiqueta.add_theme_font_size_override("font_size", 11)
	_etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(_etiqueta)


func _aplicar_estilos_ocupada() -> void:
	add_theme_stylebox_override("normal", Estilos.casilla_ocupada(_color_material, _seleccionada, false))
	add_theme_stylebox_override("hover", Estilos.casilla_ocupada(_color_material, _seleccionada, true))
	add_theme_stylebox_override("pressed", Estilos.casilla_ocupada(_color_material, true, true))
	add_theme_stylebox_override("focus", Estilos.casilla_ocupada(_color_material, true, true))


func _al_pulsar() -> void:
	if not esta_vacia():
		elegida.emit(_indice)


func _al_enfocar() -> void:
	if not esta_vacia():
		elegida.emit(_indice)
