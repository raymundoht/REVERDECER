# Estado del proyecto

Actualizado: 2026-12-27. **Aquí se controla todo el proyecto:** cada pedido nuevo se anota en este archivo antes de programarlo. `[x]` hecho y en GitHub, `[~]` en curso, `[ ]` pendiente.

## Ahora
**Avance: 16 de 43 tareas terminadas.**

### Qué se puede hacer ya en el juego
- Caminar por un planeta redondo con montañas, cañones, rocas, riscos y 10 arcos que se cruzan por debajo.
- Ver un cielo con planetas y, al alejar el zoom, el espacio con estrellas.
- Recoger residuos con E, soltarlos con Q y llevar hasta 12 en la mochila. Hay 6000. Al soltarlos caen y ruedan cuesta abajo según su forma.
- Vender en la nave con F, guardar con G y abrir el inventario con I. Todavía no hay nada que comprar.

### En qué se está trabajando
**En pausa desde el 2026-12-27 a las 11:57 a. m.**, para dejar libres Codex y Gemini. Para seguir, basta con decir "seguimos". Nada de esta tabla está revisado ni subido.

| Tarea | Rama (solo en la Mac) | Conversación de Gemini | Cómo quedó |
|---|---|---|---|
| 1.9 Interior de la nave | `tarea-nave` | `3be62659-e23f-4fc5-9a92-c47ed9cf8c4e` | Ya se recorre por dentro. Se estaba corrigiendo su forma por fuera, los letreros, el interior vacío y su posición |
| 1.12 Suelo y basura | `tarea-suelo` | `b7896283-e19b-4621-a327-adc0bcaa7644` | A medias: primera versión del suelo y los basureros, sin comprobar |
| 1.14 Rocas por todo el planeta | `tarea-piedras` | `c0272923-723d-4392-9e6b-b3f94ac2b900` | A medias: nuevo reparto escrito, sin comprobar |

### Archivos principales

- `escenas/principal.tscn`: escena que se ejecuta, con planeta, luz y cielo que siguen la vertical local, y `ResiduosMundo` (sin parcela).
- `shaders/cielo_planetario.gdshader`, `scripts/datos_cielo.gd` y `recursos/cielo/`: cielo violeta con 6 planetas y paso a espacio con estrellas al alejar el zoom.
- `escenas/planeta.tscn`, `scripts/planeta.gd` y `scripts/generador_malla_planeta.gd`: planeta de 358 m de radio medio y malla en trozos.
- `scripts/relieve_planeta.gd`, `scripts/evaluador_relieve.gd` y `recursos/planeta/relieve_inicial.tres`: única fuente de la altura del suelo. Todo lo que se apoye en el planeta debe usar `punto_superficie()` y `normal_en_direccion()` de `planeta.gd`, no el radio fijo.
- `escenas/jugador.tscn`: personaje con cámara orbital, zoom exponencial más fino, marcador lejano sin sombra y pinza visible.
- `escenas/residuos/` y `recursos/residuos/`: 9 residuos provisionales de metal, vidrio y plástico, construidos con formas básicas y descritos por datos.
- `escenas/residuos_mundo.tscn`, `scripts/almacen_residuos.gd`, `scripts/generador_residuos_mundo.gd`, `scripts/residuos_mundo.gd`, `scripts/sector_residuos_visual.gd`, `scripts/puntos_residuos_lejanos.gd` y `shaders/puntos_residuos.gdshader`: fuente única por sectores, `MultiMesh` cercano por sector y tipo con reutilización de sectores, y tres capas de puntos de color en vista lejana.
- `escenas/astronauta.tscn` y `scripts/animador_astronauta.gd`: astronauta, mochila y pinza hechos por código, con articulaciones y animación preparadas para cambiar el modelo por uno de Blender.
- `escenas/formaciones_mundo.tscn`, `scripts/formaciones_mundo.gd` y `recursos/planeta/formaciones_inicial.tres`: rocas, riscos, crestas y 10 arcos por sectores, con colisión solo cerca del jugador. Lo que se coloque en el suelo debe consultar `esta_en_formacion()`.
- `scripts/geometria_planetaria.gd`: utilidad común para proyectar, orientar y transportar objetos sobre el planeta.
- `scripts/gestor_residuos_sueltos.gd`, `scripts/movimiento_residuo.gd` y `recursos/residuos/movimiento_residuo.tres`: objetos recién soltados que ruedan hasta detenerse, 12 a la vez como máximo.
- `scripts/pinza.gd` y `scripts/objeto_recogible.gd`: recogida y soltado conectados al almacén; solo el objeto sujeto existe como nodo temporal.
- `escenas/nave.tscn` y `scripts/nave.gd`: nave con colisión, zona sin residuos y lugares reservados para venta, 3 mejoras y 6 robots. Sus mallas salen de `generador_malla_nave.gd`.
- `scripts/mochila.gd`, `recursos/mochila/` y `escenas/interfaz_juego.tscn`: contenido, capacidad e indicador en pantalla.
- `escenas/punto_venta.tscn` y `scripts/punto_venta.gd`: recicladora reutilizable para la nave y las tiendas. Precios en `recursos/economia/`.
- `scripts/creditos.gd`, `scripts/interaccion_venta.gd` y `scripts/registro_reciclaje.gd`: saldo, tecla F y cuenta de lo vendido, que servirá para el porcentaje de limpieza.
- `escenas/ventana_inventario.tscn`, `scripts/ventana_inventario.gd` y `scripts/almacen_nave.gd`: ventana de inventario y material guardado para fabricar. Los materiales se describen en `recursos/materiales/`.
- `pruebas/prueba_inventario.gd`, `pruebas/prueba_astronauta.gd`, `pruebas/prueba_venta.gd`, `pruebas/prueba_nave.gd`, `pruebas/prueba_mochila.gd`, `pruebas/prueba_movimiento.gd`, `pruebas/prueba_pinza.gd`, `pruebas/prueba_planeta.gd` y `pruebas/prueba_residuos.gd`: pruebas automáticas; los comandos están al inicio de cada archivo.

## Referencias visuales
- `imagenes de referencia/` (solo en la Mac, sin subir a GitHub): 57 imágenes del astronauta, equipo, residuos, taller y valle. `00_Laminas/` reúne las láminas generales; el resto son recortes. Godot la ignora por su `.gdignore`.
- `docs/ESTILO.md`: medidas, colores y materiales de todas las láminas. Usarla en lugar de abrir las imágenes.

## Cómo se trabaja
- Solo se sube a GitHub lo revisado y correcto.
- Se usan varios agentes a la vez cuando ahorra tiempo.
- Claude dice qué no le convence de cada resultado y lo anota como mejora.
- Una idea nueva se anota y no interrumpe la tarea en curso, salvo que se pida.
- El trabajo se reparte como en un departamento, cada agente con una tarea y en su propia copia, sin tocar los mismos archivos (máximo 4 a la vez por la memoria de la Mac):
  - **Claude:** jefe. Reparte, da instrucciones, revisa, prueba el juego, une y sube.
  - **Codex:** programador principal; puede llevar dos tareas a la vez.
  - **Gemini:** lo visual, comparando con las imágenes; sustituye a Codex sin cuota.
  - Nemotron (NVIDIA) ya no se usa: lo pidió la persona usuaria el 2026-12-27. Si Codex y Gemini se quedan sin cuota, se espera.

## Siguiente tarea
1. En curso, a la vez: **1.9** Interior de la nave, **1.12** Suelo y basura y **1.14** Rocas por todo el planeta.
2. Luego: **1.15** Río y lagos y **2.4** Comprar mejoras.

### Ramas de las tareas en curso
Solo existen en la Mac: `tarea-nave`, `tarea-suelo` y `tarea-piedras`. Se suben a `main` cuando están revisadas.
- Encargos, herramientas de prueba e imágenes de apoyo: carpeta `.trabajo/` (solo en la Mac, oculta). Encargos: `comun.md`, `e_nave2.md`, `e_suelo.md` y `e_piedras.md`. Pruebas en paralelo: `pt.sh`. Sus rutas apuntan a la carpeta temporal anterior: hay que cambiarlas.
- Si las copias de trabajo ya no existen: `git worktree prune`, `git worktree add <carpeta> tarea-X`, copiar `.trabajo/ref/X` como `ref_temporal/` e importar con `godot --headless --path . --import`.
- Para reanudar un agente: unir `main` en su copia, abrir su conversación (`agy --conversation <id> -p`) o darle su encargo de nuevo y pedirle que siga desde lo que ya hay.
- Al unir: quitar `ref_temporal/`, probar todo junto y borrar este apartado cuando no quede ninguna.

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
- [x] 1.7 Relieve: 20 montañas, mesetas y 3 cañones; llano junto a la nave y en los 4 sitios de las tiendas. De cerca aún parecen lomas lisas: se mejora en 1.10
- [x] 1.8 Astronauta parecido al de las láminas, con animación (formas básicas; se sigue puliendo con el modelo final en 6.3)
- [~] 1.9 Interior de la nave: puertas automáticas, puesto de venta dentro y lugares para los demás (después de 1.7 y 2.3)
- [x] 1.10 Formaciones del terreno como en las láminas del valle (`docs/ESTILO.md`): rocas, riscos, picos con cresta y arcos de tierra que se puedan cruzar por debajo, para que no parezcan lomas lisas. Incluye una formación reconocible a la vista al empezar (después de 1.7)
- [x] 1.11 Objetos con peso: al soltarlos caen, ruedan un poco cuesta abajo según su forma y la pendiente, y se quedan quietos. Vale para la pinza y el inventario (después de 1.7)
- [~] 1.12 Suelo y basura (después de 1.10). La luz y la niebla se quedan como están
  - Suelo sucio: tierra naranja con manchas ocres, rojizas y moradas, piedritas, grietas y arbustos de coral
  - Basura: unos 12 basureros enormes que se noten de lejos, separados de forma pareja por todo el planeta, y alguno cerca de la nave para empezar. Siguen siendo 6000 objetos y todos se pueden recoger
  - Cambio pedido el 2026-12-27: la basura y los tres materiales se reparten bien por todo el planeta. Entre basureros hay basura suelta y montoncitos (alrededor del 40 % del total), sin regiones vacías
- [x] 1.13 Cielo: desde el suelo se ven otros planetas, uno con anillos, sobre el cielo violeta actual. Al alejar el zoom, el cielo pasa poco a poco a espacio oscuro lleno de estrellas, con el planeta completo en medio

- [~] 1.14 Rocas bien repartidas por todo el planeta, no solo en las montañas: también en el llano debe haber rocas medianas, riscos y grupos con separación natural (pedido el 2026-12-27; el paisaje actual gustó y se conserva)
- [ ] 1.15 Río y pequeños lagos, en las franjas donde va a haber agua (después de 1.12 y 1.14; pedido el 2026-12-27)
  - Un río que recorra un cauce largo y varios lagos pequeños repartidos por el planeta, con orillas y suelo húmedo
  - El agua empieza sucia por la basura; limpiarla con filtros es 4.3 y 4.4
  - Rocas, basureros, nave y tiendas quedan fuera del agua; algo de basura puede estar en las orillas

### 2. Economía y herramientas
- [x] 2.1 Mochila de 12 objetos y su indicador
- [x] 2.2 Vender en la nave por créditos
- [x] 2.3 Inventario: objetos de la mochila uno por uno, no solo el total por material, y almacén de la nave
- [ ] 2.4 Comprar en la nave: primeras mejoras (bolsa mayor)
- [ ] 2.5 Cuatro tiendas repartidas por el planeta para vender y comprar; fabricar llega con 4.2
- [ ] 2.6 Carrito de 3 separadores, con más capacidad: al agarrarlo recibe lo de la mochila, y la pinza también puede meter objetos
- [ ] 2.7 Correr y aspiradora
- [ ] 2.8 Cepillos y motor para el carrito: limpia a su paso y va más rápido que correr
- [ ] 2.9 Seis robots averiados: encontrarlos, llevarlos y pagar su reparación en la cápsula con temporizador, dentro de la nave
- [ ] 2.10 Robots ayudantes que limpian cerca del jugador sin irse lejos, con batería, aviso y recarga pagada en la nave o en los centros de carga de las tiendas

### 3. Progreso del mundo
- [ ] 3.1 Zonas hexagonales marcadas de forma sutil, con porcentaje propio y del planeta; quedan marcadas al 100 % (después de 1.7)
- [ ] 3.2 Avisos: objetos que faltan en la zona y zona completa
- [ ] 3.3 Transición visual: crece un parche de hierba justo donde se recoge cada objeto, y los parches se unen hasta cubrir la zona; así se ve que se purifica. Después, vegetación y flores
- [ ] 3.4 Sonidos y efectos

### 4. Materiales, agua y química
Diseño en `docs/MATERIALES.md`.
- [ ] 4.1 Más materiales con un uso claro: electrónica y residuos orgánicos
- [ ] 4.2 Taller en la nave y las tiendas: procesar materiales, fabricar con recetas y mejorar robots y herramientas
- [ ] 4.3 Contaminación del río y los lagos de 1.15: nivel de suciedad según la basura que tengan cerca
- [ ] 4.4 Fabricar filtros por etapas, mejorar la purificación y recuperar lagos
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
- Segundo planeta: algo mayor, con los mismos materiales, otros colores y herramientas nuevas.

## Problemas abiertos
Ninguno.

## Decisiones pendientes
- Nombre definitivo (no bloquea el prototipo).
- Precios de compra, reparación y recarga (antes de 2.4).
