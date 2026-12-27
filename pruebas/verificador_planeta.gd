extends RefCounted
## Mediciones de malla usadas por prueba_planeta.gd.


static func contar_triangulos(planeta: Node3D) -> int:
	var total: int = 0
	for nodo: Node in planeta.get_node("Trozos").get_children():
		var trozo: MeshInstance3D = nodo as MeshInstance3D
		for superficie: int in trozo.mesh.get_surface_count():
			var arreglos: Array = trozo.mesh.surface_get_arrays(superficie)
			var indices: PackedInt32Array = arreglos[Mesh.ARRAY_INDEX] as PackedInt32Array
			total += indices.size() / 3
	return total


static func contar_triangulos_escena(escena: Node) -> int:
	var total: int = 0
	for nodo: Node in escena.find_children("*", "MeshInstance3D", true, false):
		var instancia: MeshInstance3D = nodo as MeshInstance3D
		if instancia.mesh != null:
			total += instancia.mesh.get_faces().size() / 3
	return total


static func color_promedio(planeta: Node3D) -> Color:
	var suma := Color(0.0, 0.0, 0.0, 0.0)
	var cantidad: int = 0
	for nodo: Node in planeta.get_node("Trozos").get_children():
		var trozo: MeshInstance3D = nodo as MeshInstance3D
		var arreglos: Array = trozo.mesh.surface_get_arrays(0)
		var colores: PackedColorArray = arreglos[Mesh.ARRAY_COLOR] as PackedColorArray
		for color: Color in colores:
			suma += color
			cantidad += 1
	return suma / float(cantidad)


static func tiene_variacion(planeta: Node3D) -> bool:
	var minima: float = INF
	var maxima: float = -INF
	for nodo: Node in planeta.get_node("Trozos").get_children():
		var trozo: MeshInstance3D = nodo as MeshInstance3D
		var arreglos: Array = trozo.mesh.surface_get_arrays(0)
		var colores: PackedColorArray = arreglos[Mesh.ARRAY_COLOR] as PackedColorArray
		for color: Color in colores:
			minima = minf(minima, color.get_luminance())
			maxima = maxf(maxima, color.get_luminance())
	return maxima - minima > 0.01


static func orientacion_exterior_horaria(planeta: Node3D) -> bool:
	var comprobados: int = 0
	for nodo: Node in planeta.get_node("Trozos").get_children():
		var trozo: MeshInstance3D = nodo as MeshInstance3D
		var arreglos: Array = trozo.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arreglos[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var normales: PackedVector3Array = arreglos[Mesh.ARRAY_NORMAL] as PackedVector3Array
		var indices: PackedInt32Array = arreglos[Mesh.ARRAY_INDEX] as PackedInt32Array
		for i: int in range(0, indices.size(), 3):
			var v0: Vector3 = vertices[indices[i]]
			var v1: Vector3 = vertices[indices[i + 1]]
			var v2: Vector3 = vertices[indices[i + 2]]
			var centro: Vector3 = (v0 + v1 + v2) / 3.0
			if (v1 - v0).cross(v2 - v0).dot(centro) >= 0.0:
				return false
			if normales[indices[i]].dot(v0) <= 0.0:
				return false
			comprobados += 1
	return comprobados > 0
