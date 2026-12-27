class_name GeneradorMallasFormaciones
extends RefCounted
## Construye el catalogo compartido de mallas estilizadas, metricas y colisiones.

const Escultor = preload("res://scripts/constructor_rocas.gd")
const Geo = preload("res://scripts/geometria_rocas.gd")

const CAT_ROCA: int = 0
const CAT_RISCO: int = 1
const CAT_CRESTA: int = 2
const CAT_ARCO: int = 3

const CANTIDAD_ROCAS: int = 4
const CANTIDAD_RISCOS: int = 4
const CANTIDAD_CRESTAS: int = 3
const CANTIDAD_ARCOS: int = 2

const ANCHO_HUECO_ARCO_BASE: float = 8.4
const ALTO_HUECO_ARCO_BASE: float = 8.4
const ALTURA_ARCO_BASE: float = 14.0


static func construir_catalogo() -> Dictionary:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.86
	material.metallic = 0.0
	var mallas: Array[ArrayMesh] = []
	var tris: Array[int] = []
	var colisiones: Array[Dictionary] = []
	var metricas: Array[Dictionary] = []
	for i: int in CANTIDAD_ROCAS:
		_registrar(mallas, tris, colisiones, metricas, _crear_roca(i, material))
	for i: int in CANTIDAD_RISCOS:
		_registrar(mallas, tris, colisiones, metricas, _crear_risco(i, material))
	for i: int in CANTIDAD_CRESTAS:
		_registrar(mallas, tris, colisiones, metricas, _crear_cresta(i, material))
	for i: int in CANTIDAD_ARCOS:
		_registrar(mallas, tris, colisiones, metricas, _crear_arco(i, material))
	return {"material": material, "mallas": mallas, "triangulos": tris, "colisiones": colisiones, "metricas": metricas}


static func indice_variante(categoria: int, sub: int) -> int:
	match categoria:
		CAT_ROCA: return sub % CANTIDAD_ROCAS
		CAT_RISCO: return CANTIDAD_ROCAS + (sub % CANTIDAD_RISCOS)
		CAT_CRESTA: return CANTIDAD_ROCAS + CANTIDAD_RISCOS + (sub % CANTIDAD_CRESTAS)
		_: return CANTIDAD_ROCAS + CANTIDAD_RISCOS + CANTIDAD_CRESTAS + (sub % CANTIDAD_ARCOS)


static func _registrar(
	mallas: Array[ArrayMesh], tris: Array[int], colisiones: Array[Dictionary],
	metricas: Array[Dictionary], item: Dictionary
) -> void:
	var malla: ArrayMesh = item["malla"] as ArrayMesh
	mallas.append(malla)
	tris.append(item["triangulos"] as int)
	colisiones.append(item["colision"] as Dictionary)
	metricas.append(Geo.medir_malla(malla))


static func _crear_roca(indice: int, material: Material) -> Dictionary:
	var c := Escultor.new()
	var formas: Array[Vector3] = [
		Vector3(0.54, 0.48, 0.44),
		Vector3(0.60, 0.40, 0.48),
		Vector3(0.46, 0.56, 0.44),
		Vector3(0.58, 0.44, 0.40),
	]
	var inclin: Array[Vector3] = [
		Vector3(0.05, 0.0, -0.10), Vector3(-0.06, 0.2, 0.08),
		Vector3(0.08, -0.1, 0.09), Vector3(-0.04, 0.15, -0.12),
	]
	var rad: Vector3 = formas[indice]
	c.agregar_bloque_facetado(Vector3(0.0, rad.y * 0.34, 0.0), rad, Basis.from_euler(inclin[indice]), 1409 + indice * 137, 22.0, 0.26, Color.WHITE, 2, false)
	var malla: ArrayMesh = c.construir(material)
	var met: Dictionary = Geo.medir_malla(malla)
	var r_xz: float = met["radio_xz"] as float
	var hull: PackedVector3Array = Geo.prisma_octogonal(r_xz * 0.86, r_xz * 0.84, met["y_min"] as float, (met["y_max"] as float) * 0.92, 0.96)
	return {"malla": malla, "triangulos": c.cantidad_triangulos(), "colision": {"tipo": "convexo", "puntos": hull}}


static func _crear_risco(indice: int, material: Material) -> Dictionary:
	var c := Escultor.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2503 + indice * 149
	var ancho: float = 0.62 if indice % 2 == 0 else 0.72
	var fondo: float = 0.46 if indice % 2 == 0 else 0.40
	var capas: Array[Array] = [
		[Vector3(0.0, -0.26, 0.0), Vector3(ancho * 1.18, 0.36, fondo * 1.16), 0.92, 0.16],
		[Vector3(0.04, 0.14, 0.02), Vector3(ancho * 0.96, 0.20, fondo * 0.96), 0.98, 0.06],
		[Vector3(-0.06, 0.42, -0.02), Vector3(ancho * 0.84, 0.18, fondo * 0.84), 1.04, 0.04],
		[Vector3(0.05, 0.68, 0.03), Vector3(ancho * 0.68, 0.16, fondo * 0.68), 0.97, 0.03],
		[Vector3(-0.03, 0.88, -0.02), Vector3(ancho * 0.54, 0.13, fondo * 0.54), 1.08, 0.02],
	]
	for k: int in capas.size():
		var item: Array = capas[k] as Array
		var tono: float = item[2] as float
		var rot := Basis(Quaternion(Vector3.UP, rng.randf_range(-0.22, 0.22)))
		c.agregar_losa_estrato(item[0] as Vector3, item[1] as Vector3, rot, 3300 + indice * 53 + k * 19, 6, 0.20, item[3] as float, Color(tono, tono * 0.98, tono * 0.96))
	var lado_sign: float = 1.0 if indice % 2 == 0 else -1.0
	c.agregar_losa_estrato(Vector3(lado_sign * ancho * 0.62, 0.18, 0.08), Vector3(ancho * 0.52, 0.36, fondo * 0.72), Basis(Quaternion(Vector3.UP, 0.35 * lado_sign)), 3700 + indice * 31, 6, 0.22, 0.14, Color(0.95, 0.94, 0.93))
	var malla: ArrayMesh = c.construir(material)
	var met: Dictionary = Geo.medir_malla(malla)
	var aabb: AABB = met["aabb"] as AABB
	var hull: PackedVector3Array = Geo.prisma_octogonal(aabb.size.x * 0.42, aabb.size.z * 0.42, met["y_min"] as float, (met["y_max"] as float) * 0.94, 0.96)
	return {"malla": malla, "triangulos": c.cantidad_triangulos(), "colision": {"tipo": "convexo", "puntos": hull}}


static func _crear_cresta(indice: int, material: Material) -> Dictionary:
	var c := Escultor.new()
	c.agregar_losa_estrato(Vector3(0.0, -0.24, 0.0), Vector3(1.02, 0.38, 0.76), Basis.IDENTITY, 4500 + indice * 19, 6, 0.22, 0.22, Color(0.92, 0.90, 0.88))
	c.agregar_losa_estrato(Vector3(0.06, 0.10, -0.04), Vector3(0.82, 0.22, 0.62), Basis(Quaternion(Vector3.UP, 0.35)), 4580 + indice * 23, 6, 0.20, 0.12, Color(0.97, 0.95, 0.93))
	var bloques: Array[Array] = [
		[Vector3(0.0, 0.08, 0.0), 0.96, 0.50, 0.38, Vector3(0.05, 0.0, -0.07), 1.06],
		[Vector3(-0.52, -0.04, 0.08), 0.74, 0.44, 0.34, Vector3(-0.04, 0.35, 0.12), 0.98],
		[Vector3(0.50, -0.06, -0.06), 0.68, 0.42, 0.32, Vector3(0.07, -0.30, -0.10), 1.00],
	]
	if indice == 1:
		bloques[1] = [Vector3(-0.42, 0.02, 0.04), 0.88, 0.46, 0.34, Vector3(-0.04, 0.25, 0.09), 1.04]
	elif indice == 2:
		bloques.append([Vector3(0.08, -0.08, 0.36), 0.58, 0.38, 0.30, Vector3(-0.10, 0.2, 0.05), 0.95])
	for k: int in bloques.size():
		var b: Array = bloques[k] as Array
		var tono: float = b[5] as float
		var rot := Basis.from_euler((b[4] as Vector3) + Vector3(0.0, float(indice) * 0.55, 0.0))
		c.agregar_bloque_cresta(b[0] as Vector3, b[1] as float, b[2] as float, b[3] as float, rot, 4700 + indice * 59 + k * 23, Color(tono, tono * 0.99, tono * 0.98))
	var malla: ArrayMesh = c.construir(material)
	var met: Dictionary = Geo.medir_malla(malla)
	var aabb: AABB = met["aabb"] as AABB
	var hull: PackedVector3Array = Geo.prisma_octogonal(aabb.size.x * 0.40, aabb.size.z * 0.40, met["y_min"] as float, (met["y_max"] as float) * 0.88, 0.94)
	return {"malla": malla, "triangulos": c.cantidad_triangulos(), "colision": {"tipo": "convexo", "puntos": hull}}


static func _crear_arco(indice: int, material: Material) -> Dictionary:
	var c := Escultor.new()
	var s: float = 1.0 if indice == 0 else -1.0
	var bloques: Array[Array] = [
		[Vector3(-8.5 * s, -1.3, 0.0), Vector3(3.8, 3.0, 3.5), Vector3(0.0, 0.08, 0.02), 0.96, 0.16],
		[Vector3(-7.7 * s, 2.3, 0.10), Vector3(3.0, 1.85, 2.95), Vector3(0.02, -0.10, -0.04), 1.00, 0.08],
		[Vector3(-6.9 * s, 5.1, -0.08), Vector3(2.55, 1.80, 2.70), Vector3(-0.02, 0.06, -0.10 * s), 1.03, 0.05],
		[Vector3(-6.8 * s, 7.6, 0.04), Vector3(3.15, 1.45, 2.75), Vector3(0.0, 0.04, 0.18 * s), 1.06, 0.04],
		[Vector3(8.4 * s, -1.4, 0.08), Vector3(3.7, 2.9, 3.35), Vector3(0.0, -0.12, -0.02), 0.96, 0.16],
		[Vector3(7.6 * s, 2.2, -0.08), Vector3(2.9, 1.85, 2.85), Vector3(-0.02, 0.09, 0.04), 1.00, 0.08],
		[Vector3(6.8 * s, 5.0, 0.08), Vector3(2.45, 1.80, 2.65), Vector3(0.02, -0.07, 0.11 * s), 1.04, 0.05],
		[Vector3(6.7 * s, 7.5, -0.04), Vector3(3.10, 1.45, 2.70), Vector3(0.0, -0.05, -0.18 * s), 1.06, 0.04],
		[Vector3(-4.4 * s, 9.6, 0.0), Vector3(4.6, 1.42, 2.75), Vector3(0.0, 0.03, 0.25 * s), 1.08, 0.03],
		[Vector3(4.3 * s, 9.5, -0.04), Vector3(4.6, 1.42, 2.70), Vector3(0.0, -0.04, -0.25 * s), 1.09, 0.03],
		[Vector3(-0.2 * s, 11.2, 0.06), Vector3(6.7, 1.50, 2.65), Vector3(0.02, 0.03, 0.03 * s), 1.11, 0.02],
		[Vector3(-0.9 * s, 12.8, -0.06), Vector3(4.4, 1.32, 2.35), Vector3(-0.02, -0.04, -0.02), 1.14, 0.02],
	]
	for k: int in bloques.size():
		var b: Array = bloques[k] as Array
		var tono: float = b[3] as float
		c.agregar_losa_estrato(b[0] as Vector3, b[1] as Vector3, Basis.from_euler(b[2] as Vector3), 6100 + indice * 199 + k * 29, 7, 0.24, b[4] as float, Color(tono, tono * 0.98, tono * 0.95))
	var cajas: Array[Dictionary] = [
		{"centro": Vector3(-7.7 * s, 2.3, 0.0), "tamano": Vector3(6.8, 11.6, 6.4)},
		{"centro": Vector3(7.6 * s, 2.3, 0.0), "tamano": Vector3(6.6, 11.6, 6.2)},
		{"centro": Vector3(0.0, 11.1, 0.0), "tamano": Vector3(17.8, 5.4, 5.4)},
	]
	return {"malla": c.construir(material), "triangulos": c.cantidad_triangulos(), "colision": {"tipo": "cajas", "cajas": cajas}}
