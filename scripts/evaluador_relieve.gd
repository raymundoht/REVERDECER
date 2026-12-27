class_name EvaluadorRelieve
extends RefCounted
## Evalua la altura determinista de montanas, mesetas, canones, llanuras y zonas llanas.

const TipoDatosRelieve = preload("res://scripts/datos_relieve.gd")
const TipoZonaLlana = preload("res://scripts/zona_llana.gd")
const GeneradorRasgos = preload("res://scripts/generador_rasgos_relieve.gd")
const Formas = preload("res://scripts/formas_relieve.gd")
const MARGEN_MALLA_LLANA: float = 6.5
const TIPO_LLANURA: int = 0
const TIPO_MONTANA: int = 1
const TIPO_MESETA: int = 2
const TIPO_CANON: int = 3

var _datos: TipoDatosRelieve
var _radio_base: float = 358.0
var _pendiente_transicion: float = 0.45
var _ruido_llanura := FastNoiseLite.new()
var _montanas: Array[Dictionary] = []
var _mesetas: Array[Dictionary] = []
var _canones: Array[Dictionary] = []
var _montanas_cara: Array = []
var _mesetas_cara: Array = []
var _canones_cara: Array = []
var _zonas_dir := PackedVector3Array()
var _zonas_radio := PackedFloat32Array()
var _zonas_transicion := PackedFloat32Array()
var _zonas_alcance := PackedFloat32Array()
var _zonas_altura := PackedFloat32Array()
var _zonas_cos_ext := PackedFloat32Array()
var _excl_dir := PackedVector3Array()
var _excl_radio := PackedFloat32Array()


func configurar(radio_base: float, datos: TipoDatosRelieve) -> void:
	_radio_base = maxf(radio_base, 1.0)
	_datos = datos if datos != null else TipoDatosRelieve.new()
	_pendiente_transicion = tan(deg_to_rad(clampf(_datos.pendiente_maxima_grados, 15.0, 45.0))) * 0.56
	_ruido_llanura.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ruido_llanura.seed = _datos.semilla + 17
	_ruido_llanura.frequency = 1.0 / 340.0
	_ruido_llanura.fractal_type = FastNoiseLite.FRACTAL_NONE
	_cachear_zonas()
	var rasgos: Dictionary = GeneradorRasgos.generar(_radio_base, _datos)
	_montanas = rasgos["montanas"] as Array[Dictionary]
	_mesetas = rasgos["mesetas"] as Array[Dictionary]
	_canones = rasgos["canones"] as Array[Dictionary]
	_agrupar_por_cara()


func altura_continua(direccion: Vector3) -> float:
	return evaluar_detalle(direccion, -1)["altura"] as float


func evaluar_detalle(direccion: Vector3, cara: int = -1) -> Dictionary:
	var d: Vector3 = Vector3.UP if direccion.is_zero_approx() else direccion.normalized()
	var lista_m: Array = _montanas_cara[cara] as Array if cara >= 0 else _montanas
	var lista_ms: Array = _mesetas_cara[cara] as Array if cara >= 0 else _mesetas
	var lista_c: Array = _canones_cara[cara] as Array if cara >= 0 else _canones
	var h_mont: float = 0.0
	for m: Dictionary in lista_m:
		var hm: float = Formas.evaluar_montana(d, m, _radio_base)
		if hm > 0.0: h_mont = Formas.max_suave(h_mont, hm, 3.2) if h_mont > 0.0 else hm
	var h_meseta: float = 0.0
	for ms: Dictionary in lista_ms: h_meseta = maxf(h_meseta, Formas.evaluar_meseta(d, ms, _radio_base))
	var h_canon: float = 0.0
	for c: Dictionary in lista_c: h_canon = minf(h_canon, Formas.evaluar_canon(d, c, _radio_base))
	var h_elev: float = maxf(h_mont, h_meseta)
	var tipo: int = TIPO_MONTANA if (h_mont >= h_meseta and h_mont > 0.6) else (TIPO_MESETA if h_meseta > 0.6 else (TIPO_CANON if h_canon < -0.6 else TIPO_LLANURA))
	var ondulacion: float = _ruido_llanura.get_noise_3dv(d * _radio_base) * _datos.ondulacion_llanura
	var peso_llano: float = clampf(1.0 - maxf(h_elev / 14.0, -h_canon / 14.0), 0.0, 1.0)
	var h_bruta: float = h_elev + h_canon * clampf(1.0 - h_elev / 6.0, 0.0, 1.0) + ondulacion * peso_llano
	var h_final: float = _aplicar_zonas_llanas(d, h_bruta)
	return {"altura": h_final, "tipo": TIPO_LLANURA if (absf(h_final) < 0.01 and absf(h_bruta) > 0.5) else tipo}


func es_fondo_valle(direccion: Vector3) -> bool:
	var d: Vector3 = Vector3.UP if direccion.is_zero_approx() else direccion.normalized()
	for i: int in _zonas_dir.size():
		if acos(clampf(d.dot(_zonas_dir[i]), -1.0, 1.0)) * _radio_base <= _zonas_radio[i]:
			return false
	for c: Dictionary in _canones:
		if d.dot(c["centro"] as Vector3) <= (c["cos_alcance"] as float):
			continue
		var proj: Vector2 = Formas.distancia_eje_canon(d, c["puntos"] as PackedVector3Array, _radio_base)
		if proj.x <= (c["ancho_fondo"] as float) and proj.y >= 0.14 and proj.y <= 0.86:
			return true
	return false


func fondos_valles() -> Array[Dictionary]:
	var resultado: Array[Dictionary] = []
	for c: Dictionary in _canones:
		resultado.append({
			"nombre": c["nombre"], "puntos": (c["puntos"] as PackedVector3Array).duplicate(),
			"ancho_fondo": (c["ancho_fondo"] as float) * 2.0,
			"ancho_total": ((c["ancho_fondo"] as float) + (c["ancho_talud"] as float)) * 2.0,
			"profundidad": -(c["profundidad"] as float),
		})
	return resultado


func montanas() -> Array[Dictionary]: return _montanas
func mesetas() -> Array[Dictionary]: return _mesetas


func esta_en_zona_sin_residuos(direccion: Vector3, margen: float = 0.0) -> bool:
	var d: Vector3 = direccion.normalized()
	for i: int in _excl_dir.size():
		if acos(clampf(d.dot(_excl_dir[i]), -1.0, 1.0)) * _radio_base <= _excl_radio[i] + margen:
			return true
	return false


func expulsar_de_zonas_sin_residuos(direccion: Vector3, margen: float = 0.5) -> Vector3:
	var d: Vector3 = direccion.normalized()
	for i: int in _excl_dir.size():
		var cz: Vector3 = _excl_dir[i]
		var limite: float = _excl_radio[i] + margen
		if acos(clampf(d.dot(cz), -1.0, 1.0)) * _radio_base <= limite:
			var tang: Vector3 = d - cz * d.dot(cz)
			if tang.is_zero_approx():
				var ref: Vector3 = Vector3.RIGHT if absf(cz.x) < 0.9 else Vector3.FORWARD
				tang = ref - cz * ref.dot(cz)
			var ang: float = (limite + 0.5) / _radio_base
			d = (cz * cos(ang) + tang.normalized() * sin(ang)).normalized()
	return d


func _aplicar_zonas_llanas(d: Vector3, altura: float) -> float:
	var resultado: float = altura
	for i: int in _zonas_dir.size():
		var coseno: float = d.dot(_zonas_dir[i])
		if coseno <= _zonas_cos_ext[i]:
			continue
		var dist: float = acos(clampf(coseno, -1.0, 1.0)) * _radio_base
		var r_llano: float = _zonas_radio[i]
		var obj: float = _zonas_altura[i]
		if dist <= r_llano:
			return obj
		var s: float = dist - r_llano
		var u: float = clampf(s / _zonas_alcance[i], 0.0, 1.0)
		if u >= 1.0:
			continue
		var techo: float = _pendiente_transicion * (s * s) / ((s + _zonas_transicion[i] * 0.45) * maxf(1.0 - u * u, 0.0001))
		var dh: float = resultado - obj
		if absf(dh) > 0.0001:
			var ratio: float = absf(dh) / maxf(techo, 0.0001)
			resultado = obj + dh / pow(1.0 + ratio * ratio * ratio, 1.0 / 3.0)
	return resultado


func _cachear_zonas() -> void:
	_zonas_dir.clear(); _zonas_radio.clear(); _zonas_transicion.clear()
	_zonas_alcance.clear(); _zonas_altura.clear(); _zonas_cos_ext.clear()
	_excl_dir.clear(); _excl_radio.clear()
	var extra: float = maxf(_datos.altura_maxima, _datos.profundidad_valle) / _pendiente_transicion * 1.4 + 16.0
	for zona: TipoZonaLlana in _datos.zonas_llanas:
		if zona == null:
			continue
		var dir_z: Vector3 = zona.direccion_normalizada()
		var r_ef: float = zona.radio_llano + MARGEN_MALLA_LLANA
		var trans: float = maxf(zona.ancho_transicion, 8.0)
		var alc: float = maxf(trans * 2.2, extra)
		_zonas_dir.append(dir_z); _zonas_radio.append(r_ef); _zonas_transicion.append(trans)
		_zonas_alcance.append(alc); _zonas_altura.append(zona.altura_objetivo)
		_zonas_cos_ext.append(cos(minf((r_ef + alc) / _radio_base, PI)))
		if zona.excluir_residuos:
			_excl_dir.append(dir_z); _excl_radio.append(zona.radio_llano)


func _agrupar_por_cara() -> void:
	var normales: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	var ang_cara: float = acos(1.0 / sqrt(3.0))
	_montanas_cara.clear(); _mesetas_cara.clear(); _canones_cara.clear()
	for n: Vector3 in normales:
		_montanas_cara.append(_filtrar_por_cara(_montanas, n, ang_cara))
		_mesetas_cara.append(_filtrar_por_cara(_mesetas, n, ang_cara))
		_canones_cara.append(_filtrar_por_cara(_canones, n, ang_cara))


func _filtrar_por_cara(lista: Array[Dictionary], normal_cara: Vector3, ang_cara: float) -> Array:
	var sub: Array = []
	for item: Dictionary in lista:
		if acos(clampf((item["centro"] as Vector3).dot(normal_cara), -1.0, 1.0)) <= ang_cara + acos(clampf(item["cos_alcance"] as float, -1.0, 1.0)):
			sub.append(item)
	return sub
