extends RefCounted
## Comprobaciones geometricas, fisicas y de presupuesto para prueba_nave.gd.


static func contar_triangulos(nave: Node3D) -> int:
	var total: int = 0
	for nodo: Node in nave.get_node("CuerpoVisual").find_children("*", "MeshInstance3D", true, false):
		var instancia: MeshInstance3D = nodo as MeshInstance3D
		if instancia.mesh != null:
			total += instancia.mesh.get_faces().size() / 3
	return total


static func contar_draw_calls(nave: Node3D) -> int:
	var total: int = 0
	for nodo: Node in nave.get_node("CuerpoVisual").find_children("*", "MeshInstance3D", true, false):
		var instancia: MeshInstance3D = nodo as MeshInstance3D
		if instancia.visible and instancia.mesh != null:
			total += instancia.mesh.get_surface_count()
	return total


static func contar_materiales_distintos(nave: Node3D) -> int:
	var materiales: Dictionary = {}
	for nodo: Node in nave.get_node("CuerpoVisual").find_children("*", "MeshInstance3D", true, false):
		var instancia: MeshInstance3D = nodo as MeshInstance3D
		if instancia.mesh == null:
			continue
		for s: int in instancia.mesh.get_surface_count():
			var mat: Material = instancia.mesh.surface_get_material(s)
			if mat != null:
				materiales[mat] = true
	return materiales.size()


static func largo_local(nave: Node3D) -> float:
	var min_x: float = INF
	var max_x: float = -INF
	for nodo: Node in nave.get_node("CuerpoVisual").find_children("*", "MeshInstance3D", true, false):
		var instancia: MeshInstance3D = nodo as MeshInstance3D
		if instancia.mesh == null:
			continue
		var aabb: AABB = instancia.mesh.get_aabb()
		min_x = minf(min_x, aabb.position.x)
		max_x = maxf(max_x, aabb.end.x)
	return max_x - min_x


static func caras_horarias_hacia_fuera(nave: Node3D) -> bool:
	var comprobados: int = 0
	for nodo: Node in nave.find_children("*", "MeshInstance3D", true, false):
		var instancia: MeshInstance3D = nodo as MeshInstance3D
		if instancia.mesh == null:
			continue
		for s: int in instancia.mesh.get_surface_count():
			var arreglos: Array = instancia.mesh.surface_get_arrays(s)
			var vertices: PackedVector3Array = arreglos[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var normales: PackedVector3Array = arreglos[Mesh.ARRAY_NORMAL] as PackedVector3Array
			var indices: PackedInt32Array = arreglos[Mesh.ARRAY_INDEX] as PackedInt32Array
			for i: int in range(0, indices.size(), 3):
				var v0: Vector3 = vertices[indices[i]]
				var v1: Vector3 = vertices[indices[i + 1]]
				var v2: Vector3 = vertices[indices[i + 2]]
				var normal_cw: Vector3 = (v2 - v0).cross(v1 - v0)
				if normal_cw.length_squared() < 0.0000000001:
					return false
				var normal_media: Vector3 = normales[indices[i]] + normales[indices[i + 1]] + normales[indices[i + 2]]
				if normal_cw.dot(normal_media) <= 0.0:
					return false
				comprobados += 1
	return comprobados > 0


static func apoyo_sin_flotar(nave: Node3D, centro: Vector3, planeta: Node3D) -> bool:
	var casco: MeshInstance3D = nave.get_node("CuerpoVisual/Casco") as MeshInstance3D
	var metal: MeshInstance3D = nave.get_node("CuerpoVisual/MetalOscuro") as MeshInstance3D
	if casco == null or casco.mesh == null or metal == null or metal.mesh == null:
		return false
	var min_popa: float = INF
	var min_centro: float = INF
	var min_proa: float = INF
	for v: Vector3 in casco.mesh.get_faces():
		var vg: Vector3 = casco.to_global(v)
		var delta_r: float = vg.distance_to(centro) - (planeta.call("radio_en_direccion", vg - centro) as float)
		if v.x < -6.0:
			min_popa = minf(min_popa, delta_r)
		elif v.x > 6.0:
			min_proa = minf(min_proa, delta_r)
		else:
			min_centro = minf(min_centro, delta_r)
	var min_punta_rampa: float = INF
	for v: Vector3 in metal.mesh.get_faces():
		if v.z < -4.8:
			var vg: Vector3 = metal.to_global(v)
			min_punta_rampa = minf(min_punta_rampa, vg.distance_to(centro) - (planeta.call("radio_en_direccion", vg - centro) as float))
	return min_popa <= 0.0 and min_centro <= 0.0 and min_proa <= 0.0 and min_punta_rampa <= 0.0


static func visible_sin_tapar_residuos(nave: Node3D, jugador: CharacterBody3D, residuos_frente: Vector3) -> Dictionary:
	var camara: Camera3D = jugador.get_node("PivoteCamara/Camara") as Camera3D
	var centro_visual: Vector3 = nave.to_global(Vector3(0.0, 2.5, -2.0))
	var en_derecha: bool = camara.unproject_position(centro_visual).x > camara.get_viewport().get_visible_rect().size.x * 0.5
	var consulta := PhysicsRayQueryParameters3D.create(camara.global_position, residuos_frente, 1)
	consulta.exclude = [jugador.get_rid()]
	var golpe: Dictionary = nave.get_world_3d().direct_space_state.intersect_ray(consulta)
	return {
		"visible": camara.is_position_in_frustum(centro_visual) and en_derecha,
		"libre": golpe.is_empty() or golpe["collider"] != nave.get_node("ColisionNave"),
	}


static func punto_dentro_nave(nave: Node3D, punto_global: Vector3) -> bool:
	var colision: StaticBody3D = nave.get_node("ColisionNave") as StaticBody3D
	var consulta := PhysicsPointQueryParameters3D.new()
	consulta.position = punto_global
	consulta.collision_mask = 1
	for golpe: Dictionary in nave.get_world_3d().direct_space_state.intersect_point(consulta):
		if golpe["collider"] == colision:
			return true
	var p: Vector3 = nave.to_local(punto_global)
	var semi_z: float = _semi_ancho_casco(p.x)
	var en_casco: bool = semi_z > 0.0 and absf(p.z) < semi_z and p.y > 0.0 and p.y < 5.0
	var en_turbinas: bool = p.x > -7.2 and p.x < -0.7 and absf(p.z) < 2.5 and p.y > 4.6 and p.y < 6.4
	var en_rampa: bool = absf(p.x) < 1.55 and p.z > -5.25 and p.z < -2.6 and p.y > 0.0 and p.y < 1.2
	return en_casco or en_turbinas or en_rampa


static func marcadores_validos(nave: Node3D, centro: Vector3, planeta: Node3D) -> Dictionary:
	var venta: Marker3D = nave.call("punto_venta") as Marker3D
	var estaciones: Array = nave.call("estaciones_mejora") as Array
	var muelles: Array = nave.call("muelles_robot") as Array
	var todos: Array[Marker3D] = []
	if venta != null:
		todos.append(venta)
	for m: Variant in estaciones + muelles:
		if m is Marker3D:
			todos.append(m as Marker3D)
	var sobre_suelo: bool = todos.size() == 10
	var frente_nave: bool = todos.size() == 10
	var separados: bool = todos.size() == 10
	for i: int in todos.size():
		var pos: Vector3 = todos[i].global_position
		var arriba: Vector3 = (pos - centro).normalized()
		var radio_local: float = planeta.call("radio_en_direccion", pos - centro) as float
		sobre_suelo = sobre_suelo and absf(pos.distance_to(centro) - radio_local) < 0.01 and todos[i].global_basis.y.dot(arriba) > 0.999
		frente_nave = (
			frente_nave and nave.to_local(pos).z < -3.2
			and not (nave.call("esta_en_huella", pos) as bool)
			and (nave.call("esta_en_zona_servicio", pos) as bool)
		)
		for j: int in range(i + 1, todos.size()):
			separados = separados and pos.distance_to(todos[j].global_position) >= 1.5
	return {
		"cantidad": venta != null and estaciones.size() == 3 and muelles.size() == 6,
		"sobre_suelo": sobre_suelo, "frente_nave": frente_nave, "separados": separados,
	}


static func indicador_lejano_distinto(nave: Node3D, jugador: Node3D) -> bool:
	var m_nave: MeshInstance3D = nave.get_node("MarcadorNave") as MeshInstance3D
	var m_jug: MeshInstance3D = jugador.get_node("MarcadorJugador") as MeshInstance3D
	var mat_nave: StandardMaterial3D = m_nave.mesh.surface_get_material(0) as StandardMaterial3D
	var mat_jug: StandardMaterial3D = m_jug.mesh.material as StandardMaterial3D
	return (
		m_nave.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		and m_nave.mesh != m_jug.mesh and mat_nave != null and mat_jug != null
		and not mat_nave.albedo_color.is_equal_approx(mat_jug.albedo_color)
	)


static func resumen_residuos_base(nave: Node3D, registros: Array) -> Dictionary:
	var en_base: int = 0
	var materiales: Array[int] = [0, 0, 0]
	for reg: RefCounted in registros:
		materiales[reg.get("material") as int] += 1
		if nave.call("esta_en_zona_base", reg.get("posicion") as Vector3, 0.0) as bool:
			en_base += 1
	return {"en_base": en_base, "total": registros.size(), "materiales": materiales}


static func _semi_ancho_casco(x: float) -> float:
	if x < -9.6 or x > 9.9:
		return 0.0
	if x < -8.2:
		return lerpf(1.9, 2.45, (x + 9.6) / 1.4)
	if x < -6.8:
		return lerpf(2.45, 2.80, (x + 8.2) / 1.4)
	if x <= 5.4:
		return 2.80
	if x <= 7.6:
		return lerpf(2.80, 2.25, (x - 5.4) / 2.2)
	if x <= 9.3:
		return lerpf(2.25, 1.45, (x - 7.6) / 1.7)
	return lerpf(1.45, 0.95, (x - 9.3) / 0.6)
