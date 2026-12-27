class_name EntornoPlanetario
extends Node3D
## Mantiene el dia, las sombras, el horizonte y el cielo planetario respecto al jugador.

const MAX_PLANETAS: int = 6
const RECURSO_CIELO_POR_DEFECTO: DatosCielo = preload("res://recursos/cielo/cielo_inicial.tres")

@export var datos_cielo: DatosCielo = RECURSO_CIELO_POR_DEFECTO

@onready var _jugador: Node3D = $Jugador
@onready var _camara_orbital: Node3D = $Jugador/PivoteCamara
@onready var _camara: Camera3D = $Jugador/PivoteCamara/Camara
@onready var _planeta: Node3D = $Planeta
@onready var _sol: DirectionalLight3D = $Sol
@onready var _ambiente: WorldEnvironment = $Ambiente

var _material_cielo: ShaderMaterial = null


func _ready() -> void:
	_material_cielo = _ambiente.environment.sky.sky_material as ShaderMaterial
	if datos_cielo == null:
		datos_cielo = RECURSO_CIELO_POR_DEFECTO
	aplicar_datos_cielo()
	_actualizar_entorno()


func _process(_delta: float) -> void:
	_actualizar_entorno()


func calcular_mezcla_espacio(nivel_zoom: float) -> float:
	if datos_cielo == null:
		return smoothstep(0.45, 0.88, nivel_zoom)
	return smoothstep(datos_cielo.transicion_inicio, datos_cielo.transicion_fin, nivel_zoom)


func aplicar_datos_cielo() -> void:
	if _material_cielo == null or datos_cielo == null:
		return
	var cantidad: int = mini(datos_cielo.planeta_direcciones.size(), MAX_PLANETAS)
	var dirs: Array[Vector3] = []
	var tamanos: Array[float] = []
	var colores: Array[Color] = []
	var con_anillos: Array[int] = []
	var radios_int: Array[float] = []
	var radios_ext: Array[float] = []
	var colores_anillo: Array[Color] = []
	var inclinaciones: Array[float] = []
	var aperturas: Array[float] = []
	for i: int in range(MAX_PLANETAS):
		if i < cantidad:
			var dir: Vector3 = datos_cielo.planeta_direcciones[i]
			dirs.append(dir.normalized() if not dir.is_zero_approx() else Vector3.UP)
			tamanos.append(_float_en(datos_cielo.planeta_tamanos_grados, i, 0.0))
			colores.append(_color_en(datos_cielo.planeta_colores, i, Color.WHITE))
			var tiene_anillo: bool = i < datos_cielo.planeta_con_anillos.size() and datos_cielo.planeta_con_anillos[i]
			con_anillos.append(1 if tiene_anillo else 0)
			radios_int.append(_float_en(datos_cielo.planeta_anillo_radio_interior, i, 1.4))
			radios_ext.append(_float_en(datos_cielo.planeta_anillo_radio_exterior, i, 2.2))
			colores_anillo.append(_color_en(datos_cielo.planeta_colores_anillo, i, Color.WHITE))
			inclinaciones.append(_float_en(datos_cielo.planeta_inclinaciones_anillo, i, 0.45))
			aperturas.append(_float_en(datos_cielo.planeta_aperturas_anillo, i, 0.30))
		else:
			dirs.append(Vector3.UP)
			tamanos.append(0.0)
			colores.append(Color.WHITE)
			con_anillos.append(0)
			radios_int.append(0.0)
			radios_ext.append(0.0)
			colores_anillo.append(Color.WHITE)
			inclinaciones.append(0.0)
			aperturas.append(0.30)
	_material_cielo.set_shader_parameter("planeta_dir", dirs)
	_material_cielo.set_shader_parameter("planeta_tamano", tamanos)
	_material_cielo.set_shader_parameter("planeta_color", colores)
	_material_cielo.set_shader_parameter("planeta_con_anillo", con_anillos)
	_material_cielo.set_shader_parameter("planeta_anillo_ri", radios_int)
	_material_cielo.set_shader_parameter("planeta_anillo_re", radios_ext)
	_material_cielo.set_shader_parameter("planeta_color_anillo", colores_anillo)
	_material_cielo.set_shader_parameter("planeta_inclinacion_anillo", inclinaciones)
	_material_cielo.set_shader_parameter("planeta_apertura_anillo", aperturas)
	_material_cielo.set_shader_parameter("estrellas_densidad", datos_cielo.estrellas_densidad)
	_material_cielo.set_shader_parameter("estrellas_calido", datos_cielo.estrellas_color_calido)
	_material_cielo.set_shader_parameter("estrellas_blanco", datos_cielo.estrellas_color_blanco)
	_material_cielo.set_shader_parameter("estrellas_azul", datos_cielo.estrellas_color_azul)


func _actualizar_entorno() -> void:
	var arriba: Vector3 = _jugador.global_basis.y.normalized()
	var frente: Vector3 = -_jugador.global_basis.z.normalized()
	var nivel_zoom: float = _camara_orbital.get("nivel_zoom") as float
	_orientar_sol(arriba, frente, nivel_zoom)
	if _material_cielo != null:
		_material_cielo.set_shader_parameter("vertical_local", arriba)
		var hacia_sol: Vector3 = _sol.global_basis.z.normalized()
		_material_cielo.set_shader_parameter("direccion_sol", hacia_sol)
		_material_cielo.set_shader_parameter("mezcla_espacio", calcular_mezcla_espacio(nivel_zoom))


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


func _float_en(lista: Array[float], indice: int, defecto: float) -> float:
	return lista[indice] if indice < lista.size() else defecto


func _color_en(lista: Array[Color], indice: int, defecto: Color) -> Color:
	return lista[indice] if indice < lista.size() else defecto
