class_name ConstructorVentanaInventario
extends RefCounted
## Construye la jerarquia visual base de la ventana y la pestana Mochila.

const Estilos = preload("res://scripts/estilos_inventario.gd")
const TipoCatalogo = preload("res://scripts/catalogo_materiales.gd")
const TipoDatosMaterial = preload("res://scripts/datos_material.gd")
const TipoPanelDetalle = preload("res://scripts/panel_detalle_inventario.gd")
const TipoVistaMochila = preload("res://scripts/vista_mochila_inventario.gd")
const TipoVistaNave = preload("res://scripts/vista_almacen_nave.gd")


static func crear_etiqueta(
	texto: String,
	tamano: int,
	color: Color,
	envolver: bool = false,
	alineacion: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.horizontal_alignment = alineacion
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	if envolver:
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return etiqueta


static func construir_ventana(anfitrion: CanvasLayer) -> Dictionary:
	var raiz := ColorRect.new()
	raiz.name = "FondoInventario"
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.color = Color(0.03, 0.04, 0.07, 0.54)
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	raiz.visible = false
	anfitrion.add_child(raiz)

	var ventana := PanelContainer.new()
	ventana.name = "PanelVentana"
	ventana.set_anchors_preset(Control.PRESET_CENTER)
	ventana.offset_left = -460.0
	ventana.offset_right = 460.0
	ventana.offset_top = -270.0
	ventana.offset_bottom = 270.0
	ventana.add_theme_stylebox_override("panel", Estilos.panel_ventana())
	raiz.add_child(ventana)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	ventana.add_child(columna)

	var cab: Dictionary = _construir_cabecera(columna)
	var vista_mochila := TipoVistaMochila.new()
	columna.add_child(vista_mochila)

	var vista_nave := TipoVistaNave.new()
	vista_nave.visible = false
	columna.add_child(vista_nave)

	columna.add_child(crear_etiqueta(
		"Flechas / Tab: navegar · Enter: activar · I o Esc: cerrar",
		11, Estilos.COLOR_TEXTO_TENUE, false, HORIZONTAL_ALIGNMENT_CENTER
	))
	return {
		"raiz": raiz, "ventana": ventana,
		"boton_mochila": cab["boton_mochila"], "boton_nave": cab["boton_nave"],
		"boton_cerrar": cab["boton_cerrar"], "aviso_estado": cab["aviso_estado"],
		"texto_estado": cab["texto_estado"], "vista_mochila": vista_mochila,
		"vista_nave": vista_nave,
	}


static func construir_cuerpo_mochila(padre: VBoxContainer) -> Dictionary:
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 14)
	var ocupacion: Label = crear_etiqueta("", 14, Estilos.COLOR_TEXTO)
	var resumen := HBoxContainer.new()
	resumen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resumen.alignment = BoxContainer.ALIGNMENT_END
	resumen.add_theme_constant_override("separation", 12)
	barra.add_child(ocupacion)
	barra.add_child(resumen)
	padre.add_child(barra)

	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 12)
	padre.add_child(cuerpo)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var cuadricula := GridContainer.new()
	cuadricula.columns = 4
	cuadricula.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuadricula.add_theme_constant_override("h_separation", 8)
	cuadricula.add_theme_constant_override("v_separation", 8)
	scroll.add_child(cuadricula)
	cuerpo.add_child(scroll)

	var detalle := TipoPanelDetalle.new()
	cuerpo.add_child(detalle)
	return {"ocupacion": ocupacion, "resumen": resumen, "cuadricula": cuadricula, "detalle": detalle}


static func poblar_resumen_materiales(
	contenedor: HBoxContainer,
	catalogo: TipoCatalogo,
	conteo: Dictionary
) -> void:
	for hijo: Node in contenedor.get_children():
		contenedor.remove_child(hijo)
		hijo.queue_free()
	if catalogo == null:
		return
	for mat: TipoDatosMaterial in catalogo.listar_ordenados():
		if mat.tipo_residuo < 0:
			continue
		var grupo := HBoxContainer.new()
		grupo.add_theme_constant_override("separation", 5)
		var punto := Panel.new()
		punto.custom_minimum_size = Vector2(9, 9)
		punto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		punto.add_theme_stylebox_override("panel", Estilos.barra_color(mat.color, 4))
		var texto: Label = crear_etiqueta(
			"%s: %d" % [mat.nombre, conteo.get(mat.tipo_residuo, 0) as int],
			12, Estilos.COLOR_TEXTO_SUAVE
		)
		grupo.add_child(punto)
		grupo.add_child(texto)
		contenedor.add_child(grupo)


static func _construir_cabecera(padre: VBoxContainer) -> Dictionary:
	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation", 10)
	padre.add_child(cabecera)
	cabecera.add_child(crear_etiqueta("Inventario", 19, Estilos.COLOR_TEXTO))

	var boton_mochila := Button.new()
	boton_mochila.text = "Mochila"
	boton_mochila.add_theme_font_size_override("font_size", 14)
	cabecera.add_child(boton_mochila)

	var boton_nave := Button.new()
	boton_nave.text = "Nave"
	boton_nave.add_theme_font_size_override("font_size", 14)
	cabecera.add_child(boton_nave)

	var relleno := Control.new()
	relleno.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(relleno)

	var aviso_estado := PanelContainer.new()
	aviso_estado.visible = false
	aviso_estado.add_theme_stylebox_override("panel", Estilos.aviso_inline(Estilos.COLOR_CIAN))
	var texto_estado: Label = crear_etiqueta("", 12, Estilos.COLOR_TEXTO)
	aviso_estado.add_child(texto_estado)
	cabecera.add_child(aviso_estado)

	var boton_cerrar := Button.new()
	boton_cerrar.text = "Cerrar (Esc)"
	boton_cerrar.add_theme_font_size_override("font_size", 13)
	Estilos.aplicar_estilo_boton(boton_cerrar, Estilos.COLOR_BORDE_BASE, false)
	cabecera.add_child(boton_cerrar)
	return {
		"boton_mochila": boton_mochila, "boton_nave": boton_nave,
		"boton_cerrar": boton_cerrar, "aviso_estado": aviso_estado,
		"texto_estado": texto_estado,
	}
