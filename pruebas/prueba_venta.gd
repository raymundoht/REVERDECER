extends SceneTree
## Prueba automatica de venta en la nave, creditos, precios e interfaz.
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_venta.gd

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const VerifMochila = preload("res://pruebas/verificador_mochila.gd")
const Verif = preload("res://pruebas/verificador_venta.gd")

var _fallos: int = 0
var _cambios: int = 0
var _centro := Vector3.ZERO
var _radio: float = 358.0
var _planeta: Node3D = null
var _jugador: CharacterBody3D = null
var _pinza: Node3D = null
var _mochila: Node = null
var _creditos: Node = null
var _interfaz: Node = null
var _mundo: Node3D = null
var _nave: Node3D = null
var _registro: Node = null
var _punto: Node3D = null


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = (load("res://escenas/principal.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	await _esperar(4)
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	_planeta = planeta
	_centro = planeta.global_position
	_radio = planeta.get("radio") as float
	_jugador = escena.get_node("Jugador") as CharacterBody3D
	_pinza = _jugador.get_node("Cuerpo/Pinza") as Node3D
	_mochila = _jugador.get_node("Mochila")
	_creditos = _jugador.get_node_or_null("Creditos")
	_interfaz = _jugador.get_node("InterfazJuego")
	_mundo = escena.get_node("ResiduosMundo") as Node3D
	_nave = escena.get_node("Nave") as Node3D
	_registro = escena.get_node_or_null("RegistroReciclaje")
	var marcador: Marker3D = _nave.call("punto_venta") as Marker3D
	_punto = marcador.get_node_or_null("Recicladora") as Node3D if marcador != null else null
	_comprobar("accion interactuar usa tecla F con device -1", VerifMochila.accion_tecla_valida("interactuar", KEY_F))
	_comprobar("existen Creditos, RegistroReciclaje y PuntoVenta en la nave", _creditos != null and _registro != null and _punto != null and _punto.is_in_group("puntos_venta"))
	if _creditos == null or _registro == null or _punto == null:
		_terminar()
		return
	_creditos.connect("cambiado", func(_s: int, _c: int) -> void: _cambios += 1)
	var py: Dictionary = Verif.precios_y_reutilizable(_punto, root)
	_comprobar("precios en Resource: metal 2, vidrio 1, plastico 1 y configurables", py["precios_ok"] as bool)
	_comprobar("el punto de venta es una escena reutilizable", py["reutilizable"] as bool)
	var info: Dictionary = Verif.modelo_punto_venta_valido(_punto, _planeta, _centro + Vector3.UP * _radio)
	_comprobar("modelo provisional de 1.85 m, <1500 tris (%d), apoyado y orientado" % (info["triangulos"] as int), (info["partes"] as bool) and (info["triangulos"] as int) > 50 and (info["triangulos"] as int) < 1500 and (info["altura_ok"] as bool) and (info["apoyado"] as bool) and (info["frente_ok"] as bool) and (info["colision_sencilla"] as bool))
	_comprobar("interfaz muestra creditos junto a la mochila, con acentos y sin bloquear raton", Verif.interfaz_venta_valida(_interfaz) and (_interfaz.call("texto_creditos") as String) == "0")
	_comprobar("creditos: ingresar, gastar, rechaza sin saldo, nunca negativo y emite senal", Verif.probar_creditos(_creditos, _interfaz))
	await _revisar_venta_y_alcance()
	await _revisar_doble_y_animacion()
	await _revisar_llena_y_controles()
	await _revisar_colision_y_acceso()
	_terminar()


func _revisar_venta_y_alcance() -> void:
	await _recoger_lote(Verif.buscar_lote_por_materiales(_mundo, {0: 3, 1: 2, 2: 1}))
	await _ubicar_en_punto(Vector3(0.0, 0.0, -5.0))
	var oculto_lejos: bool = not (_interfaz.call("aviso_interaccion_visible") as bool)
	await _mantener(KEY_F, 2)
	_comprobar("fuera de alcance no muestra aviso ni vende", oculto_lejos and (_mochila.call("cantidad") as int) == 6 and (_creditos.call("saldo") as int) == 0 and _invariante())
	await _ubicar_en_punto(Vector3(0.0, 0.0, -1.8))
	var mostrado: int = _interfaz.call("total_interaccion_mostrado") as int
	var texto_aviso: String = _interfaz.call("texto_interaccion") as String
	var ids_antes: Array = _mochila.call("obtener_ids") as Array
	await _mantener(KEY_F, 2)
	var toast_ok: bool = (_interfaz.call("aviso_venta_visible") as bool) and (_interfaz.call("texto_aviso_venta") as String) == "+9 créditos"
	await _esperar(120)
	_comprobar("al acercarse muestra 'F  Vender', total mostrado igual al recibido y aviso breve", (_interfaz.call("aviso_interaccion_visible") as bool) and texto_aviso.begins_with("F  Vender") and mostrado == 9 and (_creditos.call("saldo") as int) == 9 and (_interfaz.call("texto_creditos") as String) == "9" and toast_ok and not (_interfaz.call("aviso_venta_visible") as bool) and (_mochila.call("esta_vacia") as bool))
	_comprobar("lo vendido sale del mundo para siempre y se cuenta por material", (_registro.call("total_vendidos") as int) == 6 and (_registro.call("vendidos_por_material") as Dictionary) == {0: 3, 1: 2, 2: 1} and (_registro.call("porcentaje_limpieza", 6000) as float) > 0.0 and Verif.vendidos_fuera_del_mundo(_mundo, ids_antes) and _invariante())
	_cambios = 0
	var texto_vacia: String = _interfaz.call("texto_interaccion") as String
	await _mantener(KEY_F, 2)
	_comprobar("con la mochila vacia indica que no hay nada que vender y no suma creditos", texto_vacia.contains("nada que vender") and (_creditos.call("saldo") as int) == 9 and _cambios == 0 and _invariante())


func _revisar_doble_y_animacion() -> void:
	await _recoger_lote(Verif.buscar_lote_por_materiales(_mundo, {0: 2, 1: 1, 2: 1}))
	await _ubicar_en_punto(Vector3(0.0, 0.0, -1.8))
	var saldo_prev: int = _creditos.call("saldo") as int
	var vendidos_prev: int = _registro.call("total_vendidos") as int
	for _k: int in 2:
		await _mantener(KEY_F, 1)
	_comprobar("venta doble rapida no duplica creditos ni vendidos", (_creditos.call("saldo") as int) == saldo_prev + 6 and (_registro.call("total_vendidos") as int) == vendidos_prev + 4 and _invariante())
	var lote: Array[RefCounted] = Verif.buscar_lote_por_materiales(_mundo, {0: 2, 1: 1, 2: 1})
	await _recoger_lote(lote.slice(0, 3))
	var en_vuelo: RefCounted = lote[3]
	await _ubicar_en_punto(Vector3(0.0, 0.0, -1.8))
	VerifMochila.colocar_delante(_mundo, en_vuelo, _jugador, _planeta, 1.0)
	await _esperar(1)
	var saldo_ini: int = _creditos.call("saldo") as int
	var esperado: int = _interfaz.call("total_interaccion_mostrado") as int
	await _mantener(KEY_E, 1)
	await _mantener(KEY_F, 1)
	var ok_mid: bool = (_pinza.call("esta_sujetando") as bool) and (_creditos.call("saldo") as int) == saldo_ini + esperado and _invariante()
	await _esperar(18)
	var valor_vuelo: int = (_punto.get("precios") as Resource).call("precio_material", en_vuelo.get("material") as int) as int
	var ok_fin: bool = not (_pinza.call("esta_sujetando") as bool) and (_mochila.call("cantidad") as int) == 1 and (_mochila.call("contiene", en_vuelo.get("id") as int) as bool) and _invariante()
	await _mantener(KEY_F, 2)
	_comprobar("venta con objeto en animacion no duplica ni pierde y suma 6000 siempre", ok_mid and ok_fin and (_mochila.call("esta_vacia") as bool) and (_creditos.call("saldo") as int) == saldo_ini + esperado + valor_vuelo and _invariante())


func _revisar_llena_y_controles() -> void:
	Verif.ubicar_jugador(_jugador, Geometria.desplazar_sobre_superficie(_punto.global_position, Vector3.LEFT * 40.0, _centro, _radio), _punto.global_position, _centro, _radio)
	await _esperar(2)
	await _recoger_lote(Verif.buscar_lote_por_materiales(_mundo, {0: 4, 1: 4, 2: 4}))
	var texto_llena: String = _interfaz.call("texto_aviso_llena") as String
	var dist_lejos: int = Verif.extraer_metros(_interfaz.call("texto_indicador_nave") as String)
	Verif.ubicar_jugador(_jugador, Geometria.desplazar_sobre_superficie(_punto.global_position, Vector3.LEFT * 12.0, _centro, _radio), _punto.global_position, _centro, _radio)
	await _esperar(2)
	var dist_media: int = Verif.extraer_metros(_interfaz.call("texto_indicador_nave") as String)
	await _mantener(KEY_Q, 2)
	var q_ok: bool = (_mochila.call("cantidad") as int) == 11 and not (_interfaz.call("indicador_nave_visible") as bool)
	await _mantener(KEY_E, 2)
	await _esperar(16)
	var e_ok: bool = (_mochila.call("cantidad") as int) == 12 and (_interfaz.call("indicador_nave_visible") as bool)
	_comprobar("mochila llena sugiere ir a la nave con distancia actualizada y E/Q funcionan", texto_llena.contains("nave") and texto_llena.contains("vender") and dist_lejos > dist_media + 15 and dist_media > 5 and q_ok and e_ok and _invariante())
	await _ubicar_en_punto(Vector3(0.0, 0.0, -1.8))
	await _mantener(KEY_F, 2)
	_comprobar("tras vender mochila llena desaparece indicador y suma 6000", (_mochila.call("esta_vacia") as bool) and not (_interfaz.call("indicador_nave_visible") as bool) and (_creditos.call("saldo") as int) > 0 and _invariante())


func _revisar_colision_y_acceso() -> void:
	var acceso_ok: bool = false
	var sin_atasco: bool = true
	var lados: Array = [[Vector3(0.0, 0.0, -2.5), KEY_S], [Vector3(2.4, 0.0, 0.12), KEY_S], [Vector3(-2.4, 0.0, 0.12), KEY_S], [Vector3(0.0, 0.0, 1.05), KEY_A]]
	for i: int in lados.size():
		await _ubicar_en_punto(lados[i][0] as Vector3, Vector3(0.0, 0.0, 0.12))
		await _mantener(KEY_W, 45)
		var choque: Vector3 = _jugador.global_position
		var local: Vector3 = _punto.to_local(choque)
		if i == 0:
			acceso_ok = _punto.call("esta_al_alcance", choque) as bool
		sin_atasco = sin_atasco and (absf(local.x) >= 0.85 or local.z <= -0.24 or local.z >= 0.48) and absf(choque.distance_to(_centro) - _radio) < 0.015
		await _mantener(lados[i][1] as Key, 30)
		sin_atasco = sin_atasco and _jugador.global_position.distance_to(choque) > 1.0
	Verif.ubicar_jugador(_jugador, Geometria.proyectar(_nave.to_global(Vector3(-2.2, 0.0, -5.95)), _centro, _radio, 0.0), _nave.to_global(Vector3(2.5, 0.0, -5.95)), _centro, _radio)
	await _esperar(2)
	await _mantener(KEY_W, 55)
	_comprobar("punto de venta accesible y jugador nunca se queda atascado", acceso_ok and sin_atasco and _nave.to_local(_jugador.global_position).x > 1.0)


func _ubicar_en_punto(local_pos: Vector3, local_obj: Vector3 = Vector3.ZERO) -> void:
	Verif.ubicar_jugador(_jugador, Geometria.proyectar(_punto.to_global(local_pos), _centro, _radio, 0.0), _punto.to_global(local_obj), _centro, _radio)
	await _esperar(2)


func _recoger_lote(lote: Array[RefCounted]) -> void:
	VerifMochila.apartar_zona(_mundo, _jugador.global_position, 5.0, _planeta)
	for indice: int in lote.size():
		VerifMochila.colocar_delante(_mundo, lote[indice], _jugador, _planeta, 0.8 + float(indice) * 0.06)
	await _esperar(2)
	for _i: int in lote.size():
		await _mantener(KEY_E, 2)
		await _esperar(16)


func _invariante() -> bool:
	return Verif.invariante_6000(_mundo, _mochila, _pinza, _registro, self)


func _mantener(tecla: Key, cuadros: int) -> void:
	_tecla(tecla, true)
	await _esperar(cuadros)
	_tecla(tecla, false)
	await _esperar(2)


func _tecla(tecla: Key, pulsada: bool) -> void:
	var evento := InputEventKey.new()
	evento.physical_keycode = tecla
	evento.pressed = pulsada
	Input.parse_input_event(evento)


func _esperar(cuadros: int) -> void:
	for _c: int in cuadros:
		await physics_frame


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto:
		_fallos += 1


func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)
