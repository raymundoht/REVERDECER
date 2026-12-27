class_name AnimadorAstronauta
extends Node
## Anima al astronauta por codigo leyendo velocidad y estado de pinza sin acoplarse.

const VELOCIDAD_CAMINAR: float = 5.0
const VELOCIDAD_CORRER: float = 8.0
const DURACION_GESTO: float = 0.36
const PUNTOS_SUELA: Array[Vector3] = [
	Vector3(0.0, -0.230, -0.236), Vector3(0.0, -0.230, 0.144),
	Vector3(-0.148, -0.230, -0.046), Vector3(0.148, -0.230, -0.046),
]

var _tiempo: float = 0.0
var _fase_paso: float = 0.0
var _mezcla_marcha: float = 0.0
var _intensidad_carrera: float = 0.0
var _rapidez_suave: float = 0.0
var _pos_anterior := Vector3.ZERO
var _tiene_pos: bool = false
var _estaba_sujetando: bool = false
var _ultimo_id_sujeto: int = -1
var _gesto_activo: bool = false
var _tiempo_gesto: float = 0.0
var _apertura_mordaza: float = 0.0
var _angulo_gatillo: float = 0.0
var _alcance_brazo: float = 0.0
var _base_columna := Vector3.ZERO
var _base_antena := Vector3.ZERO

@onready var _raiz: Node3D = get_parent() as Node3D
@onready var _cadera: Node3D = _raiz.get_node("Cadera") as Node3D
@onready var _columna: Node3D = _raiz.get_node("Cadera/Columna") as Node3D
@onready var _pecho: Node3D = _raiz.get_node("Cadera/Columna/Pecho") as Node3D
@onready var _cabeza: Node3D = _raiz.get_node("Cadera/Columna/Pecho/Cuello/Cabeza") as Node3D
@onready var _antena: Node3D = _raiz.get_node("Cadera/Columna/Pecho/Cuello/Cabeza/Antena") as Node3D
@onready var _brazo_izq: Node3D = _raiz.get_node("Cadera/Columna/Pecho/HombroIzquierdo/BrazoIzquierdo") as Node3D
@onready var _codo_izq: Node3D = _raiz.get_node("Cadera/Columna/Pecho/HombroIzquierdo/BrazoIzquierdo/CodoIzquierdo") as Node3D
@onready var _brazo_der: Node3D = _raiz.get_node("Cadera/Columna/Pecho/HombroDerecho/BrazoDerecho") as Node3D
@onready var _codo_der: Node3D = _raiz.get_node("Cadera/Columna/Pecho/HombroDerecho/BrazoDerecho/CodoDerecho") as Node3D
@onready var _muslo_izq: Node3D = _raiz.get_node("Cadera/MusloIzquierdo") as Node3D
@onready var _rodilla_izq: Node3D = _raiz.get_node("Cadera/MusloIzquierdo/RodillaIzquierda") as Node3D
@onready var _pie_izq: Node3D = _raiz.get_node("Cadera/MusloIzquierdo/RodillaIzquierda/PieIzquierdo") as Node3D
@onready var _muslo_der: Node3D = _raiz.get_node("Cadera/MusloDerecho") as Node3D
@onready var _rodilla_der: Node3D = _raiz.get_node("Cadera/MusloDerecho/RodillaDerecha") as Node3D
@onready var _pie_der: Node3D = _raiz.get_node("Cadera/MusloDerecho/RodillaDerecha/PieDerecho") as Node3D
@onready var _anclaje_mochila: Node3D = _raiz.get_node("Cadera/Columna/Pecho/AnclajeMochila") as Node3D
@onready var _anclaje_pinza: Node3D = _raiz.get_node("Cadera/Columna/Pecho/HombroDerecho/BrazoDerecho/CodoDerecho/ManoDerecha/AnclajePinza") as Node3D
@onready var _mochila: Node3D = _raiz.get_node("MochilaVisual") as Node3D
@onready var _brote: Node3D = _raiz.get_node("MochilaVisual/Brote") as Node3D
@onready var _pinza: Node3D = _raiz.get_node("Pinza") as Node3D
@onready var _gatillo: Node3D = _raiz.get_node("Pinza/Gatillo") as Node3D
@onready var _mordaza_sup: Node3D = _raiz.get_node("Pinza/MordazaSuperior") as Node3D
@onready var _mordaza_inf: Node3D = _raiz.get_node("Pinza/MordazaInferior") as Node3D


func _ready() -> void:
	_base_columna = _columna.position
	_base_antena = _antena.rotation
	_anclaje_pinza.basis = (_brazo_der.basis * _codo_der.basis).inverse()
	_actualizar_anclajes()


func _physics_process(delta: float) -> void:
	if delta <= 0.0:
		return
	_tiempo += delta
	var peso: float = 1.0 - exp(-10.0 * delta)
	_rapidez_suave = lerpf(_rapidez_suave, _leer_rapidez_planar(delta), peso)
	_mezcla_marcha = lerpf(_mezcla_marcha, clampf(_rapidez_suave / 0.85, 0.0, 1.0), 1.0 - exp(-12.0 * delta))
	_intensidad_carrera = lerpf(_intensidad_carrera, clampf((_rapidez_suave - VELOCIDAD_CAMINAR) / (VELOCIDAD_CORRER - VELOCIDAD_CAMINAR), 0.0, 1.0), peso)
	var largo_ciclo: float = lerpf(1.45, 2.35, clampf(_rapidez_suave / VELOCIDAD_CORRER, 0.0, 1.0))
	if _rapidez_suave > 0.05:
		_fase_paso = wrapf(_fase_paso + TAU * _rapidez_suave * delta / largo_ciclo, 0.0, TAU)
	_actualizar_gesto_pinza(delta)
	_animar_piernas()
	_apoyar_pies_en_suelo()
	_animar_cuerpo_superior()
	_actualizar_anclajes()


func _leer_rapidez_planar(delta: float) -> float:
	var padre: Node = _raiz.get_parent()
	var arriba: Vector3 = _raiz.global_basis.y.normalized()
	if padre is CharacterBody3D:
		var vel: Vector3 = (padre as CharacterBody3D).velocity
		return (vel - arriba * vel.dot(arriba)).length()
	var pos: Vector3 = _raiz.global_position
	if not _tiene_pos:
		_pos_anterior = pos
		_tiene_pos = true
		return 0.0
	var disp: Vector3 = pos - _pos_anterior
	_pos_anterior = pos
	return (disp - arriba * disp.dot(arriba)).length() / delta


func _actualizar_gesto_pinza(delta: float) -> void:
	var sujetando: bool = _pinza.has_method("esta_sujetando") and (_pinza.call("esta_sujetando") as bool)
	var id_actual: int = (_pinza.call("id_sujeto") as int) if _pinza.has_method("id_sujeto") else -1
	if sujetando and (not _estaba_sujetando or id_actual != _ultimo_id_sujeto):
		_gesto_activo = true
		_tiempo_gesto = 0.0
	_estaba_sujetando = sujetando
	_ultimo_id_sujeto = id_actual
	var obj := Vector3.ZERO
	if _gesto_activo:
		_tiempo_gesto += delta
		var p: float = _tiempo_gesto / DURACION_GESTO
		if p >= 1.0:
			_gesto_activo = false
		elif p < 0.24:
			var t: float = sin(p / 0.24 * PI * 0.5)
			obj = Vector3(0.36 * t, 0.0, 0.14 * t)
		elif p < 0.62:
			var t: float = (p - 0.24) / 0.38
			var k: float = minf(1.0, t * 2.2)
			obj = Vector3(lerpf(0.36, -0.34, k), 0.35 * k, lerpf(0.14, -0.05, t))
		else:
			var t: float = (p - 0.62) / 0.38
			obj = Vector3(lerpf(-0.34, 0.0, t), lerpf(0.35, 0.0, t), lerpf(-0.05, 0.0, t))
	var suav: float = 1.0 - exp(-26.0 * delta)
	_apertura_mordaza = lerpf(_apertura_mordaza, obj.x, suav)
	_angulo_gatillo = lerpf(_angulo_gatillo, obj.y, suav)
	_alcance_brazo = lerpf(_alcance_brazo, obj.z, suav)
	_mordaza_sup.rotation = Vector3(_apertura_mordaza, 0.0, 0.0)
	_mordaza_inf.rotation = Vector3(-_apertura_mordaza, 0.0, 0.0)
	_gatillo.rotation = Vector3(_angulo_gatillo, 0.0, 0.0)


func _animar_piernas() -> void:
	var amp_c: float = lerpf(0.56, 0.86, _intensidad_carrera) * _mezcla_marcha
	var amp_r: float = lerpf(0.54, 0.88, _intensidad_carrera) * _mezcla_marcha
	for dato: Array in [[_muslo_izq, _rodilla_izq, _pie_izq, _fase_paso], [_muslo_der, _rodilla_der, _pie_der, _fase_paso + PI]]:
		var fase: float = dato[3] as float
		var s: float = sin(fase)
		var hip: float = amp_c * s
		var knee: float = -amp_r * pow(maxf(0.0, cos(fase)), 1.15) - 0.06 * _mezcla_marcha
		var tilt: float = (0.09 * maxf(0.0, s) - 0.11 * maxf(0.0, -s)) * _mezcla_marcha
		(dato[0] as Node3D).rotation = Vector3(hip, 0.0, 0.0)
		(dato[1] as Node3D).rotation = Vector3(knee, 0.0, 0.0)
		(dato[2] as Node3D).rotation = Vector3(-(hip + knee) + tilt, 0.0, 0.0)


func _apoyar_pies_en_suelo() -> void:
	_cadera.rotation = Vector3(0.0, -0.09 * sin(_fase_paso) * _mezcla_marcha, 0.045 * sin(_fase_paso) * _mezcla_marcha)
	var base_cadera := Transform3D(_cadera.basis, Vector3.ZERO)
	var min_y: float = INF
	for cadena: Array in [[_muslo_izq, _rodilla_izq, _pie_izq], [_muslo_der, _rodilla_der, _pie_der]]:
		var t: Transform3D = base_cadera * (cadena[0] as Node3D).transform * (cadena[1] as Node3D).transform * (cadena[2] as Node3D).transform
		for pt: Vector3 in PUNTOS_SUELA:
			min_y = minf(min_y, (t * pt).y)
	_cadera.position = Vector3(0.0, -min_y, 0.0)


func _animar_cuerpo_superior() -> void:
	var resp: float = sin(_tiempo * 2.1)
	var incl: float = lerpf(-0.07, -0.20, _intensidad_carrera) * _mezcla_marcha + resp * 0.014 * (1.0 - _mezcla_marcha)
	var giro: float = 0.11 * sin(_fase_paso) * _mezcla_marcha
	_columna.position = _base_columna + Vector3(0.0, resp * 0.008 * (1.0 - 0.5 * _mezcla_marcha), 0.0)
	_columna.rotation = Vector3(incl, giro, -0.03 * sin(_fase_paso) * _mezcla_marcha)
	_cabeza.rotation = Vector3(-incl * 0.6 + resp * 0.015, -giro * 0.5, 0.025 * sin(_tiempo * 1.4) * (1.0 - _mezcla_marcha))
	var bal_izq: float = -lerpf(0.55, 0.85, _intensidad_carrera) * _mezcla_marcha * sin(_fase_paso)
	_brazo_izq.rotation = Vector3(0.06 + bal_izq, 0.0, -0.44 - resp * 0.025)
	_codo_izq.rotation = Vector3(0.18 + maxf(0.0, bal_izq) * 0.45 + 0.14 * _intensidad_carrera, 0.0, 0.06)
	var bal_der: float = 0.16 * sin(_fase_paso) * _mezcla_marcha
	_brazo_der.rotation = Vector3(0.25 + bal_der + _alcance_brazo * 0.5, 0.0, 0.28 + resp * 0.015)
	_codo_der.rotation = Vector3(1.00 - bal_der * 0.4 - _alcance_brazo * 0.7, 0.0, -0.20)
	var brisa: float = sin(_tiempo * 2.7)
	var rebote: float = cos(_fase_paso * 2.0) * _mezcla_marcha
	var inercia: float = lerpf(0.05, 0.16, _intensidad_carrera) * _mezcla_marcha
	_antena.rotation = _base_antena + Vector3(inercia + rebote * 0.09 + brisa * 0.035, 0.0, sin(_fase_paso) * 0.07 * _mezcla_marcha + cos(_tiempo * 1.9) * 0.025)
	_brote.rotation = Vector3(rebote * 0.08 + brisa * 0.04, 0.0, sin(_fase_paso) * 0.09 * _mezcla_marcha + sin(_tiempo * 2.3) * 0.045)


func _actualizar_anclajes() -> void:
	var t_pecho: Transform3D = _cadera.transform * _columna.transform * _pecho.transform
	_mochila.transform = t_pecho * _anclaje_mochila.transform
	var t_mano: Transform3D = (
		t_pecho * (_pecho.get_node("HombroDerecho") as Node3D).transform
		* _brazo_der.transform * _codo_der.transform
		* (_codo_der.get_node("ManoDerecha") as Node3D).transform
	)
	_pinza.transform = t_mano * _anclaje_pinza.transform
