extends RefCounted
## Comprobaciones de malla, costuras, cumbres, llanuras y paleta para prueba_relieve.gd.


static func estadisticas_malla(planeta: Node3D) -> Dictionary:
	var h_min: float = INF
	var h_max: float = -INF
	var pend_max: float = 0.0
	var radio: float = planeta.get("radio") as float
	var suma_arista: float = 0.0
	var conteo_aristas: int = 0
	var horaria_ok: bool = true
	var normales_ok: bool = true
	var verts_llanura: int = 0
	var verts_totales: int = 0
	var sumas: Array[Color] = [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]
	var conteos: Array[int] = [0, 0, 0, 0]
	for nodo: Node in planeta.get_node("Trozos").get_children():
		var arr: Array = (nodo as MeshInstance3D).mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] as PackedVector3Array
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] as PackedColorArray
		var idxs: PackedInt32Array = arr[Mesh.ARRAY_INDEX] as PackedInt32Array
		for i: int in verts.size():
			var v: Vector3 = verts[i]
			var h: float = v.length() - radio
			verts_totales += 1
			if absf(h) <= 1.5: verts_llanura += 1
			h_min = minf(h_min, h)
			h_max = maxf(h_max, h)
			var dot_n: float = norms[i].dot(v.normalized())
			normales_ok = normales_ok and dot_n > 0.7 and is_equal_approx(norms[i].length(), 1.0)
			var ang_v: float = rad_to_deg(acos(clampf(dot_n, -1.0, 1.0)))
			var cat: int = 3 if h > 24.0 else (2 if ang_v > 22.0 and h > 4.0 else (0 if h < -6.5 else (1 if absf(h) < 1.2 and ang_v < 4.0 else -1)))
			if cat >= 0:
				sumas[cat] += cols[i]
				conteos[cat] += 1
		for i: int in range(0, idxs.size(), 3):
			var v0: Vector3 = verts[idxs[i]]
			var v1: Vector3 = verts[idxs[i + 1]]
			var v2: Vector3 = verts[idxs[i + 2]]
			var centro: Vector3 = (v0 + v1 + v2) / 3.0
			var n_cw: Vector3 = (v2 - v0).cross(v1 - v0)
			horaria_ok = horaria_ok and n_cw.dot(centro) > 0.0
			pend_max = maxf(pend_max, rad_to_deg(acos(clampf(n_cw.normalized().dot(centro.normalized()), -1.0, 1.0))))
			suma_arista += v0.distance_to(v1)
			conteo_aristas += 1
	var col_v: Color = sumas[0] / maxf(conteos[0], 1)
	var col_l: Color = sumas[1] / maxf(conteos[1], 1)
	var col_r: Color = sumas[2] / maxf(conteos[2], 1)
	var col_c: Color = sumas[3] / maxf(conteos[3], 1)
	var paleta_ok: bool = (
		conteos[0] > 30 and conteos[1] > 1000 and conteos[2] > 100 and conteos[3] > 50
		and col_c.get_luminance() > col_l.get_luminance() + 0.12
		and col_v.get_luminance() < col_l.get_luminance() - 0.05
		and (col_r.b / maxf(col_r.r, 0.001)) > (col_l.b / maxf(col_l.r, 0.001)) * 2.0
	)
	return {
		"h_min": h_min, "h_max": h_max, "pend_max": pend_max,
		"fraccion_llanura": float(verts_llanura) / maxf(verts_totales, 1),
		"arista_media": suma_arista / maxf(conteo_aristas, 1),
		"horaria_ok": horaria_ok, "normales_ok": normales_ok, "paleta_ok": paleta_ok,
	}


static func contar_cumbres_separadas(planeta: Node3D) -> int:
	var relieve: RefCounted = planeta.call("relieve") as RefCounted
	var radio: float = planeta.get("radio") as float
	var seg: int = relieve.get("segmentos_por_cara") as int
	var lado: int = seg + 1
	var candidatas: Array[Dictionary] = []
	for cara: int in 6:
		var alts: PackedFloat32Array = relieve.call("alturas_cara", cara) as PackedFloat32Array
		var verts: PackedVector3Array = relieve.call("vertices_cara", cara) as PackedVector3Array
		for fila: int in range(1, seg):
			var fo: int = fila * lado
			for col: int in range(1, seg):
				var idx: int = fo + col
				var h: float = alts[idx]
				if h < 19.0:
					continue
				if h >= alts[idx - 1] and h >= alts[idx + 1] and h >= alts[idx - lado] and h >= alts[idx + lado] and h >= alts[idx - lado - 1] and h >= alts[idx - lado + 1] and h >= alts[idx + lado - 1] and h >= alts[idx + lado + 1]:
					candidatas.append({"dir": verts[idx].normalized(), "h": h})
	candidatas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["h"] as float) > (b["h"] as float))
	var aceptadas: Array[Vector3] = []
	for item: Dictionary in candidatas:
		var d: Vector3 = item["dir"] as Vector3
		var separada: bool = true
		for previa: Vector3 in aceptadas:
			if acos(clampf(d.dot(previa), -1.0, 1.0)) * radio < 42.0:
				separada = false
				break
		if separada:
			aceptadas.append(d)
	return aceptadas.size()


static func sin_grietas_ni_costuras(planeta: Node3D) -> bool:
	var registro: Dictionary = {}
	var parejas: int = 0
	for nodo: Node in planeta.get_node("Trozos").get_children():
		var arr: Array = (nodo as MeshInstance3D).mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] as PackedVector3Array
		var lado: int = roundi(sqrt(float(verts.size())))
		for fila: int in lado:
			var paso: int = 1 if (fila == 0 or fila == lado - 1) else lado - 1
			for col: int in range(0, lado, paso):
				var idx: int = fila * lado + col
				var v: Vector3 = verts[idx]
				var n: Vector3 = norms[idx]
				var clave := Vector3i(roundi(v.x * 50.0), roundi(v.y * 50.0), roundi(v.z * 50.0))
				if registro.has(clave):
					var prev: Array = registro[clave] as Array
					if v.distance_to(prev[0] as Vector3) > 0.001 or n.dot(prev[1] as Vector3) < 0.9995:
						return false
					parejas += 1
				else:
					registro[clave] = [v, n]
	return parejas >= 6000


static func error_maximo_contra_malla_real(planeta: Node3D, muestras: int = 240) -> float:
	var datos_trozos: Array[Dictionary] = []
	for nodo: Node in planeta.get_node("Trozos").get_children():
		var inst: MeshInstance3D = nodo as MeshInstance3D
		var arr: Array = inst.mesh.surface_get_arrays(0)
		datos_trozos.append({
			"aabb": inst.mesh.get_aabb().grow(1.0),
			"verts": arr[Mesh.ARRAY_VERTEX] as PackedVector3Array,
			"idxs": arr[Mesh.ARRAY_INDEX] as PackedInt32Array,
		})
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var error_max: float = 0.0
	var radio_max: float = (planeta.call("radio_maximo") as float) + 5.0
	for _i: int in muestras:
		var y: float = rng.randf_range(-1.0, 1.0)
		var ang: float = rng.randf_range(-PI, PI)
		var r_xy: float = sqrt(maxf(0.0, 1.0 - y * y))
		var dir := Vector3(cos(ang) * r_xy, y, sin(ang) * r_xy)
		var radio_malla: float = _rayo_contra_trozos(datos_trozos, dir, radio_max)
		if radio_malla < 0.0:
			return INF
		error_max = maxf(error_max, absf(radio_malla - (planeta.call("radio_en_direccion", dir) as float)))
	return error_max


static func _rayo_contra_trozos(trozos: Array[Dictionary], dir: Vector3, largo: float) -> float:
	var destino: Vector3 = dir * largo
	for trozo: Dictionary in trozos:
		if not (trozo["aabb"] as AABB).intersects_segment(Vector3.ZERO, destino):
			continue
		var verts: PackedVector3Array = trozo["verts"] as PackedVector3Array
		var idxs: PackedInt32Array = trozo["idxs"] as PackedInt32Array
		for i: int in range(0, idxs.size(), 3):
			var golpe: Variant = Geometry3D.ray_intersects_triangle(
				Vector3.ZERO, dir, verts[idxs[i]], verts[idxs[i + 1]], verts[idxs[i + 2]]
			)
			if golpe != null:
				return (golpe as Vector3).length()
	return -1.0
