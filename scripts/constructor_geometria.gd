class_name ConstructorGeometria
extends RefCounted
## Construye mallas procedurales con caras frontales horarias hacia fuera.

var _vertices := PackedVector3Array()
var _normales := PackedVector3Array()
var _indices := PackedInt32Array()


func agregar_triangulo(v0: Vector3, v1: Vector3, v2: Vector3, normal_esperada: Vector3) -> void:
	var normal_cara: Vector3 = (v2 - v0).cross(v1 - v0)
	if normal_cara.length_squared() < 0.0000000001:
		return
	var b: Vector3 = v1
	var c: Vector3 = v2
	if normal_cara.dot(normal_esperada) < 0.0:
		b = v2
		c = v1
		normal_cara = -normal_cara
	var n: Vector3 = normal_cara.normalized()
	_emitir(v0, b, c, n, n, n)


func agregar_triangulo_suave(
	v0: Vector3, v1: Vector3, v2: Vector3,
	n0: Vector3, n1: Vector3, n2: Vector3
) -> void:
	var normal_cara: Vector3 = (v2 - v0).cross(v1 - v0)
	if normal_cara.length_squared() < 0.0000000001:
		return
	if normal_cara.dot(n0 + n1 + n2) < 0.0:
		_emitir(v0, v2, v1, n0.normalized(), n2.normalized(), n1.normalized())
	else:
		_emitir(v0, v1, v2, n0.normalized(), n1.normalized(), n2.normalized())


func agregar_cuad(v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3, normal_esperada: Vector3) -> void:
	agregar_triangulo(v0, v1, v2, normal_esperada)
	agregar_triangulo(v0, v2, v3, normal_esperada)


func agregar_caja(centro: Vector3, tamano: Vector3, rotacion: Basis = Basis.IDENTITY) -> void:
	var h: Vector3 = tamano * 0.5
	var p: Array[Vector3] = [
		centro + rotacion * Vector3(-h.x, -h.y, -h.z),
		centro + rotacion * Vector3(h.x, -h.y, -h.z),
		centro + rotacion * Vector3(h.x, h.y, -h.z),
		centro + rotacion * Vector3(-h.x, h.y, -h.z),
		centro + rotacion * Vector3(-h.x, -h.y, h.z),
		centro + rotacion * Vector3(h.x, -h.y, h.z),
		centro + rotacion * Vector3(h.x, h.y, h.z),
		centro + rotacion * Vector3(-h.x, h.y, h.z),
	]
	agregar_cuad(p[0], p[3], p[2], p[1], rotacion * Vector3.FORWARD)
	agregar_cuad(p[4], p[5], p[6], p[7], rotacion * Vector3.BACK)
	agregar_cuad(p[0], p[4], p[7], p[3], rotacion * Vector3.LEFT)
	agregar_cuad(p[1], p[2], p[6], p[5], rotacion * Vector3.RIGHT)
	agregar_cuad(p[3], p[7], p[6], p[2], rotacion * Vector3.UP)
	agregar_cuad(p[0], p[1], p[5], p[4], rotacion * Vector3.DOWN)


func agregar_tubo_anillos(
	anillos: Array,
	cerrar_inicio: bool,
	cerrar_fin: bool,
	suave: bool = false,
	invertir_radial: bool = false
) -> void:
	if anillos.size() < 2:
		return
	var signo: float = -1.0 if invertir_radial else 1.0
	for k: int in range(anillos.size() - 1):
		var a: Array = anillos[k] as Array
		var b: Array = anillos[k + 1] as Array
		var ca: Vector3 = _promedio(a)
		var cb: Vector3 = _promedio(b)
		var centro_tramo: Vector3 = (ca + cb) * 0.5
		var n: int = a.size()
		for i: int in n:
			var j: int = (i + 1) % n
			var a0: Vector3 = a[i] as Vector3
			var a1: Vector3 = a[j] as Vector3
			var b0: Vector3 = b[i] as Vector3
			var b1: Vector3 = b[j] as Vector3
			if suave:
				var na0: Vector3 = (a0 - ca).normalized() * signo
				var na1: Vector3 = (a1 - ca).normalized() * signo
				var nb0: Vector3 = (b0 - cb).normalized() * signo
				var nb1: Vector3 = (b1 - cb).normalized() * signo
				agregar_triangulo_suave(a0, b0, b1, na0, nb0, nb1)
				agregar_triangulo_suave(a0, b1, a1, na0, nb1, na1)
			else:
				var medio: Vector3 = (a0 + a1 + b0 + b1) * 0.25
				agregar_cuad(a0, b0, b1, a1, (medio - centro_tramo) * signo)
	if cerrar_inicio:
		_cerrar_tapa(anillos[0] as Array, anillos[1] as Array)
	if cerrar_fin:
		_cerrar_tapa(anillos[anillos.size() - 1] as Array, anillos[anillos.size() - 2] as Array)


func agregar_cilindro_x(
	centro: Vector3, radio_inicio: float, radio_fin: float, largo: float,
	lados: int = 14, cerrar_inicio: bool = true, cerrar_fin: bool = true
) -> void:
	var x0: float = centro.x - largo * 0.5
	var x1: float = centro.x + largo * 0.5
	var a0: Array[Vector3] = _anillo_circular_x(x0, centro.y, centro.z, radio_inicio, lados)
	var a1: Array[Vector3] = _anillo_circular_x(x1, centro.y, centro.z, radio_fin, lados)
	agregar_tubo_anillos([a0, a1], cerrar_inicio, cerrar_fin, true)


func agregar_boquilla_x(
	centro: Vector3, radio_ext_0: float, radio_ext_1: float,
	radio_int_0: float, radio_int_1: float, largo: float, lados: int = 14
) -> void:
	var x0: float = centro.x - largo * 0.5
	var x1: float = centro.x + largo * 0.5
	var ext_0: Array[Vector3] = _anillo_circular_x(x0, centro.y, centro.z, radio_ext_0, lados)
	var ext_1: Array[Vector3] = _anillo_circular_x(x1, centro.y, centro.z, radio_ext_1, lados)
	var int_0: Array[Vector3] = _anillo_circular_x(x0, centro.y, centro.z, radio_int_0, lados)
	var int_1: Array[Vector3] = _anillo_circular_x(x1, centro.y, centro.z, radio_int_1, lados)
	agregar_tubo_anillos([ext_0, ext_1], false, false, true, false)
	agregar_tubo_anillos([int_0, int_1], false, false, true, true)
	for i: int in lados:
		var j: int = (i + 1) % lados
		agregar_cuad(ext_0[i], ext_0[j], int_0[j], int_0[i], Vector3.LEFT)
		agregar_cuad(ext_1[i], int_1[i], int_1[j], ext_1[j], Vector3.RIGHT)


func agregar_octaedro(centro: Vector3, radio: float, altura: float) -> void:
	var mitad: float = altura * 0.5
	var cima: Vector3 = centro + Vector3(0.0, mitad, 0.0)
	var base: Vector3 = centro + Vector3(0.0, -mitad, 0.0)
	var ecuador: Array[Vector3] = [
		centro + Vector3(radio, 0.0, 0.0), centro + Vector3(0.0, 0.0, radio),
		centro + Vector3(-radio, 0.0, 0.0), centro + Vector3(0.0, 0.0, -radio),
	]
	for i: int in 4:
		var j: int = (i + 1) % 4
		agregar_triangulo(cima, ecuador[i], ecuador[j], (ecuador[i] + ecuador[j] + cima) / 3.0 - centro)
		agregar_triangulo(base, ecuador[j], ecuador[i], (ecuador[i] + ecuador[j] + base) / 3.0 - centro)


func construir(material: Material) -> ArrayMesh:
	var malla := ArrayMesh.new()
	if _vertices.is_empty():
		return malla
	var arreglos: Array = []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = _vertices
	arreglos[Mesh.ARRAY_NORMAL] = _normales
	arreglos[Mesh.ARRAY_INDEX] = _indices
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
	if material != null:
		malla.surface_set_material(0, material)
	return malla


func _emitir(v0: Vector3, v1: Vector3, v2: Vector3, n0: Vector3, n1: Vector3, n2: Vector3) -> void:
	var inicio: int = _vertices.size()
	_vertices.append_array(PackedVector3Array([v0, v1, v2]))
	_normales.append_array(PackedVector3Array([n0, n1, n2]))
	_indices.append_array(PackedInt32Array([inicio, inicio + 1, inicio + 2]))


func _cerrar_tapa(anillo: Array, vecino: Array) -> void:
	var centro_tapa: Vector3 = _promedio(anillo)
	var normal_tapa: Vector3 = (centro_tapa - _promedio(vecino)).normalized()
	var n: int = anillo.size()
	for i: int in n:
		agregar_triangulo(centro_tapa, anillo[i] as Vector3, anillo[(i + 1) % n] as Vector3, normal_tapa)


func _anillo_circular_x(x: float, cy: float, cz: float, radio: float, lados: int) -> Array[Vector3]:
	var resultado: Array[Vector3] = []
	resultado.resize(lados)
	for i: int in lados:
		var angulo: float = TAU * float(i) / float(lados)
		resultado[i] = Vector3(x, cy + sin(angulo) * radio, cz + cos(angulo) * radio)
	return resultado


func _promedio(puntos: Array) -> Vector3:
	var suma := Vector3.ZERO
	for punto: Vector3 in puntos:
		suma += punto
	return suma / float(maxi(1, puntos.size()))
