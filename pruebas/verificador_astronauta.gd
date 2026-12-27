extends RefCounted
## Comprobaciones geometricas, de presupuesto y de apoyo para prueba_astronauta.gd.


static func contar_triangulos(raiz: Node3D) -> int:
	var total: int = 0
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var inst: MeshInstance3D = nodo as MeshInstance3D
		if inst.mesh != null:
			total += inst.mesh.get_faces().size() / 3
	return total


static func contar_draw_calls(raiz: Node3D) -> int:
	var total: int = 0
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var inst: MeshInstance3D = nodo as MeshInstance3D
		if inst.visible and inst.mesh != null:
			total += inst.mesh.get_surface_count()
	return total


static func contar_materiales(raiz: Node3D) -> int:
	var vistos: Dictionary = {}
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var inst: MeshInstance3D = nodo as MeshInstance3D
		if inst.mesh == null:
			continue
		for s: int in inst.mesh.get_surface_count():
			var mat: Material = inst.mesh.surface_get_material(s)
			if mat != null:
				vistos[mat] = true
	return vistos.size()


static func sin_cajas_con_aristas(raiz: Node3D) -> bool:
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var inst: MeshInstance3D = nodo as MeshInstance3D
		if inst.mesh is BoxMesh:
			return false
	return true


static func caras_horarias_y_normales(raiz: Node3D) -> bool:
	var comprobados: int = 0
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var inst: MeshInstance3D = nodo as MeshInstance3D
		if inst.mesh == null:
			continue
		for s: int in inst.mesh.get_surface_count():
			var arr: Array = inst.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] as PackedVector3Array
			var inds: PackedInt32Array = arr[Mesh.ARRAY_INDEX] as PackedInt32Array
			if verts.is_empty() or norms.size() != verts.size() or inds.is_empty():
				return false
			for i: int in range(0, inds.size(), 3):
				var v0: Vector3 = verts[inds[i]]
				var v1: Vector3 = verts[inds[i + 1]]
				var v2: Vector3 = verts[inds[i + 2]]
				var ncw: Vector3 = (v2 - v0).cross(v1 - v0)
				if ncw.length_squared() < 0.0000000001:
					return false
				var n0: Vector3 = norms[inds[i]]
				var n1: Vector3 = norms[inds[i + 1]]
				var n2: Vector3 = norms[inds[i + 2]]
				if absf(n0.length() - 1.0) > 0.05 or absf(n1.length() - 1.0) > 0.05 or absf(n2.length() - 1.0) > 0.05:
					return false
				if ncw.dot(n0 + n1 + n2) <= 0.0:
					return false
				comprobados += 1
	return comprobados > 1000


static func limites_y_locales(raiz: Node3D, excluir_antena: bool) -> Vector2:
	var min_y: float = INF
	var max_y: float = -INF
	var inv_raiz: Transform3D = raiz.global_transform.affine_inverse()
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var inst: MeshInstance3D = nodo as MeshInstance3D
		if inst.mesh == null:
			continue
		if excluir_antena and inst.name == "MallaAntena":
			continue
		var xf: Transform3D = inv_raiz * inst.global_transform
		for v: Vector3 in inst.mesh.get_faces():
			var y: float = (xf * v).y
			min_y = minf(min_y, y)
			max_y = maxf(max_y, y)
	return Vector2(min_y, max_y)


static func altura_pies_sobre_suelo(cuerpo: Node3D, centro_planeta: Vector3, planeta: Node3D) -> Vector2:
	var pie_izq: MeshInstance3D = cuerpo.get_node("Cadera/MusloIzquierdo/RodillaIzquierda/PieIzquierdo/MallaPieIzq") as MeshInstance3D
	var pie_der: MeshInstance3D = cuerpo.get_node("Cadera/MusloDerecho/RodillaDerecha/PieDerecho/MallaPieDer") as MeshInstance3D
	return Vector2(
		_min_altura_malla(pie_izq, centro_planeta, planeta),
		_min_altura_malla(pie_der, centro_planeta, planeta),
	)


static func _min_altura_malla(inst: MeshInstance3D, centro: Vector3, planeta: Node3D) -> float:
	var min_h: float = INF
	for v: Vector3 in inst.mesh.get_faces():
		var global: Vector3 = inst.to_global(v)
		var h: float = global.distance_to(centro) - (planeta.call("radio_en_direccion", global) as float)
		min_h = minf(min_h, h)
	return min_h


static func jerarquia_articulaciones_valida(cuerpo: Node3D) -> bool:
	var rutas: Array[String] = [
		"Cadera", "Cadera/Columna", "Cadera/Columna/Pecho",
		"Cadera/Columna/Pecho/Cuello", "Cadera/Columna/Pecho/Cuello/Cabeza",
		"Cadera/Columna/Pecho/Cuello/Cabeza/Antena",
		"Cadera/Columna/Pecho/HombroIzquierdo",
		"Cadera/Columna/Pecho/HombroIzquierdo/BrazoIzquierdo",
		"Cadera/Columna/Pecho/HombroIzquierdo/BrazoIzquierdo/CodoIzquierdo",
		"Cadera/Columna/Pecho/HombroIzquierdo/BrazoIzquierdo/CodoIzquierdo/ManoIzquierda",
		"Cadera/Columna/Pecho/HombroDerecho",
		"Cadera/Columna/Pecho/HombroDerecho/BrazoDerecho",
		"Cadera/Columna/Pecho/HombroDerecho/BrazoDerecho/CodoDerecho",
		"Cadera/Columna/Pecho/HombroDerecho/BrazoDerecho/CodoDerecho/ManoDerecha",
		"Cadera/MusloIzquierdo", "Cadera/MusloIzquierdo/RodillaIzquierda",
		"Cadera/MusloIzquierdo/RodillaIzquierda/PieIzquierdo",
		"Cadera/MusloDerecho", "Cadera/MusloDerecho/RodillaDerecha",
		"Cadera/MusloDerecho/RodillaDerecha/PieDerecho",
	]
	for ruta: String in rutas:
		if cuerpo.get_node_or_null(ruta) == null:
			return false
	var inv: Transform3D = cuerpo.global_transform.affine_inverse()
	var y_pie: float = (inv * (cuerpo.get_node("Cadera/MusloIzquierdo/RodillaIzquierda/PieIzquierdo") as Node3D).global_position).y
	var y_rodilla: float = (inv * (cuerpo.get_node("Cadera/MusloIzquierdo/RodillaIzquierda") as Node3D).global_position).y
	var y_cadera: float = (inv * (cuerpo.get_node("Cadera") as Node3D).global_position).y
	var y_pecho: float = (inv * (cuerpo.get_node("Cadera/Columna/Pecho") as Node3D).global_position).y
	var y_cabeza: float = (inv * (cuerpo.get_node("Cadera/Columna/Pecho/Cuello/Cabeza") as Node3D).global_position).y
	var y_antena: float = (inv * (cuerpo.get_node("Cadera/Columna/Pecho/Cuello/Cabeza/Antena") as Node3D).global_position).y
	return y_pie > 0.1 and y_pie < y_rodilla and y_rodilla < y_cadera and y_cadera < y_pecho and y_pecho < y_cabeza and y_cabeza < y_antena


static func colision_jugador_intacta(jugador: CharacterBody3D) -> bool:
	var col: CollisionShape3D = jugador.get_node_or_null("Colision") as CollisionShape3D
	if col == null or not (col.shape is CapsuleShape3D):
		return false
	var cap: CapsuleShape3D = col.shape as CapsuleShape3D
	var extra: Array[Node] = jugador.get_node("Cuerpo").find_children("*", "CollisionShape3D", true, false)
	return is_equal_approx(cap.radius, 0.4) and is_equal_approx(cap.height, 1.8) and is_equal_approx(col.position.y, 0.9) and extra.is_empty()
