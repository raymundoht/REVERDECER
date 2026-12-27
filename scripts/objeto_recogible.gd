class_name ObjetoRecogible
extends Node3D
## Objeto que la pinza puede mover sin usar fisica individual.

@export var altura_apoyo: float = 0.15

var _padre_en_escena: Node = null


func _ready() -> void:
	_padre_en_escena = get_parent()


func recoger(punto_sujecion: Node3D) -> void:
	if _padre_en_escena == null:
		_padre_en_escena = get_parent()
	reparent(punto_sujecion, false)
	transform = Transform3D.IDENTITY


func soltar(posicion_global: Vector3) -> void:
	if _padre_en_escena == null:
		return
	reparent(_padre_en_escena, false)
	global_position = posicion_global
	global_rotation = Vector3.ZERO
