class_name GeometriaPlanetaria
extends RefCounted
## Proyecta, orienta y transporta objetos sobre una superficie esferica.


static func vertical(posicion: Vector3, centro: Vector3 = Vector3.ZERO) -> Vector3:
	var radial: Vector3 = posicion - centro
	return Vector3.UP if radial.is_zero_approx() else radial.normalized()


static func proyectar(
	posicion: Vector3,
	centro: Vector3,
	radio: float,
	altura: float = 0.0
) -> Vector3:
	return centro + vertical(posicion, centro) * (radio + altura)


static func desplazar_sobre_superficie(
	posicion: Vector3,
	desplazamiento_tangente: Vector3,
	centro: Vector3,
	radio: float,
	altura: float = 0.0
) -> Vector3:
	var arriba: Vector3 = vertical(posicion, centro)
	var tangente: Vector3 = desplazamiento_tangente - arriba * desplazamiento_tangente.dot(arriba)
	var distancia: float = tangente.length()
	if distancia <= 0.000001:
		return centro + arriba * (radio + altura)
	var direccion: Vector3 = tangente / distancia
	var angulo: float = distancia / radio
	var nueva_vertical: Vector3 = arriba * cos(angulo) + direccion * sin(angulo)
	return centro + nueva_vertical.normalized() * (radio + altura)


static func transportar_vector(
	vector: Vector3,
	vertical_anterior: Vector3,
	vertical_nueva: Vector3
) -> Vector3:
	var anterior: Vector3 = vertical_anterior.normalized()
	var nueva: Vector3 = vertical_nueva.normalized()
	var coseno: float = clampf(anterior.dot(nueva), -1.0, 1.0)
	var cruz: Vector3 = anterior.cross(nueva)
	var seno: float = cruz.length()
	if seno <= 0.0000001 and coseno > 0.0:
		return vector
	if seno <= 0.0000001:
		var eje: Vector3 = _tangente_estable(anterior)
		return Quaternion(eje, PI) * vector
	return Quaternion(cruz / seno, atan2(seno, coseno)) * vector


static func transportar_marco(
	marco: Basis,
	vertical_anterior: Vector3,
	vertical_nueva: Vector3
) -> Basis:
	var x: Vector3 = transportar_vector(marco.x, vertical_anterior, vertical_nueva)
	var y: Vector3 = transportar_vector(marco.y, vertical_anterior, vertical_nueva)
	var z: Vector3 = transportar_vector(marco.z, vertical_anterior, vertical_nueva)
	return Basis(x, y, z).orthonormalized()


static func crear_marco(vertical_local: Vector3, frente_preferido: Vector3) -> Basis:
	var arriba: Vector3 = vertical_local.normalized()
	var frente: Vector3 = frente_preferido - arriba * frente_preferido.dot(arriba)
	if frente.is_zero_approx():
		frente = _tangente_estable(arriba)
	frente = frente.normalized()
	var derecha: Vector3 = frente.cross(arriba).normalized()
	return Basis(derecha, arriba, -frente).orthonormalized()


static func colocar_sobre_superficie(
	nodo: Node3D,
	posicion_referencia: Vector3,
	centro: Vector3,
	radio: float,
	altura: float,
	frente_preferido: Vector3
) -> void:
	var posicion: Vector3 = proyectar(posicion_referencia, centro, radio, altura)
	nodo.global_transform = Transform3D(
		crear_marco(vertical(posicion, centro), frente_preferido), posicion
	)


static func _tangente_estable(vertical_local: Vector3) -> Vector3:
	var referencia := Vector3.FORWARD
	if absf(vertical_local.dot(referencia)) > 0.9:
		referencia = Vector3.RIGHT
	return (referencia - vertical_local * referencia.dot(vertical_local)).normalized()
