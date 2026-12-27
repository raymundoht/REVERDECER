class_name GeometriaRocas
extends RefCounted
## Utilidades geometricas para esculpir bloques facetados y medir mallas.


static func crear_icosfera(subdiv: int) -> Dictionary:
	var t: float = (1.0 + sqrt(5.0)) * 0.5
	var verts: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1),
	]
	for i: int in verts.size():
		verts[i] = verts[i].normalized()
	var idxs: Array[int] = [
		0,11,5, 0,5,1, 0,1,7, 0,7,10, 0,10,11, 1,5,9, 5,11,4, 11,10,2, 10,7,6, 7,1,8,
		3,9,4, 3,4,2, 3,2,6, 3,6,8, 3,8,9, 4,9,5, 2,4,11, 6,2,10, 8,6,7, 9,8,1,
	]
	for _s: int in subdiv:
		var cache: Dictionary = {}
		var nuevos: Array[int] = []
		for k: int in range(0, idxs.size(), 3):
			var a: int = idxs[k]
			var b: int = idxs[k + 1]
			var c: int = idxs[k + 2]
			var ab: int = _punto_medio(a, b, verts, cache)
			var bc: int = _punto_medio(b, c, verts, cache)
			var ca: int = _punto_medio(c, a, verts, cache)
			nuevos.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		idxs = nuevos
	return {"vertices": PackedVector3Array(verts), "indices": PackedInt32Array(idxs)}


static func generar_planos_corte(semilla: int, estilo_cresta: bool = false) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var planos: Array[Array] = [
		[Vector3.DOWN, 0.72],
		[Vector3(rng.randf_range(-0.38, 0.38), 0.92, rng.randf_range(-0.35, 0.35)).normalized(), rng.randf_range(0.72, 0.88)],
	]
	var lados_lat: int = 5 if estilo_cresta else 6
	for i: int in lados_lat:
		var a: float = TAU * float(i) / float(lados_lat) + rng.randf_range(-0.30, 0.30)
		var elev: float = rng.randf_range(0.05, 0.45) if estilo_cresta else rng.randf_range(-0.10, 0.36)
		var dir := Vector3(cos(a) * cos(elev), sin(elev), sin(a) * cos(elev)).normalized()
		planos.append([dir, rng.randf_range(0.68, 0.94)])
	for j: int in 3:
		var a: float = TAU * float(j) / 3.0 + rng.randf_range(-0.45, 0.45)
		var dir := Vector3(cos(a) * 0.68, 0.73, sin(a) * 0.68).normalized()
		planos.append([dir, rng.randf_range(0.70, 0.88)])
	return planos


static func radio_planos_suave(u: Vector3, planos: Array[Array], p_exp: float) -> float:
	var suma: float = 0.0
	for pl: Array in planos:
		var prod: float = u.dot(pl[0] as Vector3)
		if prod > 0.0:
			suma += pow(prod / (pl[1] as float), p_exp)
	return 1.0 / pow(maxf(suma, 0.0001), 1.0 / p_exp)


static func medir_malla(malla: ArrayMesh) -> Dictionary:
	var verts: PackedVector3Array = malla.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var r_xz: float = 0.0
	var y_min: float = INF
	var y_max: float = -INF
	var r_xyz: float = 0.0
	for v: Vector3 in verts:
		r_xz = maxf(r_xz, sqrt(v.x * v.x + v.z * v.z))
		y_min = minf(y_min, v.y)
		y_max = maxf(y_max, v.y)
		r_xyz = maxf(r_xyz, v.length())
	return {"radio_xz": r_xz, "y_min": y_min, "y_max": y_max, "radio_xyz": r_xyz, "aabb": malla.get_aabb()}


static func prisma_octogonal(rx: float, rz: float, y_min: float, y_max: float, factor_top: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i: int in 8:
		var a: float = TAU * float(i) / 8.0
		pts.append(Vector3(cos(a) * rx, y_min, sin(a) * rz))
		pts.append(Vector3(cos(a) * rx * factor_top, y_max, sin(a) * rz * factor_top))
	return pts


static func _punto_medio(a: int, b: int, verts: Array[Vector3], cache: Dictionary) -> int:
	var clave := Vector2i(mini(a, b), maxi(a, b))
	if cache.has(clave):
		return cache[clave] as int
	var idx: int = verts.size()
	verts.append((verts[a] + verts[b]).normalized())
	cache[clave] = idx
	return idx
