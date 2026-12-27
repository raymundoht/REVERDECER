class_name ParcelaResiduos
extends Node3D
## Crea una parcela curva y una distribucion repetible de residuos.

const Geometria = preload("res://scripts/geometria_planetaria.gd")
const MallaParcela = preload("res://scripts/malla_parcela_planetaria.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoObjetoRecogible = preload("res://scripts/objeto_recogible.gd")
const DATOS_RESIDUOS: Array[Resource] = [
	preload("res://recursos/residuos/lata_roja_aplastada.tres"),
	preload("res://recursos/residuos/lata_azul_aplastada.tres"),
	preload("res://recursos/residuos/conserva_abierta.tres"),
	preload("res://recursos/residuos/botella_vidrio.tres"),
	preload("res://recursos/residuos/frasco_vidrio.tres"),
	preload("res://recursos/residuos/fragmentos_vidrio.tres"),
	preload("res://recursos/residuos/botella_pet_aplastada.tres"),
	preload("res://recursos/residuos/bidon_con_asa.tres"),
	preload("res://recursos/residuos/vaso_aplastado.tres"),
]

@export var semilla: int = 1303
@export_range(0.5, 2.0, 0.05) var separacion_minima: float = 0.65
@export var distancia_desde_inicio: float = 10.0

var _planeta: Node3D = null

@onready var _residuos: Node3D = $Residuos
@onready var _superficie: MeshInstance3D = $Superficie
@onready var _bordes: MeshInstance3D = $Bordes


func _ready() -> void:
	_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	if _planeta == null:
		push_error("La parcela necesita un planeta")
		return
	_colocar_frente_al_inicio()
	_crear_mallas()
	_generar_residuos()


func _colocar_frente_al_inicio() -> void:
	var centro: Vector3 = _planeta.global_position
	var radio: float = _planeta.get("radio") as float
	var inicio: Vector3 = centro + Vector3.UP * radio
	var posicion: Vector3 = Geometria.desplazar_sobre_superficie(
		inicio, Vector3.FORWARD * distancia_desde_inicio, centro, radio
	)
	var frente: Vector3 = Geometria.transportar_vector(
		Vector3.FORWARD, Vector3.UP, Geometria.vertical(posicion, centro)
	)
	Geometria.colocar_sobre_superficie(
		self, posicion, centro, radio, 0.0, frente
	)


func _crear_mallas() -> void:
	var centro: Vector3 = _planeta.global_position
	var radio: float = _planeta.get("radio") as float
	_superficie.mesh = MallaParcela.crear_superficie(
		self, centro, radio, _superficie.material_override
	)
	_bordes.mesh = MallaParcela.crear_bordes(
		self, centro, radio, _bordes.material_override
	)


func _generar_residuos() -> void:
	var generador := RandomNumberGenerator.new()
	generador.seed = semilla
	var posiciones: Array[Vector2] = []
	for recurso: Resource in DATOS_RESIDUOS:
		var datos: TipoDatosResiduo = recurso as TipoDatosResiduo
		for copia: int in 4:
			var objeto: TipoObjetoRecogible = datos.escena.instantiate() as TipoObjetoRecogible
			objeto.datos = datos
			objeto.name = "%s_%02d" % [
				datos.escena.resource_path.get_file().get_basename(), copia + 1
			]
			var posicion_plana: Vector2 = _buscar_posicion(generador, posiciones)
			posiciones.append(posicion_plana)
			var postura: Basis = objeto.basis
			_residuos.add_child(objeto)
			_colocar_residuo(objeto, postura, posicion_plana, generador.randf_range(-PI, PI))


func _colocar_residuo(
	objeto: TipoObjetoRecogible,
	postura: Basis,
	posicion_plana: Vector2,
	giro: float
) -> void:
	var centro: Vector3 = _planeta.global_position
	var radio: float = _planeta.get("radio") as float
	var desplazamiento: Vector3 = (
		global_basis.x * posicion_plana.x + global_basis.z * posicion_plana.y
	)
	var superficie: Vector3 = Geometria.desplazar_sobre_superficie(
		global_position, desplazamiento, centro, radio
	)
	var arriba_centro: Vector3 = Geometria.vertical(global_position, centro)
	var arriba: Vector3 = Geometria.vertical(superficie, centro)
	var frente: Vector3 = Geometria.transportar_vector(
		-global_basis.z, arriba_centro, arriba
	)
	var marco: Basis = Geometria.crear_marco(arriba, frente)
	objeto.global_position = superficie + arriba * (objeto.altura_apoyo + 0.001)
	objeto.global_basis = marco * Basis(Quaternion(Vector3.UP, giro)) * postura


func _buscar_posicion(
	generador: RandomNumberGenerator,
	ocupadas: Array[Vector2]
) -> Vector2:
	for intento: int in 500:
		var candidata := Vector2(
			generador.randf_range(-7.6, 7.6),
			generador.randf_range(-7.6, 7.6)
		)
		if Vector2(candidata.x, candidata.y - distancia_desde_inicio).length() < 2.0:
			continue
		var disponible: bool = true
		for ocupada: Vector2 in ocupadas:
			if candidata.distance_to(ocupada) < separacion_minima:
				disponible = false
				break
		if disponible:
			return candidata
	push_error("No se encontro espacio para otro residuo en la parcela")
	return Vector2.ZERO
