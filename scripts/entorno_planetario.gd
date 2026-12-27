class_name EntornoPlanetario
extends Node3D
## Mantiene el dia, las sombras y el horizonte respecto al jugador.

@onready var _jugador: Node3D = $Jugador
@onready var _camara_orbital: Node3D = $Jugador/PivoteCamara
@onready var _camara: Camera3D = $Jugador/PivoteCamara/Camara
@onready var _planeta: Node3D = $Planeta
@onready var _sol: DirectionalLight3D = $Sol
@onready var _ambiente: WorldEnvironment = $Ambiente

var _material_cielo: ShaderMaterial = null


func _ready() -> void:
	_material_cielo = _ambiente.environment.sky.sky_material as ShaderMaterial
	_actualizar_entorno()


func _process(_delta: float) -> void:
	_actualizar_entorno()


func _actualizar_entorno() -> void:
	var arriba: Vector3 = _jugador.global_basis.y.normalized()
	var frente: Vector3 = -_jugador.global_basis.z.normalized()
	var nivel_zoom: float = _camara_orbital.get("nivel_zoom") as float
	if _material_cielo != null:
		_material_cielo.set_shader_parameter("vertical_local", arriba)
		_material_cielo.set_shader_parameter(
			"mezcla_espacio", smoothstep(0.48, 0.92, nivel_zoom)
		)
	_orientar_sol(arriba, frente, nivel_zoom)


func _orientar_sol(arriba: Vector3, frente: Vector3, nivel_zoom: float) -> void:
	var direccion_cercana: Vector3 = (-arriba - frente * 0.35).normalized()
	var direccion_lejana: Vector3 = (
		_planeta.global_position - _camara.global_position
	).normalized()
	var mezcla: float = smoothstep(0.42, 0.9, nivel_zoom)
	var direccion_luz: Vector3 = direccion_cercana.lerp(
		direccion_lejana, mezcla
	).normalized()
	var eje_z: Vector3 = -direccion_luz
	var referencia: Vector3 = _jugador.global_basis.x
	if absf(referencia.dot(eje_z)) > 0.95:
		referencia = _jugador.global_basis.y
	var eje_x: Vector3 = (referencia - eje_z * referencia.dot(eje_z)).normalized()
	var eje_y: Vector3 = eje_z.cross(eje_x).normalized()
	_sol.global_basis = Basis(eje_x, eje_y, eje_z).orthonormalized()
	_sol.global_position = _jugador.global_position + arriba * 20.0
