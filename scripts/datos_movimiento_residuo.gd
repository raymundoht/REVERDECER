class_name DatosMovimientoResiduo
extends Resource
## Ajustes comunes del movimiento temporal de los residuos sueltos.

@export_range(0.0, 30.0, 0.1) var gravedad: float = 9.8
@export_range(0.0, 5.0, 0.05) var impulso_inicial: float = 0.6
@export_range(0.5, 12.0, 0.1) var velocidad_maxima_rodar: float = 3.6
@export_range(0.0, 10.0, 0.05) var friccion_minima: float = 0.7
@export_range(0.0, 10.0, 0.05) var friccion_por_forma: float = 2.0
@export_range(1.0, 40.0, 0.5) var friccion_final: float = 10.0
@export_range(0.1, 4.0, 0.05) var inicio_frenado: float = 2.1
@export_range(0.5, 4.0, 0.05) var tiempo_maximo: float = 4.0
@export_range(0.0, 1.0, 0.005) var velocidad_reposo: float = 0.055
@export_range(0.0, 1.0, 0.01) var tiempo_minimo: float = 0.15
@export_range(0.0, 1.0, 0.01) var amortiguacion_rebote: float = 0.65
@export_range(0.0, 1.0, 0.01) var retencion_tangencial_minima: float = 0.1
@export_range(0.0, 5.0, 0.05) var velocidad_minima_rebote: float = 0.35
@export_range(0, 4, 1) var rebotes_maximos: int = 2
@export_range(0.001, 0.2, 0.001) var margen_colision: float = 0.025
@export_range(0.0, 2.0, 0.05) var margen_zona: float = 0.35
@export_range(1.0, 40.0, 0.5) var radio_busqueda_segura: float = 24.0
@export_range(0.1, 2.0, 0.1) var paso_busqueda_segura: float = 0.75
@export_range(4, 32, 1) var direcciones_busqueda: int = 16
@export_range(1, 24, 1) var maximo_en_movimiento: int = 12
