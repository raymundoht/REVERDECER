class_name SoportePinza
extends RefCounted
## Consultas compartidas para soltar residuos desde la pinza.


static func punto_suelo(planeta: Node3D, direccion: Vector3, altura: float) -> Vector3:
	return planeta.call("punto_superficie", direccion, altura) as Vector3


static func normal_suelo(planeta: Node3D, direccion: Vector3) -> Vector3:
	return planeta.call("normal_en_direccion", direccion) as Vector3


static func impulso_frontal(cuerpo: Node3D, jugador: Node3D) -> Vector3:
	var frente: Vector3 = -cuerpo.global_basis.z
	var arriba: Vector3 = jugador.global_basis.y.normalized()
	frente -= arriba * frente.dot(arriba)
	return frente if not frente.is_zero_approx() else Vector3.FORWARD


static func buscar_gestor(arbol: SceneTree) -> Node3D:
	return arbol.get_first_node_in_group("gestor_residuos_sueltos") as Node3D
