class_name DatosMaterial
extends Resource
## Describe un material reutilizable en inventario, almacen de la nave y taller.

@export var id: StringName = &""
@export var nombre: String = ""
@export var color: Color = Color.WHITE
@export var procesado_en: String = ""
@export_multiline var descripcion: String = ""
@export var tipo_residuo: int = -1
@export var orden: int = 0


func resumen_uso() -> String:
	if procesado_en.is_empty():
		return descripcion
	if descripcion.is_empty():
		return "Se procesa en %s." % procesado_en
	return "Se procesa en %s. Sirve para: %s" % [procesado_en.to_lower(), descripcion]
