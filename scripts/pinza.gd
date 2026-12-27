class_name Pinza
extends Node3D
## Recoge residuos del almacen hacia la mochila y suelta el ultimo con Q.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoMochila = preload("res://scripts/mochila.gd")
const TipoObjetoRecogible = preload("res://scripts/objeto_recogible.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")
const Soporte = preload("res://scripts/soporte_pinza.gd")
const DESTINO_MOCHILA_DEFECTO := Vector3(-0.48, 0.35, 1.49)

@export var alcance: float = 2.0
@export_range(0.0, 180.0, 1.0) var angulo_cono_frontal: float = 70.0
@export_range(0.05, 1.0, 0.01) var duracion_guardado: float = 0.25
@export_range(0.0, 0.5, 0.01) var fraccion_pausa_pinza: float = 0.32

var _objeto_sujeto: TipoObjetoRecogible = null
var _id_sujeto: int = -1
var _base_local_sujeta := Basis.IDENTITY
var _tiempo_guardado: float = 0.0
var _planeta: Node3D = null
var _residuos_mundo: Node3D = null
var _mochila: TipoMochila = null
var _punto_entrada_mochila: Node3D = null

@onready var _punto_sujecion: Node3D = $PuntoSujecion
@onready var _cuerpo: Node3D = get_parent() as Node3D
@onready var _jugador: Node3D = _cuerpo.get_parent() as Node3D


func _ready() -> void:
	_buscar_dependencias()


func _physics_process(delta: float) -> void:
	if _objeto_sujeto == null:
		return
	_tiempo_guardado += delta
	var progreso: float = clampf(_tiempo_guardado / maxf(duracion_guardado, 0.01), 0.0, 1.0)
	if progreso >= 1.0:
		_completar_guardado()
		return
	if progreso <= fraccion_pausa_pinza:
		_objeto_sujeto.position = Vector3.ZERO
		_objeto_sujeto.basis = _base_local_sujeta
		return
	var tramo: float = (progreso - fraccion_pausa_pinza) / maxf(1.0 - fraccion_pausa_pinza, 0.01)
	var suave: float = tramo * tramo * (3.0 - 2.0 * tramo)
	_objeto_sujeto.position = Vector3.ZERO.lerp(_destino_guardado_local(), suave) + Vector3.UP * (0.35 * sin(suave * PI))
	_objeto_sujeto.basis = _base_local_sujeta * lerpf(1.0, 0.25, suave)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("usar_pinza"):
		recoger()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("soltar_objeto"):
		soltar_ultimo()
		get_viewport().set_input_as_handled()


func interactuar() -> void:
	recoger()


func recoger() -> bool:
	_buscar_dependencias()
	var se_lleno_al_completar: bool = false
	if _objeto_sujeto != null:
		var estaba_llena: bool = _mochila != null and _mochila.esta_llena()
		_completar_guardado()
		se_lleno_al_completar = not estaba_llena and _mochila != null and _mochila.esta_llena()
	if _residuos_mundo == null or _mochila == null:
		return false
	if _mochila.esta_llena():
		if not se_lleno_al_completar:
			_mochila.notificar_llena()
		return false
	var mejor: TipoRegistro = null
	var gestor: Node3D = Soporte.buscar_gestor(get_tree())
	var id_mov: int = gestor.call("recoger_cercano_en_movimiento", _punto_sujecion.global_position, alcance) as int if gestor != null else -1
	if id_mov >= 0:
		var registros: Array = _residuos_mundo.call("obtener_registros") as Array
		if id_mov < registros.size() and (gestor.call("recoger", id_mov) as bool):
			mejor = registros[id_mov] as TipoRegistro
	if mejor == null:
		mejor = _buscar_residuo_mas_cercano()
		if mejor == null or not (_residuos_mundo.call("retirar", mejor.id) as bool):
			return false
	var datos: TipoDatosResiduo = _residuos_mundo.call("datos_tipo", mejor.tipo) as TipoDatosResiduo
	var nodo: TipoObjetoRecogible = datos.escena.instantiate() as TipoObjetoRecogible
	nodo.datos = datos
	_punto_sujecion.add_child(nodo)
	nodo.global_basis = mejor.orientacion
	nodo.position = Vector3.ZERO
	_objeto_sujeto = nodo
	_id_sujeto = mejor.id
	_base_local_sujeta = nodo.basis
	_tiempo_guardado = 0.0
	return true


func soltar_ultimo() -> bool:
	_buscar_dependencias()
	if _objeto_sujeto != null:
		_completar_guardado()
	if _planeta == null or _residuos_mundo == null or _mochila == null or _mochila.esta_vacia():
		return false
	var id: int = _mochila.sacar_ultimo()
	var registros: Array = _residuos_mundo.call("obtener_registros") as Array
	if id < 0 or id >= registros.size():
		return false
	var registro: TipoRegistro = registros[id] as TipoRegistro
	var datos: TipoDatosResiduo = _residuos_mundo.call("datos_tipo", registro.tipo) as TipoDatosResiduo
	var centro: Vector3 = _planeta.global_position
	var dir_destino: Vector3 = Geometria.vertical(_punto_sujecion.global_position, centro)
	var normal_destino: Vector3 = Soporte.normal_suelo(_planeta, dir_destino)
	var posicion_suelo: Vector3 = Soporte.punto_suelo(_planeta, dir_destino, datos.altura_apoyo)
	var normal_origen: Vector3 = Soporte.normal_suelo(_planeta, Geometria.vertical(registro.posicion, centro))
	var orientacion: Basis = Geometria.transportar_marco(registro.orientacion, normal_origen, normal_destino).scaled_local(registro.orientacion.get_scale())
	var gestor: Node3D = Soporte.buscar_gestor(get_tree())
	if gestor != null and (gestor.call("soltar_en_movimiento", id, _punto_sujecion.global_position, orientacion, Soporte.impulso_frontal(_cuerpo, _jugador)) as bool):
		return true
	if not (_residuos_mundo.call("devolver_al_suelo", id, posicion_suelo, orientacion) as bool):
		_mochila.agregar(id)
		return false
	return true


func esta_sujetando() -> bool: return _objeto_sujeto != null
func id_sujeto() -> int: return _id_sujeto
func objeto_sujeto() -> TipoObjetoRecogible: return _objeto_sujeto


func _completar_guardado() -> void:
	if _objeto_sujeto == null:
		return
	var nodo: TipoObjetoRecogible = _objeto_sujeto
	var id: int = _id_sujeto
	_objeto_sujeto = null
	_id_sujeto = -1
	_tiempo_guardado = 0.0
	_punto_sujecion.remove_child(nodo)
	nodo.queue_free()
	if _mochila != null and _mochila.agregar(id):
		return
	if _residuos_mundo == null:
		return
	var registros: Array = _residuos_mundo.call("obtener_registros") as Array
	if id >= 0 and id < registros.size():
		var registro: TipoRegistro = registros[id] as TipoRegistro
		_residuos_mundo.call("devolver_al_suelo", id, registro.posicion, registro.orientacion)


func _buscar_residuo_mas_cercano() -> TipoRegistro:
	var candidatos: Array = _residuos_mundo.call("todos_en_radio", global_position, alcance) as Array
	var mejor: TipoRegistro = null
	var distancia_menor: float = alcance
	for entrada: RefCounted in candidatos:
		var registro: TipoRegistro = entrada as TipoRegistro
		if registro == null or not _esta_en_cono_frontal(registro.posicion):
			continue
		var distancia: float = global_position.distance_to(registro.posicion)
		if distancia <= distancia_menor:
			distancia_menor = distancia
			mejor = registro
	return mejor


func _esta_en_cono_frontal(posicion_objetivo: Vector3) -> bool:
	var arriba: Vector3 = _jugador.global_basis.y.normalized()
	var hacia_objeto: Vector3 = posicion_objetivo - _cuerpo.global_position
	hacia_objeto -= arriba * hacia_objeto.dot(arriba)
	if hacia_objeto.is_zero_approx():
		return true
	var frente: Vector3 = -_cuerpo.global_basis.z
	frente -= arriba * frente.dot(arriba)
	return frente.normalized().dot(hacia_objeto.normalized()) >= cos(deg_to_rad(angulo_cono_frontal))


func _destino_guardado_local() -> Vector3:
	if _punto_entrada_mochila != null:
		return _punto_sujecion.to_local(_punto_entrada_mochila.global_position)
	return DESTINO_MOCHILA_DEFECTO


func _buscar_dependencias() -> void:
	if _planeta == null:
		_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	if _residuos_mundo == null:
		_residuos_mundo = get_tree().get_first_node_in_group("residuos_mundo") as Node3D
	if _mochila == null and _jugador != null:
		_mochila = _jugador.get_node_or_null("Mochila") as TipoMochila
	if _punto_entrada_mochila == null and _cuerpo != null:
		_punto_entrada_mochila = _cuerpo.get_node_or_null("MochilaVisual/PuntoEntrada") as Node3D
