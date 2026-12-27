class_name CamaraOrbital
extends Node3D
## Orbita respecto a la vertical local, evita obstaculos y terreno, y hace zoom suave.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const ColisionCam = preload("res://scripts/colision_camara.gd")

@export var sensibilidad: float = 0.15
@export_range(-89.0, 0.0) var inclinacion_minima: float = -65.0
@export_range(0.0, 89.0) var inclinacion_maxima: float = 10.0
@export var distancia_minima: float = 3.0
@export var margen_planeta: float = 1.08
@export var rapidez_zoom: float = 8.0
@export var radio_colision_camara: float = 0.22
@export var rapidez_recuperacion: float = 10.0

var nivel_zoom: float = 0.08
var nivel_zoom_objetivo: float = 0.08
var inclinacion_grados: float = -20.0
var _giro_horizontal: float = 0.0
var _factor_colision: float = 1.0
var _planeta: Node3D = null
var _nave_base: Node3D = null
var _forma_camara := SphereShape3D.new()

@onready var _jugador: Node3D = get_parent() as Node3D
@onready var _camara: Camera3D = $Camara
@onready var _marcador: GeometryInstance3D = _jugador.get_node("MarcadorJugador") as GeometryInstance3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_forma_camara.radius = radio_colision_camara
	_camara.top_level = true
	_buscar_referencias()
	_aplicar_orientacion()
	_actualizar_camara(0.0, true)


func _process(delta: float) -> void:
	if _planeta == null or _nave_base == null:
		_buscar_referencias()
	var peso: float = 1.0 - exp(-rapidez_zoom * delta)
	nivel_zoom = lerpf(nivel_zoom, nivel_zoom_objetivo, peso)
	_actualizar_camara(delta, false)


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
	_actualizar_camara(0.0, false)


func aplicar_zoom(cambio: float) -> void:
	nivel_zoom_objetivo = clampf(nivel_zoom_objetivo + cambio, 0.0, 1.0)


func establecer_zoom_inmediato(valor: float) -> void:
	nivel_zoom = clampf(valor, 0.0, 1.0)
	nivel_zoom_objetivo = nivel_zoom
	_actualizar_camara(0.0, true)


func distancia_maxima() -> float:
	if _planeta == null:
		return distancia_minima
	var tamano: Vector2 = get_viewport().get_visible_rect().size
	var aspecto: float = tamano.x / maxf(tamano.y, 1.0)
	var medio_vertical: float = deg_to_rad(_camara.fov * 0.5)
	var medio_horizontal: float = atan(tan(medio_vertical) * aspecto)
	return _radio_maximo_planeta() / sin(minf(medio_vertical, medio_horizontal)) * margen_planeta


func _aplicar_orientacion() -> void:
	var giro := Basis(Quaternion(Vector3.UP, _giro_horizontal))
	var inclinacion := Basis(Quaternion(Vector3.RIGHT, deg_to_rad(inclinacion_grados)))
	basis = giro * inclinacion


func _actualizar_camara(delta: float, inmediato: bool) -> void:
	if not is_inside_tree() or _planeta == null:
		return
	var centro: Vector3 = _planeta.global_position
	var radio_ref: float = _radio_maximo_planeta()
	if global_position.distance_to(centro) < radio_ref * 0.5:
		return
	var maxima: float = distancia_maxima()
	var distancia_deseada: float = distancia_minima * pow(maxima / distancia_minima, nivel_zoom)
	var enfoque: float = smoothstep(radio_ref * 0.65, maxima, distancia_deseada)
	var objetivo: Vector3 = global_position.lerp(centro, enfoque)
	var direccion: Vector3 = global_basis.z.normalized()
	var libre: float = ColisionCam.distancia_libre(
		get_world_3d(), _planeta, _forma_camara, _rids_excluidos(),
		objetivo, direccion, distancia_deseada, nivel_zoom, enfoque
	)
	var factor_objetivo: float = clampf(libre / maxf(distancia_deseada, 0.001), 0.0, 1.0)
	if inmediato or factor_objetivo < _factor_colision:
		_factor_colision = factor_objetivo
	elif delta > 0.0:
		var peso_rec: float = 1.0 - exp(-rapidez_recuperacion * delta)
		_factor_colision = lerpf(_factor_colision, factor_objetivo, peso_rec)
	var posicion: Vector3 = objetivo + direccion * (distancia_deseada * _factor_colision)
	var radio_suelo: float = _radio_terreno(posicion - centro)
	if posicion.distance_to(centro) < radio_suelo + ColisionCam.MARGEN_TERRENO:
		posicion = Geometria.proyectar(posicion, centro, radio_suelo, ColisionCam.MARGEN_TERRENO)
	_camara.global_position = posicion
	var hacia: Vector3 = objetivo - posicion
	var arriba: Vector3 = _jugador.global_basis.y.normalized()
	if hacia.length_squared() > 0.0001 and absf(hacia.normalized().dot(arriba)) < 0.999:
		_camara.look_at(objetivo, arriba)
	else:
		_camara.global_basis = global_basis
	var mostrar_lejanos: bool = nivel_zoom >= 0.62
	_marcador.visible = mostrar_lejanos
	if _nave_base != null and _nave_base.has_method("actualizar_marcador_lejano"):
		_nave_base.call("actualizar_marcador_lejano", mostrar_lejanos)


func _radio_terreno(direccion: Vector3) -> float:
	if _planeta.has_method("radio_en_direccion"):
		return _planeta.call("radio_en_direccion", direccion) as float
	return _planeta.get("radio") as float


func _radio_maximo_planeta() -> float:
	if _planeta.has_method("radio_maximo"):
		return _planeta.call("radio_maximo") as float
	return _planeta.get("radio") as float


func _rids_excluidos() -> Array[RID]:
	var excluidos: Array[RID] = []
	if _jugador is CollisionObject3D:
		excluidos.append((_jugador as CollisionObject3D).get_rid())
	var cuerpo: CollisionObject3D = _planeta.get_node_or_null("Cuerpo") as CollisionObject3D
	if cuerpo != null:
		excluidos.append(cuerpo.get_rid())
	return excluidos


func _buscar_referencias() -> void:
	if _planeta == null:
		_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	if _nave_base == null:
		_nave_base = get_tree().get_first_node_in_group("nave_base") as Node3D
