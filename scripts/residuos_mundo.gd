class_name ResiduosMundo
extends Node3D
## Administra los residuos del planeta: almacen, MultiMesh por sector y vista lejana.

const Almacen = preload("res://scripts/almacen_residuos.gd")
const ConstructorMallas = preload("res://scripts/constructor_mallas_residuos.gd")
const GestorEscena = preload("res://escenas/gestor_residuos_sueltos.tscn")

const SectorVisual = preload("res://scripts/sector_residuos_visual.gd")
const PuntosLejanos = preload("res://scripts/puntos_residuos_lejanos.gd")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")
const DATOS_RESIDUOS: Array[Resource] = [
	preload("res://recursos/residuos/lata_roja_aplastada.tres"),
	preload("res://recursos/residuos/lata_azul_aplastada.tres"),
	preload("res://recursos/residuos/conserva_abierta.tres"),
	preload("res://recursos/residuos/botella_vidrio.tres"),
	preload("res://recursos/residuos/frasco_vidrio.tres"),
	preload("res://recursos/residuos/fragmentos_vidrio.tres"),
	preload("res://recursos/residuos/botella_pet_aplastada.tres"),
	preload("res://recursos/residuos/bidon_con_asa.tres"),
	preload("res://recursos/residuos/vaso_aplastado.tres"),
]
const HISTERESIS_SECTOR: float = 12.0
const UMBRAL_MOVIMIENTO: float = 4.0

@export_range(3, 50000, 3) var cantidad_residuos: int = 6000
@export var semilla: int = 1303
@export_range(120.0, 150.0, 1.0) var radio_detalle: float = 135.0
@export_range(20.0, 160.0, 1.0) var tamano_sector: float = 80.0

var tiempo_generacion_ms: int = 0
var _almacen: Almacen = Almacen.new()
var _mallas_tipos: Array[ArrayMesh] = []
var _sectores_activos: Dictionary = {}
var _pool_sectores: Array[SectorVisual] = []
var _ultima_posicion_vista := Vector3(INF, INF, INF)
var _planeta: Node3D = null
var _centro := Vector3.ZERO
var _radio_planeta: float = 358.0

@onready var _contenedor_sectores: Node3D = $SectoresDetalle
@onready var _puntos_lejanos: PuntosLejanos = $PuntosLejanos as PuntosLejanos


func _ready() -> void:
	add_to_group("residuos_mundo")
	var inicio_ms: int = Time.get_ticks_msec()
	_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	if _planeta != null:
		_centro = _planeta.global_position
		_radio_planeta = _planeta.get("radio") as float
	var nave: Node3D = get_tree().get_first_node_in_group("nave_base") as Node3D
	_mallas_tipos = ConstructorMallas.construir_mallas_tipos(DATOS_RESIDUOS)
	_almacen.configurar(
		DATOS_RESIDUOS, _centro, _radio_planeta,
		cantidad_residuos, semilla, tamano_sector, nave, _planeta
	)
	var radio_max: float = _planeta.call("radio_maximo") as float if (_planeta != null and _planeta.has_method("radio_maximo")) else _radio_planeta
	_puntos_lejanos.construir(_almacen.registros, _centro, radio_max, radio_detalle, _planeta)
	var gestor: Node3D = GestorEscena.instantiate() as Node3D
	add_child(gestor)
	_actualizar_vista(true)
	tiempo_generacion_ms = Time.get_ticks_msec() - inicio_ms


func _process(_delta: float) -> void:
	_actualizar_vista(false)


func obtener_registros() -> Array[TipoRegistro]:
	return _almacen.registros


func datos_tipo(tipo: int) -> Resource:
	return DATOS_RESIDUOS[tipo]


func todos_en_radio(posicion: Vector3, radio: float) -> Array[TipoRegistro]:
	return _almacen.todos_en_radio(posicion, radio)


func mas_cercano(posicion: Vector3, radio: float) -> TipoRegistro:
	return _almacen.mas_cercano(posicion, radio)


func retirar(id: int) -> bool:
	if not _almacen.retirar(id):
		return false
	var registro: TipoRegistro = _almacen.registros[id]
	_puntos_lejanos.ocultar_registro(registro)
	_refrescar_sector_tipo(registro.sector, registro.tipo)
	return true


func devolver_al_suelo(id: int, posicion: Vector3, orientacion: Basis) -> bool:
	if id < 0 or id >= _almacen.registros.size():
		return false
	var sector_anterior: Vector3i = _almacen.registros[id].sector
	if not _almacen.devolver_al_suelo(id, posicion, orientacion):
		return false
	var registro: TipoRegistro = _almacen.registros[id]
	_puntos_lejanos.mostrar_registro(registro)
	_refrescar_sector_tipo(sector_anterior, registro.tipo)
	if registro.sector != sector_anterior:
		_refrescar_sector_tipo(registro.sector, registro.tipo)
	return true


func draw_calls_detalle() -> int:
	var total: int = 0
	for sector: SectorVisual in _sectores_activos.values():
		total += sector.contar_draw_calls()
	return total


func draw_calls_lejanos() -> int:
	return _puntos_lejanos.draw_calls()


func sectores_activos_cantidad() -> int:
	return _sectores_activos.size()


func _actualizar_vista(forzar: bool) -> void:
	var posicion_vista: Vector3 = _posicion_observador()
	var radio_local: float = _radio_en_punto(posicion_vista)
	var altura_camara: float = posicion_vista.distance_to(_centro) - radio_local
	_puntos_lejanos.actualizar_visibilidad(altura_camara)
	if not forzar and posicion_vista.distance_squared_to(_ultima_posicion_vista) < UMBRAL_MOVIMIENTO * UMBRAL_MOVIMIENTO:
		return
	_ultima_posicion_vista = posicion_vista
	var radio_desactivar: float = radio_detalle + HISTERESIS_SECTOR
	var a_quitar: Array[Vector3i] = []
	for clave: Vector3i in _sectores_activos.keys():
		if _distancia_cuadrada_sector(clave, posicion_vista) > radio_desactivar * radio_desactivar:
			a_quitar.append(clave)
	for clave: Vector3i in a_quitar:
		var sector: SectorVisual = _sectores_activos[clave] as SectorVisual
		sector.desactivar()
		_sectores_activos.erase(clave)
		_pool_sectores.append(sector)
	var radio_sq: float = radio_detalle * radio_detalle
	for clave: Vector3i in _almacen.claves_en_radio(posicion_vista, radio_detalle):
		if _sectores_activos.has(clave):
			continue
		if _distancia_cuadrada_sector(clave, posicion_vista) <= radio_sq:
			var sector: SectorVisual = _obtener_sector_visual()
			sector.activar(clave, _almacen.registros_sector(clave), _aabb_sector(clave))
			_sectores_activos[clave] = sector


func _refrescar_sector_tipo(clave: Vector3i, tipo: int) -> void:
	if _sectores_activos.has(clave):
		var sector: SectorVisual = _sectores_activos[clave] as SectorVisual
		sector.actualizar_tipo(tipo, _almacen.registros_sector(clave))
		return
	var posicion_vista: Vector3 = _posicion_observador()
	if _distancia_cuadrada_sector(clave, posicion_vista) <= radio_detalle * radio_detalle:
		var registros: Array[TipoRegistro] = _almacen.registros_sector(clave)
		if not registros.is_empty():
			var sector: SectorVisual = _obtener_sector_visual()
			sector.activar(clave, registros, _aabb_sector(clave))
			_sectores_activos[clave] = sector


func _aabb_sector(clave: Vector3i) -> AABB:
	var minimo: Vector3 = _centro + Vector3(clave) * tamano_sector - Vector3.ONE
	return AABB(minimo, Vector3.ONE * (tamano_sector + 2.0))


func _obtener_sector_visual() -> SectorVisual:
	if not _pool_sectores.is_empty():
		return _pool_sectores.pop_back() as SectorVisual
	var sector := SectorVisual.new()
	sector.configurar(_mallas_tipos, radio_detalle)
	_contenedor_sectores.add_child(sector)
	return sector


func _distancia_cuadrada_sector(clave: Vector3i, punto: Vector3) -> float:
	var minimo: Vector3 = _centro + Vector3(clave) * tamano_sector
	var maximo: Vector3 = minimo + Vector3.ONE * tamano_sector
	var cercano: Vector3 = punto.clamp(minimo, maximo)
	return punto.distance_squared_to(cercano)


func _radio_en_punto(punto: Vector3) -> float:
	if _planeta != null and _planeta.has_method("radio_en_direccion"):
		return _planeta.call("radio_en_direccion", punto - _centro) as float
	return _radio_planeta


func _posicion_observador() -> Vector3:
	var camara: Camera3D = get_viewport().get_camera_3d()
	if camara != null:
		return camara.global_position
	if _planeta != null and _planeta.has_method("punto_superficie"):
		return _planeta.call("punto_superficie", Vector3.UP) as Vector3
	return _centro + Vector3.UP * _radio_planeta
