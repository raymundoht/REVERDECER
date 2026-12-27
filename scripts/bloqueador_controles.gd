class_name BloqueadorControles
extends Node
## Bloquea y restaura movimiento, camara, pinza, reciclaje y raton sin pausar el mundo.

var _jugador: CharacterBody3D = null
var _camara: Node = null
var _pinza: Node = null
var _interaccion_venta: Node = null

var _bloqueado: bool = false
var _jugador_fisica_prev: bool = true
var _camara_input_prev: bool = true
var _pinza_input_prev: bool = true
var _venta_input_prev: bool = true
var _modo_raton_prev: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var _ultimo_modo_raton: Input.MouseMode = Input.MOUSE_MODE_CAPTURED


func configurar(jugador: Node) -> void:
	_jugador = jugador as CharacterBody3D
	_resolver_objetivos()


func esta_bloqueado() -> bool:
	return _bloqueado


func ultimo_modo_raton() -> Input.MouseMode:
	return _ultimo_modo_raton


func bloquear() -> void:
	if _bloqueado:
		return
	_resolver_objetivos()
	_bloqueado = true
	if DisplayServer.get_name() == "headless":
		_modo_raton_prev = _ultimo_modo_raton
	else:
		_modo_raton_prev = Input.mouse_mode
	_aplicar_modo_raton(Input.MOUSE_MODE_VISIBLE)
	if _jugador != null:
		_jugador_fisica_prev = _jugador.is_physics_processing()
		_jugador.set_physics_process(false)
		_jugador.velocity = Vector3.ZERO
		_jugador.set("_velocidad_tangencial", Vector3.ZERO)
	if _camara != null:
		_camara_input_prev = _camara.is_processing_unhandled_input()
		_camara.set_process_unhandled_input(false)
	if _pinza != null:
		_pinza_input_prev = _pinza.is_processing_unhandled_input()
		_pinza.set_process_unhandled_input(false)
	if _interaccion_venta != null:
		_venta_input_prev = _interaccion_venta.is_processing_unhandled_input()
		_interaccion_venta.set_process_unhandled_input(false)


func desbloquear() -> void:
	if not _bloqueado:
		return
	_bloqueado = false
	if _jugador != null:
		_jugador.set_physics_process(_jugador_fisica_prev)
	if _camara != null:
		_camara.set_process_unhandled_input(_camara_input_prev)
	if _pinza != null:
		_pinza.set_process_unhandled_input(_pinza_input_prev)
	if _interaccion_venta != null:
		_interaccion_venta.set_process_unhandled_input(_venta_input_prev)
	_aplicar_modo_raton(_modo_raton_prev)


func _exit_tree() -> void:
	if _bloqueado:
		desbloquear()


func _aplicar_modo_raton(modo: Input.MouseMode) -> void:
	_ultimo_modo_raton = modo
	Input.mouse_mode = modo


func _resolver_objetivos() -> void:
	if _jugador == null:
		return
	if _camara == null:
		_camara = _jugador.get_node_or_null("PivoteCamara")
	if _pinza == null:
		_pinza = _jugador.get_node_or_null("Cuerpo/Pinza")
	if _interaccion_venta == null:
		_interaccion_venta = _jugador.get_node_or_null("InteraccionVenta")
