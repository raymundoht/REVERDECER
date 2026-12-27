class_name AlmacenNave
extends Node
## Almacen persistente de la nave con cantidades por material ampliable por datos.

signal cambiado
signal material_guardado(por_material: Dictionary, cantidad_total: int)

const TipoCatalogoMateriales = preload("res://scripts/catalogo_materiales.gd")
const TipoDatosMaterial = preload("res://scripts/datos_material.gd")
const CATALOGO_DEFECTO: TipoCatalogoMateriales = preload(
	"res://recursos/materiales/catalogo_materiales.tres"
)

@export var catalogo: TipoCatalogoMateriales = CATALOGO_DEFECTO:
	set(valor):
		catalogo = valor
		_inicializar_cantidades()
		if is_node_ready():
			cambiado.emit()

var _cantidades: Dictionary = {}


func _ready() -> void:
	add_to_group("almacen_nave")
	_inicializar_cantidades()


func obtener_materiales() -> Array[TipoDatosMaterial]:
	if catalogo == null:
		return []
	return catalogo.listar_ordenados()


func datos_material(id_material: StringName) -> TipoDatosMaterial:
	return catalogo.obtener_por_id(id_material) if catalogo != null else null


func datos_de_tipo(tipo_residuo: int) -> TipoDatosMaterial:
	return catalogo.obtener_por_tipo_residuo(tipo_residuo) if catalogo != null else null


func id_de_tipo(tipo_residuo: int) -> StringName:
	return catalogo.id_de_tipo_residuo(tipo_residuo) if catalogo != null else &""


func cantidad(id_material: StringName) -> int:
	return _cantidades.get(id_material, 0) as int


func cantidad_por_tipo(tipo_residuo: int) -> int:
	var id_material: StringName = id_de_tipo(tipo_residuo)
	return 0 if id_material.is_empty() else cantidad(id_material)


func cantidades() -> Dictionary:
	_inicializar_cantidades()
	return _cantidades.duplicate()


func total() -> int:
	var suma: int = 0
	for valor: Variant in _cantidades.values():
		suma += maxi(0, valor as int)
	return suma


func agregar(id_material: StringName, cantidad_nueva: int = 1) -> bool:
	if id_material.is_empty() or cantidad_nueva <= 0:
		return false
	_cantidades[id_material] = (_cantidades.get(id_material, 0) as int) + cantidad_nueva
	cambiado.emit()
	material_guardado.emit({id_material: cantidad_nueva}, cantidad_nueva)
	return true


func agregar_lote(cantidades_lote: Dictionary) -> int:
	var agregado: Dictionary = {}
	var total_agregado: int = 0
	for clave: Variant in cantidades_lote.keys():
		var cantidad_entrada: int = cantidades_lote[clave] as int
		if cantidad_entrada <= 0:
			continue
		var id_material: StringName = _resolver_id_material(clave)
		if id_material.is_empty():
			continue
		_cantidades[id_material] = (_cantidades.get(id_material, 0) as int) + cantidad_entrada
		agregado[id_material] = (agregado.get(id_material, 0) as int) + cantidad_entrada
		total_agregado += cantidad_entrada
	if total_agregado > 0:
		cambiado.emit()
		material_guardado.emit(agregado, total_agregado)
	return total_agregado


func retirar(id_material: StringName, cantidad_retiro: int = 1) -> bool:
	if id_material.is_empty() or cantidad_retiro <= 0:
		return false
	var actual: int = cantidad(id_material)
	if actual < cantidad_retiro:
		return false
	_cantidades[id_material] = actual - cantidad_retiro
	cambiado.emit()
	return true


func tiene_suficiente(requisitos: Dictionary) -> bool:
	for clave: Variant in requisitos.keys():
		var necesario: int = requisitos[clave] as int
		if necesario <= 0:
			continue
		var id_material: StringName = _resolver_id_material(clave)
		if id_material.is_empty() or cantidad(id_material) < necesario:
			return false
	return true


func _inicializar_cantidades() -> void:
	if catalogo == null:
		return
	for material: TipoDatosMaterial in catalogo.listar_ordenados():
		if not _cantidades.has(material.id):
			_cantidades[material.id] = 0


func _resolver_id_material(clave: Variant) -> StringName:
	if clave is StringName:
		return clave as StringName
	if clave is String:
		return StringName(clave as String)
	if clave is int:
		return id_de_tipo(clave as int)
	return &""
