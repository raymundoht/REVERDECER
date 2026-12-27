class_name CamaraOrbital
extends Node3D
## Gira la cámara alrededor del personaje con el ratón.
## Esc libera el ratón; un clic dentro de la ventana lo vuelve a capturar.

## Grados de giro por píxel que se mueve el ratón.
@export var sensibilidad: float = 0.15
@export_range(-89.0, 0.0) var inclinacion_minima: float = -65.0
@export_range(0.0, 89.0) var inclinacion_maxima: float = 10.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(evento: InputEvent) -> void:
	var capturado := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if evento is InputEventMouseMotion and capturado:
		girar((evento as InputEventMouseMotion).screen_relative)
	elif evento is InputEventMouseButton and evento.is_pressed() and not capturado:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento.is_action_pressed("liberar_raton"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func girar(desplazamiento: Vector2) -> void:
	rotation_degrees.y = wrapf(rotation_degrees.y - desplazamiento.x * sensibilidad, -180.0, 180.0)
	rotation_degrees.x = clampf(
		rotation_degrees.x - desplazamiento.y * sensibilidad, inclinacion_minima, inclinacion_maxima
	)
