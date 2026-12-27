class_name EstilosInventario
extends RefCounted
## Fabrica de estilos oscuros redondeados coherentes con la interfaz actual.

const COLOR_TEXTO := Color(0.98, 0.96, 0.93, 1.0)
const COLOR_TEXTO_SUAVE := Color(0.86, 0.82, 0.78, 1.0)
const COLOR_TEXTO_TENUE := Color(0.62, 0.60, 0.58, 1.0)
const COLOR_CIAN := Color(0.224, 0.898, 0.961, 1.0)
const COLOR_AMBAR := Color(1.0, 0.722, 0.188, 1.0)
const COLOR_NARANJA := Color(0.91, 0.52, 0.20, 1.0)
const COLOR_BORDE_BASE := Color(0.95, 0.87, 0.76, 0.34)


static func caja(
	fondo: Color,
	borde: Color,
	grosor: int = 1,
	radio: int = 10,
	margen_h: float = 12.0,
	margen_v: float = 10.0
) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.border_width_left = grosor
	s.border_width_top = grosor
	s.border_width_right = grosor
	s.border_width_bottom = grosor
	s.corner_radius_top_left = radio
	s.corner_radius_top_right = radio
	s.corner_radius_bottom_right = radio
	s.corner_radius_bottom_left = radio
	s.content_margin_left = margen_h
	s.content_margin_top = margen_v
	s.content_margin_right = margen_h
	s.content_margin_bottom = margen_v
	return s


static func panel_ventana() -> StyleBoxFlat:
	return caja(Color(0.08, 0.10, 0.14, 0.95), Color(0.95, 0.87, 0.76, 0.42), 1, 12, 18.0, 16.0)


static func panel_interior() -> StyleBoxFlat:
	return caja(Color(0.10, 0.13, 0.18, 0.92), Color(0.95, 0.87, 0.76, 0.22), 1, 10, 14.0, 12.0)


static func tarjeta_material(resaltada: bool = false) -> StyleBoxFlat:
	var borde: Color = COLOR_CIAN if resaltada else Color(0.95, 0.87, 0.76, 0.24)
	var fondo: Color = Color(0.13, 0.18, 0.24, 0.96) if resaltada else Color(0.11, 0.14, 0.19, 0.92)
	return caja(fondo, borde, 2 if resaltada else 1, 9, 12.0, 10.0)


static func casilla_vacia() -> StyleBoxFlat:
	return caja(Color(0.06, 0.08, 0.11, 0.56), Color(0.95, 0.87, 0.76, 0.10), 1, 8, 6.0, 6.0)


static func casilla_ocupada(color_mat: Color, seleccionada: bool, sobre: bool) -> StyleBoxFlat:
	var fondo: Color = Color(0.12, 0.21, 0.25, 0.98) if seleccionada else (
		Color(0.16, 0.19, 0.26, 0.96) if sobre else Color(0.12, 0.15, 0.20, 0.92)
	)
	var borde: Color = COLOR_CIAN if seleccionada else (
		color_mat.lightened(0.25) if sobre else Color(color_mat.r, color_mat.g, color_mat.b, 0.55)
	)
	return caja(fondo, borde, 2 if seleccionada else 1, 8, 6.0, 6.0)


static func aplicar_estilo_boton(boton: Button, acento: Color, activo: bool = false) -> void:
	var fondo_n: Color = Color(acento.r * 0.22, acento.g * 0.28, acento.b * 0.30, 0.95) if activo else Color(0.12, 0.15, 0.21, 0.92)
	var borde_n: Color = Color(acento.r, acento.g, acento.b, 0.92 if activo else 0.55)
	var fondo_h: Color = Color(0.16, 0.21, 0.28, 0.98)
	var borde_h: Color = Color(acento.r, acento.g, acento.b, 0.98)
	var fondo_d: Color = Color(0.08, 0.10, 0.14, 0.52)
	var borde_d: Color = Color(0.95, 0.87, 0.76, 0.14)
	boton.add_theme_stylebox_override("normal", caja(fondo_n, borde_n, 2 if activo else 1, 8, 12.0, 7.0))
	boton.add_theme_stylebox_override("hover", caja(fondo_h, borde_h, 2, 8, 12.0, 7.0))
	boton.add_theme_stylebox_override("pressed", caja(fondo_n.darkened(0.12), borde_h, 2, 8, 12.0, 7.0))
	boton.add_theme_stylebox_override("focus", caja(fondo_h, COLOR_CIAN, 2, 8, 12.0, 7.0))
	boton.add_theme_stylebox_override("disabled", caja(fondo_d, borde_d, 1, 8, 12.0, 7.0))
	boton.add_theme_color_override("font_color", COLOR_TEXTO)
	boton.add_theme_color_override("font_hover_color", COLOR_TEXTO)
	boton.add_theme_color_override("font_pressed_color", COLOR_TEXTO)
	boton.add_theme_color_override("font_focus_color", COLOR_TEXTO)
	boton.add_theme_color_override("font_disabled_color", COLOR_TEXTO_TENUE)


static func barra_color(color: Color, radio: int = 4) -> StyleBoxFlat:
	return caja(color, Color(0.0, 0.0, 0.0, 0.0), 0, radio, 0.0, 0.0)


static func aviso_inline(acento: Color) -> StyleBoxFlat:
	return caja(Color(0.08, 0.16, 0.19, 0.95), Color(acento.r, acento.g, acento.b, 0.88), 1, 7, 10.0, 4.0)
