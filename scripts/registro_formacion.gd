class_name RegistroFormacion
extends RefCounted
## Datos de una pieza de formacion rocosa colocada sobre el planeta.

const TIPO_ROCA_SUELTA: int = 0
const TIPO_GRUPO_ROCA: int = 1
const TIPO_RISCO: int = 2
const TIPO_CRESTA: int = 3
const TIPO_ARCO: int = 4

var id: int = 0
var tipo: int = TIPO_ROCA_SUELTA
var variante: int = 0
var es_grande: bool = false
var es_hero: bool = false
var grupo_id: int = -1
var posicion := Vector3.ZERO
var direccion := Vector3.UP
var orientacion := Basis.IDENTITY
var escala := Vector3.ONE
var radio_huella: float = 1.0
var radio_envolvente: float = 1.5
var altura: float = 1.5
var ancho_hueco: float = 0.0
var alto_hueco: float = 0.0
var color := Color.WHITE
var sector := Vector3i.ZERO


func transform_visual() -> Transform3D:
	return Transform3D(orientacion.scaled_local(escala), posicion)


func transform_fisica() -> Transform3D:
	return Transform3D(orientacion, posicion)


func a_local(punto_mundo: Vector3) -> Vector3:
	return orientacion.inverse() * (punto_mundo - posicion)
