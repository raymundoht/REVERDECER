class_name ConstructorMallasResiduos
extends RefCounted
## Combina las escenas de residuos en una malla por tipo para usar en MultiMesh.


static func construir_mallas_tipos(datos_tipos: Array[Resource]) -> Array[ArrayMesh]:
	var resultado: Array[ArrayMesh] = []
	resultado.resize(datos_tipos.size())
	for indice: int in datos_tipos.size():
		var escena: PackedScene = datos_tipos[indice].get("escena") as PackedScene
		resultado[indice] = _combinar_escena(escena)
	return resultado


static func _combinar_escena(escena: PackedScene) -> ArrayMesh:
	var raiz: Node3D = escena.instantiate() as Node3D
	var grupos_material: Dictionary = {}
	var orden_materiales: Array[Material] = []
	_recolectar_mallas(raiz, Transform3D.IDENTITY, grupos_material, orden_materiales)
	var malla_final := ArrayMesh.new()
	for material: Material in orden_materiales:
		var herramienta := SurfaceTool.new()
		herramienta.begin(Mesh.PRIMITIVE_TRIANGLES)
		var entradas: Array = grupos_material[material] as Array
		for entrada: Dictionary in entradas:
			var malla_parte: Mesh = entrada["malla"] as Mesh
			var superficie: int = entrada["superficie"] as int
			var transformacion: Transform3D = entrada["transformacion"] as Transform3D
			herramienta.append_from(malla_parte, superficie, transformacion)
		herramienta.set_material(material)
		herramienta.commit(malla_final)
	raiz.free()
	return malla_final


static func _recolectar_mallas(
	nodo: Node3D,
	transformacion_padre: Transform3D,
	grupos_material: Dictionary,
	orden_materiales: Array[Material]
) -> void:
	for hijo: Node in nodo.get_children():
		if not (hijo is Node3D):
			continue
		var hijo_3d: Node3D = hijo as Node3D
		var transformacion_local: Transform3D = transformacion_padre * hijo_3d.transform
		if hijo_3d is MeshInstance3D:
			var instancia: MeshInstance3D = hijo_3d as MeshInstance3D
			if instancia.mesh != null:
				_agregar_superficies(
					instancia, transformacion_local, grupos_material, orden_materiales
				)
		_recolectar_mallas(
			hijo_3d, transformacion_local, grupos_material, orden_materiales
		)


static func _agregar_superficies(
	instancia: MeshInstance3D,
	transformacion: Transform3D,
	grupos_material: Dictionary,
	orden_materiales: Array[Material]
) -> void:
	var malla: Mesh = instancia.mesh
	for superficie: int in malla.get_surface_count():
		var material: Material = instancia.material_override
		if material == null:
			material = instancia.get_surface_override_material(superficie)
		if material == null:
			material = malla.surface_get_material(superficie)
		if not grupos_material.has(material):
			grupos_material[material] = []
			orden_materiales.append(material)
		(grupos_material[material] as Array).append({
			"malla": malla,
			"superficie": superficie,
			"transformacion": transformacion,
		})
