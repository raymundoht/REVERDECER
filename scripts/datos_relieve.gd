class_name DatosRelieve
extends Resource
## Parametros configurables del relieve planetario, rasgos, paleta y zonas llanas.

const TipoZonaLlana = preload("res://scripts/zona_llana.gd")

@export var semilla: int = 2026
@export_range(15.0, 80.0, 0.5) var altura_maxima: float = 42.0
@export_range(6.0, 20.0, 0.5) var profundidad_valle: float = 11.5
@export_range(16, 24, 1) var cantidad_montanas: int = 20
@export_range(6, 9, 1) var cantidad_mesetas: int = 8
@export_range(2, 3, 1) var cantidad_canones: int = 3
@export_range(0.0, 5.0, 0.05) var ondulacion_llanura: float = 0.85
@export_range(15.0, 45.0, 0.5) var pendiente_maxima_grados: float = 38.0
@export var color_ocre := Color("#BC6E45")
@export var color_terracota := Color("#D15D31")
@export var color_meseta_cima := Color("#D68655")
@export var color_valle := Color("#8B4630")
@export var color_roca := Color("#887489")
@export var color_cumbre := Color("#E5C4A7")
@export var zonas_llanas: Array[TipoZonaLlana] = []


func buscar_zona(nombre_zona: String) -> TipoZonaLlana:
	for zona: TipoZonaLlana in zonas_llanas:
		if zona != null and zona.nombre == nombre_zona:
			return zona
	return null


func zonas_sin_residuos() -> Array[TipoZonaLlana]:
	var resultado: Array[TipoZonaLlana] = []
	for zona: TipoZonaLlana in zonas_llanas:
		if zona != null and zona.excluir_residuos:
			resultado.append(zona)
	return resultado


func registrar_zona_llana(
	nombre_zona: String,
	direccion_zona: Vector3,
	radio_llano: float,
	ancho_transicion: float = 28.0,
	altura_objetivo: float = 0.0,
	excluir_residuos: bool = true
) -> TipoZonaLlana:
	var zona := TipoZonaLlana.new()
	zona.nombre = nombre_zona
	zona.direccion = direccion_zona.normalized()
	zona.radio_llano = radio_llano
	zona.ancho_transicion = ancho_transicion
	zona.altura_objetivo = altura_objetivo
	zona.excluir_residuos = excluir_residuos
	zonas_llanas.append(zona)
	return zona
