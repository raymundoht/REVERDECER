class_name MallaParcelaPlanetaria
extends RefCounted
## Construye la superficie y los bordes curvos de la parcela.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const MITAD: float = 7.95
const MITAD_BORDE: float = 8.0
const ANCHO_BORDE: float = 0.08
const SEGMENTOS: int = 16


static func crear_superficie(
	parcela: Node3D,
	centro: Vector3,
	radio: float,
	material: Material
) -> ArrayMesh:
	var posiciones: Array[Vector2] = []
	for fila: int in SEGMENTOS + 1:
		for columna: int in SEGMENTOS + 1:
			posiciones.append(Vector2(
				lerpf(-MITAD, MITAD, float(columna) / SEGMENTOS),
				lerpf(-MITAD, MITAD, float(fila) / SEGMENTOS)
			))
	return _crear_malla(parcela, centro, radio + 0.001, posiciones, SEGMENTOS, material)


static func crear_bordes(
	parcela: Node3D,
	centro: Vector3,
	radio: float,
	material: Material
) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var indices := PackedInt32Array()
	_agregar_borde(parcela, centro, radio, vertices, normales, indices, true, -MITAD_BORDE)
	_agregar_borde(parcela, centro, radio, vertices, normales, indices, true, MITAD_BORDE)
	_agregar_borde(parcela, centro, radio, vertices, normales, indices, false, -MITAD_BORDE)
	_agregar_borde(parcela, centro, radio, vertices, normales, indices, false, MITAD_BORDE)
	return _ensamblar(vertices, normales, indices, material)


static func _crear_malla(
	parcela: Node3D,
	centro: Vector3,
	radio: float,
	posiciones: Array[Vector2],
	segmentos: int,
	material: Material
) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	for plana: Vector2 in posiciones:
		var global: Vector3 = _punto_global(parcela, centro, radio, plana)
		vertices.append(parcela.to_local(global))
		normales.append(parcela.global_basis.inverse() * Geometria.vertical(global, centro))
	var indices := PackedInt32Array()
	var lado: int = segmentos + 1
	for fila: int in segmentos:
		for columna: int in segmentos:
			var a: int = fila * lado + columna
			var b: int = a + 1
			var c: int = a + lado
			var d: int = c + 1
			indices.append_array(PackedInt32Array([a, d, b, a, c, d]))
	return _ensamblar(vertices, normales, indices, material)


static func _agregar_borde(
	parcela: Node3D,
	centro: Vector3,
	radio: float,
	vertices: PackedVector3Array,
	normales: PackedVector3Array,
	indices: PackedInt32Array,
	horizontal: bool,
	fijo: float
) -> void:
	var base: int = vertices.size()
	for paso: int in SEGMENTOS + 1:
		var largo: float = lerpf(-MITAD_BORDE, MITAD_BORDE, float(paso) / SEGMENTOS)
		for lado: int in 2:
			var ancho: float = (-0.5 if lado == 0 else 0.5) * ANCHO_BORDE
			var plana := Vector2(largo, fijo + ancho) if horizontal else Vector2(fijo + ancho, largo)
			var global: Vector3 = _punto_global(parcela, centro, radio + 0.03, plana)
			vertices.append(parcela.to_local(global))
			normales.append(parcela.global_basis.inverse() * Geometria.vertical(global, centro))
	for paso: int in SEGMENTOS:
		var a: int = base + paso * 2
		var b: int = a + 1
		var c: int = a + 2
		var d: int = a + 3
		var orden := PackedInt32Array([a, b, d, a, d, c])
		if horizontal != (fijo > 0.0):
			orden = PackedInt32Array([a, d, b, a, c, d])
		indices.append_array(orden)


static func _punto_global(
	parcela: Node3D,
	centro: Vector3,
	radio: float,
	plana: Vector2
) -> Vector3:
	var desplazamiento: Vector3 = parcela.global_basis.x * plana.x + parcela.global_basis.z * plana.y
	return Geometria.desplazar_sobre_superficie(
		parcela.global_position, desplazamiento, centro, radio
	)


static func _ensamblar(
	vertices: PackedVector3Array,
	normales: PackedVector3Array,
	indices: PackedInt32Array,
	material: Material
) -> ArrayMesh:
	var arreglos: Array = []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = vertices
	arreglos[Mesh.ARRAY_NORMAL] = normales
	arreglos[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
	malla.surface_set_material(0, material)
	return malla
