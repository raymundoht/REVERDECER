class_name GeneradorMiniaturasResiduos
extends RefCounted
## Genera miniaturas 3D de residuos una sola vez en cache, con respaldo headless.

const TipoCatalogoMateriales = preload("res://scripts/catalogo_materiales.gd")
const TipoDatosMaterial = preload("res://scripts/datos_material.gd")
const TipoDatosResiduo = preload("res://scripts/datos_residuo.gd")
const TAMANO_RENDER: int = 128
const TAMANO_RESPALDO: int = 64

static var _cache: Dictionary = {}
static var _generando: bool = false


static func es_modo_headless() -> bool:
	return DisplayServer.get_name() == "headless"


static func clave_datos(datos: TipoDatosResiduo) -> String:
	if datos == null:
		return ""
	if datos.escena != null and not datos.escena.resource_path.is_empty():
		return datos.escena.resource_path
	return datos.resource_path if not datos.resource_path.is_empty() else datos.nombre


static func tiene_en_cache(datos: TipoDatosResiduo) -> bool:
	var clave: String = clave_datos(datos)
	return not clave.is_empty() and _cache.has(clave)


static func obtener(datos: TipoDatosResiduo, catalogo: TipoCatalogoMateriales = null) -> Texture2D:
	var clave: String = clave_datos(datos)
	if clave.is_empty():
		return null
	if _cache.has(clave):
		return _cache[clave] as Texture2D
	var respaldo: ImageTexture = _crear_respaldo(datos, catalogo)
	if es_modo_headless():
		_cache[clave] = respaldo
	return respaldo


static func asegurar_miniaturas(anfitrion: Node, lista_datos: Array, catalogo: TipoCatalogoMateriales = null) -> void:
	var pendientes: Array[TipoDatosResiduo] = []
	for entrada: Variant in lista_datos:
		var datos: TipoDatosResiduo = entrada as TipoDatosResiduo
		var clave: String = clave_datos(datos)
		if datos != null and not clave.is_empty() and not _cache.has(clave):
			pendientes.append(datos)
	if pendientes.is_empty():
		return
	if es_modo_headless() or anfitrion == null or not anfitrion.is_inside_tree():
		for datos: TipoDatosResiduo in pendientes:
			_cache[clave_datos(datos)] = _crear_respaldo(datos, catalogo)
		return
	if _generando:
		return
	_generando = true
	await _renderizar_lote(anfitrion, pendientes, catalogo)
	_generando = false


static func _renderizar_lote(anfitrion: Node, pendientes: Array[TipoDatosResiduo], catalogo: TipoCatalogoMateriales) -> void:
	var estudio: Dictionary = _crear_estudio()
	var sv: SubViewport = estudio["viewport"] as SubViewport
	var soporte: Node3D = estudio["soporte"] as Node3D
	var camara: Camera3D = estudio["camara"] as Camera3D
	anfitrion.add_child(sv)
	for datos: TipoDatosResiduo in pendientes:
		var clave: String = clave_datos(datos)
		if _cache.has(clave):
			continue
		var textura: ImageTexture = await _capturar_uno(sv, soporte, camara, datos)
		_cache[clave] = textura if textura != null else _crear_respaldo(datos, catalogo)
	if is_instance_valid(sv):
		sv.queue_free()


static func _capturar_uno(sv: SubViewport, soporte: Node3D, camara: Camera3D, datos: TipoDatosResiduo) -> ImageTexture:
	if datos.escena == null:
		return null
	var instancia: Node3D = datos.escena.instantiate() as Node3D
	if instancia == null:
		return null
	_quitar_grupo_recogible(instancia)
	soporte.add_child(instancia)
	var caja: AABB = _calcular_aabb(instancia, soporte)
	instancia.position = -caja.get_center()
	var radio: float = maxf(caja.size.length() * 0.5, 0.05)
	var distancia: float = radio / sin(deg_to_rad(camara.fov * 0.5)) * 1.18
	var direccion: Vector3 = Vector3(0.62, 0.48, 0.85).normalized()
	camara.transform = Transform3D(Basis.looking_at(-direccion, Vector3.UP), direccion * distancia)
	await sv.get_tree().process_frame
	if not is_instance_valid(sv) or not sv.is_inside_tree():
		if is_instance_valid(instancia):
			instancia.free()
		return null
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_instance_valid(sv):
		return null
	var imagen: Image = sv.get_texture().get_image()
	soporte.remove_child(instancia)
	instancia.free()
	return ImageTexture.create_from_image(imagen) if imagen != null and not imagen.is_empty() else null


static func _crear_estudio() -> Dictionary:
	var sv := SubViewport.new()
	sv.size = Vector2i(TAMANO_RENDER, TAMANO_RENDER)
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.92, 0.88, 1.0)
	env.ambient_light_energy = 0.78
	var ambiente := WorldEnvironment.new()
	ambiente.environment = env
	sv.add_child(ambiente)
	_agregar_luz(sv, Color(1.0, 0.96, 0.9, 1.0), 1.35, Vector3(2.0, 3.0, 2.5))
	_agregar_luz(sv, Color(0.75, 0.88, 1.0, 1.0), 0.45, Vector3(-2.5, 1.0, -1.5))
	var camara := Camera3D.new()
	camara.fov = 32.0
	camara.near = 0.02
	camara.far = 20.0
	camara.current = true
	sv.add_child(camara)
	var soporte := Node3D.new()
	sv.add_child(soporte)
	return {"viewport": sv, "soporte": soporte, "camara": camara}


static func _agregar_luz(sv: SubViewport, color: Color, energia: float, pos: Vector3) -> void:
	var luz := DirectionalLight3D.new()
	luz.light_color = color
	luz.light_energy = energia
	luz.transform = Transform3D(Basis.looking_at(-pos, Vector3.UP), pos)
	sv.add_child(luz)


static func _quitar_grupo_recogible(nodo: Node) -> void:
	if nodo.is_in_group("objetos_recogibles"):
		nodo.remove_from_group("objetos_recogibles")
	for hijo: Node in nodo.get_children():
		_quitar_grupo_recogible(hijo)


static func _calcular_aabb(nodo: Node3D, referencia: Node3D) -> AABB:
	var minimo := Vector3(INF, INF, INF)
	var maximo := Vector3(-INF, -INF, -INF)
	var encontro: bool = false
	for hijo: Node in nodo.find_children("*", "MeshInstance3D", true, false):
		var malla: MeshInstance3D = hijo as MeshInstance3D
		if malla.mesh == null:
			continue
		var caja: AABB = malla.mesh.get_aabb()
		for esquina: int in 8:
			var p: Vector3 = referencia.to_local(malla.to_global(caja.get_endpoint(esquina)))
			minimo = minimo.min(p)
			maximo = maximo.max(p)
			encontro = true
	return AABB(minimo, maximo - minimo) if encontro else AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.2, 0.2))


static func _crear_respaldo(datos: TipoDatosResiduo, catalogo: TipoCatalogoMateriales) -> ImageTexture:
	var color_mat := Color(0.7, 0.72, 0.76, 1.0)
	if catalogo != null and datos != null:
		var mat: TipoDatosMaterial = catalogo.obtener_por_tipo_residuo(datos.material)
		if mat != null:
			color_mat = mat.color
	var img := Image.create(TAMANO_RESPALDO, TAMANO_RESPALDO, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var h: int = absi(datos.nombre.hash()) if datos != null else 0
	var tono: Color = color_mat.lightened(float(h % 3) * 0.1)
	var borde: Color = tono.darkened(0.32)
	var ancho: int = 24 + (h % 3) * 6
	var alto: int = 26 + ((h / 3) % 3) * 6
	var x0: int = (TAMANO_RESPALDO - ancho) / 2
	var y0: int = (TAMANO_RESPALDO - alto) / 2
	for y: int in range(y0, y0 + alto):
		for x: int in range(x0, x0 + ancho):
			var es_borde: bool = x < x0 + 3 or x >= x0 + ancho - 3 or y < y0 + 3 or y >= y0 + alto - 3
			img.set_pixel(x, y, borde if es_borde else tono)
	return ImageTexture.create_from_image(img)
