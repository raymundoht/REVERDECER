class_name Creditos
extends Node
## Gestiona el saldo de creditos del jugador para ventas, compras y reparaciones.

signal cambiado(nuevo_saldo: int, cambio: int)

@export_range(0, 1000000, 1, "or_greater") var saldo_inicial: int = 0

var _saldo: int = 0


func _ready() -> void:
	_saldo = maxi(0, saldo_inicial)


func saldo() -> int:
	return _saldo


func puede_gastar(cantidad: int) -> bool:
	return cantidad > 0 and _saldo >= cantidad


func ingresar(cantidad: int) -> bool:
	if cantidad <= 0:
		return false
	_saldo += cantidad
	cambiado.emit(_saldo, cantidad)
	return true


func gastar(cantidad: int) -> bool:
	if cantidad <= 0 or cantidad > _saldo:
		return false
	_saldo -= cantidad
	cambiado.emit(_saldo, -cantidad)
	return true


func establecer_saldo(nuevo_saldo: int) -> void:
	var limpio: int = maxi(0, nuevo_saldo)
	if limpio == _saldo:
		return
	var cambio: int = limpio - _saldo
	_saldo = limpio
	cambiado.emit(_saldo, cambio)
