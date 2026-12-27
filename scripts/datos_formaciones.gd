class_name DatosFormaciones
extends Resource
## Parametros configurables de las formaciones de roca del planeta.

@export var semilla: int = 4110
@export_range(60, 500, 5) var cantidad_rocas_sueltas: int = 260
@export_range(20, 140, 2) var cantidad_grupos_rocas: int = 72
@export_range(40, 260, 2) var cantidad_riscos: int = 196
@export_range(30, 180, 2) var cantidad_crestas: int = 118
@export_range(8, 12, 1) var cantidad_arcos: int = 10

@export_group("Formacion inicial")
@export_range(60.0, 120.0, 1.0) var distancia_arco_inicio: float = 84.0
@export_range(-40.0, 40.0, 1.0) var angulo_arco_inicio_grados: float = -22.0
@export_range(12.0, 20.0, 0.5) var altura_arco_inicio: float = 17.5

@export_group("Zonas despejadas")
@export_range(25.0, 45.0, 0.5) var radio_libre_inicio: float = 26.5
@export_range(4.0, 16.0, 0.5) var margen_nave: float = 8.0
@export_range(2.0, 12.0, 0.5) var margen_tiendas: float = 4.5
@export_range(3.0, 10.0, 0.5) var margen_canon: float = 4.5
@export_range(3.0, 10.0, 0.5) var corredor_meridiano: float = 5.5

@export_group("Rendimiento y visibilidad")
@export_range(40.0, 140.0, 5.0) var tamano_sector_pequeno: float = 90.0
@export_range(120.0, 260.0, 10.0) var tamano_sector_grande: float = 180.0
@export_range(90.0, 180.0, 5.0) var distancia_pequenas: float = 135.0
@export_range(200.0, 420.0, 10.0) var distancia_grandes: float = 290.0
@export_range(35.0, 90.0, 5.0) var radio_colision_activa: float = 58.0

@export_group("Paleta")
@export var color_arenisca := Color("#EB834B")
@export var color_roca_naranja := Color("#EE8146")
@export var color_roca_morada := Color("#957E97")
@export var color_roca_terracota := Color("#D66C3E")
@export var color_cresta_clara := Color("#E29362")
@export_range(0.0, 0.18, 0.01) var variacion_color: float = 0.06
