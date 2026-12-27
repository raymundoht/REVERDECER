class_name ColisionCamara
extends RefCounted
## Calcula la distancia libre de la camara evitando obstaculos fisicos y relieve.

const ZOOM_INICIO_SOLTAR: float = 0.36
const ZOOM_FIN_SOLTAR: float = 0.45
const MARGEN_TERRENO: float = 0.42
const PASOS_TERRENO: int = 16
const REFINAMIENTO_TERRENO: int = 6


static func distancia_libre(
	mundo: World3D,
	planeta: Node3D,
	forma: Shape3D,
	excluidos: Array[RID],
	origen: Vector3,
	direccion: Vector3,
	distancia_deseada: float,
	nivel_zoom: float,
	enfoque: float
) -> float:
	var libre: float = distancia_deseada
	if enfoque <= 0.001 and planeta != null:
		libre = minf(libre, _distancia_terreno(planeta, origen, direccion, distancia_deseada))
	if nivel_zoom >= ZOOM_FIN_SOLTAR or mundo == null or mundo.direct_space_state == null:
		return libre
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma
	consulta.transform = Transform3D(Basis.IDENTITY, origen)
	consulta.motion = direccion * distancia_deseada
	consulta.collision_mask = 1
	consulta.exclude = excluidos
	var res: PackedFloat32Array = mundo.direct_space_state.cast_motion(consulta)
	if res.size() < 2 or res[0] >= 1.0:
		return libre
	var segura: float = maxf(0.0, distancia_deseada * res[0] - 0.04)
	if nivel_zoom > ZOOM_INICIO_SOLTAR:
		var mezcla: float = smoothstep(ZOOM_INICIO_SOLTAR, ZOOM_FIN_SOLTAR, nivel_zoom)
		segura = lerpf(segura, distancia_deseada, mezcla)
	return minf(libre, segura)


static func _distancia_terreno(
	planeta: Node3D,
	origen: Vector3,
	direccion: Vector3,
	distancia_deseada: float
) -> float:
	var centro: Vector3 = planeta.global_position
	var t_previo: float = 0.0
	for paso: int in range(1, PASOS_TERRENO + 1):
		var t: float = distancia_deseada * float(paso) / float(PASOS_TERRENO)
		if _bajo_margen(planeta, centro, origen + direccion * t):
			var bajo: float = t_previo
			var alto: float = t
			for _i: int in REFINAMIENTO_TERRENO:
				var medio: float = (bajo + alto) * 0.5
				if _bajo_margen(planeta, centro, origen + direccion * medio):
					alto = medio
				else:
					bajo = medio
			return maxf(0.0, bajo)
		t_previo = t
	return distancia_deseada


static func _bajo_margen(planeta: Node3D, centro: Vector3, punto: Vector3) -> bool:
	var radio_suelo: float = (
		planeta.call("radio_en_direccion", punto - centro) as float
		if planeta.has_method("radio_en_direccion")
		else planeta.get("radio") as float
	)
	return punto.distance_to(centro) < radio_suelo + MARGEN_TERRENO
