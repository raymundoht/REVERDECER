# Estado del proyecto

Actualizado: 2026-12-26. Mantener este archivo corto: lo terminado se resume en una línea.

## Ahora
**Tarea 1.5 terminada.** Hay 6000 residuos configurables (metal, vidrio y plástico) repartidos en montones y sueltos por todo el planeta, dibujados por sectores con `MultiMesh` de cerca y con puntos de color de lejos; la pinza recoge y suelta directamente contra el almacén.

- `escenas/principal.tscn`: escena que se ejecuta, con planeta, luz y cielo que siguen la vertical local, y `ResiduosMundo` (sin parcela).
- `escenas/planeta.tscn`, `scripts/planeta.gd` y `scripts/generador_malla_planeta.gd`: esfera configurable de 358 m de radio, colisión exacta y malla ocre en trozos con orientación horaria hacia fuera.
- `escenas/jugador.tscn`: personaje provisional con cámara orbital, zoom exponencial más fino, marcador lejano sin sombra y pinza visible.
- `escenas/residuos/` y `recursos/residuos/`: 9 residuos provisionales de metal, vidrio y plástico, construidos con formas básicas y descritos por datos.
- `escenas/residuos_mundo.tscn`, `scripts/almacen_residuos.gd`, `scripts/generador_residuos_mundo.gd`, `scripts/residuos_mundo.gd`, `scripts/sector_residuos_visual.gd`, `scripts/puntos_residuos_lejanos.gd` y `shaders/puntos_residuos.gdshader`: fuente única por sectores, `MultiMesh` cercano por sector y tipo con reutilización de sectores, y tres capas de puntos de color en vista lejana.
- `scripts/geometria_planetaria.gd`: utilidad común para proyectar, orientar y transportar objetos sobre el planeta.
- `scripts/pinza.gd` y `scripts/objeto_recogible.gd`: recogida y soltado conectados al almacén; solo el objeto sujeto existe como nodo temporal.
- `pruebas/prueba_movimiento.gd`, `pruebas/prueba_pinza.gd`, `pruebas/prueba_planeta.gd` y `pruebas/prueba_residuos.gd`: pruebas automáticas; los comandos están al inicio de cada archivo.

## Referencias visuales
- `imagenes de referencia/` (solo en la Mac, sin subir a GitHub): 57 imágenes del astronauta, equipo, residuos, taller y valle. `00_Laminas/` reúne las láminas generales; el resto son recortes. Godot la ignora por su `.gdignore`.
- `docs/ESTILO.md`: medidas, colores y materiales de todas las láminas. Usarla en lugar de abrir las imágenes.

## Cómo se trabaja
Codex implementa y Gemini analiza imágenes; Gemini también programa cuando Codex agota su límite. Claude da instrucciones, reparte el trabajo y revisa.

## Siguiente tarea
**1.6** Nave espacial como base y punto de llegada. En paralelo, **2.1** Mochila: E recoge y guarda, Q suelta el último objeto.

## Etapas de la primera versión
Cada punto está pensado para una sesión.

### 0. Preparación
- [x] 0.1 Documentos y repositorio
- [x] 0.2 Proyecto de Godot vacío que arranca

### 1. Interacción y planeta
- [x] 1.1 Movimiento del personaje y cámara en tercera persona
- [x] 1.2 Recoger y soltar un objeto con la pinza
- [x] 1.3 Parcela con residuos de 3 materiales
- [x] 1.4 Planeta redondo, gravedad hacia el centro y zoom hasta verlo entero
- [x] 1.5 Residuos por todo el planeta, agrupados por sectores
- [ ] 1.6 Nave espacial como base y punto de llegada

### 2. Economía y herramientas
- [ ] 2.1 Mochila de 12 objetos y su indicador
- [ ] 2.2 Vender en la nave por créditos
- [ ] 2.3 Estaciones de mejora junto a la nave
- [ ] 2.4 Aspiradora
- [ ] 2.5 Correr y carrito con cepillos
- [ ] 2.6 Seis robots que exploran, recogen y regresan a la nave

### 3. Progreso del mundo
- [ ] 3.1 Porcentaje de limpieza por zona y del planeta
- [ ] 3.2 Transición visual: suelo, vegetación y color
- [ ] 3.3 Sonidos y efectos

### 4. Pulido y prueba
- [ ] 4.1 Guardar y cargar
- [ ] 4.2 Interfaz y menú
- [ ] 4.3 Modelos de Blender en lugar de formas básicas
- [ ] 4.4 Rendimiento y exportación para PC
- [ ] 4.5 Prueba de 15-20 minutos con jugadores

## Problemas abiertos
Ninguno.

## Decisiones pendientes
- Nombre definitivo (no bloquea el prototipo).
- Precios y orden de compra de las herramientas (antes de 2.3).
- Cómo se clasifica: a mano o automáticamente al vender (antes de 2.2).
- Cantidad de residuos: con 6000, los montones quedan a unos 75 m entre sí. Se cambia en `ResiduosMundo`.
