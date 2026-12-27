class_name DatosCielo
extends Resource
## Datos del cielo planetario: planetas lejanos, estrellas y transicion suelo-espacio.

@export_range(0.0, 1.0, 0.01) var transicion_inicio: float = 0.45
@export_range(0.0, 1.0, 0.01) var transicion_fin: float = 0.88

@export_range(0.0, 3.0, 0.05) var estrellas_densidad: float = 1.0
@export var estrellas_color_calido: Color = Color(1.0, 0.88, 0.72, 1.0)
@export var estrellas_color_blanco: Color = Color(0.95, 0.97, 1.0, 1.0)
@export var estrellas_color_azul: Color = Color(0.62, 0.82, 1.0, 1.0)

## Planetas lejanos (maximo 6). Direcciones en espacio mundo; tamanos en grados de diametro aparente.
@export var planeta_direcciones: Array[Vector3] = []
@export var planeta_tamanos_grados: Array[float] = []
@export var planeta_colores: Array[Color] = []
@export var planeta_con_anillos: Array[bool] = []
## Radios del anillo como multiplos del radio del planeta (ej. 1.4 a 2.3).
@export var planeta_anillo_radio_interior: Array[float] = []
@export var planeta_anillo_radio_exterior: Array[float] = []
@export var planeta_colores_anillo: Array[Color] = []
## Giro diagonal en radianes y apertura de perspectiva del plano del anillo en radianes.
@export var planeta_inclinaciones_anillo: Array[float] = []
@export var planeta_aperturas_anillo: Array[float] = []
