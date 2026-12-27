class_name CamaraOrbital
extends Node3D
## Orbita respecto a la vertical local y acerca o aleja con suavidad exponencial.

const Geometria = preload("res://scripts/geometria_planetaria.gd")

@export var sensibilidad: float = 0.15
@export_range(-89.0, 0.0) var inclinacion_minima: float = -65.0
@export_range(0.0, 89.0) var inclinacion_maxima: float = 10.0
@export var distancia_minima: float = 3.0
@export var margen_planeta: float = 1.08
@export var rapidez_zoom: float = 8.0

var nivel_zoom: float = 0.08
var nivel_zoom_objetivo: float = 0.08
var inclinacion_grados: float = -20.0
var _giro_horizontal: float = 0.0
var _planeta: Node3D = null

@onready var _jugador: Node3D = get_parent() as Node3D
@onready var _camara: Camera3D = $Camara
@onready var _marcador: GeometryInstance3D = _jugador.get_node("MarcadorJugador") as GeometryInstance3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_camara.top_level = true
	_buscar_planeta()
	_aplicar_orientacion()
	_actualizar_camara()


func _process(delta: float) -> void:
	if _planeta == null:
		_buscar_planeta()
	var peso: float = 1.0 - exp(-rapidez_zoom * delta)
	nivel_zoom = lerpf(nivel_zoom, nivel_zoom_objetivo, peso)
	_actualizar_camara()


func _unhandled_input(evento: InputEvent) -> void:
	var capturado := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if evento is InputEventMouseMotion and capturado:
		girar((evento as InputEventMouseMotion).screen_relative)
	elif evento is InputEventMouseButton and evento.is_pressed():
		var boton := evento as InputEventMouseButton
		if boton.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			aplicar_zoom(0.04)
		elif boton.button_index == MOUSE_BUTTON_WHEEL_UP:
			aplicar_zoom(-0.04)
		elif not capturado:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento is InputEventPanGesture:
		aplicar_zoom((evento as InputEventPanGesture).delta.y * 0.008)
	elif evento.is_action_pressed("liberar_raton"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func girar(desplazamiento: Vector2) -> void:
	_giro_horizontal = wrapf(
		_giro_horizontal - deg_to_rad(desplazamiento.x * sensibilidad), -PI, PI
	)
	inclinacion_grados = clampf(
		inclinacion_grados - desplazamiento.y * sensibilidad,
		inclinacion_minima,
		inclinacion_maxima
	)
	_aplicar_orientacion()
	_actualizar_camara()


func aplicar_zoom(cambio: float) -> void:
	nivel_zoom_objetivo = clampf(nivel_zoom_objetivo + cambio, 0.0, 1.0)


func establecer_zoom_inmediato(valor: float) -> void:
	nivel_zoom = clampf(valor, 0.0, 1.0)
	nivel_zoom_objetivo = nivel_zoom
	_actualizar_camara()


func distancia_maxima() -> float:
	if _planeta == null:
		return distancia_minima
	var tamano: Vector2 = get_viewport().get_visible_rect().size
	var aspecto: float = tamano.x / maxf(tamano.y, 1.0)
	var medio_vertical: float = deg_to_rad(_camara.fov * 0.5)
	var medio_horizontal: float = atan(tan(medio_vertical) * aspecto)
	var medio_limitante: float = minf(medio_vertical, medio_horizontal)
	return (_planeta.get("radio") as float) / sin(medio_limitante) * margen_planeta


func _aplicar_orientacion() -> void:
	var giro := Basis(Quaternion(Vector3.UP, _giro_horizontal))
	var inclinacion := Basis(Quaternion(Vector3.RIGHT, deg_to_rad(inclinacion_grados)))
	basis = giro * inclinacion


func _actualizar_camara() -> void:
	if not is_inside_tree() or _planeta == null:
		return
	var centro: Vector3 = _planeta.global_position
	var radio: float = _planeta.get("radio") as float
	var maxima: float = distancia_maxima()
	var distancia: float = distancia_minima * pow(maxima / distancia_minima, nivel_zoom)
	var inicio_enfoque: float = radio * 0.65
	var enfoque: float = smoothstep(inicio_enfoque, maxima, distancia)
	var objetivo: Vector3 = global_position.lerp(centro, enfoque)
	var posicion: Vector3 = objetivo + global_basis.z.normalized() * distancia
	if posicion.distance_to(centro) < radio + 0.25:
		posicion = Geometria.proyectar(posicion, centro, radio, 0.25)
	_camara.global_position = posicion
	_camara.look_at(objetivo, _jugador.global_basis.y)
	_marcador.visible = nivel_zoom >= 0.62


func _buscar_planeta() -> void:
	_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
