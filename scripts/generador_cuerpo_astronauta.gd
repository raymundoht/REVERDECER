class_name GeneradorCuerpoAstronauta
extends RefCounted
## Genera las mallas suaves articuladas del astronauta segun docs/ESTILO.md.

const Formas = preload("res://scripts/constructor_formas_suaves.gd")
const Perfiles = preload("res://scripts/constructor_perfiles_suaves.gd")
const MAT_PALETA: Material = preload("res://recursos/materiales_astronauta/paleta_astronauta.tres")
const MAT_VISOR: Material = preload("res://recursos/materiales_astronauta/visor_astronauta.tres")
const MAT_LUZ: Material = preload("res://recursos/materiales_astronauta/luz_cian.tres")

const CREMA := Color(0.94902, 0.80784, 0.69020, 1.0)
const CREMA_PANEL := Color(0.89804, 0.74510, 0.61961, 1.0)
const NARANJA := Color(0.90980, 0.46275, 0.17255, 1.0)
const OSCURO := Color(0.30588, 0.28235, 0.27059, 1.0)
const OSCURO_HEBILLA := Color(0.22353, 0.20392, 0.19608, 1.0)

static var _cache: Dictionary = {}


static func obtener_mallas() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	_cache = {
		"torso": _malla_torso(),
		"casco": _malla_casco(),
		"antena": _malla_antena(),
		"brazo": _malla_brazo(),
		"antebrazo_izq": _malla_antebrazo(false),
		"antebrazo_der": _malla_antebrazo(true),
		"muslo": _malla_segmento_pierna(0.02, -0.17, 0.145, 0.136),
		"pierna": _malla_segmento_pierna(0.01, -0.15, 0.136, 0.128),
		"pie": _malla_pie(),
	}
	return _cache


static func _malla_torso() -> ArrayMesh:
	var c := Formas.new()
	var perfil: Array = [
		[-0.14, 0.0, 0.0, 0.0],
		[-0.11, 0.175, 0.142, 0.0],
		[-0.04, 0.268, 0.205, 0.0],
		[0.06, 0.296, 0.222, 0.0],
		[0.19, 0.306, 0.230, 0.0],
		[0.35, 0.295, 0.222, 0.0],
		[0.45, 0.238, 0.194, 0.0],
		[0.51, 0.0, 0.0, 0.0],
	]
	Perfiles.agregar_revolucion(c, perfil, Vector3.ZERO, Basis.IDENTITY, CREMA, 16)
	# Panel del pecho en cuadricula suave 2x2 (lamina 01).
	Perfiles.agregar_caja_redondeada(c, Vector3(0.0, 0.260, -0.222), Vector3(0.21, 0.148, 0.036), 0.014, Basis.IDENTITY, CREMA_PANEL, 1)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			Perfiles.agregar_caja_redondeada(
				c, Vector3(sx * 0.048, 0.260 + sy * 0.033, -0.234),
				Vector3(0.086, 0.054, 0.026), 0.012, Basis.IDENTITY, CREMA, 1
			)
	# Cinturon redondeado y hebilla rectangular con hueco oscuro.
	c.agregar_toro(Vector3(0.0, 0.090, 0.0), 0.294, 0.224, 0.039, Basis.IDENTITY, OSCURO, 16, 6)
	Perfiles.agregar_caja_redondeada(c, Vector3(0.0, 0.090, -0.252), Vector3(0.158, 0.120, 0.052), 0.020, Basis.IDENTITY, OSCURO, 1)
	Perfiles.agregar_caja_redondeada(c, Vector3(0.0, 0.090, -0.270), Vector3(0.086, 0.058, 0.024), 0.010, Basis.IDENTITY, OSCURO_HEBILLA, 1)
	# Collarin doble naranja apilado.
	var tilt := Basis(Vector3.RIGHT, 0.08)
	c.agregar_toro(Vector3(0.0, 0.468, -0.008), 0.260, 0.244, 0.046, tilt, NARANJA, 16, 6)
	c.agregar_toro(Vector3(0.0, 0.530, -0.012), 0.244, 0.230, 0.042, tilt, NARANJA, 16, 6)
	return c.construir(MAT_PALETA)


static func _malla_casco() -> ArrayMesh:
	var malla := ArrayMesh.new()
	var base := Formas.new()
	base.agregar_elipsoide(Vector3(0.0, 0.26, 0.0), Vector3(0.35, 0.33, 0.34), Basis.IDENTITY, CREMA, 16, 10)
	var rot_aro := Basis(Vector3.RIGHT, PI * 0.5)
	base.agregar_toro(Vector3(0.0, 0.26, -0.232), 0.250, 0.220, 0.042, rot_aro, NARANJA, 18, 8)
	base.agregar_a_malla(malla, MAT_PALETA)

	var visor := Formas.new()
	visor.agregar_elipsoide(Vector3(0.0, 0.26, -0.172), Vector3(0.25, 0.22, 0.21), Basis.IDENTITY, Color.WHITE, 14, 8)
	visor.agregar_a_malla(malla, MAT_VISOR)

	var brillo := Formas.new()
	var puntos_arco: Array[Vector3] = []
	var radios_arco: Array[float] = [0.011, 0.015, 0.017, 0.018, 0.017, 0.015, 0.011]
	for k: int in 7:
		var ang: float = deg_to_rad(lerpf(28.0, 78.0, float(k) / 6.0))
		puntos_arco.append(_punto_en_visor(ang, 0.68, 1.055))
	brillo.agregar_tubo_curvo(puntos_arco, radios_arco, Color.WHITE, 6, true, true)
	brillo.agregar_elipsoide(_punto_en_visor(deg_to_rad(13.0), 0.68, 1.055), Vector3.ONE * 0.016, Basis.IDENTITY, Color.WHITE, 6, 4)
	brillo.agregar_a_malla(malla, MAT_LUZ)
	return malla


static func _punto_en_visor(angulo: float, radio_norm: float, escala: float) -> Vector3:
	var nx: float = radio_norm * cos(angulo)
	var ny: float = radio_norm * sin(angulo)
	var nz: float = -sqrt(maxf(0.01, 1.0 - nx * nx - ny * ny))
	return Vector3(0.0, 0.26, -0.172) + Vector3(0.25 * nx, 0.22 * ny, 0.21 * nz) * escala


static func _malla_antena() -> ArrayMesh:
	var c := Formas.new()
	var tallo: Array[Vector3] = [
		Vector3(0.0, -0.012, 0.0),
		Vector3(0.0, 0.045, 0.008),
		Vector3(0.0, 0.105, 0.025),
		Vector3(0.0, 0.168, 0.052),
	]
	c.agregar_tubo_curvo(tallo, [0.017, 0.015, 0.013, 0.012], CREMA, 8, false, false)
	c.agregar_elipsoide(Vector3(0.0, 0.200, 0.066), Vector3.ONE * 0.050, Basis.IDENTITY, NARANJA, 10, 6)
	return c.construir(MAT_PALETA)


static func _malla_brazo() -> ArrayMesh:
	var c := Formas.new()
	c.agregar_capsula(Vector3(0.0, -0.01, 0.0), Vector3(0.0, -0.20, 0.0), 0.092, 0.086, CREMA, 12, 2)
	c.agregar_toro(Vector3(0.0, -0.192, 0.0), 0.084, 0.084, 0.016, Basis.IDENTITY, OSCURO, 12, 6)
	return c.construir(MAT_PALETA)


static func _malla_antebrazo(agarre_derecho: bool) -> ArrayMesh:
	var c := Formas.new()
	c.agregar_capsula(Vector3(0.0, 0.005, 0.0), Vector3(0.0, -0.165, 0.0), 0.085, 0.080, CREMA, 12, 2)
	c.agregar_toro(Vector3(0.0, -0.178, 0.0), 0.082, 0.082, 0.024, Basis.IDENTITY, OSCURO, 12, 6)
	if agarre_derecho:
		# Guante derecho inflado con 4 dedos abrazando la empunadura (eje local Z).
		c.agregar_elipsoide(Vector3(0.022, -0.222, 0.015), Vector3(0.048, 0.058, 0.068), Basis.IDENTITY, OSCURO, 10, 6)
		c.agregar_capsula(Vector3(-0.024, -0.212, -0.026), Vector3(-0.040, -0.256, -0.020), 0.024, 0.020, OSCURO, 8, 1)
		c.agregar_capsula(Vector3(0.024, -0.264, -0.026), Vector3(-0.024, -0.274, -0.022), 0.022, 0.019, OSCURO, 8, 1)
		c.agregar_capsula(Vector3(0.024, -0.268, 0.016), Vector3(-0.026, -0.272, 0.018), 0.023, 0.019, OSCURO, 8, 1)
		c.agregar_capsula(Vector3(0.022, -0.262, 0.056), Vector3(-0.024, -0.266, 0.054), 0.021, 0.018, OSCURO, 8, 1)
	else:
		# Guante izquierdo inflado con 4 dedos en postura relajada (lamina 01).
		c.agregar_elipsoide(Vector3(0.0, -0.242, -0.004), Vector3(0.055, 0.065, 0.070), Basis.IDENTITY, OSCURO, 10, 6)
		c.agregar_capsula(Vector3(0.026, -0.234, -0.044), Vector3(0.055, -0.288, -0.068), 0.024, 0.019, OSCURO, 8, 1)
		c.agregar_capsula(Vector3(0.014, -0.282, -0.040), Vector3(0.024, -0.348, -0.042), 0.022, 0.018, OSCURO, 8, 1)
		c.agregar_capsula(Vector3(0.008, -0.288, 0.0), Vector3(0.018, -0.360, 0.0), 0.023, 0.018, OSCURO, 8, 1)
		c.agregar_capsula(Vector3(0.014, -0.282, 0.038), Vector3(0.024, -0.342, 0.036), 0.021, 0.017, OSCURO, 8, 1)
	return c.construir(MAT_PALETA)


static func _malla_segmento_pierna(y0: float, y1: float, r0: float, r1: float) -> ArrayMesh:
	var c := Formas.new()
	c.agregar_capsula(Vector3(0.0, y0, 0.0), Vector3(0.0, y1, 0.0), r0, r1, CREMA, 12, 2)
	return c.construir(MAT_PALETA)


static func _malla_pie() -> ArrayMesh:
	var c := Formas.new()
	c.agregar_toro(Vector3(0.0, -0.005, 0.0), 0.134, 0.138, 0.024, Basis.IDENTITY, OSCURO, 14, 6)
	# Empeine y puntera abombada estilo juguete (laminas 01 a 03).
	var perfil_bota: Array = [
		[-0.185, 0.0, 0.0, -0.046],
		[-0.185, 0.154, 0.194, -0.046],
		[-0.135, 0.162, 0.204, -0.046],
		[-0.080, 0.152, 0.184, -0.034],
		[-0.042, 0.138, 0.150, -0.012],
		[-0.004, 0.130, 0.134, 0.0],
		[0.012, 0.0, 0.0, 0.0],
	]
	Perfiles.agregar_revolucion(c, perfil_bota, Vector3.ZERO, Basis.IDENTITY, CREMA, 14)
	# Suela plana en y = -0.230 (toca exactamente y = 0.0 en reposo).
	var perfil_suela: Array = [
		[-0.230, 0.0, 0.0, -0.046],
		[-0.230, 0.148, 0.190, -0.046],
		[-0.220, 0.162, 0.204, -0.046],
		[-0.186, 0.162, 0.204, -0.046],
		[-0.176, 0.152, 0.194, -0.046],
		[-0.176, 0.0, 0.0, -0.046],
	]
	Perfiles.agregar_revolucion(c, perfil_suela, Vector3.ZERO, Basis.IDENTITY, OSCURO, 14)
	return c.construir(MAT_PALETA)
