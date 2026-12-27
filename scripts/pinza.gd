class_name Pinza
extends Node3D
## Recoge el objeto mas cercano y lo suelta sobre el suelo del mapa.

const TipoObjetoRecogible = preload("res://scripts/objeto_recogible.gd")

@export var alcance: float = 2.0
@export_range(0.0, 180.0, 1.0) var angulo_cono_frontal: float = 70.0
@export var limite_suelta: float = 19.5

var _objeto_sujeto: TipoObjetoRecogible = null

@onready var _punto_sujecion: Node3D = $PuntoSujecion
@onready var _cuerpo: Node3D = get_parent() as Node3D


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("usar_pinza"):
		interactuar()
		get_viewport().set_input_as_handled()


func interactuar() -> void:
	if _objeto_sujeto != null:
		_soltar()
	else:
		_recoger_mas_cercano()


func _recoger_mas_cercano() -> void:
	var objeto_mas_cercano: TipoObjetoRecogible = null
	var distancia_menor: float = alcance
	for nodo: Node in get_tree().get_nodes_in_group("objetos_recogibles"):
		var objeto: TipoObjetoRecogible = nodo as TipoObjetoRecogible
		if objeto == null or not _esta_en_cono_frontal(objeto):
			continue
		var distancia: float = global_position.distance_to(objeto.global_position)
		if distancia <= distancia_menor:
			distancia_menor = distancia
			objeto_mas_cercano = objeto

	if objeto_mas_cercano == null:
		return
	_objeto_sujeto = objeto_mas_cercano
	_objeto_sujeto.recoger(_punto_sujecion)


func _esta_en_cono_frontal(objeto: TipoObjetoRecogible) -> bool:
	var hacia_objeto: Vector3 = objeto.global_position - _cuerpo.global_position
	hacia_objeto.y = 0.0
	if hacia_objeto.is_zero_approx():
		return true
	var frente: Vector3 = -_cuerpo.global_basis.z
	frente.y = 0.0
	var coseno_limite: float = cos(deg_to_rad(angulo_cono_frontal))
	return frente.normalized().dot(hacia_objeto.normalized()) >= coseno_limite


func _soltar() -> void:
	var posicion_suelta: Vector3 = _punto_sujecion.global_position
	posicion_suelta.x = clampf(posicion_suelta.x, -limite_suelta, limite_suelta)
	posicion_suelta.y = _objeto_sujeto.altura_apoyo
	posicion_suelta.z = clampf(posicion_suelta.z, -limite_suelta, limite_suelta)
	_objeto_sujeto.soltar(posicion_suelta)
	_objeto_sujeto = null
