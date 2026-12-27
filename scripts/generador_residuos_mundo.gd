class_name GeneradorResiduosMundo
extends RefCounted
## Genera residuos deterministas, agrupados y repartidos por la esfera.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")
const CANTIDAD_CERCA: int = 36
const PROPORCION_SUELTOS: float = 0.15
const MARGEN_BASE: float = 0.5
const ORO: float = 0.61803398875


static func generar(
	datos_tipos: Array[Resource],
	centro: Vector3,
	radio: float,
	cantidad_solicitada: int,
	semilla: int,
	nave_base: Node3D = null
) -> Array[TipoRegistro]:
	var cantidad: int = cantidad_solicitada - cantidad_solicitada % 3
	var generador := RandomNumberGenerator.new()
	generador.seed = semilla
	var tipos_material: Dictionary = _tipos_por_material(datos_tipos)
	var posturas: Array[Basis] = _posturas(datos_tipos)
	var sueltos: int = roundi(cantidad * PROPORCION_SUELTOS)
	sueltos -= sueltos % 3
	var agrupados: int = cantidad - CANTIDAD_CERCA - sueltos
	var cantidad_grupos: int = maxi(48, agrupados / 22)
	var desfase: float = generador.randf()
	var centros: Array[Vector3] = _centros_grupos(
		centro, radio, cantidad_grupos, desfase, generador, nave_base
	)
	var posiciones_cercanas: Array[Vector3] = _posiciones_cercanas(
		centro, radio, generador, nave_base
	)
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
		superficie = _alejar_exclusiones(superficie, centro, radio, nave_base)
		var arriba: Vector3 = Geometria.vertical(superficie, centro)
		var marco: Basis = Geometria.crear_marco(arriba, Vector3.FORWARD)
		var giro := Basis(Quaternion(Vector3.UP, generador.randf_range(-PI, PI)))
		var altura: float = datos_tipos[tipo].altura_apoyo
		registros[id] = TipoRegistro.new(
			id, tipo, material, superficie + arriba * altura,
			marco * giro * posturas[tipo], grupo, indices_material[material]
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
	centro: Vector3,
	radio: float,
	cantidad: int,
	desfase: float,
	generador: RandomNumberGenerator,
	nave_base: Node3D
) -> Array[Vector3]:
	var resultado: Array[Vector3] = []
	var espaciado: float = radio * sqrt(4.0 * PI / float(cantidad))
	var desorden_maximo: float = espaciado * 0.45
	var centro_inicio: Vector3 = Geometria.desplazar_sobre_superficie(
		centro + Vector3.UP * radio, Vector3.FORWARD * 10.0, centro, radio
	)
	for indice: int in cantidad:
		var y: float = 1.0 - 2.0 * (float(indice) + 0.5) / float(cantidad)
		var radial: float = sqrt(maxf(0.0, 1.0 - y * y))
		var angulo: float = TAU * fmod(float(indice) * ORO + desfase, 1.0)
		var base: Vector3 = centro + Vector3(cos(angulo) * radial, y, sin(angulo) * radial) * radio
		var arriba: Vector3 = Geometria.vertical(base, centro)
		var marco: Basis = Geometria.crear_marco(arriba, Vector3.FORWARD)
		var dir_desorden: float = generador.randf_range(-PI, PI)
		var dist_desorden: float = sqrt(generador.randf()) * desorden_maximo
		var tangente: Vector3 = (marco.x * cos(dir_desorden) + marco.z * sin(dir_desorden)) * dist_desorden
		var movido: Vector3 = Geometria.desplazar_sobre_superficie(base, tangente, centro, radio)
		var elegido: Vector3 = base if movido.distance_to(centro_inicio) < 22.0 else movido
		if _en_base(nave_base, elegido, 7.5):
			elegido = nave_base.call("expulsar_de_zona_base", elegido, 8.0) as Vector3
		resultado.append(elegido)
	return resultado


static func _posiciones_cercanas(
	centro: Vector3,
	radio: float,
	generador: RandomNumberGenerator,
	nave_base: Node3D
) -> Array[Vector3]:
	var inicio: Vector3 = centro + Vector3.UP * radio
	var centro_monton: Vector3 = Geometria.desplazar_sobre_superficie(
		inicio, Vector3.FORWARD * 10.0, centro, radio
	)
	var marco: Basis = Geometria.crear_marco(
		Geometria.vertical(centro_monton, centro), Vector3.FORWARD
	)
	var resultado: Array[Vector3] = []
	while resultado.size() < CANTIDAD_CERCA:
		var desplazamiento: Vector3 = (
			marco.x * generador.randf_range(-7.6, 7.6)
			+ marco.z * generador.randf_range(-7.6, 7.6)
		)
		var candidata: Vector3 = Geometria.desplazar_sobre_superficie(
			centro_monton, desplazamiento, centro, radio
		)
		if _distancia_inicio(candidata, centro, radio) < 2.0 or _en_base(nave_base, candidata, MARGEN_BASE):
			continue
		var separada: bool = true
		for ocupada: Vector3 in resultado:
			separada = separada and candidata.distance_to(ocupada) >= 0.5
		if separada:
			resultado.append(candidata)
	return resultado


static func _posicion_en_grupo(
	centro_grupo: Vector3,
	centro: Vector3,
	radio: float,
	generador: RandomNumberGenerator
) -> Vector3:
	var arriba: Vector3 = Geometria.vertical(centro_grupo, centro)
	var marco: Basis = Geometria.crear_marco(arriba, Vector3.FORWARD)
	var angulo: float = generador.randf_range(-PI, PI)
	var distancia: float = clampf(absf(generador.randfn(0.0, 2.6)), 0.25, 7.0)
	var direccion: Vector3 = marco.x * cos(angulo) + marco.z * sin(angulo)
	return Geometria.desplazar_sobre_superficie(centro_grupo, direccion * distancia, centro, radio)


static func _direccion_aleatoria(generador: RandomNumberGenerator) -> Vector3:
	var y: float = generador.randf_range(-1.0, 1.0)
	var angulo: float = generador.randf_range(-PI, PI)
	var radial: float = sqrt(maxf(0.0, 1.0 - y * y))
	return Vector3(cos(angulo) * radial, y, sin(angulo) * radial)


static func _alejar_exclusiones(
	superficie: Vector3,
	centro: Vector3,
	radio: float,
	nave_base: Node3D
) -> Vector3:
	var resultado: Vector3 = superficie
	if _en_base(nave_base, resultado, MARGEN_BASE):
		resultado = nave_base.call("expulsar_de_zona_base", resultado, MARGEN_BASE) as Vector3
	if _distancia_inicio(resultado, centro, radio) < 2.0:
		var inicio: Vector3 = centro + Vector3.UP * radio
		resultado = Geometria.desplazar_sobre_superficie(inicio, Vector3.LEFT * 2.05, centro, radio)
	return resultado


static func _en_base(nave_base: Node3D, punto: Vector3, margen: float) -> bool:
	return nave_base != null and (nave_base.call("esta_en_zona_base", punto, margen) as bool)


static func _distancia_inicio(superficie: Vector3, centro: Vector3, radio: float) -> float:
	var direccion: Vector3 = Geometria.vertical(superficie, centro)
	return acos(clampf(direccion.dot(Vector3.UP), -1.0, 1.0)) * radio
