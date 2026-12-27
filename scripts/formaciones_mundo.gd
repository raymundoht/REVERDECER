class_name FormacionesMundo
extends Node3D
## Genera y administra las formaciones rocosas del planeta por sectores y colision cercana.

const TipoDatos = preload("res://scripts/datos_formaciones.gd")
const TipoRegistro = preload("res://scripts/registro_formacion.gd")
const Mallas = preload("res://scripts/generador_mallas_formaciones.gd")
const Generador = preload("res://scripts/generador_formaciones.gd")
const Consulta = preload("res://scripts/consulta_formaciones.gd")
const Sectores = preload("res://scripts/constructor_sectores_formaciones.gd")
const Colisionador = preload("res://scripts/colisionador_formaciones.gd")
const DATOS_DEFECTO: TipoDatos = preload("res://recursos/planeta/formaciones_inicial.tres")
const UMBRAL_VISTA: float = 4.0

@export var datos: TipoDatos = DATOS_DEFECTO

var tiempo_generacion_ms: int = 0
var _planeta: Node3D = null
var _nave: Node3D = null
var _jugador: Node3D = null
var _centro := Vector3.ZERO
var _radio_planeta: float = 358.0
var _catalogo: Dictionary = {}
var _registros: Array[TipoRegistro] = []
var _consulta: Consulta = Consulta.new()
var _sectores_pequenos: Array[Dictionary] = []
var _sectores_grandes: Array[Dictionary] = []
var _ultima_vista := Vector3(INF, INF, INF)

@onready var _cont_pequenos: Node3D = $SectoresPequenos
@onready var _cont_grandes: Node3D = $SectoresGrandes
@onready var _colisionador: Colisionador = $Colisiones as Colisionador


func _ready() -> void:
	add_to_group("formaciones_mundo")
	reconstruir()


func reconstruir() -> void:
	var t0: int = Time.get_ticks_msec()
	_buscar_referencias()
	if _planeta == null:
		return
	var fuente: TipoDatos = datos if datos != null else DATOS_DEFECTO
	if _catalogo.is_empty():
		_catalogo = Mallas.construir_catalogo()
	var metricas: Array[Dictionary] = []
	for m: Dictionary in _catalogo["metricas"] as Array:
		metricas.append(m)
	_registros = Generador.generar(_planeta, _nave, fuente, metricas)
	_consulta.configurar(_registros, _centro, _radio_planeta, 48.0)
	var cols: Array[Dictionary] = []
	for c: Dictionary in _catalogo["colisiones"] as Array:
		cols.append(c)
	_colisionador.configurar(_consulta, cols, fuente.radio_colision_activa)
	_sectores_pequenos = Sectores.construir(_cont_pequenos, _registros, _catalogo, _centro, fuente.tamano_sector_pequeno, false, fuente.distancia_pequenas)
	_sectores_grandes = Sectores.construir(_cont_grandes, _registros, _catalogo, _centro, fuente.tamano_sector_grande, true, fuente.distancia_grandes)
	actualizar_ahora(_posicion_observador(), _posicion_jugador(), true)
	tiempo_generacion_ms = Time.get_ticks_msec() - t0


func _process(_delta: float) -> void:
	_actualizar_visibilidad(_posicion_observador(), false)


func _physics_process(_delta: float) -> void:
	_colisionador.actualizar(_posicion_jugador(), false)


func actualizar_ahora(pos_vista: Vector3, pos_jugador: Vector3, forzar: bool = true) -> void:
	_actualizar_visibilidad(pos_vista, forzar)
	_colisionador.actualizar(pos_jugador, forzar)


func obtener_registros() -> Array[TipoRegistro]:
	return _registros


func obtener_arcos() -> Array[TipoRegistro]:
	var res: Array[TipoRegistro] = []
	for r: TipoRegistro in _registros:
		if r.tipo == TipoRegistro.TIPO_ARCO:
			res.append(r)
	return res


func formacion_inicio() -> TipoRegistro:
	for r: TipoRegistro in _registros:
		if r.es_hero and r.tipo == TipoRegistro.TIPO_ARCO:
			return r
	return null


func esta_en_formacion(punto: Vector3, margen: float = 0.0) -> bool:
	return _consulta.esta_en_formacion(punto, margen)


func expulsar_de_formaciones(punto: Vector3, margen: float = 0.5) -> Vector3:
	return _consulta.expulsar(punto, margen)


func catalogo() -> Dictionary:
	return _catalogo


func triangulos_visibles() -> int:
	var total: int = 0
	for s: Dictionary in _sectores_pequenos:
		if (s["nodo"] as Node3D).visible:
			total += s["triangulos"] as int
	for s: Dictionary in _sectores_grandes:
		if (s["nodo"] as Node3D).visible:
			total += s["triangulos"] as int
	return total


func draw_calls_visibles() -> int:
	var total: int = 0
	for s: Dictionary in _sectores_pequenos:
		if (s["nodo"] as Node3D).visible:
			total += s["draw_calls"] as int
	for s: Dictionary in _sectores_grandes:
		if (s["nodo"] as Node3D).visible:
			total += s["draw_calls"] as int
	return total


func sectores_grandes_visibles() -> int:
	var n: int = 0
	for s: Dictionary in _sectores_grandes:
		if (s["nodo"] as Node3D).visible:
			n += 1
	return n


func sectores_pequenos_visibles() -> int:
	var n: int = 0
	for s: Dictionary in _sectores_pequenos:
		if (s["nodo"] as Node3D).visible:
			n += 1
	return n


func colisionadores_activos() -> int:
	return _colisionador.cuerpos_activos()


func _actualizar_visibilidad(pos_vista: Vector3, forzar: bool) -> void:
	if not forzar and pos_vista.distance_squared_to(_ultima_vista) < UMBRAL_VISTA * UMBRAL_VISTA:
		return
	_ultima_vista = pos_vista
	var fuente: TipoDatos = datos if datos != null else DATOS_DEFECTO
	var altura_cam: float = pos_vista.distance_to(_centro) - _radio_en_punto(pos_vista)
	var vista_lejana: bool = altura_cam > 110.0
	var dir_cam: Vector3 = (pos_vista - _centro).normalized() if not (pos_vista - _centro).is_zero_approx() else Vector3.UP
	for s: Dictionary in _sectores_pequenos:
		var lim: float = fuente.distancia_pequenas + (s["radio"] as float) + 16.0
		(s["nodo"] as Node3D).visible = not vista_lejana and pos_vista.distance_squared_to(s["centro"] as Vector3) <= lim * lim
	for s: Dictionary in _sectores_grandes:
		var nodo: Node3D = s["nodo"] as Node3D
		if vista_lejana:
			nodo.visible = (s["dir"] as Vector3).dot(dir_cam) > -0.22
		else:
			var lim_g: float = fuente.distancia_grandes + (s["radio"] as float)
			nodo.visible = pos_vista.distance_squared_to(s["centro"] as Vector3) <= lim_g * lim_g


func _buscar_referencias() -> void:
	_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	_nave = get_tree().get_first_node_in_group("nave_base") as Node3D
	if get_parent() != null:
		_jugador = get_parent().get_node_or_null("Jugador") as Node3D
	if _planeta != null:
		_centro = _planeta.global_position
		_radio_planeta = _planeta.get("radio") as float


func _radio_en_punto(punto: Vector3) -> float:
	if _planeta != null and _planeta.has_method("punto_superficie"):
		return (_planeta.call("punto_superficie", punto - _centro) as Vector3).distance_to(_centro)
	return _radio_planeta


func _posicion_observador() -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam != null:
		return cam.global_position
	return _posicion_jugador()


func _posicion_jugador() -> Vector3:
	if _jugador != null:
		return _jugador.global_position
	if _planeta != null and _planeta.has_method("punto_superficie"):
		return _planeta.call("punto_superficie", Vector3.UP) as Vector3
	return _centro + Vector3.UP * _radio_planeta
