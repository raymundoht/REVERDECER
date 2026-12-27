class_name GeneradorDetallesNave
extends RefCounted
## Construye turbinas superiores, propulsores, ventanas, rampa y estabilizadores.

const Constructor = preload("res://scripts/constructor_geometria.gd")


static func agregar_turbinas_y_motores(
	oxido: Constructor,
	metal: Constructor,
	interior: Constructor,
	luz: Constructor
) -> void:
	for lado: float in [-1.0, 1.0]:
		var zc: float = lado * 1.58
		var yc: float = 5.56
		# Pilones de sujecion al casco superior
		metal.agregar_caja(Vector3(-2.35, 4.82, lado * 1.48), Vector3(1.10, 0.96, 0.56))
		metal.agregar_caja(Vector3(-5.65, 4.82, lado * 1.48), Vector3(1.10, 0.96, 0.56))
		# Cuerpo cilindrico oxido de la turbina (14 lados)
		oxido.agregar_cilindro_x(Vector3(-3.90, yc, zc), 0.86, 0.94, 4.80, 14, true, true)
		# Abrazaderas de metal oscuro
		metal.agregar_cilindro_x(Vector3(-2.35, yc, zc), 1.00, 1.00, 0.34, 14, true, true)
		metal.agregar_cilindro_x(Vector3(-5.55, yc, zc), 0.96, 0.96, 0.34, 14, true, true)
		# Toma delantera hueca y nucleo oscuro
		metal.agregar_boquilla_x(Vector3(-1.15, yc, zc), 0.95, 0.88, 0.66, 0.64, 0.72, 14)
		interior.agregar_cilindro_x(Vector3(-1.42, yc, zc), 0.64, 0.20, 0.30, 14, true, true)
		# Tobera trasera hueca y aro ambar
		metal.agregar_boquilla_x(Vector3(-6.90, yc, zc), 0.68, 0.86, 0.52, 0.64, 1.24, 14)
		interior.agregar_cilindro_x(Vector3(-6.62, yc, zc), 0.54, 0.58, 0.35, 14, true, true)
		luz.agregar_cilindro_x(Vector3(-6.85, yc, zc), 0.42, 0.42, 0.14, 14, true, true)
		# Propulsor principal de popa
		metal.agregar_boquilla_x(Vector3(-9.90, 2.25, lado * 0.96), 0.54, 0.72, 0.40, 0.52, 0.72, 12)
		interior.agregar_cilindro_x(Vector3(-9.68, 2.25, lado * 0.96), 0.42, 0.46, 0.25, 12, true, true)


static func agregar_ventanas(metal: Constructor, ventana: Constructor) -> void:
	# Ventanas rectangulares laterales en frente (-Z) y dorso (+Z)
	var posiciones_frente: Array[float] = [-5.65, -3.50, 3.50]
	for x_pos: float in posiciones_frente:
		_agregar_ventana_lateral(metal, ventana, x_pos, 3.24, -2.80, -1.0)
	var posiciones_dorso: Array[float] = [-5.65, -3.50, -1.10, 1.10, 3.50]
	for x_pos: float in posiciones_dorso:
		_agregar_ventana_lateral(metal, ventana, x_pos, 3.24, 2.80, 1.0)
	# Puente de mando en la proa inclinada (cristal panoramico)
	var giro_izq := Basis(Vector3.UP, -0.245)
	var giro_der := Basis(Vector3.UP, 0.245)
	metal.agregar_caja(Vector3(6.45, 2.90, -2.54), Vector3(1.42, 0.72, 0.16), giro_izq)
	ventana.agregar_caja(Vector3(6.46, 2.90, -2.59), Vector3(1.18, 0.50, 0.10), giro_izq)
	metal.agregar_caja(Vector3(6.45, 2.90, 2.54), Vector3(1.42, 0.72, 0.16), giro_der)
	ventana.agregar_caja(Vector3(6.46, 2.90, 2.59), Vector3(1.18, 0.50, 0.10), giro_der)
	var giro_frente := Basis(Vector3.BACK, 0.900)
	metal.agregar_caja(Vector3(8.55, 3.54, 0.0), Vector3(0.18, 1.05, 1.85), giro_frente)
	ventana.agregar_caja(Vector3(8.59, 3.59, 0.0), Vector3(0.10, 0.82, 1.60), giro_frente)


static func agregar_rampa(
	casco: Constructor,
	metal: Constructor,
	luz: Constructor
) -> void:
	# Rampa de planchas desde el umbral (z=-2.65, y=0.88) hasta el suelo (z=-5.30, y=0.22)
	var z_inicio: float = -2.65
	var z_fin: float = -5.30
	var y_inicio: float = 0.88
	var y_fin: float = 0.24
	var largo_z: float = absf(z_fin - z_inicio)
	var largo_inclinado: float = sqrt(largo_z * largo_z + pow(y_inicio - y_fin, 2.0))
	var angulo: float = atan2(y_inicio - y_fin, largo_z)
	var rotacion := Basis(Vector3.RIGHT, -angulo)
	var z_centro: float = (z_inicio + z_fin) * 0.5
	var y_centro: float = (y_inicio + y_fin) * 0.5

	# Placa base solida que se hunde en el terreno al final
	var perfil_base: Array[Vector2] = [
		Vector2(z_inicio, 0.0),
		Vector2(z_fin, 0.0),
		Vector2(z_fin, y_fin),
		Vector2(z_inicio, y_inicio),
	]
	var anillo_izq: Array[Vector3] = []
	var anillo_der: Array[Vector3] = []
	for p: Vector2 in perfil_base:
		anillo_izq.append(Vector3(-1.55, p.y, p.x))
		anillo_der.append(Vector3(1.55, p.y, p.x))
	metal.agregar_tubo_anillos([anillo_izq, anillo_der], true, true, false)

	# Barandillas bajas laterales
	for signo: float in [-1.0, 1.0]:
		metal.agregar_caja(
			Vector3(signo * 1.48, y_centro + 0.14, z_centro),
			Vector3(0.22, 0.22, largo_inclinado + 0.06),
			rotacion
		)
		luz.agregar_caja(
			Vector3(signo * 1.48, y_fin + 0.28, z_fin + 0.14),
			Vector3(0.16, 0.14, 0.20)
		)

	# Seis planchas transversales gruesas
	for indice: int in 6:
		var t: float = (float(indice) + 0.5) / 6.0
		var zp: float = lerpf(z_inicio, z_fin, t)
		var yp: float = lerpf(y_inicio, y_fin, t) + 0.045
		casco.agregar_caja(
			Vector3(0.0, yp, zp),
			Vector3(2.68, 0.09, 0.31),
			rotacion
		)


static func agregar_estabilizadores(casco: Constructor, metal: Constructor) -> void:
	# Patines laterales bajos para dar silueta de nave aterrizada y contacto firme
	for lado: float in [-1.0, 1.0]:
		var z_patin: float = lado * 2.86
		casco.agregar_caja(Vector3(-5.2, 0.62, z_patin), Vector3(3.4, 1.24, 0.44))
		metal.agregar_caja(Vector3(-5.2, 0.26, lado * 2.98), Vector3(3.7, 0.52, 0.34))
		casco.agregar_caja(Vector3(4.5, 0.62, z_patin), Vector3(2.8, 1.24, 0.44))
		metal.agregar_caja(Vector3(4.5, 0.26, lado * 2.98), Vector3(3.1, 0.52, 0.34))


static func _agregar_ventana_lateral(
	metal: Constructor,
	ventana: Constructor,
	x_pos: float,
	y_pos: float,
	z_pared: float,
	signo_z: float
) -> void:
	metal.agregar_caja(Vector3(x_pos, y_pos, z_pared + signo_z * 0.06), Vector3(1.10, 0.66, 0.14))
	ventana.agregar_caja(Vector3(x_pos, y_pos, z_pared + signo_z * 0.11), Vector3(0.88, 0.46, 0.08))
