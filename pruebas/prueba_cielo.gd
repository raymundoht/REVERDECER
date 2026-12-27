extends SceneTree
## Prueba automatica del cielo planetario.
## godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_cielo.gd

const RECURSO_CIELO: DatosCielo = preload("res://recursos/cielo/cielo_inicial.tres")

var _fallos: int = 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var escena: Node = (load("res://escenas/principal.tscn") as PackedScene).instantiate()
	root.add_child(escena)
	await _esperar(3)

	var ambiente: WorldEnvironment = escena.get_node("Ambiente") as WorldEnvironment
	var cielo: ShaderMaterial = ambiente.environment.sky.sky_material as ShaderMaterial
	_comprobar("el material de cielo existe", cielo != null)
	if cielo == null:
		_terminar()
		return

	_probar_recurso_en_shader(cielo)
	await _probar_transicion_zoom(escena, cielo)
	await _probar_planeta_inicial_visible(escena)
	_probar_cobertura_esferica()
	_probar_luz_ambiente(ambiente)
	_terminar()


func _probar_recurso_en_shader(cielo: ShaderMaterial) -> void:
	var tamanos: Variant = cielo.get_shader_parameter("planeta_tamano")
	var anillos: Variant = cielo.get_shader_parameter("planeta_con_anillo")
	var colores: Variant = cielo.get_shader_parameter("planeta_color")
	var colores_anillo: Variant = cielo.get_shader_parameter("planeta_color_anillo")
	var ri: Variant = cielo.get_shader_parameter("planeta_anillo_ri")
	var re: Variant = cielo.get_shader_parameter("planeta_anillo_re")
	var densidad: float = cielo.get_shader_parameter("estrellas_densidad") as float

	var n_activos: int = 0
	var tamanos_en_rango: bool = tamanos != null and tamanos.size() == 6
	if tamanos_en_rango:
		for i: int in range(tamanos.size()):
			var t: float = tamanos[i] as float
			if t > 0.0:
				n_activos += 1
				if t < 2.0 or t > 14.0:
					tamanos_en_rango = false

	_comprobar("hay entre 4 y 6 planetas con tamano aparente de 2 a 14 grados",
		n_activos >= 4 and n_activos <= 6 and tamanos_en_rango)
	_comprobar("el recurso se aplico al shader en tamano y densidad de estrellas",
		tamanos != null and is_equal_approx(tamanos[0] as float, RECURSO_CIELO.planeta_tamanos_grados[0])
		and is_equal_approx(densidad, RECURSO_CIELO.estrellas_densidad))
	_comprobar("el planeta 0 tiene anillos con radios por fuera (1.4 a 2.3x)",
		anillos != null and (anillos[0] as int) == 1
		and ri != null and (ri[0] as float) >= 1.35 and (ri[0] as float) <= 1.65
		and re != null and (re[0] as float) >= 2.0 and (re[0] as float) <= 2.4)
	_comprobar("el color del planeta 0 es D89ED0",
		colores != null and _color_aprox(colores[0] as Color, Color("#D89ED0")))
	_comprobar("el color del anillo es F7C699",
		colores_anillo != null and _color_aprox(colores_anillo[0] as Color, Color("#F7C699")))


func _probar_transicion_zoom(escena: Node, cielo: ShaderMaterial) -> void:
	var pivote: Node3D = escena.get_node("Jugador/PivoteCamara") as Node3D
	var niveles: Array[float] = [0.0, 0.2, 0.45, 0.60, 0.72, 0.85, 1.0]
	var lecturas: Array[float] = []
	var coincide_smoothstep: bool = true
	for z: float in niveles:
		pivote.call("establecer_zoom_inmediato", z)
		await _esperar(2)
		var valor: float = cielo.get_shader_parameter("mezcla_espacio") as float
		lecturas.append(valor)
		var esperado: float = smoothstep(RECURSO_CIELO.transicion_inicio, RECURSO_CIELO.transicion_fin, z)
		if absf(valor - esperado) > 0.01:
			coincide_smoothstep = false

	var monotona: bool = true
	for i: int in range(1, lecturas.size()):
		if lecturas[i] < lecturas[i - 1] - 0.001:
			monotona = false
	_comprobar("la transicion crece monotonica de 0 a 1 con el zoom",
		monotona and lecturas[0] < 0.01 and lecturas[lecturas.size() - 1] > 0.99)
	_comprobar("la transicion sigue un unico smoothstep del recurso", coincide_smoothstep)

	var vuelta_ok: bool = true
	for idx: int in [4, 2, 0]:
		pivote.call("establecer_zoom_inmediato", niveles[idx])
		await _esperar(2)
		var valor_vuelta: float = cielo.get_shader_parameter("mezcla_espacio") as float
		if absf(valor_vuelta - lecturas[idx]) > 0.01:
			vuelta_ok = false
	_comprobar("la transicion vuelve a los mismos valores al reducir el zoom", vuelta_ok)


func _probar_planeta_inicial_visible(escena: Node) -> void:
	var pivote: Node3D = escena.get_node("Jugador/PivoteCamara") as Node3D
	pivote.call("establecer_zoom_inmediato", 0.08)
	await _esperar(2)

	var jugador: Node3D = escena.get_node("Jugador") as Node3D
	var camara: Camera3D = escena.get_node("Jugador/PivoteCamara/Camara") as Camera3D
	var arriba: Vector3 = jugador.global_basis.y.normalized()
	var frente_cam: Vector3 = -camara.global_basis.z.normalized()
	var derecha_cam: Vector3 = camara.global_basis.x.normalized()
	var arriba_cam: Vector3 = camara.global_basis.y.normalized()
	var dir_anillo: Vector3 = RECURSO_CIELO.planeta_direcciones[0].normalized()

	var z_cam: float = dir_anillo.dot(frente_cam)
	var x_cam: float = dir_anillo.dot(derecha_cam)
	var y_cam: float = dir_anillo.dot(arriba_cam)
	var tan_medio_v: float = tan(deg_to_rad(camara.fov * 0.5))
	var aspecto: float = 1152.0 / 648.0
	var ndc_x: float = (x_cam / maxf(z_cam, 0.001)) / (tan_medio_v * aspecto)
	var ndc_y: float = (y_cam / maxf(z_cam, 0.001)) / tan_medio_v

	_comprobar("el planeta con anillos esta sobre el horizonte al empezar", dir_anillo.dot(arriba) > 0.12)
	_comprobar("el planeta con anillos esta delante de la camara al empezar", z_cam > 0.5)
	_comprobar("el planeta con anillos entra en la vista inicial sin mover la camara",
		absf(ndc_x) < 0.85 and ndc_y > 0.35 and ndc_y < 0.90)


func _probar_cobertura_esferica() -> void:
	var ok_todas: bool = true
	var min_elevacion: float = PI * 0.5
	var phi: float = PI * (3.0 - sqrt(5.0))
	var total: int = 200
	var sen10: float = sin(deg_to_rad(10.0))
	for i: int in range(total):
		var y: float = 1.0 - (float(i) + 0.5) / float(total) * 2.0
		var radio: float = sqrt(maxf(0.0, 1.0 - y * y))
		var theta: float = phi * float(i)
		var dir: Vector3 = Vector3(radio * cos(theta), y, radio * sin(theta))
		var mejor: float = -1.0
		for p: Vector3 in RECURSO_CIELO.planeta_direcciones:
			mejor = maxf(mejor, dir.dot(p.normalized()))
		if mejor < sen10:
			ok_todas = false
		min_elevacion = minf(min_elevacion, asin(clampf(mejor, -1.0, 1.0)))
	_comprobar("desde 200 direcciones se ve al menos un planeta sobre 10 grados", ok_todas)
	_comprobar("la elevacion minima sobre 200 direcciones supera 10 grados",
		min_elevacion >= deg_to_rad(10.0) - 0.005)


func _probar_luz_ambiente(ambiente: WorldEnvironment) -> void:
	var ent: Environment = ambiente.environment
	_comprobar("la fuente de luz ambiente se mantiene", ent.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR)
	_comprobar("la energia de luz ambiente se mantiene", is_equal_approx(ent.ambient_light_energy, 0.42))
	_comprobar("el color de luz ambiente se mantiene",
		_color_aprox(ent.ambient_light_color, Color(0.6, 0.52, 0.48, 1.0)))


func _esperar(cuadros: int) -> void:
	for _c: int in range(cuadros):
		await process_frame


func _color_aprox(a: Color, b: Color, tol: float = 0.03) -> bool:
	return absf(a.r - b.r) < tol and absf(a.g - b.g) < tol and absf(a.b - b.b) < tol


func _comprobar(nombre: String, correcto: bool) -> void:
	print("OK    " if correcto else "FALLO ", nombre)
	if not correcto:
		_fallos += 1


func _terminar() -> void:
	print("RESULTADO: ", "todo correcto" if _fallos == 0 else "%d fallos" % _fallos)
	quit(_fallos)
