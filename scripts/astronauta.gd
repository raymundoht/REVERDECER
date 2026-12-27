class_name Astronauta
extends Node3D
## Construye las mallas del astronauta y su pinza manteniendo la jerarquia de huesos.

const GeneradorCuerpo = preload("res://scripts/generador_cuerpo_astronauta.gd")
const GeneradorEquipo = preload("res://scripts/generador_equipo_astronauta.gd")

@onready var _columna: Node3D = $Cadera/Columna
@onready var _cabeza: Node3D = $Cadera/Columna/Pecho/Cuello/Cabeza
@onready var _antena: Node3D = $Cadera/Columna/Pecho/Cuello/Cabeza/Antena
@onready var _brazo_izq: Node3D = $Cadera/Columna/Pecho/HombroIzquierdo/BrazoIzquierdo
@onready var _codo_izq: Node3D = $Cadera/Columna/Pecho/HombroIzquierdo/BrazoIzquierdo/CodoIzquierdo
@onready var _brazo_der: Node3D = $Cadera/Columna/Pecho/HombroDerecho/BrazoDerecho
@onready var _codo_der: Node3D = $Cadera/Columna/Pecho/HombroDerecho/BrazoDerecho/CodoDerecho
@onready var _muslo_izq: Node3D = $Cadera/MusloIzquierdo
@onready var _rodilla_izq: Node3D = $Cadera/MusloIzquierdo/RodillaIzquierda
@onready var _pie_izq: Node3D = $Cadera/MusloIzquierdo/RodillaIzquierda/PieIzquierdo
@onready var _muslo_der: Node3D = $Cadera/MusloDerecho
@onready var _rodilla_der: Node3D = $Cadera/MusloDerecho/RodillaDerecha
@onready var _pie_der: Node3D = $Cadera/MusloDerecho/RodillaDerecha/PieDerecho
@onready var _pinza: Node3D = $Pinza


func _ready() -> void:
	_asignar_mallas_cuerpo()
	_asignar_mallas_pinza()


func _asignar_mallas_cuerpo() -> void:
	var mallas: Dictionary = GeneradorCuerpo.obtener_mallas()
	(_columna.get_node("MallaTorso") as MeshInstance3D).mesh = mallas["torso"] as ArrayMesh
	(_cabeza.get_node("MallaCasco") as MeshInstance3D).mesh = mallas["casco"] as ArrayMesh
	(_antena.get_node("MallaAntena") as MeshInstance3D).mesh = mallas["antena"] as ArrayMesh
	(_brazo_izq.get_node("MallaBrazoIzq") as MeshInstance3D).mesh = mallas["brazo"] as ArrayMesh
	(_codo_izq.get_node("MallaAntebrazoIzq") as MeshInstance3D).mesh = mallas["antebrazo_izq"] as ArrayMesh
	(_brazo_der.get_node("MallaBrazoDer") as MeshInstance3D).mesh = mallas["brazo"] as ArrayMesh
	(_codo_der.get_node("MallaAntebrazoDer") as MeshInstance3D).mesh = mallas["antebrazo_der"] as ArrayMesh
	(_muslo_izq.get_node("MallaMusloIzq") as MeshInstance3D).mesh = mallas["muslo"] as ArrayMesh
	(_rodilla_izq.get_node("MallaPiernaIzq") as MeshInstance3D).mesh = mallas["pierna"] as ArrayMesh
	(_pie_izq.get_node("MallaPieIzq") as MeshInstance3D).mesh = mallas["pie"] as ArrayMesh
	(_muslo_der.get_node("MallaMusloDer") as MeshInstance3D).mesh = mallas["muslo"] as ArrayMesh
	(_rodilla_der.get_node("MallaPiernaDer") as MeshInstance3D).mesh = mallas["pierna"] as ArrayMesh
	(_pie_der.get_node("MallaPieDer") as MeshInstance3D).mesh = mallas["pie"] as ArrayMesh


func _asignar_mallas_pinza() -> void:
	var mallas: Dictionary = GeneradorEquipo.obtener_mallas_pinza()
	(_pinza.get_node("CuerpoPinza") as MeshInstance3D).mesh = mallas["cuerpo"] as ArrayMesh
	(_pinza.get_node("Gatillo") as MeshInstance3D).mesh = mallas["gatillo"] as ArrayMesh
	(_pinza.get_node("MordazaSuperior") as MeshInstance3D).mesh = mallas["mordaza_superior"] as ArrayMesh
	(_pinza.get_node("MordazaInferior") as MeshInstance3D).mesh = mallas["mordaza_inferior"] as ArrayMesh
