extends SceneTree
## Prueba automatica de la mochila de 12 objetos, Q y su interfaz.
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_mochila.gd

const TipoDatosMochila = preload("res://scripts/datos_mochila.gd")
const Verif = preload("res://pruebas/verificador_mochila.gd")

var _fallos: int = 0
var _cambios: int = 0
var _avisos_llena: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = (load("res://escenas/principal.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	await _esperar(3)

	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	var pinza: Node3D = jugador.get_node("Cuerpo/Pinza") as Node3D
	var mochila: Node = jugador.get_node_or_null("Mochila")
	var interfaz: Node = jugador.get_node_or_null("InterfazJuego")
	var mundo: Node3D = escena.get_node("ResiduosMundo") as Node3D
	_comprobar("existe la mochila con Resource de 12", mochila != null and mochila.get("datos") is TipoDatosMochila and (mochila.call("capacidad") as int) == 12)
	_comprobar("existe la mochila visual provisional sin colision", Verif.mochila_visual_completa(jugador))
	_comprobar("soltar_objeto usa tecla Q con device -1", Verif.accion_tecla_valida("soltar_objeto", KEY_Q))
	_comprobar("la interfaz existe, no bloquea el raton y muestra datos iniciales", interfaz != null and Verif.interfaz_sin_bloqueo_raton(interfaz) and Verif.interfaz_coincide(interfaz, mochila) and not (interfaz.call("aviso_llena_visible") as bool))
	if mochila == null or interfaz == null:
		_terminar()
		return
	_comprobar("la interfaz admite acentos y muestra ayuda E y Q", Verif.interfaz_textos_y_acentos(interfaz))

	mochila.connect("cambiada", func() -> void: _cambios += 1)
	mochila.connect("llena", func() -> void: _avisos_llena += 1)
	_probar_capacidad_configurable(mochila, interfaz)
	await _probar_movimiento_durante_animacion(mundo, jugador, pinza, mochila, planeta)
	await _probar_llenar_rechazar_y_sacar(mundo, jugador, pinza, mochila, interfaz, planeta)
	await _probar_pulsaciones_rapidas_y_vaciar(mundo, jugador, pinza, mochila, interfaz, planeta)
	await _probar_cara_inferior(mundo, jugador, pinza, mochila, interfaz, planeta)
	_terminar()


func _probar_capacidad_configurable(mochila: Node, interfaz: Node) -> void:
	var original: Resource = mochila.get("datos") as Resource
	var mejorada := TipoDatosMochila.new()
	mejorada.capacidad = 40
	mochila.set("datos", mejorada)
	var ok_40: bool = (mochila.call("capacidad") as int) == 40 and (interfaz.call("texto_contador") as String) == "0/40"
	mochila.set("datos", original)
	_comprobar("la capacidad es configurable por Resource (12 -> 40)", ok_40 and (mochila.call("capacidad") as int) == 12 and (interfaz.call("texto_contador") as String) == "0/12")


func _probar_movimiento_durante_animacion(mundo: Node3D, jugador: CharacterBody3D, pinza: Node3D, mochila: Node, planeta: Node3D) -> void:
	jugador.call("establecer_en_vertical", Vector3.UP)
	await _esperar(2)
	Verif.apartar_zona(mundo, jugador.global_position, 5.0, planeta)
	Verif.colocar_delante(mundo, (mundo.call("obtener_registros") as Array)[0] as RefCounted, jugador, planeta, 1.1)
	var pos_antes: Vector3 = jugador.global_position
	_tecla(KEY_E, true)
	await _esperar(1)
	_tecla(KEY_E, false)
	var sujetando_al_inicio: bool = pinza.call("esta_sujetando") as bool
	_tecla(KEY_W, true)
	await _esperar(18)
	_tecla(KEY_W, false)
	_comprobar("la animacion de 0.25 s no bloquea el movimiento", sujetando_al_inicio and pos_antes.distance_to(jugador.global_position) > 1.0 and (mochila.call("cantidad") as int) == 1 and Verif.invariante_conservacion(mundo, mochila, pinza, self))
	await _pulsar(KEY_Q)
	await Verif.esperar_sin_movimiento(self, mundo)


func _probar_llenar_rechazar_y_sacar(mundo: Node3D, jugador: CharacterBody3D, pinza: Node3D, mochila: Node, interfaz: Node, planeta: Node3D) -> void:
	jugador.call("establecer_en_vertical", Vector3.UP)
	await _esperar(2)
	Verif.apartar_zona(mundo, jugador.global_position, 5.0, planeta)
	var registros: Array = mundo.call("obtener_registros") as Array
	var lote: Array[RefCounted] = []
	for indice: int in 13:
		var reg: RefCounted = registros[indice] as RefCounted
		lote.append(reg)
		Verif.colocar_delante(mundo, reg, jugador, planeta, 0.75 + float(indice) * 0.08)
	await _esperar(2)
	_cambios = 0
	_avisos_llena = 0
	var orden_recogido: Array[int] = []
	var conteo_esperado: Dictionary = {0: 0, 1: 0, 2: 0}
	var conservacion_ok: bool = true
	for _paso: int in 12:
		await _pulsar(KEY_E)
		var id_actual: int = pinza.call("id_sujeto") as int
		conservacion_ok = conservacion_ok and Verif.invariante_conservacion(mundo, mochila, pinza, self)
		await _esperar(16)
		orden_recogido.append(id_actual)
		var mat: int = (registros[id_actual] as RefCounted).get("material") as int
		conteo_esperado[mat] = (conteo_esperado[mat] as int) + 1
		conservacion_ok = conservacion_ok and Verif.invariante_conservacion(mundo, mochila, pinza, self) and Verif.interfaz_coincide(interfaz, mochila)
	_comprobar("llena hasta 12, emite senales y refleja conteos en interfaz", (mochila.call("cantidad") as int) == 12 and (mochila.call("esta_llena") as bool) and _cambios >= 12 and _avisos_llena == 1 and (mochila.call("conteo_por_material") as Dictionary) == conteo_esperado and Verif.interfaz_coincide(interfaz, mochila) and (interfaz.call("aviso_llena_visible") as bool) and conservacion_ok)

	await _esperar(120)
	var aviso_se_oculta: bool = not (interfaz.call("aviso_llena_visible") as bool)
	var restante: RefCounted = lote.filter(func(r: RefCounted) -> bool: return r.get("en_suelo") as bool)[0]
	await _pulsar(KEY_E)
	_comprobar("rechaza el objeto 13 y vuelve a avisar brevemente", aviso_se_oculta and (restante.get("en_suelo") as bool) and (mochila.call("cantidad") as int) == 12 and not (pinza.call("esta_sujetando") as bool) and _avisos_llena == 2 and (interfaz.call("aviso_llena_visible") as bool) and Verif.invariante_conservacion(mundo, mochila, pinza, self))

	var orden_ok: bool = true
	for indice: int in range(orden_recogido.size() - 1, -1, -1):
		await _pulsar(KEY_Q)
		var reg: RefCounted = registros[orden_recogido[indice]] as RefCounted
		await Verif.esperar_asentado(self, mundo, reg.get("id") as int)
		var altura: float = (mundo.call("datos_tipo", reg.get("tipo") as int) as Resource).get("altura_apoyo") as float
		var pos_r: Vector3 = reg.get("posicion") as Vector3
		var muestra: Dictionary = planeta.call("muestrear_superficie", pos_r) as Dictionary
		var apoyo: Vector3 = pos_r.normalized() * (muestra["radio"] as float)
		orden_ok = orden_ok and (reg.get("en_suelo") as bool) and absf((pos_r - apoyo).dot(muestra["normal"] as Vector3) - altura) < 0.01 and Verif.invariante_conservacion(mundo, mochila, pinza, self) and Verif.interfaz_coincide(interfaz, mochila)
	await _pulsar(KEY_Q)
	_comprobar("Q saca los 12 en orden LIFO apoyados y actualiza la interfaz", orden_ok and (mochila.call("esta_vacia") as bool) and Verif.invariante_conservacion(mundo, mochila, pinza, self))


func _probar_pulsaciones_rapidas_y_vaciar(mundo: Node3D, jugador: CharacterBody3D, pinza: Node3D, mochila: Node, interfaz: Node, planeta: Node3D) -> void:
	Verif.apartar_zona(mundo, jugador.global_position, 5.0, planeta)
	var registros: Array = mundo.call("obtener_registros") as Array
	for indice: int in 16:
		Verif.colocar_delante(mundo, registros[20 + indice] as RefCounted, jugador, planeta, 0.8 + float(indice) * 0.05)
	await _esperar(1)
	var rafaga: Array[Key] = []
	for _i: int in 20:
		rafaga.append(KEY_E)
	rafaga.append_array([KEY_Q, KEY_E, KEY_Q, KEY_Q, KEY_E, KEY_E, KEY_Q, KEY_E, KEY_Q, KEY_E, KEY_Q, KEY_Q])
	var siempre_6000: bool = true
	for tecla: Key in rafaga:
		_tecla(tecla, true)
		siempre_6000 = siempre_6000 and Verif.invariante_conservacion(mundo, mochila, pinza, self)
		await _esperar(1)
		_tecla(tecla, false)
		siempre_6000 = siempre_6000 and Verif.invariante_conservacion(mundo, mochila, pinza, self)
	await _esperar(20)
	siempre_6000 = siempre_6000 and Verif.invariante_conservacion(mundo, mochila, pinza, self) and Verif.interfaz_coincide(interfaz, mochila)
	_comprobar("pulsaciones rapidas de E y Q mantienen suelo + mochila + pinza = 6000 siempre", siempre_6000 and (mochila.call("cantidad") as int) > 0)

	var antes_vaciar: Array = mochila.call("obtener_ids") as Array
	var vaciados: Array = mochila.call("vaciar") as Array
	var vaciar_ok: bool = vaciados == antes_vaciar and (mochila.call("esta_vacia") as bool) and Verif.interfaz_coincide(interfaz, mochila)
	for id: int in vaciados:
		var reg: RefCounted = registros[id] as RefCounted
		mundo.call("devolver_al_suelo", id, reg.get("posicion") as Vector3, reg.get("orientacion") as Basis)
	_comprobar("vaciar devuelve los ids, limpia la mochila y actualiza interfaz", vaciar_ok and Verif.invariante_conservacion(mundo, mochila, pinza, self))


func _probar_cara_inferior(mundo: Node3D, jugador: CharacterBody3D, pinza: Node3D, mochila: Node, interfaz: Node, planeta: Node3D) -> void:
	await Verif.esperar_sin_movimiento(self, mundo)
	jugador.call("establecer_en_vertical", Vector3.DOWN)
	await _esperar(2)
	Verif.apartar_zona(mundo, jugador.global_position, 5.0, planeta)
	var de_pie: RefCounted = Verif.buscar_por_nombre(mundo, "Botella de vidrio")
	var tumbado: RefCounted = Verif.buscar_por_nombre(mundo, "Lata azul aplastada")
	Verif.colocar_delante(mundo, de_pie, jugador, planeta, 0.95)
	Verif.colocar_delante(mundo, tumbado, jugador, planeta, 1.35)
	await _esperar(2)
	for _k: int in 2:
		await _pulsar(KEY_E)
		await _esperar(16)
	var recogidos_abajo: bool = (mochila.call("cantidad") as int) == 2 and Verif.interfaz_coincide(interfaz, mochila) and Verif.invariante_conservacion(mundo, mochila, pinza, self)
	await _pulsar(KEY_Q)
	await Verif.esperar_asentado(self, mundo, tumbado.get("id") as int)
	var primero_tumbado: bool = (tumbado.get("en_suelo") as bool) and not (de_pie.get("en_suelo") as bool)
	await _pulsar(KEY_Q)
	await Verif.esperar_asentado(self, mundo, de_pie.get("id") as int)
	_comprobar("funciona en la cara inferior con orden, apoyo y postura", recogidos_abajo and primero_tumbado and Verif.postura_abajo_valida(mundo, de_pie, planeta, false) and Verif.postura_abajo_valida(mundo, tumbado, planeta, true) and (mochila.call("esta_vacia") as bool) and Verif.interfaz_coincide(interfaz, mochila) and Verif.invariante_conservacion(mundo, mochila, pinza, self))


func _pulsar(tecla: Key) -> void:
	_tecla(tecla, true)
	await _esperar(2)
	_tecla(tecla, false)
	await _esperar(2)


func _tecla(tecla: Key, pulsada: bool) -> void:
	var evento := InputEventKey.new()
	evento.physical_keycode = tecla
	evento.pressed = pulsada
	Input.parse_input_event(evento)


func _esperar(cuadros: int) -> void:
	for cuadro: int in cuadros:
		await physics_frame


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto:
		_fallos += 1


func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)
