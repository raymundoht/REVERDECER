# Estado del proyecto

Actualizado: 2026-12-26. Mantener este archivo corto: lo terminado se resume en una línea.

## Ahora
**Tareas 1.6, 1.8, 2.1 y 2.2 terminadas.** El jugador llega junto a su nave, recoge con E, guarda hasta 12 objetos en la mochila y suelta el último con Q. Hay 6000 residuos repartidos por el planeta. En la recicladora de la nave vende todo con F y gana créditos. Todavía no hay nada que comprar.

- `escenas/principal.tscn`: escena que se ejecuta, con planeta, luz y cielo que siguen la vertical local, y `ResiduosMundo` (sin parcela).
- `escenas/planeta.tscn`, `scripts/planeta.gd` y `scripts/generador_malla_planeta.gd`: esfera configurable de 358 m de radio, colisión exacta y malla ocre en trozos con orientación horaria hacia fuera.
- `escenas/jugador.tscn`: personaje con cámara orbital, zoom exponencial más fino, marcador lejano sin sombra y pinza visible.
- `escenas/residuos/` y `recursos/residuos/`: 9 residuos provisionales de metal, vidrio y plástico, construidos con formas básicas y descritos por datos.
- `escenas/residuos_mundo.tscn`, `scripts/almacen_residuos.gd`, `scripts/generador_residuos_mundo.gd`, `scripts/residuos_mundo.gd`, `scripts/sector_residuos_visual.gd`, `scripts/puntos_residuos_lejanos.gd` y `shaders/puntos_residuos.gdshader`: fuente única por sectores, `MultiMesh` cercano por sector y tipo con reutilización de sectores, y tres capas de puntos de color en vista lejana.
- `escenas/astronauta.tscn` y `scripts/animador_astronauta.gd`: astronauta, mochila y pinza hechos por código, con articulaciones y animación preparadas para cambiar el modelo por uno de Blender.
- `scripts/geometria_planetaria.gd`: utilidad común para proyectar, orientar y transportar objetos sobre el planeta.
- `scripts/pinza.gd` y `scripts/objeto_recogible.gd`: recogida y soltado conectados al almacén; solo el objeto sujeto existe como nodo temporal.
- `escenas/nave.tscn` y `scripts/nave.gd`: nave con colisión, zona sin residuos y lugares reservados para venta, 3 mejoras y 6 robots. Sus mallas salen de `generador_malla_nave.gd`.
- `scripts/mochila.gd`, `recursos/mochila/` y `escenas/interfaz_juego.tscn`: contenido, capacidad e indicador en pantalla.
- `escenas/punto_venta.tscn` y `scripts/punto_venta.gd`: recicladora reutilizable para la nave y las tiendas. Precios en `recursos/economia/`.
- `scripts/creditos.gd`, `scripts/interaccion_venta.gd` y `scripts/registro_reciclaje.gd`: saldo, tecla F y cuenta de lo vendido, que servirá para el porcentaje de limpieza.
- `pruebas/prueba_astronauta.gd`, `pruebas/prueba_venta.gd`, `pruebas/prueba_nave.gd`, `pruebas/prueba_mochila.gd`, `pruebas/prueba_movimiento.gd`, `pruebas/prueba_pinza.gd`, `pruebas/prueba_planeta.gd` y `pruebas/prueba_residuos.gd`: pruebas automáticas; los comandos están al inicio de cada archivo.

## Referencias visuales
- `imagenes de referencia/` (solo en la Mac, sin subir a GitHub): 57 imágenes del astronauta, equipo, residuos, taller y valle. `00_Laminas/` reúne las láminas generales; el resto son recortes. Godot la ignora por su `.gdignore`.
- `docs/ESTILO.md`: medidas, colores y materiales de todas las láminas. Usarla en lugar de abrir las imágenes.

## Cómo se trabaja
`docs/PEDIDOS.md` reúne todo lo pedido y su estado.

Codex implementa y Gemini analiza imágenes; Gemini también programa cuando Codex agota su límite. Claude da instrucciones, reparte el trabajo y revisa.

## Siguiente tarea
En paralelo: **1.7** Relieve y **2.3** Inventario.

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
- [x] 1.6 Nave espacial como base y punto de llegada
- [ ] 1.7 Relieve: montañas, valles y desniveles, llano junto a la nave y las tiendas
- [x] 1.8 Astronauta parecido al de las láminas, con animación (formas básicas; el modelo final llega en 6.3)
- [ ] 1.9 Interior de la nave: puertas automáticas, puesto de venta dentro y lugares para los demás (después de 1.7 y 2.3)

### 2. Economía y herramientas
- [x] 2.1 Mochila de 12 objetos y su indicador
- [x] 2.2 Vender en la nave por créditos
- [ ] 2.3 Inventario: objetos de la mochila uno por uno y almacén de la nave
- [ ] 2.4 Comprar en la nave: primeras mejoras (bolsa mayor)
- [ ] 2.5 Cuatro tiendas repartidas por el planeta
- [ ] 2.6 Carrito de 3 separadores que recibe lo de la mochila
- [ ] 2.7 Correr y aspiradora
- [ ] 2.8 Cepillos y motor para el carrito
- [ ] 2.9 Robots averiados: encontrarlos, llevarlos y repararlos en la cápsula con temporizador, dentro de la nave
- [ ] 2.10 Robots ayudantes cerca del jugador, con batería, aviso y recarga pagada en la nave o en los centros de carga de las tiendas

### 3. Progreso del mundo
- [ ] 3.1 Zonas hexagonales con porcentaje propio y del planeta (después de 1.7)
- [ ] 3.2 Avisos: objetos que faltan en la zona y zona completa
- [ ] 3.3 Transición visual: suelo, vegetación y color
- [ ] 3.4 Sonidos y efectos

### 4. Materiales, agua y química
Diseño en `docs/MATERIALES.md`.
- [ ] 4.1 Electrónica y residuos orgánicos
- [ ] 4.2 Taller en la nave y las tiendas: procesar materiales, fabricar con recetas y mejorar robots y herramientas
- [ ] 4.3 Agua contaminada en los valles
- [ ] 4.4 Filtros por etapas y recuperación de lagos
- [ ] 4.5 Energía solar y electrólisis dentro de la nave: oxígeno e hidrógeno

### 5. Final del primer nivel
- [ ] 5.1 Reparar la nave por partes y cargarla de combustible, desde su interior
- [ ] 5.2 Despegar con el planeta al 100 % y la nave reparada

### 6. Pulido y prueba
- [ ] 6.1 Guardar y cargar (adelantar cuando la partida dure más de una sesión)
- [ ] 6.2 Interfaz y menú
- [ ] 6.3 Modelos de Blender en lugar de formas básicas
- [ ] 6.4 Rendimiento y exportación para PC
- [ ] 6.5 Prueba de 15-20 minutos con jugadores, al terminar la etapa 2 y otra vez al final

### Después
- Segundo planeta: mayor, con otros colores y herramientas nuevas.

## Problemas abiertos
Ninguno.

## Decisiones pendientes
- Nombre definitivo (no bloquea el prototipo).
- Precios de compra, reparación y recarga (antes de 2.3).
- Cantidad de residuos: con 6000, los montones quedan a unos 75 m entre sí. Se cambia en `ResiduosMundo`.
