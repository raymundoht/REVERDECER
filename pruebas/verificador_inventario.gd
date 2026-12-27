extends RefCounted
## Utilidades de verificacion para prueba_inventario.gd.

const Acciones = preload("res://scripts/acciones_inventario.gd")
const Miniaturas = preload("res://scripts/generador_miniaturas_residuos.gd")
const TipoDatosMaterial = preload("res://scripts/datos_material.gd")
const VerifMochila = preload("res://pruebas/verificador_mochila.gd")
const VerifResiduos = preload("res://pruebas/verificador_residuos.gd")


static func recolectar_nodos(escena: Node) -> Dictionary:
	var jugador: Node = escena.get_node("Jugador")
	return {
		"planeta": escena.get_node("Planeta"), "jugador": jugador,
		"pivote": jugador.get_node("PivoteCamara"), "pinza": jugador.get_node("Cuerpo/Pinza"),
		"mochila": jugador.get_node("Mochila"), "creditos": jugador.get_node("Creditos"),
		"interaccion": jugador.get_node("InteraccionVenta"), "interfaz": jugador.get_node("InterfazJuego"),
		"ventana": jugador.get_node_or_null("VentanaInventario"), "mundo": escena.get_node("ResiduosMundo"),
		"registro": escena.get_node("RegistroReciclaje"), "almacen": escena.get_node_or_null("AlmacenNave"),
		"punto": (escena.get_node("Nave").call("punto_venta") as Marker3D).get_node("Recicladora"),
	}


static func enviar_raton_y_rueda() -> void:
	var mov := InputEventMouseMotion.new()
	mov.screen_relative = Vector2(200.0, 40.0)
	Input.parse_input_event(mov)
	var rueda := InputEventMouseButton.new()
	rueda.button_index = MOUSE_BUTTON_WHEEL_DOWN
	rueda.pressed = true
	Input.parse_input_event(rueda)


static func invariante_6000(mundo: Node3D, mochila: Node, pinza: Node3D, registro: Node, almacen_nave: Node, escena: SceneTree, total_esperado: int = 6000) -> bool:
	var registros: Array = mundo.call("obtener_registros") as Array
	var vistos: Dictionary = {}
	var ids_mochila: Array = mochila.call("obtener_ids") as Array
	for id: int in ids_mochila:
		if not _registrar_unico(id, registros, vistos):
			return false
	var sujetando: bool = pinza.call("esta_sujetando") as bool
	var en_pinza: int = 1 if sujetando else 0
	if sujetando and not _registrar_unico(pinza.call("id_sujeto") as int, registros, vistos):
		return false
	var ids_vendidos: Array = registro.call("obtener_ids_vendidos") as Array
	for id: int in ids_vendidos:
		if not _registrar_unico(id, registros, vistos):
			return false
	var ids_guardados: Array = registro.call("obtener_ids_guardados") as Array
	for id: int in ids_guardados:
		if not _registrar_unico(id, registros, vistos):
			return false
	if escena.get_nodes_in_group("objetos_recogibles").size() != en_pinza:
		return false
	if (almacen_nave.call("total") as int) < ids_guardados.size():
		return false
	return VerifMochila.contar_en_suelo(mundo) + en_pinza + ids_mochila.size() + ids_vendidos.size() + ids_guardados.size() + VerifMochila.contar_en_movimiento(mundo) == total_esperado


static func casillas_coinciden(ventana: Node, mochila: Node, mundo: Node3D) -> bool:
	var casillas: Array = ventana.call("vista_mochila").call("casillas") as Array
	var ids: Array = mochila.call("obtener_ids") as Array
	var capacidad: int = mochila.call("capacidad") as int
	if casillas.size() != capacidad:
		return false
	var registros: Array = mundo.call("obtener_registros") as Array
	var estilo_ocupada: StyleBox = null
	var estilo_vacia: StyleBox = null
	for i: int in capacidad:
		var c: Control = casillas[i] as Control
		if i < ids.size():
			var id: int = ids[i] as int
			var reg: RefCounted = registros[id] as RefCounted
			var datos: Resource = mundo.call("datos_tipo", reg.get("tipo") as int) as Resource
			if (c.call("esta_vacia") as bool) or (c.call("id_residuo") as int) != id:
				return false
			if (c.call("nombre_mostrado") as String) != (datos.call("nombre_mostrado") as String) or (c.call("textura_mostrada") as Texture2D) == null:
				return false
			estilo_ocupada = estilo_ocupada if estilo_ocupada != null else c.get_theme_stylebox("normal")
		else:
			if not (c.call("esta_vacia") as bool) or (c.call("id_residuo") as int) != -1:
				return false
			estilo_vacia = estilo_vacia if estilo_vacia != null else c.get_theme_stylebox("normal")
	return estilo_ocupada == null or estilo_vacia == null or (estilo_ocupada as StyleBoxFlat).bg_color != (estilo_vacia as StyleBoxFlat).bg_color


static func miniaturas_y_cache_validos(mundo: Node3D, ventana: Node, catalogo: Resource) -> bool:
	if not ventana.find_children("*", "SubViewport", true, false).is_empty():
		return false
	var vistos: Dictionary = {}
	for tipo: int in 9:
		var datos: Resource = mundo.call("datos_tipo", tipo) as Resource
		var tex_a: Texture2D = Miniaturas.obtener(datos, catalogo)
		var tex_b: Texture2D = Miniaturas.obtener(datos, catalogo)
		if tex_a == null or tex_a != tex_b or not Miniaturas.tiene_en_cache(datos) or tex_a.get_width() <= 0:
			return false
		vistos[tex_a.get_rid()] = true
	return vistos.size() == 9


static func detalle_valido(ventana: Node, mundo: Node3D, id_esperado: int) -> bool:
	var det: Dictionary = ventana.call("vista_mochila").call("detalle_actual") as Dictionary
	var reg: RefCounted = (mundo.call("obtener_registros") as Array)[id_esperado] as RefCounted
	var datos: Resource = mundo.call("datos_tipo", reg.get("tipo") as int) as Resource
	var mat: int = reg.get("material") as int
	var precio: int = 2 if mat == 0 else 1
	return (
		(det.get("id", -1) as int) == id_esperado
		and (det.get("nombre", "") as String) == (datos.call("nombre_mostrado") as String)
		and (det.get("material", "") as String) == ["Metal", "Vidrio", "Plástico"][mat]
		and (det.get("valor_venta", -1) as int) == precio
		and (det.get("descripcion", "") as String).to_lower().contains(["casco", "ventanas", "sellos"][mat])
	)


static func probar_extensibilidad(almacen: Node, ventana: Node) -> bool:
	var original: Resource = almacen.get("catalogo") as Resource
	var copia: Resource = original.duplicate()
	var mats: Array[Resource] = (original.get("materiales") as Array).duplicate()
	for entrada: Array in [
		[&"electronica", "Electrónica", Color(0.32, 0.56, 0.96, 1.0), "Cobre y circuitos", "Robots y computadora.", 4],
		[&"placas_metal", "Placas de metal", Color(0.75, 0.72, 0.68, 1.0), "", "Casco de la nave.", 5],
	]:
		var m := TipoDatosMaterial.new()
		m.id = entrada[0] as StringName
		m.nombre = entrada[1] as String
		m.color = entrada[2] as Color
		m.procesado_en = entrada[3] as String
		m.descripcion = entrada[4] as String
		m.orden = entrada[5] as int
		mats.append(m)
	copia.set("materiales", mats)
	almacen.set("catalogo", copia)
	almacen.call("agregar", &"electronica", 3)
	almacen.call("agregar", &"placas_metal", 2)
	ventana.call("abrir")
	ventana.call("seleccionar_pestana", &"nave")
	var res: Dictionary = ventana.call("vista_nave").call("resumen_materiales") as Dictionary
	var ok: bool = res.has(&"electronica") and (res[&"electronica"]["cantidad"] as int) == 3 and res.has(&"placas_metal") and (res[&"placas_metal"]["cantidad"] as int) == 2 and (ventana.call("vista_nave").call("cantidad_tarjetas") as int) == 5
	almacen.call("retirar", &"electronica", 3)
	almacen.call("retirar", &"placas_metal", 2)
	almacen.set("catalogo", original)
	ventana.call("seleccionar_pestana", &"mochila")
	ventana.call("cerrar")
	return ok


static func probar_doble_accion_mismo_id(jugador: Node3D, mochila: Node, planeta: Node3D, mundo: Node3D, inter: Node) -> bool:
	var ids: Array = mochila.call("obtener_ids") as Array
	if ids.size() < 3:
		return false
	var s1: bool = Acciones.soltar_objeto(ids[0] as int, jugador, mochila, planeta, mundo)
	var s2: bool = Acciones.soltar_objeto(ids[0] as int, jugador, mochila, planeta, mundo)
	var g1: bool = Acciones.guardar_objeto(ids[1] as int, inter).get("guardado", false) as bool
	var g2: bool = Acciones.guardar_objeto(ids[1] as int, inter).get("guardado", false) as bool
	var v1: bool = Acciones.vender_objeto(ids[2] as int, inter).get("vendido", false) as bool
	var v2: bool = Acciones.vender_objeto(ids[2] as int, inter).get("vendido", false) as bool
	return s1 and not s2 and g1 and not g2 and v1 and not v2


static func ventana_cabe_y_acentos(ventana: Node) -> bool:
	var panel: Control = ventana.call("panel_ventana") as Control
	var tam: Vector2 = panel.size
	var fuente: Font = panel.get_theme_font("font", "Label")
	return tam.x <= 1152.0 and tam.y <= 648.0 and tam.x >= 700.0 and tam.y >= 420.0 and fuente != null and fuente.has_char("ó".unicode_at(0)) and fuente.has_char("á".unicode_at(0))


static func apoyado_en_suelo(mundo: Node3D, id: int, planeta: Node3D) -> bool:
	var reg: RefCounted = (mundo.call("obtener_registros") as Array)[id] as RefCounted
	var alt: float = (mundo.call("datos_tipo", reg.get("tipo") as int) as Resource).get("altura_apoyo") as float
	var pos: Vector3 = reg.get("posicion") as Vector3
	var muestra: Dictionary = planeta.call("muestrear_superficie", pos) as Dictionary
	var normal: Vector3 = muestra["normal"] as Vector3
	var apoyo: Vector3 = pos.normalized() * (muestra["radio"] as float)
	return (reg.get("en_suelo") as bool) and absf((pos - apoyo).dot(normal) - alt) < 0.01


static func nave_coincide(ventana: Node, almacen: Node) -> bool:
	var res: Dictionary = ventana.call("vista_nave").call("resumen_materiales") as Dictionary
	return (
		(ventana.call("pestana_activa") as StringName) == &"nave"
		and (res[&"metal"]["cantidad"] as int) == (almacen.call("cantidad", &"metal") as int)
		and (res[&"vidrio"]["cantidad"] as int) == (almacen.call("cantidad", &"vidrio") as int)
		and (res[&"plastico"]["cantidad"] as int) == (almacen.call("cantidad", &"plastico") as int)
	)


static func retirado_fuera_mundo(mundo: Node3D, id: int) -> bool:
	var reg: RefCounted = (mundo.call("obtener_registros") as Array)[id] as RefCounted
	return not (reg.get("en_suelo") as bool) and not VerifResiduos.punto_lejano_visible(mundo, reg)


static func _registrar_unico(id: int, registros: Array, vistos: Dictionary) -> bool:
	if id < 0 or id >= registros.size() or vistos.has(id) or (registros[id] as RefCounted).get("en_suelo") as bool:
		return false
	vistos[id] = true
	return true
