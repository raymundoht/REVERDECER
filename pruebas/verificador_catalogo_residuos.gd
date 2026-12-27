extends RefCounted
## Comprobaciones del catalogo de los nueve residuos trasladadas de la parcela.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const NOMBRES_ESPERADOS: Array[String] = [
	"Lata roja aplastada",
	"Lata azul aplastada",
	"Conserva abierta",
	"Botella de vidrio",
	"Frasco de vidrio",
	"Fragmentos de vidrio",
	"Botella PET aplastada",
	"Bidon con asa",
	"Vaso aplastado",
]
const DIMENSIONES_ESPERADAS: Dictionary = {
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


static func revisar_catalogo(mundo: Node3D) -> Dictionary:
	var nombres: Dictionary = {}
	var escenas: Dictionary = {}
	var sin_fisica: bool = true
	var conserva_clara: bool = false
	for tipo: int in NOMBRES_ESPERADOS.size():
		var datos: Resource = mundo.call("datos_tipo", tipo) as Resource
		var nombre: String = datos.get("nombre") as String
		nombres[nombre] = true
		var escena: PackedScene = datos.get("escena") as PackedScene
		if escena == null:
			continue
		escenas[escena.resource_path] = true
		var objeto: Node3D = escena.instantiate() as Node3D
		sin_fisica = sin_fisica and not (objeto is RigidBody3D)
		sin_fisica = sin_fisica and objeto.find_children(
			"*", "CollisionShape3D", true, false
		).is_empty()
		if nombre == "Conserva abierta":
			var cuerpo: MeshInstance3D = objeto.get_node("Cuerpo") as MeshInstance3D
			var mat: StandardMaterial3D = cuerpo.mesh.material as StandardMaterial3D
			conserva_clara = mat != null and mat.albedo_color.get_luminance() > 0.75
		objeto.free()
	var contiene_nombres: bool = nombres.size() == NOMBRES_ESPERADOS.size()
	for esperado: String in NOMBRES_ESPERADOS:
		contiene_nombres = contiene_nombres and nombres.has(esperado)
	return {
		"nombres": contiene_nombres,
		"escenas": escenas.size() == NOMBRES_ESPERADOS.size(),
		"sin_fisica": sin_fisica,
		"conserva_clara": conserva_clara,
	}


static func revisar_dimensiones(mundo: Node3D, padre: Node) -> bool:
	var correctas: bool = true
	var contenedor := Node3D.new()
	padre.add_child(contenedor)
	for tipo: int in NOMBRES_ESPERADOS.size():
		var datos: Resource = mundo.call("datos_tipo", tipo) as Resource
		var nombre: String = datos.get("nombre") as String
		var escena: PackedScene = datos.get("escena") as PackedScene
		var objeto: Node3D = escena.instantiate() as Node3D
		contenedor.add_child(objeto)
		var tamano: Vector3 = _limites_visuales(objeto, contenedor).size
		var esperado: Vector3 = DIMENSIONES_ESPERADAS[nombre] as Vector3
		for eje: int in 3:
			if esperado[eje] <= 0.0:
				continue
			var tolerancia: float = maxf(0.012, esperado[eje] * 0.15)
			correctas = correctas and absf(tamano[eje] - esperado[eje]) <= tolerancia
		objeto.free()
	contenedor.free()
	return correctas


static func revisar_apoyo_visual(
	mundo: Node3D,
	planeta: Node3D,
	padre: Node
) -> bool:
	var centro: Vector3 = planeta.global_position
	var radio: float = planeta.call("radio_en_direccion", Vector3.UP) as float
	var contenedor := Node3D.new()
	padre.add_child(contenedor)
	var correcto: bool = true
	for tipo: int in NOMBRES_ESPERADOS.size():
		var datos: Resource = mundo.call("datos_tipo", tipo) as Resource
		var altura: float = datos.get("altura_apoyo") as float
		var escena: PackedScene = datos.get("escena") as PackedScene
		var objeto: Node3D = escena.instantiate() as Node3D
		contenedor.add_child(objeto)
		objeto.global_position = centro + Vector3.UP * (radio + altura)
		var radio_minimo: float = INF
		for hijo: Node in objeto.find_children("*", "MeshInstance3D", true, false):
			var malla: MeshInstance3D = hijo as MeshInstance3D
			if malla.mesh == null:
				continue
			for vertice: Vector3 in malla.mesh.get_faces():
				radio_minimo = minf(
					radio_minimo, malla.to_global(vertice).distance_to(centro)
				)
		correcto = correcto and absf(radio_minimo - radio) <= 0.006
		objeto.free()
	contenedor.free()
	return correcto


static func revisar_mallas_compartidas(mundo: Node3D) -> bool:
	var mallas_por_tipo: Dictionary = {}
	var encontradas: int = 0
	for sector: Node in mundo.get_node("SectoresDetalle").get_children():
		for nodo: Node in sector.get_children():
			var instancia: MultiMeshInstance3D = nodo as MultiMeshInstance3D
			if instancia == null or instancia.multimesh == null:
				continue
			var nombre_tipo: String = instancia.name
			encontradas += 1
			if mallas_por_tipo.has(nombre_tipo):
				if instancia.multimesh.mesh != mallas_por_tipo[nombre_tipo]:
					return false
			else:
				mallas_por_tipo[nombre_tipo] = instancia.multimesh.mesh
	return encontradas > 0


static func tiene_giros_variados(registros: Array) -> bool:
	var giros: Dictionary = {}
	for indice: int in mini(36, registros.size()):
		var registro: RefCounted = registros[indice] as RefCounted
		var orientacion: Basis = registro.get("orientacion") as Basis
		var posicion: Vector3 = registro.get("posicion") as Vector3
		var marco: Basis = Geometria.crear_marco(posicion.normalized(), Vector3.FORWARD)
		var frente_local: Vector3 = marco.inverse() * (-orientacion.z)
		giros[roundi(rad_to_deg(atan2(frente_local.x, -frente_local.z)))] = true
	return giros.size() >= 12


static func _limites_visuales(nodo: Node3D, referencia: Node3D) -> AABB:
	var minimo := Vector3(INF, INF, INF)
	var maximo := Vector3(-INF, -INF, -INF)
	for hijo: Node in nodo.find_children("*", "MeshInstance3D", true, false):
		var malla: MeshInstance3D = hijo as MeshInstance3D
		if malla.mesh == null:
			continue
		var caja: AABB = malla.mesh.get_aabb()
		for esquina: int in 8:
			var punto: Vector3 = referencia.to_local(
				malla.to_global(caja.get_endpoint(esquina))
			)
			minimo = minimo.min(punto)
			maximo = maximo.max(punto)
	return AABB(minimo, maximo - minimo)
