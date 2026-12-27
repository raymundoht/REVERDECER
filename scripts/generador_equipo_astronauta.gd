class_name GeneradorEquipoAstronauta
extends RefCounted
## Genera las mallas suaves de la mochila y la pinza recolectora (laminas 05 a 07).

const Formas = preload("res://scripts/constructor_formas_suaves.gd")
const Perfiles = preload("res://scripts/constructor_perfiles_suaves.gd")
const MAT_PALETA: Material = preload("res://recursos/materiales_astronauta/paleta_astronauta.tres")
const MAT_LUZ: Material = preload("res://recursos/materiales_astronauta/luz_cian.tres")
const MAT_METAL: Material = preload("res://recursos/materiales_astronauta/metal_pinza.tres")

const CREMA := Color(0.94902, 0.80784, 0.69020, 1.0)
const VERDE_MOCHILA := Color(0.28627, 0.48235, 0.45490, 1.0)
const BROTE := Color(0.66275, 0.79216, 0.43137, 1.0)
const ROLLO := Color(0.78431, 0.38039, 0.17255, 1.0)
const ROLLO_ESPIRAL := Color(0.56863, 0.25882, 0.11373, 1.0)
const CORREA := Color(0.30588, 0.28235, 0.27059, 1.0)

const CREMA_PINZA := Color(0.91765, 0.83137, 0.72157, 1.0)
const VERDE_PINZA := Color(0.14902, 0.58824, 0.49020, 1.0)
const GOMA_PINZA := Color(0.29020, 0.28627, 0.29412, 1.0)
const NARANJA_PINZA := Color(0.94118, 0.45490, 0.09412, 1.0)
const CABEZAL_PINZA := Color(0.46667, 0.65882, 0.57255, 1.0)
const ALMOHADILLA := Color(0.18431, 0.69412, 0.57255, 1.0)

static var _cache_mochila: Dictionary = {}
static var _cache_pinza: Dictionary = {}


static func obtener_mallas_mochila() -> Dictionary:
	if not _cache_mochila.is_empty():
		return _cache_mochila
	_cache_mochila = {
		"caja_principal": _malla_mochila_base(),
		"luz_superior": _malla_luz_mochila(),
		"brote": _malla_brote(),
	}
	return _cache_mochila


static func obtener_mallas_pinza() -> Dictionary:
	if not _cache_pinza.is_empty():
		return _cache_pinza
	_cache_pinza = {
		"cuerpo": _malla_cuerpo_pinza(),
		"gatillo": _malla_gatillo(),
		"mordaza_superior": _malla_mordaza(1.0),
		"mordaza_inferior": _malla_mordaza(-1.0),
	}
	return _cache_pinza


static func _malla_mochila_base() -> ArrayMesh:
	var c := Formas.new()
	# Caja principal redondeada (0.55 total con bloques laterales x 0.47 x 0.24).
	Perfiles.agregar_caja_redondeada(c, Vector3.ZERO, Vector3(0.45, 0.47, 0.24), 0.082, Basis.IDENTITY, VERDE_MOCHILA, 2)
	for sx: float in [-1.0, 1.0]:
		Perfiles.agregar_caja_redondeada(c, Vector3(sx * 0.235, -0.01, -0.005), Vector3(0.085, 0.27, 0.16), 0.038, Basis.IDENTITY, CREMA, 1)
		# Tirantes verdes suaves que abrazan hombros y pecho (laminas 01 y 07).
		var tirante: Array[Vector3] = [
			Vector3(sx * 0.150, 0.165, -0.085),
			Vector3(sx * 0.175, 0.195, -0.210),
			Vector3(sx * 0.185, 0.160, -0.355),
			Vector3(sx * 0.195, 0.065, -0.495),
			Vector3(sx * 0.230, -0.055, -0.500),
			Vector3(sx * 0.265, -0.150, -0.400),
			Vector3(sx * 0.255, -0.185, -0.240),
			Vector3(sx * 0.170, -0.175, -0.095),
		]
		c.agregar_tubo_curvo(tirante, [0.028, 0.033, 0.034, 0.033, 0.031, 0.029, 0.028, 0.026], VERDE_MOCHILA, 6, false, false)
	# Rollo inferior terracota (0.64 de ancho x 0.20 de diametro) con espiral en extremos.
	var rot_x := Basis(Vector3.BACK, PI * 0.5)
	var perfil_rollo: Array = [
		[-0.325, 0.0, 0.0, 0.0], [-0.325, 0.078, 0.078, 0.0],
		[-0.300, 0.100, 0.100, 0.0], [0.300, 0.100, 0.100, 0.0],
		[0.325, 0.078, 0.078, 0.0], [0.325, 0.0, 0.0, 0.0],
	]
	Perfiles.agregar_revolucion(c, perfil_rollo, Vector3(0.0, -0.315, 0.01), rot_x, ROLLO, 14)
	for sx: float in [-1.0, 1.0]:
		c.agregar_toro(Vector3(sx * 0.324, -0.315, 0.01), 0.052, 0.052, 0.008, rot_x, ROLLO_ESPIRAL, 10, 5)
		c.agregar_toro(Vector3(sx * 0.165, -0.315, 0.01), 0.103, 0.103, 0.020, rot_x, CORREA, 14, 6)
		c.agregar_capsula(Vector3(sx * 0.165, -0.235, 0.065), Vector3(sx * 0.165, -0.170, 0.075), 0.020, 0.018, CORREA, 6, 1)
	return c.construir(MAT_PALETA)


static func _malla_luz_mochila() -> ArrayMesh:
	var c := Formas.new()
	c.agregar_capsula(Vector3(-0.088, 0.0, 0.0), Vector3(0.088, 0.0, 0.0), 0.022, 0.022, Color.WHITE, 10, 2)
	return c.construir(MAT_LUZ)


static func _malla_brote() -> ArrayMesh:
	var c := Formas.new()
	c.agregar_capsula(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.095, 0.006), 0.016, 0.015, BROTE, 8, 2)
	# Dos hojas en V mirando hacia arriba (lamina 07).
	for sx: float in [-1.0, 1.0]:
		var rot_hoja := Basis(Vector3.BACK, sx * 0.68) * Basis(Vector3.UP, -sx * 0.18)
		c.agregar_elipsoide(Vector3(sx * 0.054, 0.118, 0.013), Vector3(0.068, 0.038, 0.019), rot_hoja, BROTE, 10, 6)
	return c.construir(MAT_PALETA)


static func _malla_cuerpo_pinza() -> ArrayMesh:
	var malla := ArrayMesh.new()
	var mate := Formas.new()
	# Carcasa pistola redondeada crema (0.18 m) y placas ovaladas verdes.
	Perfiles.agregar_caja_redondeada(mate, Vector3(0.0, 0.055, -0.025), Vector3(0.076, 0.082, 0.180), 0.034, Basis.IDENTITY, CREMA_PINZA, 2)
	for sx: float in [-1.0, 1.0]:
		mate.agregar_capsula(Vector3(sx * 0.034, 0.062, 0.015), Vector3(sx * 0.034, 0.062, -0.060), 0.015, 0.015, VERDE_PINZA, 8, 1)
	# Empunadura goma inclinada 15 grados con tope crema.
	mate.agregar_capsula(Vector3(0.0, 0.025, 0.008), Vector3(0.0, -0.095, 0.040), 0.032, 0.030, GOMA_PINZA, 10, 2)
	var rot_tope := Basis(Vector3.RIGHT, deg_to_rad(15.0))
	mate.agregar_elipsoide(Vector3(0.0, -0.112, 0.046), Vector3(0.040, 0.020, 0.042), rot_tope, CREMA_PINZA, 10, 6)
	# Collares verdes delantero y trasero del tubo.
	var rot_z := Basis(Vector3.RIGHT, PI * 0.5)
	var collar_tras: Array = [[-0.185, 0.0, 0.0, 0.0], [-0.185, 0.028, 0.028, 0.0], [-0.115, 0.038, 0.038, 0.0], [-0.110, 0.0, 0.0, 0.0]]
	Perfiles.agregar_revolucion(mate, collar_tras, Vector3(0.0, 0.055, 0.0), rot_z, VERDE_PINZA, 12)
	var collar_del: Array = [[-0.705, 0.0, 0.0, 0.0], [-0.705, 0.040, 0.040, 0.0], [-0.635, 0.028, 0.028, 0.0], [-0.630, 0.0, 0.0, 0.0]]
	Perfiles.agregar_revolucion(mate, collar_del, Vector3(0.0, 0.055, 0.0), rot_z, VERDE_PINZA, 12)
	# Cabezal verde salvia, dos discos crema y boton naranja en ambos lados.
	mate.agregar_elipsoide(Vector3(0.0, 0.055, -0.748), Vector3(0.040, 0.056, 0.056), Basis.IDENTITY, CABEZAL_PINZA, 12, 6)
	for sx: float in [-1.0, 1.0]:
		mate.agregar_elipsoide(Vector3(sx * 0.030, 0.055, -0.770), Vector3(0.018, 0.044, 0.044), Basis.IDENTITY, CREMA_PINZA, 12, 6)
		mate.agregar_elipsoide(Vector3(sx * 0.046, 0.055, -0.770), Vector3(0.011, 0.022, 0.022), Basis.IDENTITY, NARANJA_PINZA, 10, 5)
	mate.agregar_a_malla(malla, MAT_PALETA)

	# Tubo recto plateado metalico (0.45 m x 0.038 m de diametro).
	var metal := Formas.new()
	var perfil_tubo: Array = [
		[-0.638, 0.0, 0.0, 0.0], [-0.638, 0.019, 0.019, 0.0],
		[-0.182, 0.019, 0.019, 0.0], [-0.182, 0.0, 0.0, 0.0],
	]
	Perfiles.agregar_revolucion(metal, perfil_tubo, Vector3(0.0, 0.055, 0.0), rot_z, Color.WHITE, 12)
	metal.agregar_a_malla(malla, MAT_METAL)
	return malla


static func _malla_gatillo() -> ArrayMesh:
	var c := Formas.new()
	var curva: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.028, -0.012),
		Vector3(0.0, -0.056, -0.004),
		Vector3(0.0, -0.076, 0.012),
	]
	c.agregar_tubo_curvo(curva, [0.012, 0.014, 0.013, 0.010], NARANJA_PINZA, 8, true, true)
	return c.construir(MAT_PALETA)


static func _malla_mordaza(signo_y: float) -> ArrayMesh:
	var c := Formas.new()
	var brazo: Array[Vector3] = [
		Vector3(0.0, signo_y * 0.016, -0.010),
		Vector3(0.0, signo_y * 0.072, -0.062),
		Vector3(0.0, signo_y * 0.112, -0.132),
		Vector3(0.0, signo_y * 0.104, -0.188),
		Vector3(0.0, signo_y * 0.080, -0.212),
	]
	c.agregar_tubo_curvo(brazo, [0.022, 0.024, 0.023, 0.021, 0.018], GOMA_PINZA, 8, true, true)
	var almohadilla: Array[Vector3] = [
		Vector3(0.0, signo_y * 0.086, -0.132),
		Vector3(0.0, signo_y * 0.082, -0.168),
		Vector3(0.0, signo_y * 0.068, -0.194),
	]
	c.agregar_tubo_curvo(almohadilla, [0.014, 0.016, 0.014], ALMOHADILLA, 8, true, true)
	return c.construir(MAT_PALETA)
