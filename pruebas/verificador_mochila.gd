extends RefCounted
## Utilidades de verificacion para prueba_mochila.gd.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")


static func contar_en_suelo(mundo: Node3D) -> int:
	var total: int = 0
	for registro: RefCounted in mundo.call("obtener_registros") as Array:
		if registro.get("en_suelo") as bool:
			total += 1
	return total


static func contar_en_movimiento(mundo: Node3D) -> int:
	var arbol: SceneTree = mundo.get_tree() if mundo != null else null
	var gestor: Node3D = arbol.get_first_node_in_group("gestor_residuos_sueltos") as Node3D if arbol != null else null
	if gestor == null:
		return 0
	return gestor.call("contar_en_movimiento") as int
static func esperar_asentado(arbol: SceneTree, mundo: Node3D, id: int, max_cuadros: int = 250) -> bool:
	var registros: Array = mundo.call("obtener_registros") as Array
	for _cuadro: int in max_cuadros:
		if (registros[id] as RefCounted).get("en_suelo") as bool:
			return true
		await arbol.physics_frame
	return (registros[id] as RefCounted).get("en_suelo") as bool
static func esperar_sin_movimiento(arbol: SceneTree, mundo: Node3D, max_cuadros: int = 250) -> bool:
	for _cuadro: int in max_cuadros:
		if contar_en_movimiento(mundo) == 0:
			return true
		await arbol.physics_frame
	return contar_en_movimiento(mundo) == 0


static func invariante_conservacion(
	mundo: Node3D,
	mochila: Node,
	pinza: Node3D,
	escena: SceneTree,
	total_esperado: int = 6000
) -> bool:
	var registros: Array = mundo.call("obtener_registros") as Array
	var ids_mochila: Array = mochila.call("obtener_ids") as Array
	var vistos: Dictionary = {}
	for id: int in ids_mochila:
		if id < 0 or id >= registros.size() or vistos.has(id):
			return false
		if (registros[id] as RefCounted).get("en_suelo") as bool:
			return false
		vistos[id] = true
	var sujetando: bool = pinza.call("esta_sujetando") as bool
	var id_pinza: int = pinza.call("id_sujeto") as int
	var en_pinza: int = 1 if sujetando else 0
	if sujetando:
		if id_pinza < 0 or id_pinza >= registros.size() or vistos.has(id_pinza):
			return false
		if (registros[id_pinza] as RefCounted).get("en_suelo") as bool:
			return false
	if escena.get_nodes_in_group("objetos_recogibles").size() != en_pinza:
		return false
	return contar_en_suelo(mundo) + ids_mochila.size() + en_pinza + contar_en_movimiento(mundo) == total_esperado


static func interfaz_sin_bloqueo_raton(interfaz: Node) -> bool:
	var controles: Array[Node] = interfaz.find_children("*", "Control", true, false)
	if controles.is_empty():
		return false
	for nodo: Node in controles:
		if (nodo as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			return false
	return true


static func interfaz_coincide(interfaz: Node, mochila: Node) -> bool:
	var cantidad: int = mochila.call("cantidad") as int
	var capacidad: int = mochila.call("capacidad") as int
	var conteo: Dictionary = mochila.call("conteo_por_material") as Dictionary
	var barra: ProgressBar = interfaz.get_node("Raiz/PanelMochila/Contenido/BarraLlenado") as ProgressBar
	var metal: Label = interfaz.get_node("Raiz/PanelMochila/Contenido/Materiales/GrupoMetal/ContadorMetal") as Label
	var vidrio: Label = interfaz.get_node("Raiz/PanelMochila/Contenido/Materiales/GrupoVidrio/ContadorVidrio") as Label
	var plastico: Label = interfaz.get_node("Raiz/PanelMochila/Contenido/Materiales/GrupoPlastico/ContadorPlastico") as Label
	return (
		(interfaz.call("texto_contador") as String) == "%d/%d" % [cantidad, capacidad]
		and is_equal_approx(barra.value, float(cantidad))
		and is_equal_approx(barra.max_value, float(capacidad))
		and metal.text == str(conteo[TipoDatosResiduo.TipoMaterial.METAL])
		and vidrio.text == str(conteo[TipoDatosResiduo.TipoMaterial.VIDRIO])
		and plastico.text == str(conteo[TipoDatosResiduo.TipoMaterial.PLASTICO])
	)


static func interfaz_textos_y_acentos(interfaz: Node) -> bool:
	var etiqueta: Label = interfaz.get_node(
		"Raiz/PanelMochila/Contenido/Materiales/GrupoPlastico/EtiquetaPlastico"
	) as Label
	var ayuda: Control = interfaz.get_node("Raiz/AyudaControles") as Control
	var fuente: Font = etiqueta.get_theme_font("font")
	var admite_acento: bool = fuente != null and fuente.has_char("á".unicode_at(0))
	return etiqueta.text == "Plástico" and admite_acento and ayuda.visible


static func accion_tecla_valida(accion: String, tecla_esperada: Key) -> bool:
	if not InputMap.has_action(accion):
		return false
	for evento: InputEvent in InputMap.action_get_events(accion):
		if evento is InputEventKey:
			var tecla: InputEventKey = evento as InputEventKey
			if tecla.physical_keycode == tecla_esperada and tecla.device == -1:
				return true
	return false


static func mochila_visual_completa(jugador: Node3D) -> bool:
	var visual: Node3D = jugador.get_node_or_null("Cuerpo/MochilaVisual") as Node3D
	if visual == null or not visual.visible:
		return false
	if not visual.find_children("*", "CollisionShape3D", true, false).is_empty():
		return false
	for nombre: String in [
		"CajaPrincipal", "BloqueIzquierdo", "BloqueDerecho", "LuzSuperior",
		"HojaIzquierda", "HojaDerecha", "RolloInferior", "CorreaIzquierda", "CorreaDerecha"
	]:
		if visual.get_node_or_null(nombre) == null:
			return false
	return true


static func apartar_zona(mundo: Node3D, centro: Vector3, radio_zona: float, planeta: Node3D) -> void:
	var destino_base: Vector3 = Geometria.vertical(-centro, Vector3.ZERO)
	if destino_base.is_zero_approx():
		destino_base = Vector3.RIGHT
	var normal_dest: Vector3 = planeta.call("normal_en_direccion", destino_base) as Vector3
	for cercano: RefCounted in mundo.call("todos_en_radio", centro, radio_zona) as Array:
		var id: int = cercano.get("id") as int
		var datos: Resource = mundo.call("datos_tipo", cercano.get("tipo") as int) as Resource
		var altura: float = datos.get("altura_apoyo") as float
		var orientacion: Basis = cercano.get("orientacion") as Basis
		var normal_orig: Vector3 = planeta.call("normal_en_direccion", cercano.get("posicion") as Vector3) as Vector3
		var nueva_ori: Basis = Geometria.transportar_marco(
			orientacion, normal_orig, normal_dest
		).scaled_local(orientacion.get_scale())
		var pos_dest: Vector3 = planeta.call("punto_superficie", destino_base, altura) as Vector3
		mundo.call("devolver_al_suelo", id, pos_dest, nueva_ori)


static func colocar_delante(
	mundo: Node3D,
	registro: RefCounted,
	jugador: Node3D,
	planeta: Node3D,
	distancia: float
) -> void:
	var radio: float = planeta.get("radio") as float
	var datos: Resource = mundo.call("datos_tipo", registro.get("tipo") as int) as Resource
	var altura: float = datos.get("altura_apoyo") as float
	var frente: Vector3 = -jugador.get_node("Cuerpo").global_basis.z
	var superficie_esf: Vector3 = Geometria.desplazar_sobre_superficie(
		jugador.global_position, frente * distancia, Vector3.ZERO, radio
	)
	var dir_dest: Vector3 = superficie_esf.normalized()
	var normal_dest: Vector3 = planeta.call("normal_en_direccion", dir_dest) as Vector3
	var normal_orig: Vector3 = planeta.call("normal_en_direccion", registro.get("posicion") as Vector3) as Vector3
	var orientacion_previa: Basis = registro.get("orientacion") as Basis
	var postura: Basis = Geometria.transportar_marco(
		orientacion_previa, normal_orig, normal_dest
	).scaled_local(orientacion_previa.get_scale())
	var pos_dest: Vector3 = planeta.call("punto_superficie", dir_dest, altura) as Vector3
	mundo.call("devolver_al_suelo", registro.get("id") as int, pos_dest, postura)


static func buscar_por_nombre(mundo: Node3D, nombre_buscado: String) -> RefCounted:
	for reg: RefCounted in mundo.call("obtener_registros") as Array:
		var datos: Resource = mundo.call("datos_tipo", reg.get("tipo") as int) as Resource
		if (datos.get("nombre") as String) == nombre_buscado:
			return reg
	return null


static func postura_abajo_valida(
	mundo: Node3D,
	registro: RefCounted,
	planeta: Node3D,
	tumbado: bool
) -> bool:
	var pos: Vector3 = registro.get("posicion") as Vector3
	var alt: float = (mundo.call("datos_tipo", registro.get("tipo") as int) as Resource).get("altura_apoyo") as float
	var dir: Vector3 = pos.normalized()
	var muestra: Dictionary = planeta.call("muestrear_superficie", dir) as Dictionary
	var normal: Vector3 = muestra["normal"] as Vector3
	var apoyo: Vector3 = dir * (muestra["radio"] as float)
	if absf((pos - apoyo).dot(normal) - alt) >= 0.01 or dir.dot(Vector3.DOWN) <= 0.99:
		return false
	var eje_y: Vector3 = (registro.get("orientacion") as Basis).y.normalized()
	return absf(eje_y.dot(normal)) < 0.2 if tumbado else eje_y.dot(normal) > 0.95

