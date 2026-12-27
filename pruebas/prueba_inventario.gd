extends SceneTree
## Prueba automatica del inventario (Mochila y Almacen de la nave), I/Esc y G.
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_inventario.gd

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoDatosMochila = preload("res://scripts/datos_mochila.gd")
const Verif = preload("res://pruebas/verificador_inventario.gd")
const VerifMochila = preload("res://pruebas/verificador_mochila.gd")
const VerifVenta = preload("res://pruebas/verificador_venta.gd")
const VerifRelieve = preload("res://pruebas/verificador_relieve.gd")

var _fallos: int = 0
var _centro := Vector3.ZERO
var _radio: float = 358.0
var _n: Dictionary = {}


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = (load("res://escenas/principal.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	await _esperar(4)
	_n = Verif.recolectar_nodos(escena)
	_centro = (_n["planeta"] as Node3D).global_position
	_radio = (_n["planeta"] as Node3D).get("radio") as float
	_comprobar("acciones inventario (I) y guardar_material (G) con device -1", VerifMochila.accion_tecla_valida("inventario", KEY_I) and VerifMochila.accion_tecla_valida("guardar_material", KEY_G))
	_comprobar("existen VentanaInventario y AlmacenNave y ayuda muestra I sin G lejos", _n["ventana"] != null and _n["almacen"] != null and VerifMochila.interfaz_sin_bloqueo_raton(_n["interfaz"]) and (_n["interfaz"].call("ayuda_inventario_visible") as bool) and not (_n["interfaz"].call("ayuda_guardar_visible") as bool))
	if _n["ventana"] == null or _n["almacen"] == null:
		_terminar()
		return
	await _probar_abrir_cerrar_y_bloqueo()
	await _probar_casillas_detalle_y_soltar_medio()
	await _probar_guardar_y_vender_recicladora()
	await _probar_almacen_lejos_y_40()
	await _probar_acciones_rapidas()
	await _probar_soltar_en_ladera()
	_terminar()


func _probar_abrir_cerrar_y_bloqueo() -> void:
	await _recoger_lote(VerifVenta.buscar_lote_por_materiales(_n["mundo"], {0: 2, 1: 1, 2: 1}))
	await _ubicar_en_punto(Vector3(0.0, 0.0, -1.8))
	var ayuda_g: bool = (_n["interfaz"].call("ayuda_guardar_visible") as bool) and (_n["interfaz"].call("texto_interaccion") as String).contains("G  Guardar")
	var frente: RefCounted = VerifVenta.buscar_lote_por_materiales(_n["mundo"], {0: 1})[0]
	VerifMochila.colocar_delante(_n["mundo"], frente, _n["jugador"], _n["planeta"], 1.0)
	await _esperar(2)
	await _pulsar(KEY_I)
	var bloq: Node = _n["ventana"].call("bloqueador")
	var abierta: bool = (_n["ventana"].call("esta_abierta") as bool) and not paused and (bloq.call("esta_bloqueado") as bool) and (bloq.call("ultimo_modo_raton") as int) == Input.MOUSE_MODE_VISIBLE
	var pos_0: Vector3 = (_n["jugador"] as Node3D).global_position
	var giro_0: float = _n["pivote"].get("_giro_horizontal") as float
	var zoom_0: float = _n["pivote"].get("nivel_zoom_objetivo") as float
	await _mantener(KEY_W, 16)
	Verif.enviar_raton_y_rueda()
	for tecla: Key in [KEY_E, KEY_Q, KEY_F, KEY_G]:
		await _pulsar(tecla)
	var bloq_ok: bool = pos_0.distance_to((_n["jugador"] as Node3D).global_position) < 0.001 and is_equal_approx(giro_0, _n["pivote"].get("_giro_horizontal") as float) and is_equal_approx(zoom_0, _n["pivote"].get("nivel_zoom_objetivo") as float) and (_n["mochila"].call("cantidad") as int) == 4 and (_n["creditos"].call("saldo") as int) == 0 and (_n["almacen"].call("total") as int) == 0 and (frente.get("en_suelo") as bool)
	var id_0: int = _n["ventana"].call("vista_mochila").call("id_seleccionado") as int
	await _pulsar(KEY_RIGHT)
	var teclado_ok: bool = (_n["ventana"].call("vista_mochila").call("id_seleccionado") as int) != id_0
	await _pulsar(KEY_ESCAPE)
	var cerrada_esc: bool = not (_n["ventana"].call("esta_abierta") as bool) and not (bloq.call("esta_bloqueado") as bool) and (bloq.call("ultimo_modo_raton") as int) == Input.MOUSE_MODE_CAPTURED
	Verif.enviar_raton_y_rueda()
	await _mantener(KEY_W, 16)
	var rec_ok: bool = pos_0.distance_to((_n["jugador"] as Node3D).global_position) > 0.7 and not is_equal_approx(zoom_0, _n["pivote"].get("nivel_zoom_objetivo") as float)
	await _pulsar(KEY_I)
	var reabre: bool = (_n["ventana"].call("esta_abierta") as bool) and Verif.ventana_cabe_y_acentos(_n["ventana"])
	var mini_ok: bool = Verif.miniaturas_y_cache_validos(_n["mundo"], _n["ventana"], _n["almacen"].get("catalogo") as Resource)
	await _pulsar(KEY_I)
	_comprobar("I abre/cierra, Esc cierra sin soltar raton, teclado navega y cabe en 1152x648", abierta and cerrada_esc and reabre and not (_n["ventana"].call("esta_abierta") as bool) and teclado_ok and ayuda_g)
	_comprobar("bloquea personaje, camara y E/Q/F/G al abrir y los recupera al cerrar", bloq_ok and rec_ok and _invariante())
	_comprobar("miniaturas de los 9 residuos cacheadas con respaldo headless y sin SubViewport", mini_ok)


func _probar_casillas_detalle_y_soltar_medio() -> void:
	await _ubicar_lejos(25.0)
	var bidon: RefCounted = VerifMochila.buscar_por_nombre(_n["mundo"], "Bidon con asa")
	if not (_n["mochila"].call("contiene", bidon.get("id") as int) as bool):
		await _recoger_lote([bidon])
	var ids_ini: Array = _n["mochila"].call("obtener_ids") as Array
	await _pulsar(KEY_I)
	var vista: Node = _n["ventana"].call("vista_mochila")
	var cas_ok: bool = Verif.casillas_coinciden(_n["ventana"], _n["mochila"], _n["mundo"])
	vista.call("seleccionar_casilla", 2)
	var id_m: int = ids_ini[2] as int
	var det_ok: bool = Verif.detalle_valido(_n["ventana"], _n["mundo"], id_m) and not (vista.call("puede_reciclar_seleccionado") as bool)
	var no_lejos: bool = not ((_n["ventana"].call("guardar_seleccionado") as Dictionary).get("guardado", false) as bool) and not ((_n["ventana"].call("vender_seleccionado") as Dictionary).get("vendido", false) as bool)
	var solto: bool = _n["ventana"].call("soltar_seleccionado") as bool
	await VerifMochila.esperar_asentado(self, _n["mundo"], id_m)
	var ids_esp: Array = ids_ini.duplicate()
	ids_esp.remove_at(2)
	var tras_ok: bool = Verif.apoyado_en_suelo(_n["mundo"], id_m, _n["planeta"]) and (_n["mochila"].call("obtener_ids") as Array) == ids_esp and Verif.casillas_coinciden(_n["ventana"], _n["mochila"], _n["mundo"])
	await _pulsar(KEY_ESCAPE)
	_comprobar("casillas iguales al contenido, vacias distintas y detalle con valor y uso", cas_ok and det_ok and no_lejos)
	_comprobar("soltar objeto concreto del medio lo devuelve apoyado, conserva orden y 6000", solto and tras_ok and _invariante())


func _probar_guardar_y_vender_recicladora() -> void:
	await _ubicar_en_punto(Vector3(0.0, 0.0, -1.8))
	var ids: Array = _n["mochila"].call("obtener_ids") as Array
	await _pulsar(KEY_I)
	var vista: Node = _n["ventana"].call("vista_mochila")
	vista.call("seleccionar_casilla", 1)
	var id_g: int = ids[1] as int
	var mat_g: int = ((_n["mundo"].call("obtener_registros") as Array)[id_g] as RefCounted).get("material") as int
	var g1_ok: bool = ((_n["ventana"].call("guardar_seleccionado") as Dictionary).get("guardado", false) as bool) and (_n["almacen"].call("cantidad_por_tipo", mat_g) as int) == 1 and (_n["registro"].call("esta_guardado", id_g) as bool) and not (_n["registro"].call("esta_vendido", id_g) as bool) and Verif.retirado_fuera_mundo(_n["mundo"], id_g) and (_n["creditos"].call("saldo") as int) == 0 and _invariante()
	vista.call("seleccionar_casilla", 0)
	var id_v: int = _n["mochila"].call("obtener_ids")[0] as int
	var mat_v: int = ((_n["mundo"].call("obtener_registros") as Array)[id_v] as RefCounted).get("material") as int
	var v1_ok: bool = ((_n["ventana"].call("vender_seleccionado") as Dictionary).get("vendido", false) as bool) and (_n["creditos"].call("saldo") as int) == (2 if mat_v == 0 else 1) and (_n["registro"].call("esta_vendido", id_v) as bool) and not (_n["registro"].call("esta_guardado", id_v) as bool) and Verif.retirado_fuera_mundo(_n["mundo"], id_v) and _invariante()
	await _pulsar(KEY_ESCAPE)
	var resto: int = _n["mochila"].call("cantidad") as int
	var saldo_0: int = _n["creditos"].call("saldo") as int
	await _pulsar(KEY_G)
	var toast_g: bool = (_n["interfaz"].call("aviso_venta_visible") as bool) and (_n["interfaz"].call("texto_aviso_venta") as String).contains("nave")
	await _pulsar(KEY_G)
	var vacia_g: bool = (_n["interfaz"].call("texto_aviso_venta") as String).contains("nada que guardar")
	var limp: float = _n["registro"].call("porcentaje_limpieza", 6000) as float
	_comprobar("desde la ventana junto a la recicladora guarda uno y vende uno", g1_ok and v1_ok)
	_comprobar("G guarda toda la mochila con aviso breve y cuenta para limpieza y 6000", (_n["mochila"].call("esta_vacia") as bool) and (_n["almacen"].call("total") as int) == 1 + resto and (_n["creditos"].call("saldo") as int) == saldo_0 and toast_g and vacia_g and is_equal_approx(limp, float(_n["registro"].call("total_retirados") as int) / 60.0) and _invariante())


func _probar_almacen_lejos_y_40() -> void:
	await _ubicar_lejos(45.0)
	await _pulsar(KEY_I)
	_n["ventana"].call("seleccionar_pestana", &"nave")
	var nave_ok: bool = Verif.nave_coincide(_n["ventana"], _n["almacen"])
	_n["ventana"].call("seleccionar_pestana", &"mochila")
	await _pulsar(KEY_ESCAPE)
	_comprobar("pestana Nave accesible desde lejos con almacen por material y ampliable por Resource", nave_ok and Verif.probar_extensibilidad(_n["almacen"], _n["ventana"]) and _invariante())
	var orig: Resource = _n["mochila"].get("datos") as Resource
	var grande := TipoDatosMochila.new()
	grande.capacidad = 40
	_n["mochila"].set("datos", grande)
	for reg: RefCounted in VerifVenta.buscar_lote_por_materiales(_n["mundo"], {0: 9, 1: 8, 2: 8}):
		_n["mundo"].call("retirar", reg.get("id") as int)
		_n["mochila"].call("agregar", reg.get("id") as int)
	await _pulsar(KEY_I)
	var vista: Node = _n["ventana"].call("vista_mochila")
	var ok_40: bool = (vista.call("cantidad_casillas") as int) == 40 and Verif.casillas_coinciden(_n["ventana"], _n["mochila"], _n["mundo"]) and (vista.call("seleccionar_casilla", 24) as bool)
	vista.call("seleccionar_casilla", 18)
	var solto_18: bool = (_n["ventana"].call("soltar_seleccionado") as bool) and (_n["mochila"].call("cantidad") as int) == 24 and Verif.casillas_coinciden(_n["ventana"], _n["mochila"], _n["mundo"])
	await _pulsar(KEY_ESCAPE)
	await _ubicar_en_punto(Vector3(0.0, 0.0, -1.8))
	await _pulsar(KEY_G)
	_n["mochila"].set("datos", orig)
	_comprobar("funciona con 40 casillas, seleccion mas alla de 12 y soltado intermedio", ok_40 and solto_18 and (_n["mochila"].call("esta_vacia") as bool) and _invariante())


func _probar_acciones_rapidas() -> void:
	await _recoger_lote(VerifVenta.buscar_lote_por_materiales(_n["mundo"], {0: 2, 1: 2, 2: 2}))
	await _ubicar_en_punto(Vector3(0.0, 0.0, -1.8))
	var doble: bool = Verif.probar_doble_accion_mismo_id(_n["jugador"], _n["mochila"], _n["planeta"], _n["mundo"], _n["interaccion"])
	var ok: bool = doble and _invariante()
	var extras: Array[RefCounted] = VerifVenta.buscar_lote_por_materiales(_n["mundo"], {1: 2})
	for idx: int in 2:
		VerifMochila.colocar_delante(_n["mundo"], extras[idx], _n["jugador"], _n["planeta"], 1.0)
		await _esperar(2)
		await _mantener(KEY_E, 1)
		await _mantener(KEY_G if idx == 0 else KEY_I, 1)
		var id_recogido: int = _n["pinza"].call("id_sujeto") as int
		ok = ok and id_recogido >= 0 and (_n["pinza"].call("esta_sujetando") as bool if idx == 0 else (_n["ventana"].call("esta_abierta") as bool)) and _invariante()
		await _esperar(18)
		ok = ok and (_n["mochila"].call("contiene", id_recogido) as bool) and _invariante()
	ok = ok and Verif.casillas_coinciden(_n["ventana"], _n["mochila"], _n["mundo"])
	for tecla: Key in [KEY_I, KEY_I, KEY_ESCAPE, KEY_I, KEY_ESCAPE, KEY_G, KEY_G, KEY_F, KEY_G]:
		_tecla(tecla, true)
		ok = ok and _invariante()
		await _esperar(1)
		_tecla(tecla, false)
		ok = ok and _invariante()
	await _esperar(4)
	_comprobar("acciones muy rapidas (I/Esc/G/F/E, doble accion y objeto en vuelo) suman 6000", ok and not (_n["ventana"].call("esta_abierta") as bool) and not (_n["ventana"].call("bloqueador").call("esta_bloqueado") as bool) and (_n["mochila"].call("esta_vacia") as bool) and _invariante())


func _probar_soltar_en_ladera() -> void:
	var planeta: Node3D = _n["planeta"] as Node3D
	var mundo: Node3D = _n["mundo"] as Node3D
	var objetivo: RefCounted = null
	for reg: RefCounted in mundo.call("obtener_registros") as Array:
		if not (reg.get("en_suelo") as bool) or (reg.get("tipo") as int) != 0:
			continue
		var pos: Vector3 = reg.get("posicion") as Vector3
		var muestra: Dictionary = planeta.call("muestrear_superficie", pos) as Dictionary
		var normal: Vector3 = muestra["normal"] as Vector3
		if (reg.get("orientacion") as Basis).y.normalized().dot(normal) > 0.98:
			objetivo = reg
			break
	if objetivo == null:
		_comprobar("soltar desde el inventario en ladera (>15°) apoya a <5 cm y alinea con la normal del relieve", false)
		return
	await _recoger_lote([objetivo])
	var jugador: CharacterBody3D = _n["jugador"] as CharacterBody3D
	jugador.call("establecer_en_vertical", VerifRelieve.buscar_direccion(planeta, "ladera"))
	await _esperar(2)
	await _pulsar(KEY_I)
	var ventana: Node = _n["ventana"]
	var vista: Node = ventana.call("vista_mochila")
	var ids_antes: Array = _n["mochila"].call("obtener_ids") as Array
	var id_s: int = ids_antes[0] as int
	var sel_ok: bool = (vista.call("seleccionar_casilla", 0) as bool)
	var solto: bool = (ventana.call("soltar_seleccionado") as bool) and sel_ok
	await VerifMochila.esperar_asentado(self, mundo, id_s)
	await _pulsar(KEY_ESCAPE)
	var reg: RefCounted = (mundo.call("obtener_registros") as Array)[id_s] as RefCounted
	var pos: Vector3 = reg.get("posicion") as Vector3
	var datos: Resource = mundo.call("datos_tipo", reg.get("tipo") as int) as Resource
	var alt: float = datos.get("altura_apoyo") as float
	var muestra: Dictionary = planeta.call("muestrear_superficie", pos) as Dictionary
	var normal: Vector3 = muestra["normal"] as Vector3
	var apoyo: Vector3 = pos.normalized() * (muestra["radio"] as float)
	var pendiente: float = rad_to_deg(acos(clampf(normal.dot(pos.normalized()), -1.0, 1.0)))
	var apoyado: bool = (reg.get("en_suelo") as bool) and solto and absf((pos - apoyo).dot(normal) - alt) < 0.05
	var alineado: bool = (reg.get("orientacion") as Basis).y.normalized().dot(normal) > 0.98
	_comprobar("soltar desde el inventario en ladera (>15°) apoya a <5 cm y alinea con la normal del relieve", apoyado and alineado and pendiente > 15.0 and _invariante())


func _ubicar_en_punto(local_pos: Vector3) -> void:
	VerifVenta.ubicar_jugador(_n["jugador"], Geometria.proyectar((_n["punto"] as Node3D).to_global(local_pos), _centro, _radio, 0.0), (_n["punto"] as Node3D).global_position, _centro, _radio)
	await _esperar(2)
func _ubicar_lejos(dist: float) -> void:
	VerifVenta.ubicar_jugador(_n["jugador"], Geometria.desplazar_sobre_superficie((_n["punto"] as Node3D).global_position, Vector3.LEFT * dist, _centro, _radio), (_n["punto"] as Node3D).global_position, _centro, _radio)
	await _esperar(2)
func _recoger_lote(lote: Array[RefCounted]) -> void:
	VerifMochila.apartar_zona(_n["mundo"], (_n["jugador"] as Node3D).global_position, 5.0, _n["planeta"])
	for i: int in lote.size(): VerifMochila.colocar_delante(_n["mundo"], lote[i], _n["jugador"], _n["planeta"], 0.8 + float(i) * 0.06)
	await _esperar(2)
	for _i: int in lote.size():
		await _mantener(KEY_E, 2)
		await _esperar(16)
func _invariante() -> bool: return Verif.invariante_6000(_n["mundo"], _n["mochila"], _n["pinza"], _n["registro"], _n["almacen"], self)
func _pulsar(tecla: Key) -> void: await _mantener(tecla, 2)
func _mantener(tecla: Key, cuadros: int) -> void:
	_tecla(tecla, true); await _esperar(cuadros); _tecla(tecla, false); await _esperar(2)
func _tecla(tecla: Key, pulsada: bool) -> void:
	var ev := InputEventKey.new(); ev.keycode = tecla; ev.physical_keycode = tecla; ev.pressed = pulsada; Input.parse_input_event(ev)
func _esperar(cuadros: int) -> void:
	for _c: int in cuadros: await physics_frame
func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre); if not correcto: _fallos += 1
func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos); quit(_fallos)
