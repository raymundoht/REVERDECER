# Estado del proyecto

Actualizado: 2026-12-26. Mantener este archivo corto: lo terminado se resume en una línea.

## Ahora
**Etapa 1: interacción.** El personaje camina con WASD o flechas, usa una pinza provisional con E y la cámara lo sigue y gira con el ratón. Esc libera el ratón; un clic lo captura.

- `escenas/principal.tscn`: escena que se ejecuta (suelo de 40 x 40 m con límites invisibles, luz, cielo y una lata de prueba).
- `escenas/jugador.tscn`: personaje provisional con su cámara y una pinza visible.
- `scripts/jugador.gd` y `scripts/camara_orbital.gd`: movimiento y cámara. `scripts/pinza.gd` y `scripts/objeto_recogible.gd`: recogida individual sin física, con alcance, cono frontal y altura de apoyo por objeto.
- `pruebas/prueba_movimiento.gd` y `pruebas/prueba_pinza.gd`: pruebas automáticas; los comandos están al inicio de cada archivo.
- Capas de colisión: 1 `mundo`, 2 `limites` (frena al jugador, no a la cámara).

## Referencias visuales
- `imagenes de referencia/` (solo en la Mac, sin subir a GitHub): 57 imágenes del astronauta, equipo, residuos, taller y valle. `00_Laminas/` reúne las láminas generales; el resto son recortes. Godot la ignora por su `.gdignore`.
- `docs/ESTILO.md`: medidas, colores y materiales del astronauta, la pinza y los residuos. Usarla en lugar de abrir las imágenes.
- Pendiente de analizar: taller, robot y valle (antes de 2.2 y 3.2).

## Cómo se trabaja
Codex implementa, Gemini analiza imágenes y Claude da instrucciones y revisa.

## Siguiente tarea
**1.3** Parcela con residuos de 3 materiales, con formas básicas y los tamaños y colores de `docs/ESTILO.md`. La lata actual (0.30 m) debe pasar a esa escala.

## Etapas del MVP
Cada punto está pensado para una sesión.

### 0. Preparación
- [x] 0.1 Documentos y repositorio
- [x] 0.2 Proyecto de Godot vacío que arranca

### 1. Interacción
- [x] 1.1 Movimiento del personaje y cámara en tercera persona
- [x] 1.2 Recoger y soltar un objeto con la pinza
- [ ] 1.3 Parcela con residuos de 3 materiales

### 2. Economía
- [ ] 2.1 Mochila de 12 objetos y su indicador
- [ ] 2.2 Centro de reciclaje: clasificar y vender por créditos
- [ ] 2.3 Tienda con 3 mejoras

### 3. Progreso del mundo
- [ ] 3.1 Porcentaje de limpieza de la parcela
- [ ] 3.2 Transición visual: suelo, vegetación y color
- [ ] 3.3 Sonidos y efectos

### 4. Pulido y prueba
- [ ] 4.1 Guardar y cargar
- [ ] 4.2 Interfaz y menú
- [ ] 4.3 Modelos de Blender en lugar de cubos
- [ ] 4.4 Rendimiento y exportación para PC
- [ ] 4.5 Prueba de 15-20 minutos con jugadores

## Problemas abiertos
Ninguno.

## Decisiones pendientes
- Nombre definitivo (no bloquea el prototipo).
- Las 3 mejoras exactas del MVP (antes de 2.3).
- Cómo se clasifica: a mano o automáticamente al vender (antes de 2.2).
