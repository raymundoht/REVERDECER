class_name GeneradorMallaPuntoVenta
extends RefCounted
## Construye la recicladora provisional de 1.85 m con caras horarias hacia fuera.

const Constructor = preload("res://scripts/constructor_geometria.gd")


static func construir_mallas(materiales: Dictionary) -> Dictionary:
	var crema := Constructor.new()
	var petroleo := Constructor.new()
	var simbolo := Constructor.new()
	var ambar := Constructor.new()
	var interior := Constructor.new()
	var tubo := Constructor.new()

	_agregar_cuerpo_crema(crema)
	_agregar_detalles_petroleo(petroleo)
	_agregar_simbolo_reciclaje(simbolo)
	_agregar_boca_ambar(ambar, interior)
	_agregar_tubo_cian(tubo)

	return {
		"crema": crema.construir(materiales.get("crema") as Material),
		"petroleo": petroleo.construir(materiales.get("petroleo") as Material),
		"simbolo_cian": simbolo.construir(materiales.get("simbolo_cian") as Material),
		"luz_ambar": ambar.construir(materiales.get("luz_ambar") as Material),
		"interior": interior.construir(materiales.get("interior") as Material),
		"tubo_cian": tubo.construir(materiales.get("tubo_cian") as Material),
	}


static func _agregar_cuerpo_crema(crema: Constructor) -> void:
	# Base apoyada exactamente en y = 0.0
	crema.agregar_caja(Vector3(0.15, 0.06, 0.15), Vector3(1.34, 0.12, 0.64))
	# Cuerpo principal con esquinas achaflanadas (estilo juguete de vinilo)
	var base: Array[Vector3] = _anillo_chaflan_y(0.10, 0.15, 0.15, 1.42, 0.70, 0.10)
	var hombro: Array[Vector3] = _anillo_chaflan_y(1.72, 0.15, 0.15, 1.42, 0.70, 0.10)
	var tapa: Array[Vector3] = _anillo_chaflan_y(1.85, 0.15, 0.15, 1.22, 0.54, 0.10)
	crema.agregar_tubo_anillos([base, hombro, tapa], true, true, false)
	# Cajon inferior delantero
	crema.agregar_caja(Vector3(0.15, 0.36, -0.23), Vector3(1.06, 0.36, 0.08))
	# Pedestal del tubo derecho (-X mirando desde el frente -Z) y conexiones
	_agregar_cilindro_y(crema, Vector3(-0.74, 0.12, 0.10), 0.155, 0.155, 0.24, 12)
	crema.agregar_caja(Vector3(-0.62, 0.30, 0.10), Vector3(0.22, 0.16, 0.18))
	crema.agregar_caja(Vector3(-0.62, 1.46, 0.10), Vector3(0.22, 0.16, 0.18))


static func _agregar_detalles_petroleo(petroleo: Constructor) -> void:
	# Placa petroleo superior frontal
	petroleo.agregar_caja(Vector3(0.15, 1.38, -0.225), Vector3(1.12, 0.54, 0.07))
	# Marco petroleo de la boca de reciclaje
	petroleo.agregar_caja(Vector3(0.15, 1.03, -0.225), Vector3(1.06, 0.07, 0.07))
	petroleo.agregar_caja(Vector3(0.15, 0.67, -0.225), Vector3(1.06, 0.07, 0.07))
	petroleo.agregar_caja(Vector3(-0.345, 0.85, -0.225), Vector3(0.07, 0.30, 0.07))
	petroleo.agregar_caja(Vector3(0.645, 0.85, -0.225), Vector3(0.07, 0.30, 0.07))
	# Tirador del cajon
	petroleo.agregar_caja(Vector3(0.15, 0.40, -0.29), Vector3(0.38, 0.055, 0.055))
	# Abrazaderas y remate superior del tubo derecho
	_agregar_cilindro_y(petroleo, Vector3(-0.74, 0.30, 0.10), 0.165, 0.165, 0.12, 12)
	_agregar_cilindro_y(petroleo, Vector3(-0.74, 1.50, 0.10), 0.165, 0.165, 0.12, 12)
	_agregar_cilindro_y(petroleo, Vector3(-0.74, 1.61, 0.10), 0.145, 0.10, 0.10, 12)


static func _agregar_simbolo_reciclaje(simbolo: Constructor) -> void:
	var centro := Vector3(0.15, 1.38, -0.268)
	var radio: float = 0.175
	for i: int in 3:
		var a0: float = deg_to_rad(90.0 + float(i) * 120.0)
		var a1: float = deg_to_rad(90.0 + float(i + 1) * 120.0)
		var p0 := Vector2(cos(a0), sin(a0)) * radio
		var p1 := Vector2(cos(a1), sin(a1)) * radio
		var inicio: Vector2 = p0.lerp(p1, 0.16)
		var fin_cuerpo: Vector2 = p0.lerp(p1, 0.70)
		var punta: Vector2 = p0.lerp(p1, 0.94)
		var dir: Vector2 = (p1 - p0).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var medio: Vector2 = (inicio + fin_cuerpo) * 0.5
		var largo: float = inicio.distance_to(fin_cuerpo)
		var rot := Basis(Vector3.BACK, atan2(dir.y, dir.x))
		simbolo.agregar_caja(
			centro + Vector3(medio.x, medio.y, 0.0),
			Vector3(largo, 0.042, 0.022),
			rot
		)
		_agregar_punta_flecha(simbolo, centro, fin_cuerpo, punta, perp, 0.052, 0.022)


static func _agregar_boca_ambar(ambar: Constructor, interior: Constructor) -> void:
	# Fondo oscuro de la boca
	interior.agregar_caja(Vector3(0.15, 0.85, -0.20), Vector3(0.92, 0.29, 0.04))
	# Borde luminoso ambar alrededor de la boca
	ambar.agregar_caja(Vector3(0.15, 0.975, -0.242), Vector3(0.90, 0.038, 0.045))
	ambar.agregar_caja(Vector3(0.15, 0.725, -0.242), Vector3(0.90, 0.038, 0.045))
	ambar.agregar_caja(Vector3(-0.285, 0.85, -0.242), Vector3(0.038, 0.22, 0.045))
	ambar.agregar_caja(Vector3(0.585, 0.85, -0.242), Vector3(0.038, 0.22, 0.045))
	# Franja luminosa interior superior
	ambar.agregar_caja(Vector3(0.15, 0.935, -0.222), Vector3(0.76, 0.028, 0.025))


static func _agregar_tubo_cian(tubo: Constructor) -> void:
	_agregar_cilindro_y(tubo, Vector3(-0.74, 0.90, 0.10), 0.132, 0.132, 1.12, 12)


static func _agregar_punta_flecha(
	constructor: Constructor,
	centro: Vector3,
	base: Vector2,
	punta: Vector2,
	perp: Vector2,
	semi_ancho: float,
	fondo: float
) -> void:
	var a: Vector2 = base + perp * semi_ancho
	var b: Vector2 = base - perp * semi_ancho
	var dz: float = fondo * 0.5
	var frente: Array[Vector3] = [
		centro + Vector3(a.x, a.y, -dz),
		centro + Vector3(b.x, b.y, -dz),
		centro + Vector3(punta.x, punta.y, -dz),
	]
	var atras: Array[Vector3] = [
		centro + Vector3(a.x, a.y, dz),
		centro + Vector3(b.x, b.y, dz),
		centro + Vector3(punta.x, punta.y, dz),
	]
	constructor.agregar_tubo_anillos([frente, atras], true, true, false)


static func _anillo_chaflan_y(
	y: float, cx: float, cz: float, ancho: float, fondo: float, chaflan: float
) -> Array[Vector3]:
	var hx: float = ancho * 0.5
	var hz: float = fondo * 0.5
	var c: float = minf(chaflan, minf(hx, hz) * 0.5)
	return [
		Vector3(cx - hx + c, y, cz - hz),
		Vector3(cx + hx - c, y, cz - hz),
		Vector3(cx + hx, y, cz - hz + c),
		Vector3(cx + hx, y, cz + hz - c),
		Vector3(cx + hx - c, y, cz + hz),
		Vector3(cx - hx + c, y, cz + hz),
		Vector3(cx - hx, y, cz + hz - c),
		Vector3(cx - hx, y, cz - hz + c),
	]


static func _agregar_cilindro_y(
	constructor: Constructor,
	centro: Vector3,
	radio_inf: float,
	radio_sup: float,
	altura: float,
	lados: int
) -> void:
	var y0: float = centro.y - altura * 0.5
	var y1: float = centro.y + altura * 0.5
	var a0: Array[Vector3] = []
	var a1: Array[Vector3] = []
	a0.resize(lados)
	a1.resize(lados)
	for i: int in lados:
		var angulo: float = TAU * float(i) / float(lados)
		var c: float = cos(angulo)
		var s: float = sin(angulo)
		a0[i] = Vector3(centro.x + c * radio_inf, y0, centro.z + s * radio_inf)
		a1[i] = Vector3(centro.x + c * radio_sup, y1, centro.z + s * radio_sup)
	constructor.agregar_tubo_anillos([a0, a1], true, true, true)
