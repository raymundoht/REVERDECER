class_name Jugador
extends CharacterBody3D
## Mueve al personaje en la dirección hacia la que mira la cámara.

@export var velocidad: float = 5.0
@export var aceleracion: float = 30.0
## Rapidez con la que el cuerpo gira hacia donde camina.
@export var velocidad_giro: float = 12.0

var _gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _cuerpo: Node3D = $Cuerpo
@onready var _camara: Node3D = $PivoteCamara


func _physics_process(delta: float) -> void:
	var entrada := Input.get_vector(
		"mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras"
	)
	var direccion := Vector3(entrada.x, 0.0, entrada.y).rotated(Vector3.UP, _camara.rotation.y)

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(direccion * velocidad, aceleracion * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity.y -= _gravedad * delta

	if not direccion.is_zero_approx():
		var angulo := atan2(-direccion.x, -direccion.z)
		var peso := minf(velocidad_giro * delta, 1.0)
		_cuerpo.rotation.y = lerp_angle(_cuerpo.rotation.y, angulo, peso)

	move_and_slide()
