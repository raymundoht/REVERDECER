class_name Jugador
extends CharacterBody3D
## Mueve al personaje sobre el relieve del planeta con vertical hacia el centro.

const Geometria = preload("res://scripts/geometria_planetaria.gd")

@export var velocidad: float = 5.0
@export var aceleracion: float = 30.0
@export var velocidad_giro: float = 12.0
@export var gravedad: float = 9.8

var _planeta: Node3D = null
var _velocidad_tangencial := Vector3.ZERO
var _angulo_cuerpo: float = 0.0

@onready var _cuerpo: Node3D = $Cuerpo
@onready var _camara: Node3D = $PivoteCamara


func _ready() -> void:
	_buscar_planeta()
	if _planeta != null:
		establecer_en_vertical(Vector3.UP)


func _physics_process(delta: float) -> void:
	if _planeta == null:
		_buscar_planeta()
		return
	var centro: Vector3 = _planeta.global_position
	var arriba: Vector3 = Geometria.vertical(global_position, centro)
	up_direction = arriba
	var entrada := Input.get_vector(
		"mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras"
	)
	var derecha: Vector3 = _proyectar_tangente(_camara.global_basis.x, arriba)
	var atras: Vector3 = _proyectar_tangente(_camara.global_basis.z, arriba)
	var direccion: Vector3 = derecha * entrada.x + atras * entrada.y
	if not direccion.is_zero_approx():
		direccion = direccion.normalized()
	_velocidad_tangencial = _velocidad_tangencial.move_toward(
		direccion * velocidad, aceleracion * delta
	)
	_actualizar_giro_cuerpo(direccion, delta)
	velocity = _velocidad_tangencial
	move_and_slide()
	var nueva_vertical: Vector3 = Geometria.vertical(global_position, centro)
	global_position = _punto_superficie(nueva_vertical)
	global_basis = Geometria.transportar_marco(global_basis, arriba, nueva_vertical)
	_velocidad_tangencial = Geometria.transportar_vector(
		velocity - nueva_vertical * velocity.dot(nueva_vertical), arriba, nueva_vertical
	)
	velocity = _velocidad_tangencial


func establecer_en_vertical(vertical_local: Vector3) -> void:
	if _planeta == null:
		_buscar_planeta()
	if _planeta == null:
		return
	var arriba: Vector3 = vertical_local.normalized()
	var frente: Vector3 = -global_basis.z
	global_basis = Geometria.crear_marco(arriba, frente)
	global_position = _punto_superficie(arriba)
	_velocidad_tangencial = Vector3.ZERO
	velocity = Vector3.ZERO
	up_direction = arriba


func vertical_local() -> Vector3:
	return Geometria.vertical(global_position, _centro_planeta())


func _actualizar_giro_cuerpo(direccion: Vector3, delta: float) -> void:
	if not direccion.is_zero_approx():
		var direccion_local: Vector3 = global_basis.inverse() * direccion
		var objetivo: float = atan2(-direccion_local.x, -direccion_local.z)
		_angulo_cuerpo = lerp_angle(
			_angulo_cuerpo, objetivo, minf(velocidad_giro * delta, 1.0)
		)
	_cuerpo.basis = Basis(Quaternion(Vector3.UP, _angulo_cuerpo))


func _proyectar_tangente(vector: Vector3, arriba: Vector3) -> Vector3:
	var tangente: Vector3 = vector - arriba * vector.dot(arriba)
	return Vector3.ZERO if tangente.is_zero_approx() else tangente.normalized()


func _punto_superficie(vertical_local: Vector3) -> Vector3:
	if _planeta.has_method("punto_superficie"):
		return _planeta.call("punto_superficie", vertical_local) as Vector3
	return _planeta.global_position + vertical_local * (_planeta.get("radio") as float)


func _buscar_planeta() -> void:
	_planeta = get_tree().get_first_node_in_group("planeta") as Node3D


func _centro_planeta() -> Vector3:
	return _planeta.global_position if _planeta != null else Vector3.ZERO
