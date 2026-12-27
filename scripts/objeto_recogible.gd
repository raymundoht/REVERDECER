class_name ObjetoRecogible
extends Node3D
## Objeto que la pinza puede mover sin usar fisica individual.

const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")

@export var datos: TipoDatosResiduo

var altura_apoyo: float:
	get:
		return datos.altura_apoyo if datos != null else 0.0

var _padre_en_escena: Node = null


func _ready() -> void:
	_padre_en_escena = get_parent()


func recoger(punto_sujecion: Node3D) -> void:
	if _padre_en_escena == null:
		_padre_en_escena = get_parent()
	reparent(punto_sujecion, true)
	global_position = punto_sujecion.global_position


func soltar(transformacion_global: Transform3D) -> void:
	if _padre_en_escena == null:
		return
	reparent(_padre_en_escena, true)
	global_transform = transformacion_global
