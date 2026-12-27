class_name GeneradorMallaNave
extends RefCounted
## Construye el fuselaje octogonal, costillas, franja oxido y hangar abierto.

const Constructor = preload("res://scripts/constructor_geometria.gd")
const Detalles = preload("res://scripts/generador_detalles_nave.gd")

const ESTACIONES_POPA: Array = [
	[-9.6, 3.8, 4.10, 0.0],
	[-8.2, 4.9, 4.75, 0.0],
	[-6.8, 5.6, 5.10, 0.0],
	[-2.2, 5.6, 5.10, 0.0],
]
const ESTACIONES_PROA: Array = [
	[2.2, 5.6, 5.10, 0.0],
	[5.4, 5.6, 5.10, 0.0],
	[7.6, 4.5, 4.30, 0.0],
	[9.3, 2.9, 2.95, 0.0],
	[9.9, 1.9, 2.25, 0.12],
]
const POSICIONES_COSTILLAS: Array[float] = [-6.7, -4.6, -2.38, 2.38, 4.6, 6.6]


static func construir_mallas(materiales: Dictionary) -> Dictionary:
	var casco := Constructor.new()
	var oxido := Constructor.new()
	var metal := Constructor.new()
	var interior := Constructor.new()
	var ventana := Constructor.new()
	var luz := Constructor.new()

	_agregar_fuselaje(casco)
	_agregar_costillas(casco, metal)
	_agregar_franja_oxido(oxido)
	_agregar_hangar(casco, metal, interior, luz)
	Detalles.agregar_turbinas_y_motores(oxido, metal, interior, luz)
	Detalles.agregar_ventanas(metal, ventana)
	Detalles.agregar_rampa(casco, metal, luz)
	Detalles.agregar_estabilizadores(casco, metal)

	var marcador := Constructor.new()
	marcador.agregar_octaedro(Vector3.ZERO, 5.5, 11.0)
	return {
		"casco": casco.construir(materiales.get("casco") as Material),
		"oxido": oxido.construir(materiales.get("oxido") as Material),
		"metal_oscuro": metal.construir(materiales.get("metal_oscuro") as Material),
		"interior": interior.construir(materiales.get("interior") as Material),
		"ventana": ventana.construir(materiales.get("ventana") as Material),
		"luz_ambar": luz.construir(materiales.get("luz_ambar") as Material),
		"marcador": marcador.construir(materiales.get("marcador") as Material),
	}


static func _agregar_fuselaje(casco: Constructor) -> void:
	for tramo: Array in [ESTACIONES_POPA, ESTACIONES_PROA]:
		var anillos: Array = []
		for estacion: Array in tramo:
			anillos.append(_anillo_octogonal(estacion, 0.0))
		casco.agregar_tubo_anillos(anillos, true, true, false)


static func _agregar_costillas(casco: Constructor, metal: Constructor) -> void:
	for x_pos: float in POSICIONES_COSTILLAS:
		var anillo_a: Array = _anillo_octogonal(_interpolar_estacion(x_pos - 0.17), 0.20)
		var anillo_b: Array = _anillo_octogonal(_interpolar_estacion(x_pos + 0.17), 0.20)
		casco.agregar_tubo_anillos([anillo_a, anillo_b], true, true, false)
	metal.agregar_caja(Vector3(-1.4, 5.20, 0.0), Vector3(12.2, 0.24, 0.72))


static func _agregar_franja_oxido(oxido: Constructor) -> void:
	_agregar_tramo_franja(oxido, -8.1, -2.25, -1.0)
	_agregar_tramo_franja(oxido, 2.25, 7.5, -1.0)
	_agregar_tramo_franja(oxido, -8.1, 7.5, 1.0)
	var collar_a: Array = _anillo_octogonal(_interpolar_estacion(7.7), 0.09)
	var collar_b: Array = _anillo_octogonal(_interpolar_estacion(8.4), 0.09)
	oxido.agregar_tubo_anillos([collar_a, collar_b], true, true, false)


static func _agregar_tramo_franja(oxido: Constructor, x_inicio: float, x_fin: float, lado_z: float) -> void:
	var cortes: Array[float] = [x_inicio]
	for punto: float in [-6.8, 5.4]:
		if punto > x_inicio + 0.15 and punto < x_fin - 0.15:
			cortes.append(punto)
	cortes.append(x_fin)
	for i: int in range(cortes.size() - 1):
		var xa: float = cortes[i]
		var xb: float = cortes[i + 1]
		var za: float = (_interpolar_estacion(xa)[1] as float) * 0.5 + 0.06
		var zb: float = (_interpolar_estacion(xb)[1] as float) * 0.5 + 0.06
		oxido.agregar_tubo_anillos([_perfil_franja(xa, za, lado_z), _perfil_franja(xb, zb, lado_z)], true, true, false)


static func _perfil_franja(x: float, z_ext: float, lado_z: float) -> Array[Vector3]:
	var z_int: float = z_ext - 0.10
	return [
		Vector3(x, 1.96, z_int * lado_z), Vector3(x, 1.96, z_ext * lado_z),
		Vector3(x, 2.74, z_ext * lado_z), Vector3(x, 2.74, z_int * lado_z),
	]


static func _agregar_hangar(
	casco: Constructor, metal: Constructor, interior: Constructor, luz: Constructor
) -> void:
	var perfil_atras: Array[Vector2] = [
		Vector2(-0.35, 0.0), Vector2(1.71, 0.0), Vector2(2.80, 1.25),
		Vector2(2.80, 3.85), Vector2(1.71, 5.10), Vector2(-0.35, 5.10),
	]
	var perfil_techo: Array[Vector2] = [
		Vector2(-2.80, 3.58), Vector2(-0.35, 3.58),
		Vector2(-0.35, 5.10), Vector2(-1.71, 5.10), Vector2(-2.80, 3.85),
	]
	var perfil_base: Array[Vector2] = [
		Vector2(-1.71, 0.0), Vector2(-0.35, 0.0), Vector2(-0.35, 0.90), Vector2(-2.52, 0.90),
	]
	_extruir_perfil_yz(casco, perfil_atras, -2.2, 2.2)
	_extruir_perfil_yz(casco, perfil_techo, -2.2, 2.2)
	_extruir_perfil_yz(casco, perfil_base, -2.2, 2.2)
	for signo: float in [-1.0, 1.0]:
		var jamba_a: Array[Vector3] = [
			Vector3(signo * 2.22, 0.88, -2.86), Vector3(signo * 1.94, 0.88, -2.86),
			Vector3(signo * 1.54, 3.60, -2.86), Vector3(signo * 2.22, 3.60, -2.86),
		]
		var jamba_b: Array[Vector3] = [
			Vector3(signo * 2.22, 0.88, -0.35), Vector3(signo * 1.94, 0.88, -0.35),
			Vector3(signo * 1.54, 3.60, -0.35), Vector3(signo * 2.22, 3.60, -0.35),
		]
		casco.agregar_tubo_anillos([jamba_a, jamba_b], true, true, false)
	metal.agregar_caja(Vector3(0.0, 3.66, -2.76), Vector3(4.36, 0.24, 0.42))
	metal.agregar_caja(Vector3(0.0, 0.82, -2.66), Vector3(4.30, 0.22, 0.56))
	interior.agregar_caja(Vector3(0.0, 2.24, -0.44), Vector3(3.86, 2.66, 0.16))
	interior.agregar_caja(Vector3(0.0, 0.93, -1.55), Vector3(3.84, 0.08, 2.25))
	interior.agregar_caja(Vector3(0.0, 3.53, -1.55), Vector3(3.12, 0.08, 2.25))
	metal.agregar_caja(Vector3(-0.85, 2.24, -0.56), Vector3(0.18, 2.50, 0.14))
	metal.agregar_caja(Vector3(0.85, 2.24, -0.56), Vector3(0.18, 2.50, 0.14))
	luz.agregar_caja(Vector3(0.0, 3.45, -1.25), Vector3(2.20, 0.10, 0.22))
	luz.agregar_caja(Vector3(0.0, 3.45, -2.25), Vector3(2.20, 0.10, 0.22))
	luz.agregar_caja(Vector3(-1.74, 2.24, -2.84), Vector3(0.14, 1.35, 0.12), Basis(Vector3.FORWARD, 0.146))
	luz.agregar_caja(Vector3(1.74, 2.24, -2.84), Vector3(0.14, 1.35, 0.12), Basis(Vector3.FORWARD, -0.146))


static func _extruir_perfil_yz(constructor: Constructor, perfil_zy: Array[Vector2], x0: float, x1: float) -> void:
	var anillo_0: Array[Vector3] = []
	var anillo_1: Array[Vector3] = []
	for punto: Vector2 in perfil_zy:
		anillo_0.append(Vector3(x0, punto.y, punto.x))
		anillo_1.append(Vector3(x1, punto.y, punto.x))
	constructor.agregar_tubo_anillos([anillo_0, anillo_1], true, true, false)


static func _anillo_octogonal(estacion: Array, expansion: float) -> Array[Vector3]:
	var x: float = estacion[0] as float
	var ancho: float = (estacion[1] as float) + expansion * 2.0
	var techo: float = (estacion[2] as float) + expansion
	var suelo: float = estacion[3] as float
	var z_ext: float = ancho * 0.5
	var z_int: float = ancho * 0.305
	var y_baja: float = suelo + (techo - suelo) * 0.245
	var y_alta: float = suelo + (techo - suelo) * 0.755
	return [
		Vector3(x, suelo, -z_int), Vector3(x, y_baja, -z_ext), Vector3(x, y_alta, -z_ext),
		Vector3(x, techo, -z_int), Vector3(x, techo, z_int), Vector3(x, y_alta, z_ext),
		Vector3(x, y_baja, z_ext), Vector3(x, suelo, z_int),
	]


static func _interpolar_estacion(x: float) -> Array:
	var todas: Array = ESTACIONES_POPA + ESTACIONES_PROA
	for i: int in range(todas.size() - 1):
		var a: Array = todas[i] as Array
		var b: Array = todas[i + 1] as Array
		var xa: float = a[0] as float
		var xb: float = b[0] as float
		if x >= xa and x <= xb:
			var t: float = clampf((x - xa) / maxf(xb - xa, 0.0001), 0.0, 1.0)
			return [
				x, lerpf(a[1] as float, b[1] as float, t),
				lerpf(a[2] as float, b[2] as float, t), lerpf(a[3] as float, b[3] as float, t),
			]
	return [x, 5.6, 5.10, 0.0]
