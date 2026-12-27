class_name MovimientoResiduo
extends Node3D
## Simula caida, rebotes y rodadura de un unico residuo temporal.

signal detenido(id: int, posicion: Vector3, orientacion: Basis)

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const TipoConfiguracion = preload("res://scripts/datos_movimiento_residuo.gd")

@export var configuracion: TipoConfiguracion
@export var id: int = -1
@export var altura_apoyo: float = 0.0
@export var facilidad_rodar: float = 0.2
@export var rebote: float = 0.2
@export var radio_rodadura: float = 0.05

var posicion := Vector3.ZERO
var orientacion := Basis.IDENTITY
var velocidad := Vector3.ZERO
var activo: bool = true
var tiempo: float = 0.0
var rebotes: int = 0
var _en_aire: bool = true
var _planeta: Node3D
var _nave: Node3D
var _centro := Vector3.ZERO
var _apoyo := Vector3.ZERO
var _postura_reposo := Basis.IDENTITY


func _ready() -> void:
	_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	_nave = get_tree().get_first_node_in_group("nave_base") as Node3D
	if _planeta != null:
		_centro = _planeta.global_position


func iniciar(posicion_inicial: Vector3, orientacion_inicial: Basis, postura: Basis, impulso: Vector3) -> void:
	_centro = _planeta.global_position
	_postura_reposo = postura
	posicion = _buscar_posicion_permitida(posicion_inicial)
	orientacion = orientacion_inicial.orthonormalized()
	_apoyo = _apoyo_desde(posicion)
	var normal: Vector3 = _normal(_apoyo)
	var suelo: Vector3 = _punto_suelo(_apoyo)
	_en_aire = (posicion - suelo).dot(normal) > configuracion.margen_colision
	if not _en_aire:
		posicion = suelo
	var frente: Vector3 = impulso - normal * impulso.dot(normal)
	velocidad = frente.normalized() * configuracion.impulso_inicial if not frente.is_zero_approx() else Vector3.ZERO
	_aplicar_transformacion()


func _physics_process(delta: float) -> void:
	if not activo or _planeta == null:
		return
	tiempo += delta
	if _en_aire: _mover_en_aire(delta)
	else: _rodar(delta)
	if activo and tiempo >= configuracion.tiempo_maximo:
		_detener()


func _mover_en_aire(delta: float) -> void:
	var radial: Vector3 = (posicion - _centro).normalized()
	velocidad += -radial * configuracion.gravedad * delta
	var candidata: Vector3 = posicion + velocidad * delta
	if _en_zona_excluida(candidata) or _hay_obstaculo(posicion, candidata):
		_detener()
		return
	var apoyo: Vector3 = _apoyo_desde(candidata)
	var normal: Vector3 = _normal(apoyo)
	var suelo: Vector3 = _punto_suelo(apoyo)
	if (candidata - suelo).dot(normal) > 0.0:
		posicion = candidata
		_aplicar_transformacion()
		return
	var normal_velocidad: float = velocidad.dot(normal)
	var tangente: Vector3 = velocidad - normal * normal_velocidad
	tangente *= lerpf(configuracion.retencion_tangencial_minima, 1.0, facilidad_rodar)
	tangente = _limitar_velocidad(tangente)
	_apoyo = apoyo
	posicion = suelo
	if normal_velocidad < -configuracion.velocidad_minima_rebote and rebotes < configuracion.rebotes_maximos and rebote > 0.0:
		velocidad = tangente + normal * (-normal_velocidad * rebote * configuracion.amortiguacion_rebote)
		posicion += normal * configuracion.margen_colision
		rebotes += 1
	else:
		velocidad = tangente
		_en_aire = false
	_aplicar_transformacion()


func _rodar(delta: float) -> void:
	var normal: Vector3 = _normal(_apoyo)
	var radial: Vector3 = (_apoyo - _centro).normalized()
	var gravedad: Vector3 = -radial * configuracion.gravedad
	var aceleracion: Vector3 = (gravedad - normal * gravedad.dot(normal)) * facilidad_rodar
	var progreso: float = _progreso_frenado()
	velocidad += aceleracion * (1.0 - progreso) * delta
	var friccion: float = configuracion.friccion_minima + configuracion.friccion_por_forma * (1.0 - facilidad_rodar)
	friccion = lerpf(friccion, configuracion.friccion_final, progreso)
	velocidad *= exp(-friccion * delta)
	velocidad -= normal * velocidad.dot(normal)
	velocidad = _limitar_velocidad(velocidad)
	if tiempo >= configuracion.tiempo_minimo and velocidad.length() < configuracion.velocidad_reposo:
		_detener()
		return
	var nuevo_apoyo: Vector3 = _superficie(_apoyo + velocidad * delta)
	var candidata: Vector3 = _punto_suelo(nuevo_apoyo)
	if _en_zona_excluida(candidata) or _hay_obstaculo(posicion, candidata):
		_detener()
		return
	_girar_hasta(nuevo_apoyo, normal)
	_apoyo = nuevo_apoyo
	posicion = candidata
	_aplicar_transformacion()


func _progreso_frenado() -> float:
	var duracion: float = maxf(configuracion.tiempo_maximo - configuracion.inicio_frenado, 0.01)
	var valor: float = clampf((tiempo - configuracion.inicio_frenado) / duracion, 0.0, 1.0)
	return valor * valor * (3.0 - 2.0 * valor)


func _girar_hasta(destino_apoyo: Vector3, normal_anterior: Vector3) -> void:
	var distancia: float = _apoyo.distance_to(destino_apoyo)
	var normal_nueva: Vector3 = _normal(destino_apoyo)
	orientacion = Geometria.transportar_marco(orientacion, normal_anterior, normal_nueva)
	if distancia <= 0.000001 or velocidad.is_zero_approx():
		return
	var eje: Vector3 = normal_nueva.cross((destino_apoyo - _apoyo).normalized())
	if not eje.is_zero_approx():
		orientacion = (Basis(Quaternion(eje.normalized(), distancia / maxf(radio_rodadura, 0.001))) * orientacion).orthonormalized()


func pose_asentada() -> Array:
	var apoyo: Vector3 = _apoyo if not _en_aire else _apoyo_desde(posicion)
	var marco: Basis = (orientacion * _postura_reposo.inverse()).orthonormalized()
	var reposo: Basis = Geometria.crear_marco(_normal(apoyo), -marco.z) * _postura_reposo
	return [_punto_suelo(apoyo), reposo.orthonormalized()]


func _detener() -> void:
	if not activo:
		return
	activo = false
	velocidad = Vector3.ZERO
	var pose: Array = pose_asentada()
	posicion = pose[0] as Vector3
	orientacion = pose[1] as Basis
	_aplicar_transformacion()
	detenido.emit(id, posicion, orientacion)


func _buscar_posicion_permitida(origen: Vector3) -> Vector3:
	if not _en_zona_excluida(origen):
		return origen
	var normal: Vector3 = _normal(origen)
	var marco: Basis = Geometria.crear_marco(normal, Vector3.FORWARD)
	var distancia: float = configuracion.paso_busqueda_segura
	while distancia <= configuracion.radio_busqueda_segura:
		for indice: int in configuracion.direcciones_busqueda:
			var angulo: float = TAU * float(indice) / float(configuracion.direcciones_busqueda)
			var desplazamiento: Vector3 = (marco.x * cos(angulo) - marco.z * sin(angulo)) * distancia
			var candidata: Vector3 = _punto_suelo(origen + desplazamiento)
			if not _en_zona_excluida(candidata):
				return candidata
		distancia += configuracion.paso_busqueda_segura
	return origen


func _apoyo_desde(punto: Vector3) -> Vector3: return _superficie(punto - _normal(punto) * altura_apoyo)
func _superficie(punto: Vector3) -> Vector3: return _planeta.call("punto_superficie", punto - _centro) as Vector3
func _punto_suelo(punto: Vector3) -> Vector3: return _planeta.call("punto_superficie", punto - _centro, altura_apoyo) as Vector3
func _normal(punto: Vector3) -> Vector3: return _planeta.call("normal_en_direccion", punto - _centro) as Vector3
func _limitar_velocidad(valor: Vector3) -> Vector3: return valor.limit_length(configuracion.velocidad_maxima_rodar) if configuracion.velocidad_maxima_rodar > 0.0 else valor
func _aplicar_transformacion() -> void: global_transform = Transform3D(orientacion, posicion)


func _en_zona_excluida(punto: Vector3) -> bool:
	return (_planeta.call("esta_en_zona_sin_residuos", punto, configuracion.margen_zona) as bool) or (_nave != null and (_nave.call("esta_en_huella", punto, configuracion.margen_zona) as bool))


func _hay_obstaculo(desde: Vector3, hasta: Vector3) -> bool:
	if desde.distance_squared_to(hasta) < 0.000001 or not is_inside_tree():
		return false
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, 1)
	var cuerpo_planeta: CollisionObject3D = _planeta.get_node_or_null("Cuerpo") as CollisionObject3D
	if cuerpo_planeta != null:
		consulta.exclude = [cuerpo_planeta.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()
