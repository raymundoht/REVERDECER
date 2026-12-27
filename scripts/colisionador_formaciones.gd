class_name ColisionadorFormaciones
extends Node3D
## Administra colisiones de capa 1 solo para formaciones cercanas al jugador.

const TipoRegistro = preload("res://scripts/registro_formacion.gd")
const TipoConsulta = preload("res://scripts/consulta_formaciones.gd")
const UMBRAL_MOVIMIENTO: float = 3.0
const HISTERESIS: float = 12.0

var _consulta: TipoConsulta
var _colisiones_catalogo: Array[Dictionary] = []
var _radio_activo: float = 58.0
var _ultima_pos := Vector3(INF, INF, INF)
var _activos: Dictionary = {}
var _pool_simples: Array[StaticBody3D] = []
var _pool_arcos: Array[StaticBody3D] = []
var _cache_formas: Dictionary = {}


func configurar(consulta: TipoConsulta, colisiones_catalogo: Array[Dictionary], radio_activo: float) -> void:
	_consulta = consulta
	_colisiones_catalogo = colisiones_catalogo
	_radio_activo = maxf(radio_activo, 20.0)
	_limpiar()


func actualizar(posicion: Vector3, forzar: bool = false) -> void:
	if _consulta == null:
		return
	if not forzar and posicion.distance_squared_to(_ultima_pos) < UMBRAL_MOVIMIENTO * UMBRAL_MOVIMIENTO:
		return
	_ultima_pos = posicion
	var cercanas: Array[TipoRegistro] = _consulta.cercanas_a(posicion, _radio_activo)
	var deseados: Dictionary = {}
	for reg: TipoRegistro in cercanas:
		deseados[reg.id] = reg
	var quitar: Array[int] = []
	for id: int in _activos.keys():
		if deseados.has(id):
			continue
		var entrada: Dictionary = _activos[id] as Dictionary
		var reg_ant: TipoRegistro = entrada["reg"] as TipoRegistro
		var lim: float = _radio_activo + reg_ant.radio_envolvente + HISTERESIS
		if reg_ant.posicion.distance_squared_to(posicion) > lim * lim:
			quitar.append(id)
	for id: int in quitar:
		_liberar_id(id)
	for id: int in deseados.keys():
		if not _activos.has(id):
			_activar(deseados[id] as TipoRegistro)


func cuerpos_activos() -> int:
	return _activos.size()


func _activar(reg: TipoRegistro) -> void:
	var spec: Dictionary = _colisiones_catalogo[reg.variante] as Dictionary
	var es_cajas: bool = (spec["tipo"] as String) == "cajas"
	var cuerpo: StaticBody3D = _obtener_cuerpo(es_cajas)
	cuerpo.global_transform = reg.transform_fisica()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	if es_cajas:
		var cajas: Array = spec["cajas"] as Array
		for k: int in cajas.size():
			var c_info: Dictionary = cajas[k] as Dictionary
			var col: CollisionShape3D = cuerpo.get_child(k) as CollisionShape3D
			var forma: BoxShape3D = col.shape as BoxShape3D
			forma.size = (c_info["tamano"] as Vector3) * reg.escala
			col.position = (c_info["centro"] as Vector3) * reg.escala
			col.disabled = false
	else:
		var col: CollisionShape3D = cuerpo.get_child(0) as CollisionShape3D
		col.shape = _forma_convexa(reg, spec["puntos"] as PackedVector3Array)
		col.position = Vector3.ZERO
		col.disabled = false
	_activos[reg.id] = {"cuerpo": cuerpo, "es_cajas": es_cajas, "reg": reg}


func _forma_convexa(reg: TipoRegistro, pts_base: PackedVector3Array) -> ConvexPolygonShape3D:
	if _cache_formas.has(reg.id):
		return _cache_formas[reg.id] as ConvexPolygonShape3D
	var escalados := PackedVector3Array()
	escalados.resize(pts_base.size())
	for i: int in pts_base.size():
		escalados[i] = pts_base[i] * reg.escala
	var forma := ConvexPolygonShape3D.new()
	forma.points = escalados
	_cache_formas[reg.id] = forma
	return forma


func _obtener_cuerpo(es_cajas: bool) -> StaticBody3D:
	if es_cajas and not _pool_arcos.is_empty():
		return _pool_arcos.pop_back() as StaticBody3D
	if not es_cajas and not _pool_simples.is_empty():
		return _pool_simples.pop_back() as StaticBody3D
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = 0
	cuerpo.collision_mask = 0
	var n_hijos: int = 3 if es_cajas else 1
	for k: int in n_hijos:
		var col := CollisionShape3D.new()
		col.disabled = true
		if es_cajas:
			col.shape = BoxShape3D.new()
		cuerpo.add_child(col)
	add_child(cuerpo)
	return cuerpo


func _liberar_id(id: int) -> void:
	var entrada: Dictionary = _activos[id] as Dictionary
	var cuerpo: StaticBody3D = entrada["cuerpo"] as StaticBody3D
	cuerpo.collision_layer = 0
	for hijo: Node in cuerpo.get_children():
		(hijo as CollisionShape3D).disabled = true
	if entrada["es_cajas"] as bool:
		_pool_arcos.append(cuerpo)
	else:
		_pool_simples.append(cuerpo)
	_activos.erase(id)


func _limpiar() -> void:
	_activos.clear()
	_pool_simples.clear()
	_pool_arcos.clear()
	_cache_formas.clear()
	_ultima_pos = Vector3(INF, INF, INF)
	for hijo: Node in get_children():
		hijo.queue_free()
