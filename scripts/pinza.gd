class_name Pinza
extends Node3D
## Recoge el objeto cercano y lo apoya sobre cualquier punto del planeta.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoObjetoRecogible = preload("res://scripts/objeto_recogible.gd")

@export var alcance: float = 2.0
@export_range(0.0, 180.0, 1.0) var angulo_cono_frontal: float = 70.0

var _objeto_sujeto: TipoObjetoRecogible = null
var _planeta: Node3D = null

@onready var _punto_sujecion: Node3D = $PuntoSujecion
@onready var _cuerpo: Node3D = get_parent() as Node3D
@onready var _jugador: Node3D = _cuerpo.get_parent() as Node3D


func _ready() -> void:
	_planeta = get_tree().get_first_node_in_group("planeta") as Node3D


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
	var arriba: Vector3 = _jugador.global_basis.y.normalized()
	var hacia_objeto: Vector3 = objeto.global_position - _cuerpo.global_position
	hacia_objeto -= arriba * hacia_objeto.dot(arriba)
	if hacia_objeto.is_zero_approx():
		return true
	var frente: Vector3 = -_cuerpo.global_basis.z
	frente -= arriba * frente.dot(arriba)
	var coseno_limite: float = cos(deg_to_rad(angulo_cono_frontal))
	return frente.normalized().dot(hacia_objeto.normalized()) >= coseno_limite


func _soltar() -> void:
	if _planeta == null:
		_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	if _planeta == null:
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
	var orientacion: Basis = Geometria.transportar_marco(
		_objeto_sujeto.global_basis,
		_jugador.global_basis.y,
		arriba_destino
	)
	_objeto_sujeto.soltar(Transform3D(orientacion, posicion))
	_objeto_sujeto = null
