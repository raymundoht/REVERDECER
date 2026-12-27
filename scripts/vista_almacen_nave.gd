class_name VistaAlmacenNave
extends VBoxContainer
## Pestana Nave: muestra los materiales guardados en el almacen desde cualquier sitio.

const Estilos = preload("res://scripts/estilos_inventario.gd")
const TipoAlmacenNave = preload("res://scripts/almacen_nave.gd")
const TipoDatosMaterial = preload("res://scripts/datos_material.gd")

var _almacen: TipoAlmacenNave = null
var _etiqueta_total: Label = null
var _lista: VBoxContainer = null
var _tarjetas: Array[PanelContainer] = []
var _resumen: Dictionary = {}


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	_construir()


func configurar(almacen: TipoAlmacenNave) -> void:
	_almacen = almacen


func refrescar() -> void:
	for hijo: Node in _lista.get_children():
		_lista.remove_child(hijo)
		hijo.queue_free()
	_tarjetas.clear()
	_resumen.clear()
	var total_guardado: int = _almacen.total() if _almacen != null else 0
	_etiqueta_total.text = "Total guardado: %d" % total_guardado
	if _almacen == null:
		return
	for mat: TipoDatosMaterial in _almacen.obtener_materiales():
		var cant: int = _almacen.cantidad(mat.id)
		var tarjeta: PanelContainer = _crear_tarjeta(mat, cant)
		_lista.add_child(tarjeta)
		_tarjetas.append(tarjeta)
		_resumen[mat.id] = {
			"nombre": mat.nombre,
			"cantidad": cant,
			"color": mat.color,
			"procesado_en": mat.procesado_en,
			"descripcion": mat.descripcion,
		}


func enfocar_principal() -> bool:
	if not _tarjetas.is_empty():
		_tarjetas[0].grab_focus()
		return true
	return false


func cantidad_tarjetas() -> int:
	return _tarjetas.size()


func resumen_materiales() -> Dictionary:
	return _resumen.duplicate(true)


func _construir() -> void:
	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation", 12)
	add_child(cabecera)

	var titulo := Label.new()
	titulo.text = "Almacén de la nave"
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo.add_theme_font_size_override("font_size", 15)
	titulo.add_theme_color_override("font_color", Estilos.COLOR_TEXTO)
	cabecera.add_child(titulo)

	_etiqueta_total = Label.new()
	_etiqueta_total.text = "Total guardado: 0"
	_etiqueta_total.add_theme_font_size_override("font_size", 14)
	_etiqueta_total.add_theme_color_override("font_color", Estilos.COLOR_CIAN)
	cabecera.add_child(_etiqueta_total)

	var nota := Label.new()
	nota.text = "Consulta disponible desde cualquier lugar. Guarda materiales junto a la recicladora con G."
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.add_theme_font_size_override("font_size", 12)
	nota.add_theme_color_override("font_color", Estilos.COLOR_TEXTO_TENUE)
	add_child(nota)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)

	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 10)
	scroll.add_child(_lista)


func _crear_tarjeta(mat: TipoDatosMaterial, cant: int) -> PanelContainer:
	var tarjeta := PanelContainer.new()
	tarjeta.focus_mode = Control.FOCUS_ALL
	tarjeta.add_theme_stylebox_override("panel", Estilos.tarjeta_material(false))
	tarjeta.focus_entered.connect(func() -> void:
		tarjeta.add_theme_stylebox_override("panel", Estilos.tarjeta_material(true))
	)
	tarjeta.focus_exited.connect(func() -> void:
		tarjeta.add_theme_stylebox_override("panel", Estilos.tarjeta_material(false))
	)

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	tarjeta.add_child(fila)

	var franja := Panel.new()
	franja.custom_minimum_size = Vector2(7, 56)
	franja.size_flags_vertical = Control.SIZE_EXPAND_FILL
	franja.add_theme_stylebox_override("panel", Estilos.barra_color(mat.color, 4))
	fila.add_child(franja)

	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 3)
	fila.add_child(textos)

	var nombre := Label.new()
	nombre.text = mat.nombre
	nombre.add_theme_font_size_override("font_size", 16)
	nombre.add_theme_color_override("font_color", Estilos.COLOR_TEXTO)
	textos.add_child(nombre)

	if not mat.procesado_en.is_empty():
		var proc := Label.new()
		proc.text = "Se procesa en: %s" % mat.procesado_en
		proc.add_theme_font_size_override("font_size", 12)
		proc.add_theme_color_override("font_color", Estilos.COLOR_TEXTO_SUAVE)
		textos.add_child(proc)

	var desc := Label.new()
	desc.text = mat.descripcion
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Estilos.COLOR_TEXTO_TENUE)
	textos.add_child(desc)

	var bloque_cant := VBoxContainer.new()
	bloque_cant.custom_minimum_size = Vector2(72, 0)
	bloque_cant.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_child(bloque_cant)

	var numero := Label.new()
	numero.text = str(cant)
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	numero.add_theme_font_size_override("font_size", 24)
	numero.add_theme_color_override("font_color", Estilos.COLOR_TEXTO if cant > 0 else Estilos.COLOR_TEXTO_TENUE)
	bloque_cant.add_child(numero)

	var unidad := Label.new()
	unidad.text = "unidad" if cant == 1 else "unidades"
	unidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unidad.add_theme_font_size_override("font_size", 11)
	unidad.add_theme_color_override("font_color", Estilos.COLOR_TEXTO_TENUE)
	bloque_cant.add_child(unidad)

	return tarjeta
