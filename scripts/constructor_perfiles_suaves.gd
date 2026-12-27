class_name ConstructorPerfilesSuaves
extends RefCounted
## Agrega cajas redondeadas y superficies de revolucion a ConstructorFormasSuaves.

const Formas = preload("res://scripts/constructor_formas_suaves.gd")


static func agregar_caja_redondeada(
	constructor: Formas, centro: Vector3, tamano: Vector3, radio: float,
	rotacion: Basis, color: Color, subdiv: int = 2
) -> void:
	var mitad: Vector3 = tamano * 0.5
	var r: float = minf(radio, minf(mitad.x, minf(mitad.y, mitad.z)) * 0.95)
	var interno: Vector3 = (mitad - Vector3.ONE * r).max(Vector3.ZERO)
	var caras: Array[Array] = [
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.FORWARD, Vector3.RIGHT], [Vector3.DOWN, Vector3.BACK, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
	]
	for cara: Array in caras:
		var nc: Vector3 = cara[0] as Vector3
		var eu: Vector3 = cara[1] as Vector3
		var ev: Vector3 = cara[2] as Vector3
		var su: Array[float] = _muestras(absf(eu.dot(mitad)), absf(eu.dot(interno)), r, subdiv)
		var sv: Array[float] = _muestras(absf(ev.dot(mitad)), absf(ev.dot(interno)), r, subdiv)
		var dc: float = absf(nc.dot(mitad))
		var rej: Array = []
		for uv: float in su:
			var fila: Array = []
			for vv: float in sv:
				var q: Vector3 = nc * dc + eu * uv + ev * vv
				var c: Vector3 = q.clamp(-interno, interno)
				var nl: Vector3 = nc if q.distance_squared_to(c) < 0.00000001 else (q - c).normalized()
				fila.append([centro + rotacion * (c + nl * r), (rotacion * nl).normalized()])
			rej.append(fila)
		for i: int in range(rej.size() - 1):
			var fa: Array = rej[i] as Array
			var fb: Array = rej[i + 1] as Array
			for j: int in range(fa.size() - 1):
				constructor.emitir_tri(fa[j], fb[j], fb[j + 1], color)
				constructor.emitir_tri(fa[j], fb[j + 1], fa[j + 1], color)


static func agregar_revolucion(
	constructor: Formas, perfil: Array, centro: Vector3,
	rotacion: Basis, color: Color, lados: int = 16
) -> void:
	var anillos: Array = []
	var np: int = perfil.size()
	for k: int in np:
		var pt: Array = perfil[k] as Array
		var prev: Array = perfil[maxi(0, k - 1)] as Array
		var sig: Array = perfil[mini(np - 1, k + 1)] as Array
		var dy: float = (sig[0] as float) - (prev[0] as float)
		var dr: float = ((sig[1] as float) + (sig[2] as float) - (prev[1] as float) - (prev[2] as float)) * 0.5
		var nv: Vector2 = Vector2(dy, -dr).normalized() if (dy * dy + dr * dr) > 0.0000001 else Vector2(1.0, 0.0)
		var fila: Array = []
		for i: int in lados:
			var a: float = TAU * float(i) / float(lados)
			var rx: float = pt[1] as float
			var rz: float = pt[2] as float
			var p_loc := Vector3(cos(a) * rx, pt[0] as float, (pt[3] as float) + sin(a) * rz)
			var nr := Vector3(cos(a) / maxf(rx, 0.01), 0.0, sin(a) / maxf(rz, 0.01)).normalized()
			var nl: Vector3 = (nr * nv.x + Vector3.UP * nv.y).normalized()
			if (k == 0 or k == np - 1) and rx < 0.002 and rz < 0.002:
				nl = Vector3.DOWN if k == 0 else Vector3.UP
			fila.append([centro + rotacion * p_loc, (rotacion * nl).normalized()])
		anillos.append(fila)
	constructor.emitir_rejilla(anillos, color)


static func _muestras(mitad: float, interno: float, r: float, subdiv: int) -> Array[float]:
	var res: Array[float] = [-mitad]
	for s: int in range(subdiv - 1, 0, -1):
		res.append(-(interno + r * sin(PI * 0.5 * float(s) / float(subdiv))))
	if interno > 0.001:
		res.append_array([-interno, interno])
	else:
		res.append(0.0)
	for s: int in range(1, subdiv):
		res.append(interno + r * sin(PI * 0.5 * float(s) / float(subdiv)))
	res.append(mitad)
	return res
