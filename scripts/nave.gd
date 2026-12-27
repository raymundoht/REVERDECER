class_name Nave
extends Node3D
## Nave espacial como base, punto de llegada y zona libre de residuos.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const GeneradorMalla = preload("res://scripts/generador_malla_nave.gd")

const HUELLA_X: float = 10.1
const HUELLA_Z: float = 3.15
const RAMPA_X: float = 2.0
const RAMPA_Z_FIN: float = 5.4
const SERVICIO_X_MIN: float = -8.4
const SERVICIO_X_MAX: float = 10.4
const SERVICIO_Z_MIN: float = -8.6
const SERVICIO_Z_MAX: float = -2.5

@export var desplazamiento_derecha: float = 11.8
@export var desplazamiento_adelante: float = 15.2
@export var hundimiento: float = 0.45

var _planeta: Node3D = null
var _centro_planeta := Vector3.ZERO
var _radio_planeta: float = 358.0

@onready var _cuerpo_visual: Node3D = $CuerpoVisual
@onready var _colision_cuerpo: CollisionShape3D = $ColisionNave/ColisionCuerpo
@onready var _colision_rampa: CollisionShape3D = $ColisionNave/ColisionRampa
@onready var _marcadores: Node3D = $Marcadores
@onready var _marcador_lejano: MeshInstance3D = $MarcadorNave


func _ready() -> void:
	add_to_group("nave_base")
	_construir_visual()
	_construir_colisiones()
	_colocar_en_planeta()


func posicion_base() -> Vector3: return _punto_superficie(global_position - _centro_planeta)
func direccion_rampa() -> Vector3: return -global_basis.z.normalized()
func punto_venta() -> Marker3D: return _marcadores.get_node("PuntoVenta") as Marker3D
func estaciones_mejora() -> Array[Marker3D]: return _marcadores_por_prefijo("EstacionMejora", 3)
func muelles_robot() -> Array[Marker3D]: return _marcadores_por_prefijo("MuelleRobot", 6)
func actualizar_marcador_lejano(mostrar: bool) -> void:
	if _marcador_lejano != null:
		_marcador_lejano.visible = mostrar


func esta_en_huella(punto: Vector3, margen: float = 0.0) -> bool:
	var local: Vector3 = to_local(punto)
	if local.y < -6.0 or local.y > 14.0:
		return false
	var en_casco: bool = absf(local.x) <= HUELLA_X + margen and absf(local.z) <= HUELLA_Z + margen
	var en_rampa: bool = (
		absf(local.x) <= RAMPA_X + margen and local.z >= -RAMPA_Z_FIN - margen and local.z <= -2.4
	)
	return en_casco or en_rampa


func esta_en_zona_servicio(punto: Vector3, margen: float = 0.0) -> bool:
	var local: Vector3 = to_local(punto)
	if local.y < -6.0 or local.y > 14.0:
		return false
	return (
		local.x >= SERVICIO_X_MIN - margen and local.x <= SERVICIO_X_MAX + margen
		and local.z >= SERVICIO_Z_MIN - margen and local.z <= SERVICIO_Z_MAX + margen
	)


func esta_en_zona_base(punto: Vector3, margen: float = 0.0) -> bool:
	return esta_en_huella(punto, margen) or esta_en_zona_servicio(punto, margen)


func expulsar_de_huella(punto: Vector3, margen: float = 0.35) -> Vector3:
	if not esta_en_huella(punto, margen):
		return punto
	var local: Vector3 = to_local(punto)
	var m: float = margen + 0.05
	var candidatos: Array[Vector2] = [
		Vector2(HUELLA_X + m, local.z), Vector2(-HUELLA_X - m, local.z),
		Vector2(local.x, HUELLA_Z + m), Vector2(local.x, -RAMPA_Z_FIN - m),
		Vector2(RAMPA_X + m, minf(local.z, -HUELLA_Z - m)),
		Vector2(-RAMPA_X - m, minf(local.z, -HUELLA_Z - m)),
	]
	if absf(local.x) >= RAMPA_X + m:
		candidatos.append(Vector2(local.x, -HUELLA_Z - m))
	if local.z < -HUELLA_Z:
		candidatos.append(Vector2(RAMPA_X + m, local.z))
		candidatos.append(Vector2(-RAMPA_X - m, local.z))
	return _proyectar_mejor_candidato(punto, local, candidatos)


func expulsar_de_zona_base(punto: Vector3, margen: float = 0.5) -> Vector3:
	if not esta_en_zona_base(punto, margen):
		return punto
	var local: Vector3 = to_local(punto)
	var m: float = margen + 0.1
	var candidatos: Array[Vector2] = [
		Vector2(maxf(HUELLA_X, SERVICIO_X_MAX) + m, local.z), Vector2(-HUELLA_X - m, local.z),
		Vector2(local.x, HUELLA_Z + m), Vector2(local.x, SERVICIO_Z_MIN - m),
	]
	return _proyectar_mejor_candidato(punto, local, candidatos)


func _marcadores_por_prefijo(prefijo: String, cantidad: int) -> Array[Marker3D]:
	var lista: Array[Marker3D] = []
	for indice: int in range(1, cantidad + 1):
		lista.append(_marcadores.get_node("%s%d" % [prefijo, indice]) as Marker3D)
	return lista


func _construir_visual() -> void:
	var nodos: Dictionary = {
		"casco": _cuerpo_visual.get_node("Casco") as MeshInstance3D,
		"oxido": _cuerpo_visual.get_node("FranjaYTurbinas") as MeshInstance3D,
		"metal_oscuro": _cuerpo_visual.get_node("MetalOscuro") as MeshInstance3D,
		"interior": _cuerpo_visual.get_node("InteriorHangar") as MeshInstance3D,
		"ventana": _cuerpo_visual.get_node("Ventanas") as MeshInstance3D,
		"luz_ambar": _cuerpo_visual.get_node("LucesAmbar") as MeshInstance3D,
		"marcador": _marcador_lejano,
	}
	var materiales: Dictionary = {}
	for clave: String in nodos.keys():
		materiales[clave] = (nodos[clave] as MeshInstance3D).material_override
	var mallas: Dictionary = GeneradorMalla.construir_mallas(materiales)
	for clave: String in nodos.keys():
		var instancia: MeshInstance3D = nodos[clave] as MeshInstance3D
		instancia.mesh = mallas[clave] as ArrayMesh
		instancia.material_override = null


func _construir_colisiones() -> void:
	var perfil_casco: Array[Vector2] = [
		Vector2(-9.9, -1.9), Vector2(-8.2, -3.05), Vector2(5.6, -3.05),
		Vector2(7.7, -2.30), Vector2(9.4, -1.50), Vector2(10.0, -0.95),
		Vector2(10.0, 0.95), Vector2(9.4, 1.50), Vector2(7.7, 2.30),
		Vector2(5.6, 3.05), Vector2(-8.2, 3.05), Vector2(-9.9, 1.9),
	]
	_colision_cuerpo.shape = _prisma_vertical(perfil_casco, -0.6, 5.15)
	var perfil_rampa: Array[Vector2] = [
		Vector2(-1.95, -2.60), Vector2(1.95, -2.60),
		Vector2(1.65, -5.32), Vector2(-1.65, -5.32),
	]
	_colision_rampa.shape = _prisma_vertical(perfil_rampa, -0.6, 1.4)


func _prisma_vertical(perfil_xz: Array[Vector2], y_min: float, y_max: float) -> ConvexPolygonShape3D:
	var puntos := PackedVector3Array()
	for p: Vector2 in perfil_xz:
		puntos.append(Vector3(p.x, y_min, p.y))
		puntos.append(Vector3(p.x, y_max, p.y))
	var forma := ConvexPolygonShape3D.new()
	forma.points = puntos
	return forma


func _colocar_en_planeta() -> void:
	_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	if _planeta == null:
		return
	_centro_planeta = _planeta.global_position
	_radio_planeta = _planeta.get("radio") as float
	var inicio: Vector3 = _punto_superficie(Vector3.UP)
	var desp: Vector3 = Vector3.RIGHT * desplazamiento_derecha + Vector3.FORWARD * desplazamiento_adelante
	var destino_esf: Vector3 = Geometria.desplazar_sobre_superficie(inicio, desp, _centro_planeta, _radio_planeta)
	var dir_nave: Vector3 = Geometria.vertical(destino_esf, _centro_planeta)
	var base_nave: Vector3 = _punto_superficie(dir_nave)
	global_transform = Transform3D(Geometria.crear_marco(dir_nave, inicio - base_nave), base_nave - dir_nave * hundimiento)
	var frente: Vector3 = direccion_rampa()
	for hijo: Node in _marcadores.get_children():
		var marcador: Marker3D = hijo as Marker3D
		if marcador != null:
			var dir_m: Vector3 = Geometria.vertical(marcador.global_position, _centro_planeta)
			marcador.global_transform = Transform3D(Geometria.crear_marco(dir_m, frente), _punto_superficie(dir_m))


func _proyectar_mejor_candidato(punto_original: Vector3, local: Vector3, candidatos: Array[Vector2]) -> Vector3:
	var origen := Vector2(local.x, local.z)
	var mejor: Vector2 = candidatos[0]
	var distancia_min: float = INF
	for c: Vector2 in candidatos:
		var dist_sq: float = origen.distance_squared_to(c)
		if dist_sq < distancia_min:
			distancia_min = dist_sq
			mejor = c
	var altura: float = maxf(0.0, punto_original.distance_to(_centro_planeta) - _radio_en(punto_original - _centro_planeta))
	var cand_global: Vector3 = to_global(Vector3(mejor.x, local.y, mejor.y))
	var dir_cand: Vector3 = Geometria.vertical(cand_global, _centro_planeta)
	return _punto_superficie(dir_cand, altura)


func _radio_en(direccion: Vector3) -> float:
	return _planeta.call("radio_en_direccion", direccion) as float if (_planeta != null and _planeta.has_method("radio_en_direccion")) else _radio_planeta


func _punto_superficie(direccion: Vector3, desplazamiento_normal: float = 0.0) -> Vector3:
	return _planeta.call("punto_superficie", direccion, desplazamiento_normal) as Vector3 if (_planeta != null and _planeta.has_method("punto_superficie")) else _centro_planeta + direccion.normalized() * (_radio_planeta + desplazamiento_normal)
