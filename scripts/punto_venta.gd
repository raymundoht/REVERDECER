class_name PuntoVenta
extends Node3D
## Punto de venta reutilizable (nave y tiendas) que recicla la mochila por creditos.

signal venta_realizada(creditos_recibidos: int, cantidad_vendida: int, por_material: Dictionary)

const GeneradorMalla = preload("res://scripts/generador_malla_punto_venta.gd")
const TipoCreditos = preload("res://scripts/creditos.gd")
const TipoDatosPrecios = preload("res://scripts/datos_precios_venta.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TipoMochila = preload("res://scripts/mochila.gd")
const TipoRegistroReciclaje = preload("res://scripts/registro_reciclaje.gd")
const TipoRegistroResiduo = preload("res://scripts/registro_residuo.gd")
const PRECIOS_DEFECTO: TipoDatosPrecios = preload(
	"res://recursos/economia/precios_venta.tres"
)

@export var precios: TipoDatosPrecios = PRECIOS_DEFECTO
@export_range(1.0, 8.0, 0.1) var radio_interaccion: float = 3.0

@onready var _cuerpo_visual: Node3D = $CuerpoVisual


func _ready() -> void:
	add_to_group("puntos_venta")
	_construir_visual()


func distancia_a(posicion: Vector3) -> float:
	return global_position.distance_to(posicion)


func esta_al_alcance(posicion: Vector3) -> bool:
	return distancia_a(posicion) <= radio_interaccion


func direccion_frente() -> Vector3:
	return -global_basis.z.normalized()


func calcular_valor_mochila(mochila: TipoMochila) -> int:
	if mochila == null or precios == null or mochila.esta_vacia():
		return 0
	return precios.calcular_total(mochila.conteo_por_material())


func vender_mochila(
	mochila: TipoMochila,
	creditos: TipoCreditos,
	registro_reciclaje: TipoRegistroReciclaje = null,
	residuos_mundo: Node3D = null
) -> Dictionary:
	var vacio: Dictionary = _resultado_vacio()
	if mochila == null or creditos == null or precios == null or mochila.esta_vacia():
		return vacio
	var mundo: Node3D = residuos_mundo
	if mundo == null and is_inside_tree():
		mundo = get_tree().get_first_node_in_group("residuos_mundo") as Node3D
	if mundo == null:
		return vacio
	var registros: Array = mundo.call("obtener_registros") as Array
	var ids_retirados: Array[int] = mochila.vaciar()
	var ids_validos: Array[int] = []
	var por_material: Dictionary = _conteo_vacio()
	for id: int in ids_retirados:
		if id < 0 or id >= registros.size():
			continue
		if registro_reciclaje != null and registro_reciclaje.esta_vendido(id):
			continue
		var reg: TipoRegistroResiduo = registros[id] as TipoRegistroResiduo
		if reg == null or reg.en_suelo:
			continue
		ids_validos.append(id)
		if por_material.has(reg.material):
			por_material[reg.material] = (por_material[reg.material] as int) + 1
	if ids_validos.is_empty():
		return vacio
	var total_creditos: int = precios.calcular_total(por_material)
	if registro_reciclaje != null:
		registro_reciclaje.registrar_vendidos(ids_validos, registros, total_creditos)
	if total_creditos > 0:
		creditos.ingresar(total_creditos)
	venta_realizada.emit(total_creditos, ids_validos.size(), por_material.duplicate())
	return {
		"vendido": true,
		"cantidad": ids_validos.size(),
		"creditos": total_creditos,
		"por_material": por_material,
	}


func _construir_visual() -> void:
	var nodos: Dictionary = {
		"crema": _cuerpo_visual.get_node("CuerpoCrema") as MeshInstance3D,
		"petroleo": _cuerpo_visual.get_node("PlacaPetroleo") as MeshInstance3D,
		"simbolo_cian": _cuerpo_visual.get_node("SimboloCian") as MeshInstance3D,
		"luz_ambar": _cuerpo_visual.get_node("LuzAmbar") as MeshInstance3D,
		"interior": _cuerpo_visual.get_node("InteriorBoca") as MeshInstance3D,
		"tubo_cian": _cuerpo_visual.get_node("TuboCian") as MeshInstance3D,
	}
	var materiales: Dictionary = {}
	for clave: String in nodos.keys():
		materiales[clave] = (nodos[clave] as MeshInstance3D).material_override
	var mallas: Dictionary = GeneradorMalla.construir_mallas(materiales)
	for clave: String in nodos.keys():
		var instancia: MeshInstance3D = nodos[clave] as MeshInstance3D
		instancia.mesh = mallas[clave] as ArrayMesh
		instancia.material_override = null


func _conteo_vacio() -> Dictionary:
	return {
		TipoDatosResiduo.TipoMaterial.METAL: 0,
		TipoDatosResiduo.TipoMaterial.VIDRIO: 0,
		TipoDatosResiduo.TipoMaterial.PLASTICO: 0,
	}


func _resultado_vacio() -> Dictionary:
	return {
		"vendido": false,
		"cantidad": 0,
		"creditos": 0,
		"por_material": _conteo_vacio(),
	}
