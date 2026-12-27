class_name ConstructorFormasSuaves
extends RefCounted
## Construye mallas organicas suaves con color por vertice y caras horarias hacia fuera.

var _vertices := PackedVector3Array()
var _normales := PackedVector3Array()
var _colores := PackedColorArray()
var _indices := PackedInt32Array()


func agregar_elipsoide(
	centro: Vector3, radios: Vector3, rotacion: Basis, color: Color,
	lados: int = 16, anillos: int = 10
) -> void:
	var rejilla: Array = []
	for r: int in range(anillos + 1):
		var phi: float = PI * float(r) / float(anillos)
		var fila: Array = []
		for i: int in lados:
			var th: float = TAU * float(i) / float(lados)
			var dir := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var n: Vector3 = (rotacion * (dir / radios.max(Vector3.ONE * 0.0001))).normalized()
			fila.append([centro + rotacion * (dir * radios), n])
		rejilla.append(fila)
	emitir_rejilla(rejilla, color)


func agregar_capsula(
	p0: Vector3, p1: Vector3, r0: float, r1: float, color: Color,
	lados: int = 12, pasos_tapa: int = 2
) -> void:
	var eje: Vector3 = p1 - p0
	var largo: float = eje.length()
	var base: Basis = _base_desde_y(Vector3.UP if largo < 0.0001 else eje / largo)
	var perfil: Array = []
	for k: int in range(pasos_tapa + 1):
		var a: float = -PI * 0.5 + (PI * 0.5) * float(k) / float(pasos_tapa)
		perfil.append([sin(a) * r0, cos(a) * r0, Vector2(cos(a), sin(a))])
	for k: int in range(pasos_tapa + 1):
		var a: float = (PI * 0.5) * float(k) / float(pasos_tapa)
		perfil.append([largo + sin(a) * r1, cos(a) * r1, Vector2(cos(a), sin(a))])
	var anillos: Array = []
	for fp: Array in perfil:
		var y_eje: float = fp[0] as float
		var rad: float = fp[1] as float
		var nr: Vector2 = fp[2] as Vector2
		var fila: Array = []
		for i: int in lados:
			var t: float = TAU * float(i) / float(lados)
			var rvec := Vector3(cos(t), 0.0, sin(t))
			fila.append([
				p0 + base * (Vector3(0.0, y_eje, 0.0) + rvec * rad),
				(base * (rvec * nr.x + Vector3.UP * nr.y)).normalized(),
			])
		anillos.append(fila)
	emitir_rejilla(anillos, color)


func agregar_toro(
	centro: Vector3, rx: float, rz: float, r_tubo: float,
	rotacion: Basis, color: Color, seg_mayor: int = 16, seg_menor: int = 8
) -> void:
	var anillos: Array = []
	for i: int in seg_mayor:
		var u: float = TAU * float(i) / float(seg_mayor)
		var c_tubo := Vector3(cos(u) * rx, 0.0, sin(u) * rz)
		var fuera: Vector3 = Vector3(-sin(u) * rx, 0.0, cos(u) * rz).normalized().cross(Vector3.UP).normalized()
		var fila: Array = []
		for j: int in seg_menor:
			var v: float = TAU * float(j) / float(seg_menor)
			var nl: Vector3 = fuera * cos(v) + Vector3.UP * sin(v)
			fila.append([centro + rotacion * (c_tubo + nl * r_tubo), (rotacion * nl).normalized()])
		anillos.append(fila)
	for i: int in seg_mayor:
		var a: Array = anillos[i] as Array
		var b: Array = anillos[(i + 1) % seg_mayor] as Array
		for j: int in seg_menor:
			var nj: int = (j + 1) % seg_menor
			emitir_tri(a[j], b[j], b[nj], color)
			emitir_tri(a[j], b[nj], a[nj], color)


func agregar_tubo_curvo(
	puntos: Array[Vector3], radios: Array[float], color: Color,
	lados: int = 10, cerrar_inicio: bool = true, cerrar_fin: bool = true
) -> void:
	if puntos.size() < 2:
		return
	var tangentes: Array[Vector3] = _tangentes(puntos)
	var nref: Vector3 = _base_desde_y(tangentes[0]).x
	var anillos: Array = []
	for k: int in puntos.size():
		var t: Vector3 = tangentes[k]
		nref = (nref - t * nref.dot(t)).normalized()
		if nref.length_squared() < 0.01:
			nref = _base_desde_y(t).x
		var bvec: Vector3 = t.cross(nref).normalized()
		if k == 0 and cerrar_inicio:
			anillos.append(_anillo_polo(puntos[0] - t * radios[0], -t, lados))
		var fila: Array = []
		for i: int in lados:
			var a: float = TAU * float(i) / float(lados)
			var n: Vector3 = (nref * cos(a) + bvec * sin(a)).normalized()
			fila.append([puntos[k] + n * radios[k], n])
		anillos.append(fila)
		if k == puntos.size() - 1 and cerrar_fin:
			anillos.append(_anillo_polo(puntos[k] + t * radios[k], t, lados))
	emitir_rejilla(anillos, color)


func emitir_rejilla(anillos: Array, color: Color) -> void:
	for k: int in range(anillos.size() - 1):
		var a: Array = anillos[k] as Array
		var b: Array = anillos[k + 1] as Array
		var n: int = a.size()
		for i: int in n:
			var j: int = (i + 1) % n
			emitir_tri(a[i], b[i], b[j], color)
			emitir_tri(a[i], b[j], a[j], color)


func emitir_tri(p0: Array, p1: Array, p2: Array, color: Color) -> void:
	var v0: Vector3 = p0[0] as Vector3
	var v1: Vector3 = p1[0] as Vector3
	var v2: Vector3 = p2[0] as Vector3
	var ncw: Vector3 = (v2 - v0).cross(v1 - v0)
	if ncw.length_squared() < 0.0000000001:
		return
	var n0: Vector3 = p0[1] as Vector3
	var n1: Vector3 = p1[1] as Vector3
	var n2: Vector3 = p2[1] as Vector3
	var ini: int = _vertices.size()
	if ncw.dot(n0 + n1 + n2) < 0.0:
		_vertices.append_array(PackedVector3Array([v0, v2, v1]))
		_normales.append_array(PackedVector3Array([n0, n2, n1]))
	else:
		_vertices.append_array(PackedVector3Array([v0, v1, v2]))
		_normales.append_array(PackedVector3Array([n0, n1, n2]))
	_colores.append_array(PackedColorArray([color, color, color]))
	_indices.append_array(PackedInt32Array([ini, ini + 1, ini + 2]))


func agregar_a_malla(malla: ArrayMesh, material: Material) -> void:
	if _vertices.is_empty():
		return
	var arreglos: Array = []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = _vertices
	arreglos[Mesh.ARRAY_NORMAL] = _normales
	arreglos[Mesh.ARRAY_COLOR] = _colores
	arreglos[Mesh.ARRAY_INDEX] = _indices
	var idx: int = malla.get_surface_count()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
	if material != null:
		malla.surface_set_material(idx, material)


func construir(material: Material) -> ArrayMesh:
	var malla := ArrayMesh.new()
	agregar_a_malla(malla, material)
	return malla


func _anillo_polo(pos: Vector3, normal: Vector3, lados: int) -> Array:
	var fila: Array = []
	for _i: int in lados:
		fila.append([pos, normal])
	return fila


func _tangentes(puntos: Array[Vector3]) -> Array[Vector3]:
	var res: Array[Vector3] = []
	var n: int = puntos.size()
	for i: int in n:
		var d: Vector3 = puntos[mini(n - 1, i + 1)] - puntos[maxi(0, i - 1)]
		res.append(Vector3.UP if d.length_squared() < 0.0000001 else d.normalized())
	return res


func _base_desde_y(ey: Vector3) -> Basis:
	var ref := Vector3.FORWARD if absf(ey.dot(Vector3.UP)) > 0.9 else Vector3.UP
	var ex: Vector3 = ref.cross(ey).normalized()
	return Basis(ex, ey, ex.cross(ey).normalized())
