class_name ZonaLlana
extends Resource
## Define una zona llana del planeta por direccion, radio y transicion suave.

@export var nombre: String = ""
@export var direccion: Vector3 = Vector3.UP
@export_range(1.0, 200.0, 0.5, "or_greater") var radio_llano: float = 16.0
@export_range(1.0, 200.0, 0.5, "or_greater") var ancho_transicion: float = 32.0
@export var altura_objetivo: float = 0.0
@export var excluir_residuos: bool = true


func direccion_normalizada() -> Vector3:
	return Vector3.UP if direccion.is_zero_approx() else direccion.normalized()
