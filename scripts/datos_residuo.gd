class_name DatosResiduo
extends Resource
## Describe un tipo de residuo sin incluir economia ni inventario.

enum TipoMaterial {
	METAL,
	VIDRIO,
	PLASTICO,
}

@export var nombre: String = ""
@export var material: TipoMaterial = TipoMaterial.METAL
@export var escena: PackedScene
@export_range(0.0, 1.0, 0.001, "or_greater") var altura_apoyo: float = 0.0
