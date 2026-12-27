extends RefCounted
## Utilidades de verificacion geometrica, visual y de conservacion para prueba_venta.gd.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoDatosPrecios = preload("res://scripts/datos_precios_venta.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const VerifMochila = preload("res://pruebas/verificador_mochila.gd")
const VerifResiduos = preload("res://pruebas/verificador_residuos.gd")


static func invariante_6000(
	mundo: Node3D,
	mochila: Node,
	pinza: Node3D,
	registro_reciclaje: Node,
	escena: SceneTree,
	total_esperado: int = 6000
) -> bool:
	var registros: Array = mundo.call("obtener_registros") as Array
	var vistos: Dictionary = {}
	var ids_mochila: Array = mochila.call("obtener_ids") as Array
	for id: int in ids_mochila:
		if id < 0 or id >= registros.size() or vistos.has(id) or (registros[id] as RefCounted).get("en_suelo") as bool:
			return false
		vistos[id] = true
	var sujetando: bool = pinza.call("esta_sujetando") as bool
	var en_pinza: int = 1 if sujetando else 0
	if sujetando:
		var id_pinza: int = pinza.call("id_sujeto") as int
		if id_pinza < 0 or id_pinza >= registros.size() or vistos.has(id_pinza) or (registros[id_pinza] as RefCounted).get("en_suelo") as bool:
			return false
		vistos[id_pinza] = true
	var ids_vendidos: Array = registro_reciclaje.call("obtener_ids_vendidos") as Array
	for id: int in ids_vendidos:
		if id < 0 or id >= registros.size() or vistos.has(id) or (registros[id] as RefCounted).get("en_suelo") as bool:
			return false
		vistos[id] = true
	if escena.get_nodes_in_group("objetos_recogibles").size() != en_pinza:
		return false
	return VerifMochila.contar_en_suelo(mundo) + ids_mochila.size() + en_pinza + ids_vendidos.size() == total_esperado


static func vendidos_fuera_del_mundo(mundo: Node3D, ids_vendidos: Array) -> bool:
	var registros: Array = mundo.call("obtener_registros") as Array
	for id: int in ids_vendidos:
		var reg: RefCounted = registros[id] as RefCounted
		if (reg.get("en_suelo") as bool) or VerifResiduos.punto_lejano_visible(mundo, reg):
			return false
		for entrada: RefCounted in mundo.call("todos_en_radio", reg.get("posicion") as Vector3, 2.0) as Array:
			if (entrada.get("id") as int) == id:
				return false
	return true


static func precios_y_reutilizable(punto: Node3D, raiz: Node) -> Dictionary:
	var precios: Resource = punto.get("precios") as Resource
	var p_m: int = precios.call("precio_material", TipoDatosResiduo.TipoMaterial.METAL) as int
	var p_v: int = precios.call("precio_material", TipoDatosResiduo.TipoMaterial.VIDRIO) as int
	var p_p: int = precios.call("precio_material", TipoDatosResiduo.TipoMaterial.PLASTICO) as int
	var custom := TipoDatosPrecios.new()
	custom.precio_metal = 5
	custom.precio_vidrio = 3
	custom.precio_plastico = 2
	var copia: Node3D = (load("res://escenas/punto_venta.tscn") as PackedScene).instantiate() as Node3D
	raiz.add_child(copia)
	var reutilizable: bool = copia.is_in_group("puntos_venta") and copia.get_node_or_null("CuerpoVisual") != null
	copia.free()
	return {
		"precios_ok": precios is TipoDatosPrecios and p_m == 2 and p_v == 1 and p_p == 1 and custom.calcular_total({0: 2, 1: 1, 2: 3}) == 19,
		"reutilizable": reutilizable,
	}


static func modelo_punto_venta_valido(punto: Node3D, planeta: Node3D, origen_jugador: Vector3) -> Dictionary:
	var visual: Node3D = punto.get_node_or_null("CuerpoVisual") as Node3D
	var partes_ok: bool = visual != null
	for nombre: String in ["CuerpoCrema", "PlacaPetroleo", "SimboloCian", "LuzAmbar", "InteriorBoca", "TuboCian"]:
		var malla: MeshInstance3D = visual.get_node_or_null(nombre) as MeshInstance3D if visual != null else null
		partes_ok = partes_ok and malla != null and malla.mesh != null
	var centro: Vector3 = planeta.global_position
	var triangulos: int = 0
	var min_y: float = INF
	var max_y: float = -INF
	var min_dist: float = INF
	var radio_relieve: float = planeta.call("radio_en_direccion", punto.global_position - centro) as float
	for nodo: Node in visual.find_children("*", "MeshInstance3D", true, false):
		var instancia: MeshInstance3D = nodo as MeshInstance3D
		if instancia.mesh == null:
			continue
		var caras: PackedVector3Array = instancia.mesh.get_faces()
		triangulos += caras.size() / 3
		for v: Vector3 in caras:
			min_y = minf(min_y, v.y)
			max_y = maxf(max_y, v.y)
			min_dist = minf(min_dist, instancia.to_global(v).distance_to(centro))
	var arriba: Vector3 = (punto.global_position - centro).normalized()
	var hacia_inicio: Vector3 = origen_jugador - punto.global_position
	hacia_inicio -= arriba * hacia_inicio.dot(arriba)
	var colision: StaticBody3D = punto.get_node_or_null("ColisionPuntoVenta") as StaticBody3D
	return {
		"partes": partes_ok,
		"triangulos": triangulos,
		"altura_ok": (max_y - min_y) >= 1.75 and (max_y - min_y) <= 1.95,
		"apoyado": absf(punto.global_position.distance_to(centro) - radio_relieve) < 0.01 and absf(min_dist - radio_relieve) < 0.015 and punto.global_basis.y.dot(arriba) > 0.999,
		"frente_ok": (punto.call("direccion_frente") as Vector3).dot(hacia_inicio.normalized()) > 0.9,
		"colision_sencilla": colision != null and colision.get_child_count() == 1,
	}


static func interfaz_venta_valida(interfaz: Node) -> bool:
	if not VerifMochila.interfaz_sin_bloqueo_raton(interfaz):
		return false
	var panel_mochila: PanelContainer = interfaz.get_node("Raiz/PanelMochila") as PanelContainer
	var panel_creditos: PanelContainer = interfaz.get_node_or_null("Raiz/PanelCreditos") as PanelContainer
	if panel_creditos == null or not panel_creditos.visible:
		return false
	var titulo: Label = panel_creditos.get_node("Contenido/TituloCreditos") as Label
	var fuente: Font = titulo.get_theme_font("font")
	return (
		panel_mochila.get_theme_stylebox("panel") == panel_creditos.get_theme_stylebox("panel")
		and panel_creditos.position.x >= panel_mochila.position.x + panel_mochila.size.x
		and titulo.text == "Créditos"
		and fuente != null and fuente.has_char("é".unicode_at(0))
	)


static func buscar_lote_por_materiales(mundo: Node3D, cantidades: Dictionary) -> Array[RefCounted]:
	var faltan: Dictionary = cantidades.duplicate()
	var resultado: Array[RefCounted] = []
	for reg: RefCounted in mundo.call("obtener_registros") as Array:
		if not (reg.get("en_suelo") as bool):
			continue
		var mat: int = reg.get("material") as int
		var resta: int = faltan.get(mat, 0) as int
		if resta > 0:
			resultado.append(reg)
			faltan[mat] = resta - 1
	return resultado


static func ubicar_jugador(jugador: CharacterBody3D, posicion: Vector3, objetivo: Vector3, centro: Vector3, radio: float) -> void:
	Geometria.colocar_sobre_superficie(jugador, posicion, centro, radio, 0.0, objetivo - posicion)
	jugador.set("_velocidad_tangencial", Vector3.ZERO)
	jugador.velocity = Vector3.ZERO
	jugador.set("_angulo_cuerpo", 0.0)
	(jugador.get_node("Cuerpo") as Node3D).basis = Basis.IDENTITY
	var pivote: Node3D = jugador.get_node("PivoteCamara") as Node3D
	pivote.set("_giro_horizontal", 0.0)
	pivote.call("_aplicar_orientacion")


static func extraer_metros(texto: String) -> int:
	var regex := RegEx.new()
	regex.compile("(\\d+)\\s*m")
	var coincidencia: RegExMatch = regex.search(texto)
	return int(coincidencia.get_string(1)) if coincidencia != null else -1


static func probar_creditos(creditos: Node, interfaz: Node) -> bool:
	var cambios: Array[int] = [0]
	var cb: Callable = func(_s: int, _c: int) -> void: cambios[0] += 1
	creditos.connect("cambiado", cb)
	var ok: bool = (
		not (creditos.call("ingresar", 0) as bool) and not (creditos.call("ingresar", -5) as bool)
		and not (creditos.call("gastar", 10) as bool) and not (creditos.call("gastar", -2) as bool)
		and not (creditos.call("gastar", 0) as bool)
		and (creditos.call("ingresar", 25) as bool) and (creditos.call("saldo") as int) == 25
		and (interfaz.call("texto_creditos") as String) == "25"
		and not (creditos.call("gastar", 26) as bool) and (creditos.call("saldo") as int) == 25
		and (creditos.call("gastar", 25) as bool) and (creditos.call("saldo") as int) == 0
		and (interfaz.call("texto_creditos") as String) == "0"
	)
	creditos.disconnect("cambiado", cb)
	return ok and cambios[0] == 2
