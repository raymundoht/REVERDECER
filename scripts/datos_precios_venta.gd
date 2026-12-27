class_name DatosPreciosVenta
extends Resource
## Precios en creditos de cada material reciclable al venderlo.

const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")

@export_range(0, 1000, 1, "or_greater") var precio_metal: int = 2
@export_range(0, 1000, 1, "or_greater") var precio_vidrio: int = 1
@export_range(0, 1000, 1, "or_greater") var precio_plastico: int = 1


func precio_material(material: int) -> int:
	match material:
		TipoDatosResiduo.TipoMaterial.METAL:
			return maxi(0, precio_metal)
		TipoDatosResiduo.TipoMaterial.VIDRIO:
			return maxi(0, precio_vidrio)
		TipoDatosResiduo.TipoMaterial.PLASTICO:
			return maxi(0, precio_plastico)
	return 0


func calcular_total(conteo_por_material: Dictionary) -> int:
	var total: int = 0
	for material: Variant in conteo_por_material.keys():
		var cantidad: int = maxi(0, conteo_por_material[material] as int)
		total += cantidad * precio_material(material as int)
	return total
