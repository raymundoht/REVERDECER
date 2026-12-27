# Diseño

Fuente: `Proyecto_Reverdecer.pdf`, v0.1, más los cambios pedidos el 2026-12-26 (secciones 3, 4 y 6), que tienen prioridad sobre el PDF. Las cifras son valores de prueba.

## 1. Idea
Una antigua colonia convirtió un planeta en basurero y lo abandonó. El jugador, un pequeño astronauta, lo restaura hasta que vuelva a ser habitable.

- **Fantasía:** convertir algo aparentemente imposible en un avance constante.
- **Recompensa:** ver suelo limpio, agua recuperada, vegetación y animales que regresan.
- **Ritmo:** propio, sin enemigos ni cronómetros obligatorios.
- **Lema:** "Recoge. Recicla. Devuelve la vida."

## 2. Ciclo de juego
1. **Recoger** con pinza, mano o aspiradora.
2. **Clasificar** por tipo de material.
3. **Reciclar** a cambio de créditos.
4. **Mejorar:** comprar equipo y automatizar.
5. **Restaurar** ecosistemas y abrir zonas.

**Primera sesión:** aterrizas junto a un centro de reciclaje averiado, recoges latas, llenas la mochila, vendes y compras una bolsa mayor. La primera parcela cambia de color al quedar limpia.

## 3. Progresión y economía

| Nivel | Equipo | Qué aporta |
|---|---|---|
| 1. Manual | Pinza, mochila de 12 | Recogida individual; aprender a clasificar |
| 2. Equipo | Mochila de 40, carrito, imán | Capacidad; atraer chatarra metálica |
| 3. Especializado | Aspiradora, trituradora | Residuos ligeros; romper escombros |
| 4. Automatizado | Robot recolector, cintas, filtro | Delegar rutas; procesar por lotes |
| 5. Planetario | Red de drones, estaciones | Conectar regiones; restaurar ecosistemas |

| Concepto | Créditos |
|---|---|
| Metal | +2 |
| Vidrio | +1 |
| Plástico | +1 |
| Primera mejora | 30 |
| Imán | 150 |
| Robot | 750 |

### Herramientas de la primera versión
Se compran en la nave o en cualquiera de las 4 tiendas.

1. **Pinza y mochila de 12:** desde el inicio. Al llenarse la mochila hay que ir a vender.
2. **Carrito de 3 separadores:** primera gran compra. Un separador por material y más capacidad que la mochila. Al agarrarlo, lo de la mochila pasa solo a su separador; con la pinza también se puede meter directamente.
3. **Aspiradora:** aspira varios residuos cercanos.
4. **Cepillos y motor para el carrito:** se conduce, limpia a su paso y es más rápido que correr.
5. **Robots:** no se compran, se encuentran averiados (ver abajo).

**Clasificación:** automática según el material, sin castigo por equivocarse.

### Robots ayudantes
- Hay 6 averiados repartidos por el planeta. El jugador los encuentra y los lleva a la nave.
- Se reparan en una **cápsula con temporizador**, pagando créditos.
- Un robot reparado acompaña al jugador: limpia dentro de su misma área y no se va lejos.
- Su batería se gasta. Con poca carga va solo a recargarse y sale un aviso. Recargarlo cuesta créditos: el jugador va, paga y espera el temporizador.
- **Centros de carga:** además de la cápsula de la nave, hay uno en cada tienda. El robot va al más cercano y entra solo. Si quedan lejos al probarlo, se añaden otros por el mapa.
- La recarga debe costar bastante menos de lo que el robot ayuda a ganar.

Velocidades de prueba: caminar 5 m/s, correr 8 m/s, carrito 14 m/s.

**Regla:** la primera mejora llega pronto. Las siguientes se sienten útiles y no obligan a repetir la misma acción durante horas.

## 4. Mundo
El primer mapa es un **planeta esférico pequeño** que se recorre completo a pie.

- **Tamaño:** dar la vuelta en línea recta lleva unos 7.5 minutos caminando a 5 m/s. Son 2250 m de circunferencia y 358 m de radio.
- **Zoom:** la rueda del ratón aleja la cámara hasta ver el planeta entero.
- **Residuos:** repartidos por toda la superficie.
- **Base:** la nave espacial en la que llega el jugador. Ahí se vende, se compra y se reparan los robots.
- **Interior de la nave:** al acercarse, las puertas se abren solas y se entra caminando, sin pantalla de carga. Dentro hay puestos separados: venta, almacén y taller, compras, electrólisis y combustible, reparación de la nave, y cápsula para reparar y recargar robots. Cada puesto aparece cuando llega su tarea; mientras tanto se ve apagado.
- **Tiendas:** otras 4 repartidas por el planeta, lejos entre sí y de la nave. Permiten vender, comprar y fabricar igual que en ella.
- **Relieve:** montañas, valles y desniveles que inviten a explorar. El suelo es llano alrededor de la nave y de las tiendas. Todo el planeta se puede recorrer sin quedar atrapado. Encima lleva rocas, riscos y arcos de tierra que rompen el horizonte y sirven de referencia para orientarse.
- **Objetos sueltos:** lo que se suelta cae y rueda un poco según la pendiente antes de quedarse quieto.
- **Zonas hexagonales:** el suelo se divide en hexágonos marcados de forma muy sutil. Una esfera obliga a que 12 sean pentágonos.
- **Futuro:** nuevos mapas, cada vez más grandes. El radio debe ser un dato configurable.

Regiones previstas por el PDF, que pasan a ser zonas de este planeta o de los siguientes:

1. **Valle de aterrizaje:** latas, cajas y plásticos. Tutorial y taller inicial.
2. **Cementerio de naves:** chatarra pesada; desbloquea imanes y herramientas industriales.
3. **Lago contaminado:** retirar flotantes, recuperar filtros y devolver la transparencia al agua.
4. **Bosque sepultado:** liberar suelo y semillas; recuperar árboles y fauna.
5. **Colonia abandonada:** desmontar maquinaria, conectar estaciones y culminar la misión.

**Limpieza por zonas:** en pantalla se ve el porcentaje del hexágono en el que está el jugador y el del planeta entero. Si queda poco, se avisa de cuántos objetos faltan y hacia dónde. Al llegar al 100 %, sale un aviso y el hexágono queda marcado como limpio, también desde lejos.

**Restauración:** el porcentaje sale de residuos retirados y objetivos ambientales completados. Estados de referencia: 0 %, 50 % y 100 %.

## 5. Arte, sonido e interfaz
- 3D estilizado, materiales suaves y herramientas fáciles de reconocer.
- El color pasa de ocres a verdes y azules.
- Cámara en tercera persona y controles sencillos.
- **Personaje (arte conceptual):** astronauta de traje claro, visor oscuro, bufanda naranja y mochila verde con símbolo de hoja.
- **Entorno (arte conceptual):** desierto rojizo, cielo violeta con planetas, nave estrellada; taller cálido con contenedores y un robot pequeño; al final, arroyo, plantas luminosas, fauna y drones.
- **Sonido:** metal, vidrio, agua, motores pequeños y naturaleza. Música ambiental original y opcional.
- **Interfaz discreta:** capacidad de mochila, créditos y progreso de zona.

## 6. Alcance del MVP
El primer nivel completo es más grande que el MVP. Inventario, agua, química y reparación de la nave se detallan en `docs/MATERIALES.md` y se construyen después del ciclo básico de recoger, vender y mejorar.

**Incluye:** 1 planeta pequeño, 3 materiales, la nave como base, 4 tiendas, relieve, zonas hexagonales, mochila, pinza, aspiradora, carrito, 6 robots, guardado y transición visual al limpiar.

**Final del primer nivel:** planeta al 100 % y nave reparada. Entonces se abre el segundo planeta.

**Se deja para después:** multijugador, el segundo planeta, otros vehículos, físicas avanzadas, clima y robots en gran número.

**Criterio para avanzar:** en una prueba de 15-20 minutos, el jugador limpia una zona, compra al menos dos mejoras y percibe una transformación visible sin explicaciones constantes.

## 7. Nombre
La portada y el repositorio usan **Reverdecer**; la última página elige provisionalmente **Scrapseed**. Otras opciones: Planet Reclaim, Little Green World y Second Orbit. Antes de decidir hay que comprobar disponibilidad comercial y en Steam.

## 8. Sin definir en el PDF
- Controles concretos y soporte para mando.
- Precio de las herramientas, la reparación y la recarga. El imán queda sin fecha.
- Cantidad final de residuos en el planeta.
- Sistemas operativos de PC, idiomas, precio y fecha de salida.
