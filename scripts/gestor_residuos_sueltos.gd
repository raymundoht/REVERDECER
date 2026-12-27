class_name GestorResiduosSueltos
extends Node3D
## Conserva y limita los residuos temporales entre el almacen y el suelo.

signal residuo_asentado(id: int)

const MovimientoEscena = preload("res://escenas/movimiento_residuo.tscn")
const TipoConfiguracion = preload("res://scripts/datos_movimiento_residuo.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoMovimiento = preload("res://scripts/movimiento_residuo.gd")
const CONFIGURACION: TipoConfiguracion = preload("res://recursos/residuos/movimiento_residuo.tres")

@export var configuracion: TipoConfiguracion = CONFIGURACION

var _planeta: Node3D
var _mundo: Node3D
var _movimientos: Dictionary = {}
var _orden_creacion: Array[int] = []


func _ready() -> void:
	add_to_group("gestor_residuos_sueltos")
	_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	_mundo = get_tree().get_first_node_in_group("residuos_mundo") as Node3D


func _exit_tree() -> void:
	_asentar_todos()


func soltar_en_movimiento(id: int, posicion: Vector3, orientacion: Basis, impulso: Vector3) -> bool:
	if _mundo == null or _planeta == null or id in _movimientos:
		return false
	while _orden_creacion.size() >= configuracion.maximo_en_movimiento:
		_asentar_id(_orden_creacion[0])
	var datos: TipoDatosResiduo = _mundo.call("datos_tipo", _obtener_tipo(id)) as TipoDatosResiduo
	if datos == null:
		return false
	var movimiento: TipoMovimiento = MovimientoEscena.instantiate() as TipoMovimiento
	movimiento.configuracion = configuracion
	movimiento.id = id
	movimiento.altura_apoyo = datos.altura_apoyo
	movimiento.facilidad_rodar = datos.facilidad_rodar
	movimiento.rebote = datos.rebote
	movimiento.radio_rodadura = datos.radio_rodadura
	var visual: Node3D = datos.escena.instantiate() as Node3D
	var postura: Basis = visual.basis
	visual.set("datos", datos)
	visual.transform = Transform3D.IDENTITY
	movimiento.add_child(visual)
	visual.remove_from_group("objetos_recogibles")
	movimiento.detenido.connect(_on_detenido)
	add_child(movimiento)
	movimiento.iniciar(posicion, orientacion, postura, impulso)
	_movimientos[id] = movimiento
	_orden_creacion.append(id)
	return true


func esta_en_movimiento(id: int) -> bool:
	return id in _movimientos


func contar_en_movimiento() -> int:
	return _orden_creacion.size()


func obtener_ids_en_movimiento() -> Array[int]:
	return _orden_creacion.duplicate()


func posicion_y_orientacion(id: int) -> Array:
	var movimiento: TipoMovimiento = _movimientos.get(id) as TipoMovimiento
	return [] if movimiento == null else [movimiento.posicion, movimiento.orientacion]


func recoger_cercano_en_movimiento(posicion: Vector3, alcance: float) -> int:
	var mejor_id: int = -1
	var mejor_distancia: float = alcance * alcance
	for id: int in _orden_creacion:
		var movimiento: TipoMovimiento = _movimientos[id] as TipoMovimiento
		var distancia: float = posicion.distance_squared_to(movimiento.posicion)
		if distancia <= mejor_distancia:
			mejor_distancia = distancia
			mejor_id = id
	return mejor_id


func recoger(id: int) -> bool:
	var movimiento: TipoMovimiento = _movimientos.get(id) as TipoMovimiento
	if movimiento == null:
		return false
	_guardar_pose_temporal(id, movimiento.posicion, movimiento.orientacion)
	_quitar(id)
	movimiento.visible = false
	movimiento.queue_free()
	return true


func asentar(id: int) -> bool:
	return _asentar_id(id)


func _asentar_id(id: int) -> bool:
	var movimiento: TipoMovimiento = _movimientos.get(id) as TipoMovimiento
	if movimiento == null:
		return false
	var pose: Array = movimiento.pose_asentada()
	var posicion: Vector3 = pose[0] as Vector3
	var orientacion: Basis = pose[1] as Basis
	_quitar(id)
	movimiento.visible = false
	movimiento.queue_free()
	if _mundo != null:
		_mundo.call("devolver_al_suelo", id, posicion, orientacion)
	residuo_asentado.emit(id)
	return true


func _quitar(id: int) -> void:
	_movimientos.erase(id)
	_orden_creacion.erase(id)


func _on_detenido(id: int, _posicion: Vector3, _orientacion: Basis) -> void:
	_asentar_id(id)


func _guardar_pose_temporal(id: int, posicion: Vector3, orientacion: Basis) -> void:
	var registros: Array = _mundo.call("obtener_registros") as Array
	if id < 0 or id >= registros.size():
		return
	(registros[id] as Object).set("posicion", posicion)
	(registros[id] as Object).set("orientacion", orientacion)


func _obtener_tipo(id: int) -> int:
	var registros: Array = _mundo.call("obtener_registros") as Array
	return (registros[id] as Object).get("tipo") as int if id >= 0 and id < registros.size() else 0


func _asentar_todos() -> void:
	for id: int in _orden_creacion.duplicate():
		_asentar_id(id)
