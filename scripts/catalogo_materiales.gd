class_name CatalogoMateriales
extends Resource
## Catalogo ordenado de materiales, ampliable mediante recursos sin tocar codigo.

const TipoDatosMaterial = preload("res://scripts/datos_material.gd")

@export var materiales: Array[Resource] = []


func obtener_por_id(id_buscado: StringName) -> TipoDatosMaterial:
	for entrada: Resource in materiales:
		var material: TipoDatosMaterial = entrada as TipoDatosMaterial
		if material != null and material.id == id_buscado:
			return material
	return null


func obtener_por_tipo_residuo(tipo_residuo: int) -> TipoDatosMaterial:
	if tipo_residuo < 0:
		return null
	for entrada: Resource in materiales:
		var material: TipoDatosMaterial = entrada as TipoDatosMaterial
		if material != null and material.tipo_residuo == tipo_residuo:
			return material
	return null


func id_de_tipo_residuo(tipo_residuo: int) -> StringName:
	var encontrado: TipoDatosMaterial = obtener_por_tipo_residuo(tipo_residuo)
	return encontrado.id if encontrado != null else &""


func listar_ordenados() -> Array[TipoDatosMaterial]:
	var lista: Array[TipoDatosMaterial] = []
	for entrada: Resource in materiales:
		var material: TipoDatosMaterial = entrada as TipoDatosMaterial
		if material != null and not String(material.id).is_empty():
			lista.append(material)
	lista.sort_custom(
		func(a: TipoDatosMaterial, b: TipoDatosMaterial) -> bool:
			if a.orden != b.orden:
				return a.orden < b.orden
			return a.nombre.naturalnocasecmp_to(b.nombre) < 0
	)
	return lista
