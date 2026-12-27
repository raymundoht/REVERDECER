extends RefCounted
## Calculos puros usados por prueba_parcela.gd.


static func revisar_datos(
	residuos: Array[Node],
	nombres_esperados: Array[String]
) -> Dictionary:
	var cantidades: Dictionary = {0: 0, 1: 0, 2: 0}
	var nombres: Dictionary = {}
	var escenas: Dictionary = {}
	var sin_fisica: bool = true
	for nodo: Node in residuos:
		var objeto: Node3D = nodo as Node3D
		var datos: Resource = objeto.get("datos") as Resource if objeto != null else null
		if datos == null:
			continue
		var material: int = datos.get("material") as int
		cantidades[material] = cantidades.get(material, 0) + 1
		var nombre: String = datos.get("nombre") as String
		nombres[nombre] = true
		var escena: PackedScene = datos.get("escena") as PackedScene
		if escena != null:
			escenas[escena.resource_path] = true
		sin_fisica = sin_fisica and not (objeto is RigidBody3D)
		sin_fisica = sin_fisica and objeto.find_children(
			"*", "CollisionShape3D", true, false
		).is_empty()
	var contiene_nombres: bool = nombres.size() == nombres_esperados.size()
	for esperado: String in nombres_esperados:
		contiene_nombres = contiene_nombres and nombres.has(esperado)
	return {
		"metal": cantidades.get(0, 0) == 12,
		"vidrio": cantidades.get(1, 0) == 12,
		"plastico": cantidades.get(2, 0) == 12,
		"nombres": contiene_nombres,
		"escenas": escenas.size() == 9,
		"sin_fisica": sin_fisica,
	}


static func revisar_distribucion(
	residuos: Array[Node],
	parcela: Node3D,
	planeta: Node3D
) -> Dictionary:
	var separados: bool = true
	var apoyados: bool = true
	var limites: bool = true
	var lejos: bool = true
	var giros: Dictionary = {}
	var centro: Vector3 = planeta.global_position
	var radio: float = planeta.get("radio") as float
	var inicio: Vector3 = centro + Vector3.UP * radio
	for indice: int in residuos.size():
		var objeto: Node3D = residuos[indice] as Node3D
		var datos: Resource = objeto.get("datos") as Resource
		if datos == null:
			apoyados = false
			continue
		var altura: float = datos.get("altura_apoyo") as float
		apoyados = apoyados and absf(
			objeto.global_position.distance_to(centro) - (radio + altura + 0.001)
		) < 0.003
		var local: Vector3 = parcela.to_local(objeto.global_position)
		limites = limites and absf(local.x) <= 7.75 and absf(local.z) <= 7.75
		var angulo_inicio: float = acos(clampf(
			(objeto.global_position - centro).normalized().dot((inicio - centro).normalized()),
			-1.0, 1.0
		))
		lejos = lejos and angulo_inicio * radio >= 2.0
		var frente_local: Vector3 = parcela.global_basis.inverse() * (-objeto.global_basis.z)
		giros[roundi(rad_to_deg(atan2(frente_local.x, -frente_local.z)))] = true
		for otro_indice: int in range(indice + 1, residuos.size()):
			var otro: Node3D = residuos[otro_indice] as Node3D
			separados = separados and objeto.global_position.distance_to(
				otro.global_position
			) >= 0.5
	return {
		"separados": separados,
		"apoyados": apoyados,
		"limites": limites,
		"lejos": lejos,
		"giros": giros.size() >= 12,
	}


static func revisar_apoyo_visual(planeta: Node3D, residuos: Array[Node]) -> bool:
	var centro: Vector3 = planeta.global_position
	var radio: float = planeta.get("radio") as float
	for nodo: Node in residuos:
		var radio_minimo: float = INF
		var mallas: Array[Node] = nodo.find_children("*", "MeshInstance3D", true, false)
		for hijo: Node in mallas:
			var malla: MeshInstance3D = hijo as MeshInstance3D
			if malla.mesh == null:
				continue
			for vertice: Vector3 in malla.mesh.get_faces():
				radio_minimo = minf(
					radio_minimo, malla.to_global(vertice).distance_to(centro)
				)
		if absf(radio_minimo - (radio + 0.001)) > 0.006:
			return false
	return true


static func conserva_es_clara(residuos: Array[Node]) -> bool:
	for nodo: Node in residuos:
		var datos: Resource = nodo.get("datos") as Resource
		if datos != null and datos.get("nombre") == "Conserva abierta":
			var cuerpo: MeshInstance3D = nodo.get_node("Cuerpo") as MeshInstance3D
			var material: StandardMaterial3D = cuerpo.mesh.material as StandardMaterial3D
			return material != null and material.albedo_color.get_luminance() > 0.75
	return false


static func revisar_dimensiones(residuos: Array[Node], padre: Node) -> bool:
	var esperadas: Dictionary = {
		"Lata roja aplastada": Vector3(0.1125, 0.195, 0.0),
		"Lata azul aplastada": Vector3(0.195, 0.0, 0.1125),
		"Conserva abierta": Vector3(0.21, 0.1425, 0.0),
		"Botella de vidrio": Vector3(0.12, 0.345, 0.0),
		"Frasco de vidrio": Vector3(0.18, 0.195, 0.0),
		"Fragmentos de vidrio": Vector3(0.24, 0.0, 0.15),
		"Botella PET aplastada": Vector3(0.315, 0.0, 0.12),
		"Bidon con asa": Vector3(0.285, 0.39, 0.165),
		"Vaso aplastado": Vector3(0.1425, 0.21, 0.0),
	}
	var revisadas: Dictionary = {}
	var correctas: bool = true
	var contenedor := Node3D.new()
	padre.add_child(contenedor)
	for nodo: Node in residuos:
		var datos: Resource = nodo.get("datos") as Resource
		var nombre: String = datos.get("nombre") as String
		if revisadas.has(nombre):
			continue
		revisadas[nombre] = true
		var escena: PackedScene = datos.get("escena") as PackedScene
		var objeto: Node3D = escena.instantiate() as Node3D
		contenedor.add_child(objeto)
		var tamano: Vector3 = _limites_visuales(objeto, contenedor).size
		var esperado: Vector3 = esperadas[nombre] as Vector3
		for eje: int in 3:
			if esperado[eje] <= 0.0:
				continue
			var tolerancia: float = maxf(0.012, esperado[eje] * 0.15)
			correctas = correctas and absf(tamano[eje] - esperado[eje]) <= tolerancia
		objeto.free()
	contenedor.free()
	return correctas


static func revisar_recursos_compartidos(residuos: Array[Node]) -> bool:
	var primera_malla_por_tipo: Dictionary = {}
	for nodo: Node in residuos:
		var objeto: Node3D = nodo as Node3D
		var datos: Resource = objeto.get("datos") as Resource
		var nombre: String = datos.get("nombre") as String
		var mallas: Array[Node] = objeto.find_children("*", "MeshInstance3D", true, false)
		if mallas.is_empty():
			return false
		var malla: MeshInstance3D = mallas[0] as MeshInstance3D
		if primera_malla_por_tipo.has(nombre):
			var primera: MeshInstance3D = primera_malla_por_tipo[nombre] as MeshInstance3D
			if malla.mesh != primera.mesh or malla.mesh.material != primera.mesh.material:
				return false
		else:
			primera_malla_por_tipo[nombre] = malla
	return true


static func _limites_visuales(nodo: Node3D, referencia: Node3D) -> AABB:
	var minimo := Vector3(INF, INF, INF)
	var maximo := Vector3(-INF, -INF, -INF)
	var mallas: Array[Node] = nodo.find_children("*", "MeshInstance3D", true, false)
	for hijo: Node in mallas:
		var malla: MeshInstance3D = hijo as MeshInstance3D
		if malla.mesh == null:
			continue
		var caja: AABB = malla.mesh.get_aabb()
		for esquina: int in 8:
			var punto: Vector3 = referencia.to_local(malla.to_global(caja.get_endpoint(esquina)))
			minimo = minimo.min(punto)
			maximo = maximo.max(punto)
	return AABB(minimo, maximo - minimo)
