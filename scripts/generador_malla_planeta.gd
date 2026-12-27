class_name GeneradorMallaPlaneta
extends RefCounted
## Construye la malla planetaria sin grietas con color nitido por forma, altura y pendiente.

const TipoRelieve = preload("res://scripts/relieve_planeta.gd")
const TipoDatosRelieve = preload("res://scripts/datos_relieve.gd")
const Evaluador = preload("res://scripts/evaluador_relieve.gd")


static func crear_trozos(
	contenedor: Node3D,
	relieve: TipoRelieve,
	trozos_por_lado: int,
	material: Material
) -> void:
	for hijo: Node in contenedor.get_children():
		hijo.queue_free()
	var seg: int = relieve.segmentos_por_cara
	var seg_trozo: int = seg / trozos_por_lado
	var normales_caras: Array[PackedVector3Array] = _calcular_normales_suaves(relieve)
	var colores_caras: Array[PackedColorArray] = _calcular_colores(relieve, normales_caras)
	var indices_trozo: PackedInt32Array = _construir_indices_trozo(seg_trozo)
	for cara: int in 6:
		var verts_c: PackedVector3Array = relieve.vertices_cara(cara)
		var norms_c: PackedVector3Array = normales_caras[cara]
		var cols_c: PackedColorArray = colores_caras[cara]
		for trozo_v: int in trozos_por_lado:
			for trozo_u: int in trozos_por_lado:
				var malla := MeshInstance3D.new()
				malla.name = "Cara%d_%d_%d" % [cara, trozo_u, trozo_v]
				malla.mesh = _crear_trozo(
					verts_c, norms_c, cols_c, indices_trozo, seg + 1,
					trozo_u * seg_trozo, trozo_v * seg_trozo, seg_trozo, material
				)
				contenedor.add_child(malla)


static func error_maximo_estimado(radio: float, segmentos_por_cara: int) -> float:
	return radio * (1.0 - cos(sqrt(2.0) / float(segmentos_por_cara)))


static func triangulos_totales(segmentos_por_cara: int) -> int:
	return 6 * segmentos_por_cara * segmentos_por_cara * 2


static func _calcular_normales_suaves(relieve: TipoRelieve) -> Array[PackedVector3Array]:
	var seg: int = relieve.segmentos_por_cara
	var lado: int = seg + 1
	var resultado: Array[PackedVector3Array] = []
	var bordes: Dictionary = {}
	for cara: int in 6:
		var verts: PackedVector3Array = relieve.vertices_cara(cara)
		var norms := PackedVector3Array()
		norms.resize(lado * lado)
		for fila: int in seg:
			var fo: int = fila * lado
			for col: int in seg:
				var a: int = fo + col
				var b: int = a + 1
				var c: int = a + lado
				var d: int = c + 1
				var va: Vector3 = verts[a]
				var n1: Vector3 = (verts[b] - va).cross(verts[d] - va)
				var n2: Vector3 = (verts[d] - va).cross(verts[c] - va)
				norms[a] += n1 + n2
				norms[d] += n1 + n2
				norms[b] += n1
				norms[c] += n2
		for fila: int in lado:
			var paso: int = 1 if (fila == 0 or fila == seg) else seg
			for col: int in range(0, lado, paso):
				var idx: int = fila * lado + col
				var clave: Vector3i = _clave_vertice(verts[idx])
				bordes[clave] = (bordes.get(clave, Vector3.ZERO) as Vector3) + norms[idx]
		resultado.append(norms)
	for cara: int in 6:
		var verts: PackedVector3Array = relieve.vertices_cara(cara)
		var norms: PackedVector3Array = resultado[cara]
		for fila: int in lado:
			var es_bf: bool = fila == 0 or fila == seg
			var fo: int = fila * lado
			for col: int in lado:
				var idx: int = fo + col
				var suma: Vector3 = bordes[_clave_vertice(verts[idx])] if (es_bf or col == 0 or col == seg) else norms[idx]
				norms[idx] = suma.normalized()
	return resultado


static func _calcular_colores(
	relieve: TipoRelieve,
	normales_caras: Array[PackedVector3Array]
) -> Array[PackedColorArray]:
	var datos: TipoDatosRelieve = relieve.datos
	var c_ocre: Color = datos.color_ocre.srgb_to_linear()
	var c_terra: Color = datos.color_terracota.srgb_to_linear()
	var c_meseta: Color = datos.color_meseta_cima.srgb_to_linear()
	var c_valle: Color = datos.color_valle.srgb_to_linear()
	var c_roca: Color = datos.color_roca.srgb_to_linear()
	var c_cumbre: Color = datos.color_cumbre.srgb_to_linear()
	var h_max: float = maxf(datos.altura_maxima, 15.0)
	var resultado: Array[PackedColorArray] = []
	for cara: int in 6:
		var verts: PackedVector3Array = relieve.vertices_cara(cara)
		var norms: PackedVector3Array = normales_caras[cara]
		var alts: PackedFloat32Array = relieve.alturas_cara(cara)
		var tipos: PackedByteArray = relieve.tipos_cara(cara)
		var cols := PackedColorArray()
		cols.resize(verts.size())
		for i: int in verts.size():
			var pos: Vector3 = verts[i]
			var h: float = alts[i]
			var tipo: int = tipos[i]
			var pend_deg: float = rad_to_deg(acos(clampf(norms[i].dot(pos.normalized()), 0.0, 1.0)))
			var col: Color = c_ocre
			if tipo == Evaluador.TIPO_CANON or h < -2.0:
				var tf: float = _suave(-2.0, -6.5, h)
				col = c_ocre.lerp(c_valle, tf)
				var tp: float = _suave(16.0, 25.0, pend_deg) * (1.0 - _suave(-7.0, -8.5, h))
				col = col.lerp(c_roca, tp * 0.72)
			elif tipo == Evaluador.TIPO_MESETA:
				var tb: float = _suave(11.0, 22.0, pend_deg)
				var tcima: float = _suave(2.5, 8.5, h) * (1.0 - tb)
				col = c_ocre.lerp(c_meseta, tcima)
				col = col.lerp(c_terra, tb * 0.92)
				col = col.lerp(c_roca, _suave(26.0, 33.0, pend_deg) * 0.35)
			elif tipo == Evaluador.TIPO_MONTANA:
				var tr: float = _suave(14.0, 22.0, pend_deg)
				col = c_ocre.lerp(c_terra, _suave(2.0, 9.0, h) * 0.55)
				col = col.lerp(c_roca, tr * 0.92)
				var tc: float = _suave(h_max * 0.48, h_max * 0.68, h)
				if tc > 0.0:
					col = col.lerp(c_cumbre, tc * lerpf(0.95, 0.72, tr))
			var micro: float = (sin(pos.x * 0.14) + sin(pos.y * 0.13 + 1.4) + sin(pos.z * 0.15 + 2.6)) / 3.0
			var f: float = 0.97 + micro * 0.03
			cols[i] = Color(col.r * f, col.g * f, col.b * f, 1.0)
		resultado.append(cols)
	return resultado


static func _suave(a: float, b: float, x: float) -> float:
	var t: float = clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _construir_indices_trozo(cantidad: int) -> PackedInt32Array:
	var lado: int = cantidad + 1
	var indices := PackedInt32Array()
	indices.resize(cantidad * cantidad * 6)
	var cursor: int = 0
	for fila: int in cantidad:
		var fo: int = fila * lado
		for col: int in cantidad:
			var a: int = fo + col
			var c: int = a + lado
			indices[cursor] = a; indices[cursor + 1] = c + 1; indices[cursor + 2] = a + 1
			indices[cursor + 3] = a; indices[cursor + 4] = c; indices[cursor + 5] = c + 1
			cursor += 6
	return indices


static func _crear_trozo(
	verts_c: PackedVector3Array, norms_c: PackedVector3Array, cols_c: PackedColorArray,
	indices: PackedInt32Array, lado_cara: int, inicio_u: int, inicio_v: int, cantidad: int, material: Material
) -> ArrayMesh:
	var lado: int = cantidad + 1
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	vertices.resize(lado * lado); normales.resize(lado * lado); colores.resize(lado * lado)
	for fila: int in lado:
		var orig_f: int = (inicio_v + fila) * lado_cara + inicio_u
		var dest_f: int = fila * lado
		for col: int in lado:
			vertices[dest_f + col] = verts_c[orig_f + col]
			normales[dest_f + col] = norms_c[orig_f + col]
			colores[dest_f + col] = cols_c[orig_f + col]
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


static func _clave_vertice(v: Vector3) -> Vector3i:
	return Vector3i(roundi(v.x * 100.0), roundi(v.y * 100.0), roundi(v.z * 100.0))
