class_name ConstructorRocas
extends RefCounted
## Esculpe bloques facetados con bisel suave, estratos angulosos y crestas rocosas.

const Geo = preload("res://scripts/geometria_rocas.gd")

var _verts := PackedVector3Array()
var _norms := PackedVector3Array()
var _cols := PackedColorArray()
var _idxs := PackedInt32Array()


func agregar_bloque_facetado(
	centro: Vector3, radios: Vector3, rotacion: Basis, semilla: int,
	suavizado: float = 20.0, ensanche_base: float = 0.24,
	tinte: Color = Color.WHITE, subdiv: int = 2, estilo_cresta: bool = false
) -> void:
	var base_geo: Dictionary = Geo.crear_icosfera(subdiv)
	var pts: PackedVector3Array = base_geo["vertices"] as PackedVector3Array
	var tris: PackedInt32Array = base_geo["indices"] as PackedInt32Array
	var planos: Array[Array] = Geo.generar_planos_corte(semilla, estilo_cresta)
	var deformados := PackedVector3Array()
	deformados.resize(pts.size())
	var cols := PackedColorArray()
	cols.resize(pts.size())
	for i: int in pts.size():
		var u: Vector3 = pts[i]
		var p: Vector3 = u * Geo.radio_planos_suave(u, planos, suavizado)
		if p.y < 0.0:
			var f_xz: float = 1.0 + ensanche_base * clampf(-p.y, 0.0, 1.0)
			p.x *= f_xz
			p.z *= f_xz
			p.y *= 0.90
		deformados[i] = centro + rotacion * Vector3(p.x * radios.x, p.y * radios.y, p.z * radios.z)
		var luz: float = lerpf(0.86, 1.12, clampf((p.y + 0.85) / 1.85, 0.0, 1.0))
		cols[i] = Color(tinte.r * luz, tinte.g * luz, tinte.b * luz, 1.0)
	_emitir_malla_biselada(deformados, tris, cols, 0.34)


func agregar_losa_estrato(
	centro: Vector3, radios: Vector3, rotacion: Basis, semilla: int,
	lados: int = 7, bisel: float = 0.22, ensanche_base: float = 0.12,
	tinte: Color = Color.WHITE
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var rads := PackedFloat32Array()
	rads.resize(lados)
	var angs := PackedFloat32Array()
	angs.resize(lados)
	var inc_x: float = rng.randf_range(-0.11, 0.11)
	var inc_z: float = rng.randf_range(-0.11, 0.11)
	for i: int in lados:
		rads[i] = rng.randf_range(0.84, 1.14)
		angs[i] = TAU * float(i) / float(lados) + rng.randf_range(-0.14, 0.14)
	var niveles: Array[Vector3] = [
		Vector3(-1.0, 0.86 + ensanche_base, 0.84),
		Vector3(-1.0 + bisel, 1.02 + ensanche_base * 0.5, 0.93),
		Vector3(1.0 - bisel, 0.97, 1.02),
		Vector3(1.0, 0.82, 1.11),
	]
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var tris := PackedInt32Array()
	for n: int in niveles.size():
		var nv: Vector3 = niveles[n]
		for i: int in lados:
			var a: float = angs[i]
			var r_ang: float = rads[i] * nv.y
			var lx: float = cos(a) * r_ang
			var lz: float = sin(a) * r_ang
			var ly: float = nv.x + (lx * inc_x + lz * inc_z) * (0.5 + 0.5 * nv.x)
			pts.append(centro + rotacion * Vector3(lx * radios.x, ly * radios.y, lz * radios.z))
			cols.append(Color(tinte.r * nv.z, tinte.g * nv.z, tinte.b * nv.z, 1.0))
	_cerrar_y_emitir_anillos(pts, cols, tris, lados, niveles.size(), centro + rotacion * Vector3(0.0, -radios.y, 0.0), centro + rotacion * Vector3(0.0, radios.y, 0.0), tinte, 0.28)


func agregar_bloque_cresta(
	base: Vector3, altura: float, rx_base: float, rz_base: float,
	rotacion: Basis, semilla: int, tinte: Color = Color.WHITE
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var lados: int = 6
	var rads := PackedFloat32Array()
	var angs := PackedFloat32Array()
	rads.resize(lados); angs.resize(lados)
	for i: int in lados:
		rads[i] = rng.randf_range(0.82, 1.16)
		angs[i] = TAU * float(i) / float(lados) + rng.randf_range(-0.15, 0.15)
	var niveles: Array[Array] = [
		[-altura * 0.34, 1.24, 0.84],
		[0.0, 1.06, 0.92],
		[altura * 0.44, 0.82, 1.00],
		[altura * 0.82, 0.56, 1.07],
		[altura * 1.00, 0.36, 1.12],
	]
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var tris := PackedInt32Array()
	var sesgo_x: float = rng.randf_range(-0.18, 0.18) * rx_base
	var incl_top: float = rng.randf_range(-0.16, 0.16) * altura
	for k: int in niveles.size():
		var h_niv: float = niveles[k][0] as float
		var esc: float = niveles[k][1] as float
		var luz: float = niveles[k][2] as float
		var t_k: float = float(k) / 4.0
		for i: int in lados:
			var a: float = angs[i]
			var lx: float = cos(a) * rx_base * rads[i] * esc + sesgo_x * t_k
			var lz: float = sin(a) * rz_base * rads[i] * esc
			var ly: float = h_niv + (cos(a) * incl_top * t_k)
			pts.append(base + rotacion * Vector3(lx, ly, lz))
			cols.append(Color(tinte.r * luz, tinte.g * luz, tinte.b * luz, 1.0))
	_cerrar_y_emitir_anillos(pts, cols, tris, lados, niveles.size(), base + rotacion * Vector3(0.0, -altura * 0.34, 0.0), base + rotacion * Vector3(sesgo_x, altura * 1.04, 0.0), tinte, 0.26)


func construir(material: Material) -> ArrayMesh:
	var malla := ArrayMesh.new()
	if _verts.is_empty():
		return malla
	var arreglos: Array = []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = _verts
	arreglos[Mesh.ARRAY_NORMAL] = _norms
	arreglos[Mesh.ARRAY_COLOR] = _cols
	arreglos[Mesh.ARRAY_INDEX] = _idxs
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
	if material != null:
		malla.surface_set_material(0, material)
	return malla


func cantidad_triangulos() -> int:
	return _idxs.size() / 3


func _cerrar_y_emitir_anillos(
	pts: PackedVector3Array, cols: PackedColorArray, tris: PackedInt32Array,
	lados: int, n_niveles: int, p_inf: Vector3, p_sup: Vector3, tinte: Color, mezcla: float
) -> void:
	var idx_inf: int = pts.size()
	pts.append(p_inf); cols.append(Color(tinte.r * 0.82, tinte.g * 0.82, tinte.b * 0.82, 1.0))
	var idx_sup: int = pts.size()
	pts.append(p_sup); cols.append(Color(tinte.r * 1.12, tinte.g * 1.12, tinte.b * 1.12, 1.0))
	for n: int in n_niveles - 1:
		var r0: int = n * lados; var r1: int = (n + 1) * lados
		for i: int in lados:
			var j: int = (i + 1) % lados
			tris.append_array(PackedInt32Array([r0 + i, r1 + j, r1 + i, r0 + i, r0 + j, r1 + j]))
	var top_ini: int = (n_niveles - 1) * lados
	for i: int in lados:
		var j: int = (i + 1) % lados
		tris.append_array(PackedInt32Array([idx_inf, i, j, idx_sup, top_ini + j, top_ini + i]))
	_emitir_malla_biselada(pts, tris, cols, mezcla)


func _emitir_malla_biselada(pts: PackedVector3Array, tris: PackedInt32Array, cols: PackedColorArray, mezcla_suave: float) -> void:
	var n_pts: int = pts.size()
	var centro := Vector3.ZERO
	for p: Vector3 in pts: centro += p
	centro /= float(maxi(1, n_pts))
	var norms_s := PackedVector3Array()
	norms_s.resize(n_pts)
	var corr := PackedInt32Array()
	corr.resize(tris.size())
	var n_caras: Array[Vector3] = []
	n_caras.resize(tris.size() / 3)
	for k: int in range(0, tris.size(), 3):
		var a: int = tris[k]; var b: int = tris[k + 1]; var c: int = tris[k + 2]
		var n_cw: Vector3 = (pts[c] - pts[a]).cross(pts[b] - pts[a])
		if n_cw.dot((pts[a] + pts[b] + pts[c]) / 3.0 - centro) < 0.0:
			var tmp: int = b; b = c; c = tmp; n_cw = -n_cw
		corr[k] = a; corr[k + 1] = b; corr[k + 2] = c
		norms_s[a] += n_cw; norms_s[b] += n_cw; norms_s[c] += n_cw
		n_caras[k / 3] = n_cw.normalized() if n_cw.length_squared() > 0.00000001 else Vector3.UP
	for i: int in n_pts:
		norms_s[i] = norms_s[i].normalized() if norms_s[i].length_squared() > 0.0000001 else Vector3.UP
	for t_i: int in n_caras.size():
		var nc: Vector3 = n_caras[t_i]
		var ini: int = _verts.size()
		for off: int in 3:
			var vi: int = corr[t_i * 3 + off]
			var nf: Vector3 = nc.lerp(norms_s[vi], mezcla_suave).normalized()
			_verts.append(pts[vi]); _norms.append(nf); _cols.append(cols[vi])
		_idxs.append_array(PackedInt32Array([ini, ini + 1, ini + 2]))
