extends SceneTree
## Prueba automatica de objetos con peso (TAREA 1.11).
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_objetos_ruedan.gd

const CasosMovimiento = preload("res://pruebas/casos_movimiento_residuo.gd")
const CasosGestor = preload("res://pruebas/casos_gestor_residuos_sueltos.gd")

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = (load("res://escenas/principal.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	for _i: int in 4:
		await physics_frame
	var planeta: Node3D = escena.get_node("Planeta") as Node3D
	var mundo: Node3D = escena.get_node("ResiduosMundo") as Node3D
	var gestor: Node3D = get_first_node_in_group("gestor_residuos_sueltos") as Node3D
	var jugador: CharacterBody3D = escena.get_node("Jugador") as CharacterBody3D
	_comprobar("existen planeta, mundo, jugador y gestor de sueltos", planeta != null and mundo != null and jugador != null and gestor != null)
	if planeta == null or mundo == null or jugador == null or gestor == null:
		_terminar()
		return
	var casos_movimiento := CasosMovimiento.new(self, planeta, mundo, gestor)
	for resultado: Dictionary in await casos_movimiento.probar():
		_comprobar(resultado["nombre"] as String, resultado["correcto"] as bool)
	var casos_gestor := CasosGestor.new(self, planeta, mundo, gestor, jugador)
	for resultado: Dictionary in await casos_gestor.probar():
		_comprobar(resultado["nombre"] as String, resultado["correcto"] as bool)
	_terminar()


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto:
		_fallos += 1


func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)
