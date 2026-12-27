class_name MochilaVisual
extends Node3D
## Asigna las mallas suaves compartidas a la mochila visual del astronauta.

const GeneradorEquipo = preload("res://scripts/generador_equipo_astronauta.gd")


func _ready() -> void:
	var mallas: Dictionary = GeneradorEquipo.obtener_mallas_mochila()
	($CajaPrincipal as MeshInstance3D).mesh = mallas["caja_principal"] as ArrayMesh
	($LuzSuperior as MeshInstance3D).mesh = mallas["luz_superior"] as ArrayMesh
	($Brote as MeshInstance3D).mesh = mallas["brote"] as ArrayMesh
