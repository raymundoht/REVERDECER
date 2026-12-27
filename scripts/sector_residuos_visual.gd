class_name SectorResiduosVisual
extends Node3D
## Dibuja los residuos de un sector usando un MultiMesh reutilizable por tipo.

const TipoRegistro = preload("res://scripts/registro_residuo.gd")

var clave := Vector3i.ZERO
var _instancias: Dictionary = {}
var _mallas_tipos: Array[ArrayMesh] = []
var _radio_detalle: float = 135.0
var _margen_desvanecido: float = 14.0
var _aabb_sector := AABB()


func configurar(
	mallas_tipos: Array[ArrayMesh],
	radio_detalle: float
) -> void:
	_mallas_tipos = mallas_tipos
	_radio_detalle = radio_detalle


func activar(
	nueva_clave: Vector3i,
	registros: Array[TipoRegistro],
	aabb_sector: AABB
) -> void:
	clave = nueva_clave
	_aabb_sector = aabb_sector
	visible = true
	for instancia: MultiMeshInstance3D in _instancias.values():
		instancia.custom_aabb = _aabb_sector
	var por_tipo: Dictionary = {}
	for registro: TipoRegistro in registros:
		if not registro.en_suelo:
			continue
		var lista: Array = por_tipo.get(registro.tipo, [])
		lista.append(registro)
		por_tipo[registro.tipo] = lista
	for tipo_existente: int in _instancias.keys():
		if not por_tipo.has(tipo_existente):
			_ocultar_tipo(tipo_existente)
	for tipo: int in por_tipo.keys():
		_aplicar_tipo(tipo, por_tipo[tipo] as Array)


func actualizar_tipo(tipo: int, registros: Array[TipoRegistro]) -> void:
	var filtrados: Array = []
	for registro: TipoRegistro in registros:
		if registro.en_suelo and registro.tipo == tipo:
			filtrados.append(registro)
	_aplicar_tipo(tipo, filtrados)


func desactivar() -> void:
	visible = false
	for tipo: int in _instancias.keys():
		_ocultar_tipo(tipo)


func contar_draw_calls() -> int:
	if not visible:
		return 0
	var total: int = 0
	for instancia: MultiMeshInstance3D in _instancias.values():
		if instancia.visible and instancia.multimesh.visible_instance_count > 0:
			total += instancia.multimesh.mesh.get_surface_count()
	return total


func _aplicar_tipo(tipo: int, lista: Array) -> void:
	var cantidad: int = lista.size()
	if cantidad == 0:
		_ocultar_tipo(tipo)
		return
	var instancia: MultiMeshInstance3D = _obtener_o_crear_instancia(tipo)
	var multimalla: MultiMesh = instancia.multimesh
	if multimalla.instance_count < cantidad:
		multimalla.instance_count = maxi(cantidad, multimalla.instance_count * 2)
	multimalla.visible_instance_count = cantidad
	for indice: int in cantidad:
		var registro: TipoRegistro = lista[indice] as TipoRegistro
		multimalla.set_instance_transform(
			indice, Transform3D(registro.orientacion, registro.posicion)
		)
	instancia.visible = true


func _ocultar_tipo(tipo: int) -> void:
	if not _instancias.has(tipo):
		return
	var instancia: MultiMeshInstance3D = _instancias[tipo] as MultiMeshInstance3D
	instancia.multimesh.visible_instance_count = 0
	instancia.visible = false


func _obtener_o_crear_instancia(tipo: int) -> MultiMeshInstance3D:
	if _instancias.has(tipo):
		return _instancias[tipo] as MultiMeshInstance3D
	var multimalla := MultiMesh.new()
	multimalla.transform_format = MultiMesh.TRANSFORM_3D
	multimalla.mesh = _mallas_tipos[tipo]
	var instancia := MultiMeshInstance3D.new()
	instancia.name = "Tipo_%d" % tipo
	instancia.multimesh = multimalla
	instancia.custom_aabb = _aabb_sector
	instancia.visibility_range_end = maxf(20.0, _radio_detalle - _margen_desvanecido)
	instancia.visibility_range_end_margin = _margen_desvanecido
	instancia.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(instancia)
	_instancias[tipo] = instancia
	return instancia
