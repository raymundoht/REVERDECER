class_name ReglasColocacionFormaciones
extends RefCounted
## Valida zonas despejadas, terreno y colores para colocar formaciones de roca.

const TipoDatos = preload("res://scripts/datos_formaciones.gd")
const TipoZonaLlana = preload("res://scripts/zona_llana.gd")
const Geometria = preload("res://scripts/geometria_planetaria.gd")
const Formas = preload("res://scripts/formas_relieve.gd")

var planeta: Node3D
var nave: Node3D
var datos: TipoDatos
var centro := Vector3.ZERO
var radio: float = 358.0
var zonas_llanas: Array[TipoZonaLlana] = []
var valles: Array[Dictionary] = []
var dir_nave := Vector3.UP
var tiene_nave: bool = false


func configurar(nuevo_planeta: Node3D, nueva_nave: Node3D, nuevos_datos: TipoDatos) -> void:
	planeta = nuevo_planeta
	nave = nueva_nave
	datos = nuevos_datos
	centro = planeta.global_position
	radio = planeta.get("radio") as float
	zonas_llanas = planeta.call("zonas_llanas") as Array[TipoZonaLlana]
	valles = planeta.call("fondos_valles") as Array[Dictionary]
	tiene_nave = nave != null and nave.has_method("posicion_base")
	if tiene_nave:
		dir_nave = Geometria.vertical(nave.call("posicion_base") as Vector3, centro)


func muestrear_apoyo(dir: Vector3) -> Dictionary:
	var d: Vector3 = dir.normalized()
	var pos: Vector3 = planeta.call("punto_superficie", d) as Vector3
	var norm: Vector3 = planeta.call("normal_en_direccion", d) as Vector3
	var r_actual: float = pos.distance_to(centro)
	var pend: float = rad_to_deg(acos(clampf(norm.dot(d), -1.0, 1.0)))
	return {"pos": pos, "normal": norm, "radio": r_actual, "altura": r_actual - radio, "pendiente": pend}


func punto_despejado(dir: Vector3, radio_huella: float, margen_canon_extra: float = 0.0) -> bool:
	var d: Vector3 = dir.normalized()
	if arco(d, Vector3.UP) < datos.radio_libre_inicio + radio_huella:
		return false
	if absf(d.x) * radio < datos.corredor_meridiano + radio_huella:
		return false
	var pos: Vector3 = planeta.call("punto_superficie", d) as Vector3
	if tiene_nave:
		if nave.call("esta_en_zona_base", pos, datos.margen_nave + radio_huella) as bool:
			return false
		if arco(d, dir_nave) < 22.0 + radio_huella:
			return false
	for z: TipoZonaLlana in zonas_llanas:
		if z == null:
			continue
		var dist: float = arco(d, z.direccion_normalizada())
		if z.excluir_residuos and dist < z.radio_llano + datos.margen_tiendas + radio_huella:
			return false
		if z.nombre == "base_nave" and dist < 24.0 + radio_huella:
			return false
	for v: Dictionary in valles:
		var pts: PackedVector3Array = v["puntos"] as PackedVector3Array
		var proj: Vector2 = Formas.distancia_eje_canon(d, pts, radio)
		var medio_fondo: float = (v["ancho_fondo"] as float) * 0.5
		if proj.y >= 0.04 and proj.y <= 0.96 and proj.x < medio_fondo + datos.margen_canon + margen_canon_extra + radio_huella:
			return false
	return true


func en_rampa_meseta(dir: Vector3, meseta: Dictionary) -> bool:
	var c: Vector3 = meseta["centro"] as Vector3
	var tang: Vector3 = dir - c * dir.dot(c)
	if tang.length_squared() < 0.000001:
		return false
	var lx: float = tang.dot(meseta["eje_u"] as Vector3) / (meseta["elongacion"] as float)
	var ly: float = tang.dot(meseta["eje_v"] as Vector3)
	var ang: float = atan2(ly, lx)
	return absf(wrapf(ang - (meseta["angulo_subida"] as float), -PI, PI)) < 0.62


func marco_orientado(dir: Vector3, normal: Vector3, mezcla_normal: float, giro: float) -> Basis:
	var arriba: Vector3 = dir.slerp(normal.normalized(), clampf(mezcla_normal, 0.0, 1.0)).normalized()
	var base: Basis = Geometria.crear_marco(arriba, Vector3.FORWARD)
	return base * Basis(Quaternion(Vector3.UP, giro))


func marco_hacia(dir: Vector3, frente_deseado: Vector3) -> Basis:
	return Geometria.crear_marco(dir.normalized(), frente_deseado)


func radio_minimo_borde(dir: Vector3, marco: Basis, r_muestra: float) -> float:
	var r_min: float = (planeta.call("punto_superficie", dir) as Vector3).distance_to(centro)
	for ejes: Vector3 in [marco.x, -marco.x, marco.z, -marco.z]:
		var d_b: Vector3 = desplazar(dir, ejes, r_muestra)
		var rb: float = (planeta.call("punto_superficie", d_b) as Vector3).distance_to(centro)
		r_min = minf(r_min, rb)
	return r_min


func variar_color(base: Color, rng: RandomNumberGenerator) -> Color:
	var v: float = datos.variacion_color
	var c := Color(
		clampf(base.r + rng.randf_range(-v, v), 0.05, 1.0),
		clampf(base.g + rng.randf_range(-v, v * 0.8), 0.05, 1.0),
		clampf(base.b + rng.randf_range(-v, v * 0.8), 0.05, 1.0),
		1.0
	)
	return c.srgb_to_linear()


func arco(a: Vector3, b: Vector3) -> float:
	return acos(clampf(a.dot(b), -1.0, 1.0)) * radio


func desplazar(origen: Vector3, dir_tang: Vector3, metros: float) -> Vector3:
	var tang: Vector3 = dir_tang - origen * dir_tang.dot(origen)
	if tang.length_squared() < 0.000001:
		var ref: Vector3 = Vector3.RIGHT if absf(origen.x) < 0.9 else Vector3.FORWARD
		tang = ref - origen * ref.dot(origen)
	var ang: float = metros / radio
	return (origen * cos(ang) + tang.normalized() * sin(ang)).normalized()


func dir_aleatoria(rng: RandomNumberGenerator) -> Vector3:
	var y: float = rng.randf_range(-1.0, 1.0)
	var a: float = rng.randf_range(-PI, PI)
	var r_xy: float = sqrt(maxf(0.0, 1.0 - y * y))
	return Vector3(cos(a) * r_xy, y, sin(a) * r_xy)
