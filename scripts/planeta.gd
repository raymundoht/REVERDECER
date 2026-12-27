class_name Planeta
extends Node3D
## Planeta esferico con relieve determinista, malla por trozos y colision coherente.

const GeneradorPlaneta = preload("res://scripts/generador_malla_planeta.gd")
const TipoDatosRelieve = preload("res://scripts/datos_relieve.gd")
const TipoRelieve = preload("res://scripts/relieve_planeta.gd")
const TipoZonaLlana = preload("res://scripts/zona_llana.gd")
const RELIEVE_DEFECTO: TipoDatosRelieve = preload("res://recursos/planeta/relieve_inicial.tres")
const SEGMENTOS_POR_CARA: int = 140
const TROZOS_POR_LADO: int = 4

@export_range(10.0, 5000.0, 1.0, "or_greater") var radio: float = 358.0
@export var datos_relieve: TipoDatosRelieve = RELIEVE_DEFECTO

var tiempo_construccion_ms: int = 0
var _relieve: TipoRelieve = TipoRelieve.new()

@onready var _colision: CollisionShape3D = $Cuerpo/Colision
@onready var _trozos: Node3D = $Trozos
@onready var _material: Material = $ReferenciaMaterial.material_override


func _ready() -> void:
	add_to_group("planeta")
	$ReferenciaMaterial.visible = false
	reconstruir()


func reconstruir() -> void:
	var inicio_ms: int = Time.get_ticks_msec()
	var fuente: TipoDatosRelieve = datos_relieve if datos_relieve != null else RELIEVE_DEFECTO
	_relieve.configurar(radio, fuente, SEGMENTOS_POR_CARA)
	var forma := SphereShape3D.new()
	forma.radius = maxf(1.0, _relieve.radio_minimo() - 1.0)
	_colision.shape = forma
	GeneradorPlaneta.crear_trozos(_trozos, _relieve, TROZOS_POR_LADO, _material)
	tiempo_construccion_ms = Time.get_ticks_msec() - inicio_ms


func relieve() -> TipoRelieve: return _relieve
func muestrear_superficie(direccion: Vector3) -> Dictionary: return _relieve.muestrear(direccion)
func altura_en_direccion(direccion: Vector3) -> float: return _relieve.altura_en_direccion(direccion)
func altura_continua_en_direccion(direccion: Vector3) -> float: return _relieve.altura_continua(direccion)
func radio_en_direccion(direccion: Vector3) -> float: return _relieve.radio_en_direccion(direccion)
func normal_en_direccion(direccion: Vector3) -> Vector3: return _relieve.normal_en_direccion(direccion)
func punto_superficie(direccion: Vector3, desplazamiento_normal: float = 0.0) -> Vector3: return _relieve.punto_superficie(global_position, direccion, desplazamiento_normal)
func radio_minimo() -> float: return _relieve.radio_minimo()
func radio_maximo() -> float: return _relieve.radio_maximo()
func zonas_llanas() -> Array[TipoZonaLlana]: return _relieve.datos.zonas_llanas
func es_fondo_valle(direccion: Vector3) -> bool: return _relieve.es_fondo_valle(direccion)
func fondos_valles() -> Array[Dictionary]: return _relieve.fondos_valles()


func esta_en_zona_sin_residuos(posicion: Vector3, margen: float = 0.0) -> bool:
	return _relieve.esta_en_zona_sin_residuos(posicion - global_position, margen)


func expulsar_de_zonas_sin_residuos(posicion: Vector3, margen: float = 0.5) -> Vector3:
	return punto_superficie(_relieve.expulsar_de_zonas_sin_residuos(posicion - global_position, margen))


func error_visual_estimado() -> float:
	return GeneradorPlaneta.error_maximo_estimado(radio, SEGMENTOS_POR_CARA)


func triangulos_totales() -> int:
	return GeneradorPlaneta.triangulos_totales(SEGMENTOS_POR_CARA)
