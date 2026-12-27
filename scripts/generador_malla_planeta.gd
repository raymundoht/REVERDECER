class_name GeneradorMallaPlaneta
extends RefCounted
## Construye una esfera cubica en trozos con vertices sobre el radio exacto.

const NORMALES_CARAS: Array[Vector3] = [
	Vector3.RIGHT,
	Vector3.LEFT,
	Vector3.UP,
	Vector3.DOWN,
	Vector3.BACK,
	Vector3.FORWARD,
]
const COLOR_BASE := Color(0.477, 0.147, 0.059)


static func crear_trozos(
	contenedor: Node3D,
	radio: float,
	segmentos_por_cara: int,
	trozos_por_lado: int,
	material: Material
) -> void:
	for hijo: Node in contenedor.get_children():
		hijo.queue_free()
	var segmentos_trozo: int = segmentos_por_cara / trozos_por_lado
	for cara: int in NORMALES_CARAS.size():
		var normal: Vector3 = NORMALES_CARAS[cara]
		var eje_u: Vector3 = _eje_u(normal)
		var eje_v: Vector3 = normal.cross(eje_u).normalized()
		for trozo_v: int in trozos_por_lado:
			for trozo_u: int in trozos_por_lado:
				var malla := MeshInstance3D.new()
				malla.name = "Cara%d_%d_%d" % [cara, trozo_u, trozo_v]
				malla.mesh = _crear_trozo(
					normal, eje_u, eje_v, radio, segmentos_por_cara,
					trozo_u * segmentos_trozo, trozo_v * segmentos_trozo,
					segmentos_trozo, material
				)
				contenedor.add_child(malla)


static func error_maximo_estimado(radio: float, segmentos_por_cara: int) -> float:
	return radio * (1.0 - cos(sqrt(2.0) / float(segmentos_por_cara)))


static func triangulos_totales(segmentos_por_cara: int) -> int:
	return 6 * segmentos_por_cara * segmentos_por_cara * 2


static func _crear_trozo(
	normal_cara: Vector3,
	eje_u: Vector3,
	eje_v: Vector3,
	radio: float,
	segmentos_cara: int,
	inicio_u: int,
	inicio_v: int,
	cantidad: int,
	material: Material
) -> ArrayMesh:
	var lado: int = cantidad + 1
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	vertices.resize(lado * lado)
	normales.resize(lado * lado)
	colores.resize(lado * lado)
	for fila: int in lado:
		for columna: int in lado:
			var u: float = -1.0 + 2.0 * float(inicio_u + columna) / float(segmentos_cara)
			var v: float = -1.0 + 2.0 * float(inicio_v + fila) / float(segmentos_cara)
			var direccion: Vector3 = (normal_cara + eje_u * u + eje_v * v).normalized()
			var indice: int = fila * lado + columna
			vertices[indice] = direccion * radio
			normales[indice] = direccion
			colores[indice] = _color_superficie(vertices[indice])
	var indices := PackedInt32Array()
	indices.resize(cantidad * cantidad * 6)
	var cursor: int = 0
	for fila: int in cantidad:
		for columna: int in cantidad:
			var a: int = fila * lado + columna
			var b: int = a + 1
			var c: int = a + lado
			var d: int = c + 1
			for indice: int in [a, d, b, a, c, d]:
				indices[cursor] = indice
				cursor += 1
	var arreglos: Array = []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = vertices
	arreglos[Mesh.ARRAY_NORMAL] = normales
	arreglos[Mesh.ARRAY_COLOR] = colores
	arreglos[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
	malla.surface_set_material(0, material)
	return malla


static func _eje_u(normal: Vector3) -> Vector3:
	var referencia := Vector3.UP
	if absf(normal.dot(referencia)) > 0.9:
		referencia = Vector3.FORWARD
	return normal.cross(referencia).normalized()


static func _color_superficie(posicion: Vector3) -> Color:
	var onda: float = (
		sin(posicion.x * 0.045) +
		sin(posicion.y * 0.037 + 1.7) +
		sin(posicion.z * 0.052 + 3.1)
	) / 3.0
	return COLOR_BASE * (0.9 + onda * 0.1)
