class_name Pinza
extends Node3D
## Recoge un residuo del almacen como nodo temporal y lo devuelve al soltar.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoObjetoRecogible = preload("res://scripts/objeto_recogible.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")

@export var alcance: float = 2.0
@export_range(0.0, 180.0, 1.0) var angulo_cono_frontal: float = 70.0

var _objeto_sujeto: TipoObjetoRecogible = null
var _id_sujeto: int = -1
var _planeta: Node3D = null
var _residuos_mundo: Node3D = null

@onready var _punto_sujecion: Node3D = $PuntoSujecion
@onready var _cuerpo: Node3D = get_parent() as Node3D
@onready var _jugador: Node3D = _cuerpo.get_parent() as Node3D


func _ready() -> void:
	_buscar_dependencias()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("usar_pinza"):
		interactuar()
		get_viewport().set_input_as_handled()


func interactuar() -> void:
	if _objeto_sujeto != null:
		_soltar()
	else:
		_recoger_mas_cercano()


func esta_sujetando() -> bool:
	return _objeto_sujeto != null


func id_sujeto() -> int:
	return _id_sujeto


func objeto_sujeto() -> TipoObjetoRecogible:
	return _objeto_sujeto


func _recoger_mas_cercano() -> void:
	_buscar_dependencias()
	if _residuos_mundo == null:
		return
	var candidatos: Array = _residuos_mundo.call(
		"todos_en_radio", global_position, alcance
	) as Array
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
	if mejor == null:
		return
	if not (_residuos_mundo.call("retirar", mejor.id) as bool):
		return
	var datos: TipoDatosResiduo = _residuos_mundo.call(
		"datos_tipo", mejor.tipo
	) as TipoDatosResiduo
	var nodo: TipoObjetoRecogible = datos.escena.instantiate() as TipoObjetoRecogible
	nodo.datos = datos
	_punto_sujecion.add_child(nodo)
	nodo.global_basis = mejor.orientacion
	nodo.global_position = _punto_sujecion.global_position
	_objeto_sujeto = nodo
	_id_sujeto = mejor.id


func _esta_en_cono_frontal(posicion_objetivo: Vector3) -> bool:
	var arriba: Vector3 = _jugador.global_basis.y.normalized()
	var hacia_objeto: Vector3 = posicion_objetivo - _cuerpo.global_position
	hacia_objeto -= arriba * hacia_objeto.dot(arriba)
	if hacia_objeto.is_zero_approx():
		return true
	var frente: Vector3 = -_cuerpo.global_basis.z
	frente -= arriba * frente.dot(arriba)
	var coseno_limite: float = cos(deg_to_rad(angulo_cono_frontal))
	return frente.normalized().dot(hacia_objeto.normalized()) >= coseno_limite


func _soltar() -> void:
	_buscar_dependencias()
	if _planeta == null or _residuos_mundo == null:
		return
	var centro: Vector3 = _planeta.global_position
	var radio: float = _planeta.get("radio") as float
	var posicion: Vector3 = Geometria.proyectar(
		_punto_sujecion.global_position,
		centro,
		radio,
		_objeto_sujeto.altura_apoyo
	)
	var arriba_destino: Vector3 = Geometria.vertical(posicion, centro)
	var escala: Vector3 = _objeto_sujeto.global_basis.get_scale()
	var orientacion: Basis = Geometria.transportar_marco(
		_objeto_sujeto.global_basis,
		_jugador.global_basis.y,
		arriba_destino
	).scaled_local(escala)
	_residuos_mundo.call("devolver_al_suelo", _id_sujeto, posicion, orientacion)
	var nodo: TipoObjetoRecogible = _objeto_sujeto
	_objeto_sujeto = null
	_id_sujeto = -1
	_punto_sujecion.remove_child(nodo)
	nodo.queue_free()


func _buscar_dependencias() -> void:
	if _planeta == null:
		_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	if _residuos_mundo == null:
		_residuos_mundo = get_tree().get_first_node_in_group("residuos_mundo") as Node3D
