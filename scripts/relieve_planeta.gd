class_name RelievePlaneta
extends RefCounted
## Fuente unica de altura y normal del planeta, alineada con la malla visible.

const TipoDatosRelieve = preload("res://scripts/datos_relieve.gd")
const TipoEvaluador = preload("res://scripts/evaluador_relieve.gd")

const NORMALES_CARAS: Array[Vector3] = [
	Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD,
]
const EJES_U: Array[Vector3] = [
	Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT, Vector3.LEFT, Vector3.RIGHT,
]
const EJES_V: Array[Vector3] = [
	Vector3.DOWN, Vector3.DOWN, Vector3.BACK, Vector3.BACK, Vector3.DOWN, Vector3.DOWN,
]

var radio_base: float = 358.0
var segmentos_por_cara: int = 140
var datos: TipoDatosRelieve

var _evaluador: TipoEvaluador = TipoEvaluador.new()
var _vertices_caras: Array[PackedVector3Array] = []
var _alturas_caras: Array[PackedFloat32Array] = []
var _tipos_caras: Array[PackedByteArray] = []
var _radio_minimo: float = 358.0
var _radio_maximo: float = 358.0


func configurar(nuevo_radio: float, nuevos_datos: TipoDatosRelieve, nuevos_segmentos: int = 140) -> void:
	radio_base = maxf(nuevo_radio, 1.0)
	segmentos_por_cara = maxi(nuevos_segmentos, 4)
	datos = nuevos_datos if nuevos_datos != null else TipoDatosRelieve.new()
	_evaluador.configurar(radio_base, datos)
	_construir_rejilla_vertices()


func altura_continua(direccion: Vector3) -> float:
	return _evaluador.altura_continua(direccion)


func muestrear(direccion: Vector3) -> Dictionary:
	var d: Vector3 = Vector3.UP if direccion.is_zero_approx() else direccion.normalized()
	var ax: float = absf(d.x)
	var ay: float = absf(d.y)
	var az: float = absf(d.z)
	var cara: int
	var p: Vector3
	if ax >= ay and ax >= az:
		cara = 0 if d.x >= 0.0 else 1
		p = d / ax
	elif ay >= ax and ay >= az:
		cara = 2 if d.y >= 0.0 else 3
		p = d / ay
	else:
		cara = 4 if d.z >= 0.0 else 5
		p = d / az
	var seg_f: float = float(segmentos_por_cara)
	var fu: float = clampf((p.dot(EJES_U[cara]) + 1.0) * 0.5 * seg_f, 0.0, seg_f)
	var fv: float = clampf((p.dot(EJES_V[cara]) + 1.0) * 0.5 * seg_f, 0.0, seg_f)
	var col: int = mini(int(fu), segmentos_por_cara - 1)
	var fila: int = mini(int(fv), segmentos_por_cara - 1)
	var lado: int = segmentos_por_cara + 1
	var a: int = fila * lado + col
	var c: int = a + lado
	var verts: PackedVector3Array = _vertices_caras[cara]
	var v0: Vector3 = verts[a]
	var v1: Vector3 = verts[c + 1] if (fu - float(col) >= fv - float(fila)) else verts[c]
	var v2: Vector3 = verts[a + 1] if (fu - float(col) >= fv - float(fila)) else verts[c + 1]
	var normal_cruda: Vector3 = (v2 - v0).cross(v1 - v0)
	var denom: float = d.dot(normal_cruda)
	var radio_exacto: float = v0.dot(normal_cruda) / denom if absf(denom) > 0.0000001 else radio_base
	var normal_unidad: Vector3 = normal_cruda.normalized()
	if normal_unidad.dot(d) < 0.0:
		normal_unidad = -normal_unidad
	return {"radio": radio_exacto, "altura": radio_exacto - radio_base, "normal": normal_unidad}


func altura_en_direccion(direccion: Vector3) -> float: return muestrear(direccion)["altura"] as float
func radio_en_direccion(direccion: Vector3) -> float: return muestrear(direccion)["radio"] as float
func normal_en_direccion(direccion: Vector3) -> Vector3: return muestrear(direccion)["normal"] as Vector3


func punto_superficie(centro: Vector3, direccion: Vector3, desplazamiento_normal: float = 0.0) -> Vector3:
	var d: Vector3 = Vector3.UP if direccion.is_zero_approx() else direccion.normalized()
	var muestra: Dictionary = muestrear(d)
	var base: Vector3 = centro + d * (muestra["radio"] as float)
	return base if is_zero_approx(desplazamiento_normal) else base + (muestra["normal"] as Vector3) * desplazamiento_normal


func es_fondo_valle(direccion: Vector3) -> bool: return _evaluador.es_fondo_valle(direccion)
func fondos_valles() -> Array[Dictionary]: return _evaluador.fondos_valles()
func montanas() -> Array[Dictionary]: return _evaluador.montanas()
func mesetas() -> Array[Dictionary]: return _evaluador.mesetas()
func esta_en_zona_sin_residuos(direccion: Vector3, margen: float = 0.0) -> bool: return _evaluador.esta_en_zona_sin_residuos(direccion, margen)
func expulsar_de_zonas_sin_residuos(direccion: Vector3, margen: float = 0.5) -> Vector3: return _evaluador.expulsar_de_zonas_sin_residuos(direccion, margen)
func radio_minimo() -> float: return _radio_minimo
func radio_maximo() -> float: return _radio_maximo
func vertices_cara(cara: int) -> PackedVector3Array: return _vertices_caras[cara]
func alturas_cara(cara: int) -> PackedFloat32Array: return _alturas_caras[cara]
func tipos_cara(cara: int) -> PackedByteArray: return _tipos_caras[cara]


func _construir_rejilla_vertices() -> void:
	_vertices_caras.clear()
	_alturas_caras.clear()
	_tipos_caras.clear()
	_radio_minimo = INF
	_radio_maximo = -INF
	var seg: int = segmentos_por_cara
	var lado: int = seg + 1
	var inv_seg: float = 1.0 / float(seg)
	for cara: int in 6:
		var n_cara: Vector3 = NORMALES_CARAS[cara]
		var eu: Vector3 = EJES_U[cara]
		var ev: Vector3 = EJES_V[cara]
		var verts := PackedVector3Array()
		var alts := PackedFloat32Array()
		var tipos := PackedByteArray()
		verts.resize(lado * lado)
		alts.resize(lado * lado)
		tipos.resize(lado * lado)
		for fila: int in lado:
			var base_v: Vector3 = n_cara + ev * (float(2 * fila - seg) * inv_seg)
			var fo: int = fila * lado
			for col: int in lado:
				var dir: Vector3 = (base_v + eu * (float(2 * col - seg) * inv_seg)).normalized()
				var det: Dictionary = _evaluador.evaluar_detalle(dir, cara)
				var h: float = det["altura"] as float
				var r: float = radio_base + h
				var idx: int = fo + col
				verts[idx] = dir * r
				alts[idx] = h
				tipos[idx] = det["tipo"] as int
				_radio_minimo = minf(_radio_minimo, r)
				_radio_maximo = maxf(_radio_maximo, r)
		_vertices_caras.append(verts)
		_alturas_caras.append(alts)
		_tipos_caras.append(tipos)
