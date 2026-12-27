class_name ConstructorSectoresFormaciones
extends RefCounted
## Agrupa formaciones en sectores MultiMeshInstance3D con AABB y distancia de vision.

const TipoRegistro = preload("res://scripts/registro_formacion.gd")


static func construir(
	contenedor: Node3D,
	registros: Array[TipoRegistro],
	catalogo: Dictionary,
	centro_planeta: Vector3,
	tamano_sector: float,
	es_grande: bool,
	distancia_vision: float
) -> Array[Dictionary]:
	for hijo: Node in contenedor.get_children():
		hijo.queue_free()
	var agrupados: Dictionary = {}
	for reg: TipoRegistro in registros:
		if reg.es_grande != es_grande:
			continue
		var clave := Vector3i(
			floori((reg.posicion.x - centro_planeta.x) / tamano_sector),
			floori((reg.posicion.y - centro_planeta.y) / tamano_sector),
			floori((reg.posicion.z - centro_planeta.z) / tamano_sector)
		)
		reg.sector = clave
		var lista: Array = agrupados.get(clave, [])
		lista.append(reg)
		agrupados[clave] = lista
	var mallas: Array = catalogo["mallas"] as Array
	var tris_var: Array = catalogo["triangulos"] as Array
	var sectores: Array[Dictionary] = []
	for clave: Vector3i in agrupados.keys():
		var lista: Array = agrupados[clave] as Array
		var nodo := Node3D.new()
		nodo.name = "%s_%d_%d_%d" % ["G" if es_grande else "P", clave.x, clave.y, clave.z]
		contenedor.add_child(nodo)
		var por_var: Dictionary = {}
		var aabb_sec := AABB()
		var primero: bool = true
		var tris_sec: int = 0
		for item: Variant in lista:
			var reg: TipoRegistro = item as TipoRegistro
			var sub: Array = por_var.get(reg.variante, [])
			sub.append(reg)
			por_var[reg.variante] = sub
			var caja := AABB(reg.posicion - Vector3.ONE * reg.radio_envolvente, Vector3.ONE * (reg.radio_envolvente * 2.0))
			aabb_sec = caja if primero else aabb_sec.merge(caja)
			primero = false
			tris_sec += tris_var[reg.variante] as int
		var draw_calls: int = 0
		for var_id: int in por_var.keys():
			var sub: Array = por_var[var_id] as Array
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = mallas[var_id] as ArrayMesh
			mm.instance_count = sub.size()
			for i: int in sub.size():
				var reg: TipoRegistro = sub[i] as TipoRegistro
				mm.set_instance_transform(i, reg.transform_visual())
				mm.set_instance_color(i, reg.color)
			var inst := MultiMeshInstance3D.new()
			inst.name = "V_%d" % var_id
			inst.multimesh = mm
			inst.custom_aabb = aabb_sec
			if not es_grande:
				inst.visibility_range_end = distancia_vision
				inst.visibility_range_end_margin = 16.0
				inst.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			nodo.add_child(inst)
			draw_calls += 1
		var c_sec: Vector3 = aabb_sec.get_center()
		var dir_c: Vector3 = (c_sec - centro_planeta).normalized() if not (c_sec - centro_planeta).is_zero_approx() else Vector3.UP
		sectores.append({
			"nodo": nodo, "centro": c_sec, "dir": dir_c,
			"radio": aabb_sec.size.length() * 0.5,
			"triangulos": tris_sec, "draw_calls": draw_calls,
		})
	return sectores
