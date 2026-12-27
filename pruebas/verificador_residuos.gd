extends RefCounted
## Comparaciones independientes para prueba_residuos.gd.


static func ids_en_radio_fuerza_bruta(
	registros: Array,
	posicion: Vector3,
	radio: float
) -> Array[int]:
	var ids: Array[int] = []
	var radio_cuadrado: float = radio * radio
	for registro: RefCounted in registros:
		if registro.get("en_suelo") and (
			(registro.get("posicion") as Vector3).distance_squared_to(posicion)
		) <= radio_cuadrado:
			ids.append(registro.get("id") as int)
	ids.sort()
	return ids


static func ids_consulta(registros: Array) -> Array[int]:
	var ids: Array[int] = []
	for registro: RefCounted in registros:
		ids.append(registro.get("id") as int)
	ids.sort()
	return ids


static func mas_cercano_fuerza_bruta(
	registros: Array,
	posicion: Vector3,
	radio: float
) -> RefCounted:
	var mejor: RefCounted = null
	var distancia_mejor: float = radio * radio
	for registro: RefCounted in registros:
		if not registro.get("en_suelo"):
			continue
		var distancia: float = (
			registro.get("posicion") as Vector3
		).distance_squared_to(posicion)
		if distancia <= distancia_mejor:
			distancia_mejor = distancia
			mejor = registro
	return mejor


static func misma_semilla(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for indice: int in range(0, a.size(), 37):
		var ra: RefCounted = a[indice] as RefCounted
		var rb: RefCounted = b[indice] as RefCounted
		if ra.get("tipo") != rb.get("tipo"):
			return false
		if not (ra.get("posicion") as Vector3).is_equal_approx(
			rb.get("posicion") as Vector3
		):
			return false
		if not (ra.get("orientacion") as Basis).is_equal_approx(
			rb.get("orientacion") as Basis
		):
			return false
	return true


static func punto_lejano_visible(mundo: Node3D, registro: RefCounted) -> bool:
	var material: int = registro.get("material") as int
	var indice: int = registro.get("indice_material") as int
	var puntos: Node = mundo.get_node("PuntosLejanos")
	return puntos.call("esta_visible", material, indice) as bool


static func instancias_visibles_detalle(mundo: Node3D) -> int:
	var total: int = 0
	for sector: Node in mundo.get_node("SectoresDetalle").get_children():
		if not (sector as Node3D).visible:
			continue
		for nodo: Node in sector.get_children():
			var instancia: MultiMeshInstance3D = nodo as MultiMeshInstance3D
			if instancia.visible:
				total += instancia.multimesh.visible_instance_count
	return total


static func montones_sin_filas(registros: Array) -> bool:
	var sumas: Dictionary = {}
	var conteos: Dictionary = {}
	for registro: RefCounted in registros:
		var grupo: int = registro.get("grupo") as int
		if grupo < 1:
			continue
		sumas[grupo] = (sumas.get(grupo, Vector3.ZERO) as Vector3) + (
			registro.get("posicion") as Vector3
		)
		conteos[grupo] = (conteos.get(grupo, 0) as int) + 1
	var centros: Array[Vector3] = []
	for grupo: int in sumas.keys():
		centros.append((sumas[grupo] as Vector3) / float(conteos[grupo] as int))
	if centros.size() < 20:
		return false
	var distancias: Array[float] = []
	var suma: float = 0.0
	for i: int in centros.size():
		var minima: float = INF
		for j: int in centros.size():
			if i == j:
				continue
			minima = minf(minima, centros[i].distance_to(centros[j]))
		distancias.append(minima)
		suma += minima
	var media: float = suma / float(distancias.size())
	var varianza: float = 0.0
	for d: float in distancias:
		varianza += (d - media) * (d - media)
	var desviacion: float = sqrt(varianza / float(distancias.size()))
	return desviacion / maxf(media, 0.001) >= 0.15
