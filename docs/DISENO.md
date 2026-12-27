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
Se compran en las estaciones de mejora, junto a la nave.

1. **Pinza:** herramienta principal, desde el inicio. Recoge un objeto a la vez.
2. **Aspiradora:** aspira varios residuos cercanos.
3. **Carrito pequeño con cepillos debajo:** el jugador lo conduce y limpia a su paso. Es más rápido que correr.
4. **Robots:** 6 en todo el planeta. Exploran solos, recogen y regresan a la nave.

Velocidades de prueba: caminar 5 m/s, correr 8 m/s, carrito 14 m/s.

**Regla:** la primera mejora llega pronto. Las siguientes se sienten útiles y no obligan a repetir la misma acción durante horas.

## 4. Mundo
El primer mapa es un **planeta esférico pequeño** que se recorre completo a pie.

- **Tamaño:** dar la vuelta en línea recta lleva unos 7.5 minutos caminando a 5 m/s. Son 2250 m de circunferencia y 358 m de radio.
- **Zoom:** la rueda del ratón aleja la cámara hasta ver el planeta entero.
- **Residuos:** repartidos por toda la superficie.
- **Base:** la nave espacial en la que llega el jugador. Ahí se vende, se mejora y regresan los robots.
- **Futuro:** nuevos mapas, cada vez más grandes. El radio debe ser un dato configurable.

Regiones previstas por el PDF, que pasan a ser zonas de este planeta o de los siguientes:

1. **Valle de aterrizaje:** latas, cajas y plásticos. Tutorial y taller inicial.
2. **Cementerio de naves:** chatarra pesada; desbloquea imanes y herramientas industriales.
3. **Lago contaminado:** retirar flotantes, recuperar filtros y devolver la transparencia al agua.
4. **Bosque sepultado:** liberar suelo y semillas; recuperar árboles y fauna.
5. **Colonia abandonada:** desmontar maquinaria, conectar estaciones y culminar la misión.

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
**Incluye:** 1 planeta pequeño, 3 materiales, la nave como base, estaciones de mejora, mochila, pinza, aspiradora, carrito, 6 robots, guardado y transición visual al limpiar.

**Se deja para después:** multijugador, más planetas, otros vehículos, físicas avanzadas, clima y robots en gran número.

**Criterio para avanzar:** en una prueba de 15-20 minutos, el jugador limpia una zona, compra al menos dos mejoras y percibe una transformación visible sin explicaciones constantes.

## 7. Nombre
La portada y el repositorio usan **Reverdecer**; la última página elige provisionalmente **Scrapseed**. Otras opciones: Planet Reclaim, Little Green World y Second Orbit. Antes de decidir hay que comprobar disponibilidad comercial y en Steam.

## 8. Sin definir en el PDF
- Controles concretos y soporte para mando.
- Precio y orden de las herramientas nuevas. El imán queda sin fecha.
- Mecánica exacta de clasificación y consecuencia de equivocarse.
- Cantidad final de residuos en el planeta.
- Sistemas operativos de PC, idiomas, precio y fecha de salida.
