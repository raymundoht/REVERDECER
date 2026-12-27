class_name GeneradorRasgosRelieve
extends RefCounted
## Genera de forma determinista cordilleras, montanas aisladas, mesetas y canones.

const TipoDatosRelieve = preload("res://scripts/datos_relieve.gd")
const TipoZonaLlana = preload("res://scripts/zona_llana.gd")
const MARGEN_ZONA: float = 14.0
const ANCLAS_CORDILLERAS: Array[Vector3] = [
	Vector3(-0.08, 0.935, -0.345),
	Vector3(-0.56, 0.56, 0.61),
	Vector3(0.64, 0.42, -0.64),
	Vector3(0.52, -0.58, 0.63),
	Vector3(-0.06, -0.955, -0.29),
]


static func generar(radio_base: float, datos: TipoDatosRelieve) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = datos.semilla * 919 + 37
	var montanas: Array[Dictionary] = _generar_montanas(radio_base, datos, rng)
	var mesetas: Array[Dictionary] = _generar_mesetas(radio_base, datos, montanas, rng)
	var canones: Array[Dictionary] = _generar_canones(radio_base, datos, montanas, mesetas, rng)
	return {"montanas": montanas, "mesetas": mesetas, "canones": canones}


static func _generar_montanas(radio: float, datos: TipoDatosRelieve, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var objetivo: int = clampi(datos.cantidad_montanas, 16, 24)
	var escala_h: float = minf(maxf(datos.altura_maxima, 15.0) / 42.0, 1.0)
	var dir_frente: Vector3 = _desplazar(Vector3.UP, Vector3(-0.22, 0.0, -0.975).normalized(), rng.randf_range(120.0, 136.0), radio)
	lista.append(_crear_montana(dir_frente, rng.randf_range(35.0, 40.5) * escala_h, radio, rng, 0))
	var dir_izq: Vector3 = _desplazar(Vector3.UP, Vector3(-0.88, 0.0, 0.47).normalized(), rng.randf_range(128.0, 146.0), radio)
	lista.append(_crear_montana(dir_izq, rng.randf_range(31.0, 37.5) * escala_h, radio, rng, 1))
	var dir_der: Vector3 = _desplazar(Vector3.UP, Vector3(0.86, 0.0, 0.51).normalized(), rng.randf_range(134.0, 154.0), radio)
	if _espacio_libre_montana(dir_der, 62.0, radio, datos.zonas_llanas, lista, -1):
		lista.append(_crear_montana(dir_der, rng.randf_range(29.0, 36.5) * escala_h, radio, rng, 2))
	var picos_cord: Array[int] = [3, 4, 4, 3, 3]
	for c: int in ANCLAS_CORDILLERAS.size():
		var actual: Vector3 = dir_frente if c == 0 else ANCLAS_CORDILLERAS[c].normalized()
		var u: Vector3 = _tangente(actual)
		var v: Vector3 = actual.cross(u).normalized()
		var ang: float = rng.randf_range(-PI, PI) if c > 0 else rng.randf_range(2.3, 2.8)
		var ini: int = 1 if c == 0 else 0
		if c > 0 and _espacio_libre_montana(actual, 62.0, radio, datos.zonas_llanas, lista, -1):
			lista.append(_crear_montana(actual, rng.randf_range(27.0, 39.5) * escala_h, radio, rng, c))
			ini = 1
		for _p: int in range(ini, picos_cord[c]):
			if lista.size() >= objetivo - 3: break
			var cand: Vector3 = _desplazar(actual, (u * cos(ang) + v * sin(ang)).normalized(), rng.randf_range(68.0, 90.0), radio)
			var h: float = rng.randf_range(21.0, 38.0) * escala_h
			if _espacio_libre_montana(cand, clampf(h / 0.51, 46.0, 74.0), radio, datos.zonas_llanas, lista, c):
				lista.append(_crear_montana(cand, h, radio, rng, c))
				actual = cand; u = _tangente(actual); v = actual.cross(u).normalized(); ang += rng.randf_range(-0.45, 0.45)
	var intentos: int = 0
	while lista.size() < objetivo and intentos < 400:
		intentos += 1
		var cand: Vector3 = _dir_aleatoria(rng)
		var h: float = rng.randf_range(21.0, 36.0) * escala_h
		if _espacio_libre_montana(cand, clampf(h / 0.51, 46.0, 72.0), radio, datos.zonas_llanas, lista, -1):
			lista.append(_crear_montana(cand, h, radio, rng, -1))
	return lista


static func _crear_montana(centro: Vector3, altura: float, radio_planeta: float, rng: RandomNumberGenerator, cord: int) -> Dictionary:
	var h: float = maxf(altura, 12.0)
	var radio_base: float = clampf(h / rng.randf_range(0.49, 0.525), 45.0, 75.0)
	var h_segura: float = minf(h, radio_base * 0.525)
	var elongacion: float = rng.randf_range(1.10, 1.40)
	var aristas: int = rng.randi_range(3, 5)
	var eje_u: Vector3 = _tangente_aleatoria(centro, rng)
	return {
		"centro": centro, "eje_u": eje_u, "eje_v": centro.cross(eje_u).normalized(),
		"altura": h_segura, "radio_base": radio_base, "elongacion": elongacion,
		"aristas": aristas, "amp_arista": 0.13 if aristas <= 4 else 0.10,
		"fase": rng.randf_range(-PI, PI), "fase2": rng.randf_range(-PI, PI),
		"cordillera": cord, "cos_alcance": cos(minf((radio_base * elongacion * 1.08) / radio_planeta, PI)),
	}


static func _generar_mesetas(radio: float, datos: TipoDatosRelieve, montanas: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var objetivo: int = clampi(datos.cantidad_mesetas, 6, 9)
	var cand_hero: Vector3 = _desplazar(Vector3.UP, Vector3(-0.62, 0.0, -0.78).normalized(), rng.randf_range(122.0, 138.0), radio)
	if _espacio_libre_meseta(cand_hero, 48.0, radio, datos.zonas_llanas, montanas, lista):
		lista.append(_crear_meseta(cand_hero, radio, rng))
	var intentos: int = 0
	while lista.size() < objetivo and intentos < 500:
		intentos += 1
		var cand: Vector3 = _dir_aleatoria(rng)
		if _espacio_libre_meseta(cand, 54.0, radio, datos.zonas_llanas, montanas, lista):
			lista.append(_crear_meseta(cand, radio, rng))
	return lista


static func _crear_meseta(centro: Vector3, radio_planeta: float, rng: RandomNumberGenerator) -> Dictionary:
	var escalones: int = 2 if rng.randf() < 0.6 else 1
	var altura: float = rng.randf_range(11.0, 17.5) if escalones == 2 else rng.randf_range(10.0, 14.5)
	var radio_cima: float = rng.randf_range(16.0, 23.0) if escalones == 2 else rng.randf_range(19.0, 27.0)
	var elongacion: float = rng.randf_range(1.0, 1.32)
	var eje_u: Vector3 = _tangente_aleatoria(centro, rng)
	var alcance: float = (radio_cima + altura / 0.30 + (11.0 if escalones == 2 else 2.0)) * elongacion * 1.12
	return {
		"centro": centro, "eje_u": eje_u, "eje_v": centro.cross(eje_u).normalized(),
		"altura": altura, "radio_cima": radio_cima, "escalones": escalones,
		"elongacion": elongacion, "fase": rng.randf_range(-PI, PI),
		"angulo_subida": rng.randf_range(-PI, PI), "cos_alcance": cos(minf(alcance / radio_planeta, PI)),
	}


static func _generar_canones(radio: float, datos: TipoDatosRelieve, montanas: Array[Dictionary], mesetas: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var nombres: Array[String] = ["canon_valle", "canon_ecuatorial", "canon_austral"]
	var inicios: Array[Vector3] = [
		_desplazar(Vector3.UP, Vector3(-0.78, 0.0, -0.62).normalized(), 115.0, radio),
		Vector3(0.32, -0.25, 0.91).normalized(),
		Vector3(-0.35, -0.72, 0.60).normalized(),
	]
	var lista: Array[Dictionary] = []
	for i: int in clampi(datos.cantidad_canones, 2, 3):
		var canon: Dictionary = _construir_canon(nombres[i], inicios[i], radio, datos, montanas, mesetas, lista, rng)
		if not canon.is_empty(): lista.append(canon)
	return lista


static func _construir_canon(nombre: String, inicio_pref: Vector3, radio: float, datos: TipoDatosRelieve, montanas: Array[Dictionary], mesetas: Array[Dictionary], previos: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	var profundidad: float = minf(datos.profundidad_valle, rng.randf_range(8.3, 9.6))
	var ancho_fondo: float = rng.randf_range(4.6, 5.4)
	var ancho_talud: float = clampf(profundidad / 0.51, 15.8, 17.0)
	ancho_talud = minf(ancho_talud, 22.5 - ancho_fondo)
	var r_trazo: float = ancho_fondo + ancho_talud + 10.0
	for intento: int in 90:
		var origen: Vector3 = inicio_pref if intento == 0 else _dir_aleatoria(rng)
		var rumbo: Vector3 = _tangente_aleatoria(origen, rng)
		var puntos := PackedVector3Array([origen])
		var valido: bool = _punto_canon_libre(origen, r_trazo, radio, datos.zonas_llanas, montanas, mesetas, previos)
		var actual: Vector3 = origen
		for _seg: int in 5:
			if not valido: break
			rumbo = (rumbo * cos(0.24) + actual.cross(rumbo).normalized() * sin(rng.randf_range(-0.32, 0.32))).normalized()
			actual = _desplazar(actual, rumbo, rng.randf_range(48.0, 58.0), radio)
			valido = _punto_canon_libre(actual, r_trazo, radio, datos.zonas_llanas, montanas, mesetas, previos)
			puntos.append(actual)
		if valido:
			var centro := Vector3.ZERO
			for p: Vector3 in puntos: centro += p
			centro = centro.normalized()
			var max_arc: float = 0.0
			for p: Vector3 in puntos: max_arc = maxf(max_arc, _arco(centro, p, radio))
			return {"nombre": nombre, "puntos": puntos, "centro": centro, "profundidad": profundidad, "ancho_fondo": ancho_fondo, "ancho_talud": ancho_talud, "cos_alcance": cos(minf((max_arc + r_trazo) / radio, PI))}
	return {}


static func _espacio_libre_montana(dir: Vector3, r_est: float, radio: float, zonas: Array[TipoZonaLlana], montanas: Array[Dictionary], cord: int) -> bool:
	for z: TipoZonaLlana in zonas:
		if z != null and _arco(dir, z.direccion_normalizada(), radio) < z.radio_llano + r_est + MARGEN_ZONA: return false
	for m: Dictionary in montanas:
		var min_d: float = 64.0 if (cord >= 0 and (m["cordillera"] as int) == cord) else (r_est + (m["radio_base"] as float) + 26.0)
		if _arco(dir, m["centro"] as Vector3, radio) < min_d: return false
	return true


static func _espacio_libre_meseta(dir: Vector3, r_est: float, radio: float, zonas: Array[TipoZonaLlana], montanas: Array[Dictionary], mesetas: Array[Dictionary]) -> bool:
	for z: TipoZonaLlana in zonas:
		if z != null and _arco(dir, z.direccion_normalizada(), radio) < z.radio_llano + r_est + MARGEN_ZONA: return false
	for m: Dictionary in montanas:
		if _arco(dir, m["centro"] as Vector3, radio) < r_est + (m["radio_base"] as float) * 1.15 + 16.0: return false
	for ms: Dictionary in mesetas:
		if _arco(dir, ms["centro"] as Vector3, radio) < r_est * 2.0 + 20.0: return false
	return true


static func _punto_canon_libre(dir: Vector3, r_c: float, radio: float, zonas: Array[TipoZonaLlana], montanas: Array[Dictionary], mesetas: Array[Dictionary], previos: Array[Dictionary]) -> bool:
	for z: TipoZonaLlana in zonas:
		if z != null and _arco(dir, z.direccion_normalizada(), radio) < z.radio_llano + r_c + MARGEN_ZONA: return false
	for m: Dictionary in montanas:
		if _arco(dir, m["centro"] as Vector3, radio) < (m["radio_base"] as float) * 1.15 + r_c: return false
	for ms: Dictionary in mesetas:
		if _arco(dir, ms["centro"] as Vector3, radio) < (ms["radio_cima"] as float) + 34.0 + r_c: return false
	for c: Dictionary in previos:
		for p: Vector3 in (c["puntos"] as PackedVector3Array):
			if _arco(dir, p, radio) < r_c * 2.4: return false
	return true


static func _arco(a: Vector3, b: Vector3, radio: float) -> float: return acos(clampf(a.dot(b), -1.0, 1.0)) * radio
static func _desplazar(origen: Vector3, dir_tang: Vector3, metros: float, radio: float) -> Vector3:
	return (origen * cos(metros / radio) + (dir_tang - origen * dir_tang.dot(origen)).normalized() * sin(metros / radio)).normalized()
static func _tangente(d: Vector3) -> Vector3:
	var ref: Vector3 = Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD
	return (ref - d * ref.dot(d)).normalized()
static func _tangente_aleatoria(d: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var u: Vector3 = _tangente(d)
	var a: float = rng.randf_range(-PI, PI)
	return (u * cos(a) + d.cross(u).normalized() * sin(a)).normalized()
static func _dir_aleatoria(rng: RandomNumberGenerator) -> Vector3:
	var y: float = rng.randf_range(-1.0, 1.0)
	var a: float = rng.randf_range(-PI, PI)
	return Vector3(cos(a) * sqrt(maxf(0.0, 1.0 - y * y)), y, sin(a) * sqrt(maxf(0.0, 1.0 - y * y)))
