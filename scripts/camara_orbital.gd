class_name CamaraOrbital
extends Node3D
## Orbita respecto a la vertical local y acerca o aleja con suavidad exponencial.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const ZOOM_INICIO_SOLTAR_COLISION: float = 0.36
const ZOOM_FIN_COLISION: float = 0.45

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
	var medio_limitante: float = minf(medio_vertical, medio_horizontal)
	return (_planeta.get("radio") as float) / sin(medio_limitante) * margen_planeta


func _aplicar_orientacion() -> void:
	var giro := Basis(Quaternion(Vector3.UP, _giro_horizontal))
	var inclinacion := Basis(Quaternion(Vector3.RIGHT, deg_to_rad(inclinacion_grados)))
	basis = giro * inclinacion


func _actualizar_camara(delta: float, inmediato: bool) -> void:
	if not is_inside_tree() or _planeta == null:
		return
	var centro: Vector3 = _planeta.global_position
	var radio: float = _planeta.get("radio") as float
	var maxima: float = distancia_maxima()
	var distancia_deseada: float = distancia_minima * pow(maxima / distancia_minima, nivel_zoom)
	var inicio_enfoque: float = radio * 0.65
	var enfoque: float = smoothstep(inicio_enfoque, maxima, distancia_deseada)
	var objetivo: Vector3 = global_position.lerp(centro, enfoque)
	var direccion: Vector3 = global_basis.z.normalized()
	var distancia_libre: float = _distancia_sin_obstaculos(objetivo, direccion, distancia_deseada)
	var factor_objetivo: float = clampf(distancia_libre / maxf(distancia_deseada, 0.001), 0.0, 1.0)
	if inmediato or factor_objetivo < _factor_colision:
		_factor_colision = factor_objetivo
	elif delta > 0.0:
		var peso_rec: float = 1.0 - exp(-rapidez_recuperacion * delta)
		_factor_colision = lerpf(_factor_colision, factor_objetivo, peso_rec)
	var distancia: float = distancia_deseada * _factor_colision
	var posicion: Vector3 = objetivo + direccion * distancia
	if posicion.distance_to(centro) < radio + 0.25:
		posicion = Geometria.proyectar(posicion, centro, radio, 0.25)
	_camara.global_position = posicion
	if posicion.distance_squared_to(objetivo) > 0.0001:
		_camara.look_at(objetivo, _jugador.global_basis.y)
	else:
		_camara.global_basis = global_basis
	var mostrar_lejanos: bool = nivel_zoom >= 0.62
	_marcador.visible = mostrar_lejanos
	if _nave_base != null and _nave_base.has_method("actualizar_marcador_lejano"):
		_nave_base.call("actualizar_marcador_lejano", mostrar_lejanos)


func _distancia_sin_obstaculos(
	origen: Vector3,
	direccion: Vector3,
	distancia_deseada: float
) -> float:
	if nivel_zoom >= ZOOM_FIN_COLISION or _jugador == null:
		return distancia_deseada
	var mundo: World3D = get_world_3d()
	if mundo == null or mundo.direct_space_state == null:
		return distancia_deseada
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = _forma_camara
	consulta.transform = Transform3D(Basis.IDENTITY, origen)
	consulta.motion = direccion * distancia_deseada
	consulta.collision_mask = 1
	consulta.exclude = _rids_excluidos()
	var resultado: PackedFloat32Array = mundo.direct_space_state.cast_motion(consulta)
	if resultado.size() < 2 or resultado[0] >= 1.0:
		return distancia_deseada
	var segura: float = maxf(0.0, distancia_deseada * resultado[0] - 0.04)
	if nivel_zoom > ZOOM_INICIO_SOLTAR_COLISION:
		var mezcla: float = smoothstep(ZOOM_INICIO_SOLTAR_COLISION, ZOOM_FIN_COLISION, nivel_zoom)
		return lerpf(segura, distancia_deseada, mezcla)
	return segura


func _rids_excluidos() -> Array[RID]:
	var excluidos: Array[RID] = []
	if _jugador is CollisionObject3D:
		excluidos.append((_jugador as CollisionObject3D).get_rid())
	if _planeta != null:
		var cuerpo: CollisionObject3D = _planeta.get_node_or_null("Cuerpo") as CollisionObject3D
		if cuerpo != null:
			excluidos.append(cuerpo.get_rid())
	return excluidos


func _buscar_referencias() -> void:
	if _planeta == null:
		_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	if _nave_base == null:
		_nave_base = get_tree().get_first_node_in_group("nave_base") as Node3D
