class_name DatosResiduo
extends Resource
## Describe un tipo de residuo sin incluir economia ni inventario.

enum TipoMaterial {
	METAL,
	VIDRIO,
	PLASTICO,
}

@export var nombre: String = ""
@export var nombre_visible: String = ""
@export var material: TipoMaterial = TipoMaterial.METAL
@export var escena: PackedScene
@export_range(0.0, 1.0, 0.001, "or_greater") var altura_apoyo: float = 0.0
@export_range(0.0, 1.0, 0.01) var facilidad_rodar: float = 0.2
@export_range(0.0, 1.0, 0.01) var rebote: float = 0.2
@export_range(0.0, 0.5, 0.001, "or_greater") var radio_rodadura: float = 0.05


func nombre_mostrado() -> String:
	return nombre_visible if not nombre_visible.is_empty() else nombre
