class_name AvisoMochilaLlena
extends PanelContainer
## Muestra el aviso de mochila llena y la distancia en metros a la nave mientras siga llena.

@export_range(0.3, 5.0, 0.1) var duracion_aviso: float = 1.8
@export_range(0.1, 1.5, 0.05) var duracion_desvanecido: float = 0.35
@export var ruta_indicador_nave: NodePath = NodePath("../IndicadorNave")

var _jugador: Node3D = null
var _planeta: Node3D = null
var _nave: Node3D = null
var _mochila_llena: bool = false
var _tiempo_aviso: float = 0.0
var _indicador: PanelContainer = null
var _texto_indicador: Label = null

@onready var _texto: Label = $TextoAviso


func _ready() -> void:
	visible = false
	modulate.a = 0.0
	_indicador = get_node_or_null(ruta_indicador_nave) as PanelContainer
	if _indicador != null:
		_texto_indicador = _indicador.get_node_or_null("TextoIndicadorNave") as Label
		_indicador.visible = false


func _physics_process(delta: float) -> void:
	if _mochila_llena:
		_actualizar_textos()
	if _tiempo_aviso <= 0.0:
		return
	_tiempo_aviso = maxf(0.0, _tiempo_aviso - delta)
	if _tiempo_aviso <= 0.0:
		visible = false
		modulate.a = 0.0
	elif _tiempo_aviso < duracion_desvanecido:
		modulate.a = _tiempo_aviso / maxf(duracion_desvanecido, 0.01)
	else:
		modulate.a = 1.0


func configurar_jugador(jugador: Node3D) -> void:
	_jugador = jugador
	if _mochila_llena:
		_actualizar_textos()


func establecer_llena(llena: bool) -> void:
	_mochila_llena = llena
	if _indicador != null:
		_indicador.visible = llena
	if llena:
		_actualizar_textos()
	else:
		_tiempo_aviso = 0.0
		visible = false
		modulate.a = 0.0


func mostrar_aviso() -> void:
	_actualizar_textos()
	_tiempo_aviso = duracion_aviso
	visible = true
	modulate.a = 1.0


func texto_aviso() -> String:
	return _texto.text


func indicador_visible() -> bool:
	return _indicador != null and _indicador.visible


func texto_indicador() -> String:
	return _texto_indicador.text if _texto_indicador != null else ""


func _actualizar_textos() -> void:
	var metros: int = _distancia_nave_metros()
	if metros >= 0:
		_texto.text = "Mochila llena · Ve a la nave a vender (%d m)" % metros
		if _texto_indicador != null:
			_texto_indicador.text = "Ve a la nave a vender · %d m" % metros
	else:
		_texto.text = "Mochila llena · Ve a la nave a vender"
		if _texto_indicador != null:
			_texto_indicador.text = "Ve a la nave a vender"


func _distancia_nave_metros() -> int:
	if _jugador == null or not is_inside_tree():
		return -1
	if _nave == null:
		_nave = get_tree().get_first_node_in_group("nave_base") as Node3D
	if _planeta == null:
		_planeta = get_tree().get_first_node_in_group("planeta") as Node3D
	if _nave == null:
		return -1
	var destino: Vector3 = _nave.global_position
	if _nave.has_method("punto_venta"):
		var marcador: Node3D = _nave.call("punto_venta") as Node3D
		if marcador != null:
			destino = marcador.global_position
	if _planeta != null:
		var centro: Vector3 = _planeta.global_position
		var radio: float = _planeta.get("radio") as float
		var a: Vector3 = (_jugador.global_position - centro).normalized()
		var b: Vector3 = (destino - centro).normalized()
		return roundi(acos(clampf(a.dot(b), -1.0, 1.0)) * radio)
	return roundi(_jugador.global_position.distance_to(destino))
