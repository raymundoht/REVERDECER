class_name PuntosResiduosLejanos
extends Node3D
## Muestra los residuos restantes en vista lejana alineados sobre el relieve.

const ShaderPuntos = preload("res://shaders/puntos_residuos.gdshader")
const TipoRegistro = preload("res://scripts/registro_residuo.gd")
const COLORES_MATERIAL: Array[Color] = [
	Color(0.84, 0.30, 0.22, 1.0),
	Color(0.36, 0.76, 0.68, 1.0),
	Color(1.00, 0.75, 0.14, 1.0),
]
const ALTURA_PUNTO: float = 0.45
const ALTURA_ACTIVACION_CAMARA: float = 18.0

var _capas: Array[MultiMeshInstance3D] = []
var _visibles: Array[PackedByteArray] = []
var _centro := Vector3.ZERO
var _planeta: Node3D = null
var _transform_oculto := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)


func construir(
	registros: Array[TipoRegistro],
	centro: Vector3,
	radio_maximo: float,
	radio_detalle: float,
	planeta: Node3D = null
) -> void:
	_centro = centro
	_planeta = planeta
	_transform_oculto = Transform3D(
		Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), centro
	)
	_limpiar()
	var conteos: Array[int] = [0, 0, 0]
	for registro: TipoRegistro in registros:
		conteos[registro.material] = maxi(
			conteos[registro.material], registro.indice_material + 1
		)
	var malla_base := QuadMesh.new()
	malla_base.size = Vector2(1.0, 1.0)
	var extension: float = radio_maximo + 10.0
	var aabb_planeta := AABB(
		centro - Vector3.ONE * extension, Vector3.ONE * extension * 2.0
	)
	for material: int in 3:
		var material_shader := ShaderMaterial.new()
		material_shader.shader = ShaderPuntos
		material_shader.set_shader_parameter("color_punto", COLORES_MATERIAL[material])
		material_shader.set_shader_parameter(
			"distancia_inicio", maxf(60.0, radio_detalle - 25.0)
		)
		material_shader.set_shader_parameter("distancia_fin", radio_detalle + 5.0)
		var multimalla := MultiMesh.new()
		multimalla.transform_format = MultiMesh.TRANSFORM_3D
		multimalla.mesh = malla_base
		multimalla.instance_count = conteos[material]
		var instancia := MultiMeshInstance3D.new()
		instancia.name = "PuntosMaterial_%d" % material
		instancia.multimesh = multimalla
		instancia.custom_aabb = aabb_planeta
		instancia.material_override = material_shader
		instancia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instancia)
		_capas.append(instancia)
		var mascara := PackedByteArray()
		mascara.resize(conteos[material])
		_visibles.append(mascara)
	for registro: TipoRegistro in registros:
		var capa: MultiMesh = _capas[registro.material].multimesh
		if registro.en_suelo:
			capa.set_instance_transform(
				registro.indice_material, transform_de_posicion(registro.posicion)
			)
			_visibles[registro.material][registro.indice_material] = 1
		else:
			capa.set_instance_transform(registro.indice_material, _transform_oculto)
			_visibles[registro.material][registro.indice_material] = 0
	visible = false


func ocultar_registro(registro: TipoRegistro) -> void:
	if registro.material < 0 or registro.material >= _capas.size():
		return
	_capas[registro.material].multimesh.set_instance_transform(
		registro.indice_material, _transform_oculto
	)
	_visibles[registro.material][registro.indice_material] = 0


func mostrar_registro(registro: TipoRegistro) -> void:
	if registro.material < 0 or registro.material >= _capas.size():
		return
	_capas[registro.material].multimesh.set_instance_transform(
		registro.indice_material, transform_de_posicion(registro.posicion)
	)
	_visibles[registro.material][registro.indice_material] = 1


func esta_visible(material: int, indice_material: int) -> bool:
	if material < 0 or material >= _visibles.size():
		return false
	if indice_material < 0 or indice_material >= _visibles[material].size():
		return false
	return _visibles[material][indice_material] == 1


func actualizar_visibilidad(altura_camara: float) -> void:
	visible = altura_camara >= ALTURA_ACTIVACION_CAMARA


func draw_calls() -> int:
	if not visible:
		return 0
	var total: int = 0
	for instancia: MultiMeshInstance3D in _capas:
		if instancia.visible and instancia.multimesh.instance_count > 0:
			total += 1
	return total


func _limpiar() -> void:
	for instancia: MultiMeshInstance3D in _capas:
		instancia.queue_free()
	_capas.clear()
	_visibles.clear()


func transform_de_posicion(posicion: Vector3) -> Transform3D:
	var normal: Vector3 = _normal_suelo(posicion)
	var referencia: Vector3 = Vector3.UP if absf(normal.y) < 0.95 else Vector3.RIGHT
	var eje_x: Vector3 = referencia.cross(normal).normalized()
	var eje_y: Vector3 = normal.cross(eje_x).normalized()
	return Transform3D(Basis(eje_x, eje_y, normal), posicion + normal * ALTURA_PUNTO)


func _normal_suelo(posicion: Vector3) -> Vector3:
	if _planeta != null and _planeta.has_method("normal_en_direccion"):
		return _planeta.call("normal_en_direccion", posicion - _centro) as Vector3
	return (posicion - _centro).normalized()
