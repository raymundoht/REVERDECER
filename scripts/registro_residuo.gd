class_name RegistroResiduo
extends RefCounted
## Estado persistente de un residuo dentro del mundo.

var id: int
var tipo: int
var material: int
var posicion: Vector3
var orientacion: Basis
var en_suelo: bool = true
var sector := Vector3i.ZERO
var grupo: int = -1
var indice_material: int = 0


func _init(
	nuevo_id: int,
	nuevo_tipo: int,
	nuevo_material: int,
	nueva_posicion: Vector3,
	nueva_orientacion: Basis,
	nuevo_grupo: int,
	nuevo_indice_material: int
) -> void:
	id = nuevo_id
	tipo = nuevo_tipo
	material = nuevo_material
	posicion = nueva_posicion
	orientacion = nueva_orientacion
	grupo = nuevo_grupo
	indice_material = nuevo_indice_material
