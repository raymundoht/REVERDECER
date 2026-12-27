class_name Planeta
extends Node3D
## Planeta esferico configurable con colision exacta y superficie por trozos.

const GeneradorPlaneta = preload("res://scripts/generador_malla_planeta.gd")
const SEGMENTOS_POR_CARA: int = 136
const TROZOS_POR_LADO: int = 4

@export_range(10.0, 5000.0, 1.0, "or_greater") var radio: float = 358.0

@onready var _colision: CollisionShape3D = $Cuerpo/Colision
@onready var _trozos: Node3D = $Trozos
@onready var _material: Material = $ReferenciaMaterial.material_override


func _ready() -> void:
	add_to_group("planeta")
	var forma := SphereShape3D.new()
	forma.radius = radio
	_colision.shape = forma
	$ReferenciaMaterial.visible = false
	GeneradorPlaneta.crear_trozos(
		_trozos, radio, SEGMENTOS_POR_CARA, TROZOS_POR_LADO, _material
	)


func error_visual_estimado() -> float:
	return GeneradorPlaneta.error_maximo_estimado(radio, SEGMENTOS_POR_CARA)


func triangulos_totales() -> int:
	return GeneradorPlaneta.triangulos_totales(SEGMENTOS_POR_CARA)
