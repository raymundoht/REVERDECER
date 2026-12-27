class_name GeneradorResiduosMundo
extends RefCounted
## Genera residuos deterministas apoyados y alineados con el relieve del planeta.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")
const CANTIDAD_CERCA: int = 36
const PROPORCION_SUELTOS: float = 0.15
const MARGEN_BASE: float = 0.5
const MARGEN_FORMACION: float = 1.05
const ORO: float = 0.61803398875


static func generar(
	datos_tipos: Array[Resource], centro: Vector3, radio: float,
	cantidad_solicitada: int, semilla: int, nave_base: Node3D = null, planeta: Node3D = null
) -> Array[TipoRegistro]:
	var cantidad: int = cantidad_solicitada - cantidad_solicitada % 3
	var generador := RandomNumberGenerator.new()
	generador.seed = semilla
	var formaciones: Node3D = _buscar_formaciones(planeta)
	var tipos_material: Dictionary = _tipos_por_material(datos_tipos)
	var posturas: Array[Basis] = _posturas(datos_tipos)
	var sueltos: int = roundi(cantidad * PROPORCION_SUELTOS)
	sueltos -= sueltos % 3
	var agrupados: int = cantidad - CANTIDAD_CERCA - sueltos
	var cantidad_grupos: int = maxi(48, agrupados / 22)
	var desfase: float = generador.randf()
	var centros: Array[Vector3] = _centros_grupos(centro, radio, cantidad_grupos, desfase, generador, nave_base, planeta, formaciones)
	var posiciones_cercanas: Array[Vector3] = _posiciones_cercanas(centro, radio, generador, nave_base, planeta, formaciones)
	var indices_material: Array[int] = [0, 0, 0]
	var registros: Array[TipoRegistro] = []
	registros.resize(cantidad)
	for id: int in cantidad:
		var material: int = id % 3
		var tipos: Array = tipos_material[material] as Array
		var tipo: int = tipos[(id / 3) % tipos.size()] as int
		var grupo: int = -1
		var superficie: Vector3
		if id < CANTIDAD_CERCA:
			superficie = posiciones_cercanas[id]
			grupo = 0
		elif id < CANTIDAD_CERCA + agrupados:
			grupo = 1 + (id - CANTIDAD_CERCA) % cantidad_grupos
			superficie = _posicion_en_grupo(centros[grupo - 1], centro, radio, generador)
		else:
			superficie = centro + _direccion_aleatoria(generador) * radio
		superficie = _alejar_exclusiones(superficie, centro, radio, nave_base, planeta, formaciones)
		var dir: Vector3 = Geometria.vertical(superficie, centro)
		var altura: float = datos_tipos[tipo].altura_apoyo
		var posicion: Vector3 = _apoyar_sobre_relieve(planeta, centro, radio, dir, altura)
		var normal: Vector3 = (_muestrear(planeta, radio, posicion)["normal"] as Vector3)
		var marco: Basis = Geometria.crear_marco(normal, Vector3.FORWARD)
		var giro := Basis(Quaternion(Vector3.UP, generador.randf_range(-PI, PI)))
		registros[id] = TipoRegistro.new(
			id, tipo, material, posicion, marco * giro * posturas[tipo], grupo, indices_material[material]
		)
		indices_material[material] += 1
	return registros


static func _tipos_por_material(datos_tipos: Array[Resource]) -> Dictionary:
	var resultado: Dictionary = {0: [], 1: [], 2: []}
	for tipo: int in datos_tipos.size():
		(resultado[datos_tipos[tipo].material] as Array).append(tipo)
	return resultado


static func _posturas(datos_tipos: Array[Resource]) -> Array[Basis]:
	var resultado: Array[Basis] = []
	for datos: Resource in datos_tipos:
		var objeto: Node3D = datos.escena.instantiate() as Node3D
		resultado.append(objeto.basis)
		objeto.free()
	return resultado


static func _centros_grupos(
	centro: Vector3, radio: float, cantidad: int, desfase: float,
	generador: RandomNumberGenerator, nave_base: Node3D, planeta: Node3D, formaciones: Node3D
) -> Array[Vector3]:
	var resultado: Array[Vector3] = []
	var espaciado: float = radio * sqrt(4.0 * PI / float(cantidad))
	var desorden_maximo: float = espaciado * 0.45
	var centro_inicio: Vector3 = Geometria.desplazar_sobre_superficie(centro + Vector3.UP * radio, Vector3.FORWARD * 10.0, centro, radio)
	for indice: int in cantidad:
		var y: float = 1.0 - 2.0 * (float(indice) + 0.5) / float(cantidad)
		var radial: float = sqrt(maxf(0.0, 1.0 - y * y))
		var angulo: float = TAU * fmod(float(indice) * ORO + desfase, 1.0)
		var base: Vector3 = centro + Vector3(cos(angulo) * radial, y, sin(angulo) * radial) * radio
		var marco: Basis = Geometria.crear_marco(Geometria.vertical(base, centro), Vector3.FORWARD)
		var dir_d: float = generador.randf_range(-PI, PI)
		var tangente: Vector3 = (marco.x * cos(dir_d) + marco.z * sin(dir_d)) * (sqrt(generador.randf()) * desorden_maximo)
		var movido: Vector3 = Geometria.desplazar_sobre_superficie(base, tangente, centro, radio)
		var elegido: Vector3 = base if movido.distance_to(centro_inicio) < 22.0 else movido
		if _en_base(nave_base, elegido, 7.5):
			elegido = nave_base.call("expulsar_de_zona_base", elegido, 8.0) as Vector3
		if _en_zona_excluida(planeta, elegido, 7.5):
			elegido = planeta.call("expulsar_de_zonas_sin_residuos", elegido, 8.0) as Vector3
		if _en_formacion(formaciones, elegido, 2.5):
			elegido = formaciones.call("expulsar_de_formaciones", elegido, 3.0) as Vector3
		resultado.append(elegido)
	return resultado


static func _posiciones_cercanas(
	centro: Vector3, radio: float, generador: RandomNumberGenerator,
	nave_base: Node3D, planeta: Node3D, formaciones: Node3D
) -> Array[Vector3]:
	var inicio: Vector3 = centro + Vector3.UP * radio
	var centro_monton: Vector3 = Geometria.desplazar_sobre_superficie(inicio, Vector3.FORWARD * 10.0, centro, radio)
	var marco: Basis = Geometria.crear_marco(Geometria.vertical(centro_monton, centro), Vector3.FORWARD)
	var resultado: Array[Vector3] = []
	while resultado.size() < CANTIDAD_CERCA:
		var desp: Vector3 = marco.x * generador.randf_range(-7.6, 7.6) + marco.z * generador.randf_range(-7.6, 7.6)
		var cand: Vector3 = Geometria.desplazar_sobre_superficie(centro_monton, desp, centro, radio)
		if _distancia_inicio(cand, centro, radio) < 2.0 or _en_base(nave_base, cand, MARGEN_BASE) or _en_zona_excluida(planeta, cand, MARGEN_BASE) or _en_formacion(formaciones, cand, MARGEN_FORMACION):
			continue
		var separada: bool = true
		for ocupada: Vector3 in resultado:
			separada = separada and cand.distance_to(ocupada) >= 0.5
		if separada:
			resultado.append(cand)
	return resultado


static func _posicion_en_grupo(centro_grupo: Vector3, centro: Vector3, radio: float, generador: RandomNumberGenerator) -> Vector3:
	var marco: Basis = Geometria.crear_marco(Geometria.vertical(centro_grupo, centro), Vector3.FORWARD)
	var angulo: float = generador.randf_range(-PI, PI)
	var distancia: float = clampf(absf(generador.randfn(0.0, 2.6)), 0.25, 7.0)
	return Geometria.desplazar_sobre_superficie(centro_grupo, (marco.x * cos(angulo) + marco.z * sin(angulo)) * distancia, centro, radio)


static func _direccion_aleatoria(generador: RandomNumberGenerator) -> Vector3:
	var y: float = generador.randf_range(-1.0, 1.0)
	var angulo: float = generador.randf_range(-PI, PI)
	var radial: float = sqrt(maxf(0.0, 1.0 - y * y))
	return Vector3(cos(angulo) * radial, y, sin(angulo) * radial)


static func _alejar_exclusiones(superficie: Vector3, centro: Vector3, radio: float, nave_base: Node3D, planeta: Node3D, formaciones: Node3D) -> Vector3:
	var res: Vector3 = superficie
	for _p: int in 6:
		var cambio: bool = false
		if _en_base(nave_base, res, MARGEN_BASE):
			res = nave_base.call("expulsar_de_zona_base", res, MARGEN_BASE) as Vector3; cambio = true
		if _en_zona_excluida(planeta, res, MARGEN_BASE):
			res = planeta.call("expulsar_de_zonas_sin_residuos", res, MARGEN_BASE) as Vector3; cambio = true
		if _en_formacion(formaciones, res, MARGEN_FORMACION):
			res = formaciones.call("expulsar_de_formaciones", res, MARGEN_FORMACION) as Vector3; cambio = true
		if _distancia_inicio(res, centro, radio) < 2.0:
			res = Geometria.desplazar_sobre_superficie(centro + Vector3.UP * radio, Vector3.LEFT * 2.05, centro, radio); cambio = true
		if not cambio:
			break
	return res


static func _buscar_formaciones(planeta: Node3D) -> Node3D:
	return planeta.get_tree().get_first_node_in_group("formaciones_mundo") as Node3D if (planeta != null and planeta.is_inside_tree()) else null
static func _en_base(nave_base: Node3D, punto: Vector3, margen: float) -> bool:
	return nave_base != null and (nave_base.call("esta_en_zona_base", punto, margen) as bool)
static func _en_zona_excluida(planeta: Node3D, punto: Vector3, margen: float) -> bool:
	return planeta != null and planeta.has_method("esta_en_zona_sin_residuos") and (planeta.call("esta_en_zona_sin_residuos", punto, margen) as bool)
static func _en_formacion(formaciones: Node3D, punto: Vector3, margen: float) -> bool:
	return formaciones != null and formaciones.has_method("esta_en_formacion") and (formaciones.call("esta_en_formacion", punto, margen) as bool)
static func _muestrear(planeta: Node3D, radio: float, dir: Vector3) -> Dictionary:
	return planeta.call("muestrear_superficie", dir) as Dictionary if (planeta != null and planeta.has_method("muestrear_superficie")) else {"radio": radio, "altura": 0.0, "normal": dir}
static func _distancia_inicio(superficie: Vector3, centro: Vector3, radio: float) -> float:
	return acos(clampf(Geometria.vertical(superficie, centro).dot(Vector3.UP), -1.0, 1.0)) * radio


static func _apoyar_sobre_relieve(planeta: Node3D, centro: Vector3, radio: float, dir: Vector3, altura: float) -> Vector3:
	var m0: Dictionary = _muestrear(planeta, radio, dir)
	var posicion: Vector3 = centro + dir * (m0["radio"] as float) + (m0["normal"] as Vector3) * altura
	for _i: int in 10:
		var m2: Dictionary = _muestrear(planeta, radio, posicion)
		var p2: Vector3 = centro + posicion.normalized() * (m2["radio"] as float) + (m2["normal"] as Vector3) * altura
		if posicion.distance_to(p2) < 0.0001:
			return p2
		posicion = p2
	var mf: Dictionary = _muestrear(planeta, radio, posicion)
	var nf: Vector3 = mf["normal"] as Vector3
	if absf((posicion - (centro + posicion.normalized() * (mf["radio"] as float))).dot(nf) - altura) < 0.002:
		return posicion
	var n0: Vector3 = m0["normal"] as Vector3
	return centro + dir * ((m0["radio"] as float) + altura / maxf(dir.dot(n0), 0.1))
